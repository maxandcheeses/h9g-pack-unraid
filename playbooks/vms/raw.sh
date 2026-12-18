#!/usr/bin/env bash
# vms raw (playbook.json says what it takes): its XML definition in $EDITOR,
# checked, diffed and confirmed; the old one is kept in ~/.homelab.
set -euo pipefail
# shellcheck source=../../lib/vm.sh
source "$(dirname "$0")/../../lib/vm.sh"
if h9g_planning; then
  echo "Opens $WHAT's definition (virsh dumpxml --inactive) in your editor; it is checked and the diff shown before it is saved."
  h9g_plan "virsh define <the edited XML> (the old one kept as ~/.homelab/vm-$VM.xml on ${SSH_DEST})"
  exit 0
fi
[ -t 0 ] && [ -t 1 ] || h9g_refuse "raw opens an editor: it needs a terminal"
edit_dir
ssh_run "virsh dumpxml --inactive '$VM'" >"$EDIT_DIR/vm.xml" || die "can't read $WHAT's definition"
edit_text "$EDIT_DIR/vm.xml" vm_xml_ok || exit 0
ssh_pipe "cat > /tmp/homelab-vm.xml" <"$EDIT_DIR/vm.xml.new"
ssh_run "mkdir -p ~/.homelab && virsh dumpxml --inactive '$VM' > ~/.homelab/'vm-$VM.xml' && virsh define /tmp/homelab-vm.xml >/dev/null; rc=\$?; rm -f /tmp/homelab-vm.xml; exit \$rc" \
  || die "virsh define refused it (above): nothing changed"
ok "defined; the old definition is in ~/.homelab/vm-$VM.xml on ${SSH_DEST}"
[ "$STATUS" != running ] || info "$WHAT is running: the new definition applies when it next starts from shut off."
