# Lesson 4: Verify the network and trace packets

## Scenario
A change is not finished until you have proof it works. You will test reachability from the servers, trace the path packets take, watch load sharing across both spines, and capture packets.

## Concept
- **Prove it three ways:** control plane (BGP sessions and routes), data plane (ping and traceroute), and packets on the wire (tcpdump).
- **ECMP** hashes each flow (source/destination IP and port) to one of the equal paths, so one flow stays on one path (no reordering) while many flows spread out.
- **traceroute** shows each router hop by sending packets with increasing TTL.

## Do it
```bash
make verify                                   # 12 automated checks, PASS/FAIL
docker exec clab-dc-fabric-host1 ping -c 4 192.168.20.10          # server1 -> server2
docker exec clab-dc-fabric-host1 traceroute -n 192.168.20.10      # hop 1 leaf1, hop 2 a spine, hop 3 leaf2
```
Notice in the traceroute that hop 2 can show **both** spines (10.0.0.0 and 10.0.0.4): the probes use different source ports, so the flows hash to different paths. That is ECMP, visible.

Watch real traffic on the wire. Open two terminals:
```bash
# terminal A: capture on the cable between leaf1 and server1
docker exec clab-dc-fabric-host1 tcpdump -ni eth1 icmp
# terminal B:
docker exec clab-dc-fabric-host1 ping -c 3 192.168.20.10
```
Now try to capture the same ping **inside a router**, on a fabric link (SR Linux keeps its data-plane interfaces in a network namespace called `srbase-default`, and each is named like `e1-1.0`):
```bash
# terminal A: capture on spine1's port towards leaf1, while a ping runs in terminal B
docker exec clab-dc-fabric-spine1 ip netns exec srbase-default tcpdump -ni e1-1.0 icmp
# terminal B:
docker exec clab-dc-fabric-host1 ping -c 10 192.168.20.10
```
**You will see nothing** (in testing: 0 packets on both spines), even though the ping succeeds. That is a real and useful lesson: a router's forwarding hardware (here, its software datapath) handles transit traffic itself, so the kernel interfaces you can capture on only show traffic addressed *to* the router (BGP, ping to its own address). On a physical switch it is the same: you do not tcpdump a Linux interface to see what a switch forwards. Network teams use **port mirroring (SPAN)** or capture on the servers, as above.

Compare the interface counters on both spines before and after a burst of traffic instead. A single ping is one flow and takes one path; `traceroute` sends probes from many source ports and spreads over both:
```bash
docker exec clab-dc-fabric-spine1 sr_cli "info from state interface ethernet-1/1 statistics" | grep -E "in-packets|out-packets"
docker exec clab-dc-fabric-spine2 sr_cli "info from state interface ethernet-1/1 statistics" | grep -E "in-packets|out-packets"
for i in $(seq 1 15); do docker exec clab-dc-fabric-host1 traceroute -n -q 5 192.168.20.10 >/dev/null; done
# run the two counter commands again: the counters on the spine ports have moved
```

## Check yourself
1. What three levels of proof do you gather for a network change?
2. Why does one TCP flow always take the same path, while many flows use both?
3. What does the second hop of the traceroute tell you?
4. Which command shows the BGP routes for one prefix and how many paths are used?

## Your turn
Use `docker exec clab-dc-fabric-host1 iperf3 --help | head` and the server on host2 (`docker exec -d clab-dc-fabric-host2 iperf3 -s`) to push a few seconds of TCP traffic between the servers (`iperf3 -c 192.168.20.10 -P 4 -t 5`). The throughput on a software lab depends entirely on your PC, so do not read much into the number. Instead note which spine interface counters moved, and write two sentences in `docs/learning-log.md` on why.
