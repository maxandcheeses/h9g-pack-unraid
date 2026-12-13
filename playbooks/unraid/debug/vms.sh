#!/usr/bin/env bash
# @name: Virtual machines
# @description: Virtual machines (virsh)
# @flags: [--host HOST [--port N] [--user U] | --ssh-alias NAME]
# @settings: UNRAID_HOST UNRAID_SSH_PORT UNRAID_SSH_USER
# @mounts: ssh
# @order: 80
#
# Virtual machines (virsh). Read-only.

set -euo pipefail
# shellcheck source=/dev/null
source "$(dirname "$0")/_lib.sh"
dbg_flags "" "$@"
connect
step "Virtual machines"
ssh_run "virsh list --all 2>&1 || echo 'VM service is not running'"
