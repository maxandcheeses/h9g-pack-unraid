#!/usr/bin/env bash
# @name: Edit
# @description: Change its settings, starting from what they are now
# @flags: [--kind vm] [--guest NAME] [--name NEW] [--vcpus N] [--memory SIZE] [--autostart yes|no] [--nic SPEC]... [--resize DISK=SIZE]... [--then-restart] [--timeout S] [--force] [--values] [--host HOST [--port N] [--user U] | --ssh-alias NAME] [--yes]
# @asks: name:new vcpus memory autostart nic resize then-restart
# @values: true
# @settings: UNRAID_HOST UNRAID_SSH_PORT UNRAID_SSH_USER UNRAID_STOP_TIMEOUT
# @mounts: ssh
# @order: 110
#
# Change a VM's settings, starting from what they are now (STANDARD.md §7.8):
# its definition changes with virsh (containers: the docker pack's
# containers). An empty value removes a setting; --values prints what it has
# now; --then-restart restarts it when changes wait for the next start.

set -euo pipefail
# shellcheck disable=SC2034  # read by lib/dockerguests.sh
ACTION='edit'
# shellcheck source=/dev/null
source "$(dirname "$0")/_lib.sh"
dg_edit
