terraform {
  required_providers {
    proxmox = {
      source = "bpg/proxmox"
      version = "~> 0.110.0"
    }
    ct = {
      source  = "poseidon/ct"
      version = "~> 0.14.0"
    }
    sops = {
      source = "carlpett/sops"
      version = "~> 1.4.1"
    }
  }
}
