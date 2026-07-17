locals {
  qc_nextcloud = {
    node = "lilshit"
  }
}

module "qc-nextcloud" {
  source = "./flatcar"

  node = local.nodes[local.qc_nextcloud.node]
  base_image_id = proxmox_download_file.flatcar_beta_image[local.qc_nextcloud.node].id

  vm_meta = {
    id = 20200
    name = "qc-nextcloud"
    protection = true
    started = true
    start_on_boot = true
    tags = ["docker", "queercrew"]
  }

  network = {
    ip_address = "10.20.30.10"
    cidr = local.network.cidr
    gateway = local.network.gateway
  }

  cpu = {
    cores = 4
  }
  memory = 4096

  main_disk = {
    size_gb = 24
    backup = true
  }

  additional_disks = [
    {
      size = 64
      backup = false
      mount_path = "/mnt/ncdata"
      label = "ncdata"
    }
  ]

  ssh_authorized_keys = [for f in fileset("${path.module}/ssh", "**.pub") : file("${path.module}/ssh/${f}")]

  nfs_mounts = [{
    network_path = "10.20.200.11:/backup/nextcloud-queercrew"
    mount_path = "/mnt/backup"
  }]

  systemd_units = [
    {
      name = "nextcloud-aio.service"
      content = <<-EOT
        [Unit]
        Description=Nextcloud AIO Master Container
        After=docker.service mnt-ncdata.mount mnt-backup.mount
        Requires=docker.service mnt-backup.mount mnt-ncdata.mount

        [Service]
        TimeoutStartSec=0
        Restart=always

        ExecStartPre=-/usr/bin/docker pull nextcloud/all-in-one:latest
        ExecStartPre=-/usr/bin/docker rm -f nextcloud-aio-mastercontainer

        ExecStart=/usr/bin/docker run --init \
            --sig-proxy=false \
            --name nextcloud-aio-mastercontainer \
            --restart always \
            --publish 8080:8080 \
            --volume nextcloud_aio_mastercontainer:/mnt/docker-aio-config \
            --volume /var/run/docker.sock:/var/run/docker.sock:ro \
            --env APACHE_PORT=11000 \
            --env APACHE_IP_BINDING=0.0.0.0 \
            --env TALK_PORT=3478 \
            --env NEXTCLOUD_MOUNT="/mnt/" \
            --env NEXTCLOUD_UPLOAD_LIMIT=100G \
            --env NEXTCLOUD_MAX_TIME=7200 \
            --env NEXTCLOUD_MEMORY_LIMIT=2048M \
            --env "NEXTCLOUD_ADDITIONAL_APKS=imagemagick libreoffice libreoffice-lang-de" \
            --env NEXTCLOUD_ADDITIONAL_PHP_EXTENSIONS=imagick \
            nextcloud/all-in-one:latest

        [Install]
        WantedBy=multi-user.target
      EOT
    }
  ]
}
