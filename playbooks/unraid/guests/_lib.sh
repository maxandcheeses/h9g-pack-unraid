# shellcheck shell=bash
# The Unraid server's guest verbs for its VMs (its containers are the docker
# pack's containers playbook): lib/, its settings, then lib/dockerguests.sh (the
# flags each verb takes, the checks, the connection, and the dg_* verbs).
LIB=${HOMELAB_LIB:-$(cd "$(dirname "$0")/../../.." && pwd)/lib}
# shellcheck source=../../../lib/common.sh
source "$LIB/common.sh"
# shellcheck source=../../../lib/docker.sh
source "$LIB/docker.sh"
# shellcheck source=../../../lib/edit.sh
source "$LIB/edit.sh"

# shellcheck disable=SC2034  # read by lib/dockerguests.sh
DG_WHERE="Unraid server" DG_HOST=${UNRAID_HOST:-} DG_PORT=${UNRAID_SSH_PORT:-22} DG_USER=${UNRAID_SSH_USER:-root}
# shellcheck disable=SC2034
DG_TIMEOUT=${UNRAID_STOP_TIMEOUT:-120} DG_KINDS="vm"
# shellcheck source=../../../lib/dockerguests.sh
source "$LIB/dockerguests.sh"
