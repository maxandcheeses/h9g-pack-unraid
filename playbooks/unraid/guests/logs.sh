#!/usr/bin/env bash
# @name: Logs
# @description: None for a VM here (the web UI has its log)
# @flags: [--kind vm] [--guest NAME] [--lines N] [--follow] [--host HOST [--port N] [--user U] | --ssh-alias NAME]
# @asks:
# @settings: UNRAID_HOST UNRAID_SSH_PORT UNRAID_SSH_USER UNRAID_STOP_TIMEOUT
# @mounts: ssh
# @order: 30
#
# A VM has no log over SSH: it says so (the web UI has it). Read-only.

set -euo pipefail
# shellcheck disable=SC2034  # read by lib/dockerguests.sh
ACTION='logs'
# shellcheck source=/dev/null
source "$(dirname "$0")/_lib.sh"
dg_logs
