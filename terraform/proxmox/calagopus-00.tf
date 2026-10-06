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
  }

  cpu = {
    cores = 12
  }
  memory = 32768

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
    }
  ]

  ssh_authorized_keys = [for f in fileset("${path.module}/ssh", "**.pub") : file("${path.module}/ssh/${f}")]

  sync = {
    directory = "calagopus-00"
    repo_url = local.repo_url
  }
}
