#!/usr/bin/env bash
# @name: Edit
# @description: Change its settings, starting from what they are now
# @flags: [--kind docker|vm] [--guest NAME] [--name NEW] [--image REF] [--command CMD] [--entrypoint CMD] [--restart no|always|unless-stopped|on-failure] [--cpus N] [--memory SIZE] [--publish SPEC]... [--env KEY=VALUE]... [--mount SRC:DST]... [--net NAME:IP]... [--label KEY=VALUE]... [--hostname NAME] [--run-as USER] [--device PATH]... [--cap-add CAP]... [--cap-drop CAP]... [--privileged yes|no] [--log-driver NAME] [--log-opt KEY=VALUE]... [--health-cmd CMD] [--vcpus N] [--autostart yes|no] [--nic SPEC]... [--resize DISK=SIZE]... [--then-restart] [--drop] [--timeout S] [--force] [--values] [--host HOST [--port N] [--user U] | --ssh-alias NAME] [--yes]
# @asks: name:new image command entrypoint restart cpus memory publish env mount net label hostname run-as device cap-add cap-drop privileged log-driver log-opt health-cmd vcpus autostart nic resize then-restart drop
# @values: true
# @settings: UNRAID_HOST UNRAID_SSH_PORT UNRAID_SSH_USER UNRAID_STOP_TIMEOUT
# @mounts: ssh
# @order: 110
#
# Change its settings, starting from what they are now (STANDARD.md §7.8): a
# container is re-created (the old one is kept for rollback), a VM's definition
# changes with virsh. An empty value removes a setting; --values prints what it
# has now; --then-restart restarts it when changes wait for the next start.

set -euo pipefail
# shellcheck disable=SC2034  # read by lib/dockerguests.sh
ACTION='edit'
# shellcheck source=/dev/null
source "$(dirname "$0")/_lib.sh"
dg_edit
