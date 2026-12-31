#!/usr/bin/env python3
"""Inspect the local ZERO idle clip. Does not upload or import."""

from __future__ import annotations

import json
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
GLB = (
    ROOT
    / "local-work/art-sources/VANTA_FRONT_OPERATOR_HUMAN_SHAPE_REVIEW/Animated/Dot_Import_Repair/ZERO_Dot_Atlas.glb"
)
OUT = Path(__file__).resolve().parent / "idle-glb-inspect.log"


def load_glb(path: Path) -> tuple[dict, memoryview]:
    data = path.read_bytes()
    length = struct.unpack_from("<I", data, 8)[0]
    off = 12
    chunks: list[tuple[bytes, memoryview]] = []
    while off < length:
        clen, ctype = struct.unpack_from("<I4s", data, off)
        off += 8
        chunks.append((ctype, memoryview(data)[off : off + clen]))
        off += clen
    return json.loads(bytes(chunks[0][1])), chunks[1][1]


def acc_values(js: dict, blob: memoryview, idx: int) -> list:
    acc = js["accessors"][idx]
    view = js["bufferViews"][acc["bufferView"]]
    start = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
    ctype = acc["componentType"]
    typ = acc["type"]
    count = acc["count"]
    ncomp = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[typ]
    fmt = {5126: "f", 5123: "H", 5125: "I", 5121: "B"}[ctype]
    size = {"f": 4, "H": 2, "I": 4, "B": 1}[fmt]
    stride = view.get("byteStride", size * ncomp)
    out = []
    for i in range(count):
        vals = struct.unpack_from("<" + fmt * ncomp, blob, start + i * stride)
        out.append(vals if ncomp > 1 else vals[0])
    return out


def fmt_vals(value) -> str:
    if isinstance(value, tuple):
        return "(" + ", ".join(f"{x:.4f}" for x in value) + ")"
    return f"{value:.4f}"


def main() -> None:
    js, blob = load_glb(GLB)
    nodes = js["nodes"]
    anim = js["animations"][0]
    lines = [f"anim={anim['name']} channels={len(anim['channels'])}"]
    lines.append("REST")
    for node in nodes:
        name = node.get("name")
        if name in (None, "VF_ZERO_CombinedSkin", "VF_ZERO_RigCandidate"):
            continue
        t = node.get("translation", [0, 0, 0])
        r = node.get("rotation", [0, 0, 0, 1])
        lines.append(f"{name:12} t={fmt_vals(tuple(t))} r={fmt_vals(tuple(r))}")
    lines.append("CHANNELS")
    for ch in anim["channels"]:
        samp = anim["samplers"][ch["sampler"]]
        node = nodes[ch["target"]["node"]]["name"]
        path = ch["target"]["path"]
        times = acc_values(js, blob, samp["input"])
        vals = acc_values(js, blob, samp["output"])
        mid = vals[len(vals) // 2]
        lines.append(
            f"{node:12} {path:12} n={len(times)} t0={times[0]:.3f} tN={times[-1]:.3f} "
            f"interp={samp.get('interpolation', 'LINEAR')} v0={fmt_vals(vals[0])} vMid={fmt_vals(mid)}"
        )
    OUT.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print("\n".join(lines))


if __name__ == "__main__":
    main()
