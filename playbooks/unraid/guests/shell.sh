#!/usr/bin/env bash
# @name: Shell
# @description: None for a VM here (its console is the web UI's VNC)
# @flags: [--kind vm] [--guest NAME] [--host HOST [--port N] [--user U] | --ssh-alias NAME]
# @asks:
# @terminal: true
# @interrupt: passthrough
# @settings: UNRAID_HOST UNRAID_SSH_PORT UNRAID_SSH_USER UNRAID_STOP_TIMEOUT
# @mounts: ssh
# @order: 40
#
# A VM has no console over SSH: it says so (the web UI's VNC is its console).

set -euo pipefail
# shellcheck disable=SC2034  # read by lib/dockerguests.sh
ACTION='shell'
# shellcheck source=/dev/null
source "$(dirname "$0")/_lib.sh"
dg_shell
