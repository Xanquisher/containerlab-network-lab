# Lesson 5: Failure testing (what happens when a link dies?)

## Scenario
Someone trips over a cable, a transceiver fails, or a spine is rebooted for an upgrade. The business question is simple: *do users notice?* A leaf-spine fabric should survive a single link or spine failure with little or no impact. You will prove it, with numbers.

## Concept
- **Redundancy only counts if tested.** A design that has never been failed is a hope, not a fact.
- When a link goes down, the leaf removes that path from its ECMP set **immediately** (interface down is detected locally), and BGP withdraws the routes so the rest of the fabric converges.
- **Failure detection speed:** a clean link-down is detected immediately by the interface. A *silent* failure (the link stays up but stops forwarding, for example a faulty optic) is only noticed when the BGP hold timer expires (90 s by default), which is why production fabrics add **BFD** (sub-second detection). This lab does not configure BFD; it is listed under next steps.
- Measure with **continuous traffic** (a fast ping) and count lost packets.

## Do it
```bash
make failure-test
```
What the script does, so you can follow along:
1. Starts 150 pings, 5 per second, from server1 to server2 (about 30 seconds).
2. After 8 seconds shuts leaf1's port to spine1.
3. Shows leaf1 now has **1** path (via spine2) and **1** BGP session up.
4. Restores the link, waits for the second path to return, and reports packets lost.

Reference result from the build of this lab: **0 of 150 packets lost**, paths went 2 to 1 to 2.

Do the same by hand to see each step:
```bash
docker exec clab-dc-fabric-host1 ping -i 0.2 192.168.20.10            # leave running in terminal A
printf 'enter candidate\nset / interface ethernet-1/1 admin-state disable\ncommit now\n' | docker exec -i clab-dc-fabric-leaf1 sr_cli   # terminal B: pull the "cable"
docker exec clab-dc-fabric-leaf1 sr_cli "show network-instance default protocols bgp routes ipv4 prefix 192.168.20.0/24" | grep "Received Paths"
printf 'enter candidate\nset / interface ethernet-1/1 admin-state enable\ncommit now\n' | docker exec -i clab-dc-fabric-leaf1 sr_cli
```
Watch terminal A: does the ping stop, even briefly?

## Break it / fix it
1. **Fail a whole spine:** disable *both* of spine1's ports (`ethernet-1/1` and `ethernet-1/2` on spine1). Traffic must continue through spine2. Restore them.
2. **Fail two links on the same leaf:** disable leaf1 `ethernet-1/1` **and** `ethernet-1/2`. Server1 is now cut off from the fabric: this exceeds what the design tolerates. Write down what you would add to survive it (a second leaf per server, i.e. dual-homing).
3. **Compare with a misconfiguration:** run Lesson 7 drill 3 (a wrong IP address on a link). The link stays up but the BGP session cannot re-form. Time how long until `make verify` notices (about 20 seconds in testing), and compare with the clean link-down above.

## Check yourself
1. Why did the traffic continue when the link failed?
2. What is the difference between a link-down failure and a silent failure, and which one is slower to detect?
3. Why measure with continuous traffic instead of one ping before and after?
4. What does the design not survive?
5. What does BFD add?

## Your turn
Change the ping interval in `scripts/failure-test.sh` to `-i 0.05` (faster probing) and run it again. Does it show loss now? What does that tell you about how quickly the fabric reacts?
