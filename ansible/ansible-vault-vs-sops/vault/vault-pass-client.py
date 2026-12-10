#!/usr/bin/env python3
"""Vault password client. Ansible calls it as: vault-pass-client.py --vault-id <label>
Swap the body for `pass show`, `op read`, `secret-tool lookup`, etc."""
import argparse, os, sys

p = argparse.ArgumentParser()
p.add_argument("--vault-id", default="default")
label = p.parse_args().vault_id

# Demo only: the password comes from a plain file next to this script.
# Real use: ask your password manager here, never a file in the repo.
path = os.path.join(os.path.dirname(os.path.abspath(__file__)), f".demo-pass-{label}")
try:
    sys.stdout.write(open(path).read())
except FileNotFoundError:
    sys.exit(f"no password for vault id {label!r}")
