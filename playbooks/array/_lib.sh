# shellcheck shell=bash
# shellcheck disable=SC2034  # MD_STATE, CONTAINERS... are read by the actions
# What the array actions share: lib/, the connection, and the array's state
# (Unraid's /var/local/emhttp/var.ini and disks.ini). Starting and stopping go
# through emcmd, as the web UI's buttons do. playbook.json says what each
# action takes; h9g checks the inputs before this runs.
LIB=${HOMELAB_LIB:-$(cd "$(dirname "$0")/../.." && pwd)/lib}
# shellcheck source=/dev/null
source "$LIB/common.sh"
# shellcheck source=/dev/null
source "$LIB/h9g.sh"
require_cmd ssh

connect() {
  choose_ssh_target "Unraid server" "${UNRAID_HOST:-}" "${UNRAID_SSH_PORT:-22}" "${UNRAID_SSH_USER:-root}"
}

# array_state -> MD_STATE FS_STATE RESYNC RESYNC_POS DISKS DISABLED INVALID
# ENCRYPTED KEYFILE EMCMD CONTAINERS VMS, read on the server (read-only).
array_state() {
  local out line key value
  out=$(ssh_script <<'REMOTE'
VAR=/var/local/emhttp/var.ini
[ -r "$VAR" ] || { echo "unraid=no"; exit 0; }
echo unraid=yes
v() { sed -n "s/^$1=\"\(.*\)\"\$/\1/p" "$VAR" | head -1; }
echo "md_state=$(v mdState)"
echo "fs_state=$(v fsState)"
echo "resync=$(v mdResync)"
echo "resync_pos=$(v mdResyncPos)"
echo "disks=$(v mdNumDisks)"
echo "disabled=$(v mdNumDisabled)"
echo "invalid=$(v mdNumInvalid)"
echo "encrypted=$(grep -cE '^(fsType="luks|luksState="[1-9])' /var/local/emhttp/disks.ini 2>/dev/null)"
if [ -e /root/keyfile ]; then echo keyfile=yes; else echo keyfile=no; fi
echo "emcmd=$(command -v emcmd 2>/dev/null || { [ -x /usr/local/sbin/emcmd ] && echo /usr/local/sbin/emcmd; })"
echo "containers=$(docker ps -q 2>/dev/null | grep -c .)"
echo "vms=$(virsh list --name --state-running 2>/dev/null | grep -c .)"
REMOTE
  ) || die "can't read the array's state on ${SSH_DEST}"
  MD_STATE='' FS_STATE='' RESYNC=0 RESYNC_POS=0 DISKS='' DISABLED=0 INVALID=0 ENCRYPTED=0 KEYFILE=no EMCMD='' CONTAINERS=0 VMS=0
  local unraid=''
  while IFS= read -r line; do
    key=${line%%=*} value=${line#*=}
    case "$key" in
      unraid) unraid=$value ;;
      md_state) MD_STATE=$value ;;
      fs_state) FS_STATE=$value ;;
      resync) RESYNC=$(_num "$value") ;;
      resync_pos) RESYNC_POS=$(_num "$value") ;;
      disks) DISKS=$value ;;
      disabled) DISABLED=$(_num "$value") ;;
      invalid) INVALID=$(_num "$value") ;;
      encrypted) ENCRYPTED=$(_num "$value") ;;
      keyfile) KEYFILE=$value ;;
      emcmd) case "$value" in /*) case "$value" in *[!A-Za-z0-9/_.-]*) ;; *) EMCMD=$value ;; esac ;; esac ;;
      containers) CONTAINERS=$(_num "$value") ;;
      vms) VMS=$(_num "$value") ;;
    esac
  done <<LIST
$out
LIST
  [ "$unraid" = yes ] || h9g_refuse "${SSH_DEST} isn't an Unraid server (no /var/local/emhttp/var.ini)"
  [ -n "$MD_STATE" ] || die "${SSH_DEST}: var.ini has no mdState"
}

_num() { case "$1" in ''|*[!0-9]*) echo 0 ;; *) echo "$1" ;; esac; }

# resync_text -> "parity check 42% done" while one runs, else "".
resync_text() {
  if [ "$RESYNC" -gt 0 ]; then echo "a parity check or rebuild is running ($((RESYNC_POS * 100 / RESYNC))% done)"; fi
}

is_started() { array_state; [ "$MD_STATE" = STARTED ]; }
is_stopped() { array_state; [ "$MD_STATE" = STOPPED ]; }

# start_checks [password] -> refuses what emcmd can't start on its own.
start_checks() {
  [ "$MD_STATE" != STARTED ] || h9g_nothing "The array is already started."
  [ -n "$EMCMD" ] || h9g_refuse "no emcmd on ${SSH_DEST} (Unraid 6.9 or newer has it): start it in the web UI"
  [ "$MD_STATE" = STOPPED ] || h9g_refuse "the array is ${MD_STATE}: start it in the web UI (Main), which asks about its disks"
  [ "$INVALID" = 0 ] || h9g_refuse "${INVALID} disk(s) are invalid: start it in the web UI (Main), which asks about them"
}

# start_wait TIMEOUT -> waits for STARTED, or dies saying why it may not have.
start_wait() {
  wait_until "$1" 3 "the array to start" is_started && return 0
  die "the array is still ${MD_STATE} after $1s${2:+ ($2)}: see the web UI (Main) or the debug logs"
}
