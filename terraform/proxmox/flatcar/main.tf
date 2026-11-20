data "ct_config" "ignition" {
  strict = true
  content = templatefile("${path.module}/resources/ignition.yaml.tpl", {
    ssh_authorized_keys = var.ssh_authorized_keys

    hostname = (var.hostname_override != null) ? var.hostname_override : var.vm_meta.name

    additional_disks = var.additional_disks
    systemd_units = var.systemd_units
    files = var.files
    nfs_mounts = var.nfs_mounts
    sync = var.sync
    sync_file_content = file("${path.module}/resources/sync.sh")
    known_hosts_content = file("${path.module}/resources/known_hosts")

    network = {
      gateway = var.network.gateway
      ip_address = "${var.network.ip_address}/${var.network.cidr}"
      dns_server = var.network.dns
    }
  })
}

resource "proxmox_virtual_environment_file" "cloud_config" {
  content_type = "snippets"
  datastore_id = var.node.storage.image
  node_name = var.node.name

  source_raw {
    data = data.ct_config.ignition.rendered
    file_name = "${var.vm_meta.name}-ignition.json"
  }
}

resource "proxmox_virtual_environment_vm" "vm" {
  node_name = var.node.name
  vm_id     = var.vm_meta.id
  name      = var.vm_meta.name

  initialization {
    datastore_id = var.node.storage.disk
    user_data_file_id = proxmox_virtual_environment_file.cloud_config.id
  }

  lifecycle {
    ignore_changes = [
      initialization[0].user_data_file_id,
    ]
  }

  network_device = [
    {
      bridge       = var.node.netinterface
      disconnected = false
      enabled      = true
      firewall     = true
      mac_address  = var.network.mac_address
      model        = "virtio"
      mtu          = 0
      queues       = 0
      rate_limit   = 0
      trunks       = ""
      vlan_id      = var.network.vlan
    },
  ]
  on_boot             = var.vm_meta.start_on_boot
  protection          = var.vm_meta.protection
  started             = var.vm_meta.started
  tags = var.vm_meta.tags

  agent {
    enabled = true
    wait_for_ip {
      disabled = true
    }
  }

  cpu {
    cores   = var.cpu.cores
    sockets = 1
    type    = var.cpu.type
  }

  memory {
    dedicated      = var.memory
  }

  disk {
    backup            = var.main_disk.backup
    datastore_id      = var.node.storage.disk
    discard           = var.main_disk.discard ? "on" : "ignore"
    import_from       = var.base_image_id
    interface         = "virtio0"
    iothread          = var.main_disk.iothread
    size              = var.main_disk.size_gb
    serial            = "datadisk0"
  }

  dynamic "disk" {
    for_each = var.additional_disks

    content {
      backup            = disk.value.backup
      datastore_id      = var.node.storage.disk
      discard           = disk.value.discard ? "on" : "ignore"
      interface         = "virtio${disk.key + 1}"
      iothread          = disk.value.iothread
      size    = disk.value.size
      serial = "datadisk${disk.key + 1}"
    }
  }
}

locals {
  inject_secrets = var.sync.directory != null && var.sync.repo_url != null && var.sync.transfer_secrets == true
}

data "sops_file" "age_txt" {
  count = local.inject_secrets ? 1 : 0
  source_file = "${path.module}/resources/secrets/age.txt.sops"
  input_type = "raw"
}
data "sops_file" "deploy_key" {
  count = local.inject_secrets ? 1 : 0
  source_file = "${path.module}/resources/secrets/deploy_key.sops"
  input_type = "raw"
}

resource "terraform_data" "inject_secrets" {
  count = local.inject_secrets ? 1 : 0
  triggers_replace = [
    proxmox_virtual_environment_vm.vm.id
  ]

  connection {
    type        = "ssh"
    user        = "core"
    host        = var.network.ip_address
  }

  provisioner "file" {
    content     = data.sops_file.age_txt[0].raw
    destination = "/tmp/age.txt"
  }

  provisioner "file" {
    content     = data.sops_file.deploy_key[0].raw
    destination = "/tmp/deploy_key"
  }

  provisioner "remote-exec" {
    inline = [
      "sudo mkdir -p /etc/secrets",
      "sudo mv /tmp/age.txt /etc/secrets/age.txt",
      "sudo mv /tmp/deploy_key /etc/secrets/deploy_key",
      "sudo chown root:root /etc/secrets/*",
      "sudo chmod 600 /etc/secrets/*",
      "sudo systemctl start sync.service"
    ]
  }
}
