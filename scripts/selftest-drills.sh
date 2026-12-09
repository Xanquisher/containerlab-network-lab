#!/usr/bin/env bash
# Maintainer test: for each drill, inject, confirm verify.sh notices, fix, wait for recovery. Run on a healthy fabric.
cd "$(dirname "$0")/.."
ok=0; bad=0
bash scripts/verify.sh >/dev/null 2>&1 || { echo "fabric not healthy; run verify.sh first"; exit 1; }
for n in 1 2 3 4 5; do
  bash scripts/drills.sh break $n
  detected=0
  # some faults (drill 3) are only noticed when the BGP hold timer (90 s) expires, so poll for up to 2.5 minutes
  for i in $(seq 1 30); do sleep 5; if ! bash scripts/verify.sh >/dev/null 2>&1; then detected=1; break; fi; done
  [ $detected = 1 ] && echo "drill $n: detected after about $((i*5)) s" || { echo "drill $n: NOT DETECTED"; bad=$((bad+1)); }
  bash scripts/drills.sh fix $n
  recovered=0
  for i in $(seq 1 30); do sleep 5; if bash scripts/verify.sh >/dev/null 2>&1; then recovered=1; break; fi; done
  if [ $recovered = 1 ]; then ok=$((ok+1)); echo "drill $n: recovered after fix"; else echo "drill $n: DID NOT RECOVER"; bash scripts/verify.sh | grep FAIL; bad=$((bad+1)); fi
done
echo "selftest: $ok recovered, $bad problems"; [ "$bad" -eq 0 ]
