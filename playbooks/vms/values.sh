#!/usr/bin/env bash
# vms values (playbook.json says what it takes): what edit starts from.
set -euo pipefail
# shellcheck source=../../lib/vm.sh
source "$(dirname "$0")/../../lib/vm.sh"
vm_fetch
edit3_values libvirt "${VM_ARGS[@]}"
