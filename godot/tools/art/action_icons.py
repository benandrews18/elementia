"""The user's sheet of gathering actions (art_reference/action_sheet.png, 2026-12-13,
4x4, transparent; MECHANICS.md "F8") cut into assets/icons/actions/<name>.png.

  python godot/tools/art/action_icons.py
"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SHEET = ROOT.parent / "art_reference/action_sheet.png"
OUT = ROOT / "assets/icons/actions"
PX = 256
NAMES = ("shells sandcastle cookies bread hiking forage gems cave "
         "scrap demolition stargaze research tinker circuit seeds flowers").split()


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    sheet = Image.open(SHEET).convert("RGBA")
    # the sheet's faint pale halo (alpha under 100) goes; the dark outline stays smooth
    sheet.putalpha(sheet.getchannel("A").point(lambda a: max(0, (a - 100) * 255 // 155)))
    w, h = sheet.width / 4, sheet.height / 4
    for i, name in enumerate(NAMES):
        x, y = i % 4, i // 4
        ic = sheet.crop((round(x * w), round(y * h), round((x + 1) * w), round((y + 1) * h)))
        ic = ic.crop(ic.getbbox())
        ic.thumbnail((PX, PX), Image.LANCZOS)
        sq = Image.new("RGBA", (PX, PX), (0, 0, 0, 0))
        sq.paste(ic, ((PX - ic.width) // 2, (PX - ic.height) // 2))
        sq.save(OUT / f"{name}.png")
    print("saved", len(NAMES), "icons to", OUT)


if __name__ == "__main__":
    main()
