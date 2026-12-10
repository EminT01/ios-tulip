#!/usr/bin/env python3
"""Reorder and tag tulip ADT CPU nodes for TOPAZ_MIXED (16K Gold + 4K Silver AMP).

In 16K mixed-granule mode, the kernel boots on Gold0 (MPIDR 0x100):
  - cpu0..cpu3 -> Gold  (MPIDR 0x100..0x103, cluster-id 0, cluster-type 'P', cpu0='running')
  - cpu4..cpu7 -> Silver (MPIDR 0x000..0x003, cluster-id 1, cluster-type 'E', state='stopped')

Usage: python3 tools/mkadt_tulip_mixed.py IN.adt OUT.adt
"""
import struct
import sys
import os

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import adt


def u32(v):
    return struct.pack("<I", v)


def put(node, key, value):
    for i, (k, flag, _v) in enumerate(node.props):
        if k == key:
            node.props[i] = (k, flag, value)
            return
    node.props.append((key, 0, value))


def main():
    if len(sys.argv) != 3:
        print(f"Usage: {sys.argv[0]} IN.adt OUT.adt", file=sys.stderr)
        sys.exit(1)

    root, _ = adt.parse(open(sys.argv[1], "rb").read())
    cpus = next(c for c in root.children if c.name == "cpus")
    nodes = [c for c in cpus.children if c.name.startswith("cpu")]

    # Map existing nodes by MPIDR (reg)
    by_mpidr = {}
    for n in nodes:
        reg = struct.unpack("<I", n.prop("reg")[:4])[0]
        by_mpidr[reg] = n

    ordered_specs = [
        (0, 0x100, True,  "running"),
        (1, 0x101, True,  "stopped"),
        (2, 0x102, True,  "stopped"),
        (3, 0x103, True,  "stopped"),
        (4, 0x000, False, "stopped"),
        (5, 0x001, False, "stopped"),
        (6, 0x002, False, "stopped"),
        (7, 0x003, False, "stopped"),
    ]

    new_children = [c for c in cpus.children if not c.name.startswith("cpu")]
    for idx, mpidr, is_gold, state in ordered_specs:
        n = by_mpidr.get(mpidr)
        if n is None:
            raise RuntimeError(f"Missing CPU node for MPIDR {mpidr:#x} in input ADT")
        put(n, "name", f"cpu{idx}\0".encode())
        put(n, "cpu-id", u32(idx))
        put(n, "cluster-id", u32(0 if is_gold else 1))
        put(n, "cluster-type", u32(ord("P") if is_gold else ord("E")))
        put(n, "die-cluster-id", u32(0 if is_gold else 1))
        put(n, "cluster-core-id", u32(mpidr & 0xff))
        put(n, "l2-cache-id", u32(0 if is_gold else 1))
        put(n, "state", state.encode() + b"\0")
        put(n, "clock-frequency", u32(1804800000 if is_gold else 1612800000))
        # SweetCPU matches IONameMatch 'qcom,kryo470' for all AMP cores
        put(n, "compatible", b"qcom,kryo470\0ARM,v8\0\0")
        new_children.append(n)

    cpus.children = new_children
    blob = adt.serialize(root)
    open(sys.argv[2], "wb").write(blob)
    print(f"[+] {sys.argv[2]}: {len(blob)} bytes, 8 AMP CPU nodes (Gold0=0x100 running)")


if __name__ == "__main__":
    main()
