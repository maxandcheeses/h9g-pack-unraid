#!/usr/bin/env bash
# @name: Update
# @description: Pull the container's image, and restart it on the new one if you say so
# @flags: [--kind docker] [--guest NAME] [--then-restart] [--host HOST [--port N] [--user U] | --ssh-alias NAME] [--yes]
# @asks: then-restart
# @settings: UNRAID_HOST UNRAID_SSH_PORT UNRAID_SSH_USER UNRAID_STOP_TIMEOUT
# @mounts: ssh
# @order: 95
#
# Pulls the image the container was made from (docker pull). A container
# keeps running the image it was created with, so using the new one means
# re-creating it: --then-restart does that the way Unraid's Docker page does
# ("apply update": its update_container script, from the container's
# template, same settings), which pulls, re-creates and starts it. Without
# --then-restart only the image is pulled: the live view then marks the container
# [new image pulled] until it is re-created.
#
# Containers only, and --then-restart only for one made from an Unraid template
# (a compose stack's are updated through its stack). Confirms first;
# unattended runs need --guest and --yes.

set -euo pipefail
# shellcheck disable=SC2034  # read by lib/dockerguests.sh
ACTION='update'
# shellcheck source=/dev/null
source "$(dirname "$0")/_lib.sh"

[ "${KIND_ONLY:-docker}" = docker ] || usage_error "only containers have an image to update (--kind docker)"
KIND_ONLY=docker
dg_guest
IMAGE=$(ssh_run "docker inspect -f '{{.Config.Image}}' '$GUEST'")
case "$IMAGE" in ''|-*|*[!A-Za-z0-9._/:@-]*) die "container '$GUEST' has no image name docker can pull ($IMAGE)" ;; esac
UPDATER=/usr/local/emhttp/plugins/dynamix.docker.manager/scripts/update_container
TEMPLATE=/boot/config/plugins/dockerMan/templates-user/my-$GUEST.xml
before=$(ssh_run "docker image inspect -f '{{.Id}}' '$IMAGE' 2>/dev/null || true")

if [ "$THEN_RESTART" = 1 ]; then
  ssh_run "[ -x '$UPDATER' ] && [ -f '$TEMPLATE' ]" 2>/dev/null \
    || die "$WHAT wasn't made from an Unraid template ($TEMPLATE): pull its image without --then-restart, or update the stack it comes from"
  cmd="$UPDATER '$GUEST'"
  step "Update $WHAT on ${SSH_DEST}: pull $IMAGE, then re-create it from its Unraid template and start it"
else
  cmd="docker pull '$IMAGE'"
  step "Update $WHAT on ${SSH_DEST}: pull $IMAGE (it keeps running its current image until it is re-created)"
fi
echo "  \$ $cmd"
if ! confirm "Run this on ${SSH_DEST}?"; then
  info "Nothing changed (unattended runs need --yes)."
  exit 1
fi
ssh_run "$cmd"
after=$(ssh_run "docker image inspect -f '{{.Id}}' '$IMAGE' 2>/dev/null || true")
running=$(ssh_run "docker inspect -f '{{.Image}}' '$GUEST' 2>/dev/null || true")
if [ "$THEN_RESTART" = 1 ]; then
  ok "$WHAT is now $(guest_status), on ${after:0:19}"
elif [ "$before" = "$after" ]; then
  info "Nothing changed: $IMAGE was already the newest."
  [ "$running" = "$after" ] || info "$WHAT still runs an older image: update it with restart to use $IMAGE"
else
  ok "pulled a new $IMAGE; $WHAT keeps its current image until it is re-created (update with restart)"
fi
