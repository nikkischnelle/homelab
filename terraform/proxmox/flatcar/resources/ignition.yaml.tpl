---
variant: flatcar
version: 1.0.0
passwd:
  users:
    - name: core
      ssh_authorized_keys:
%{ for key in ssh_authorized_keys ~}
      - ${key}
%{ endfor ~}
storage:
  filesystems:
%{ for i, disk in additional_disks ~}
    - device: /dev/disk/by-id/virtio-datadisk${i + 1}
      format: ${ disk.filesystem }
%{ if disk.label != null ~}
      label: ${ disk.label } 
%{ endif ~}
      with_mount_unit: ${ disk.automount }
      path: ${ disk.mount_path }
%{ endfor ~}
  files:
    - path: /etc/systemd/network/00-eth0.network
      contents:
        inline: |
          [Match]
          Name=eth0

          [Network]
          DNS=${network.dns_server}
          Address=${network.ip_address}
          Gateway=${network.gateway}
          LinkLocalAddressing=no
          IPv6AcceptRA=no
    - path: /etc/hostname
      overwrite: true
      contents:
        inline: ${ hostname }
%{ if sync.directory != null && sync.repo_url != null ~}
    - path: /opt/bin/sync/sync.sh
      mode: 0755
      contents:
        inline: |
          ${ indent(10, sync_file_content) }
    - path: /opt/bin/sync/known_hosts
      mode: 0644
      contents:
        inline: |
          ${ indent(10, known_hosts_content) }
%{ endif ~}
%{ for file in files ~}
    - path: ${ file.name }
      mode: ${ file.mode }
      overwrite: ${ file.overwrite }
      contents:
        inline: |
          ${ indent(10, file.content) }
%{ endfor ~}
systemd:
  units:
%{ for mount in nfs_mounts ~}
    - name: ${ replace(trimprefix(mount.mount_path, "/"), "/", "-") }.mount
      enabled: true
      contents: |
        [Unit]
        Description=Mount ${ mount.mount_path }
        After=network-online.target
        Wants=network-online.target

        [Mount]
        What=${ mount.network_path }
        Where=${ mount.mount_path }
        Type=nfs
        Options=${ mount.options }
        TimeoutSec=${ mount.timeout_seconds }

        [Install]
        WantedBy=multi-user.target
%{ endfor ~}
%{ if sync.directory != null && sync.repo_url != null ~}
    - name: sync.service
      enabled: false
      contents: |
        [Unit]
        Description=gitops sync
        After=network-online.target docker.socket
        Requires=network-online.target docker.socket

        [Service]
        Type=oneshot
        ExecStart=/usr/bin/docker run --rm \
          -v /var/run/docker.sock:/var/run/docker.sock \
          -v /opt/repo:/opt/repo \
          -v /opt/bin/sync:/sync \
          -v /sops:/sops \
          -v /etc/secrets:/secrets:ro \
          -e CONTAINER_ENGINE="docker" \
          -e REPO_URL="${sync.repo_url}" \
          -e SUB_DIR="${sync.directory}" \
%{ if sync.image != null ~}
          ${sync.image} bash /sync/sync.sh
%{ else ~}
          alpine:latest /bin/sh -c "apk add --no-cache bash git sops docker-cli docker-cli-compose openssh-client && bash /sync/sync.sh"
%{ endif ~}
    - name: sync.timer
      enabled: true
      contents: |
        [Unit]
        Description=Run sync every ${ sync.minutes } minutes

        [Timer]
        OnBootSec=1min
        OnUnitActiveSec=${ sync.minutes }min

        [Install]
        WantedBy=timers.target
%{ endif ~}
%{ for unit in systemd_units ~}
    - name: ${ unit.name }
      enabled: ${ unit.enabled }
      contents: |
        ${ indent(8, unit.content) }
%{ endfor ~}
