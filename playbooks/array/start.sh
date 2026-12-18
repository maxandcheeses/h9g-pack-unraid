#!/usr/bin/env bash
# array start: playbook.json says what it is and takes.
set -euo pipefail
# shellcheck source=_lib.sh
source "$(dirname "$0")/_lib.sh"
TIMEOUT=${H9G_IN_TIMEOUT:-180}
connect
array_state
start_checks
if [ "$ENCRYPTED" -gt 0 ] && [ "$KEYFILE" != yes ]; then
  h9g_refuse "its disks are encrypted and there's no /root/keyfile: use Start array with password"
fi
if h9g_planning; then
  [ "$DISABLED" = 0 ] || echo "${DISABLED} disk(s) are disabled: they start emulated."
  echo "Containers and VMs set to autostart start with it."
  h9g_plan "$EMCMD cmdStart=Start   (then wait up to ${TIMEOUT}s for it to be STARTED)"
  exit 0
fi
step "Starting the array on ${SSH_DEST}"
ssh_run "$EMCMD cmdStart=Start" >/dev/null
start_wait "$TIMEOUT"
ok "the array is started"
