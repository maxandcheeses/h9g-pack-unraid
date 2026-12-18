#!/usr/bin/env bash
# debug array (playbook.json says what it is and takes). Read-only.
set -euo pipefail
# shellcheck source=_lib.sh
source "$(dirname "$0")/_lib.sh"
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
