#!/usr/bin/env python3
"""Bake the local ZERO menu idle into a Luau Bone.Transform table. No upload."""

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
OUT = ROOT / "src/client/menu/ZeroMenuIdle.luau"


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


def qnorm(q):
    x, y, z, w = q
    n = math.sqrt(x * x + y * y + z * z + w * w) or 1.0
    return (x / n, y / n, z / n, w / n)


def qmul(a, b):
    ax, ay, az, aw = a
    bx, by, bz, bw = b
    return qnorm(
        (
            aw * bx + ax * bw + ay * bz - az * by,
            aw * by - ax * bz + ay * bw + az * bx,
            aw * bz + ax * by - ay * bx + az * bw,
            aw * bw - ax * bx - ay * by - az * bz,
        )
    )


def qinv(q):
    x, y, z, w = q
    return (-x, -y, -z, w)


def convert_quat(q):
    # 180 deg about Y: (x, y, z, w) -> (x, -y, z, -w) wait, derive from matrix.
    # For M = diag(-1,1,-1), conjugated rotation keeps x and z, flips y? Verify below.
    x, y, z, w = qnorm(q)
    return qnorm((x, -y, z, -w))


def convert_quat_checked(q):
    # Build matrix, conjugate by M, convert back.
    x, y, z, w = qnorm(q)
    r = [
        [1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
        [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
        [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)],
    ]
    m = [[-1, 0, 0], [0, 1, 0], [0, 0, -1]]
    rp = [[sum(m[i][k] * r[k][j] for k in range(3)) for j in range(3)] for i in range(3)]
    rp = [[sum(rp[i][k] * m[k][j] for k in range(3)) for j in range(3)] for i in range(3)]
    trace = rp[0][0] + rp[1][1] + rp[2][2]
    if trace > 0:
        s = math.sqrt(trace + 1.0) * 2
        qw = 0.25 * s
        qx = (rp[2][1] - rp[1][2]) / s
        qy = (rp[0][2] - rp[2][0]) / s
        qz = (rp[1][0] - rp[0][1]) / s
    elif rp[0][0] > rp[1][1] and rp[0][0] > rp[2][2]:
        s = math.sqrt(1.0 + rp[0][0] - rp[1][1] - rp[2][2]) * 2
        qw = (rp[2][1] - rp[1][2]) / s
        qx = 0.25 * s
        qy = (rp[0][1] + rp[1][0]) / s
        qz = (rp[0][2] + rp[2][0]) / s
    elif rp[1][1] > rp[2][2]:
        s = math.sqrt(1.0 + rp[1][1] - rp[0][0] - rp[2][2]) * 2
        qw = (rp[0][2] - rp[2][0]) / s
        qx = (rp[0][1] + rp[1][0]) / s
        qy = 0.25 * s
        qz = (rp[1][2] + rp[2][1]) / s
    else:
        s = math.sqrt(1.0 + rp[2][2] - rp[0][0] - rp[1][1]) * 2
        qw = (rp[1][0] - rp[0][1]) / s
        qx = (rp[0][2] + rp[2][0]) / s
        qy = (rp[1][2] + rp[2][1]) / s
        qz = 0.25 * s
    return qnorm((qx, qy, qz, qw))


def sample(times, values, t):
    if t <= times[0]:
        return values[0]
    if t >= times[-1]:
        return values[-1]
    for i in range(len(times) - 1):
        if times[i] <= t <= times[i + 1]:
            span = times[i + 1] - times[i]
            a = 0.0 if span <= 1e-8 else (t - times[i]) / span
            q0 = values[i]
            q1 = values[i + 1]
            if sum(q0[k] * q1[k] for k in range(4)) < 0:
                q1 = tuple(-x for x in q1)
            mixed = tuple(q0[k] + (q1[k] - q0[k]) * a for k in range(4))
            return qnorm(mixed)
    return values[-1]


def main() -> None:
    js, blob = load_glb(GLB)
    nodes = js["nodes"]
    anim = js["animations"][0]
    rest = {}
    for node in nodes:
        name = node.get("name")
        if not name or name.startswith("VF_"):
            continue
        rest[name] = convert_quat_checked(tuple(node.get("rotation", [0, 0, 0, 1])))

    tracks: dict[str, list[tuple[float, tuple[float, float, float, float]]]] = {}
    duration = 4.0
    for ch in anim["channels"]:
        if ch["target"]["path"] != "rotation":
            continue
        name = nodes[ch["target"]["node"]]["name"]
        samp = anim["samplers"][ch["sampler"]]
        times = acc_values(js, blob, samp["input"])
        values = [tuple(v) for v in acc_values(js, blob, samp["output"])]
        duration = max(duration, times[-1] - times[0])
        t0 = times[0]
        keys = []
        count = 61 if len(values) > 2 else 1
        for i in range(count):
            t = 0.0 if count == 1 else (duration * i / (count - 1))
            anim_q = convert_quat_checked(sample(times, values, t0 + t))
            transform = qmul(qinv(rest[name]), anim_q)
            keys.append((t, transform))
        tracks[name] = keys

    lines = [
        "--!strict",
        "-- Cosmetic lobby idle baked from the local ZERO_Dot_Atlas.glb clip",
        "-- VF_ZERO_MenuIdle_Prototype_4s. The imported Roblox model dropped the clip.",
        "-- No upload. Bone.Transform is rest-relative so ScaleTo stays valid.",
        "",
        "local ZeroMenuIdle = {}",
        f"ZeroMenuIdle.Duration = {duration:.4f}",
        "ZeroMenuIdle.Tracks = {",
    ]
    for name in sorted(tracks):
        lines.append(f'\t["{name}"] = {{')
        for t, q in tracks[name]:
            lines.append(
                "\t\t{ %.4f, %.6f, %.6f, %.6f, %.6f }," % (t, q[0], q[1], q[2], q[3])
            )
        lines.append("\t},")
    lines += [
        "}",
        "",
        "local function sampleTrack(keys: { { number } }, time: number): CFrame",
        "	if #keys == 1 or time <= keys[1][1] then",
        "		local k = keys[1]",
        "		return CFrame.new(0, 0, 0, k[2], k[3], k[4], k[5])",
        "	end",
        "	if time >= keys[#keys][1] then",
        "		local k = keys[#keys]",
        "		return CFrame.new(0, 0, 0, k[2], k[3], k[4], k[5])",
        "	end",
        "	for index = 1, #keys - 1 do",
        "		local a = keys[index]",
        "		local b = keys[index + 1]",
        "		if time >= a[1] and time <= b[1] then",
        "			local span = math.max(1e-5, b[1] - a[1])",
        "			local alpha = (time - a[1]) / span",
        "			local qa = CFrame.new(0, 0, 0, a[2], a[3], a[4], a[5])",
        "			local qb = CFrame.new(0, 0, 0, b[2], b[3], b[4], b[5])",
        "			return qa:Lerp(qb, alpha)",
        "		end",
        "	end",
        "	local last = keys[#keys]",
        "	return CFrame.new(0, 0, 0, last[2], last[3], last[4], last[5])",
        "end",
        "",
        "function ZeroMenuIdle.apply(model: Model, time: number, animate: boolean)",
        "	local clock = if animate then time % ZeroMenuIdle.Duration else 0",
        "	for _, item in model:GetDescendants() do",
        "		if item:IsA(\"Bone\") then",
        "			local keys = ZeroMenuIdle.Tracks[item.Name]",
        "			if keys then",
        "				item.Transform = sampleTrack(keys, clock)",
        "			end",
        "		end",
        "	end",
        "end",
        "",
        "return ZeroMenuIdle",
        "",
    ]
    OUT.write_text("\n".join(lines), encoding="utf-8")
    print(f"wrote {OUT} bones={len(tracks)} duration={duration:.3f}")


if __name__ == "__main__":
    main()
