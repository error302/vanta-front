#!/usr/bin/env python3
"""Compare GLB rest/idle against Roblox ZERO bone CFrames. Local only."""

from __future__ import annotations

import json
import math
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
GLB = (
    ROOT
    / "local-work/art-sources/VANTA_FRONT_OPERATOR_HUMAN_SHAPE_REVIEW/Animated/Dot_Import_Repair/ZERO_Dot_Atlas.glb"
)

# Roblox CFrame components dumped from RECOVERY-02 parked HumanZero.
ROBLOX = {
    "Pelvis": (0.0, 0.79, 0.01, 1, 0, 0, 0, 1, 0, 0, 0, 1),
    "Thigh.R": (0.09699689, 0.029999375, 0.0020000003, 0.98864275, 0.10544911, -0.10707979, 0.10709605, -0.9942011, 0.009732202, -0.10543258, -0.021089492, -0.9942029),
    "Thigh.L": (-0.09699689, 0.029999375, 0.0019999854, 0.98864275, -0.1054491, 0.10708013, -0.10709605, -0.9942011, 0.009732183, 0.10543292, -0.02108951, -0.9942029),
    "Spine": (0.0, 0.14999998, 0.0, 1, 0, 0, 0, 0.9997167, -0.023802781, 0, 0.023802781, 0.9997167),
    "UpperArm.L": (0.0, 0.14003222, 0.0, 0.45463762, 0.02926315, -0.89019585, -0.7917937, 0.4709775, -0.38889986, 0.40788165, 0.88165987, 0.23729447),
    "UpperArm.R": (0.0, 0.1400322, 0.0, 0.4546375, -0.029263346, 0.8901958, 0.7917938, 0.4709774, -0.38889962, -0.4078816, 0.8816598, 0.23729451),
    "Chest": (0.0, 0.21005952, 0.0, 1, 0, 0, 0, 0.99745303, 0.07132752, 0, -0.07132752, 0.99745303),
}


def load_glb(path: Path):
    data = path.read_bytes()
    length = struct.unpack_from("<I", data, 8)[0]
    off = 12
    chunks = []
    while off < length:
        clen, ctype = struct.unpack_from("<I4s", data, off)
        off += 8
        chunks.append(bytes(data[off : off + clen]))
        off += clen
    return json.loads(chunks[0]), memoryview(chunks[1])


def acc_values(js, blob, idx):
    acc = js["accessors"][idx]
    view = js["bufferViews"][acc["bufferView"]]
    start = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
    ncomp = {"SCALAR": 1, "VEC3": 3, "VEC4": 4}[acc["type"]]
    count = acc["count"]
    stride = view.get("byteStride", 4 * ncomp)
    out = []
    for i in range(count):
        vals = struct.unpack_from("<" + "f" * ncomp, blob, start + i * stride)
        out.append(vals if ncomp > 1 else vals[0])
    return out


def quat_to_mat(q):
    x, y, z, w = q
    n = math.sqrt(x * x + y * y + z * z + w * w) or 1.0
    x, y, z, w = x / n, y / n, z / n, w / n
    return [
        [1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
        [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
        [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)],
    ]


def mat_mul(a, b):
    return [[sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)] for i in range(3)]


def convert_mat(r):
    # 180 deg about Y: M = diag(-1, 1, -1); R' = M R M
    m = [[-1, 0, 0], [0, 1, 0], [0, 0, -1]]
    return mat_mul(mat_mul(m, r), m)


def roblox_rot(cf):
    # CFrame stores R00 R01 R02 R10 R11 R12 R20 R21 R22
    return [
        [cf[3], cf[4], cf[5]],
        [cf[6], cf[7], cf[8]],
        [cf[9], cf[10], cf[11]],
    ]


def frob(a, b):
    return math.sqrt(sum((a[i][j] - b[i][j]) ** 2 for i in range(3) for j in range(3)))


def main() -> None:
    js, blob = load_glb(GLB)
    nodes = {n["name"]: n for n in js["nodes"] if "name" in n}
    print("REST COMPARE")
    for name, cf in ROBLOX.items():
        node = nodes[name]
        t = node.get("translation", [0, 0, 0])
        q = node.get("rotation", [0, 0, 0, 1])
        converted_t = (-t[0], t[1], -t[2])
        converted_r = convert_mat(quat_to_mat(q))
        dt = math.sqrt(sum((converted_t[i] - cf[i]) ** 2 for i in range(3)))
        dr = frob(converted_r, roblox_rot(cf))
        print(f"{name:12} dt={dt:.5f} dr={dr:.5f} convT={tuple(round(x,4) for x in converted_t)}")

    anim = js["animations"][0]
    print("IDLE RANGE")
    for ch in anim["channels"]:
        if ch["target"]["path"] != "rotation":
            continue
        samp = anim["samplers"][ch["sampler"]]
        vals = acc_values(js, blob, samp["output"])
        name = js["nodes"][ch["target"]["node"]]["name"]
        # max quaternion distance from first key
        q0 = vals[0]
        maxd = 0.0
        for q in vals:
            d = math.sqrt(sum((q[i] - q0[i]) ** 2 for i in range(4)))
            d2 = math.sqrt(sum((q[i] + q0[i]) ** 2 for i in range(4)))
            maxd = max(maxd, min(d, d2))
        print(f"{name:12} keys={len(vals)} maxDelta={maxd:.5f} first={tuple(round(x,4) for x in q0)}")


if __name__ == "__main__":
    main()
