#!/usr/bin/env bash
# @name: SMART health
# @description: SMART health of disks that are spun up (standby disks aren't woken)
# @flags: [--host HOST [--port N] [--user U] | --ssh-alias NAME]
# @settings: UNRAID_HOST UNRAID_SSH_PORT UNRAID_SSH_USER
# @mounts: ssh
# @order: 90
#
# SMART health of disks that are spun up (standby disks aren't woken). Read-only.

set -euo pipefail
# shellcheck source=/dev/null
source "$(dirname "$0")/_lib.sh"
dbg_flags "" "$@"
connect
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
