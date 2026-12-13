#!/usr/bin/env bash
# @name: Reset
# @description: Force stop, then start
# @flags: [--kind docker|vm] [--guest NAME] [--host HOST [--port N] [--user U] | --ssh-alias NAME] [--yes]
# @asks:
# @settings: UNRAID_HOST UNRAID_SSH_PORT UNRAID_SSH_USER UNRAID_STOP_TIMEOUT
# @mounts: ssh
# @order: 100
#
# Force stop, then start.

set -euo pipefail
# shellcheck disable=SC2034  # read by lib/dockerguests.sh
ACTION='force-restart'
# shellcheck source=/dev/null
source "$(dirname "$0")/_lib.sh"
dg_power force-restart
