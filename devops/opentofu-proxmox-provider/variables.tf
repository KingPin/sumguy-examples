variable "proxmox_endpoint" {
  type        = string
  description = "Proxmox API URL, for example https://pve.example.lan:8006/"
}

variable "proxmox_api_token" {
  type        = string
  sensitive   = true
  description = "Full token string: user@realm!tokenid=secret. Set it with TF_VAR_proxmox_api_token."
}

variable "proxmox_insecure" {
  type        = bool
  default     = false
  description = "Skip TLS verification. Only for a self-signed lab certificate."
}

variable "state_passphrase" {
  type        = string
  sensitive   = true
  description = "Passphrase for state and plan encryption. Set it with TF_VAR_state_passphrase."

  validation {
    condition     = length(var.state_passphrase) >= 16
    error_message = "The passphrase must be at least 16 characters."
  }
}

variable "node_name" {
  type    = string
  default = "pve"
}

variable "image_datastore" {
  type        = string
  default     = "local"
  description = "Datastore that holds the downloaded cloud image. It needs the Import content type enabled."
}

variable "vm_datastore" {
  type        = string
  default     = "local-lvm"
  description = "Datastore for VM disks and the cloud-init drive."
}

variable "ssh_public_key" {
  type        = string
  description = "Public key injected through cloud-init, for example: ssh-ed25519 AAAA... you@laptop"
}

variable "gateway" {
  type    = string
  default = "192.168.1.1"
}

variable "vms" {
  type = map(object({
    vm_id     = number
    cores     = number
    memory    = number
    disk_size = number
    address   = string
  }))
  description = "One entry per VM. The map key becomes the VM name."
}
