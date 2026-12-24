# Elementia (Godot)

A chemistry crafting game for kids, for portrait phones (390x844, scaled up
on tablets). Godot 4.7, GL Compatibility, GDScript. This page is the map for
a programmer; `PLAN.md` is the work queue and the decisions, `EDITING.md`
says how to change things in the editor, `MECHANICS.md` holds Draft &
Craft's design.

## Open and run

Open `godot/project.godot` in Godot 4.7 and press Play. `main.tscn` starts
the app (`ui/app.tscn`, class `App`) inside the phone's safe area, with the
saved run under the title screen.

## The autoloads (always there, by name)

| Name | File | What it is |
|---|---|---|
| `Data` | `core/data.gd` | `data/game_data.json` loaded, and the tables built from it (`Data.t("ITEM_TIER")`, `Data.icon(...)`) |
| `Rng` | `game/rng.gd` | every random number the rules use (tests feed recorded ones); visual effects use Godot's own |
| `Progress` | `game/progress.gd` | what outlives a run: settings, trophies, history; saving to disk |
| `Game` | `game/game.gd` | the run: `Game.state` (a Dictionary, saved as JSON), the player's actions, `state_changed` |
| `Sfx` | `ui/audio/sfx.gd` | the sounds: `Sfx.play("tap")` |

## One tap, round trip

1. A screen's button calls an action: `Game.craft("Glass")`.
2. `Game` runs the rule in `core/` (`core/market.gd`, `core/mat.gd` ...),
   which changes `Game.state`. Rules have no nodes and draw nothing.
3. `Game` saves at the frame's end and emits `state_changed`.
4. Open screens rebuild from `Game.state`. A screen hidden under a panel
   rebuilds when it shows again (`stale`).

Moments with steps (a craft's flight, a challenge's count, Draft & Craft's
packs) live in the flows, `ui/flow/*.gd`: nodes on the App, reached as
`App.current`'s children.

## Folders

```
godot/
  main.tscn, main.gd    startup
  data/                 game_data.json (the rules' data), sounds.json, ghosts.json
  core/                 the rules: plain GDScript, no nodes (draft/: Draft & Craft, start at draft.gd)
  game/                 the run and saving: Game, Progress, Rng, SaveUpgrade (older saves), Dev
  ui/
    app.tscn            the root: screens, panels, the hub; its flows are nodes on it
    flow/               the flows: run, craft, market, check, draft, lab
    screens/            map, station, display_mat (its parts: mat/), items, draft board, welcome
    windows/            windows, trays and pop-ups, by where they show (menu, station, market, mat, draft, todo, shared)
    components/         whole widgets with their own logic, used on several screens
    pieces/             small building blocks: buttons, rows, chips, the parchment window
    theme/              Tok, Juice, Staged, theme.tres, tokens.tres, fonts, shaders
    tutorial/           Quick Rules, the Guided Tutorial, hints, Professor Mouse
    audio/              Sfx
  assets/               icons (icons.json: hand-made ones), backdrops, frames, fonts, sounds
  dev/                  the F1 dev-notes chat (debug builds only)
  tests/                the checks check.py runs: parity (+ goldens/), rules_test, ui_play, perf, ability_fit, fixtures/
    shots/              screenshots and mock screens
    sims/               balance simulations (run only when asked)
    manual/             run by hand: ghost_live, share_live (need the internet), flow_audit, restart_audit
  tools/                check, web, phone, view, shot_diff, fetch_icons, make_sounds, recolour, sim, run_code, add_ghost
    art/                one-off art cutters (icon sheets, mouse poses, badges)
```

The repo's other folders: `archive/` (frozen history: the HTML prototype,
the printed cards, old experiments), `art_reference/` (source art sheets),
`ghost_server/` (Ghost Race's server).

## House rules

- **Scenes and code:** fixed parts go in the scene (a window, its title,
  its buttons, its colours), so they can be seen and changed in the editor;
  repeated rows, lists and animations are made in code. Scenes are made with
  `Tok.make(path)` (a `SCENE` const on the script); named nodes are reached
  with `%Name`.
- **components/ or pieces/:** a widget with its own logic (item card, shop
  row, hub, Quark Meter, hand) is a component; a small block a screen
  arranges (a button, a row, a chip, a frame) is a piece.
- **Windows:** the parchment window (`pieces/parchment_window.tscn`, or
  `ParchDialog` for a window that is all scene), closed by the X top right.
- **Icons:** the game's images only (`Data.icon`, `Tok.icon`), never emoji
  as text. **Text:** at least 11px (`Tok.MIN_TEXT`).
- **Data in one place:** `data/game_data.json`; built tables are computed,
  never copied into code. A change to the save's shape needs a step in
  `game/save_upgrade.gd`.
- **Randomness:** rules use `Rng` only.
- **Private names:** a `_name` is used only in its own script; what others need
  gets a public name or a signal.
- **Comments** say why, in the present. What it used to be is in git.
- **Screen size:** 390x844, stretch `canvas_items`, aspect `expand`; the App
  sits inside the safe area (`App.local_rect()` for global rects). On a
  tablet, `Tok.wide()` is true and `Tok.up(k)` gives a size k times as big
  there; a phone's screens must not change with a tablet fix (compare
  with `tools/shot_diff.py`, look at `--size=820x1180`).
- **Types:** never infer a type from an untyped value
  (`var n: int = d.count`, not `var n := d.count`).

## How things are done here

The habits that keep this game out of trouble, each learned from a bug or a
slow afternoon (REVIEW.md has the cases).

**The run and its state**
- *`Game.state` or `Game.ctx`?* `state` is the run: saved, restored after a
  relaunch, compared by the rules lock. `ctx` is where the player is looking
  (the open screen, the tracked item) and starts fresh. Every key is listed,
  with what it means, in `Game.fresh_state()`: those a run starts with, then
  those set later.
- *Half-done things are saved.* Phones close games at any moment. If a pack is
  open or a reward is owed, the state says so from the moment it begins; else
  the player loses it, or gets it twice.
- *The run ends when the next one starts.* Going to the title screen or to
  "Choose a Mode" keeps it, so backing out costs nothing.
- *Pause, don't guard.* `App.hold_run(menu)` pauses the run's nodes while that
  menu shows. Before it, each flow asked "is a window up?", and each new window
  broke one of them.
- *After an `await`, the world may have changed.* The player can leave the run
  while a timer waits. Use `create_timer(x, false)`, which stops with the pause,
  and check `is_instance_valid(node)` and `is_same(Game.state, s)` before
  going on.

**What moves**
- `Juice` holds every shared motion, so that windows all open alike and Low
  motion calms all of them: `window_in` / `window_out` (with their sound),
  `slide_in` / `slide_out` for trays, `pop` for a thing growing into place.
  A full-screen change is `app.dip()`, never a hard cut.
- `Hurry.on(show)` lets a tap speed a long show up; nothing is skipped.
- A thing sliding out moves to another parent first, so it leaves the tree
  twice: connect to `tree_exited` with `CONNECT_ONE_SHOT`.

**Pictures and speed**
- A picture stays in memory once it has shown. Size it for its largest use on
  a phone (design width x 2-3; items are 256 px), no more.
- Some names are built in code (`"map_%s.webp"`), so a search for a file's own
  name can miss its use. The checks fail on a missing file.
- Guesses about speed were wrong more often than right. `tests/perf.gd` has a
  budget for each redraw (run it with nothing else going); loading is measured
  on the website, in a separate Chrome at a phone's size.
- `tools/web.py` names the engine's files by their content and the game's by
  date, so an update downloads only the game (about 10 MB, not 20).

**Text**
- One word per thing, and Quick Rules' word wins: turn, challenge, suit, parts,
  Quarks, craft. A number in a sentence is read from the table it comes from, so
  the two can't disagree.

## Words you'll meet

| Word | Meaning |
|---|---|
| Tok | `ui/theme/tok.gd`: the design tokens and helpers (colours, `Tok.label`, `Tok.icon`, `Tok.box`, `Tok.make`, `Tok.wide()` for tablets) |
| Juice | `ui/theme/juice.gd`: press feedback and motion (squish, pop-in, flights to the Inventory) |
| Staged | `ui/theme/staged.gd`: work spread over the next frames (long lists, pictures loaded ahead) |
| Frame9 | `ui/components/frame9.gd`: the brass-framed wooden panel drawn as a 9-slice |
| quark | the score a display earns; the Quark Meter fills toward its breakpoints |
| mat | the Display Mat: where cards are laid out and scored each challenge |
| todo | the To-Do List tray (the hub's button): goals and pinned items |
| flow | a node on the App that runs a moment with several steps (`ui/flow/`) |
| capstone | the big item a run aims for |
| ghost | a finished Draft & Craft run others can race |

## Checks

```
python godot/tools/check.py fast      # after a change (rules lock + rule tests)
python godot/tools/check.py full      # end of a step (+ play test, redraw budget)
python godot/tools/check.py release   # before a big release (+ every screen)
python godot/tools/check.py fast --screens <state>   # a look that changed
```

It must print `ALL PASSED`. The parts run at the same time, each with its own
save folder, except the two whose timing slips in company (the tutorial, the
redraw budget). A new flow gets a section in `tests/ui_play.gd`, able to run
alone. If a check fails on something you didn't touch, run it on the last
commit (a git worktree) first: it may be older than your change. The rules lock (`tests/goldens`) fails when a
rule changes; after an intended change, re-record it with
`parity.tscn -- --accept`. Godot from a script: the `_console.exe` with
`--quit-after <frames>` (a script error hangs Godot instead of quitting).
Exact commands: `PLAN.md`, "Commands".

## Releasing

`python godot/tools/web.py "What changed"` builds the web export and
publishes it (the website is the game). `CHANGELOG.md` (repo root) lists the
changes players see.
