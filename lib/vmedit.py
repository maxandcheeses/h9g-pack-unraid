#!/usr/bin/env python3
"""The unraid pack's edit plans (h9g docs/STANDARD.md §7.8): a libvirt VM's
settings (name, vCPUs, memory, autostart, NICs, disk resizes), from its
domain XML:

  vmedit.py values|plan libvirt --xml F --disks F --state S --autostart yes|no [--want F --script S]

The shared part (Spec, Plan, sizes, quoting, the command line) is h9g's
lib/edit.py; lib/edit.sh runs this module ($EDIT_PY, set by this pack's
lib/). Python 3.9+, standard library only.
"""

import os
import re
import sys
import xml.etree.ElementTree as ET
from typing import Dict, List, Tuple

sys.path.insert(0, os.environ.get("HOMELAB_LIB") or os.path.join(os.path.dirname(os.path.abspath(__file__)),
                                                                 "..", "..", "..", "lib"))
import edit as E  # noqa: E402
from edit import (  # noqa: E402  (h9g's lib/edit.py)
    NOTHING, Plan, Refused, Spec, fmt_size, parse_size, parse_yesno, q, read, same_ct, yesno)


# ------------------------------------------------------------------ libvirt VMs (Unraid)

VM_FIELDS = [("name", "one"), ("vcpus", "one"), ("memory", "one"), ("autostart", "one"), ("nic", "list"),
             ("resize", "list")]


def vm_now(root, autostart: bool, disks: Dict[str, Tuple[str, int]]) -> Dict[str, object]:
    mem = root.find("memory")
    unit = {"b": 1, "bytes": 1, "KiB": 1024, "k": 1024, "MiB": 1024 ** 2, "M": 1024 ** 2,
            "GiB": 1024 ** 3, "G": 1024 ** 3}
    size = int(mem.text.strip()) * unit.get(mem.get("unit", "KiB"), 1024) if mem is not None and mem.text else 0
    nics = []
    for i in root.findall("devices/interface"):
        src = i.find("source")
        parts = []
        if src is not None and src.get("bridge"):
            parts.append(f"bridge={src.get('bridge')}")
        elif src is not None and src.get("network"):
            parts.append(f"network={src.get('network')}")
        mac = i.find("mac")
        if mac is not None:
            parts.append(f"mac={mac.get('address')}")
        model = i.find("model")
        if model is not None:
            parts.append(f"model={model.get('type')}")
        nics.append(",".join(parts))
    return {"name": root.findtext("name", ""), "vcpus": (root.findtext("vcpu") or "").strip(),
            "memory": fmt_size(size), "autostart": yesno(autostart), "nic": nics,
            "resize": [f"{dev}={fmt_size(cap) or cap}" for dev, (_, cap) in sorted(disks.items())]}


def plan_vm(args, want) -> int:
    xml = read(args.xml)
    root = ET.fromstring(xml)
    disks = {}
    for line in read(args.disks).splitlines():
        dev, path, cap = (line.split("\t") + ["", "", ""])[:3]
        if dev and path and cap.isdigit():
            disks[dev] = (path, int(cap))
    running = args.state == "running"
    now = vm_now(root, args.autostart == "yes", disks)
    spec = Spec(VM_FIELDS, now, [], ["then-restart"])
    if args.mode == "values":
        print(spec.values())
        return 0
    ch = spec.wanted(want, same_ct)
    if not ch:
        print(f"VM '{now['name']}' already has these settings.")
        return NOTHING
    plan = Plan()
    name = now["name"]
    changed_xml = False
    for f, v in ch.items():
        plan.change(f, now.get(f), v)
        if f == "name":
            if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9 _.-]*", v):
                raise Refused(f"--name must be letters, digits, space _ . - : {v}")
            if running:
                raise Refused("--name: a running VM can't be renamed: shut it down first")
        elif f == "vcpus":
            if not v.isdigit() or int(v) < 1:
                raise Refused(f"--vcpus must be a whole number: {v}")
            root.find("vcpu").text = v
            topo = root.find("cpu/topology")
            if topo is not None:
                s, t = int(topo.get("sockets", "1")), int(topo.get("threads", "1"))
                if int(v) % (s * t):
                    raise Refused(f"--vcpus: {v} doesn't fit its CPU topology ({s} sockets x {t} threads): change it with raw")
                topo.set("cores", str(int(v) // (s * t)))
            pins = root.findall("cputune/vcpupin")
            if pins and len(pins) != int(v):
                plan.notes.append(f"it pins {len(pins)} vCPUs: the pinning is left as it is (raw changes it)")
            changed_xml = True
        elif f == "memory":
            kib = parse_size(v, "memory") // 1024
            for tag in ("memory", "currentMemory"):
                el = root.find(tag)
                if el is not None:
                    el.text = str(kib)
                    el.set("unit", "KiB")
            changed_xml = True
        elif f == "autostart":
            parse_yesno(v, "autostart")
        elif f == "nic":
            devs = root.find("devices")
            old = {}
            for i in devs.findall("interface"):
                mac = i.find("mac")
                old[mac.get("address").lower() if mac is not None else id(i)] = i
            keep = set()
            for item in v:
                d = dict(p.split("=", 1) for p in item.split(",") if "=" in p)
                if not d or set(d) - {"bridge", "network", "mac", "model"} or not all(re.fullmatch(r"[A-Za-z0-9:._-]+", x) for x in d.values()):
                    raise Refused(f"--nic must be bridge=br0[,mac=..][,model=virtio]: {item}")
                el = old.get(d.get("mac", "").lower())
                if el is None:
                    el = ET.SubElement(devs, "interface", {"type": "network" if "network" in d else "bridge"})
                    el.tail = "\n    "
                    if d.get("mac"):
                        ET.SubElement(el, "mac", {"address": d["mac"]})
                    ET.SubElement(el, "source", {})
                    ET.SubElement(el, "model", {"type": d.get("model", "virtio-net")})
                keep.add(id(el))
                src = el.find("source")
                if "bridge" in d:
                    el.set("type", "bridge")
                    src.attrib.clear()
                    src.set("bridge", d["bridge"])
                elif "network" in d:
                    el.set("type", "network")
                    src.attrib.clear()
                    src.set("network", d["network"])
                if "model" in d:
                    m = el.find("model")
                    if m is None:
                        m = ET.SubElement(el, "model")
                    m.set("type", d["model"])
            for el in devs.findall("interface"):
                if id(el) not in keep:
                    devs.remove(el)
            changed_xml = True
        elif f == "resize":
            if running:
                raise Refused("--resize: shut the VM down first (a disk grows while it is off)")
            olds = dict(i.split("=", 1) for i in now["resize"])
            for item in v:
                dev, sep, size = item.partition("=")
                if not sep or dev not in disks:
                    raise Refused(f"--resize must be DISK=SIZE for one of {', '.join(disks) or 'no disks'}: {item}")
                nb = parse_size(size, "resize")
                if nb < disks[dev][1]:
                    raise Refused(f"--resize: {dev} is {olds.get(dev)}; disks only grow, never shrink")
                if nb > disks[dev][1]:
                    plan.run(f"qemu-img resize {q(disks[dev][0])} {nb}")
    if not changed_xml and not plan.script and "autostart" not in ch and "name" not in ch:
        print(f"VM '{name}' already has these settings.")
        return NOTHING
    if changed_xml:
        body = ET.tostring(root, encoding="unicode")
        mark = "HOMELAB_EOF_vm"
        plan.files.append((f"VM '{name}' (virsh dumpxml)", xml, body))
        plan.raw(f"vmxml=$(mktemp) || fail 'mktemp failed: nothing changed'\ncat > \"$vmxml\" <<'{mark}'\n{body}\n{mark}")
        plan.run('virsh define "$vmxml" >/dev/null', f"rm -f \"$vmxml\"; fail {q('virsh define refused it (above): nothing changed')}")
        plan.shown[-1] = "virsh define <the changed XML>"
        plan.raw('rm -f "$vmxml"')
        if running:
            plan.notes.append("it is running: the new definition applies at its next start")
            plan.raw("echo PENDING")
    if "autostart" in ch:
        plan.run(f"virsh autostart {'' if ch['autostart'] == 'yes' else '--disable '}{q(name)} >/dev/null")
    if "name" in ch:
        plan.run(f"virsh domrename {q(name)} {q(ch['name'])} >/dev/null")
    plan.emit(args.script, f"Edit VM '{name}':")
    return 0


# ------------------------------------------------------------------ main

def main(argv: List[str]) -> int:
    return E.run(argv, {"libvirt": plan_vm},
                 {"--xml": {}, "--disks": {}, "--state": {"default": ""}, "--autostart": {"default": "no"}},
                 prog="vmedit.py")


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
