variable "base_image_id" {
  type = string
  description = "Id for the base image the vm is created from (the flatcar image)"
}

variable "node" {
  type = object({
    name = string
    netinterface = string
    storage = object({
      disk = string
      image = string
    })
  })
}

variable "vm_meta" {
  type = object({
    id = number
    name = string
    protection = bool
    started = bool
    start_on_boot = bool
    tags = list(string)
  })
}

variable "flatcar_image" {
  type = object({
    url = string
    name = string
  })
  default = {
    url = "https://beta.release.flatcar-linux.net/amd64-usr/current/flatcar_production_proxmoxve_image.img"
    name = "flatcar_production_proxmoxve_image_beta.qcow2"
  }
}

variable "network" {
  type = object({
    ip_address = string
    cidr = number
    vlan = optional(number, 0)
    gateway = string
    mac_address = optional(string, "")
    dns = optional(string, "1.1.1.1")
    queues = optional(number, 0)
  })
}

variable "cpu" {
  type = object({
    cores = number
    type = optional(string, "host")
    affinity = optional(string)
  })
}

variable "memory" {
  type = number
}

variable "hugepages" {
  type = string
  default = null
}

variable "main_disk" {
  type = object({
    size_gb = number
    backup = bool
    discard = optional(bool, true)
    iothread = optional(bool, true)
  })
}

variable "additional_disks" {
  description = "A list of additional disks to attach to the Proxmox VM."
  type = list(object({
    size    = number
    backup  = bool
    discard = optional(bool, true)
    iothread = optional(bool, true)
    automount = optional(bool, true)
    filesystem = optional(string, "xfs")
    label = optional(string)
    mount_path = string
    mount_options = optional(list(string), [])
  }))
  
  default = []
}

variable "nfs_mounts" {
  description = "A list of nfs mounts to mount inside the flatcar vm."
  type = list(object({
    network_path = string
    mount_path = string
    options = optional(string, "defaults,_netdev,nfsvers=4")
    timeout_seconds = optional(number, 30)
  }))
  default = []
}

variable "systemd_units" {
  description = "A list of systemd units for flatcar's ignition config."
  type = list(object({
    name = string
    content = string
    enabled = optional(bool, true)
  }))
  default = []
}

variable "files" {
  description = "A list of files for flatcar's ignition config."
  type = list(object({
    name = string
    content = string
    mode = string
    overwrite = optional(bool, false)
  }))
  default = []
}

variable "sync" {
  type = object({
    directory = optional(string)
    repo_url = optional(string)
    minutes = optional(number, 5)
    transfer_secrets = optional(bool, true)
    image = optional(string, "git.schnelle.dev/nikkischnelle/gitops-helper:latest")
  })
  default = {
    directory = null
    repo_url = null
    minutes = 60000
    transfer_secrets = false
  }
}

variable "ssh_authorized_keys" {
  type = list(string)
}

variable "hostname_override" {
  type = string
  default = null
}
