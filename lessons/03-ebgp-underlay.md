# Lesson 3: Configure the eBGP underlay

## Scenario
The routers are running but empty. You will configure them the way an engineer would: interfaces, addresses, routing policy, then BGP. Rather than typing 90 lines per router by hand, you render them from the model and push them through each router's own CLI.

## Concept
- **SR Linux configuration model:** you work in a **candidate** configuration (`enter candidate`), make changes with `set`, then `commit now`. Nothing happens until the commit, and a failed commit changes nothing. `info` shows the config, `diff` shows pending changes, `rollback` undoes.
- **Routing policy:** by default eBGP in SR Linux reject/accept behaviour depends on configured policies. Here leaves export only their *local* routes (their own loopback, link subnets and server subnet) and spines pass everything on, with explicit policies, so nothing is advertised by accident.
- **Multipath:** `multipath ebgp maximum-paths 2` lets a leaf install both spine paths. `allow-multiple-as true` is needed because the two paths come from different neighbours that look like different ASes to BGP's best-path rules.
- **Idempotency:** pushing the same config twice must be harmless, a habit from the Ansible work in the Linux lab.

## Do it
```bash
cat configs/spine1.cli                 # read what a spine needs: 2 interfaces, loopback, 2 BGP neighbours
make configure                         # push all four configs
sleep 60                               # BGP sessions need about a minute to come up
docker exec clab-dc-fabric-spine1 sr_cli "show network-instance default protocols bgp neighbor"
```
`Established` with route counts means success. If you see `active`, the router is still trying to connect.

Explore the routers:
```bash
docker exec clab-dc-fabric-leaf1 sr_cli "show interface brief" | head -8
docker exec clab-dc-fabric-leaf1 sr_cli "info from running network-instance default protocols bgp"
docker exec clab-dc-fabric-leaf1 sr_cli "show network-instance default protocols bgp routes ipv4 summary"
docker exec clab-dc-fabric-leaf1 sr_cli "show network-instance default protocols bgp routes ipv4 prefix 192.168.20.0/24"
```
The last command shows two **paths** to server2's network (via 10.0.0.0 and 10.0.0.4), both `Best,Valid,Used`. Read the AS path: `[65000, 65002]` means "learned from the spine (65000), originated by leaf2 (65002)".

## Break it / fix it
1. In `scripts/gen_configs.py` change leaf2's `asn` to 65001, regenerate and push. Both leaves now share an AS: what happens to the routes between them, and why? (BGP loop prevention rejects routes with your own AS in the path.) Change it back.
2. Push the configs *before* the servers exist (`make configure` right after `deploy`): it still works because routers do not depend on servers. Now run `make configure` a second time: nothing changes. That is idempotency.

## Check yourself
1. What is the difference between the candidate and running configuration?
2. What does `commit now` do and what happens if the commit fails?
3. How do you know both spine paths are in use on a leaf?
4. What does the AS path `[65000, 65002]` tell you?
5. Why must the config be generated from one model instead of typed per router?

## Your turn
Read `scripts/configure.sh` and explain in `docs/learning-log.md` how it detects a failed push, and one way it could be improved (hint: what if a router is still booting?).
