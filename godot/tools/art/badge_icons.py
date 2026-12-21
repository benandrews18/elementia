"""The user's badge sheet (art_reference/badge_sheet.png, transparent,
2026-12-04) cut into the game's badge pictures:
row 1 the 8 station frames (and rim_<suit>.png, each one's border alone: rim()), rows 2-9 the 6 badge icons of each station, in
BADGES' order (game_data.json). Writes assets/badges/frame_<suit>.png and
<id>.png (256 px, square, transparent) and their keys in icons.json
("badge:<id>", "badge_frame:<suit>").

  python godot/tools/art/badge_icons.py
"""
import json
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
DIR = ROOT / "assets/badges"
SHEET = ROOT.parent / "art_reference/badge_sheet.png"
ICONS = ROOT / "assets/icons/icons.json"
PX = 256
FRAME_ROW = (0, 176)
FRAME_COLS = [0, 167, 324, 471, 620, 770, 920, 1068, 1214]
# the gaps between rows and columns of icons (found from the sheet's alpha; some touch)
ICON_ROWS = [176 + y for y in (0, 146, 290, 438, 583, 721, 851, 964, 1119)]
ICON_COLS = [0, 196, 411, 613, 810, 1022, 1214]


def _drop_edge_slivers(c: np.ndarray, labelled) -> None:
    lab, n = labelled
    sizes = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))
    edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    c[np.isin(lab, [i for i in edge if sizes[i - 1] < sizes.max() / 2])] = 0


def cut(im: np.ndarray, box) -> Image.Image:
    """The crop's own picture, trimmed and square: a piece touching the crop's
    edge is a neighbour's crossing the line unless it's at least half the
    biggest; pieces inside (dots, dashes) stay."""
    l, t, r, b = box
    c = im[t:b, l:r].copy()
    _drop_edge_slivers(c, ndimage.label(c[..., 3] > 20))  # bare pixels first: joined, a sliver could merge with its neighbour
    lab, n = ndimage.label(ndimage.binary_dilation(c[..., 3] > 20, iterations=2))
    sizes = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))
    edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    keep = np.isin(lab, [i + 1 for i, s in enumerate(sizes) if s >= sizes.max() / 2 or (i + 1 not in edge and s > 30)])
    c[~keep] = 0
    ys, xs = np.nonzero(c[..., 3] > 0)
    c = c[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    side = max(c.shape[:2])
    sq = np.zeros((side, side, 4), np.uint8)
    y0, x0 = (side - c.shape[0]) // 2, (side - c.shape[1]) // 2
    sq[y0:y0 + c.shape[0], x0:x0 + c.shape[1]] = c
    return Image.fromarray(sq).resize((PX, PX), Image.LANCZOS)


def rim(frame: Image.Image) -> Image.Image:
    """The frame's border alone: its pale middle, flood-filled from the centre, made see-through, so
    a badge's picture can sit on the fill (the frame) and under the border (this) (the user, 2026-12-14)."""
    a = np.array(frame.convert("RGBA")).astype(int)
    h, w = a.shape[:2]
    mid = a[int(h * 0.56), w // 2, :3]  # the middle of the hexagon, under the station's disc
    near = (np.abs(a[:, :, :3] - mid).sum(axis=2) < 60) & (a[:, :, 3] > 0)
    lab, _ = ndimage.label(near)
    inside = ndimage.binary_dilation(lab == lab[int(h * 0.56), w // 2], iterations=1)  # the fill's soft edge too
    a[inside, 3] = 0
    return Image.fromarray(a.astype(np.uint8))


def main() -> None:
    data = json.loads((ROOT / "data/game_data.json").read_text(encoding="utf-8"))
    suits = [s["suit"] for s in data["DATA"]["stations"]]  # the frames' order is the stations'
    order = [st["name"] for st in data["DATA"]["stations"]]
    badges = sorted(data["BADGES"], key=lambda b: order.index(b["station"]))  # stable: each station's in its order
    im = np.array(Image.open(SHEET).convert("RGBA"))
    icons = json.loads(ICONS.read_text(encoding="utf-8"))
    for i, su in enumerate(suits):
        cut(im, (FRAME_COLS[i], FRAME_ROW[0], FRAME_COLS[i + 1], FRAME_ROW[1])).save(DIR / f"frame_{su}.png")
        icons[f"badge_frame:{su}"] = f"res://assets/badges/frame_{su}.png"
        rim(Image.open(DIR / f"frame_{su}.png")).save(DIR / f"rim_{su}.png")
        icons[f"badge_rim:{su}"] = f"res://assets/badges/rim_{su}.png"
    assert len(badges) == 48, len(badges)
    for i, b in enumerate(badges):
        r, c = divmod(i, 6)
        cut(im, (ICON_COLS[c], ICON_ROWS[r], ICON_COLS[c + 1], ICON_ROWS[r + 1])).save(DIR / f"{b['id']}.png")
        icons[f"badge:{b['id']}"] = f"res://assets/badges/{b['id']}.png"
    ICONS.write_text(json.dumps(icons, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(f"{len(suits)} frames, {len(badges)} badges")


if __name__ == "__main__":
    main()
