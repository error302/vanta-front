"""Lossless conversion of the original Blender renders into Roblox data modules.
Python 3.14 and Pillow. Run from the repository root, optionally specifying a staging root.
"""
import argparse
from base64 import b64encode, b64decode
from compression import zstd
from hashlib import sha256
from pathlib import Path
import re
from PIL import Image

parser = argparse.ArgumentParser()
parser.add_argument("--target", type=Path, default=Path("."))
parser.add_argument("--verify", action="store_true")
options = parser.parse_args()
src = options.target / "src"
target = src / "client" / "RewardPixels"
data = (src / "shared/RewardSelection.luau").read_text(encoding="utf8")
ids = re.findall(r'^add\(\s*"([a-z_]+)"', data, re.M)
assert len(ids) == len(set(ids)) == 22
if not options.verify:
    target.mkdir(parents=True, exist_ok=True)
total = 0
seen = set()
for i, key in enumerate(ids, 1):
    with Image.open(Path("local-work/STREAK-43") / f"{i:02}.png") as image:
        assert image.mode == "RGBA" and image.size == (240, 240)
        alpha = image.getchannel("A")
        left, top, right, bottom = alpha.getbbox()
        assert min(left, top, 240-right, 240-bottom) >= 4 and alpha.getextrema() == (0, 255)
        pixels = image.tobytes()
    digest = sha256(pixels).hexdigest()
    assert digest not in seen
    seen.add(digest)
    path = target / f"{key}.luau"
    if not options.verify:
        payload = b64encode(zstd.compress(pixels, level=14)).decode("ascii")
        module = f'-- Blender RGBA 240x240. scripts/art/pack_streaks.py. SHA256 {digest}\nreturn "{payload}"\n'
        assert len(module) < 190000
        path.write_bytes(module.encode("ascii"))
    stored = path.read_text(encoding="ascii").split('"')[1]
    assert zstd.decompress(b64decode(stored, validate=True)) == pixels
    total += path.stat().st_size
    print(i, key, digest)
print(f"{len(seen)} independent renders, {total} source bytes, lossless RGBA round trip")
