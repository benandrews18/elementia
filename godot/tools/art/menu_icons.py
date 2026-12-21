"""The user's sheet of hub and menu icons (art_reference/menu_sheet.png,
2026-12-20, 3x3, transparent; REVIEW.md 63-64) cut into
assets/icons/menu/<name>.png, 256 px.

  python godot/tools/art/menu_icons.py
"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SHEET = ROOT.parent / "art_reference/menu_sheet.png"
OUT = ROOT / "assets/icons/menu"
PX = 256
NAMES = "cart boot lock arrow_left trophy book history flask sound".split()


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    sheet = Image.open(SHEET).convert("RGBA")
    sheet.putalpha(sheet.getchannel("A").point(lambda a: max(0, (a - 100) * 255 // 155)))  # the faint halo goes
    cell = sheet.width / 3
    for i, name in enumerate(NAMES):
        x, y = i % 3, i // 3
        ic = sheet.crop((round(x * cell), round(y * cell), round((x + 1) * cell), round((y + 1) * cell)))
        ic = ic.crop(ic.getchannel("A").getbbox())
        ic.thumbnail((PX, PX), Image.LANCZOS)
        sq = Image.new("RGBA", (PX, PX), (0, 0, 0, 0))
        sq.paste(ic, ((PX - ic.width) // 2, (PX - ic.height) // 2))
        sq.save(OUT / f"{name}.png")
    print("saved", len(NAMES), "icons to", OUT)


if __name__ == "__main__":
    main()
