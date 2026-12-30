locals {
  repo_url = "https://codeberg.org/nikkischnelle/homelab.git"
  arr_stack = {
    node = "odin"
  }
}

module "arr_stack" {
  source = "./flatcar"

  node = local.nodes[local.arr_stack.node]
  base_image_id = proxmox_download_file.flatcar_beta_image[local.arr_stack.node].id

  vm_meta = {
    id = 30200
    name = "arr-stack"
    protection = false
    started = true
    start_on_boot = true
    tags = ["docker", "media"]
  }

  network = {
    ip_address = "10.20.33.10"
    cidr = local.network.cidr
    gateway = local.network.gateway
    vlan = 20
    queues = 4
  }

  cpu = {
    cores = 2
  }
  memory = 4096

  main_disk = {
    size_gb = 32
    backup = true
  }

  additional_disks = [
    {
      size = 32
      backup = true
      mount_path = "/docker"
      label = "docker"
    }
  ]

  ssh_authorized_keys = [for f in fileset("${path.module}/ssh", "**.pub") : file("${path.module}/ssh/${f}")]

  nfs_mounts = [{
    network_path = "10.20.0.20:/backup/media/jellyfin/25a930af-fc8f-421c-8cd1-ac1a2eac5d54"
    mount_path = "/data"
  }]

  doco_cd = {
    directory = "arr-stack"
    repo_url = local.repo_url
  }
}
