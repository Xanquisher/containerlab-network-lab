# Containerlab Network Lab: Leaf-Spine Data Center Fabric

A small data-center network built from real router software: two spines, two leaves and two servers running **Nokia SR Linux** with an **eBGP underlay** and ECMP load sharing, created in minutes with Containerlab. Configurations are generated from one data model and pushed by script. You test reachability, trace packets, fail a link under traffic, and troubleshoot five injected faults. Seven lessons teach it step by step.

```mermaid
flowchart TB
    S1["spine1<br/>AS 65000<br/>lo 10.255.0.1"]
    S2["spine2<br/>AS 65000<br/>lo 10.255.0.2"]
    L1["leaf1<br/>AS 65001<br/>lo 10.255.0.11"]
    L2["leaf2<br/>AS 65002<br/>lo 10.255.0.12"]
    H1["server1<br/>192.168.10.10/24"]
    H2["server2<br/>192.168.20.10/24"]
    S1 ---|"10.0.0.0/31"| L1
    S1 ---|"10.0.0.2/31"| L2
    S2 ---|"10.0.0.4/31"| L1
    S2 ---|"10.0.0.6/31"| L2
    L1 --- H1
    L2 --- H2
```

## Problem / scenario
A data center network must connect servers with predictable latency, grow by adding switches, and keep working when a link or a spine fails. The standard design is a **leaf-spine (Clos) fabric** running **eBGP** (RFC 7938). Before any change touches production, engineers rehearse it on a lab copy. This project is that lab, with the automation and tests a real team would build around it.

## What this project contains
| Part | Where | What it shows |
|---|---|---|
| Topology as code | `topology/dc-fabric.clab.yml` | 6 nodes and 6 links in one file; management network |
| Source of truth + generator | `scripts/gen_configs.py` | Every ASN, address and link in one dictionary; renders each router's config |
| Generated configs | `configs/*.cli` | The exact SR Linux CLI for each router (committed so you can read them) |
| Push | `scripts/configure.sh` | Applies configs through each router's own CLI |
| Verification | `scripts/verify.sh` | 12 checks: BGP sessions, ECMP, loopback reachability, server-to-server ping, 3-router-hop path |
| Failure test | `scripts/failure-test.sh` | Fails a spine link under continuous traffic, measures loss and recovery |
| Fault drills | `scripts/drills.sh` + `selftest-drills.sh` | 5 injected faults with an automated self-test |
| Lessons | `lessons/01..07` | Concept, commands, break/fix, questions, "Your turn" tasks |

## How to reproduce
Prerequisites: Linux, or Windows with WSL2 + Ubuntu, with **Docker Engine** and about 8 GB free RAM and 10 GB disk. Tested on Ubuntu 26.04 under WSL2 (10 GB for WSL2), Docker Engine 29.10, Containerlab 0.83 and Nokia SR Linux 26.7.2. No root is needed: `scripts/clab.sh` runs Containerlab in its official container, or uses an installed `containerlab` binary if you have one ([install guide](https://containerlab.dev/install/)).

```bash
git clone https://github.com/Xanquisher/containerlab-network-lab.git
cd containerlab-network-lab
make deploy          # 6 nodes; the first run downloads about 3.5 GB of images
make configure       # push the generated configs
sleep 75             # BGP sessions need about a minute
make verify          # 12 checks
make failure-test    # shut a spine link under traffic
make destroy         # free the memory (the routers use about 5 GB while running)
```
Or all at once: `make up`.

**WSL2 note:** keep the repo on the Linux filesystem (for example `~/containerlab-network-lab`) if you can. If it lives on a Windows drive (`/mnt/c/...`), `scripts/clab.sh` automatically stores the per-node files in `~/.clab-labs`, because SR Linux cannot commit its configuration on a Windows drive ("Operation not permitted").

> **No `make` installed?** Each `make` target is one short command. Open the `Makefile`, copy the line under the target you want, and run it. Install `make` with `sudo apt install make` (Ubuntu) if you prefer.

To learn: follow [lessons/](lessons/) in order.

## Results / verification
Measured from a completely fresh deploy (destroy, deploy, configure, wait 75 s):

```
bash scripts/verify.sh            12 passed, 0 failed
  6 nodes running; all 4 routers have both BGP sessions established; leaf1 and leaf2 each have 2 equal-cost
  paths to the other server's subnet (ECMP); spine learns leaf loopbacks; leaf-to-leaf loopback ping;
  server1 <-> server2 ping with no loss; path crosses leaf, spine, leaf

bash scripts/failure-test.sh      PASS
  before:    leaf1 -> 192.168.20.0/24: Received Paths: 2
  link down: Received Paths: 1, 1 BGP session established (traffic via spine2 only)
  restored:  Received Paths: 2 (second path back 38 s after the test ended)
  150 packets sent during the failure and recovery, 150 received: 0 lost

bash scripts/selftest-drills.sh   5 recovered, 0 problems
  wrong peer AS, shut server port, wrong link address, rejecting export policy, missing server route
```
Throughput and latency in a software lab say nothing about real hardware.

## What I learned
- On WSL2 with the repo on a Windows drive, SR Linux fails its first commit (`Operation not permitted` on `/etc/opt/srlinux/config.tmp`) because file permissions cannot be set there. Fix: keep the lab directory on the Linux filesystem (`CLAB_LABDIR_BASE`).
- SR Linux CLI details change between releases (multipath became `multipath ebgp maximum-paths 2`; `show ... route-table` commands differ). Pinning the image version and testing every command matters.
- BGP sessions need about a minute after configuration before they establish; checks must wait, not fail instantly.
- "Interface up" is not "link works": after replacing one end's address of a link, both ports stay up but the BGP session cannot re-form. Adding a second wrong address changed nothing, because SR Linux allows several addresses per interface; the fault had to *replace* the right one.
- Packets *forwarded* by an SR Linux router are not visible with `tcpdump` on its interfaces (0 packets captured while pings succeeded); only traffic addressed to the router is. Capture on the servers, or use port mirroring on real hardware.
- Generating all router configs from one model removes the class of mistakes that come from typing them separately.

## Not covered / honest limits
- Underlay only: no EVPN-VXLAN overlay, no multi-tenancy (VRFs), no BFD, no authentication on BGP sessions.
- One data model in a Python dict, not a full source-of-truth system (NetBox, Nautobot) and no telemetry/gNMI streaming.
- The push script is additive (it applies `set` commands but does not remove configuration that is no longer in the model).
- A software lab: throughput and latency numbers say nothing about real hardware.
- Only SR Linux is used. Arista cEOS or other vendors need their own image download and different syntax.

## Notes
Compare with the author's earlier [VyOS and Ansible lab](https://github.com/Xanquisher/vyos-ansible-network-automation-lab), which automates a small routed network with Ansible.

## License
MIT. See [LICENSE](LICENSE).
