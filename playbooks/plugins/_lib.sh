# shellcheck shell=bash
# shellcheck disable=SC2034  # read by the actions
# What the plugins actions share (docs/STANDARD.md §7.5): lib/, the
# connection, and the plugins Unraid has (/boot/config/plugins/*.plg, the OS
# itself as unRAIDServer.plg), with Unraid's own `plugin` command: version
# (what is installed) and check (its author's newest, fetched).
LIB=${HOMELAB_LIB:-$(cd "$(dirname "$0")/../../.." && pwd)/lib}
# shellcheck source=/dev/null
source "$LIB/common.sh"
# shellcheck source=/dev/null
source "$LIB/h9g.sh"
choose_ssh_target "Unraid server" "${UNRAID_HOST:-}" "${UNRAID_SSH_PORT:-22}" "${UNRAID_SSH_USER:-root}"

# plugin_rows -> lines PLUGIN<TAB>INSTALLED<TAB>AVAILABLE<TAB>STATUS<TAB>REBOOT
plugin_rows() {
  ssh_script <<'REMOTE' | awk -F'\t' -v OFS='\t' '$1 == "row" { $1 = ""; sub(/^\t/, ""); print }'
command -v plugin >/dev/null 2>&1 || { echo "no plugin command: not Unraid?" >&2; exit 1; }
for p in $(ls -1 /boot/config/plugins 2>/dev/null); do
  case "$p" in *.plg) ;; *) continue ;; esac
  f=/boot/config/plugins/$p n=${p%.plg}
  have=$(plugin version "$f" 2>/dev/null | tail -n 1)
  new=$(plugin check "$n.plg" 2>/dev/null | tail -n 1)
  case "$new" in [0-9]*) ;; *) new="" ;; esac
  if [ -z "$new" ]; then st="unknown: no answer"
  elif [ "$new" = "$have" ]; then st="up to date"
  else st="update available"; fi
  r=""; [ "$n" != unRAIDServer ] || r=yes
  printf 'row\t%s\t%s\t%s\t%s\t%s\n' "$n" "$have" "$new" "$st" "$r"
done
REMOTE
}
