"""OPERATOR-04 palette pass: recolor a COPY of the MIT body atlas into ECHO cream/black.

Reads the preserved original m006_body_color.tga read-only. Writes a new PNG under
OPERATOR-04_ECHO_VARIANT/textures/. Normal, specular and head/opacity maps are not copied
or changed; the variant blend links them to the preserved originals.

Palette rules (HSV masks on the authored atlas, detail kept via original luminance/value):
- Skin / hands (bottom corners + skin-tone rule) : untouched original pixels.
- Cyan / blue accents (hood lining, tee, belt, shoe trim): cream, shaded by value.
- Magenta / pink accents (tee print, laces): deep black, shaded by value.
- Brown cargo trousers: cool black/charcoal, wrinkle shading kept.
- Low-saturation greys / whites (sneakers, hood lining, trims): cream / warm bone.
- Dark low-saturation fabric (jacket): deep black, seam shading kept.
"""
from __future__ import annotations

import colorsys
import hashlib
import json
from pathlib import Path

from PIL import Image

SRC_ROOT = Path(r"C:\Users\user\Desktop\VANTA_FRONT_AGENT_PACK\local-work\art-sources")
ORIG = SRC_ROOT / "ROCKETBOX_MIT_REVIEW" / "Textures" / "m006_body_color.tga"
OUT_DIR = SRC_ROOT / "OPERATOR-04_ECHO_VARIANT" / "textures"
OUT_PNG = OUT_DIR / "ECHO_body_color.png"
META = SRC_ROOT / "OPERATOR-04_ECHO_VARIANT" / "evidence" / "recolor_metrics.json"

CREAM = (237, 228, 208)
BONE = (196, 186, 164)
BLACK = (18, 19, 23)
CHARCOAL = (30, 31, 36)


def clamp01(x: float) -> float:
    return 0.0 if x < 0.0 else 1.0 if x > 1.0 else x


def mix(a, b, t: float):
    t = clamp01(t)
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def classify_and_color(r: int, g: int, b: int, u: float, v: float):
    """Return (rgb tuple, label)."""
    # public hands sit in the bottom-left and bottom-right corners of the atlas
    if v > 0.82 and (u < 0.21 or u > 0.79):
        return (r, g, b), "skin_hands_untouched"
    h, s, val = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)
    hd = h * 360.0
    lum = (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255.0
    # skin tone (any remaining skin in the atlas)
    if 5.0 <= hd <= 42.0 and 0.14 <= s <= 0.72 and val >= 0.50:
        return (r, g, b), "skin_untouched"
    # cyan / blue accents -> cream
    if 165.0 <= hd <= 255.0 and s >= 0.22:
        shade = clamp01(0.42 + 0.78 * val)
        return mix((138, 130, 112), CREAM, shade), "blue_to_cream"
    # magenta / pink accents -> deep black detail
    if (255.0 <= hd <= 350.0) and s >= 0.12:
        shade = clamp01(0.35 + 0.9 * val)
        return mix(BLACK, CHARCOAL, shade), "pink_to_black"
    # brown cargo trousers -> charcoal/black keeping wrinkle shading
    if 10.0 <= hd <= 58.0 and 0.16 <= s <= 0.80 and val < 0.50:
        t = clamp01((lum - 0.16) / 0.16)
        return mix((13, 14, 17), (58, 60, 68), t), "brown_to_charcoal"
    # low-saturation light / mid greys (sneakers, hood lining, trims) -> cream / bone
    if s < 0.18 and val >= 0.30:
        t = clamp01((val - 0.30) / 0.55)
        return mix((150, 142, 124), CREAM, 0.35 + 0.65 * t), "grey_to_cream"
    # dark low-saturation fabric (jacket, zipper, dark seams) -> deep black with detail
    if s < 0.24 and val < 0.30:
        t = clamp01(val / 0.26)
        return mix((8, 9, 12), (58, 60, 66), t), "dark_to_black"
    # warm mid-grey metal trims -> warm bone (subtle contrast)
    t = clamp01((lum - 0.30) / 0.40)
    return mix((54, 52, 48), BONE, t), "fallback_to_bone"


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    META.parent.mkdir(parents=True, exist_ok=True)
    im = Image.open(ORIG).convert("RGB")
    w, h = im.size
    src = im.load()
    out = Image.new("RGB", (w, h))
    dst = out.load()
    counts: dict[str, int] = {}
    for y in range(h):
        v = y / (h - 1)
        for x in range(w):
            u = x / (w - 1)
            r, g, b = src[x, y]
            rgb, label = classify_and_color(r, g, b, u, v)
            dst[x, y] = (int(round(rgb[0])), int(round(rgb[1])), int(round(rgb[2])))
            counts[label] = counts.get(label, 0) + 1
    out.save(OUT_PNG, optimize=False)
    total = w * h
    meta = {
        "source": str(ORIG),
        "source_sha256": hashlib.sha256(ORIG.read_bytes()).hexdigest(),
        "output": str(OUT_PNG),
        "output_sha256": hashlib.sha256(OUT_PNG.read_bytes()).hexdigest(),
        "size": [w, h],
        "bytes": OUT_PNG.stat().st_size,
        "palette": {"cream": CREAM, "bone": BONE, "black": BLACK, "charcoal": CHARCOAL},
        "mask_pixels": counts,
        "mask_fraction": {k: round(c / total, 4) for k, c in sorted(counts.items())},
    }
    META.write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(meta, indent=2))


if __name__ == "__main__":
    main()
