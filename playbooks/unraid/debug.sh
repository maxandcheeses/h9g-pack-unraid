#!/usr/bin/env bash
# @name: Unraid debugging
# @description: Read-only checks on an Unraid server: syslog, dmesg, array, disks, Docker, VMs
# @kind: debug
# @flags: [--action ID] [--host HOST [--port N] [--user U] | --ssh-alias NAME] [--lines N] [--unit NAME] [--mode errors|unit|recent|follow] [--follow] [--dmesg errors|all]
# @asks: logs=mode lines; dmesg=dmesg
# @tags: unraid, nas, debug, logs, syslog, dmesg, array, docker, smart
#
# Every action only reads: nothing is restarted or changed, and disks in
# standby aren't woken for SMART checks. Unraid has no systemd, so the log
# actions read /var/log/syslog. It asks which server to use (configured
# UNRAID_HOST, a host/IP, or an ssh config alias) and which check to run;
# flags answer those for unattended use (without a terminal: "overview").
#
# Actions:
#   overview   host, Unraid version, uptime, memory, disks
#   dmesg      kernel messages (errors/warnings or all)
#   logs       /var/log/syslog: errors, one service, recent, or follow live
#   top        top processes by CPU and memory
#   network    addresses, routes, listening ports
#   array      array state and per-disk status, errors, temperatures
#   docker     Docker containers and their state
#   vms        virtual machines (virsh)
#   smart      SMART health of disks that are spun up
#   temps      temperature sensors
#   plugins    installed plugins
#
# Adding an action: write action_<id>() and add "<id>|<label>" to ACTIONS.

set -euo pipefail
LIB=${HOMELAB_LIB:-$(cd "$(dirname "$0")/../.." && pwd)/lib}
# shellcheck source=../../lib/common.sh
source "$LIB/common.sh"
# shellcheck source=../../lib/debug.sh
source "$LIB/debug.sh"

# shellcheck disable=SC2034  # read by action_menu (lib/common.sh)
ACTIONS=(
  "overview|Overview: version, uptime, memory, disks"
  "dmesg|Kernel messages (dmesg)"
  "logs|System log (/var/log/syslog)"
  "top|Top processes"
  "network|Network: addresses, routes, ports"
  "array|Array and disk status"
  "docker|Docker containers"
  "vms|Virtual machines"
  "smart|SMART health (spun-up disks only)"
  "temps|Temperatures"
  "plugins|Installed plugins"
)

ACTION=''
# shellcheck disable=SC2034  # TARGET_* are read by choose_ssh_target, DBG_* by lib/debug.sh
while [ $# -gt 0 ]; do
  case "$1" in
    --action) need_value "$@"; shift; ACTION=$1 ;;
    --host) need_value "$@"; shift; TARGET_HOST=$1 ;;
    --port) need_value "$@"; shift; TARGET_PORT=$1 ;;
    --user) need_value "$@"; shift; TARGET_USER=$1 ;;
    --ssh-alias) need_value "$@"; shift; TARGET_ALIAS=$1 ;;
    --lines) need_value "$@"; shift; DBG_LINES=$1 ;;
    --unit) need_value "$@"; shift; DBG_UNIT=$1 ;;
    --mode) need_value "$@"; shift; DBG_LOG_MODE=$1 ;;
    --follow|-f) DBG_LOG_MODE=follow ;;
    --dmesg) need_value "$@"; shift; DBG_DMESG=$1 ;;
    -h|--help) show_help "$0"; exit 0 ;;
    *) usage_error "unknown argument: $1 (try --help)" ;;
  esac
  shift
done
require_cmd ssh
action_check "$ACTION"
dbg_check_flags

action_overview() { dbg_overview; }
action_dmesg()    { dbg_dmesg; }
action_logs()     { dbg_logs; }
action_top()      { dbg_top; }
action_network()  { dbg_network; }

action_array() {
  step "Array"
  ssh_script <<'REMOTE'
if [ -r /var/local/emhttp/var.ini ]; then
  grep -E '^(mdState|mdNumDisks|mdNumInvalid|mdNumMissing|mdResync|mdResyncAction|mdResyncPos|sbSynced)=' /var/local/emhttp/var.ini | tr -d '"'
else
  echo "no /var/local/emhttp/var.ini (array not started, or not Unraid?)"
fi
echo
if [ -r /var/local/emhttp/disks.ini ]; then
  # temp "*" = spun down
  awk -F'"' '
    function row() { if (name != "" && dev != "") printf "%-16s %-46s %-10s %-8s %s\n", name, dev, status, (temp == "*" ? "standby" : temp), errs }
    BEGIN { printf "%-16s %-46s %-10s %-8s %s\n", "DISK", "DEVICE", "STATUS", "TEMP", "ERRORS" }
    /^\[/ { row(); name=""; dev=""; status=""; temp=""; errs="" }
    /^name=/ { name=$2 } /^id=/ { dev=$2 } /^status=/ { status=$2 }
    /^temp=/ { temp=$2 } /^numErrors=/ { errs=$2 }
    END { row() }
  ' /var/local/emhttp/disks.ini
fi
REMOTE
}

action_docker() {
  step "Docker containers"
  ssh_run "docker ps -a --format 'table {{.Names}}\t{{.Status}}\t{{.Image}}' 2>&1 || echo 'Docker is not running'"
}

action_vms() {
  step "Virtual machines"
  ssh_run "virsh list --all 2>&1 || echo 'VM service is not running'"
}

action_smart() {
  step "SMART health (disks in standby are skipped, not woken)"
  ssh_script <<'REMOTE'
command -v smartctl >/dev/null 2>&1 || { echo "no smartctl"; exit 0; }
for d in /dev/sd? /dev/nvme?n1; do
  [ -b "$d" ] || continue
  out=$(smartctl -n standby -H "$d" 2>&1); rc=$?
  if [ $((rc & 2)) -ne 0 ] && printf '%s' "$out" | grep -qi standby; then
    printf '%-14s standby (skipped)\n' "$d"
  else
    health=$(printf '%s\n' "$out" | grep -iE 'overall-health|SMART Health Status' | sed 's/.*: *//')
    printf '%-14s %s\n' "$d" "${health:-no SMART data (e.g. USB flash)}"
  fi
done
REMOTE
}

action_temps() {
  step "Temperatures"
  ssh_run "sensors 2>/dev/null || echo 'no sensors output (lm-sensors not set up)'"
}

action_plugins() {
  step "Installed plugins"
  ssh_run "ls /boot/config/plugins/*.plg 2>/dev/null | sed 's|.*/||; s|\\.plg\$||' || echo none"
}

choose_ssh_target "Unraid server" "${UNRAID_HOST:-}" "${UNRAID_SSH_PORT:-22}" "${UNRAID_SSH_USER:-root}"
info "using ${SSH_DEST}${SSH_PORT:+ port $SSH_PORT}"
ssh_run true 2>/dev/null || die "can't SSH to ${SSH_DEST}${SSH_PORT:+:$SSH_PORT} (host down, wrong port, or key not authorized)"
ssh_run 'test -r /etc/unraid-version' 2>/dev/null || warn "${SSH_DEST} doesn't look like Unraid (no /etc/unraid-version); the generic actions still work"
action_menu "$ACTION" overview
