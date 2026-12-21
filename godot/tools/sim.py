"""The breakpoint tuner: plays simulated runs (tests/sims/sim.tscn, the game's own
rules), then shows each board check's scores next to the breakpoints and
your runs (tests/sims/sim_guide/runs_*.json from 2026-11-26 on: the hand checks).

  python godot/tools/sim.py [--runs 200] [--seed 1] [--clear 95,60,30,10] [--clear-at 18=95,70,30,10] [--write] [--rounds 2]
  python godot/tools/sim.py --expert [--runs 200]      # the expert player's scores
  python godot/tools/sim.py --search 30 [--runs 40]   # tune the expert (tests/sims/sim_expert.json)
  python godot/tools/sim.py --planner [--runs 200]     # the planner: the expert working on 3 capstones at once
  python godot/tools/sim.py --search 30 --planner      # tune the planner (tests/sims/sim_planner.json)
  python godot/tools/sim.py --replay FILE              # a tester's runs (a shared code or JSON) walked again:
                                                       # their route and crafts, the bot playing the checks

Two players: the regular one (tests/sims/sim.gd's defaults; the breakpoints are
tuned on it) and the expert (tests/sims/sim_expert.json: whole plays, capstones
picked for the score, sets built into the deck), whose settings --search
hill-climbs on the median final score.

--clear: the share of simulated runs each breakpoint should let through
(first to fourth). --write puts the proposed breakpoints into
data/game_data.json (LOCKIN_ROUND_ANCHORS: a row per check round, the
rounds between interpolate; Overtime's rows scale with round 24's) and,
with --rounds N, plays again on them N times in all (the dice a check pays
change the runs that follow, so a second pass settles it).
"""
import argparse
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "data/game_data.json"
import os
OUT = ROOT / f"build/sim_runs_{os.getpid()}.json"  # one per tuner: two can run at once
EXPERT = ROOT / "tests/sims/sim_expert.json"
PLANNER = ROOT / "tests/sims/sim_planner.json"
TRY = ROOT / f"build/sim_try_{os.getpid()}.json"
GODOT = r"C:/Users/benan/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"


def play(runs, seed, params=None, replay=None):
    extra = (["--params", str(params)] if params else []) + (["--replay", str(replay)] if replay else [])
    r = subprocess.run([GODOT, "--headless", "--path", str(ROOT), "res://tests/sims/sim.tscn", "--",
                        "--runs", str(runs), "--seed", str(seed), "--out", str(OUT)] + extra,
                       capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=3600)
    if r.returncode != 0 or "SCRIPT ERROR" in r.stdout + r.stderr or not OUT.exists():
        sys.exit("the simulator failed:\n" + (r.stdout + r.stderr)[-3000:])
    return json.loads(OUT.read_text(encoding="utf-8"))


def pct(xs, p):
    """The p-th percentile (0-100), linear between the sorted scores."""
    xs = sorted(xs)
    k = (len(xs) - 1) * p / 100
    i = int(k)
    return xs[i] + (xs[min(i + 1, len(xs) - 1)] - xs[i]) * (k - i)


def tiers(anchors, rnd):
    """Orders.base_tiers(): the row's breakpoints, linear between rows."""
    if rnd <= anchors[0][0]:
        return anchors[0][1:]
    for lo, hi in zip(anchors, anchors[1:]):
        if lo[0] <= rnd <= hi[0]:
            f = (rnd - lo[0]) / (hi[0] - lo[0])
            return [a + (b - a) * f for a, b in zip(lo[1:], hi[1:])]
    return anchors[-1][1:]


def by_round(sims):
    out = {}
    for r in sims:
        for c in r["checks"]:
            out.setdefault(int(c["v"]), []).append(c["q"])
    return out


def your_runs():
    runs = []
    for f in sorted((ROOT / "tests/sims/sim_guide").glob("runs_2*.json")):
        runs += json.loads(f.read_text(encoding="utf-8"))
    return runs


def report(sims, anchors, clear, clear_at={}):
    rounds = by_round(sims)
    yours = your_runs()
    print(f"\n{len(sims)} simulated runs; capstones made: "
          f"{sum(len(r['capstones']) for r in sims) / len(sims):.1f} a run (yours: "
          f"{', '.join(str(len(r['capstones'])) for r in yours)})")
    print("round | sim scores: p10   p25   p50   p75   p90 | breakpoints now (share through) | yours")
    proposed = {}
    for v in sorted(rounds):
        q = rounds[v]
        now = tiers(anchors, v)
        through = [sum(x >= t for x in q) / len(q) for t in now]
        you = [c["q"] for r in yours for c in r["checks"] if int(c["v"]) == v]
        line = f"{v:5} | " + " ".join(f"{pct(q, p):5.0f}" for p in (10, 25, 50, 75, 90))
        if v < 24:  # the final check pays no dice
            line += " | " + " ".join(f"{t:5.0f}({s:3.0%})" for t, s in zip(now, through))
            prop = [round(pct(q, 100 - c) / 5) * 5 for c in clear_at.get(v, clear)]
            for i in range(1, 4):  # each breakpoint above the last
                prop[i] = max(prop[i], prop[i - 1] + 5)
            proposed[v] = prop
        else:
            line += " | " + " " * 39
        print(line + " | " + ", ".join(f"{x:.0f}" for x in you))
    print("\nproposed (" + "/".join(f"{c}%" for c in clear) + " through"
          + "".join(f"; round {v}: " + "/".join(f"{c}%" for c in cs) for v, cs in clear_at.items()) + "):")
    for v, p in proposed.items():
        print(f"  round {v:2}: {p}")
    return proposed


def write(proposed, anchors):
    rows = [[v] + p for v, p in sorted(proposed.items())]
    old24 = tiers(anchors, 24)
    # Round 24 (only Overtime's quiet checks use it): the last check's growth again.
    a, b = rows[-2], rows[-1]
    new24 = [round((y + (y - x) * (24 - b[0]) / (b[0] - a[0])) / 5) * 5 for x, y in zip(a[1:], b[1:])]
    rows.append([24] + new24)
    for r in anchors:  # Overtime: its rows scaled by round 24's change
        if r[0] > 24:
            rows.append([r[0]] + [round(x * n / o / 5) * 5 if o else n for x, n, o in zip(r[1:], new24, old24)])
    text = DATA.read_text(encoding="utf-8")
    body = ",\n".join("  [\n" + ",\n".join(f"   {x}" for x in r) + "\n  ]" for r in rows)
    new, n = re.subn(r'"LOCKIN_ROUND_ANCHORS": \[\n.*?\n \]', '"LOCKIN_ROUND_ANCHORS": [\n' + body + "\n ]",
                     text, count=1, flags=re.S)
    assert n == 1, "LOCKIN_ROUND_ANCHORS not found"
    DATA.write_text(new, encoding="utf-8", newline="\n")
    print(f"wrote {len(rows)} rows to {DATA.name}")


def finals(sims):
    return [c["q"] for r in sims for c in r["checks"] if int(c["v"]) == 24] or [0]


def grand_line(sims, who):
    q = finals(sims)
    goal = json.loads(DATA.read_text(encoding="utf-8"))["GRAND_MEDALS"][0]
    print(f"{who}: final p25 {pct(q, 25):.0f}, p50 {pct(q, 50):.0f}, p75 {pct(q, 75):.0f}, p90 {pct(q, 90):.0f}; "
          f"{sum(x >= goal for x in q) / len(q):.0%} reach the Grand Exhibition ({goal}); "
          f"{sum(x >= 30000 for x in q) / len(q):.0%} reach 30,000")


def search(n, runs, seed, who=EXPERT):
    """Hill-climb the expert's settings: nudge a few, keep it if the median final score rises."""
    import random
    rng = random.Random(seed)
    best = json.loads(who.read_text(encoding="utf-8"))
    best_v = pct(finals(play(runs, seed, who)), 50)
    print(f"start: median final {best_v:.0f}")
    span = {"play_bar": (0.1, 2.0), "play_pow": (0.2, 1.0), "q_keep": (0, 6), "cap_w": (0.0, 4.0),
            "combo_w": (0.0, 3.0), "route_rand": (0.0, 0.2)}
    if "goals" in best:
        span["goals"] = (1, 5)
    for i in range(n):
        t = json.loads(json.dumps(best))
        for k in rng.sample(list(span) + ["cap_pref"] * 2, 2):
            if k == "cap_pref":
                c = rng.choice(list(t["cap_pref"]))
                t["cap_pref"][c] = round(min(1.0, max(0.0, t["cap_pref"][c] + rng.uniform(-0.3, 0.3))), 2)
            else:
                lo, hi = span[k]
                v = t[k] + rng.uniform(-0.25, 0.25) * (hi - lo)
                t[k] = int(round(min(hi, max(lo, v)))) if k in ("q_keep", "goals") else round(min(hi, max(lo, v)), 2)
        TRY.write_text(json.dumps(t, indent=1), encoding="utf-8")
        v = pct(finals(play(runs, seed, TRY)), 50)
        keep = v > best_v
        print(f"try {i + 1}/{n}: median {v:.0f} {'kept' if keep else ''}", flush=True)
        if keep:
            best, best_v = t, v
            who.write_text(json.dumps(best, indent=1) + chr(10), encoding="utf-8")
    print(f"best: median final {best_v:.0f} -> {who.name}")


def replay(path, seed):
    """A tester's runs again: their route and crafts, the planner's check play."""
    sys.path.insert(0, str(ROOT / "tools"))
    import run_code
    runs = run_code.runs_in(Path(path).read_text(encoding="utf-8-sig"))
    src = ROOT / f"build/replay_{os.getpid()}.json"
    src.write_text(json.dumps(runs), encoding="utf-8")
    sims = play(0, seed, PLANNER, src)
    if not sims:
        sys.exit("no 24-turn runs in that file")
    for r in sims:
        theirs = {int(c["v"]): c["q"] for c in r["theirs"] if c.get("final") or (c.get("o") != "grand" and int(c["v"]) < 24)}
        ours = {int(c["v"]): c["q"] for c in r["checks"] if c.get("final") or int(c["v"]) < 24}
        print(f"\nrun {r['date'][:10]} ({len(r['capstones'])} capstones: {', '.join(r['capstones'])})")
        print("turn  | theirs  | bot on their cards")
        for v in sorted(set(theirs) | set(ours)):
            if v <= 24:
                print(f"{v:5} | {theirs.get(v, 0):7.0f} | {ours.get(v, 0):7.0f}")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--runs", type=int, default=200)
    ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--clear", default="95,60,30,10")
    ap.add_argument("--write", action="store_true")
    ap.add_argument("--rounds", type=int, default=1)
    ap.add_argument("--clear-at", action="append", default=[], help="ROUND=a,b,c,d: that round's own shares")
    ap.add_argument("--expert", action="store_true")
    ap.add_argument("--search", type=int, default=0)
    ap.add_argument("--planner", action="store_true")
    ap.add_argument("--replay")
    a = ap.parse_args()
    if a.replay:
        return replay(a.replay, a.seed)
    clear = [int(x) for x in a.clear.split(",")]
    clear_at = {int(k): [int(x) for x in v.split(",")] for k, v in (s.split("=") for s in a.clear_at)}
    if a.search:
        return search(a.search, a.runs, a.seed, PLANNER if a.planner else EXPERT)
    if a.expert or a.planner:
        sims = play(a.runs, a.seed, PLANNER if a.planner else EXPERT)
        report(sims, json.loads(DATA.read_text(encoding="utf-8"))["LOCKIN_ROUND_ANCHORS"], clear)
        return grand_line(sims, "planner" if a.planner else "expert")
    for i in range(a.rounds if a.write else 1):
        anchors = json.loads(DATA.read_text(encoding="utf-8"))["LOCKIN_ROUND_ANCHORS"]
        sims = play(a.runs, a.seed)
        proposed = report(sims, anchors, clear, clear_at)
        grand_line(sims, "regular")
        if a.write:
            write(proposed, anchors)


if __name__ == "__main__":
    main()
