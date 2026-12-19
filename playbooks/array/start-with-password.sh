#!/usr/bin/env bash
# The array's start-with-password action (playbook.json says what it takes).
set -euo pipefail
# shellcheck source=_lib.sh
source "$(dirname "$0")/_lib.sh"
TIMEOUT=${H9G_IN_TIMEOUT:-180}
connect
array_state
start_checks
[ "$ENCRYPTED" -gt 0 ] || h9g_refuse "its disks aren't encrypted: use Start array (no password)"
[ "$KEYFILE" != yes ] || h9g_refuse "a /root/keyfile is already there (Unraid would use it, not this password): use Start array, or remove it first"
if h9g_planning; then
  echo "The password goes over ssh's stdin (never a command line) into /root/keyfile (mode 600, in RAM),"
  echo "which Unraid reads to unlock the disks; it is removed afterwards, whether or not the start worked."
  h9g_plan "umask 077; cat > /root/keyfile   (the password, from stdin)"
  h9g_plan "$EMCMD cmdStart=Start   (then wait up to ${TIMEOUT}s for it to be STARTED)"
  h9g_plan "rm -f /root/keyfile"
  exit 0
fi
cleanup() { ssh_run "rm -f /root/keyfile" >/dev/null 2>&1 || warn "couldn't remove /root/keyfile on ${SSH_DEST}: remove it yourself"; }
trap cleanup EXIT
# homelab-lint: allow int-trap (Ctrl-C must still run the EXIT cleanup that removes /root/keyfile)
trap 'exit 130' INT
step "Unlocking and starting the array on ${SSH_DEST}"
printf '%s' "$H9G_IN_PASSWORD" | ssh_pipe "umask 077; cat > /root/keyfile"
unset H9G_IN_PASSWORD
ssh_run "$EMCMD cmdStart=Start" >/dev/null
start_wait "$TIMEOUT" "a wrong password leaves the disks locked"
ok "the array is started; /root/keyfile is removed"
