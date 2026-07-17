locals {
  wings_bs_00 = {
    node = "odin"
  }
}

module "wings_bs_00" {
  source = "./flatcar"

  node = local.nodes[local.wings_bs_00.node]
  base_image_id = proxmox_download_file.flatcar_beta_image[local.wings_bs_00.node].id

  vm_meta = {
    id = 99100
    name = "wings-bs-00"
    protection = false
    started = true
    start_on_boot = true
    tags = ["docker", "pelican"]
  }

  network = {
    ip_address = "10.20.100.60"
    cidr = local.network.cidr
    gateway = local.network.gateway
  }

  cpu = {
    cores = 12
  }
  memory = 49152

  main_disk = {
    size_gb = 32
    backup = true
  }

  additional_disks = [
    {
      size = 256
      backup = true
      mount_path = "/docker"
      label = "docker"
    }
  ]

  ssh_authorized_keys = [for f in fileset("${path.module}/ssh", "**.pub") : file("${path.module}/ssh/${f}")]

  sync = {
    directory = "wings-bs-00"
    repo_url = local.repo_url
  }
}
