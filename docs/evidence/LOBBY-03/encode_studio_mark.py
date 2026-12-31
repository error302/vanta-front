#!/usr/bin/env python3
"""Encode the local error302 splash emblem as a Luau pixel deck. No upload."""

from __future__ import annotations

import hashlib
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
SRC = ROOT / "error302 Studios Neon Emblem Splash.png"
OUT = ROOT / "src" / "shared" / "StudioMarkPixels.luau"
PREVIEW = Path(__file__).resolve().parent / "studio_mark_crop.png"
SIDE = 96


def main() -> None:
    image = Image.open(SRC).convert("RGBA")
    width, height = image.size
    # Emblem only: silver badge, controller mark and red orbit. Exclude the
    # wordmark band and the landscape so small slots stay readable.
    crop = image.crop((int(width * 0.37), int(height * 0.05), int(width * 0.63), int(height * 0.48)))
    pixels = crop.load()
    cw, ch = crop.size
    min_x, min_y, max_x, max_y = cw, ch, 0, 0
    for y in range(ch):
        for x in range(cw):
            r, g, b, a = pixels[x, y]
            bright = r + g + b
            redish = r > 90 and r > g * 1.25 and r > b * 1.25
            silver = bright > 210 and abs(r - g) < 40
            if a > 12 and (redish or silver):
                min_x = min(min_x, x)
                min_y = min(min_y, y)
                max_x = max(max_x, x)
                max_y = max(max_y, y)
    pad = 14
    box = (
        max(0, min_x - pad),
        max(0, min_y - pad),
        min(cw, max_x + pad + 1),
        min(ch, max_y + pad + 1),
    )
    emblem = crop.crop(box)
    side = max(emblem.size)
    square = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    square.paste(emblem, ((side - emblem.size[0]) // 2, (side - emblem.size[1]) // 2))
    square = square.resize((SIDE, SIDE), Image.Resampling.LANCZOS)
    cleaned = []
    cx = cy = (SIDE - 1) / 2
    radius = SIDE * 0.48
    for i, (r, g, b, a) in enumerate(square.getdata()):
        x = i % SIDE
        y = i // SIDE
        dist = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5
        if dist > radius or r + g + b < 48:
            cleaned.append((0, 0, 0, 0))
        else:
            cleaned.append((r, g, b, 255 if a > 20 else 0))
    square.putdata(cleaned)
    square.save(PREVIEW)
    digest = hashlib.sha256(SRC.read_bytes()).hexdigest()
    rows = []
    px = square.load()
    for y in range(SIDE):
        chars = []
        for x in range(SIDE):
            r, g, b, a = px[x, y]
            chars.append(f"{r:02x}{g:02x}{b:02x}{a:02x}")
        rows.append("".join(chars))
    lines = [
        "--!strict",
        "-- Local error302 Studios emblem deck from error302 Studios Neon Emblem Splash.png",
        f"-- Source SHA256 {digest}",
        f"-- {SIDE}x{SIDE} RGBA hex pixels. Used only when EditableImage is available.",
        "return {",
        f"\tside = {SIDE},",
        "\trows = {",
    ]
    for row in rows:
        lines.append(f'\t\t"{row}",')
    lines.append("\t},")
    lines.append("}")
    lines.append("")
    OUT.write_text("\n".join(lines), encoding="utf-8")
    print(f"wrote {OUT} crop={box} preview={PREVIEW}")


if __name__ == "__main__":
    main()
