---
description: Process new F1 dev notes from .devnotes/ (fix, summary, one commit each)
---

Process the F1 dev notes in `.devnotes/` (made by `godot/dev/dev_chat.gd` in a debug run).

1. List `.devnotes/*.json`, oldest first. Skip any whose `"status"` is not `"new"`. None: say so and stop.
2. For each new note, one at a time:
   - Read its `note`, `screen`, `panel`, `mode`, `turn`, `draft_phase` and `errors`, and look at its `screenshot` PNG. The `state` field is the whole run (only read the parts you need; the user can load it via the Dev Panel's Snapshots by pasting `{"state": ...}`).
   - Treat the note as the user's request. Follow CLAUDE.md and `godot/PLAN.md` as for any request: a small fix, just do it; a new mechanic or an unclear note, don't build: set `"status": "needs-talk"` with your question in `"summary"`, and go on to the next note.
   - Find the cause, fix it, run `python godot/tools/check.py fast` (plus `--screens <prefix>` only if a look changed). It must print `ALL PASSED`.
   - Write a one or two line `"summary"` of what changed into the note's json and set `"status": "processed"` (keep everything else in the file as it is).
   - Commit only the files the fix touched (never `.devnotes/`), one commit per note, message: `Dev note <time>: <short fix>` then a blank line, then `Note: "<the note text>"`, then the attribution line. Then put the commit's short hash in the json as `"commit"`.
3. Report: per note, the note, what changed, its commit (so the user can `git revert <hash>`), and anything left as `needs-talk`. Release the way CLAUDE.md says once all notes are done (one release for the batch), and add the PLAN.md log line.
