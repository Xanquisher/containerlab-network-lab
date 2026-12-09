# Lesson 7: Network on-call drills

## Scenario
Tickets arrive: "server2 is unreachable", "half our traffic is slow". For each drill a fault is injected into the fabric; you find it with the commands from the earlier lessons, fix it, and prove it with `make verify`.

## The method (always the same)
1. **Scope it:** which servers, which direction? Ping both ways (`host1 -> host2`, `host2 -> host1`).
2. **Check the underlay:** `show network-instance default protocols bgp neighbor` on every router: any session not `established`?
3. **Check routes:** `... bgp routes ipv4 prefix <subnet>`: does the route exist, and with how many paths?
4. **Check interfaces:** `show interface brief`: up/down, addresses.
5. **Check the server side:** `docker exec clab-dc-fabric-hostN ip addr / ip route`.
6. **Fix one thing, then re-verify.**

## Drills
```bash
bash scripts/drills.sh break N     # inject drill N
make verify                        # watch checks fail
# ... investigate ...
bash scripts/drills.sh fix N       # only when you have solved it or given up
```
| # | Ticket | Where to start | Notes |
|---|---|---|---|
| 1 | "leaf2 has lost one of its uplinks" | BGP neighbour table on leaf2 and spine1 | Look at the session state and the Peer-AS column |
| 2 | "server1 is offline" | Pings from server1; leaf1 interface status | Is the problem the server, the cable, or the port? |
| 3 | "capacity on leaf2 dropped by half, but no alarm" | BGP neighbours on spine2 and leaf2; interface addresses | The link shows **up** on both ends, yet a BGP session is stuck. Compare the addresses on both ends of the cable with the addressing table in Lesson 2. It takes about 20 seconds for the fault to show; recovery after the fix takes about a minute |
| 4 | "server1 cannot reach server2 but all links are up" | Routes: does leaf1 learn 192.168.20.0/24? Then look at what leaf2 *advertises* (policy) | All sessions are `established`: this is a policy problem, not a link problem |
| 5 | "server2 cannot talk to anyone, the network team says all routers are healthy" | The server itself: `ip route` on host2 | Routers can be perfect and the fault on the server |

Hints are deliberately short. Write the root cause for each in `docs/learning-log.md` in one sentence, in the form "X was wrong, which caused Y, found by Z".

## Check yourself
1. Drill 4: all BGP sessions are up but traffic fails. What kinds of fault produce that?
2. In drill 3 the link was "up" the whole time. Why is "interface up" not proof that the link works, and what would you check first?
3. In which drills did the routers' own tables show the problem, and in which did they not?
4. Which single command gives the best first overview of fabric health?

## Your turn
Add drill 6 to `scripts/drills.sh` (for example: an MTU mismatch, or a wrong subnet mask on a server link), add its fix, and extend `selftest-drills.sh` to cover it.
