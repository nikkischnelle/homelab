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

variable "proxmox_endpoint" {
    type = string
    description = "Proxmox Endpoint"
}
variable "proxmox_api_token" {
    type = string
    description = "Proxmox api token"
    sensitive = true
}

provider "proxmox" {
  endpoint = var.proxmox_endpoint
  api_token = var.proxmox_api_token

  ssh {
    agent = true
    username = "root"
  }

  insecure = false
}
