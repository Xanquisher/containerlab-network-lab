#!/usr/bin/env bash
# Run containerlab. Uses the installed binary if there is one; otherwise the official containerlab container
# (needs only Docker access, no root). Usage: scripts/clab.sh deploy -t topology/dc-fabric.clab.yml
#
# WSL2 note: if this repo lives on a Windows drive (/mnt/c/...), Linux file permissions cannot be set there and
# SR Linux fails to commit its config ("Operation not permitted"). So the per-node lab files go to the Linux
# filesystem instead.
if [[ "$PWD" == /mnt/* ]]; then
  export CLAB_LABDIR_BASE="${CLAB_LABDIR_BASE:-$HOME/.clab-labs}"
  mkdir -p "$CLAB_LABDIR_BASE"
fi
if command -v containerlab >/dev/null 2>&1 && [ "$(id -u)" = 0 ]; then exec containerlab "$@"; fi
if command -v containerlab >/dev/null 2>&1 && sudo -n true 2>/dev/null; then exec sudo -E containerlab "$@"; fi
EXTRA=()
[ -n "${CLAB_LABDIR_BASE:-}" ] && EXTRA=(-e CLAB_LABDIR_BASE -v "$CLAB_LABDIR_BASE":"$CLAB_LABDIR_BASE")
exec docker run --rm --privileged --network host --pid host "${EXTRA[@]}" \
  -v /var/run/docker.sock:/var/run/docker.sock -v /var/run/netns:/var/run/netns \
  -v /var/lib/docker/containers:/var/lib/docker/containers -v /etc/hosts:/etc/hosts \
  -v "$PWD":"$PWD" -w "$PWD" ghcr.io/srl-labs/clab containerlab "$@"
