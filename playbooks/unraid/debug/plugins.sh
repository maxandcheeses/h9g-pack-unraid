#!/usr/bin/env bash
# @name: Plugins
# @description: Installed plugins
# @flags: [--host HOST [--port N] [--user U] | --ssh-alias NAME]
# @settings: UNRAID_HOST UNRAID_SSH_PORT UNRAID_SSH_USER
# @mounts: ssh
# @order: 110
#
# Installed plugins. Read-only.

set -euo pipefail
# shellcheck source=/dev/null
source "$(dirname "$0")/_lib.sh"
dbg_flags "" "$@"
connect
step "Installed plugins"
ssh_run "ls /boot/config/plugins/*.plg 2>/dev/null | sed 's|.*/||; s|\\.plg\$||' || echo none"
