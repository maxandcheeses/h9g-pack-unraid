#!/usr/bin/env bash
# vms list (playbook.json says what it takes): the guest rows.
set -euo pipefail
# shellcheck disable=SC2034  # read by lib/vm.sh
VM_ON=list
# shellcheck source=../../lib/vm.sh
source "$(dirname "$0")/../../lib/vm.sh"
vm_list_script | ssh_script | awk -F'\t' -v OFS='\t' 'NF { $0 = "::h9g row" OFS $0; print }'
