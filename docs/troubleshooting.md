# Troubleshooting log

## SR Linux: "Setting permissions for file '/etc/opt/srlinux/config.tmp' failed [Operation not permitted]"
**When:** `containerlab deploy` from a repo stored on a Windows drive under WSL2 (`/mnt/c/...`).
**Cause:** Containerlab creates a per-node directory next to the topology file and bind-mounts it as the router's config directory. A Windows drive (drvfs/9p) cannot apply Linux ownership and permissions, so the router's first commit fails.
**Fix:** put the lab directory on the Linux filesystem: `CLAB_LABDIR_BASE=$HOME/.clab-labs`. `scripts/clab.sh` does this automatically when the current directory is under `/mnt/`.

## `sr_cli`: "Unknown token 'maximum-paths'"
Release 26.x configures ECMP per BGP type: `afi-safi ipv4-unicast multipath ebgp maximum-paths 2`. Check syntax with `?` in the CLI and pin the image tag when you need exact reproducibility.

## BGP neighbours show `active` right after configuration
Normal. Sessions need about a minute (the connect-retry timer). `scripts/verify.sh` is meant to be run after waiting.

## `show network-instance default route-table ...` has no sub-commands
In this release use the BGP route views instead: `show network-instance default protocols bgp routes ipv4 prefix <prefix>` (it prints the number of received and used paths), or `info from state ...` for raw state.

## tcpdump on the router's data-plane interface shows nothing
Confirmed by test: with pings succeeding, `tcpdump -ni e1-1.0` inside `srbase-default` and `tcpdump -ni e1-1-0` in the container both captured 0 packets. The router forwards transit traffic in its own datapath. Capture on the server side instead: `docker exec clab-dc-fabric-host1 tcpdump -ni eth1 icmp`.

## `make verify` counts 10 containers, not 6
Containerlab adds a small `-netns` helper container for each SR Linux router. `verify.sh` checks the six real nodes by name.
