#!/usr/bin/env bash
# array stop: playbook.json says what it is and takes.
set -euo pipefail
# shellcheck source=_lib.sh
source "$(dirname "$0")/_lib.sh"
TIMEOUT=${H9G_IN_TIMEOUT:-300}
connect
array_state
[ "$MD_STATE" != STOPPED ] || h9g_nothing "The array is already stopped."
[ -n "$EMCMD" ] || h9g_refuse "no emcmd on ${SSH_DEST} (Unraid 6.9 or newer has it): stop it in the web UI"
if h9g_planning; then
  echo "Stops with it: ${CONTAINERS} running container(s), ${VMS} running VM(s), and every share (/mnt/user, /mnt/diskN)."
  r=$(resync_text); [ -z "$r" ] || echo "Cancelled: ${r}."
  h9g_plan "$EMCMD cmdStop=Stop   (then wait up to ${TIMEOUT}s for it to be STOPPED)"
  exit 0
fi
step "Stopping the array on ${SSH_DEST}"
ssh_run "$EMCMD cmdStop=Stop" >/dev/null
wait_until "$TIMEOUT" 3 "the array to stop" is_stopped \
  || die "the array is still ${MD_STATE} after ${TIMEOUT}s: something may hold a disk open (lsof /mnt/user, an ssh session in /mnt): see the web UI"
ok "the array is stopped"
