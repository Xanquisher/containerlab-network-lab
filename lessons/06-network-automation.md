# Lesson 6: Network automation (one model, many routers)

## Scenario
You manage four routers today; next year it is four hundred. Typing config by hand does not scale and creates mistakes. Network automation teams keep a **single source of truth** (the data model), **generate** every device configuration from it, **review** the change as a diff, and **push** it consistently. That is exactly what this repository does in miniature.

## Concept
- **Source of truth:** the `FABRIC` dictionary in `scripts/gen_configs.py`: every ASN, address and link.
- **Templating / rendering:** `render()` turns the model into SR Linux CLI. Real teams use Jinja2 templates, Ansible, or Nornir, but the idea is identical.
- **Review before push:** because configs are text files in git, `git diff configs/` shows precisely what a model change will do to which router.
- **Idempotent push:** `scripts/configure.sh` can be run repeatedly; a router already in the desired state is unchanged.
- **Verify after push:** every change ends with `make verify`.

## Do it: the workflow
```bash
# 1. change the model (for example, edit a description or an address in scripts/gen_configs.py)
make gen                       # 2. re-render all configs
git diff configs/              # 3. REVIEW: which routers and which lines change?
make configure                 # 4. push
make verify                    # 5. prove nothing broke
git commit -am "describe the change"
```
Try a safe change first: in `render()`, change `description to-{peer}` to `description uplink-{peer}`, regenerate, read the diff (only description lines changed, on all four routers), push, and verify. The BGP sessions are not disturbed because only descriptions changed.

Compare with the Ansible work in the Linux lab (Module 9): there the desired state lived in YAML and roles; here it lives in a Python data model and a renderer. Different tools, same discipline.

## Break it / fix it
1. Introduce a typo in the model (for example, a duplicate IP address on two links), regenerate, and read the diff. A reviewer would spot this before it reaches a router. Then push it anyway on a *lab* and read the error or the failed session to see what the router does. Fix the model and push again.
2. Delete one `neighbor` line from the model and push. The session stays up on the router, because pushing `set` commands never removes anything. This is the difference between an **additive push** (this lab) and a **declarative replace** (real tools). Work out what you would need to add to make the push remove old config (hint: SR Linux `load factory`, or `delete` commands for items missing from the model).

## Check yourself
1. What is a "source of truth" and why have one?
2. Why review a `git diff` of generated configs before pushing?
3. Why is a push script that only adds commands incomplete?
4. What do you run after every change, and why?
5. Name one tool a company would use instead of this script.

## Your turn: add a third leaf
Extend the fabric with `leaf3` and `host3`:
1. In `topology/dc-fabric.clab.yml` add `leaf3` and `host3` (192.168.30.10/24) and two links from leaf3 to each spine, plus the server link.
2. In `scripts/gen_configs.py` add `leaf3` (AS 65003, loopback 10.255.0.13, server subnet 192.168.30.1/24) and **new spine ports** `ethernet-1/3` on each spine with new /31 addresses (10.0.0.8/31 and 10.0.0.10/31).
3. `make destroy && make deploy && make gen && make configure`, wait a minute, then check that server1 can reach server3 and that leaf1 now sees 2 paths to 192.168.30.0/24.
4. Update `scripts/verify.sh` to cover the new leaf and server. This is the real skill: extending the automation, not only the network.
