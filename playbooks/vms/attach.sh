#!/usr/bin/env bash
# vms attach (playbook.json says what it takes): its serial console, virsh
# console with Ctrl-O to detach (virsh's own Ctrl-] closes h9g's pane).
set -euo pipefail
# shellcheck source=../../lib/vm.sh
source "$(dirname "$0")/../../lib/vm.sh"
[ "$STATUS" = running ] || h9g_refuse "$WHAT isn't running"
info "serial console of $WHAT: Ctrl-O detaches (needs a serial console in the VM)"
ssh_shell "virsh -e '^O' console '$VM'"
