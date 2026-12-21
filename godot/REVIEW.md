# Milestone review (planned 2026-12-20)

The user, 2026-12-20: the game as it stands is a milestone; review nearly
everything. A key goal: **a programmer new to Godot can follow the folders,
the scenes and the code.**

**How it runs.** Review first, fix later: each pass below only writes
numbered findings here (each with a recommendation), the user answers
("1 fix, 2 leave"), and nothing is changed until all passes are in. Then
one fix batch in PLAN.md's queue (quick fixes first, big restructures last),
then one closing check on the phone. One pass a session, compact between.
No agent fan-outs; plugin skills named per pass (godot-prompter `gp:`,
ponytail `pt:`). Cost: S small, M medium, L large.

| # | Pass | Looks at | Skills | Cost |
|---|------|----------|--------|------|
| R1 | **The newcomer's map** | Read the repo cold, as a new Godot programmer: where to start, what each folder/autoload/scene is, PLAN.md "Architecture", EDITING.md. Is anything named for its history, not its job? Leftovers (tests/tmp, dev/, stray .uid, `game/` vs `godot/game/` confusion). | gp:scene-organization, gp:godot-project-setup | S |
| R2 | **Rules code** | `core/`, `core/draft/`, `game/` (autoloads, saves and `Progress.upgrade()`). Typing, one job a file, rules free of nodes, data computed not copied, dead code. | gp:godot-code-review, gp:gdscript-patterns, gp:save-load | M |
| R3 | **Scene and UI structure** | `ui/app` + `flow/`, then screens, windows, components, pieces, tutorial. Scene vs built-in-code UI, signals vs reaching into other nodes, `Tok.make()` use, the biggest files (display_mat 1189 lines, mat_choice 948, app 917, station 901, game 863: split or fine?), components vs pieces (is the line clear?). | gp:godot-code-review, gp:scene-organization, gp:godot-ui, gp:component-system | L |
| R4 | **Whole-repo audit** | Bugs, what breaks, untested risky code, what to delete/merge; tests/ and tools/ (ui_play 2767 lines, rules_test 1772) for clarity and dead checks; unused assets of the 995 files. | pt:ponytail-audit, gp:godot-testing | M |
| R5 | **Data and rules vs the docs** | game_data.json against MECHANICS.md and the in-game text (numbers that disagree, tables no code reads, rules a card says but the code doesn't do). | pt:ponytail-review | M |
| R6 | **Screens, menus, UI rules** | The scan (`shot_diff.py shoot`, ~5 min, once): every screen at phone and iPad size against CLAUDE.md's UI rules (X top right, button kinds, icons not emoji, 11px text, no intro sentences, no boxes in boxes, things that look/sit/act the same). | gp:godot-ui, gp:responsive-ui | M |
| R7 | **Text** | Every player-facing string in one list: kid reading level, the same word for the same thing, length on the phone, typos, stray single-word lines. | (none; a list tool) | S |
| R8 | **Motion and transitions** | Every screen change and animation: quick, shows cause and effect, never delays a tap, the same kind of move done the same way; tweens killed/replaced cleanly. Felt on the phone over adb. | gp:tween-animation, gp:animation-system | M |
| R9 | **Images and sound** | Icons consistent in style and size, missing or blurry art, one icon per thing; sounds present, balanced, working on the phone and web. Art gaps get ready-to-paste image prompts. | gp:assets-pipeline, gp:audio-system | S |
| R10 | **Game flow, mode by mode** | Classic, Hard, Zen, Missions, Draft & Craft (full, Quick), Quick Rules, Guided Tutorial, hints, Home and resume: first launch to the end screen, dead ends, unclear next steps, saves across quitting. Driven on the phone; a checklist for the user's own play. | gp:godot-debugging | L |
| R11 | **Balance** | From the uploaded ghosts and playtests/ (no simulations unless the user allows one): per mode, too easy/hard, dominant or dead cards/capstones/badges, run length. Fixed numbers only for Draft & Craft (cribbage board rule). Folds in queue step 0a-E. | gp:godot-grill for open questions | M |
| R12 | **Speed and the web build** | Tap cost (perf.gd), load size and first load of the web build, memory on the phone; the 2026-11-27 numbers again. | gp:godot-optimization, gp:web-export | S |
| R13 | **The docs themselves** | PLAN.md (946 lines), MECHANICS.md, EDITING.md, CHANGELOG, CLAUDE.md: trimmed, current, no rule written two ways. Last, so it records what the fixes changed. | pt:ponytail-review | S |

Order: R1-R5 (code, cheap, no device), R6-R10 (look and feel; R10 the
biggest), R11-R12, then the fix batch, then R13.

## Findings

(Each pass adds a dated section here.)

### R1 The newcomer's map (2026-12-20)

gp:scene-organization. Read cold: the repo root, `godot/`, the docs, the
autoloads, `main.tscn` -> `App`, how parts reach each other.

**Already good:** every script opens with a `##` line saying what it is;
139 of 145 have a `class_name`; the rules (`core/`) never touch nodes or
the UI; dev-only code is kept out of exports; `App` is a short, readable
tree (17 nodes, the flows as named children); the editor's folders are
coloured (EDITING.md).

1. **No front door for a programmer.** CLAUDE.md is written for Claude,
   PLAN.md is 946 lines of queue and log, EDITING.md is editor-only; the
   one real map ("Architecture") sits at line 485 of PLAN.md.
   *Recommend:* a one-page `godot/README.md`: open and run, `main.tscn` ->
   `App`, the 5 autoloads (one line each), one tap's round trip
   (screen -> `Game.craft()` -> `core/` rule -> save -> `state_changed` ->
   redraw), the folder map, a glossary (Tok, Juice, Staged, Frame9, quark,
   todo, mat, flow, piece vs component), how to run the checks. PLAN.md's
   Architecture moves there (PLAN keeps a link). Cost S.
2. **Two folders called `game/`.** The repo's `game/` is the frozen HTML
   prototype; `godot/game/` holds the run and saves. With `print/` and
   `archive/` beside them, a newcomer can't tell live from dead.
   *Recommend:* move the frozen `game/` and `print/` into `archive/`
   (CLAUDE.md already calls them history; check tools that point at them
   first). Cost S.
3. **Loose files at the root and in git status.** `images/` (reference art,
   screenshots of other games, untracked), `quick_rules_part1/2.png`,
   `effects_text.md` (a spec for the Godot game living outside `godot/`),
   `BACKBURNER.md` (a second home for parked ideas, beside PLAN.md's
   "Parked"), 3 untracked `.uid` files in `tests/` (Godot needs these).
   *Recommend:* commit the 3 `.uid`; `images/` into `art_reference/` or
   git-ignored; `effects_text.md` into MECHANICS.md or `godot/`; one place
   for parked ideas (fold BACKBURNER.md into PLAN.md, or the other way:
   your pick). Cost S.
4. **`App.current` is reached from everywhere (275 uses).** Screens and
   windows call `App.current.open_panel()`, `.pin()`, `.show_card()` ...
   directly; `Game` has only 2 signals. It works, but a reader can't see
   who drives what, and any screen can do anything. Godot's usual shape:
   calls go down, signals go up, an autoload for the sideways ones.
   *Recommend:* no rewrite now; R3 groups the 275 uses and proposes the few
   that should become signals (or a small navigation autoload). Decide then.
5. **Scripts reaching past their own node.** `mat_buttons.gd` finds 10
   siblings by `$"../Body/..."`; `draft.gd` uses
   `get_parent().get_parent()`; 51 `get_parent()` calls in all. Moving a
   node in the editor (which you do) breaks these silently.
   *Recommend:* in the fix batch, replace with unique names (`%Name`) or
   exported node slots. Cost S-M.
6. **Much UI is built in code, not in scenes.** ~220 controls made with
   `.new()` against 88 scenes; 48 UI scripts have no scene (the flows are
   fine that way). The end screen (18), Dev Panel (13), Showdown, Order
   info, the to-do tray, Quick Rules build their look in code, so they
   can't be seen or nudged in the editor. *Recommend:* R3 picks per window;
   the player-facing big ones become scenes, small helpers stay code.
7. **Dev tools in four places:** `godot/dev/`, `game/dev.gd`,
   `windows/menu/dev_panel` and `dev_tools`. *Recommend:* leave them,
   list them under "Dev" in the README. Cost none.
8. **`tests/` mixes tests, simulations, mock screens and one-off tools**
   (18 scripts: `icon_sheet`, `ghost_live`, `chal_one` ...). *Recommend:*
   R4 sorts it (keep / move to `tools/` / delete).
9. **`godot/build/` holds 898 MB of old screenshots** (ignored by git, so
   disk only). *Recommend:* clear all but `android/` and the web build
   when convenient. Cost none; your OK first (it deletes files).


### R2 Rules code (2026-12-20)

gp:godot-code-review. `core/` (19 files), `core/draft/` (9), `game/` (6):
6,015 lines.

**Already good:** every function has typed inputs and a return type (476
of 476); the rules are plain functions on data (325 of 335 static), so
they test without screens; randomness only through `Rng`; the save
upgrades are a clear chain (`Progress.upgrade()`, v2 to v13) under the
rules lock; `draft.gd` opens with a real map of Draft & Craft's files and
phases. Almost no dead code (only `set_bingo_center`, called by the
rules-lock recordings, and `Rng.leftover`, by tests).

10. **The comments speak of the HTML game.** About 100 comments (53 in the
    rules, 50 in the UI) explain code by JS files and functions
    (`travel.js`, `freshState()`, "the HTML's selectedJobItem") a newcomer
    can't see and CLAUDE.md calls frozen. `game.gd` still says its state
    keeps "the same JSON shape ... so the same save loads in both".
    *Recommend:* say what the code does now; keep the one fact that still
    matters (the rules lock calls actions by their old camelCase names) in
    one place, `tests/parity.gd`. Cost M (wording only, no rule changes).
11. **The run's state is a loose Dictionary.** 46 keys, camelCase from the
    HTML save, read by raw strings ~180 times (136 rules, 41 UI); a typo
    reads `null` with no error. Some names are history: `bingo*` is the
    Display Mat, `lockIn` the challenge. *Options:* (a) a typed class for
    the state: big, touches every save and the rules lock; (b) one
    commented list in `fresh_state()` of every key and what it means
    (Draft & Craft's part is already listed in `draft.gd`).
    *Recommend (b).* Renaming keys: no (every save would need upgrading).
12. **Tuning numbers in two places.** Tables live in `game_data.json`; 42
    single numbers are constants at the top of rule files (cards a pack,
    packs offered, badge +5, rare-card odds ...), each with its reason and
    date. *Recommend:* keep them where they are and say so in the README
    ("single numbers: the top of the rule's file; tables: game_data.json").
    Moving them churns the rules lock for nothing.
13. **Comments that no longer match.** `draft.gd`'s map still describes the
    Grand Exhibition (gone 2026-12-19), its `grand` flag and `LAST`'s
    "medals" row. A month of changes likely left more. *Recommend:* a
    comment sweep of `core/draft/` beside R5's rules-vs-docs check. Cost S.
14. **`game.gd` (863 lines) holds every mode's actions,** with sections
    named after JS files ("crafting (crafting.js)", "player actions that
    only exist in the HTML game's buttons"). *Recommend:* rename the
    sections by what they hold; no split (Draft & Craft already lives in
    `core/draft/`, the rest reads top to bottom). Cost S.
15. **`progress.gd` (542 lines) mixes settings, trophies, history, saving
    and 12 save upgrades.** *Recommend:* move `upgrade()` and its
    `_draft_vN` steps to `game/save_upgrade.gd` (a plain move): "how old
    saves load" gets its own file. Cost S.


---

# Whole-game review (2026-11-27)

godot-prompter (code review, optimization, scene organization, audio-system)
and ponytail. Measured with `tests/tmp/bench.tscn` (desktop, late-run save)
and `tools/sim.py --runs 80 --seed 3`.

## Fixes

**Done 2026-11-27.** What each became:
- 1: the real cost was `load()`. A scene nobody holds is re-read from disk
  by every `load()` (~3 ms per card or chip), so every scene now comes
  through `Tok.make()`, which keeps it. Saves wait for the frame's end
  (`Progress.flush()`). A screen under the Display Mat or the Codex is
  hidden and not rebuilt. Desktop, per tap: station 43 -> 19 ms, mat 30 ->
  15, map 20 -> 8, Codex 20 -> 9. Coalescing redraws wasn't needed (one
  emit per action).
- 2 and 4: measured at about 1 ms / a fraction of a ms, so left as they
  are. The press hook (`Juice._on_gui`) is where the tap sound goes.
- 3: the glow pulses 5 times and the clue wobbles 8 times, then they rest.
- 5: `App.hub`, `hand_mat()`, `panel_node`, `market_playing`, `go_map()`,
  `window_open()`.
- 6: `tests/perf.gd` in `check.py full`.
- 7: PLAN.md trimmed (1,810 -> 386 lines).
- 8: `Tok.grow_hit()` on the Market pins and the shop's short-suit badges;
  the Dev Panel rises above the phone keyboard; saves carry `saveVersion`
  and load through `Progress.upgrade()`. The phone measurement is still to
  do (step 7 of the queue).

The original findings:

1. **A tap rebuilds whole screens.** Every `Game.state_changed` frees and
   rebuilds the open screen and panel. Desktop cost per tap: station 43 ms,
   Display Mat 30 ms, map 20 ms, Codex 20 ms (2,325 nodes). A phone is
   about 3-5x slower, so 100-200 ms. That spike lands on the first frames
   of the animation the tap starts (craft fly, card play), which is why
   motions can look like they stutter when they start.
   - Coalesce: `_redraw()` sets a dirty flag and rebuilds once at the end
     of the frame (`call_deferred`), never twice in a frame.
   - Saving is off the tap path: `Progress.save_all()` (6-12 ms) is
     deferred, at most one write per frame.
   - Restyle instead of rebuild for the commonest changes (pin and track
     toggles only recolour a badge).
2. **Juice hooks every Control ever made.** `node_added` puts a meta and a
   `gui_input` connection on every Control, about 1,000 per mat redraw.
   Instead, one `_input` finds the pressed control (`gui_get_hovered_control()`
   and walks up to the first pressable one). That single place is also
   where the tap sound goes.
3. **Endless pulse tweens** (the opening's Track glow, the clue wobble)
   keep the screen redrawing at 60 fps for as long as they run, which costs
   battery. Stop them after a few pulses, or pulse slowly.
4. **Per-frame polling.** `Tutorial._process` scans the App's children every
   frame, and `Hints._process` polls on a timer forever. They're cheap now,
   but they'd be better driven by signals (`state_changed`, panel opened).
5. **Private members used from outside:** `App.current._hub` (12 places),
   `_hand_mat`, `_panel_node`, `_market_playing`, `_go_map`. Make them
   public names or methods, so a rename can't silently break other files.
6. **Bench into the checks.** `tests/tmp/bench.gd` is git-ignored scratch.
   Make it `check.py perf`, which fails over a budget, so a slow redraw is
   caught like a golden.
7. **Docs.** PLAN.md is 1,809 lines and its "Where we are" still says step
   20. Trim it to the current state, the queue and the decisions; the
   history lives in git and the CHANGELOG.
8. Still open from earlier reviews:
   - bigger tap areas for small buttons (9);
   - the phone keyboard covers the Dev Panel's fields (M6-9);
   - a save version before any store build (5, M6-10);
   - re-measure the station and the mat on the phone (12, see 1).

Checked and fine:
- the Lock-In count can't be closed halfway (its blocker eats Back);
- the awaits re-check `is_instance_valid`;
- the shader materials are cached;
- tweens are killed before a new one starts (`Juice._tween`);
- `load()` of scenes is cached by Godot.

## Recommendations (professional polish)

- **Split the two big files by job.**
  - `display_mat.gd` (1,637 lines) becomes the mat grid, the combo chips,
    the Lock-In sequence, the hand play, the bench and the Inventory list.
  - `app.gd` (1,293 lines) becomes the screen and panel router, plus a
    CheckFlow node (travel → shutter → challenge → Lock In) and a
    MarketFlow node.
- **More layout in scenes, less in code.** For example, `display_mat.tscn`
  has only 5 nodes and the App has no scene. Fixed parts (bars, headers,
  buttons, fixed panels) go into `.tscn` files so they can be moved in the
  editor; code keeps only the lists.
- **A Theme resource.** `Tok.box(...)` styles built in code become a
  `theme.tres` with type variations (CardBox, GoldPill, ParchmentPanel).
  Colours and radii are then edited in one place, in the Inspector.
- **Folders by feature.** `ui/overlays/` holds 44 scripts, so group them as
  `ui/check/`, `ui/station/`, `ui/market/`, `ui/windows/` and so on. Move
  them in the Godot editor so the `.uid` references follow.
- **Comments say why, not when.** 186 comments carry "(the user, date)"
  history. That belongs in git; it makes the code harder to read for
  someone new.
- Fixed motions move to AnimationPlayer (M8, review 16) so they can be
  tuned in the editor.
- Sound (below), a loading or splash screen, profiling on the phone with
  Godot's remote profiler.
- A colour-blind check of the suit colours (the glyphs already help).

## Gameplay (from the sim)

- **Early checks are mostly luck.** At round 3 the simulated scores run from
  4 (p10) to 315 (p90), and at round 15 from 502 to 5,359. Smoothing ideas:
  - a guaranteed tier 1 card in the first hand;
  - a minimum first-check reward;
  - fewer, steadier dice early.
- **Late breakpoints vs a real player:** your two runs score well under the
  sim's median from round 18 on (round 24: 2,916 and 5,225 against the
  sim's 9,732). Only two runs, so this is a hint, not proof. Watch it as
  more runs come in (`sim_guide`).
- **Score size:** totals grow about 1,000x across a run. For kids,
  consider leading with the tier reached (bronze, silver, gold) and putting
  the raw number second.

## Mechanics for replayability

1. **Catalysts** (Balatro's jokers): pick 1 of 3 passive cards at some
   checks that bend a rule, e.g.:
   - "Noble-gas items score ×2";
   - "Converting costs 1 less";
   - "+1 discard".
   This is the biggest lever for runs that feel different.
2. **Daily seed:** everyone gets the same dice and shops that day, and
   testers compare scores. Cheap, since Rng is seeded already.
3. **Stakes:** after a win, unlock harder levels, each adding one rule
   (higher breakpoints, one less discard, pricier converts).
4. **Starting kits:** a few lab coats, each with a different start (a
   station, extra dice of one suit, a starting catalyst).
5. **Station events** (already planned after check orders): a small
   surprise at some visits (a sale, a double roll, a trader).
6. **Discovery meta:** a fact card the first time an element or item is
   made, filling a periodic-table album across runs. It fits the learning
   goal and gives long-term progress.

## Sound plan (next big task)

**Pattern** (audio-system skill):
- Buses: Master (HardLimiter) → SFX, UI, Music.
- One `Sfx` autoload with a pool of 8 `AudioStreamPlayer`s.
- `data/sounds.json` (editable): name → files (a few takes), volume, pitch
  range, cooldown.
- Rejected: an `AudioStreamPlayer` node in each scene. Sounds would be
  scattered across scenes, there would be no shared cooldown, and Settings
  would be harder.

**Triggers:**
- Game signals (`crafted`, `rolled`, played, locked in) and the Juice press
  hook, so screens hardly change.
- Per-sound cooldowns, so twelve bounces don't make twelve clicks.

**Feel:**
- Short (under 0.4 s, except celebrations), quiet (-14 to -18 dB), soft
  highs, at most about 3 at once.
- Each play gets a little random pitch (±4%), so no sound repeats exactly.
- Sequences climb a scale: the Lock-In beats rise a semitone each, like
  Balatro's chips.

**Settings:** Sound and Music switches (or sliders) in prefs.

**Web:** nothing plays before the first tap (the browser's audio unlock).

| Moment | Sound |
|---|---|
| Any button press | a soft wooden tick |
| Tray / window open, close | a paper whoosh; a soft pop in, quieter out |
| Dice roll | a rattle per die (staggered), a tick as each lands, a glassy blip on each reveal |
| Gather | a plink per element flying into the Inventory, rising; a thump on the bounce |
| Craft | a bench clink, small pops as elements are spent, a bright two-note chime (richer for higher tiers) |
| Pin / Track | a paper tap / a magnifier ting |
| Travel / arrive | a map slide and dust puff / a soft whoosh and a small bell |
| Card draw / play / discard | a card slide / a card set down / a flick |
| Lock-In beats | a chip clack rising a semitone a beat; a separate tone for × beats; a stamp on the total |
| Breakpoint passed / missed | a tiny fanfare / a soft low "womp" (never harsh) |
| Market square / row | a tick / a chord |
| Collection, capstone, Unknown | sparkle and chord; a mystery shimmer |
| Can't do that | a dull soft bonk |
| Professor Mouse speaks | a tiny chirp |
| Music (optional) | a gentle loop, low, ducked during Lock In |

**Open decisions:**
- Where the sounds come from:
  - CC0 packs (e.g. Kenney's Interface, Casino (cards, chips) and Impact
    packs), which need your OK to download;
  - sounds synthesized by a script (no downloads, but less organic);
  - a mix of the two.
- Music, or none for now.
