locals {
  calagopus_00 = {
    node = "odin"
  }
}

module "calagopus_00" {
  source = "./flatcar"

  node = local.nodes[local.calagopus_00.node]
  base_image_id = proxmox_download_file.flatcar_beta_image[local.calagopus_00.node].id

  vm_meta = {
    id = 99200
    name = "calagopus-00"
    protection = false
    started = true
    start_on_boot = true
    tags = ["docker", "calagopus"]
  }

  network = {
    ip_address = "10.20.100.70"
    cidr = local.network.cidr
    gateway = local.network.gateway
    vlan = 20
    queues = 4
  }

  cpu = {
    cores = 16
    affinity = "0-7,16-23"
  }
  memory = 51200
  hugepages = "1024"

  main_disk = {
    size_gb = 32
    backup = true
  }

  additional_disks = [
    {
      size = 128
      backup = true
      mount_path = "/var/lib/calagopus-wings"
      label = "docker"
      mount_options = ["prjquota"]
    },
    {
      size = 32
      backup = true
      mount_path = "/var/lib/calagopus-db-agent"
      label = "db-agent"
      mount_options = ["noatime"]
    }
  ]

  ssh_authorized_keys = [for f in fileset("${path.module}/ssh", "**.pub") : file("${path.module}/ssh/${f}")]

  systemd_units = [
    {
      name = "image-refresh.service"
      enabled = false
      content = <<-EOT
        [Unit]
        Description=Refresh local docker images
        After=network-online.target docker.service
        Requires=network-online.target docker.service

        [Service]
        Type=oneshot
        ExecStart=-/bin/sh -c "docker image ls --format '{{.Repository}}:{{.Tag}}' | grep -v '<none>' | sort -u | xargs -r -n1 docker pull -q"
        ExecStart=/usr/bin/docker image prune -f
      EOT
    },
    {
      name = "image-refresh.timer"
      content = <<-EOT
        [Unit]
        Description=Refresh local docker images hourly

        [Timer]
        OnCalendar=hourly
        RandomizedDelaySec=10min

        [Install]
        WantedBy=timers.target
      EOT
    }
  ]

  doco_cd = {
    directory = "calagopus-00"
    repo_url = local.repo_url
  }
}
