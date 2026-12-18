# unraid

An h9g playbook pack: Unraid: the array, debug and its VMs (its Docker containers come from the docker pack).

Its playbooks are rows in the action menu (`a`) of Unraid hosts in h9g's live
view (they get the docker pack's playbooks too).

- `array` (playbook.json): its status; start it; start it with the
  encryption password (sent over ssh's stdin into `/root/keyfile`, removed
  afterwards); stop it. Each change shows its plan first (what stops with
  the array, a parity check it would cancel) and runs only after Apply.
- `debug` (v3): read-only checks: overview, dmesg, logs, top, network, array, docker, vms, smart (never wakes a disk), temps, plugins
- `vms` (v3, hidden): its VMs are its guests (`vm/NAME`): start, shut down,
  stop, restart, reset, describe, edit (name, vCPUs, memory, autostart,
  interfaces, disk sizes) and edit its XML (raw), each through virsh with a
  plan first. A running VM is entered over ssh (its addresses from `virsh
  domifaddr`; a linked ssh config entry or an h9g host first: docs/STANDARD.md
  §7.10 in h9g), with a `docker` probe. Its code is in `lib/vm.sh`, and edit plans in `lib/vmedit.py`. Its Docker containers
  (`docker/NAME`) are the docker pack's `containers`, which knows Unraid
  templates: an edit changes the template too, and `update` (the live view's
  `U`) pulls the image and with `--then-restart` re-creates the container
  from its template, as the Docker page's "apply update" does
  (`update_container`).

## Installing

h9g's live view offers it: `:packs` lists `unraid` as available, and `n` on
that row shows its review at the commit h9g was tested with and trusts it
once you confirm. Any other commit: `n` on the packs table with this
repository's URL and a tag, branch or commit. To check it yourself first:

```bash
git clone <this repository's URL> && cd h9g-pack-unraid
git log -p                                            # what you are about to trust
python3 -m homelab_cli.lint --pack unraid   # in h9g's checkout: static checks; never runs it
```

## What it can reach

Pack playbooks run in h9g's container with this checkout and h9g's `lib/`
read-only. They get only the settings listed in `homelab-pack.json` (`env`).
To reach your hosts over ssh they need your keys: set `"packs": true` on the
`~/.ssh` mount in your h9g `runtime.json` (`h9g info` shows where).

Settings a host has under its own name (`NAS_STACKS_DIR` for a host named
`nas`) can't be listed in advance, so they don't reach the pack: name hosts
after their platform (`unraid`, `pve`) or pass the matching flag.
