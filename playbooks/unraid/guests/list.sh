#!/usr/bin/env bash
# @name: List guests
# @description: Containers and VMs (read-only)
# @flags: [--list] [--kind docker|vm] [--host HOST [--port N] [--user U] | --ssh-alias NAME]
# @asks:
# @settings: UNRAID_HOST UNRAID_SSH_PORT UNRAID_SSH_USER UNRAID_STOP_TIMEOUT
# @mounts: ssh
# @order: 10
#
# The guests and their state. Read-only.
#
# --list prints every guest as tab-separated fields (for `h9g <host> guests`).

set -euo pipefail
# shellcheck disable=SC2034  # read by lib/dockerguests.sh
ACTION='list'
# shellcheck source=/dev/null
source "$(dirname "$0")/_lib.sh"
dg_list
