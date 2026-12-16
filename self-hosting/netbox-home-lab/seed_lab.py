#!/usr/bin/env python3
"""Seed a small home lab into NetBox. Safe to re-run: every object is get-or-create."""
import os

import pynetbox

nb = pynetbox.api(os.environ.get("NETBOX_URL", "http://127.0.0.1:8000"),
                  token=os.environ["NETBOX_TOKEN"])


def get_or_create(endpoint, lookup, **extra):
    obj = endpoint.get(**lookup)
    return obj or endpoint.create({**lookup, **extra})


site = get_or_create(nb.dcim.sites, {"slug": "home-lab"}, name="Home Lab", status="active")
role_srv = get_or_create(nb.dcim.device_roles, {"slug": "server"}, name="Server", color="2196f3")
role_net = get_or_create(nb.dcim.device_roles, {"slug": "network"}, name="Network", color="4caf50")
generic = get_or_create(nb.dcim.manufacturers, {"slug": "generic"}, name="Generic")
mini_pc = get_or_create(nb.dcim.device_types, {"slug": "mini-pc"}, model="Mini PC", manufacturer=generic.id)
switch_t = get_or_create(nb.dcim.device_types, {"slug": "8-port-switch"}, model="8-port switch", manufacturer=generic.id)

vlan = get_or_create(nb.ipam.vlans, {"vid": 10, "site_id": site.id}, name="servers", site=site.id)
prefix = get_or_create(nb.ipam.prefixes, {"prefix": "192.168.10.0/24"},
                       vlan=vlan.id, status="active", description="Server VLAN")

# Record the router first, or available_ips hands out .1 as "free".
get_or_create(nb.ipam.ip_addresses, {"address": "192.168.10.1/24"},
              description="gateway (router)")

devices = [
    ("pve-01", role_srv, mini_pc, "192.168.10.11/24"),
    ("nas-01", role_srv, mini_pc, "192.168.10.20/24"),
    ("sw-core", role_net, switch_t, "192.168.10.2/24"),
]
for name, role, dtype, address in devices:
    dev = get_or_create(nb.dcim.devices, {"name": name, "site_id": site.id},
                        site=site.id, role=role.id, device_type=dtype.id, status="active")
    iface = get_or_create(nb.dcim.interfaces, {"device_id": dev.id, "name": "eth0"}, device=dev.id, type="1000base-t")
    ip = get_or_create(nb.ipam.ip_addresses, {"address": address},
                       assigned_object_type="dcim.interface", assigned_object_id=iface.id)
    if not dev.primary_ip4:
        dev.update({"primary_ip4": ip.id})
    print(f"{name:8} {address}")
