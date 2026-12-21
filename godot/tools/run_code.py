"""Unpack a shared run code (ELM1:...) into the History JSON.

  python godot/tools/run_code.py CODE_OR_FILE [-o out.json]

CODE_OR_FILE: the 6-letter code from History's Share (fetched from the
code service), the long code itself, or a text file holding one or more codes
(each on its own line, or pasted anywhere in the text). Plain History JSON
(the old export) is read as it is. Every run found goes into one list,
printed or written to -o. Elements come back as {"C": 1, ...}
(Draft & Craft's: {"metal": 1, ...}).
"""
import base64
import gzip
import json
import re
import sys
import urllib.request
from pathlib import Path

URL = "https://elementia-ghosts.ben-andrews-18.workers.dev/run/"
CODE = re.compile(r"ELM1:([A-Za-z0-9+/=]+)")


def elements(s):
    return {m[0]: int(m[1]) for m in re.findall(r"([A-Za-z]+)(\d+)", s)}


def expand(v):
    if isinstance(v, list):
        return [expand(x) for x in v]
    if isinstance(v, dict):
        return {k: elements(x) if k == "elements" and isinstance(x, str) else expand(x) for k, x in v.items()}
    return v


def runs_in(text):
    codes = CODE.findall(text)
    if not codes:
        data = json.loads(text)
        return data if isinstance(data, list) else [data]
    out = []
    for c in codes:
        data = json.loads(gzip.decompress(base64.b64decode(c)))
        out += expand(data)
    return out


def main():
    args = sys.argv[1:]
    if not args:
        sys.exit(__doc__)
    out = None
    if "-o" in args:
        i = args.index("-o")
        out = args[i + 1]
        del args[i:i + 2]
    src = args[0]
    p = Path(src)
    if re.fullmatch(r"[A-Za-z0-9]{6}", src) and not p.exists():
        req = urllib.request.Request(URL + src.upper(), headers={"User-Agent": "elementia-tools"})
        text = json.loads(urllib.request.urlopen(req, timeout=15).read())["run"]
    else:
        text = p.read_text(encoding="utf-8-sig") if len(src) < 260 and p.is_file() else src
    runs = runs_in(text)
    js = json.dumps(runs, indent=1, ensure_ascii=False)
    if out:
        Path(out).write_text(js, encoding="utf-8")
        print(f"{len(runs)} run(s) -> {out}")
    else:
        print(js)


if __name__ == "__main__":
    main()
