# OpenTofu + Proxmox: VMs as Code

Declares a map of Ubuntu 24.04 cloud-image VMs on a Proxmox VE node with OpenTofu and the `bpg/proxmox` provider. One `tofu apply` downloads the image, creates the VMs with cloud-init (user, SSH key, static IP), and encrypts the state with OpenTofu's native state encryption.

Article: https://sumguy.com/opentofu-proxmox-provider/

## Files

| File | Purpose |
| --- | --- |
| `versions.tf` | OpenTofu version, provider pin (`~> 0.125.0`), state and plan encryption |
| `variables.tf` | Endpoint, token, passphrase, node, datastores, the `vms` map |
| `main.tf` | Provider, cloud image download, `for_each` VMs |
| `outputs.tf` | VM IDs and ready-made SSH commands |
| `terraform.tfvars.example` | Copy to `terraform.tfvars` and edit |
| `cloud-config-snippet.tf.example` | Optional: install qemu-guest-agent through a cloud-init snippet (needs SSH) |

## Prerequisites

- Proxmox VE 9.x (8.x works with limits per the provider docs).
- A Proxmox user and API token with the privileges the provider needs. See the article for the `pveum` commands.
- The `Import` content type enabled on the image datastore (Datacenter > Storage > Edit).
- OpenTofu 1.8 or newer (the example was tested with 1.13.11).

Tested versions: OpenTofu 1.13.11 and bpg/proxmox 0.125.1, with `tofu init` and `tofu validate` only. Not yet applied against a live node; written for Proxmox VE 9.x.

## Run it

```bash
cp terraform.tfvars.example terraform.tfvars   # edit endpoint, IPs, SSH key
export TF_VAR_proxmox_api_token='terraform@pve!provider=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx'
export TF_VAR_state_passphrase='a-long-random-passphrase'
tofu init
tofu plan
tofu apply
```

To rebuild one VM: `tofu apply -replace='proxmox_virtual_environment_vm.vm["web01"]'`.

## Notes

- `agent.enabled` is `false` because Ubuntu cloud images do not ship qemu-guest-agent. See `cloud-config-snippet.tf.example` for the enabled variant.
- `terraform.tfvars`, state files and `.terraform/` are gitignored. Never commit the token or the passphrase.
- The provider version is pinned to the 0.125 series. Provider minor versions below 1.0 can break compatibility.
