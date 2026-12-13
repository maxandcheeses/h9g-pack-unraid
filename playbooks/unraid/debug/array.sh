#!/usr/bin/env bash
# @name: Array
# @description: Array state and per-disk status, errors, temperatures
# @flags: [--host HOST [--port N] [--user U] | --ssh-alias NAME]
# @settings: UNRAID_HOST UNRAID_SSH_PORT UNRAID_SSH_USER
# @mounts: ssh
# @order: 60
#
# Array state and per-disk status, errors, temperatures. Read-only.

set -euo pipefail
# shellcheck source=/dev/null
source "$(dirname "$0")/_lib.sh"
dbg_flags "" "$@"
connect
step "Array"
ssh_script <<'REMOTE'
if [ -r /var/local/emhttp/var.ini ]; then
  grep -E '^(mdState|mdNumDisks|mdNumInvalid|mdNumMissing|mdResync|mdResyncAction|mdResyncPos|sbSynced)=' /var/local/emhttp/var.ini | tr -d '"'
else
  echo "no /var/local/emhttp/var.ini (array not started, or not Unraid?)"
fi
echo
if [ -r /var/local/emhttp/disks.ini ]; then
  # temp "*" = spun down
  awk -F'"' '
    function row() { if (name != "" && dev != "") printf "%-16s %-46s %-10s %-8s %s\n", name, dev, status, (temp == "*" ? "standby" : temp), errs }
    BEGIN { printf "%-16s %-46s %-10s %-8s %s\n", "DISK", "DEVICE", "STATUS", "TEMP", "ERRORS" }
    /^\[/ { row(); name=""; dev=""; status=""; temp=""; errs="" }
    /^name=/ { name=$2 } /^id=/ { dev=$2 } /^status=/ { status=$2 }
    /^temp=/ { temp=$2 } /^numErrors=/ { errs=$2 }
    END { row() }
  ' /var/local/emhttp/disks.ini
fi
REMOTE
