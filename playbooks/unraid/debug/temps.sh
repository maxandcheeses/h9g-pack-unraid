#!/usr/bin/env bash
# @name: Temperatures
# @description: Temperature sensors
# @flags: [--host HOST [--port N] [--user U] | --ssh-alias NAME]
# @settings: UNRAID_HOST UNRAID_SSH_PORT UNRAID_SSH_USER
# @mounts: ssh
# @order: 100
#
# Temperature sensors. Read-only.

set -euo pipefail
# shellcheck source=/dev/null
source "$(dirname "$0")/_lib.sh"
dbg_flags "" "$@"
connect
step "Temperatures"
ssh_run "sensors 2>/dev/null || echo 'no sensors output (lm-sensors not set up)'"
