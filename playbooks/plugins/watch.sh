#!/usr/bin/env bash
# plugins watch: a warning when the OS or any plugin has an update; read-only.
set -euo pipefail
# shellcheck source=_lib.sh
source "$(dirname "$0")/_lib.sh"
rows=$(plugin_rows) || { h9g_check fail "can't list the plugins on ${SSH_DEST}"; exit 0; }
os=$(printf '%s\n' "$rows" | awk -F'\t' '$1 == "unRAIDServer" && $4 == "update available" { print $2 " -> " $3 }')
n=$(printf '%s\n' "$rows" | awk -F'\t' '$1 != "unRAIDServer" && $4 == "update available"' | grep -c . || true)
[ -z "$os" ] || h9g_check warn "an Unraid OS update is available: $os" "unRAIDServer"
[ "$n" = 0 ] || h9g_check warn "$n plugin update(s) available (plugins update)" "plugins"
[ -n "$os" ] || [ "$n" != 0 ] || h9g_check ok "the OS and every plugin are up to date"
