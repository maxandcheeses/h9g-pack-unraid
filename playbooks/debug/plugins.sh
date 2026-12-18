#!/usr/bin/env bash
# debug plugins (playbook.json says what it is and takes). Read-only.
set -euo pipefail
# shellcheck source=_lib.sh
source "$(dirname "$0")/_lib.sh"
step "Installed plugins"
ssh_run "ls /boot/config/plugins/*.plg 2>/dev/null | sed 's|.*/||; s|\\.plg\$||' || echo none"
