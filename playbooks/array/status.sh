#!/usr/bin/env bash
# array status: playbook.json says what it is and takes.
set -euo pipefail
# shellcheck source=_lib.sh
source "$(dirname "$0")/_lib.sh"
connect
array_state
h9g_kv state "$MD_STATE${FS_STATE:+ (file systems: $FS_STATE)}"
h9g_kv disks "${DISKS:-?}${DISABLED:+ ($DISABLED disabled, $INVALID invalid)}"
r=$(resync_text)
h9g_kv parity "${r:-no check running}"
if [ "$ENCRYPTED" -gt 0 ]; then
  h9g_kv encrypted "yes$([ "$KEYFILE" = yes ] && echo ', a /root/keyfile is there' || echo ': start it with the password')"
else
  h9g_kv encrypted "no"
fi
h9g_kv running "$CONTAINERS container(s), $VMS VM(s)"
