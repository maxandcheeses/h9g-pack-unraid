#!/usr/bin/env bash
# @name: Unraid containers and VMs
# @description: Start, stop, restart or stop-start a Docker container or VM on an Unraid server
# @kind: guests
# @hidden: true
# @flags: [--list] [--kind docker|vm] [--guest NAME] [--action start|stop|restart|stop-start|force-stop|force-restart|describe|logs|shell|list|edit|rollback|raw] [--lines N] [--follow] [--timeout S] [--force] [--name NEW] [--image REF] [--command CMD] [--entrypoint CMD] [--restart no|always|unless-stopped|on-failure] [--cpus N] [--memory SIZE] [--publish SPEC]... [--env KEY=VALUE]... [--mount SRC:DST]... [--net NAME:IP]... [--label KEY=VALUE]... [--hostname NAME] [--run-as USER] [--device PATH]... [--cap-add CAP]... [--cap-drop CAP]... [--privileged yes|no] [--log-driver NAME] [--log-opt KEY=VALUE]... [--health-cmd CMD] [--vcpus N] [--autostart yes|no] [--nic SPEC]... [--resize DISK=SIZE]... [--then-restart] [--drop] [--values] [--host HOST [--port N] [--user U] | --ssh-alias NAME] [--yes]
# @asks: edit=name:new image command entrypoint restart cpus memory publish env mount net label hostname run-as device cap-add cap-drop privileged log-driver log-opt health-cmd vcpus autostart nic resize then-restart drop
# @values: edit
# @terminal: raw
# @tags: unraid, docker, container, vm, start, stop, restart, power
#
# Changes guest state, so it always asks before acting. It asks which server
# (configured UNRAID_HOST, a host from a list, or an ssh config alias), which
# guest (Docker containers and VMs with their status), and which action; only
# the actions that fit the guest's status are offered.
#
# Actions:
#   start        start a stopped container or VM
#   stop         graceful stop (docker stop / virsh shutdown), up to --timeout s
#   restart      docker restart / virsh reboot
#   stop-start   graceful stop, then start
#   force-stop   docker kill / virsh destroy (hard power-off); last resort
#   force-restart  force-stop, then start
#   describe     image, networks and IPs, ports, mounts (containers) or VM
#                info (read-only)
#   logs         a container's log (--lines N, --follow); read-only
#   shell        a shell in a container (docker exec -it, bash or sh)
#   list         the containers and VMs (read-only)
#   edit         change its settings, starting from what they are now
#                (STANDARD.md §7.8; containers: see `container --help`); VMs:
#                --name (shut off), --vcpus, --memory, --autostart yes|no,
#                --nic bridge=br0[,mac=..][,model=virtio] per interface,
#                --resize vdisk=SIZE (grows, shut off); a running VM gets the
#                new definition at its next start (--then-restart now)
#   rollback     a container: back to the one its last edit kept
#   raw          a compose container's file or a VM's XML in $EDITOR
#                (checked, diffed and confirmed); needs a terminal
#
# --kind docker|vm only offers (and only accepts) containers or VMs. Hidden
# from help and the live view's p: the guest verbs (`h9g <host> plex reboot`) and the live view run it.
#
# --list prints every guest as tab-separated fields (read-only, for
# `h9g <host> guests`): kind id status name host cpu% mem maxmem uptime
# info addresses, after a "#host<TAB>hostname" line. The body is shared with
# docker/guests.sh: lib/dockerguests.sh.
#
# Unattended runs need --guest, --action and --yes; a timed-out stop only
# turns into a force-stop with --force.

set -euo pipefail
LIB=${HOMELAB_LIB:-$(cd "$(dirname "$0")/../.." && pwd)/lib}
# shellcheck source=../../lib/common.sh
source "$LIB/common.sh"
# shellcheck source=../../lib/docker.sh
source "$LIB/docker.sh"
# shellcheck source=../../lib/edit.sh
source "$LIB/edit.sh"

# shellcheck disable=SC2034  # read by lib/dockerguests.sh
DG_WHERE="Unraid server" DG_HOST=${UNRAID_HOST:-} DG_PORT=${UNRAID_SSH_PORT:-22} DG_USER=${UNRAID_SSH_USER:-root}
# shellcheck disable=SC2034
DG_TIMEOUT=${UNRAID_STOP_TIMEOUT:-120} DG_KINDS="docker vm"
# homelab-lint: allow no-help (lib/dockerguests.sh parses -h/--help: show_help "$0")
# shellcheck source=../../lib/dockerguests.sh
source "$LIB/dockerguests.sh"

