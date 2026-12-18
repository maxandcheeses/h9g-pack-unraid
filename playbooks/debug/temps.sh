#!/usr/bin/env bash
# debug temps (playbook.json says what it is and takes). Read-only.
set -euo pipefail
# shellcheck source=_lib.sh
source "$(dirname "$0")/_lib.sh"
step "Temperatures"
ssh_run "sensors 2>/dev/null || echo 'no sensors output (lm-sensors not set up)'"
