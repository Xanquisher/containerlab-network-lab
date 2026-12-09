#!/usr/bin/env bash
# Push configs/<node>.cli to every SR Linux router (through its own CLI, exactly as an engineer would paste it).
# Regenerate the files first with: python3 scripts/gen_configs.py
cd "$(dirname "$0")/.."
LAB=dc-fabric
status=0
for node in spine1 spine2 leaf1 leaf2; do
  echo "== $node"
  out=$(grep -v '^#' "configs/$node.cli" | docker exec -i "clab-$LAB-$node" sr_cli 2>&1)
  if echo "$out" | grep -qiE 'error|unknown|failed'; then echo "$out" | tail -5; status=1; else echo "applied"; fi
done
exit $status
