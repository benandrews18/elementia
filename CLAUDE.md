# Elementia

Programmers: start at `godot/README.md` (folders, autoloads, house rules).

A chemistry crafting game for kids, played on phones and tablets in
portrait mode (design size 390x844; iPads get the same layout, scaled).

**The game is the Godot 4 project in `godot/`** (since the cutover,
2026-11-21). Before any work, read `godot/PLAN.md` (work queue, decisions,
setup facts, log) and update its log when done. `godot/EDITING.md` says how
to change things in the Godot editor.

Frozen history, never a reference to sync with: `archive/` (with
`archive/html_game/`, the HTML prototype the Godot web build replaced,
and `archive/print/`, the printed cards; a future board game would be
its own project).

## The game modes

Picked on New Game (the mode pick shows once 2 challenges of a Classic
game are played, turn 6, and a window says so; a brand new player gets Quick
Rules, then Classic).

- **Classic:** 24 turns (visits); 25-40 is freeplay after it. Pick a
  capstone, roll at stations, craft, travel, a Display Mat challenge every
  3rd turn played with a hand of cards.
- **Hard** and **Zen:** Classic's variants (`state.mode`).
- **Missions:** short set goals in a few turns, stars for speed.
- **Draft & Craft** (`core/draft/`, `ui/flow/draft_flow.gd`): the mode
  being worked on. Its design and every step built live in
  `godot/MECHANICS.md` ("F" onward). Packs and card choices paid in the 4
  colours' elements, rival stations' displays to beat, a board (map) path,
  badges, one capstone a run; ends at the board's flag (6 stations, 50,000
  Quarks, about 12-20 turns: don't retune unasked). One mode since
  2026-12-20 (MECHANICS.md "F14"); any finished run is a ghost to race.
  **A fixed board, like a cribbage board (the user, 2026-12-20):** station
  stops, station goals and the finish total are set numbers, the same for
  every player and capstone. Never propose goals, stops or totals that
  scale with the player's own scores (no rubber-banding, no "a % of your
  recent average"), not even as an option. Balance by changing the fixed
  numbers.
- **Merge Mode** (`core/draft/draft_merge.gd`, MECHANICS.md "F18"): a test on Draft & Craft
  (`s.mode` is "draft" too): parts on the display merge into their item; no silver or gold cards.
- **Duel Mode** (`core/duel.gd`, `ui/screens/duel.gd`, MECHANICS.md "F19"): a test, not a run: the player against a robot,
  a display each, 5 shared cards, 3 ages, a capstone to finish. Kept in `Progress.prefs.duel`; `Game.state` is never touched.
- Tutorials: **Quick Rules** (the first New Game, and How to Play), the
  Guided Tutorial (Professor Mouse; out of the menus), later-play 💡 hints.
  Leaving to the title screen (Settings' Home) keeps the run saved.

## Source of truth

- `godot/data/game_data.json`: `DATA` (each station's dice, shop rows
  `[emoji, name, tier, recipe, points]`, capstone and unlock rows) and the
  plain rule tables (suit costs, Display Mat collections, challenges'
  numbers, Draft & Craft's tables, ...). Tables built from them are computed
  (`Data.derive()`), never stored or copied into code.
- Item icons: a new emoji needs `python godot/tools/fetch_icons.py` (Noto
  images, pre-approved). Hand-made art: `godot/assets/icons/` + `icons.json`.
- Rules are code in `godot/core/` and `godot/game/` (no nodes, no drawing).
- A rule or data change must still load older saves (`SaveUpgrade.upgrade()` in
  `game/save_upgrade.gd`, `SaveUpgrade.VERSION`).
- Player-facing changes: `CHANGELOG.md`. Lasting decisions: PLAN.md
  "Decisions" (dated). Draft & Craft design: MECHANICS.md.

## UI rules (2026-12-18, from the home redesign; every new or changed screen)

- **Windows:** parchment (`ParchDialog`, `parchment_window.tscn`), closed by
  the X image top right (node `Close`, `assets/ui/btn_close.webp`): never a
  text ✕, never a Back button. A window that asks for a choice (confirm,
  reward, pick) may have no X; Android Back then opens Settings. No dark
  panels inside parchment; ink colours from the theme (`ParchText`,
  `ParchNote`, `ParchLabel`).
- **Buttons:** green pill (`pill_button`) = the one main "go" action; brown
  wood (`gloss_button`) = the other choices; round gold-rimmed
  (`RoundButton`) = icon buttons (the hub, the title's dock). A settings-style
  row is tapped as a whole (no Open/View pill).
- **Icons:** the game's images only (`Data.icon`, `Tok.icon`: Noto or
  `assets/icons/`), never emoji or symbols as text (✕ ∞ ⌫ −). One icon per
  thing everywhere (Collections 📖, Trophies 🏆, History `ui:history`, Combo Lab `ui:lab`,
  Settings: the gear top right).
- **Text:** at least 11px on the phone (`Tok.MIN_TEXT`). No intro
  sentences: a count ("5 / 68 earned") or a "?" instead; at most one short
  line under a title.
- **Menus** (from the title screen) sit over the title art, not over the
  game's hub.
- **Scan:** `python godot/tools/shot_diff.py shoot godot/build/lint` (every
  screen, ~5 min: only for a UI review) writes `ui_lint.txt` (emoji as text,
  windows with no X) and `small_text.txt`. A list to review, not to clear.

## Code rules (from the 2026-12 review; the why of each: README.md "How things are done here")

- **State:** `Game.state` is saved, `Game.ctx` isn't; a new key goes in
  `fresh_state()` in game.gd (or its "Set later" list). Anything half done (a pack open,
  a count running) is written to the state when it begins and erased when it
  ends, so it survives a relaunch.
- **A run ends only when the next one starts,** never on the way to a menu.
- **Menus over a run:** `App.hold_run(menu)` pauses it. Flows don't check for
  themselves whether a window is up.
- **Waits:** `create_timer(x, false)` (stops with the pause); after every
  `await`, check that the node and the run (`is_same(Game.state, s)`) are
  still there.
- **Motion goes through `Juice`** (it knows Low motion): `window_in` /
  `window_out`, `slide_in` / `slide_out`, `pop`; a full-screen change
  `app.dip()`. A show over about a second gets `Hurry.on(show)`. Connect to
  `tree_exited` with `CONNECT_ONE_SHOT`.
- **Sounds:** `Sfx.play(name)`, the level in `data/sounds.json`.
- **Numbers in a text** are read from the table, never typed into the text.
- **Scenes hold what is fixed, scripts what changes.** Never use another
  script's `_private` names.
- **Where a UI file goes:** `components/` widgets with their own logic,
  `pieces/` small building blocks, `windows/` by where they open.
- **Comments** say why, in the present: no dates, no history.
- **One word per thing,** Quick Rules' word: turn, challenge, suit, parts,
  Quarks, craft.
- **Pictures:** sized for their largest use on a phone (design width x 2-3;
  items 256 px): each stays in memory once shown. Before deleting one, search
  for names built in code (`"map_%s.webp"`) too.

## Checks

- `python godot/tools/check.py fast` after a change (add `--only <section>`
  for the play-test part that changed); `full` at the end of a step and
  `release` before a big release. It must print `ALL PASSED`. It runs its
  parts at the same time (full: ~1.5 min); nothing else heavy meanwhile.
- A new flow gets a section in `tests/ui_play.gd` that also runs alone.
  `tests/` holds the gates, `tests/manual/` tools run by hand, `tests/sims/`
  simulations.
- A check fails on something you didn't touch: run it on the last commit (a
  git worktree) before chasing it.
- Speed is measured, not guessed: `tests/perf.gd` alone, and the website in a
  browser at a phone's size.
- Screens only for a look that changed, only that part:
  `--screens <prefix>`. A small text/layout tweak: just its screens.
- No balance simulations (`draft_sim`, `sim.py`, `missions_sim`) unless the
  user asks for one; don't plan them as a step either (2026-12-12). Say in
  the report if a change may move the balance.
- The rules lock (`godot/tests/goldens`, in git): a rule changed on purpose
  makes it fail; re-record with `parity.tscn -- --accept` and say why in the
  commit.
- Godot from scripts: the `_console.exe` (path in PLAN.md "Setup facts"),
  always with `--quit-after <frames>`: a script error doesn't quit Godot, it
  hangs. Run checks through `check.py`. After a new `class_name`, run the
  import once.
- iPad: run screens or tests with `--size=820x1180`; a phone's screens must
  not change with an iPad fix (`Tok.wide()`, `Tok.up(k)`; compare with
  `tools/shot_diff.py`).
- Touch-only or phone-only bugs: reproduce on the user's phone over adb
  (taps, swipes, screenshots; free to do, even mid-run). adb:
  `C:/Users/benan/Android/sdk/platform-tools/adb.exe`.

## Releases

- **Website only** (the user, 2026-12-20; was the phone APK too): the Godot
  web export is the website, `python godot/tools/web.py "What changed"`.
  Publish every finished batch without asking. Never push `master` to the
  site repo's `main`. No phone build (`phone.py`) unless the user asks.
- Add a `CHANGELOG.md` entry for changes players see.

## Working with the user on Elementia

- The user designs and play-tests (mostly on an Android phone; testers on
  iPhones/iPads via the website). Answer in plain words: what changed, what
  to try, what's left, next step.
- Batches of notes: sort into PLAN.md's work queue (quick fixes first), one
  step at a time; each step: build, check, commit, release, report, then
  the user compacts. Parked ideas go in PLAN.md, never built unasked.
- New mechanics: talk first (godot-grill for open design questions), the
  user decides; then MECHANICS.md/PLAN.md, then build.
- Use the plugins unprompted: the matching godot-prompter skill for a new
  system (report the pattern picked and the one rejected), godot-code-review
  and ponytail-review/audit for reviews.
- No parallel agent fan-outs; usage is the main limit.

## Conventions

- Commit on `master`, one commit per logical change.
- GDScript: no type inference from untyped values (`var x: bool = ...`).
- Scenes are instanced through `Tok.make()`; rules use the `Rng` autoload.
