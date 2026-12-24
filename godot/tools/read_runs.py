"""The user's Draft & Craft runs, read (PLAN.md, the 2026-12-24 batch, step 9).

  python godot/tools/read_runs.py                 writes tests/sims/you_habits.json from every run in playtests/
  python godot/tools/read_runs.py sim.txt [...]   you_sim.gd's output next to the real runs, by capstone

New runs: save their codes in a text file in playtests/, then run it again.
"""
import glob
import json
import re
import sys
from collections import Counter, defaultdict
from pathlib import Path
from statistics import median

from run_code import runs_in

ROOT = Path(__file__).parent.parent
SINCE = "2026-12-18T23"  # the first runs with today's packs and prices: their choices
BOARD = "2026-12-21T05"  # the first run on the 50,000 board: their scores and lengths
STOPS = [1000, 3500, 6000, 12000, 22000, 35000, 50000]


def real():
    out = {}
    for f in sorted(glob.glob(str(ROOT / "playtests/*.txt")) + glob.glob(str(ROOT / "playtests/*.json"))):
        for r in runs_in(Path(f).read_text(encoding="utf-8-sig")):
            if r.get("mode") == "draft" and r.get("draft") and r["date"] >= SINCE:
                out[r["date"]] = r
    return [out[d] for d in sorted(out)]


def habits(runs):
    h = {"badge": defaultdict(lambda: [0, 0]), "galactic": defaultdict(lambda: [0, 0]), "station": [0, 0, 0]}
    full = Counter()
    for e in (e for r in runs for e in r["draft"]):
        if e["k"] in ("badge", "galactic"):
            for b in e["of"]:
                h[e["k"]][b][1] += 1
                h[e["k"]][b][0] += b == e["got"]
        if e["k"] == "badge" and (e.get("out") or not e["got"]):
            full["swap" if e.get("out") else "none"] += 1
        if e["k"] == "station":
            names = [re.sub(r" \d+$", "", o) for o in e["of"]]
            h["station"][names.index(e["got"])] += 1
    h["pass_full"] = round(full["none"] / max(1, sum(full.values())), 2)  # badges full: how often none is taken
    return h


def row(name, qs):
    def at(q, goal):
        c = 0
        for i, x in enumerate(q):
            c += x
            if c >= goal:
                return i + 1
        return 99
    ends = sorted(at(q, STOPS[-1]) for q in qs)
    med = [int(median(q[i] for q in qs if len(q) > i)) for i in range(12) if any(len(q) > i for q in qs)]
    print(f"{name:15} {len(qs):4} runs  to 50,000: {median(ends):4} ({ends[0]}-{ends[-1]})  median by challenge {med}")


def main():
    runs = real()
    if len(sys.argv) == 1:
        p = ROOT / "tests/sims/you_habits.json"
        p.write_text(json.dumps(habits(runs), indent=1, sort_keys=True) + "\n", encoding="utf-8", newline="\n")
        return print(f"{len(runs)} runs -> {p}")
    by = defaultdict(lambda: ([], []))
    for r in runs:
        ch = [e for e in r["draft"] if e["k"] == "check"]
        if any(e["k"] == "station" and not re.search(r" \d+$", e["of"][0]) for e in r["draft"]):
            continue  # a race: other stations, other scores to beat
        if r["date"] >= BOARD:
            by[r["capstones"][0]][0].append([e["q"] for e in ch])
    for f in sys.argv[1:]:
        for line in Path(f).read_text(encoding="utf-8").splitlines():
            if line.startswith("RUN "):
                o = json.loads(line[4:])
                by[o["cap"]][1].append(o["q"])
    for cap in sorted(by):
        for who, qs in zip(("you", "sim"), by[cap]):
            if qs:
                row(f"{cap[:11]} {who}", qs)
    for who, i in (("you", 0), ("sim", 1)):
        qs = [q for v in by.values() for q in v[i]]
        if qs:
            row("ALL " + who, qs)


if __name__ == "__main__":
    main()
