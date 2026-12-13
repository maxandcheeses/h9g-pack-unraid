#!/usr/bin/env bash
# @name: Restart
# @description: Restart the guest
# @flags: [--kind docker|vm] [--guest NAME] [--timeout S] [--host HOST [--port N] [--user U] | --ssh-alias NAME] [--yes]
# @asks:
# @settings: UNRAID_HOST UNRAID_SSH_PORT UNRAID_SSH_USER UNRAID_STOP_TIMEOUT
# @mounts: ssh
# @order: 70
#
# Restart the guest (docker restart, virsh reboot).

set -euo pipefail
# shellcheck disable=SC2034  # read by lib/dockerguests.sh
ACTION='restart'
# shellcheck source=/dev/null
source "$(dirname "$0")/_lib.sh"
dg_power restart
