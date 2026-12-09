#!/usr/bin/env bash
# Checks the fabric end to end and prints PASS/FAIL. Run after: deploy + configure (wait about 1 minute for BGP).
LAB=dc-fabric
pass=0; fail=0
check() { local d="$1"; shift; if "$@" >/dev/null 2>&1; then echo "PASS  $d"; pass=$((pass+1)); else echo "FAIL  $d"; fail=$((fail+1)); fi; }
cli() { docker exec "clab-$LAB-$1" sr_cli "$2" 2>&1; }

check "all 6 lab nodes are running"                bash -c "for n in spine1 spine2 leaf1 leaf2 host1 host2; do test \"\$(docker inspect -f {{.State.Running}} clab-$LAB-\$n)\" = true || exit 1; done"
for n in spine1 spine2 leaf1 leaf2; do
  check "$n: both BGP sessions are established"   bash -c "test \$(docker exec clab-$LAB-$n sr_cli 'show network-instance default protocols bgp neighbor' | grep -c ' established ') -eq 2"
done
check "leaf1 has 2 equal-cost paths to server2's subnet (ECMP)" bash -c "docker exec clab-$LAB-leaf1 sr_cli 'show network-instance default protocols bgp routes ipv4 prefix 192.168.20.0/24' | grep -q 'Received Paths: 2'"
check "leaf2 has 2 equal-cost paths to server1's subnet (ECMP)" bash -c "docker exec clab-$LAB-leaf2 sr_cli 'show network-instance default protocols bgp routes ipv4 prefix 192.168.10.0/24' | grep -q 'Received Paths: 2'"
check "spine routes to leaf loopbacks are learned"  bash -c "docker exec clab-$LAB-spine1 sr_cli 'show network-instance default protocols bgp routes ipv4 prefix 10.255.0.12/32' | grep -q 'Received Paths: 1'"
check "leaf1 can ping leaf2's loopback"           bash -c "docker exec clab-$LAB-leaf1 sr_cli 'ping 10.255.0.12 network-instance default -c 2' | grep -q ' 0% packet loss'"
check "server1 -> server2 ping, no loss"          bash -c "docker exec clab-$LAB-host1 ping -c 5 -W 2 192.168.20.10 | grep -q ' 0% packet loss'"
check "server2 -> server1 ping, no loss"          bash -c "docker exec clab-$LAB-host2 ping -c 5 -W 2 192.168.10.10 | grep -q ' 0% packet loss'"
check "server1 -> server2 crosses leaf, spine, leaf (3 router hops)" bash -c "test \$(docker exec clab-$LAB-host1 traceroute -n -w 2 -m 6 192.168.20.10 | grep -cE '^ *[0-9]+ +(10|192)\.') -eq 4"
echo; echo "Result: $pass passed, $fail failed"; [ "$fail" -eq 0 ]
