"""Compose the original-vs-variant comparison sheet and variant contact sheet.

Original tiles come from the approved OPERATOR-03 renders (identical camera,
light, world and idle frame 0); variant tiles are rendered with the same settings.
"""
from __future__ import annotations

import hashlib
from pathlib import Path

from PIL import Image, ImageDraw

SRC = Path(r"C:\Users\user\Desktop\VANTA_FRONT_AGENT_PACK\local-work\art-sources")
ORIG = SRC / "OPERATOR-03_ECHO_CANDIDATE" / "renders"
VAR = SRC / "OPERATOR-04_ECHO_VARIANT"
REN = VAR / "renders"
EVID = VAR / "evidence"

CELL_W, CELL_H = 480, 720
HEADER = 34


def fit(path: Path, w: int, h: int) -> Image.Image:
    im = Image.open(path).convert("RGB")
    im.thumbnail((w, h), Image.LANCZOS)
    canvas = Image.new("RGB", (w, h), (24, 25, 28))
    canvas.paste(im, ((w - im.width) // 2, (h - im.height) // 2))
    return canvas


def sheet(tiles, cols, tile_w, tile_h, labels_top, labels_side, path: Path, title: str):
    rows = (len(tiles) + cols - 1) // cols
    side_w = 120
    top = HEADER + 28
    W = side_w + cols * tile_w
    H = top + rows * tile_h
    out = Image.new("RGB", (W, H), (16, 17, 20))
    dr = ImageDraw.Draw(out)
    dr.rectangle([0, 0, W, HEADER], fill=(28, 30, 34))
    dr.text((12, 10), title, fill=(232, 226, 210))
    for c, lab in enumerate(labels_top):
        dr.text((side_w + c * tile_w + 12, HEADER + 6), lab, fill=(214, 206, 188))
    for r, lab in enumerate(labels_side):
        dr.text((12, top + r * tile_h + 12), lab, fill=(214, 206, 188))
    for i, t in enumerate(tiles):
        r, c = divmod(i, cols)
        out.paste(t, (side_w + c * tile_w, top + r * tile_h))
    out.save(path)
    print(path.name, out.size, hashlib.sha256(path.read_bytes()).hexdigest()[:16])


def main():
    EVID.mkdir(parents=True, exist_ok=True)
    # 1) original vs variant, identical front + three-quarter neutral idle frame 0
    pairs = [
        ("idle front (frame 0)", ORIG / "ECHO_idle_front.png", REN / "VARIANT_idle_front.png"),
        ("idle three-quarter (frame 0)", ORIG / "ECHO_idle_threequarter.png", REN / "VARIANT_idle_threequarter.png"),
    ]
    tiles = []
    for _lab, o, v in pairs:
        tiles.append(fit(o, CELL_W, CELL_H))
        tiles.append(fit(v, CELL_W, CELL_H))
    sheet(tiles, 2, CELL_W, CELL_H, ["OPERATOR-03 original", "OPERATOR-04 variant (cream / black)"],
          [p[0] for p in pairs], EVID / "ECHO_original_vs_variant.png",
          "ECHO original vs variant - same camera, light and neutral idle frame 0")

    # 2) variant motion contact sheet (5 columns)
    tw, th = 320, 480
    motion = [
        ("rest", REN / "VARIANT_rest_threequarter.png"),
        ("idle f00", REN / "VARIANT_idle_threequarter.png"),
        ("idle f43", REN / "VARIANT_idle_frame43.png"),
        ("walk f16", REN / "VARIANT_walk_frame16.png"),
        ("walk f31", REN / "VARIANT_walk_frame31.png"),
    ]
    tiles2 = [fit(p, tw, th) for _l, p in motion]
    rows = 1
    cols = len(tiles2)
    W = cols * tw
    top = HEADER
    out = Image.new("RGB", (W, top + rows * th), (16, 17, 20))
    dr = ImageDraw.Draw(out)
    dr.rectangle([0, 0, W, HEADER], fill=(28, 30, 34))
    dr.text((12, 10), "ECHO variant - rest / idle / walk (same cameras as OPERATOR-03)", fill=(232, 226, 210))
    for i, (lab, _p) in enumerate(motion):
        out.paste(tiles2[i], (i * tw, top))
        dr.text((i * tw + 10, top + 8), lab, fill=(214, 206, 188))
    p = EVID / "ECHO_variant_motion_sheet.png"
    out.save(p)
    print(p.name, out.size, hashlib.sha256(p.read_bytes()).hexdigest()[:16])

    # 3) face/visor close-up pair
    bust = [fit(REN / "VARIANT_bust_front.png", 560, 560), fit(REN / "VARIANT_bust_threequarter.png", 560, 560)]
    W = 2 * 560
    H = HEADER + 560
    out = Image.new("RGB", (W, H), (16, 17, 20))
    dr = ImageDraw.Draw(out)
    dr.rectangle([0, 0, W, HEADER], fill=(28, 30, 34))
    dr.text((12, 10), "ECHO variant - geometric brow visor close-up, face and eyes unobstructed (idle frame 0)", fill=(232, 226, 210))
    out.paste(bust[0], (0, HEADER))
    out.paste(bust[1], (560, HEADER))
    p = EVID / "ECHO_variant_visor_closeup.png"
    out.save(p)
    print(p.name, out.size, hashlib.sha256(p.read_bytes()).hexdigest()[:16])


if __name__ == "__main__":
    main()
