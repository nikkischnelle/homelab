locals {
  network = {
    gateway = "10.20.0.1"
    cidr = 16
  }

  nodes = {
    odin = {
      name = "odin"
      netinterface = "vmbr0"
      storage = {
        disk = "local-zfs"
        image = "local"
      }
    }
  }
}
