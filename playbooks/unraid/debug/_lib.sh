# shellcheck shell=bash
# The Unraid debug actions' shared start: lib/, and how they connect.
LIB=${HOMELAB_LIB:-$(cd "$(dirname "$0")/../../.." && pwd)/lib}
# shellcheck source=../../../lib/common.sh
source "$LIB/common.sh"
# shellcheck source=../../../lib/debug.sh
source "$LIB/debug.sh"

# connect -> the target (asked, or from the flags), checked with ssh.
connect() {
  dbg_connect "Unraid server" "${UNRAID_HOST:-}" "${UNRAID_SSH_PORT:-22}" "${UNRAID_SSH_USER:-root}"
  ssh_run 'test -r /etc/unraid-version' 2>/dev/null \
    || warn "${SSH_DEST} doesn't look like Unraid (no /etc/unraid-version); the generic actions still work"
}
