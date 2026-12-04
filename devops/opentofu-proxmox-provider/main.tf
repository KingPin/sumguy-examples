provider "proxmox" {
  endpoint  = var.proxmox_endpoint
  api_token = var.proxmox_api_token
  insecure  = var.proxmox_insecure
}

resource "proxmox_download_file" "ubuntu_noble" {
  content_type = "import"
  datastore_id = var.image_datastore
  node_name    = var.node_name
  url          = "https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img"
  # Import content needs a .qcow2, .raw or .vmdk extension, so rename on download.
  file_name = "noble-server-cloudimg-amd64.qcow2"
  # Do not re-download when Ubuntu publishes a new "current" image.
  overwrite = false
}

resource "proxmox_virtual_environment_vm" "vm" {
  for_each = var.vms

  name      = each.key
  node_name = var.node_name
  vm_id     = each.value.vm_id
  tags      = ["opentofu"]

  # Cloud images ship without qemu-guest-agent. Leave this false until
  # the guest installs and starts it (see the article).
  agent {
    enabled = false
  }
  stop_on_destroy = true

  cpu {
    cores = each.value.cores
    type  = "x86-64-v2-AES"
  }

  memory {
    dedicated = each.value.memory
  }

  disk {
    datastore_id = var.vm_datastore
    import_from  = proxmox_download_file.ubuntu_noble.id
    interface    = "scsi0"
    size         = each.value.disk_size
  }

  initialization {
    datastore_id = var.vm_datastore

    ip_config {
      ipv4 {
        address = each.value.address
        gateway = var.gateway
      }
    }

    user_account {
      username = "ubuntu"
      keys     = [var.ssh_public_key]
    }
  }

  network_device {
    bridge = "vmbr0"
  }

  operating_system {
    type = "l26"
  }

  lifecycle {
    prevent_destroy = false # flip to true once a VM holds data you care about
    ignore_changes  = [tags]
  }
}
