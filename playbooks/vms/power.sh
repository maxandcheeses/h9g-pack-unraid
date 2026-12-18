#!/usr/bin/env bash
# vms start|shutdown|stop|reboot|reset (playbook.json says what each takes):
# the guest verbs (docs/STANDARD.md §7.1), each only where it fits the VM's
# state (start a stopped one; stop or restart a running one).
set -euo pipefail
# shellcheck source=../../lib/vm.sh
source "$(dirname "$0")/../../lib/vm.sh"
verb=${H9G_ACTION##*/}   # the action's id: unraid:vms/start
case "$verb" in
  start) [ "$STATUS" = stopped ] || h9g_nothing "Nothing to change: $WHAT is already $STATUS." ;;
  shutdown|stop) [ "$STATUS" != stopped ] || h9g_nothing "Nothing to change: $WHAT is already stopped." ;;
  *) [ "$STATUS" != stopped ] || h9g_refuse "can't $verb $WHAT: it is stopped (start it)" ;;
esac
t=$(stop_timeout)
case "$verb" in
  start)    desc="Start $WHAT"; cmd="virsh start '$VM' >/dev/null" ;;
  shutdown)
    desc="Shut down $WHAT (waiting up to ${t}s$([ "${H9G_IN_FORCE:-0}" != 1 ] || echo ', then a hard power-off'))"
    cmd=$(shutdown_cmd "$t" "${H9G_IN_FORCE:-0}") ;;
  stop)     desc="Stop $WHAT now (hard power-off)"; cmd="virsh destroy '$VM' >/dev/null" ;;
  reboot)   desc="Restart $WHAT (virsh reboot: the guest OS restarts)"; cmd="virsh reboot '$VM' >/dev/null" ;;
  reset)    desc="Reset $WHAT (virsh reset: like the reset button)"; cmd="virsh reset '$VM' >/dev/null" ;;
  *) h9g_refuse "not a guest verb: $verb" ;;
esac
h9g_change "$desc on ${SSH_DEST}" "$cmd"
ok "$WHAT is now $(state || true)"
