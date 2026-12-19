"""Adds a ghost to the ones that come with the game (godot/data/ghosts.json), fetched from
the ghost service by its 6-letter code (a ghost's ⧉ in the Ghosts list).
    python godot/tools/add_ghost.py CODE [CODE ...]
The game cleans each one again when it loads them (GhostCodes.clean)."""
import json, sys, urllib.request
from pathlib import Path

URL = "https://elementia-ghosts.ben-andrews-18.workers.dev/ghost/"
FILE = Path(__file__).resolve().parent.parent / "data" / "ghosts.json"

ghosts = json.loads(FILE.read_text(encoding="utf-8"))
for code in sys.argv[1:]:
    code = code.strip().upper()
    req = urllib.request.Request(URL + code, headers={"User-Agent": "elementia-tools"})
    g = json.loads(urllib.request.urlopen(req, timeout=15).read())
    g.pop("code", None)
    ghosts = [x for x in ghosts if x.get("seed") != g.get("seed") or x.get("nick") != g.get("nick")] + [g]
    print(f"{code}: {g.get('nick')} ({g.get('cap')}, {len(g.get('rounds', []))} rounds)")
FILE.write_text(json.dumps(ghosts, separators=(",", ":")) + "\n", encoding="utf-8")
print(f"{len(ghosts)} built-in ghosts")
