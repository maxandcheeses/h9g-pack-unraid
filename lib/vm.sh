# shellcheck shell=bash
# shellcheck disable=SC2034  # VM, WHAT and STATUS are read by the actions
# What the vms playbook's actions share (docs/STANDARD.md §7.1, §15): h9g's
# lib/ (common, h9g, edit), the connection to the Unraid server, and on a
# row its VM (H9G_TARGET), which must exist. An action on the host sets
# VM_ON=list first (a server without virsh lists nothing).
LIB=${HOMELAB_LIB:-$(cd "$(dirname "$0")/../../.." && pwd)/lib}
# shellcheck source=/dev/null
source "$LIB/common.sh"
# shellcheck source=/dev/null
source "$LIB/h9g.sh"
# shellcheck source=/dev/null
source "$LIB/edit.sh"
# shellcheck disable=SC2034  # read by lib/edit.sh
EDIT_PY=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/vmedit.py   # this pack's edit plans
require_cmd ssh
choose_ssh_target "Unraid server" "${UNRAID_HOST:-}" "${UNRAID_SSH_PORT:-22}" "${UNRAID_SSH_USER:-root}"

# vm_list_script -> a remote sh script printing a row per VM: ID STATUS NAME
# HOST MEM MAXMEM UPTIME ADDRESSES (memory in bytes, uptime in seconds while
# it runs; a running VM's IPv4 addresses from its guest agent, else its DHCP
# leases, else the ARP table).
vm_list_script() {
  cat <<'REMOTE'
command -v virsh >/dev/null 2>&1 || exit 0
h=$(hostname)
virsh list --all --name 2>/dev/null | while IFS= read -r n; do
  [ -n "$n" ] || continue
  st=$(virsh domstate "$n" 2>/dev/null | head -n 1)
  case "$st" in "shut off"|"") st=stopped ;; esac
  mem=$(virsh dominfo "$n" 2>/dev/null | awk -F': *' -v on="$st" '/^Used memory/ { u = $2 + 0 } /^Max memory/ { m = $2 + 0 }
        END { if (on != "running") u = 0; printf "%.0f\t%.0f", u * 1024, m * 1024 }')
  up=''
  if [ "$st" = running ] && [ -r "/var/run/libvirt/qemu/$n.pid" ]; then
    up=$(awk -v t="$(getconf CLK_TCK 2>/dev/null || echo 100)" -v b="$(cut -d' ' -f1 /proc/uptime)" \
      '{ r = substr($0, match($0, /\)[^)]*$/) + 2); split(r, f, " "); printf "%.0f", b - f[20] / t }' \
      "/proc/$(cat "/var/run/libvirt/qemu/$n.pid")/stat" 2>/dev/null) || up=''
  fi
  addr=''
  if [ "$st" = running ]; then
    for src in agent lease arp; do
      addr=$(virsh domifaddr "$n" --source "$src" 2>/dev/null | awk '$3 == "ipv4" { split($4, a, "/")
               if (a[1] !~ /^127\./) o = o (o == "" ? "" : ",") a[1] } END { print o }')
      [ -z "$addr" ] || break
    done
  fi
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$n" "$st" "$n" "$h" "${mem:-$(printf '\t')}" "$up" "$addr"
done
REMOTE
}

[ "${VM_ON:-}" != list ] || return 0

# The row's VM. Names reach remote commands inside single quotes: no quotes
# or other specials.
VM=${H9G_TARGET:-}
[ -n "$VM" ] || h9g_refuse "which VM? run it on a row"
case "$VM" in -*|*[!A-Za-z0-9\ _.-]*) h9g_refuse "not a VM name: $VM" ;; esac
WHAT="VM '$VM'"

# state -> the VM's state as the guests table says it: running, paused...,
# stopped for a shut-off one (unknown, exit 1: no such VM).
state() {
  local s
  s=$(ssh_run "virsh domstate '$VM'" 2>/dev/null | head -n 1) || { echo unknown; return 1; }
  case "$s" in "shut off") echo stopped ;; '') echo unknown; return 1 ;; *) echo "$s" ;; esac
}
STATUS=$(state) || h9g_refuse "no VM named '$VM' on ${SSH_DEST}"

# stop_timeout -> seconds a clean shutdown waits: --timeout, else
# UNRAID_STOP_TIMEOUT, else 120.
stop_timeout() {
  local t=${H9G_IN_TIMEOUT:-${UNRAID_STOP_TIMEOUT:-120}}
  case "$t" in ''|*[!0-9]*) h9g_refuse "the stop timeout must be a number of seconds: $t" ;; esac
  printf '%s' "$t"
}

# shutdown_cmd SECONDS FORCE -> the remote command for a clean shutdown that
# waits until it is shut off (FORCE=1: virsh destroy if it times out).
shutdown_cmd() {
  local kill="echo 'still running after $1s (force: hard power-off)' >&2; exit 1"
  [ "$2" != 1 ] || kill="virsh destroy '$VM' >/dev/null"
  printf "virsh shutdown '%s' >/dev/null; i=0; while [ \$i -lt %s ]; do [ \"\$(virsh domstate '%s')\" = 'shut off' ] && exit 0; sleep 3; i=\$((i + 3)); done; %s" \
    "$VM" "$1" "$VM" "$kill"
}

VM_ARGS=()
# vm_fetch -> VM_ARGS: vmedit.py's arguments for the VM: its definition,
# its disks (device, path, capacity in bytes), state and autostart.
vm_fetch() {
  local auto
  edit_dir
  ssh_run "virsh dumpxml --inactive '$VM'" >"$EDIT_DIR/vm.xml" || die "can't read $WHAT's definition"
  { printf "g='%s'\n" "$VM"; cat <<'REMOTE'
t=$(printf '\t')
virsh domblklist --details "$g" 2>/dev/null | awk 'NR > 2 && $2 == "disk" && $4 != "-" { dev = $3; $1 = $2 = $3 = ""; sub(/^ +/, ""); print dev "\t" $0 }' |
while IFS="$t" read -r dev path; do
  cap=$(virsh domblkinfo "$g" "$dev" 2>/dev/null | awk '/^Capacity/ { print $2 }')
  printf '%s\t%s\t%s\n' "$dev" "$path" "$cap"
done
REMOTE
  } | ssh_script >"$EDIT_DIR/disks"
  auto=$(ssh_run "virsh dominfo '$VM'" | awk -F': *' '/^Autostart/ { print $2 }')
  VM_ARGS=(--xml "$EDIT_DIR/vm.xml" --disks "$EDIT_DIR/disks" --state "$STATUS" --autostart "$([ "$auto" = enable ] && echo yes || echo no)")
}

# vm_xml_ok FILE -> 0 when FILE is XML with the same <name> and <uuid> as the
# definition (a changed one would define a second VM on the same disks).
vm_xml_ok() {
  python3 - "$EDIT_DIR/vm.xml" "$1" <<'PY'
import sys, xml.etree.ElementTree as ET
try:
    old, new = ET.parse(sys.argv[1]).getroot(), ET.parse(sys.argv[2]).getroot()
except ET.ParseError as exc:
    sys.exit(f"    not valid XML: {exc}")
for tag in ("name", "uuid"):
    if (old.findtext(tag) or "").strip() != (new.findtext(tag) or "").strip():
        sys.exit(f"    <{tag}> changed: rename with edit --name, never here")
PY
}
