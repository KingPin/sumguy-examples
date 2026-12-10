# Ansible Vault vs SOPS for playbook secrets

Two small demo projects that do the same job with different tools: keep a database password, an API token, and a signing key encrypted in git, and use them in a playbook.

Companion to the article: https://sumguy.com/ansible-vault-vs-sops/

**Everything secret in this folder is demo-only.** The vault passwords (`vault/.demo-pass-*`), the age keys (`sops/demo-*-key.txt`), and every value they protect were generated for this kit and are public. Never reuse them. Generate your own before you put real data anywhere near these files.

## Layout

```text
vault/                     Ansible Vault half
  ansible.cfg              two vault IDs: dev and prod, both served by the client script
  vault-pass-client.py     password client script (called as: --vault-id <label>)
  group_vars/all/vars.yml        plain file that maps db_password -> vault_db_password
  group_vars/all/vault.yml       whole file encrypted, vault ID "dev"
  group_vars/all/signing.yml     one encrypt_string value, vault ID "prod"
  .gitattributes           textconv hook so `git diff` shows plaintext
  site.yml, templates/     playbook: prints derived facts, renders a file with no_log
sops/                      SOPS half
  .sops.yaml               creation_rules with an age recipient
  ansible.cfg              enables the community.sops vars plugin, points at the demo age key
  group_vars/all/secrets.sops.yaml   picked up by the vars plugin
  secrets/signing.sops.yaml          read with the community.sops.sops lookup
  demo-age-key.txt         demo private key (classic X25519)
  demo-teammate-key.txt    second demo key, used for the `sops updatekeys` exercise
  site.yml, templates/     same playbook shape as the vault half
```

## Prerequisites and tested versions

Tested December 2026 on Linux:

- ansible-core 2.22.1 (Ansible community package 15.1.0)
- SOPS 3.13.3
- community.sops collection 2.5.1 (`ansible-galaxy collection install community.sops`)
- age 1.4.0 (only needed to generate new keys)

The vault half needs only ansible-core. The sops half needs the `sops` binary on `PATH` and the collection.

Note on age 1.4.0: `age-keygen` now makes post-quantum hybrid keys by default (very long `age1pq1...` recipients). The demo keys were made with `age-keygen -pq=false` to keep `.sops.yaml` readable.

## Run the vault half

```bash
cd vault
ansible-playbook site.yml                 # decrypts with both vault IDs via the client script
ansible-vault view group_vars/all/vault.yml
# Rekey on a COPY of the kit: the client script has no password for newdev,
# so site.yml stops decrypting this file after a rekey.
ansible-vault rekey --vault-id dev@./vault-pass-client.py \
  --new-vault-id newdev@/path/to/new-password-file group_vars/all/vault.yml
```

Make your own encrypted string:

```bash
ansible-vault encrypt_string --encrypt-vault-id prod 'a-new-secret' --name vault_new_secret
```

To get readable `git diff` output, enable the textconv driver once per clone (git config is not versioned):

```bash
git config diff.ansible-vault.textconv "ansible-vault view"
```

## Run the sops half

```bash
cd sops
ansible-playbook site.yml                 # age key path comes from ansible.cfg
sops decrypt group_vars/all/secrets.sops.yaml   # needs SOPS_AGE_KEY_FILE=demo-age-key.txt
```

Add a teammate (the demo teammate key is already in the folder): put both recipients in `.sops.yaml`, then run:

```bash
export SOPS_AGE_KEY_FILE=demo-age-key.txt
sops updatekeys -y group_vars/all/secrets.sops.yaml
SOPS_AGE_KEY_FILE=demo-teammate-key.txt sops decrypt group_vars/all/secrets.sops.yaml
```

Rotate the data key: `sops rotate -i group_vars/all/secrets.sops.yaml`.

Both playbooks write a rendered file to `out/app.env`. Delete `out/` when you are done.
