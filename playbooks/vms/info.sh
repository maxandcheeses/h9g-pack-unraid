#!/usr/bin/env bash
# vms info (playbook.json says what it takes).
set -euo pipefail
# shellcheck source=../../lib/vm.sh
source "$(dirname "$0")/../../lib/vm.sh"
echo "$WHAT on ${SSH_DEST} is $STATUS"
ssh_run "virsh dominfo '$VM'"
ssh_run "virsh domifaddr '$VM' 2>/dev/null" || true
