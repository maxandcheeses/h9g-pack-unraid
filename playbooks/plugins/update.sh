#!/usr/bin/env bash
# plugins update: `plugin update NAME.plg` for each with an update (or each
# given), the OS (unRAIDServer) last: it takes effect at the next reboot.
set -euo pipefail
# shellcheck source=_lib.sh
source "$(dirname "$0")/_lib.sh"
rows=$(plugin_rows) || die "can't list the plugins on ${SSH_DEST}"
want=${H9G_IN_PLUGIN:-}
cmds=() os=0
while IFS=$'\t' read -r n _ _ st _; do
  [ -n "$n" ] || continue
  if [ -n "$want" ]; then printf '%s\n' "$want" | grep -qx -- "$n" || continue
  elif [ "$st" != "update available" ]; then continue; fi
  [[ "$n" =~ ^[A-Za-z0-9][A-Za-z0-9._+-]*$ ]] || h9g_refuse "not a plugin name: $n"
  if [ "$n" = unRAIDServer ]; then os=1; continue; fi
  cmds+=("plugin update $n.plg")
done <<<"$rows"
if [ -n "$want" ]; then
  while IFS= read -r w; do
    [ -n "$w" ] || continue
    printf '%s\n' "$rows" | cut -f1 | grep -qx -- "$w" || h9g_refuse "--plugin: ${SSH_DEST} has no plugin $w"
  done <<<"$want"
fi
[ "$os" = 0 ] || cmds+=("plugin update unRAIDServer.plg")
[ ${#cmds[@]} -gt 0 ] || h9g_nothing "Nothing to change: every plugin on ${SSH_DEST} is up to date (as of the last check; Ctrl-R checks again)."
if h9g_planning; then
  echo "Update ${#cmds[@]} plugin(s) on ${SSH_DEST}"
  [ "$os" = 0 ] || echo "The OS (unRAIDServer) is among them: it takes effect at the next reboot, which this never does."
  for c in "${cmds[@]}"; do h9g_plan "$c"; done
  exit 0
fi
n=0
for c in "${cmds[@]}"; do
  n=$((n + 1)); h9g_progress "$n" "${#cmds[@]}" "$c"
  ssh_run "$c" || die "stopped at: $c"
done
ok "updated ${#cmds[@]} plugin(s)$([ "$os" = 0 ] || echo '; reboot to run the new OS')"
