#!/usr/bin/env bash
# debug smart (playbook.json says what it is and takes). Read-only.
set -euo pipefail
# shellcheck source=_lib.sh
source "$(dirname "$0")/_lib.sh"
step "SMART health (disks in standby are skipped, not woken)"
ssh_script <<'REMOTE'
command -v smartctl >/dev/null 2>&1 || { echo "no smartctl"; exit 0; }
for d in /dev/sd? /dev/nvme?n1; do
  [ -b "$d" ] || continue
  out=$(smartctl -n standby -H "$d" 2>&1); rc=$?
  if [ $((rc & 2)) -ne 0 ] && printf '%s' "$out" | grep -qi standby; then
    printf '%-14s standby (skipped)\n' "$d"
  else
    health=$(printf '%s\n' "$out" | grep -iE 'overall-health|SMART Health Status' | sed 's/.*: *//')
    printf '%-14s %s\n' "$d" "${health:-no SMART data (e.g. USB flash)}"
  fi
done
REMOTE
