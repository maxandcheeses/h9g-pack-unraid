#!/usr/bin/env bash
# @name: Describe
# @description: Addresses, ports, mounts (a VM: virsh dominfo) (read-only)
# @flags: [--kind docker|vm] [--guest NAME] [--host HOST [--port N] [--user U] | --ssh-alias NAME]
# @asks:
# @settings: UNRAID_HOST UNRAID_SSH_PORT UNRAID_SSH_USER UNRAID_STOP_TIMEOUT
# @mounts: ssh
# @order: 20
#
# What the guest is: addresses, ports, mounts (a VM: virsh dominfo). Read-only.

set -euo pipefail
# shellcheck disable=SC2034  # read by lib/dockerguests.sh
ACTION='describe'
# shellcheck source=/dev/null
source "$(dirname "$0")/_lib.sh"
dg_describe
