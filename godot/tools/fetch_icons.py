"""Fetches a Noto emoji image for every item / station emoji in
data/game_data.json that has no icon yet, into assets/emoji/ (where
Data.icon() looks), 256 px: the full card draws it 100-150 wide, two to
three times that in a phone's pixels. Run it after adding an item with a new
emoji:

  python godot/tools/fetch_icons.py

Hand-made art: put the image in assets/icons/ and map its key (the emoji
or a __NAME__ marker) in assets/icons/icons.json instead.
"""
import io
import json
import re
import sys
from pathlib import Path
from urllib.request import urlopen

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
NOTO = "https://raw.githubusercontent.com/googlefonts/noto-emoji/v2.047/png/512/"  # not main: it has since redrawn the rocket, laptop, donut, books, canoe
SIZE = 256


def file_name(emoji: str) -> str:  # Data.icon(): codepoints without FE0F
    return "emoji_u" + "_".join(f"{ord(c):x}" for c in emoji if ord(c) != 0xFE0F) + ".png"


def image(emoji: str, mapped: dict) -> Path:  # icons.json's file, or Data.icon()'s own place for it
    path = mapped.get(emoji) or mapped.get(emoji + "\ufe0f")
    return ROOT / path.removeprefix("res://") if path else ROOT / "assets/emoji" / file_name(emoji)


def noto(path: Path) -> str:  # "" for hand-made art
    return "emoji_" + path.name.removeprefix("emoji_") if re.match(r"(emoji_)?u[0-9a-f_]+\.png$", path.name) else ""


def main() -> None:
    sys.stdout.reconfigure(encoding="utf-8")
    full = json.loads((ROOT / "data/game_data.json").read_text(encoding="utf-8"))
    data = full["DATA"]
    mapped = json.loads((ROOT / "assets/icons/icons.json").read_text(encoding="utf-8"))
    wanted = set()
    for s in data["stations"]:
        wanted.add(s["emoji"])
        for row in s["shop"] + [s["capstone"]] + s.get("unlock", []):
            wanted.add(row[0])
    wanted.add("♾️")  # an always-on ability (pieces/ability.gd)
    wanted.add("🪞")  # a galactic Mirror's card (Catalog.MIRROR)
    wanted.update(["🧩", "↩️"])  # Merge Mode and its undo
    for g in full.get("GALACTIC", []):  # Draft & Craft's galactic packs
        wanted.add(g["emoji"])
    wanted.update(k for k, p in mapped.items() if k.startswith("badge:") and noto(Path(p)))  # badges with no art of their own yet
    paths = sorted({image(e, mapped) for e in wanted})
    missing = [p for p in paths if not p.exists() or (noto(p) and Image.open(p).width < SIZE)]
    for path in missing:
        try:
            img = Image.open(io.BytesIO(urlopen(NOTO + noto(path), timeout=30).read())).convert("RGBA")
            img.resize((SIZE, SIZE), Image.LANCZOS).save(path, optimize=True)
            print(f"fetched {path.name}")
        except OSError as err:
            print(f"MISSING {path.name}: {err} (no Noto image; add hand-made art)")
    print(f"{len(missing)} new" if missing else "every icon is there")


if __name__ == "__main__":
    main()
