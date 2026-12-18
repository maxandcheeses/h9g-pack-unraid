#!/usr/bin/env bash
# debug vms (playbook.json says what it is and takes). Read-only.
set -euo pipefail
# shellcheck source=_lib.sh
source "$(dirname "$0")/_lib.sh"
step "Virtual machines"
ssh_run "virsh list --all 2>&1 || echo 'VM service is not running'"
