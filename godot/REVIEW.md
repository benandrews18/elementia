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

**Changed (the user, 2026-12-20):** the user trusts the code and structure
findings and leaves the order to Claude; they answer only what changes
gameplay, a significant UI or balance. So findings like 1-22 count as
accepted as recommended. New order, fixing in three batches so each later
pass looks at tidied code:
1. R4, R5 (the last code passes).
2. **Fix batch A:** the code findings of R1-R5 (no game change; the rules
   lock and `check.py full` prove it), quick ones first, file moves and
   the README last.
3. R6-R10 (what the player sees), then **fix batch B**: the user answers
   only gameplay, significant UI and balance items.
4. R11, R12, then **fix batch C**; R13 (docs) last, then the phone check.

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

### R3 Scene and UI structure (2026-12-20)

Skills: godot-code-review, scene-organization, godot-ui, component-system.
`ui/` is 25,000 lines: 145 scripts, 88 scenes.

Good already: every scene is made through `Tok.make()` (74 uses; nothing
else instances scenes). Windows open the same way everywhere
(`X.make()`, `X.show_on(app)`, `X.open()`). Screens redraw on one signal
(`Game.state_changed`, 13 listeners), a clean observer. Parchment ink comes
from theme variations (`ParchText`, `ParchNote`, ...). Widgets tell their
owner by signal (20 signals, e.g. `map_node.tapped`, `parch_dialog.pressed`)
or by an "on done" callback (33).

16. **The Display Mat is one screen in 7 files that use each other's
    private parts.** `mat_choice`, `mat_hand`, `mat_count`, `mat_inventory`,
    `mat_buttons` and `mat_chips` sit under the screen and call
    `mat._hand_view`, `mat._body`, `mat._scroll` ... 201 times. In GDScript
    a leading `_` means "only this file uses it", so a newcomer is misled.
    `mat_buttons` also finds 10 nodes by `$"../Body/..."` (R1 #5).
    *Recommend:* drop the `_` from the ~15 shared names, use `%Name`
    (unique names) for mat_buttons' nodes, and put a map at the top of
    `display_mat.gd`: which part owns what. No split into sub-scenes
    with signals: they are one screen, and the wiring would cost more
    than it saves. Cost S-M.
17. **`App.current` (145 uses in 40 files) is the one door to the app,**
    used for: opening things (`show_card`, `open_panel`, `close_panel`,
    `open_convert`, `show_tip`, ~45), the hub (`hub`, `sync_hub`, 24),
    the flows (`draft_flow`, `craft_flow`, ..., 21), layout
    (`size`, `local_rect`, `add_child`, ~15) and Professor Mouse (7). That
    is a service locator; fine for a one-screen app. The problem is the
    private reaches: `card_pop` reads `App.current._screen`; the flows set
    `app._opening`, `app._screen`, `app._squares_card` and call
    `app._dev_shown()`; `quick_rules_acts` calls `app._sync_floats()`.
    *Recommend:* keep `App.current`; make those few members public (or a
    small method each) and say in the README "screens ask App for
    windows; flows are App's helpers". Rejected: an event-bus autoload for
    all 145 uses (big churn, no gain for the player or a reader). Cost S.
18. **Code-built windows (R1 #6).** No scene at all: `showdown` (445 lines,
    17 nodes made in code), `galactic_reveal` (733), `card_prize`,
    `shutter`, `mat_expand`, `ref_tree`, `station_pick`, `ability`. A
    scene that is mostly code: `end_game` (9 nodes in the scene, 21 in
    code), `dev_panel`, `roll_popup`, `todo_tray`. *Recommend:* a rule for
    the README, "fixed parts in the scene, repeated rows and animations in
    code", and move only `end_game`, `showdown` and `card_prize` to scenes
    (fixed layouts you may want to adjust in the editor). Leave the rest:
    they are lists, trees or animations. Cost M (each needs its screens
    checked).
19. **Layout is hand-placed, not containers.** 515 `position = Vector2(...)`
    and 436 theme overrides in code (174 of them panel styles). The
    screens came from the HTML game's absolute layout. Godot's usual way is
    containers plus the theme. *Recommend:* don't rewrite working screens
    (every phone layout would need checking again); new and redone screens
    use containers, and the most repeated panel styles become theme
    variations when touched. Cost: none now.
20. **No clear line between `components/` and `pieces/`.** Both hold small
    widgets used on several screens. `components/` also holds non-UI helpers
    (`staged.gd`: work spread over frames; `editor_sample.gd`);
    `pieces/` holds the window frame (`parchment_window`) while its script
    friend `parch_dialog.gd` sits in `windows/shared/`. `ui/theme/styles/`
    is an empty folder. *Recommend:* one rule, written in the README:
    `components/` = whole widgets with their own logic (item card, shop row,
    hub, Quark Meter, hand), `pieces/` = small building blocks (buttons,
    rows, chips, frames). Move `staged.gd` to `ui/theme/` beside `tok.gd`,
    `parch_dialog` beside `parchment_window`, and delete the empty folder.
    File moves only. Cost S.
21. **The biggest UI files have no section headers:** `display_mat` 1189,
    `mat_choice` 948, `app` 917, `station` 901, `quick_rules` 761,
    `galactic_reveal` 733, `card_pop` 667. *Recommend:* section headers
    plus a 3-5 line map at the top of each, as `draft.gd` has. No splits:
    each is one screen read top to bottom, and splitting would make #16's
    problem in more places. Cost S.
22. **Two parent-chain lookups** (R1 #5): `draft.gd:264`
    `get_parent().get_parent() as ScrollContainer`, and the flows'
    `get_parent()` for `app`. *Recommend:* fix the first with a stored
    reference; the flows' `get_parent()` is fine (they are App's own child
    nodes, set in `app.tscn`). Cost S.

### R4 Whole-repo audit (2026-12-20)

Skills: pt:ponytail-audit, gp:godot-testing. Load assumed: one player, one
device, saves on the phone or in the browser. Read: the save code, the
flows' awaits, tests/ and tools/ layout, every asset against the code.

*Good, keep:* saves write a temp file and then swap it in, with errors
handled (`progress.gd` `_write`); `upgrade()` has 20 checks in rules_test;
the flows re-check "is this still the same run" after every wait
(`is_same(Game.state, s)`); the Ghost Race's own seeded randoms are on
purpose (the same ghost replays the same); no TODOs, no stray prints, 10
`shortcut:` notes that name their limit. **No test framework** (GUT /
gdUnit4, weighed with gp:godot-testing): keep the game's own harness, since
`check.py` already gives one command, one `ALL PASSED` and the rules lock.
An addon would add files and change nothing for the player.

23. **Draft lock-in doesn't re-check the run after its waits**
    (`ui/flow/draft_flow.gd:244-252`, `_rent_show` 296-320). After the
    Metropolis rent animation (about 1-2 s) it goes on to `Game.draft_do(grow)`
    and `finish_draft_check()` with no "still the same run?" check, which every
    other flow has. `_rent_show` also reads `mat._mat_nodes` after each 0.2 s
    wait without checking the mat still exists. *Case:* the player leaves to
    the title screen during the rent animation, so the next steps act on
    whatever `Game.state` is then, or touch a freed mat (an error). *Recommend:*
    `if not is_same(Game.state, s): return` after each `await` there, and
    `is_instance_valid(mat)` in the loop. Cost S. (Not reproduced; a rare case.)
24. **tests/ mixes four kinds of files** (R1 #8). *Gates* that `check.py`
    runs: parity, rules_test, ui_play, perf, ability_fit (plus `goldens/`,
    `fixtures/`). *Screenshot tools*: shot, shot_batch, shot_states,
    text_floor, chal_one, challenge_mock, results_mock, icon_sheet. *Sims*:
    sim, draft_sim, missions_sim, `sim_*.json`, `sim_guide/`. *By hand*:
    ghost_live (needs the internet), restart_audit. *Recommend:* keep the
    gates in `tests/`, move the rest to `tests/shots/`, `tests/sims/`,
    `tests/manual/`; update the paths in `check.py`, `shot_diff.py`,
    `tools/sim.py`, `missions.gd`'s and `tok.gd`'s comments, PLAN.md and
    MECHANICS.md. File moves only. Cost S-M.
25. **`rules_test.gd`'s `_ready()` is one 1150-line function** (lines
    109-1257). A newcomer can't find "the market's tests". *Recommend:* cut it
    into named parts by topic (craft, market, mat, orders, missions, draft,
    saves...), as `_badge_tests` and `_race_tests` already are and as
    `ui_play` does. The same checks, same count; the rules lock proves
    nothing moved. Cost S.
26. **19 unused files.** `assets/icons/suit_disc_*.png` (4) and
    `tools/suit_discs.py`, which makes them: replaced by `icons/v2/suit_*`.
    `assets/ui/st_*.webp` (8): the old station art, replaced by
    `icons/v2/st_*`. `assets/ui/btn_minus`, `btn_plus`, `btn_sort`;
    `assets/icons/u1f306.png`, `u1f9f5.png`, `icons/v2/card_goal.png`.
    (Checked against full paths, file names and the code that builds names.
    Sounds, `mouse/N` and the 10 spare Quick Rules poses are named in code or
    data, or are art kept on purpose: not in the list.) *Recommend:* grep
    once more, then delete. Cost S.
27. **One-off art scripts sit among the everyday tools** in `tools/`:
    action_icons, art_sheet, badge_icons, cosmic_icons, mouse_poses,
    sheet_icons, star_tile, suit_discs (#26). *Recommend:* move them
    to `tools/art/`, leaving `tools/` = check, web, phone, view, shot_diff,
    fetch_icons, make_sounds, recolour, sim, run_code, add_ghost. The README lists both
    (R1 #7). Cost S.

### R5 Data and rules vs the docs (2026-12-20)

Skill: pt:ponytail-review. Read: every key of `game_data.json` against
the code, Draft & Craft's tables against MECHANICS.md F10-F13, the
capstone texts against `draft_caps.gd`, player text with a number in it.

*Good, keep:* every table is read by code (the "unread" ones are looked
up by key); F13's stops, grow points and Quick targets match the data;
the capstone texts match their code but one (#32); numbers shown to the
player come from the tables but one (#31).

28. **The docs say things are unbuilt that are built.** PLAN.md's intro
    says "F to F9; F10 is next"; MECHANICS.md's F10, F11 and F12 headers
    say "not built" though their steps are marked built; F12 still
    assumes a 200-400 letter code and a QR (replaced by 6-letter codes);
    the file's title is "New mechanics: ideas (draft, 2026-11-27)", while
    it is Draft & Craft's spec. *Recommend:* fix those headers and the
    title now (batch A); a short "Draft & Craft as it is now" page is R13's.
    Cost S.
29. **Grand Exhibition leftovers, kept only for older saves.**
    `Draft.grand()`, `s.draft.grand` (set by `_draft_v10`), `DRAFT_TIERS`'
    24th row and `Orders.medals()`' Draft branch only matter to a save
    made before 2026-12-19. Taking them out needs a save upgrade that
    ends such a run, for nothing a player sees. *Recommend:* keep the
    code; rewrite its comments to say "older saves only" (with #13's
    sweep: `draft.gd` lines 19, 26, 84, 100). `GRAND_MEDALS` stays (the
    Classic trophies read it). Cost S.
30. **The version in Settings is a month old.** Settings shows
    "Elementia v2026.11.26b" (`DATA.version`), never changed since; a
    tester can't tell which build they have. `DATA.take` (3) is a copy
    of `TAKE` that nothing reads. *Recommend:* `web.py` writes the
    release date into `DATA.version` on each publish (one line); delete
    `DATA.take`. Cost S.
31. **Numbers written into text or code instead of read from the
    tables.** The First Run trophy says "reach turn 24" (the table:
    `RUN_COMPLETE_VISIT`); Quick Draft's target factor `QUICK_TARGETS`
    (0.6, "assumed, revisit after the first short runs") sits in
    `draft.gd`, where a balance pass won't look. *Recommend:* read the
    trophy's number from the table; move `QUICK_TARGETS` into
    `game_data.json` beside `DRAFT_QUICK_STOPS`. Same values, no game
    change. Cost S.
32. **Coral Reef's text and its rule differ slightly.** The text says
    "+1 multiplier for each card containing Water"; the code counts only
    cards made directly with Water (`Mat.direct_items`), so a card with
    Water deeper in its recipe doesn't count. *Recommend:* change the
    text to "each card made with Water" (the rule stays). Cost S.
33. (Done 2026-12-20) **(Found in A3, widened in R6) A combo chip's count goes under 11px
    when a row of chips shrinks:** the Showdown's trays (7.1-9.2px,
    `race_showdown`, `draft_showdown`, `_big`) and a full Combo Lab row
    (8.8px, `chips_full`). These are the scan's only small texts on the
    phone. *Recommend:* floor the counts after the shrink
    (`Tok.floor_text`), or two rows when they don't fit. Cost S.

### R6 Screens, menus, UI rules (2026-12-20)

The scan (`shot_diff.py shoot`) at phone and iPad size, 229 screens each,
read as contact sheets; its notes: 21 small texts on the phone, 12 on the
iPad (all combo counts, #33, and #41), 51 "no X" (all but one are windows
that ask for a choice or a tip with Got it, which the rules allow).
godot-prompter godot-ui, responsive-ui.

34. (Done 2026-12-20) **Two How to Plays, and the old one is dark.** Before a Classic, Hard
    or Zen game (until hidden), and from Tutorial Messages' "How to play",
    `HowToPlay` shows 3 navy slides with a Hide pill
    (`windows/menu/how_to_play.gd`, `howto0-2`): not parchment, no X, its
    own words for things Quick Rules says. Settings' How to Play already
    opens Quick Rules. *Do it (the user: yes, 2026-12-20):* both open Quick
    Rules too, and HowToPlay (scene, script, its tip id) is deleted.
    Cost S.
35. (Done 2026-12-20) **Collections' last line is cut off** when opened during a run
    (`coll_run`): "73 more to discover: finish one on your mat, or" and the
    rest under the window's edge (`collections_window.gd:116`, one label,
    no wrap). *Recommend:* "73 more to discover" and a "?" for the how
    (CLAUDE.md: a count or a "?", no sentences). Cost S.
36. (Done 2026-12-20) **∞ drawn as text** after "Passive Ability" on every capstone's
    ability box (`pieces/ability.gd:109`; `draft_start`,
    `draft_capstone_full`). *Recommend:* the Noto ♾️ image (`Tok.icon`).
    Cost S.
37. (Done 2026-12-20) **A Back button beside the X.** A rival's order window in Draft &
    Craft (`draft_ask`: Eclipse) has a round Back and the X, both closing
    it (`order_info.gd:141`). *Recommend:* drop Back (the X stays).
    Capstone Choice's "Back" stays: it returns to the list, it doesn't close
    the window. Cost S.
38. (Done 2026-12-20) **"Nice" looks two ways.** "Market item made!" closes with a green
    pill "Nice!" (`row_reward`); every other reward (bonus dice, prizes,
    unlocks, medals) with the round Nice button. *Recommend:* the round
    button there too. Cost S.
39. (Done 2026-12-20) **Dark boxes inside parchment.** The badge choice (`draft_badges`,
    `draft_swap`) prints each badge's effect on a dark panel inside the
    parchment tray. *Do it (the user: yes, 2026-12-20):* the effect in
    parchment ink under the badge, no box, as the pack choices do. Cost S.
40. (Done 2026-12-20) **Tutorial Messages' X is named Back** (`tutorial_messages.tscn`), so
    the scan counts it as no X and Android's Back key, which presses a
    window's `Close`, doesn't find it. *Recommend:* rename it Close.
    Cost S.
41. (Left 2026-12-20: the two displays already fill the height, so bigger
    plates would shrink the cards; 10 px there is about 14 real ones) **The iPad Showdown is small.** On an iPad both displays shrink to
    about a third of the screen's width with the sides empty, and the cards'
    numbers go under 11px (9.9-10.2px, `draft_showdown_big`): the
    Showdown's slots are sized for the phone only. *Recommend:* its plates,
    scores, trays and the room for each display grow with `Tok.up()` as
    the mat's do; check phone shots unchanged. Cost M.
42. (Done 2026-12-20) **The scan keeps old pictures.** `build/lint` held `draft_over.png`
    from a state that no longer exists (an empty screen that looked like a
    bug). *Recommend:* `shot_diff.py shoot` empties its folder first when
    it shoots every state. Cost S.
43. **(Fixed in this pass) `history_dev`'s shot crashed:**
    `shot_states.gd` still used `_chip_nodes`, renamed in A2. Now
    `chip_nodes`; no other old name is left (checked all 30 A2 renames).

### R7 Text (2026-12-20)

Every line a player can read, in one list (`ui/`, `game/`, `core/`, the
scenes, `game_data.json`: about 1,300 strings with the labels), read for
the reading level, one word per thing, length and typos. The rule used
below: **Quick Rules' word wins**, since that is where a player learns it.
The Guided Tutorial's lines were read but left alone (out of the menus),
and so were the Dev Panel's.

44. (Done 2026-12-20) **One thing, several names.** The words to keep, and where the others
    are:

    | Keep | Change | Where |
    |---|---|---|
    | turn | round, visit | `clock_info.tscn` ("Round 7 / 24", "starts a round", "every 3 rounds"), the shutter's "ROUND %d / %d", trophies "Reach visit 30/36", Settings' reset ("inventory and visits"). Draft & Craft's "Challenge n" and a ghost's "ROUNDS" stay: a different count |
    | challenge | check, board check | Pass' "Finish this check now?", the reward's "until the next board check", "No discards left this check.", "final check" (order window, trophies), 4 trophies, Tutorial Messages' "Display Mat board checks", Challenge Test's "Pick a check" |
    | suit | color, colour | Rainbow and Crop Rotation (`CHALLENGE_TEXT`, `STATION_RULES`), Fruit Cake, Prism, Meteorite, Layers; `fx_badge.gd`'s "element icons" |
    | parts | components | the card window, the capstone pick, the pin tip, Inventory's search, Food Chain, the map's "Components for ... are here!" (Quick Rules' one "components" line too). "Ingredients" stays only in Combos' page and Fruit Cake, where it is about cooking, else parts |
    | Quarks | Quark Score, Quark Points | the challenges tip (How to Play's goes with 34) |
    | Items | Item Reference | the book's title and the To-Do List's empty line (its button says Items) |
    | craft | complete a capstone project | the capstone pick (see 46) |

    *Do it.*

45. (Done 2026-12-20) **A challenge has two names.** The shutter announces "Request: All 4
    Suits (×1.5)"; the window that opens right after is titled "Rainbow"
    (`order_info.gd`: `TITLES` for the shutter, `CHALLENGE_TEXT` for the
    window). *The shutter says the window's name and line, "Rainbow: Play
    cards of all 4 suits."; `TITLES` and `title_of` go.*

46. (Done 2026-12-20) **Intro sentences the UI rules no longer allow.** "Completing Capstone
    Projects will guide your journey through Elementia!" (capstone pick),
    "Pick what you'd like to convert into." and "Elements with 3 or more
    can be converted." (element picker), Collections' two-line empty text,
    History's hidden Intro (never shown), "Spend an Unknown Element to take
    any card from your deck into your hand." (card pick). *Remove the
    capstone, picker and History ones; "None yet" + the "?" for
    Collections (with 35); "Take any card: 1 ?" (its image) for the pick.
    "Choose a Capstone Project" becomes "Choose a Capstone".*

47. (Done 2026-12-20) **A restriction sounds like it always costs.** The challenges tip says
    "Restrictions: ×0.75", and so does the shutter; the order window says it
    right: "Broken: −25% Quarks". *The tip and the shutter say "Broken:
    −25%" too.*

48. (Done 2026-12-20) **"Breakpoint" and other hard words.** Not taught in Quick Rules, and
    not a kid's word: "below the first breakpoint", "Reach a challenge's
    top breakpoint to earn one", Top Shelf's "at a board check (its "?")".
    *"Not enough for the first prize", "Reach a challenge's top prize to
    earn one."* Also "Generate Quarks from your display" -> "Make Quarks";
    "Can't reach the ghost service. Check the internet and try again." ->
    "No internet? Try again."; "No turn-by-turn detail recorded for this
    run." -> "No turns saved for this run."

49. (Done 2026-12-20) **Card-set names mix two kinds of word.** Triplet, Quadruplet,
    Quintuplet, then Hextuple, Septuple, Octuple, Nonuple, Decuple
    (`mat_hand.gd:11`). *Triple, Quadruple, Quintuple, then as now
    (Hextuple stays: the usual word starts with "sex").*

50. (Done 2026-12-20) **Marks and spelling.** "x2 / x3 / x4 points" on 6 badges, "×2"
    everywhere else; "--" as a dash in 4 lines (Collections, Saved Layouts,
    the capstone banner, the mat's "Make room first"); "..." and "…" mixed;
    "Tier I" (order title, Draft) beside "Tier 1"; "Woah!" -> "Whoa!";
    "Increase a card's score by +10 points." -> "A card gains +10 points.";
    toasts with and without a full stop ("No room on the mat" beside "Your
    hand is full."). *One sweep: ×, a full stop or two short sentences for "--",
    "...", "Tier 1", a stop on every full sentence.*

51. (Done 2026-12-20) **Sentences longer than the phone wants.** Quick Rules' capstone card
    (5 lines, two of them saying "biggest" things) -> "These are the
    Capstones {🏆}, the biggest items in the game! They need parts from
    almost every station, and give HUGE bonuses."; the Fruit Cake button
    ("Ones not in your deck are for this challenge only." -> "New ones last
    this challenge."); the reset windows (Settings, Dev Tools). "Pinned
    Items - Tap an item to track it!" -> "Tap to track". *Do it.*

52. (Done 2026-12-20) **A title that wraps to a second line:** "Display Mat Challenges"
    (the challenges tip). *"Challenges".*

Checked and fine: item, element, station, badge, mission and trophy names
have no typos; every button is 1 or 2 words except the choices that need
more; the "×2" on a trophy tile and the "—" in a history row are fine as
they are (a count, and "none").

---

### R8 Motion and transitions (2026-12-20)

Read from the code: every tween, timer and wait in `ui/` (about 170).
Not felt on the phone yet: that is left for the phone check (R13).
Already good, leave: `dip()` on full-screen changes (taps go through),
trays sliding in from their own side, arriving at a station, the press
squish, no endless loops, waits that re-check the run and the node.

53. (Done 2026-12-20) **Some windows pop in, others are a hard cut.** `ParchDialog` windows
    grow in and shrink out; these appear and vanish at once: `card_pop`
    (the item card, the one opened most), `confirm`, `mode_pick`,
    `element_card`, `element_picker`, `suit_spend`, `market_craft`,
    `row_reward`, `lock_in_reward`, `pin_tip`, `capstone_choice`, and
    `order_info`'s opening. Fix: `Juice.pop_in` in each `_ready`; closing
    through `Juice.leave` where nothing listens to `tree_exited` /
    `tree_exiting` (it fires twice there: `row_reward`, `order_info`,
    `card_pop` after a capstone, so those stay a plain close or move to a
    `closed` signal).
54. (Done 2026-12-20) **Trays slide in but are cut away** (`app.gd` `close_panel`). Fix: a
    `Juice.slide_out`, the same way back, taps passing through.
55. (Done 2026-12-20) **Two ways to change screen.** `fade_through_black` (after a Lock In's
    reward, `check_flow.gd:123`; after the capstone pick,
    `capstone_choice.gd:259`) takes 1.04 s and blocks taps; everything else
    dips in 0.3 s and blocks nothing. Fix: use `dip()`, delete the other.
56. (Done 2026-12-20) **Long shows no tap can hurry.** Fix: a tap runs the rest fast
    (skips to the end state, nothing lost):
    - the Lock-In count, 0.22 s a beat, so 20 beats are about 5 s
      (`mat_count.gd`), and the showdown's;
    - the shutter, about 1.7 s, every challenge (`shutter.gd`): a tap
      once it has closed parts it;
    - the dice, about 1.6 s for six (`roll_popup.gd`): a tap on Gather
      before they land does nothing now; it should land them;
    - the galactic reveals (`galactic_reveal.gd`).
57. (Done 2026-12-20) **"Tap to continue" locked for 2 s** in `mat_expand.gd` (after up to
    1.6 s of growing) and `unlock_reveal.gd`. Fix: 0.5 s, enough to stop
    an accidental tap. Also `check_flow.gd` `_check_intro` waits
    `HOLD + CLOSE` though the shutter is gone 0.38 s sooner: dead time.
58. (Done 2026-12-20) **Low motion misses the biggest motion.** Its switch stops the taps'
    springs, but the confetti, the shutter's doors, the craft card's
    flight, `MatCount.bounce`, `HubBar.punch` and `Juice.fly_to` still
    play. Fix: confetti off, the shutter fades, bounces off (one check in
    each helper); short flights stay, they show where a thing went. The
    switch's line: "Less movement on screen".
59. (Done 2026-12-20) **A new motion can freeze the old one halfway.** `Juice._tween` keeps
    one tween per node, whatever it moves. A card pressed while it bounces
    stops at its bounced size (`scale` against `offset_transform_scale`),
    and a row pressed in its first 0.12 s stays half faded. Fix: keep one
    per node and property, so only a real clash stops the old one.
    `HubBar.punch`'s own copy of that code then goes.
60. (Done 2026-12-20) **The same pop, written many times.** "Grow from small with an
    overshoot" is about 15 hand-made tweens with times from 0.22 to 0.5 s.
    Fix: one `Juice.pop(node, delay)` with its time in `juice.tscn`; also
    the "flies into the Inventory" move, which `capstone_choice`,
    `convert_tray`, `unknown_pick` and `craft_flow` each write themselves
    next to `Juice.fly_to`. Only where the look stays the same.
    (The flights were left: each moves in its own way, and one path would change
    their look.)
61. **`dip()` copies the screen back from the graphics chip**
    (`get_image()`), a possible hitch on a phone. Measure in R12 before
    changing anything.

### R9 Images and sound (2026-12-20)

All 390 images measured and seen on contact sheets; every sound's loudness
measured (loudest 50 ms, with its `db`) and every `Sfx.play` listed. Not
listened to: the by-ear pass is the user's (PLAN queue 2). Already good,
leave: one icon per thing, mipmaps on all, badges, challenge medallions,
the painted action icons, the limiter and the sound pool; the "?" square's
black dot is the user's own drawing.

62. **Item pictures are blurry on the full card.** 85 of the 110 items use
    128 px Noto images, but the item card draws them 100-150 wide, about
    280-415 real pixels on a phone, next to sharp 320 px pictures (log
    cabin, furnace). Fix: `fetch_icons.py` takes Noto's 512 px set for the
    items (pre-approved source), saved at 384 px; the interface's small
    ones stay at 128. The galactic reveals draw some emoji that large too.
    The web download grows by about 1-2 MB: weigh it in R12, and shrink
    `life` (900 px) and `ecosystem` (633 px) to 384 in the same go.
63. **Done 2026-12-20** (the user's sheet, `tools/art/menu_icons.py`). **The hub's middle button is in another art style.** Its neighbours
    (bag, stall, clipboard, book) are painted with bold outlines; it shows
    flat Noto emoji: cart, boot, lock, flag, world map, arrow
    (`hub_bar.gd:37`). Map can use the painted `ui:map` today. The others
    need art: prompts below. Until then the Noto ones stay.
64. **Done 2026-12-20** (same sheet: trophy, book, history, flask, sound; the gamepad and rarer ones stay Noto). **The menus' icons too:** trophy, open book, clock, flask, speaker,
    gamepad and so on are Noto beside the painted buttons. Less seen than
    63, so after it. Prompts below.
65. (Done 2026-12-20) **Two hub buttons are too loud.** Market and Items come out about 6 dB
    over the bag, list and map (-14.5 and -16 against -22 to -24), louder
    than a capstone's fanfare (-16.5). Fix: Market -9 -> -16, Items
    -9 -> -15 in `data/sounds.json`.
66. (Done 2026-12-20) **Big moments with no sound:** the challenge's curtain, the mat
    growing (`mat_expand`), a Market row complete (`row_reward`), the end
    screen, a map station appearing. Fix with sounds there already:
    `travel` as the doors shut, `chime` for the mat and the row, `fanfare`
    for a finished run or a trophy, `pop_in` for the station. The
    windows of finding 53 get `pop_in` / `pop_out` as they get their motion.
67. (Done 2026-12-20) **A miss sounds like a win.** The reward window chimes the same for
    "No bonus dice this time" and "No medal this time". Fix: `pop_in`
    there, `chime` only when something was won.
68. (Done 2026-12-20) **Files nothing uses, still in the download** (`all_resources`):
    `map_tablet.webp`, `ui/cards_deck.png`, `v2/card_draw.png`,
    `v2/card_collections.png`, the 4 in `assets/suits/` (copies of
    `icons/suit_*`), the 4 emoji `icons.json` replaces that no other code
    loads by path, 5 emoji no code names, and about 10 mouse poses. Each is
    checked by name before it goes; the mouse poses are kept in
    `archive/`, they are hand-made.

**Prompts for 63 and 64** (one image each; paste the style, then a line):

> Mobile game icon, hand-painted cartoon style with a thick dark brown
> outline, warm saturated colours, soft shading and one highlight at the
> upper left, like a cosy fantasy inventory icon. One object, centred,
> filling 85% of a square 1024x1024 image, transparent background, no
> text, no letters, no frame, no shadow on the ground.

- Shop / Start: a wooden shopping cart with a few glowing potion bottles.
- Travel: a brown leather hiking boot stepping forward, red laces.
- Lock In: a closed golden padlock with a small star on it.
- End: a black and white checkered flag on a wooden pole (or reuse
  `v2/card_pass.png`, which is that flag already).
- Close: a thick wooden arrow pointing left.
- Trophies: a golden trophy cup with two handles and a star.
- Collections: an open book with a gold star on its page.
- History: a round brass clock with an arrow curling around it.
- Combo Lab: a glass flask of bubbling teal liquid.
- Sound: a small golden horn with two sound waves.

### R10 Game flow, mode by mode (2026-12-20)

Read: the app, every flow, the title, the mode pick, missions, Settings and
the end screen. Driven by script, not by hand: `tests/manual/flow_audit.tscn`
(new: quit and come back at a step, leave at an awkward moment, the Combo
Lab's exits) and `restart_audit.tscn`, in Classic, Hard, Zen, Draft & Craft
and Missions, at sampled steps early in a run. Quitting lost no items or turns, and no old
window followed the player into a new game. Not driven: Ghost Race, the end
of a full run, Quick Rules and the hints (their play tests pass), and the
phone (not connected).

69. (Done 2026-12-20) **The game goes on behind the title and Settings.** Leaving in the
    second after a count or a card, the next thing opens on top of the title
    or Settings: seen with the reward window, the board and the prize cards.
    A Draft & Craft run closed on a finished hand also starts its count over
    the title at the next launch. Fix once for all: the run is paused while
    the title or Settings is up (timers too: `create_timer` runs through a
    pause unless told not to), and a loaded run picks up when the title
    closes, not at launch.
70. (Done 2026-12-20) **Quitting during Draft & Craft's opening gift** and tapping Continue
    starts the first challenge with the gathering window still up. Cause:
    `WelcomeScreen._continue()` calls `_draft_home()` in phase "ready" while
    `_draft_resume()` is already giving the gift. Fix: one way back in
    (`_draft_resume`), used by both.
71. (Done 2026-12-20) **The Combo Lab's exit leaves the title for the map.** With no run, that
    is an empty game: no capstone, all 8 stations open, and the middle button
    does nothing. Fix: opened from the title, it goes back to the title.
72. (Done 2026-12-20) **Closing the mode pick loses the run.** New Game ends the run before a
    mode is chosen, so the X there comes back to a title that says Play. Fix:
    the run ends when a mode is picked; the X changes nothing.
73. (Done 2026-12-20) **Continue in a Classic challenge shows the map.** The cards and mat are
    kept, but nothing says a challenge is waiting: the player must pick a
    station and Travel again. Draft & Craft goes straight back to its hand.
    Fix: Classic too (keep `travelPromptFor` in the save; old saves without it
    as now).
74. (Done 2026-12-20) **Two warnings for one thing.** New Game says "Your current save will be
    erased", Reset "Your inventory and visits will be cleared"; the run in
    fact goes to History. Fix: both "Start a new run? This one goes to
    History." (A mission isn't kept there: "Leave this mission?")
75. (Done 2026-12-20) **`_draft_next()` stops waiting after 20 seconds**, so a window being read
    that long can get the next one on top (read in the code, not seen). Fix
    with 69: no limit while a window is really open.
76. (Done 2026-12-20) **The other modes stay hidden until a whole Classic game (24 turns) is
    finished.** Until then New Game never mentions Missions, Zen or Draft &
    Craft. The user, 2026-12-20: open them after the first 2 challenges (turn 6),
    with a window that says so (`ModesOpen`).

### R11 Balance (2026-12-20)

From the user's 4 shared Quick runs and 3 ghosts, and `tests/sims/you_sim.gd`: a
Quick Draft bot with their habits (Tier IV and galactic packs always taken, 17 of 17;
the hardest of 3 stations 55% of the time; the 2-3 weakest cards sold after a station;
the capstone's button when it can be paid; a 13-16 card deck). 48 runs a variant.
It finishes in 17 challenges (middle run; 12-27), the user in 12-22, so its lengths
and shape can be compared; not its exact scores. Their recent Ecosystem game never
arrived (the old share text): to read when it's shared by its code.

| Variant | Challenges | 1 in 10 longer than | Stations won (1st after the opening ... last) |
|---|---|---|---|
| 7 stops, 60,000 (now) | 17 | 27 | 54, 46, 52, 90, 90, 96% |
| 6 stops, 50,000 (1,000 / 3,500 / 8,000 / 15,000 / 28,000) | 15 | 24 | 50, 62, 60, 88, 90% |
| 7 stops, the display full a station later (before) | 18 | 32 | 52% ... |

77. **Quick is longer than it was meant to be** (10-12 turns): 17. Six stops to 50,000
    takes 2 off, and the 2nd and 3rd stations get fairer. On the user's own runs it
    ends 1 challenge sooner. Recommended; the user decides.
**The user's Ecosystem game (872XWD, `playtests/2026-12-20_ecosystem.txt`; before the new
passive and the earlier display):** 22 challenges, 63,564. 225-1,245 a challenge until the 9th;
8 cards from the 11th, 6,138 at the 16th. Stations: won, lost (144 v 2,115), lost (1,575 v
1,890), lost (1,862 v 2,426), won, won. So the middle stations are the wall in a real game too,
and it felt fair: leave them (79). Its capstone's button was never pressed.

78. **Ecosystem and Homestead take twice as long** as Maglev Train and Robot (27 against
    12-14). Ecosystem's new passive is in these numbers. Its own game was as long (22); look again
    after a game with both changes.
79. **The 2nd and 3rd stations are the wall, the last ones are easy:** the score to beat
    goes 257 -> 930 in 4 challenges (under half won), then stays near 2,700 while the
    player scores 4,500-7,000 (9 in 10 won). The user felt fair fights all through in
    the game that didn't arrive: compare it first.
80. The display full a station earlier: the usual score at the 10th challenge is 3,580
    (was 1,751), and the longest runs are shorter (27, was 32). Done.
81. **A Mirror couldn't be sold** to a beaten station (its name isn't in the item table).
    Fixed (`DraftPay.sellable`).

### R12 Speed and the web build (2026-12-24)

Measured on the live site and an instrumented copy of it, in a Chrome of its
own at a phone's size (1072x2321 real pixels) on the user's laptop (about a
mid-range phone's speed); no phone was connected. **Good, leave:** 60 frames
a second through a scripted tour (map, Inventory, Market, To-Do, Items and
its scroll, a station, a card, Draft & Craft's choices and board); the slowest
single frame is a screen's first opening, 125-185 ms; memory about 175 MB
for the engine and 205 MB of pictures; `perf` within its budgets when it
runs alone.

A first visit downloads 19.6 MB (engine 10.3, game 9.3), then stands still
about 9 s before the title on a Windows PC, 3 s on the next visit. Of the
9: about 5 the engine's 3D shaders (83), 1.3 reading all our scripts (every
script names another, so they load together: only fewer or less tied scripts
would help; left), 0.5 building the app and the title, the rest the engine.

61. (Closed: measured, left) `dip()`'s copy takes 14-20 ms where opening the
    same screen takes 85-185. A phone may differ; only then look again.
62. (Done 2026-12-24) Item pictures 128 -> 256 px (`fetch_icons.py`, pinned
    to Noto v2.047: the newest one has redrawn 5 of ours); the five
    oversized drawings down to 384. 256, not 384: every picture stays in
    memory, 384 would add about 65 MB there, 256 adds about 25. Download +0.7 MB.
82. (Done 2026-12-24) **Every update downloaded the engine again.** All files
    were renamed at each publish. Now the engine's are named by their
    content (`web.py stamp()`): an update is about 10 MB, was 20.
83. **Half of a first visit's wait on a Windows PC is 3D the game never
    uses.** Two of the engine's 3D shaders take 2.6 s each to prepare in
    Windows browsers (remembered after that; phones prepare them another way,
    not measured). Only an engine built without 3D avoids it (and is a few MB
    smaller): a compiler to download, about an hour of building, again at each
    Godot update. *Recommend:* not now; before a wider release.
84. (Done 2026-12-24) **The loading screen was Godot's robot.** Now the
    game's logo on dark wood, where the title screen has it, and a gold bar
    (`assets/app_icon/loading.png`, `boot_splash` in project.godot, the
    bar's colour in the Web preset's head_include).
85. (Done 2026-12-24) The launch copied and dimmed a screen with nothing on it.

## For CLAUDE.md (collected as we go, written up in R13)

The user, 2026-12-20: CLAUDE.md gets the project's own best practices after
this review. Add a line here when a pass or a fix teaches one; R13 turns the
list into short rules in CLAUDE.md and explains them in README.md. One that
would prevent mistakes in work still ahead goes into CLAUDE.md at once.

- **Speed is measured in a browser, not guessed:** the website in a separate
  Chrome at a phone's size; `perf` alone, nothing else running (R12).
- **A picture is kept in memory once shown:** size it for its largest use on
  a phone (design width x 2-3), no more; 256 px for items (62).
- **`web.py` names the engine's files by content, the game's by date** (82).
- **Pause, don't guard.** A menu over a run uses `App.hold_run(menu)`; no
  flow checks for itself whether a window is up (69).
- **Waits are pausable:** `create_timer(x, false)`, and after every `await`
  check that the node and the run are still the same ones (23, 69).
- **A run ends only when the next one starts,** never on the way to a menu (72).
- **Whatever is half done must survive a relaunch:** save it in `Game.state`
  when it begins, erase it when it ends (70, 73).
- **`Game.state` is saved, `Game.ctx` isn't;** a new key goes in game.gd's list (11).
- **Rules know no nodes** (`core/`, `game/`); tables in `game_data.json`,
  numbers in text read from the table (12, 31).
- **A scene holds what is fixed, its script what changes** (18). Nothing
  reaches into another script's `_private` names (5, 16).
- **`components/` = small and reusable, `windows/` by where they open** (20).
- **Tests are gates, tools or sims, each in its own folder** (24); a new flow
  gets a play-test section, and each section runs alone.
- **Run independent test parts at the same time,** each with its own
  `APPDATA`; the `tutorial` section and `perf` alone (their timing slips).
- **Motion goes through `Juice`:** a window opens with `Juice.window_in` and
  closes with `window_out` (sound and all), a tray `slide_in` / `slide_out`, a
  thing growing on `Juice.pop`, a full-screen change `app.dip()`. What is
  leaving fires `tree_exited` twice: connect with `CONNECT_ONE_SHOT` (53-55, 60).
- **A show over about a second takes `Hurry.on(show)`** so a tap speeds it up,
  and big motion checks `Juice.calm()` (56, 58).
- **Before deleting an asset, look for names built in code** (`"map_%s.webp"`),
  not just its own name, and run the checks: they fail on a missing file (68).
- **A finding of a check may be older than the change:** run the same check on
  the last commit (a git worktree) before chasing it.
- **A comment says why, in the present;** no history, no mention of the old
  HTML game (10, 13).
- **One word per thing, and Quick Rules' word wins** (44): turn, challenge,
  suit, parts, Quarks, craft.
- **Motion goes through `Juice`** (it knows Low motion); sounds have their
  level in `data/sounds.json` (58-60, 65).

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
