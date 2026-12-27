"""Bake original tiling PBR materials for the existing cyber.py 4x5 UV layout."""
import json
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2] / "assets/exports"
PALETTE = json.loads((ROOT / "Cyber.json").read_text())["palette"]
# Fixed cell indices from the segmented exports. A brass enamel replaces
# the signal-red stock. The operator retains a toned-down crimson seam.
PAINT = {
    "ARC7": {0: "192027", 1: "313C43", 2: "697479", 3: "CBD1C9", 4: "525852",
             5: "8D673E", 6: "101C23", 7: "CC8742", 9: "252D31", 16: "3B464C"},
    "CyberZero": {0: "141B23", 1: "26313A", 2: "59646D", 3: "BBC2C8", 4: "893544",
                  5: "521F2B", 7: "B63840", 9: "202833", 16: "343F4B"},
}


def tile(asset, index):
    rng = np.random.default_rng(302071 + index + 71 * (asset == "ARC7"))
    _, hex_code, metallic, roughness = PALETTE[index]
    base = np.array(list(bytes.fromhex(PAINT[asset].get(index, hex_code))), float)
    y, x = np.mgrid[0:205, 0:256]
    grain = rng.standard_normal(x.shape)

    def noise(n, m):
        # Smooth value noise. Sample centers well inside the UV gutters.
        lattice = rng.uniform(-1, 1, (m + 1, n + 1))
        u, v = x * n / 256, y * m / 205
        a, b = u.astype(int), v.astype(int)
        u, v = u - a, v - b
        u, v = u*u*(3-2*u), v*v*(3-2*v)
        return ((1-u)*lattice[b, a] + u*lattice[b, a+1])*(1-v) + (
            (1-u)*lattice[b+1, a] + u*lattice[b+1, a+1])*v

    mottling = noise(6, 5) + 0.5 * noise(21, 19) + 0.24 * noise(79, 68)
    fiber = asset == "CyberZero" and index in (1, 9)
    rubber = index == 0
    glazed = index in (6, 7, 10, 17)
    height = 0.008 * grain
    shade = 1 + 0.049 * mottling + 0.025 * grain
    rough = roughness + 0.041 * mottling + 0.031 * grain
    metal = np.full_like(grain, metallic)
    if fiber:
        # Two-over-one diagonal weave, with intermittent ripstop threads.
        u, v = x + 0.35 * mottling, y + 0.27 * noise(7, 9)
        weft = np.cos(np.pi * 0.49 * u) * np.sin(np.pi * 0.485 * v)
        bias = np.cos((u - v) * np.pi / 2.9)
        stop = np.cos(u*np.pi/16)**18 + np.cos(v*np.pi/15)**18
        height += 0.103*weft + 0.069*bias + 0.054*stop
        shade += 0.154*weft + 0.071*bias + 0.049*stop
        rough = 0.78 - height * 0.45 + 0.036*mottling
        metal.fill(0)
    elif rubber:
        pores = noise(111, 87)
        height += 0.054*pores
        shade += 0.076 * pores
        rough = 0.67 + 0.098*pores + 0.045*mottling
        metal.fill(0)
    elif index in (1, 2, 3, 4, 5, 8, 16):
        # Powder coat stays dielectric. Break through the paint only along
        # discontinuous rubs. No baked specular highlights or directional AO.
        brush = noise(7, 140)
        height += 0.013*brush + 0.013*mottling
        shade += 0.029*brush
        exposed = index in (2, 3, 8)
        metal.fill(0.86 if exposed else 0.03)
        rough = (0.33 if exposed else 0.49) + 0.073*mottling + 0.053*brush + 0.025*grain
        scratches = np.zeros_like(grain)
        for _ in range(49):
            x0, y0 = rng.uniform([10, 7], [246, 198])
            slope = rng.uniform(-0.79, 0.79)
            line = np.abs(y-y0-(x-x0)*slope) + 0.13*mottling
            fade = 1 - np.abs(x-x0)/rng.uniform(2, 23)
            scratches = np.maximum(scratches, np.maximum(0, 1-line*1.7) * fade)
        d = np.minimum(np.minimum(240-x, x-15), np.minimum(y-12, 192-y))
        wear = np.clip(1.45 - abs(d)*0.33 + mottling + 0.44*grain, 0, 1)
        scars = np.maximum(wear, scratches) if asset == "ARC7" else 0.52*scratches
        height -= scars*0.13
        metal = np.maximum(metal, 0.87*scars)
        rough += (0.34 - rough)*scars
        shade += (0.49 if exposed else 1.13)*scars
    elif glazed:
        shade = 1 + 0.009*mottling
        height *= 0.05
        rough = roughness + 0.016*mottling

    dy, dx = np.gradient(height)
    # Top-down pixel rows point along negative UV v. Roblox expects OpenGL +Y.
    normal = np.stack((-dx, dy, np.ones_like(dx)), axis=2)
    normal /= np.linalg.norm(normal, axis=2, keepdims=True)
    return (shade[..., None]*base, (normal+1)*127.5, rough*255, metal*255)


def bake(asset):
    output = ROOT / "Breakwater" / asset
    output.mkdir(parents=True, exist_ok=True)
    buffers = [np.zeros((1024, 1024, 3) if i < 2 else (1024, 1024), dtype=np.uint8) for i in range(4)]
    for cell in range(20):
        row, col = divmod(cell, 4)
        a, b = round(1024*(4-row)/5), round(1024*(5-row)/5)
        for buf, data in zip(buffers, tile(asset, cell if cell < len(PALETTE) else 0)):
            buf[a:b, 256*col:256*(col+1)] = np.clip(np.rint(data[:b-a]), 0, 255).astype(np.uint8)
    for buf, name in zip(buffers, ("ColorMap", "NormalMap", "RoughnessMap", "MetalnessMap")):
        assert np.ptp(buf) > 0
        if name == "NormalMap":
            assert buf[..., 2].min() > 220
        Image.fromarray(buf).save(output / (name + ".png"), compress_level=6)
        print(asset, name, buf.shape, int(buf.min()), int(buf.max()))


if __name__ == "__main__":
    for target in PAINT:
        bake(target)
