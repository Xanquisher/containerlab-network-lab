#!/usr/bin/env bash
# Fail the leaf1 -> spine1 link while server1 pings server2 continuously, and measure what happens.
# Expected: traffic keeps flowing over spine2 after a brief blip; when the link returns, both paths come back.
LAB=dc-fabric
cli() { printf 'enter candidate\n%s\ncommit now\n' "$2" | docker exec -i "clab-$LAB-$1" sr_cli >/dev/null 2>&1; }
paths() { docker exec "clab-$LAB-leaf1" sr_cli 'show network-instance default protocols bgp routes ipv4 prefix 192.168.20.0/24' | grep -o 'Received Paths: [0-9]*'; }

echo "before:    leaf1 -> 192.168.20.0/24: $(paths)"
docker exec "clab-$LAB-host1" ping -i 0.2 -c 150 192.168.20.10 > /tmp/failure-ping.txt 2>&1 &
PING=$!
sleep 8
echo ">>> shutting leaf1 ethernet-1/1 (the link to spine1)"
cli leaf1 'set / interface ethernet-1/1 admin-state disable'
sleep 12
echo "link down: leaf1 -> 192.168.20.0/24: $(paths)   (traffic should now use spine2 only)"
echo "           BGP sessions on leaf1: $(docker exec clab-$LAB-leaf1 sr_cli 'show network-instance default protocols bgp neighbor' | grep -c ' established ') established"
echo ">>> restoring the link"
cli leaf1 'set / interface ethernet-1/1 admin-state enable'
wait $PING
start=$(date +%s)
for i in $(seq 1 60); do [ "$(paths)" = 'Received Paths: 2' ] && break; sleep 2; done
echo "restored:  leaf1 -> 192.168.20.0/24: $(paths)   (second path back $(( $(date +%s) - start )) s after the ping test ended; BGP session re-establishment takes under a minute)"
grep -E 'packets transmitted' /tmp/failure-ping.txt
sent=$(grep -oE '^[0-9]+ packets transmitted' /tmp/failure-ping.txt | cut -d' ' -f1)
recv=$(grep -oE '[0-9]+ (packets )?received' /tmp/failure-ping.txt | head -1 | cut -d' ' -f1)
lost=$((sent - recv)); echo "packets lost during the failure and recovery: $lost of $sent"
[ "$lost" -lt $((sent / 4)) ] && echo "RESULT: PASS (the fabric kept forwarding through the link failure)" || { echo "RESULT: FAIL (too much loss)"; exit 1; }
