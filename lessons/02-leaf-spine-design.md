# Lesson 2: Leaf-spine design and addressing

## Scenario
Modern data centers do not use one big switch tree. They use a **leaf-spine (Clos) fabric**: every leaf connects to every spine, servers connect only to leaves. Any server reaches any other in the same number of hops, and capacity grows by adding spines or leaves.

```
        spine1 (AS 65000)    spine2 (AS 65000)
         |   \                 /   |
         |     \             /     |
        leaf1 (65001)       leaf2 (65002)
         |                     |
       server1               server2
   192.168.10.0/24       192.168.20.0/24
```

## Concept
- **Why every leaf to every spine:** two equal-cost paths between any pair of leaves. Traffic is spread across both (ECMP), and a failed link or spine only removes one path.
- **Routed point-to-point links, not VLANs:** each cable is its own tiny /31 subnet (RFC 3021: two addresses, no waste). No spanning tree, no loops.
- **Addressing plan** (one source of truth: `scripts/gen_configs.py`):
  | Link | Subnet | Addresses |
  |---|---|---|
  | spine1 - leaf1 | 10.0.0.0/31 | spine1 .0, leaf1 .1 |
  | spine1 - leaf2 | 10.0.0.2/31 | spine1 .2, leaf2 .3 |
  | spine2 - leaf1 | 10.0.0.4/31 | spine2 .4, leaf1 .5 |
  | spine2 - leaf2 | 10.0.0.6/31 | spine2 .6, leaf2 .7 |
  | Loopbacks | 10.255.0.x/32 | spines .1, .2; leaves .11, .12 |
  | Server subnets | 192.168.10.0/24, 192.168.20.0/24 | gateway .1 on the leaf |
- **eBGP everywhere (RFC 7938):** every leaf has its own AS number (65001, 65002); both spines share one (65000). Using BGP instead of an IGP gives policy control and scales to thousands of switches.
- **Loopbacks** are stable addresses that identify a router regardless of which link is up.

## Do it
```bash
python3 scripts/gen_configs.py && git diff --stat configs/    # regenerate; no diff means the files already match the model
sed -n 1,25p scripts/gen_configs.py                           # the model: every ASN, address and link in one dictionary
cat configs/leaf1.cli                                         # the rendered configuration for one router
```
Work out by hand, without running anything: how many BGP sessions exist in the whole fabric? Which addresses does leaf2 use to peer with spine1? Check your answers against `configs/leaf2.cli`.

## Check yourself
1. Why does every leaf connect to every spine?
2. Why /31 on the links instead of /24?
3. Why do the two spines share an AS number but the leaves each have their own?
4. How many equal-cost paths does leaf1 have to leaf2, and why?
5. What is a loopback address for?

## Your turn
Draw the fabric yourself on paper from the table above, then compare it with the diagram in the README.
