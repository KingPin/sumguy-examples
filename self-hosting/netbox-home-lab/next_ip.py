#!/usr/bin/env python3
"""Reserve the next free IP in a prefix. Usage: next_ip.py 192.168.10.0/24 "new-vm"."""
import os
import sys

import pynetbox

nb = pynetbox.api(os.environ.get("NETBOX_URL", "http://127.0.0.1:8000"),
                  token=os.environ["NETBOX_TOKEN"])

prefix = nb.ipam.prefixes.get(prefix=sys.argv[1])
ip = prefix.available_ips.create({"description": sys.argv[2], "status": "reserved"})
print(ip.address)
