"""The user's cosmic sheet (art_reference/cosmic_sheet.png, 2026-12-16, dark
background) cut like sheet_icons.py: the 4 new badges' pictures
(assets/badges/<id>.png, 256 px) and the 7 new galactic cards'
(assets/icons/galactic/<id>.png, 160 px), with their keys in icons.json
("badge:<id>", "galactic:<id>").

  python godot/tools/art/cosmic_icons.py
"""
import json
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage
from sheet_icons import cut

ROOT = Path(__file__).resolve().parents[2]
SHEET = ROOT.parent / "art_reference/cosmic_sheet.png"
ICONS = ROOT / "assets/icons/icons.json"

# name: (left, top, right, bottom) on the 1536x1024 sheet
BADGES = {"ice_cream": (110, 0, 330, 345), "synthesis": (440, 10, 740, 330), "fusion": (770, 10, 1165, 330),
          "carbon_copy": (1170, 20, 1500, 340)}
GALACTIC = {"mirror": (70, 345, 330, 660), "echo": (410, 390, 780, 580), "asteroid_mine": (810, 350, 1130, 670),
            "gravity": (1150, 370, 1525, 630), "big_bang": (140, 665, 530, 1000), "collapse": (580, 665, 960, 960),
            "space_dock": (995, 655, 1390, 1000)}


# Glowing ones lose their insides to cut(): cleared instead through what's darker than this, from the edges.
GLOW = {"fusion": 85, "echo": 175, "mirror": 70}


def cut_glow(im: Image.Image, t: int) -> Image.Image:
    a = np.array(im.convert("RGBA")).astype(float)
    lab, _ = ndimage.label(a[:, :, :3] @ [0.299, 0.587, 0.114] < t)
    edge = np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))
    keep = ndimage.binary_opening(ndimage.binary_fill_holes(~np.isin(lab, edge[edge > 0])), iterations=2)
    parts, n = ndimage.label(keep)
    if n > 1:  # specks of glow left over
        sizes = ndimage.sum(keep, parts, range(1, n + 1))
        keep = np.isin(parts, [i + 1 for i, s in enumerate(sizes) if s >= sizes.max() * 0.02])
    a[:, :, 3] = ndimage.gaussian_filter(np.where(keep, 255.0, 0), 0.7)
    return Image.fromarray(a.astype(np.uint8))


def _cut(name: str, im: Image.Image) -> Image.Image:
    return cut_glow(im, GLOW[name]) if name in GLOW else cut(im)


def square(ic: Image.Image, px: int) -> Image.Image:
    ic = ic.crop(ic.getbbox())
    s = px / max(ic.size)
    ic = ic.resize((max(1, round(ic.width * s)), max(1, round(ic.height * s))), Image.LANCZOS)
    sq = Image.new("RGBA", (px, px), (0, 0, 0, 0))
    sq.alpha_composite(ic, ((px - ic.width) // 2, (px - ic.height) // 2))
    return sq


def main() -> None:
    sheet = Image.open(SHEET)
    icons = json.loads(ICONS.read_text(encoding="utf-8"))
    (ROOT / "assets/icons/galactic").mkdir(parents=True, exist_ok=True)
    for name, box in BADGES.items():
        square(_cut(name, sheet.crop(box)), 256).save(ROOT / f"assets/badges/{name}.png")
        icons[f"badge:{name}"] = f"res://assets/badges/{name}.png"
    for name, box in GALACTIC.items():
        square(_cut(name, sheet.crop(box)), 160).save(ROOT / f"assets/icons/galactic/{name}.png")
        icons[f"galactic:{name}"] = f"res://assets/icons/galactic/{name}.png"
    ICONS.write_text(json.dumps(icons, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(len(BADGES), "badges,", len(GALACTIC), "galactic cards")


if __name__ == "__main__":
    main()
