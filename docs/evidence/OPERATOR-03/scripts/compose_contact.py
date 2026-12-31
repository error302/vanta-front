"""Compose ECHO contact sheet from rendered samples."""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(r"C:\Users\user\Desktop\VANTA_FRONT_AGENT_PACK\local-work\art-sources\OPERATOR-03_ECHO_CANDIDATE")
RENDER = ROOT / "renders"
FRAMES = [
    ("sheet_rest.png", "REST"),
    ("sheet_idle_00.png", "IDLE f00"),
    ("sheet_idle_20.png", "IDLE f20"),
    ("sheet_idle_43.png", "IDLE f43"),
    ("sheet_idle_60.png", "IDLE f60"),
    ("sheet_walk_00.png", "WALK f00"),
    ("sheet_walk_08.png", "WALK f08"),
    ("sheet_walk_16.png", "WALK f16"),
    ("sheet_walk_24.png", "WALK f24"),
    ("sheet_walk_31.png", "WALK f31"),
]
COLS, TW, TH, LH = 5, 320, 480, 30


def main() -> None:
    rows = (len(FRAMES) + COLS - 1) // COLS
    sheet = Image.new("RGB", (COLS * TW, rows * (TH + LH)), (20, 22, 23))
    draw = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.truetype("arial.ttf", 17)
    except Exception:
        font = ImageFont.load_default()
    for i, (name, label) in enumerate(FRAMES):
        im = Image.open(RENDER / name).convert("RGB").resize((TW, TH), Image.Resampling.LANCZOS)
        col, row = i % COLS, i // COLS
        x, y = col * TW, row * (TH + LH)
        sheet.paste(im, (x, y + LH))
        draw.rectangle((x, y, x + TW, y + LH), fill=(20, 22, 23))
        draw.text((x + 10, y + 6), label, fill=(230, 230, 230), font=font)
    out = RENDER / "ECHO_deform_contact.png"
    sheet.save(out)
    print(out, out.stat().st_size)


if __name__ == "__main__":
    main()
