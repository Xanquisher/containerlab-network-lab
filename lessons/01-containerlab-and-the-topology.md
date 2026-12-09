# Lesson 1: Containerlab and the topology file

## Scenario
Before a data center change goes live, network engineers test it on a copy of the network. Buying switches for a lab is expensive; **Containerlab** builds the copy from software in minutes. You will describe a whole fabric in one YAML file, start it with one command, and log in to real router operating systems.

## Concept
- **Containerlab** reads a topology file and creates containers, joins them with virtual cables (veth pairs), and gives every node a management address. A router is just a container running a real network operating system.
- **Nokia SR Linux** is a modern data-center NOS used in production fabrics. The image here is the real software, not a simulator of its CLI. You are learning a transferable skill: other vendors (Arista EOS, Cisco NX-OS, Juniper) differ in syntax but not in concepts.
- A **topology file** has `nodes` (what runs) and `links` (what connects to what), like a cabling diagram you can execute.
- **Management network:** `172.30.50.0/24`, separate from the data plane, like the out-of-band management network in a real data center.

## Do it
```bash
cat topology/dc-fabric.clab.yml            # read it: 4 routers, 2 servers, 6 cables
make deploy                                # start everything (first run downloads the images, several minutes)
docker ps --format '{{.Names}}'            # the nodes, plus a small "-netns" helper container per router
bash scripts/clab.sh inspect -t topology/dc-fabric.clab.yml     # a table of nodes and management IPs
docker exec -it clab-dc-fabric-leaf1 sr_cli      # open the router CLI (type "exit" to leave)
```
Inside the SR Linux CLI try: `show version`, `show interface brief`, `info from running /system name`, `?` (help), and Tab for completion. Notice the router has no configuration yet apart from its management interface. In the next lessons you will build it.

## Check yourself
1. What is the difference between a container and the router that runs inside it?
2. What does a `links` entry represent physically?
3. Why is the management network separate from the data plane?
4. What would you change in the YAML to add a third leaf? (You will do this in Lesson 6.)

## Your turn
Run `docker exec clab-dc-fabric-host1 ip addr` and `docker exec clab-dc-fabric-host1 ip route`, and explain in `docs/learning-log.md` which interface is the management one and which faces the leaf.
