#!/usr/bin/env python3
"""Print an Ansible INI inventory, grouped by device role, from NetBox."""
import os
from collections import defaultdict

import pynetbox

nb = pynetbox.api(os.environ.get("NETBOX_URL", "http://127.0.0.1:8000"),
                  token=os.environ["NETBOX_TOKEN"])

groups = defaultdict(list)
for dev in nb.dcim.devices.filter(status="active", has_primary_ip=True):
    host = str(dev.primary_ip4).split("/")[0]
    groups[dev.role.slug].append(f"{dev.name} ansible_host={host}")

for group, hosts in sorted(groups.items()):
    print(f"[{group}]")
    print("\n".join(sorted(hosts)), end="\n\n")
