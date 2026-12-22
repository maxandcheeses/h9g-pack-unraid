#!/usr/bin/env bash
# plugins list: a row per plugin (unRAIDServer: the OS).
set -euo pipefail
# shellcheck source=_lib.sh
source "$(dirname "$0")/_lib.sh"
rows=$(plugin_rows) || die "can't list the plugins on ${SSH_DEST}"
while IFS=$'\t' read -r n have new st r; do
  [ -n "$n" ] || continue
  h9g_row "$n" "$have" "$new" "$st" "$r"
done <<<"$rows"
