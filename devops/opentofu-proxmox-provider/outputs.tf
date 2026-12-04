output "vm_ids" {
  value = { for name, vm in proxmox_virtual_environment_vm.vm : name => vm.vm_id }
}

output "ssh_commands" {
  value = {
    for name, cfg in var.vms :
    name => "ssh ubuntu@${split("/", cfg.address)[0]}"
  }
}
