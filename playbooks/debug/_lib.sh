# shellcheck shell=bash
# shellcheck disable=SC2034  # DBG_* are read by lib/debug.sh
# What the Unraid server debug actions share: lib/, their inputs as lib/debug.sh's
# DBG_* values, and the connection. Every action only reads: nothing
# restarts, writes, or wakes sleeping disks.
LIB=${HOMELAB_LIB:-$(cd "$(dirname "$0")/../../.." && pwd)/lib}
# shellcheck source=/dev/null
source "$LIB/common.sh"
# shellcheck source=/dev/null
source "$LIB/debug.sh"
# shellcheck source=/dev/null
source "$LIB/h9g.sh"

DBG_LINES=${H9G_IN_LINES:-50}
DBG_UNIT=${H9G_IN_UNIT:-}
DBG_LOG_MODE=${H9G_IN_MODE:-}
DBG_DMESG=${H9G_IN_DMESG:-}
DBG_SINCE=${H9G_IN_SINCE:-}
DBG_TIMESTAMPS=${H9G_IN_TIMESTAMPS:-0}
DBG_PREVIOUS=${H9G_IN_PREVIOUS:-0}
dbg_connect "Unraid server" "${UNRAID_HOST:-}" "${UNRAID_SSH_PORT:-22}" "${UNRAID_SSH_USER:-root}"
ssh_run 'test -r /etc/unraid-version' 2>/dev/null \
  || warn "${SSH_DEST} doesn't look like Unraid (no /etc/unraid-version); the generic actions still work"
