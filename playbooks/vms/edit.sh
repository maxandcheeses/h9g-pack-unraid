#!/usr/bin/env bash
# vms edit (playbook.json says what it takes; docs/STANDARD.md §7.8): its
# definition changes with virsh. Changes that wait for the next start apply
# now only with --then-restart (a clean shutdown, then start).
set -euo pipefail
# shellcheck source=../../lib/vm.sh
source "$(dirname "$0")/../../lib/vm.sh"
vm_fetch
edit3_want name vcpus memory autostart nic resize
if h9g_planning && [ "${H9G_IN_THEN_RESTART:-0}" = 1 ] && [ "$STATUS" = running ]; then
  echo "Then, if changes wait for the next start: a clean shutdown (up to $(stop_timeout)s) and start."
fi
edit3_apply libvirt "Edit $WHAT on ${SSH_DEST}" "${VM_ARGS[@]}"
ok "$WHAT edited"
if [ "$EDIT_PENDING" = 1 ] && [ "$(state || true)" = running ]; then
  if [ "${H9G_IN_THEN_RESTART:-0}" = 1 ]; then
    step "Shut $WHAT down and start it again, so they apply"
    ssh_run "$(shutdown_cmd "$(stop_timeout)" 0)" || die "$WHAT didn't shut down: the changes apply when it next starts"
    ssh_run "virsh start '$VM' >/dev/null"
    ok "$WHAT started again"
  else
    info "They apply when $WHAT next starts from shut off (--then-restart does it now)."
  fi
fi
