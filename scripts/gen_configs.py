#!/usr/bin/env python3
"""Render the SR Linux CLI configuration for every router from ONE data model (the FABRIC dict below).
Change the model, regenerate, push: the same workflow network automation teams use. Standard library only.

    python3 scripts/gen_configs.py            # writes configs/<node>.cli
"""
import pathlib

SPINE_ASN = 65000
# node -> its settings. links: local port -> (peer name, local /31 address, peer address)
FABRIC = {
    "spine1": {"asn": SPINE_ASN, "lo": "10.255.0.1", "role": "spine", "ports": {
        "ethernet-1/1": ("leaf1", "10.0.0.0/31", "10.0.0.1", 65001),
        "ethernet-1/2": ("leaf2", "10.0.0.2/31", "10.0.0.3", 65002)}},
    "spine2": {"asn": SPINE_ASN, "lo": "10.255.0.2", "role": "spine", "ports": {
        "ethernet-1/1": ("leaf1", "10.0.0.4/31", "10.0.0.5", 65001),
        "ethernet-1/2": ("leaf2", "10.0.0.6/31", "10.0.0.7", 65002)}},
    "leaf1": {"asn": 65001, "lo": "10.255.0.11", "role": "leaf", "server": ("ethernet-1/3", "192.168.10.1/24"), "ports": {
        "ethernet-1/1": ("spine1", "10.0.0.1/31", "10.0.0.0", SPINE_ASN),
        "ethernet-1/2": ("spine2", "10.0.0.5/31", "10.0.0.4", SPINE_ASN)}},
    "leaf2": {"asn": 65002, "lo": "10.255.0.12", "role": "leaf", "server": ("ethernet-1/3", "192.168.20.1/24"), "ports": {
        "ethernet-1/1": ("spine1", "10.0.0.3/31", "10.0.0.2", SPINE_ASN),
        "ethernet-1/2": ("spine2", "10.0.0.7/31", "10.0.0.6", SPINE_ASN)}},
}


def render(name, n):
    c = []
    add = c.append
    add("enter candidate")
    add("# --- interfaces")
    for port, (peer, addr, _peer_addr, _asn) in n["ports"].items():
        add(f"set / interface {port} admin-state enable")
        add(f"set / interface {port} description to-{peer}")
        add(f"set / interface {port} subinterface 0 ipv4 admin-state enable")
        add(f"set / interface {port} subinterface 0 ipv4 address {addr}")
    if "server" in n:
        port, addr = n["server"]
        add(f"set / interface {port} admin-state enable")
        add(f"set / interface {port} description to-server")
        add(f"set / interface {port} subinterface 0 ipv4 admin-state enable")
        add(f"set / interface {port} subinterface 0 ipv4 address {addr}")
    add("set / interface lo0 subinterface 0 ipv4 admin-state enable")
    add(f"set / interface lo0 subinterface 0 ipv4 address {n['lo']}/32")
    add("# --- put everything in the default network instance (the global routing table)")
    for port in n["ports"]:
        add(f"set / network-instance default interface {port}.0")
    if "server" in n:
        add(f"set / network-instance default interface {n['server'][0]}.0")
    add("set / network-instance default interface lo0.0")
    add("# --- routing policies: leaves advertise only their own (local) routes; spines pass everything on")
    add("set / routing-policy policy export-local statement 10 match protocol local")
    add("set / routing-policy policy export-local statement 10 action policy-result accept")
    add("set / routing-policy policy accept-all default-action policy-result accept")
    add("# --- eBGP underlay")
    bgp = "set / network-instance default protocols bgp"
    add(f"{bgp} admin-state enable")
    add(f"{bgp} autonomous-system {n['asn']}")
    add(f"{bgp} router-id {n['lo']}")
    add(f"{bgp} ebgp-default-policy import-reject-all false")
    add(f"{bgp} ebgp-default-policy export-reject-all false")
    add(f"{bgp} afi-safi ipv4-unicast admin-state enable")
    add(f"{bgp} afi-safi ipv4-unicast multipath ebgp maximum-paths 2")
    add(f"{bgp} afi-safi ipv4-unicast multipath allow-multiple-as true")
    group = "fabric"
    export = "export-local" if n["role"] == "leaf" else "accept-all"
    add(f"{bgp} group {group} export-policy [ {export} ]")
    add(f"{bgp} group {group} import-policy [ accept-all ]")
    for _port, (_peer, _addr, peer_ip, peer_asn) in n["ports"].items():
        add(f"{bgp} neighbor {peer_ip} peer-group {group}")
        add(f"{bgp} neighbor {peer_ip} peer-as {peer_asn}")
    add("commit now")
    return "\n".join(c) + "\n"


if __name__ == "__main__":
    out = pathlib.Path(__file__).resolve().parent.parent / "configs"
    out.mkdir(exist_ok=True)
    for name, node in FABRIC.items():
        (out / f"{name}.cli").write_text(render(name, node), newline="\n")
        print(f"wrote configs/{name}.cli")
