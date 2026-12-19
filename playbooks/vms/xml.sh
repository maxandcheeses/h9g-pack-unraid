#!/usr/bin/env bash
# vms xml (playbook.json says what it takes): its libvirt definition, for the
# live view's y (raw edits it).
set -euo pipefail
# shellcheck source=../../lib/vm.sh
source "$(dirname "$0")/../../lib/vm.sh"
ssh_run "virsh dumpxml '$VM'"
