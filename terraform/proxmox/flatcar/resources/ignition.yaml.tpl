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
%{ if length(disk.mount_options) > 0 ~}
      mount_options: ${ jsonencode(disk.mount_options) }
%{ endif ~}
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
    - path: /etc/flatcar/update.conf
      overwrite: true
      contents:
        inline: |
          REBOOT_STRATEGY=reboot
          LOCKSMITHD_REBOOT_WINDOW_START="Sun 05:00"
          LOCKSMITHD_REBOOT_WINDOW_LENGTH=1h
%{ if contains([for disk in additional_disks : disk.filesystem], "xfs") ~}
    - path: /etc/modules-load.d/xfs.conf
      contents:
        inline: xfs
%{ endif ~}
%{ if doco_cd_enabled ~}
    - path: /opt/bin/doco-cd-bootstrap.sh
      mode: 0755
      contents:
        inline: |
          ${ indent(10, doco_cd_bootstrap_content) }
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
    - name: docker.service
      enabled: true
      dropins:
        - name: 10-metrics.conf
          contents: |
            [Service]
            Environment="DOCKER_OPTS=--metrics-addr=0.0.0.0:9323"
    - name: systemd-sysupdate-reboot.timer
      mask: true
    - name: systemd-sysupdate-reboot.service
      mask: true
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
%{ if doco_cd_enabled ~}
    - name: doco-cd-bootstrap.service
      enabled: true
      contents: |
        [Unit]
        Description=Bootstrap doco-cd
        After=network-online.target docker.service
        Requires=network-online.target docker.service
        ConditionPathExists=/etc/secrets/age.txt

        [Service]
        Type=oneshot
        ExecStart=/opt/bin/doco-cd-bootstrap.sh
        Restart=on-failure
        RestartSec=1min

        [Install]
        WantedBy=multi-user.target
%{ endif ~}
%{ for unit in systemd_units ~}
    - name: ${ unit.name }
      enabled: ${ unit.enabled }
      contents: |
        ${ indent(8, unit.content) }
%{ endfor ~}
