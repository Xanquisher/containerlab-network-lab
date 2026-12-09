#!/usr/bin/env bash
# Network fault drills. Inject a fault, find it from the symptoms, fix it, and prove it with scripts/verify.sh.
#   bash scripts/drills.sh break N     inject drill N (1-5)
#   bash scripts/drills.sh fix N       undo it (use after you have solved it, or to give up)
# Do NOT read the break_N functions if you want a real challenge.
LAB=dc-fabric
cfg() { printf 'enter candidate\n%s\ncommit now\n' "$2" | docker exec -i "clab-$LAB-$1" sr_cli >/dev/null 2>&1; }
BGP="set / network-instance default protocols bgp"

break_1() { cfg leaf2 "$BGP neighbor 10.0.0.2 peer-as 65099"; }
fix_1()   { cfg leaf2 "$BGP neighbor 10.0.0.2 peer-as 65000"; }

break_2() { cfg leaf1 "set / interface ethernet-1/3 admin-state disable"; }
fix_2()   { cfg leaf1 "set / interface ethernet-1/3 admin-state enable"; }

break_3() { cfg spine2 "delete / interface ethernet-1/2 subinterface 0 ipv4 address 10.0.0.6/31
set / interface ethernet-1/2 subinterface 0 ipv4 address 10.0.0.9/31"; }
fix_3()   { cfg spine2 "delete / interface ethernet-1/2 subinterface 0 ipv4 address 10.0.0.9/31
set / interface ethernet-1/2 subinterface 0 ipv4 address 10.0.0.6/31"; }

break_4() { cfg leaf2 "set / routing-policy policy reject-all default-action policy-result reject
$BGP group fabric export-policy [ reject-all ]"; }
fix_4()   { cfg leaf2 "$BGP group fabric export-policy [ export-local ]"; }

break_5() { docker exec "clab-$LAB-host2" ip route del 192.168.0.0/16 >/dev/null 2>&1; }
fix_5()   { docker exec "clab-$LAB-host2" ip route add 192.168.0.0/16 via 192.168.20.1 dev eth1 >/dev/null 2>&1; }

case "$1" in
  break|fix) "$1_$2" ;;
  *) sed -n 2,6p "$0"; exit 1 ;;
esac
