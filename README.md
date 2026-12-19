# h9g-pack-unraid

A pack for [h9g](https://github.com/maxandcheeses/h9g), the k9s-style live view for your homelab:
**Unraid**. The array, VMs as guests, and read-only checks that never wake a
sleeping disk. Unraid's Docker containers come from the
[docker pack](https://github.com/maxandcheeses/h9g-pack-docker), which knows
Unraid templates: add both.

## What you get

| Playbook | In the live view | Actions (keys) |
| --- | --- | --- |
| `vms` | a server's guests (`vm/NAME`) | `u` start, `x` shut down, `^K` stop, `r` reboot, `e` edit (name, vCPUs, memory, autostart, interfaces, disk sizes), `d` describe; in `a`: reset, raw (its libvirt XML in your editor) |
| `array` | `a` on the server | `status`; `start`; `start-with-password` (the encryption passphrase goes over ssh's stdin into `/root/keyfile`, removed afterwards); `stop` (its plan says what stops with the array, and a parity check it would cancel) |
| `debug` | `a` on the server | read-only: overview, array, SMART (never wakes a disk), temperatures, Docker, VMs, plugins, syslog, dmesg, top, network |

A running VM is entered over ssh: its address from `virsh domifaddr`, or an
ssh config entry you link to it. If it runs Docker, the docker pack's tables
work there.

## Settings

Set these in h9g's `local.env` (`h9g info` shows where; its `local.env.example` lists them). Every action also gets the host it runs on (`TARGET_HOST`, `TARGET_PORT`, `TARGET_USER`, `TARGET_ALIAS`, `TARGET_KEY`, `TARGET_PLATFORM`) from h9g: the host you added with `n`, or picked from `~/.ssh/config`.

| Setting | What it is | Default |
| --- | --- | --- |
| `UNRAID_HOST` | the Unraid server (an address or an ssh config alias) | — |
| `UNRAID_SSH_PORT / UNRAID_SSH_USER` | ssh to it | 22 / root |
| `UNRAID_STOP_TIMEOUT` | seconds a clean stop waits | 120 |
| `UNRAID_STACKS_DIR` | Compose projects on the server (the docker pack's `:compose`) | — |


## Layout

`playbooks/<name>/playbook.json` says what each action takes and whether it
changes anything; one script per action. Shared code is in `lib/`: `vm.sh`
(virsh helpers) and `vmedit.py` (VM edit plans; built on h9g's
`lib/edit.py`).

## Install

You need [h9g](https://github.com/maxandcheeses/h9g) (macOS, Debian, Alpine or Fedora; Python 3.9+, and
Docker or Podman for container mode). In its live view:

1. `:packs` lists `unraid` among the packs h9g offers.
2. `n` on that row fetches it and shows the review: the commit h9g was
   tested with, what each playbook may read and reach.
3. **Trust** pins that commit. Nothing runs before you confirm, and a later
   commit isn't trusted until you review it the same way (`e` on the row
   fetches the newest).

Any other commit, tag or branch: `n` on the packs table with this
repository's URL. To read it yourself first:

```bash
git clone https://github.com/maxandcheeses/h9g-pack-unraid.git && cd h9g-pack-unraid
git log -p                                        # what you are about to trust
python3 -m homelab_cli.lint --pack unraid         # in h9g's checkout: static checks; never runs it
```

Pack playbooks reach your hosts over ssh only once you allow it: in h9g's
`config/runtime.local.json`, set `"packs": true` on the `~/.ssh` mount (h9g's
README, Setup). Even then only the actions that name `ssh` in their `mounts`
get your keys.

## Safety

- **Every change shows its plan first**: the exact commands, in a confirm.
  Nothing changes until you pick Run (or Apply).
- **`debug` is read-only**: no restarts, writes or free-form commands, and
  nothing that wakes sleeping disks.
- **Sandboxed**: pack playbooks run in h9g's container, with this checkout and
  h9g's `lib/` read-only. Each action gets only the settings it names (from
  the list in `homelab-pack.json`), never your whole config.
- **Your access rules apply**: h9g's `config/access.local.json` can allow
  these playbooks `all`, `read-only` or `none`, per playbook or action.
- **No secrets in the repository**: hosts, addresses and credentials stay in
  your gitignored h9g config.

## Testing

`tests/fixtures/*.json` (3 fixtures) run this pack's playbooks
through h9g's engine against stand-in tools (`qm`, `docker`, `journalctl`...),
so nothing touches a real host:

```bash
python3 -m homelab_cli.testkit /path/to/h9g-pack-unraid     # in h9g's checkout
```

Changes follow h9g's [docs/STANDARD.md](https://github.com/maxandcheeses/h9g/blob/main/docs/STANDARD.md)
(playbook.json, the keys, the guest verbs) and
[docs/PACKS.md](https://github.com/maxandcheeses/h9g/blob/main/docs/PACKS.md) (packs and their security
model). Every playbook change comes with a fixture where a stand-in host can
show it.

## License

Copyright (C) 2026 Maxwell Luong

This pack is free software: you can redistribute it and/or modify it under the
terms of the GNU General Public License as published by the Free Software
Foundation, either version 3 of the License, or (at your option) any later
version. It is distributed in the hope that it will be useful, but WITHOUT
ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS
FOR A PARTICULAR PURPOSE. See [LICENSE](LICENSE) for the full text
(GPL-3.0-or-later).
