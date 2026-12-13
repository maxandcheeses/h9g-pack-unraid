#!/usr/bin/env bash
# @name: Docker containers
# @description: Docker containers and their state
# @flags: [--host HOST [--port N] [--user U] | --ssh-alias NAME]
# @settings: UNRAID_HOST UNRAID_SSH_PORT UNRAID_SSH_USER
# @mounts: ssh
# @order: 70
#
# Docker containers and their state. Read-only.

set -euo pipefail
# shellcheck source=/dev/null
source "$(dirname "$0")/_lib.sh"
dbg_flags "" "$@"
connect
step "Docker containers"
ssh_run "docker ps -a --format 'table {{.Names}}\t{{.Status}}\t{{.Image}}' 2>&1 || echo 'Docker is not running'"
