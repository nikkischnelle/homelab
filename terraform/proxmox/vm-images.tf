resource "proxmox_download_file" "flatcar_beta_image" {
  for_each = local.nodes

  content_type = "import"
  datastore_id = each.value.storage.image
  node_name    = each.value.name
  url          = "https://beta.release.flatcar-linux.net/amd64-usr/current/flatcar_production_proxmoxve_image.img"
  file_name    = "flatcar_production_proxmoxve_image_beta.qcow2"
}
