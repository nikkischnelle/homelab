resource "proxmox_virtual_environment_container" "unpoller" {
  vm_id = 10300
  node_name     = local.nodes.lilshit.name
  protection    = false
  start_on_boot = true
  started       = true
  template      = false
  unprivileged  = true

  console {
    enabled   = true
    tty_count = 2
    type      = "tty"
  }

  disk {
    acl               = false
    datastore_id      = "local-zfs"
    mount_options     = []
    quota             = false
    replicate         = false
    size              = 16
  }

  features {
    fuse    = false
    keyctl  = false
    mknod   = false
    mount   = []
    nesting = true
  }

  initialization {
    hostname = "unpoller"

    ip_config {
      ipv4 {
        address = "10.20.33.13/16"
        gateway = "10.20.0.1"
      }
    }
  }

  memory {
    dedicated = 1024
    swap      = 1024
  }

  network_interface {
    bridge       = local.nodes.lilshit.netinterface
    enabled      = true
    firewall     = true
    host_managed = false
    mac_address  = ""
    mtu          = 0
    name         = "eth0"
    rate_limit   = 0
    vlan_id      = 0
  }

  operating_system {
    template_file_id = ""
    type             = "debian"
  }
}
