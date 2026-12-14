# Elementia in Godot: the plan

**Every session starts here:** `git status` (the user may have edited scenes
in the editor), then "Where we are" and the queue. Player-facing changes go in
`CHANGELOG.md` (the record the user keeps); the step-by-step history of the
port lives in git (this file before commit "PLAN.md trimmed", 2026-11-27).

## Where we are

The game is complete and playable (Classic Mode), published to the user's
Android phone and the website after every batch. Now: polish, sound, and new
mechanics. The 2026-11-27 whole-game review is in `REVIEW.md`.

## Work queue

One step at a time, in this order unless the user says otherwise.

**First: the 2026-12-03 batch** (the user's ideas; the sub-plans for C to G are
in `MECHANICS.md`, "The 2026-12-03 batch"). Go given for A to F (the user,
2026-12-03); G and H come last, after more talk.

A. **Quick fixes**
   - Bug: "?" paid again for every owned Market square after a reload
     (`Market.check_lines`: `marketSquaresPaid` loads as floats, so `has(i)`
     misses; compare as ints, like `bingoLinesCompleted`). A rules test.
   - Clock: Battery + Glass + Wire (was Tools). Clock added to Banana Bread,
     Apple Pie, Fruit Cake, Eclair, Pretzel (not Fish Cakes); their points up
     a little.
   - Plastic: tier 1, 9 points.
   - Sunflower and Telescope cards: back to their Noto art; the new icons stay
     as station icons.
   - Station shops: the tracked-item mark uses the "tracked item" magnifier icon.
   - Marketplace: only tier 2 and 3 items; no tier 1 (the capstone's own row
     lets them in now), no capstones (the list below stays: Quick Rules teaches from it).
   - The mat's Elements tab: squares as in the Convert tray, no names below.
   - Inventory: Hard Mode shields centred on the card, same height.
   - A collection first completed by a play: its "unlocked" window opens right
     after the play; other windows, and the final count, wait for it.
B. **Display Mat layout**
   - The Challenge icon takes the Quark icon's place beside the meter.
   - Combo icons always on one row, using the space Settings left at the right.
     The reward window's row copies the mat's (2 rows if the mat had 2).
   - Capstone icons slightly larger (8 touch across the mat's top edge), behind
     the mat with their lower quarter hidden.
   - The deck view at a challenge: a tapped card shows in the same compact row.
C. **Two capstones** on the mat at most (no combining yet).
D. **Hard Mode and the Item Reference.**
E. **Zen Mode.**
F. **Draft & Craft: first version built** (2026-12-03; A to E done too). The design is in MECHANICS.md, "F. Draft & Craft". Next: the user plays it; then G.
G. **Missions: first version built** (2026-12-03; MECHANICS.md "Missions"). Next: ghosts.
H. Last, to talk through first: **Mega Projects** and **Adventure Mode**.
I. Done 2026-12-05: **Draft & Craft, second version** (go given 2026-12-04; decisions: MECHANICS.md "F2";
   the plan reviewed 2026-12-04 and reworked from it). Every step is one commit that
   leaves the game playable: `check.py fast` plus `--only draft` of ui_play, its rules
   tests, and a sim where the numbers move. Every new rule is a no-op when its key is
   missing, so Classic, Hard, Zen and Missions don't move (the rules lock proves it).
   1. **Mission Control** (Classic too, its own commit): Space Station's text in the
      data, `Mat.score`'s sigs (Orbit and `Mat.destination` gone), tests/sim.gd's
      Orbit play, the Missions "degree" mission; goldens re-recorded, said why.
   2. **Shared fixes first.** `Hand._after` scores with the whole state
      (`s.merged({"mat": mat})`: upgrades and picked capstones were dropped, a bug
      now). The checks' end in one helper (game.gd `_finish_lock_in` 418-427:
      `ecoStreak`, `lastCheckedMat`, `lastTopStation`) also run by
      `finish_draft_check`, so Ecosystem grows in Draft & Craft.
   3. **Badge art.** Cut the user's sheet (transparent; row 1 the 8 frames, rows 2-9
      6 icons per station, the prompts' order) into `assets/badges/<id>.png`, as
      `tools/sheet_icons.py` does. `BADGES` in game_data.json (id, station, name,
      text). A Badge scene: frame + icon.
   4. **Cards read through one place.** `Mat.card()` adds a per-card points number
      (`bonus`: Pulsar, Fertilizer) and gained suit icons (`gains`); its callers
      that read Catalog directly switch: Hand `deal`, `suit_card`, `suit_cards`,
      `draws_left`; `Mat.on_mat`'s capstones; `Orders.draw`'s owned cards;
      ItemCard and CardPop's copied `points*(1+level)`. Marks that aren't card
      numbers (Quasar, Crystal, Meteorite) live in `Mat.score` / after a challenge.
      Galactic effects never touch capstones. Cards show their marks.
   5. **Saves: SAVE_VERSION 2** in `Progress.upgrade` (one step, no scattered
      fallbacks): an open shop cleared in any phase ("shop", or "cards" from a
      shop pack) to "ready"; "stations" outside a station challenge to "ready";
      "start" with station names gets 3 capstones; capstones already in
      `items` count as built; saved rival scores kept; no record of the
      starting cards: the first 6 items.
   6. **Shops out, the new loop in** (one commit, every caller): `_open_shop`,
      `roll`, `sell`, `buy`, `price`, `stocked`, `got`, `missing`, `leave`,
      `can_sell`, `pays` and their callers: app.gd, draft_flow, ui/screens/draft.gd
      (`pack_sale`), station.gd's draft branches, shop_row, card_pop
      (`_draft_shop`), suit_spend, card_sell (gone), perf, shot_states (draft
      shop, sell, roll, bench, pay states), ui_play `_draft`, rules_test, draft_sim.
      A beaten station gives "cards" from its display through `_after_cards`
      (badges come in step 9). Pack and display cards paid by suit icons (tier 1
      free) in SuitSpend; Skip pays 1 element. Silver and gold in packs.
   7. **Capstones.** Start: 1 of 3 (phase "caps" on MatChoice); its station's
      starting packs. `draft.caps` holds the unbuilt ones (the Capstones tab);
      `Draft.build` pays 3 elements in SuitSpend. A capstone found later (in
      the choice, 2 of 3 places; on displays from challenge 9) is taken free
      into `draft.caps`; `can_take` checks it.
   8. **Stations.** Each station's order is set when it's chosen
      (`rival.order`) and `start_check_order` uses it, never `Orders.draw`'s
      owned-cards filter. Requests at 3 and 6 use the kinds there are (`suitSet`
      p, `commonThread`, `rainbow`, `fullRecipe`). Rules at 9 and 12: new
      `KINDS` with a level that's never drawn, `mult_for` 1.0 for them; the
      scoring ones in `Mat.score`; Cave-In in `Mat.layout` (so `fits`, `pack`
      and their callers); Oven Timer a play count in `Hand.play`. One
      `Draft.rival_score(s, cards, order)` for `_display` and display_mat.gd:309.
      "?" (`Game.reroll_order`) refuses station orders.
   9. **Badges, the score ones** (`core/badges.gd` by id, a rules test each),
      and the badge choice after a station (MatChoice phase "badges").
      Shooting Star's card picked when the hand is dealt; Savings Bank counts
      the elements held when the hand is dealt; Secret Recipe in `is_complete`
      (its callers: score, together, fullRecipe, mat_hand, `_note_mat_feats`).
   10. **Badges, the hand ones.** The hand's limits stored in the dealt hand
      (`h.most`, `h.start`) in place of the static `Hand.most()`/`start()` (its
      callers: display_mat, sim, rules_test); High Tide, Low Tide, Message in a
      Bottle, Dig Deeper, Wishing Star, Telescope, Second Helping, Hibernation
      (a hook in `Hand.deal`), Corner Lot (Metropolis's extra column, its top
      slot only), Wormhole's replacement; their buttons at a challenge.
   11. **Badges, the run ones**: Ore Cart, Fertilizer (the lowest-point card
      played), Seed Tray, Star Chart (packs' cards drawn when offered), Sprout,
      Deep Roots, Fresh from the Oven, Tree Rings.
   12. **One-time bonuses** (they need badges, displays and CardPick): all 8.
   13. **Packs.** Tier IV (the top-point tier 3 cards, `item_open` left out) and
      its odds; galactic packs (1 of 2 effects; CardPick for the ones that pick
      cards).
   14. **Tuning.** draft_sim plays it all (builds, badges, galactic packs);
      DRAFT_TIERS retuned: the first breakpoint generous, 2 and up hard at 1-3.
   15. **Finish.** Screens for the new states, a godot-code-review, CHANGELOG,
      this log; `check.py full`; phone and website.
J. Done 2026-12-12: **Draft & Craft: suit elements** (MECHANICS.md "F3"). Not yet: the user's
   play-test of Convert's easier rate (any 3 of a suit; draft_sim never converts).
K. Done 2026-12-12: **Draft & Craft: reward nodes on the board, one reward window, selling after a station** (MECHANICS.md "F4").
   To watch: runs may be easier now (nodes, selling); `DRAFT_TIERS` unchanged until the user has played it.
L. Done 2026-12-12: **Draft & Craft: tier 1 cards cost 1 element of their suit** (MECHANICS.md "F5"). Taken back the same day (M): cards were far too hard to play.
M. Done 2026-12-12: **Draft & Craft: choose the station to gather from, the next station on the board, tier 1 free again**
   (MECHANICS.md "F6"). Next: the user plays it; then tune `DRAFT_STATION_SUITS` (which suits run short) and, if runs
   are too easy, `DRAFT_TIERS`.
N. Done 2026-12-13: **Draft & Craft: every reward before the map** (MECHANICS.md "F7"); the choices fly in from the
   right, a lone station icon 1.5x (`StationPick.LONE`), its pop redone. The user to judge the pop.
O. Done 2026-12-13: **Map and Settings buttons** (the user's pick, A). Settings' gear is in the same spot on every screen,
   the top right corner (`StationScreen.gear_button`), the Quark Meter ending left of it. Draft & Craft's bottom row is
   always Map, Discard, center, Draw, Items; between challenges Inventory is in Discard's place and Draw greyed.
   In the other modes' challenges the To-Do List is greyed where Settings was.
P. Done 2026-12-13: **Draft & Craft: gathering actions** (MECHANICS.md "F8"): "Choose an Activity!", 2 per station, the user's art.

Q. **Draft & Craft: a tighter run** (MECHANICS.md "F9", from the user's 2 runs, 2026-12-14). **The user's go: 2026-12-14. Steps 1-6 built (Release A, 2026-12-14). Next: the user plays it, then step 7.**
   Steps: 1 the mat expansion reveal, 2 cards by the run's stage (challenges 1-5, 6-12, 13 on), 3 the budget (fewer dice, the dice shown first, badges cost 2, Reroll, no pay for
   skipping), 4 map finds instead of packs, 5 station rules from challenge 6, a window to confirm the station, 6 Release A and a play-test by the user,
   7 Galactic Events (Release B).

1. Done 2026-11-27: **review fixes** (REVIEW.md 1-8).
1b. Done 2026-11-27: **Quick Rules** (Decisions 2026-11-27), all three parts.
2. Done 2026-12-10 (first pass): **sound effects** (no music: the user brings their own later). Built: tools/make_sounds.py synthesises 21 WAVs into assets/sounds/ (Kenney's site refuses scripted and in-pane downloads, so none of theirs); data/sounds.json; the Sfx autoload (ui/audio/sfx.gd: 8 players on an SFX bus, HardLimiter on Master, cooldowns, ±pitch, Sfx.STEPS pentatonic for the count); Sound switch in Game Rules (prefs.sound). Hooked: taps (Juice._on_gui), windows (ParchDialog), the hand (deal/pick/play/discard), the count (note per points beat up the scale, mult bell, total), Gather plinks (RollPopup), packs (tear, deal, coin on land/take), capstone activate (stamp), rewards (chime; a station beaten: fanfare). Remade 2026-12-12, with crafting, dice and travel (log). Not yet: a by-ear pass on the phone.
   Was: Kenney CC0
   packs (download approved, 2026-11-27): Interface, Casino (cards, chips),
   Impact. One `Sfx` autoload with a voice pool, `data/sounds.json`, SFX/UI
   buses with a limiter, a Sound switch in Settings. Plan in REVIEW.md.
   Skill: audio-system.
   **Style (the user, 2026-12-10: Stardew Valley, Balatro, The Bazaar),**
   minimal and quality, ~20 sounds, each 2-3 takes:
   - *Stardew*: soft, warm, wooden and organic; short plucks and pops, never
     harsh. Taps, menus, Gather, elements landing (a soft "plink" each, rising).
   - *Balatro*: the count is music. Each card scored a click, its points a
     note one step up a scale (C D E F G...), the multiplier a brighter ring
     that climbs in pitch and speed; the total a satisfying whoosh-thunk. Paper
     card sounds: deal (flick), pick (slide up), play (slap onto felt), discard (swish).
   - *The Bazaar*: weight on rewards and shops: a pack tearing open, cards
     fanning (riffle), a coin/chime for Take, a heavier "stamp" for a capstone
     activated, a fanfare sting (2 s) for a station beaten or a medal.
   - Sources: Kenney Interface / Casino / Impact (CC0, approved) for the paper,
     click and chip sounds; the musical count tones generated in Godot (a
     short sine/marimba sample pitched by `pitch_scale` per step), so they
     always fit the scale. Anything else: ask before downloading.
   - Order: the hub button and taps; the hand (deal, pick, play, discard); the
     count (the rising notes); packs and rewards; the rest. Sound switch first.
3. Done 2026-12-04: **the big files split by job** (the parts are nodes in their scenes).
4. Done 2026-12-04: **theme.tres** (text styles). Panels' styles are still in their scenes and `Tok.box`.
5. Done 2026-12-04: **windows in folders** (`ui/windows/*`).
6. **New mechanics (draft ideas: MECHANICS.md), designed first with godot-grill:** Catalysts (a choice
   of 2-4 passive rule-benders, awarded at points in the run), Stakes
   (difficulty the player picks at the start, like Balatro's), Mission mode
   (a set of items to craft, post-capstone ones included), Station events
   (mid-run effects, good or bad, often a choice). The user, 2026-11-27:
   choosing between 2-4 options is the heart of it.
7. Fixed motions to AnimationPlayer, a loading screen, a colour-blind check
   of the suit colours, profiling on the phone.
8. Release (M9): store builds, app identity.

## Ground rules

- **Godot is the game.** `game/` (the HTML prototype), `print/` and
  `archive/` are frozen history.
- **Content and tables stay in one place:** `data/game_data.json`. Tables
  built from them are computed (`Data.derive()`), never stored or copied
  into GDScript. A new item emoji: `python godot/tools/fetch_icons.py`.
- **The rules lock.** `tests/goldens` (in git) hold recorded rule steps;
  `tests/parity.gd` replays them. A rule change on purpose makes it fail:
  re-record with `parity.tscn -- --accept`, and the commit says why.
- **Rules never touch the screen.** `core/` and `game/` have no nodes, no
  drawing, no timers. Screens call actions and redraw on `state_changed`.
- **Saves:** a rule or data change must still load older saves
  (`Progress.upgrade()`, `saveVersion`).
- **Performance:** `check.py full` runs the redraw budget (`tests/perf.gd`).
  Scenes are instanced through `Tok.make()` (a scene nobody holds is re-read
  from disk by every `load()`).
- **One commit per logical change, on `master`.**

## Working with the user (standing rules)

- Each step ends with `check.py full` (or `release` when every screen or the
  hub changed), a commit, then `python godot/tools/phone.py` (skipped if no
  phone) and `python godot/tools/web.py "What changed"`, without asking; then
  the user compacts.
- A step building a new system loads its godot-prompter skill and reports
  the pattern picked (and the one rejected) before code; reviews use
  godot-code-review and ponytail-review/audit; open design questions go
  through godot-grill.
- Ask before any download (file, source, size). Noto emoji are pre-approved
  (`tools/fetch_icons.py`); the Kenney CC0 sound packs too (2026-11-27).
- Never push `master` to the site repo's `main`. The keystore and its
  password stay outside the repo. No personal info in external requests.
- Don't change CLAUDE.md. No parallel agent fan-outs.

## Setup facts (for future sessions)

- Godot: `C:\Users\benan\Downloads\Godot_v4.7.2-stable_win64.exe\` (a folder).
  Use `Godot_v4.7.2-stable_win64_console.exe` from scripts: it prints output
  and returns an exit code. Move it somewhere permanent? See "Open questions".
- Standard (GDScript) build, not .NET: .NET can't export to the web.
- Renderer: **Compatibility** (OpenGL / WebGL 2). It's the one that works for
  the web export and the widest range of phones. The probe ran on the PC's
  AMD Vega 8.
- Screenshots need a normal (not `--headless`) run: headless has no
  renderer. A window flashes for about 2 seconds.
- Export templates 4.7.2 are installed (web, Android, iOS).
- **Phone builds (Android, sideloaded; set up 2026-11-21):** everything lives
  outside the repo in `C:\Users\benan\Android\`: `jdk17` (OpenJDK 17),
  `sdk` (cmdline-tools, platform-tools, build-tools 35.0.1, android-35; no
  NDK/CMake, those are only for Gradle builds), the release key
  `elementia-release.keystore` (alias `elementia`) and its password in
  `elementia-keystore-password.txt`. **Losing the key means the phone app
  can't be updated** (reinstall, save lost): the user keeps a backup.
  Godot's editor settings point at the JDK and SDK (and
  `shutdown_adb_on_exit = false`, else each export drops the Wi-Fi phone). Preset "Android":
  arm64 only, app ID `io.github.benandrews18.elementia`, no Gradle.
  `python godot/tools/phone.py` builds the signed APK and installs it (`-r`
  keeps the save) on every phone adb sees; Wi-Fi pairing is once per phone
  (Settings > Developer options > Wireless debugging > Pair with code, then
  `adb pair IP:PORT CODE` and `adb connect IP:PORT`). Away from home: the
  APK goes to the user's Google Drive and they tap Install.
- **Web build (testers, iPhones):** preset "Web", no threads (GitHub Pages
  can't send the headers threads need); it is the website's root
  (benandrews18.github.io/elementia/; the HTML game it replaced is frozen).
  `python godot/tools/web.py "What changed"` checks, exports, copies over
  ../elementia-site and pushes main, then master to `source` (ask first).
- **Exports keep scenes as text** (`editor/export/convert_text_resources_to_binary=false`):
  Godot 4.7.2's binary conversion dropped overrides on instanced children
  (the welcome Play pill's hidden "OK" showed through, web and phone).
- **Always pass `--quit-after <frames>`** to test runs: a script error
  doesn't quit Godot, it just sits there forever. A run cut off there exits
  0 with no pass line, so never trust an exit code or a grep: run checks
  through `tools/check.py`, which needs the pass line too.
- **Which check when** (decided 2026-11-20; screens changed 2026-11-23,
  the user: the screen check cost ~100s every time):
  - after each change: `python godot/tools/check.py fast`, plus
    `--only <section>` when a play-test section covers what changed (`run`,
    `final_score`, `market`, `todo`, `cards`, `pins`, `tips`, `tutorial`...).
  - screens only when a look changed, and only that part's states:
    `--screens station,bench` (states whose names start with those; bare
    `--screens`: all). The screenshot window opens off-screen.
  - at the end of each step: `check.py full` (the whole play test).
  - no balance simulations (`draft_sim`, `sim.py`, `missions_sim`) unless the
    user asks for one (the user, 2026-12-12): most changes don't need them, and
    the bots aren't typical players. Not a step in a plan either. Think a
    change will move the balance a lot? Say so in the report instead.
  - before a release (a publish of a big batch, a milestone): `check.py
    release` (full and every screen).
  - an intended visual change: look at `build/after/diff_<state>.png`, then
    `check.py accept` (takes only the states the last run shot). The screen
    states are `tests/shot_states.gd`.
- Tests run as scenes (`res://tests/x.tscn`), not `-s` scripts, so the
  autoloads (Data, Rng, Game) are there.
- After adding a new `class_name` script, run the import once
  (`G --headless --path godot --import`): class names only register then.
- GDScript can't infer a type from untyped values (`var x := dict.key ...`
  is a parse error): write `var x: bool = ...`.

## Commands

G = `C:/Users/benan/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe`

| What | Command (from the repo root) |
|---|---|
| Import assets (after new art) | `G --headless --path godot --import` |
| Every check, with a clear PASS/FAIL | `python godot/tools/check.py fast [--only market]` / `full` (+ redraw budget) / `release` / `accept` |
| Rules lock | `G --headless --path godot --quit-after 600 res://tests/parity.tscn [-- --accept]` (accept: after an intended rule change) |
| Icons for new item emoji | `python godot/tools/fetch_icons.py` |
| Rule tests (button-only rules) | `G --headless --path godot --quit-after 600 res://tests/rules_test.tscn` |
| The play test (or one section) | `G --headless --path godot --quit-after 20000 res://tests/ui_play.tscn [-- --only market]` |
| Phone build (+ install) | `python godot/tools/phone.py [build]` |
| Web build (+ publish: ask first) | `python godot/tools/web.py build \| "What changed"` |
| Screenshot | `G --path godot --quit-after 300 res://tests/shot.tscn -- --screen <res path> --out <png> [--save <json>] [--scale 2]` |
| Icon sheet | `--screen res://tests/icon_sheet.gd` |
| Before/after screens | `python godot/tools/shot_diff.py shoot godot/build/after [state ...]` (one Godot run) then `... diff godot/build/before godot/build/after` |


## Architecture

```
godot/
  data/game_data.json   the rules' data (DATA, tables)
  core/                 rules: plain GDScript, no nodes
  game/                 autoloads: Game (the run, actions, signals),
                        Progress (prefs, trophies, history, saving), Rng, Dev
  ui/
    app.tscn            the root: screens, panels, the hub; its flows are nodes on it
    flow/               those flows: run, craft, market, check, draft, lab
    theme/              Tok (styles, labels, icons, the scene cache), Juice
                        (press feedback, motions), tokens.tres,
                        theme.tres (text styles), fonts, shaders
    components/         ItemCard, ShopRow, HubBar, RefTree ...
    pieces/             small scenes (chips, pills, rows)
    screens/            map, station, display_mat (its parts: mat/), items_screen, draft, welcome
    windows/            windows, trays, pop-ups, by where they show (menu, station, market, mat, draft, todo, shared)
    tutorial/           the scripted first run, hints, Professor Mouse
  assets/               icons, backdrops, banners, frames, fonts
  tests/                parity, rule tests, play test, perf, screenshots, sim
  tools/                check, phone, web, shot_diff, sim, fetch_icons
```

- **A screen:** `Game` holds `state` (a Dictionary, saved as JSON). A screen
  calls `Game.craft(item)`; Game runs the rule in `core/`, saves (at the
  frame's end) and emits `state_changed`; open screens rebuild. A screen
  under an opaque panel (the Display Mat, the Codex) is hidden and rebuilds
  when it shows again (`stale`).
- **Screen size:** 390x844, stretch `canvas_items`, aspect `expand`; the App
  sits inside the safe area (`App.local_rect()` for global rects).
  Wider than a phone (an iPad): `Tok.wide()`, and `Tok.up(k)` for a size k times
  as big there. A phone's screens must not change with it: compare before and
  after with `shot_diff.py`, and look at `--size=820x1180`.
- **Randomness:** rules use the `Rng` autoload only; visual randomness uses
  Godot's own.
- **Editing in the editor:** `EDITING.md`.

## Decisions

Recorded so they aren't re-argued. Add new ones with the date.

- 2026-11-27 (the user, Quick Rules grill): **a second tutorial, Quick
  Rules**, to compare with the guided one. The Play menu gets **Back** (to
  the title screen) and **How to Play** (Guided Tutorial or Quick Rules).
  Quick Rules builds the game up one part at a time on real screens (bare
  map, stations, hub buttons, Market, a capstone card, a challenge, a
  station visit, the map, convert, the clock) with Next; key moments also
  take the real tap (roll, gather, craft, travel, convert), sparingly.
  - **Delivered in three parts**, each published: (1) menu, map, hub,
    Market, capstone card; (2) the challenge; (3) station, map, Ocean,
    convert, clock.
  - **A demo, never saved**: a throwaway run like the Combo Lab; the real
    save is untouched.
  - **Text in a parchment card, no Professor Mouse**; it moves to keep
    clear of what it shows.
  - ~~The first New Game asks Guided Tutorial / Quick Rules / just play~~
    (replaced 2026-11-27, the user: **the first New Game plays Quick Rules**,
    no choice; the Guided Tutorial is out of the menus for now).
    Quick Rules there goes **straight into the new game** at its
    end; replays (How to Play) end **back at the Play menu**.
  - **✕ to leave, asking first.**
  - The 16-element rows: **by suit, then atomic number** (H C N O · P S K
    Ca / Mg Al Si Ti · Fe Ni Cu Ag).
  - Built (our choice): a QuickRules node with its steps as resources on
    its scene (editable in the Inspector, like the Tutorial's); each step
    stages the screen itself (hide/slide hub buttons, open a tray, play a
    card) and only Next, ✕ and the step's own target take taps. Rejected:
    reusing Tutorial/TutorialStep (its steps wait on the player's real
    progress and resume from a save; Quick Rules drives the game itself
    and is never saved); and still pictures of screens (they'd drift from
    the game).

- 2026-11-26 (the user, step 22 grill): **tracking as quests.** Long
  questline games keep one objective on screen, chapters with counts,
  progress worked out from what's owned (side trips never break it). The
  To-Do List keeps the component tree as a quest path: the capstone (or
  any pinned item) on top with a parts bar, its direct parts as chapters,
  one level per tap, never opening on its own. **Not directive**: no NEXT
  tags, no "Next:" line, no suggested pick; rows show facts (parts count,
  where made, ✓ owned, a green dot when craftable now); the player chooses.
  The quest holding the tracked item is open at the top; other pinned items
  are folded one-liners. **Pin and track are separate**: pinning (to come
  back to) never tracks unless Settings' "Auto-track on pin" (off by
  default) is on; the first pin asks "Track it now?" with "Don't ask
  again" (remembered as that setting). In the To-Do tree rows have only 🔍
  Track; tracking a part pins it (its own quest); 📌 sits on quest headers
  (drop the quest). **Crafting the tracked item stops tracking**, with a
  "!" on the 🔍 button: players keep setting their own goals. The shop's 🔍
  circle opens the compact list lit on that item. The suit pill always
  shows beside ⚛️. Opening: no part suggested, only a tip. The map reveal
  (one station, then the rest bounce in) plays every run. Rejected: auto
  next step, a reward per tracked craft, tracking moving up a level.
  A run starts with nothing tracked, and Start stays locked until the
  player tracks something (a line above Start says so). Assumed: Get a Hint
  stays, opt-in; the suit pill's totals are the elements owned per suit.

- 2026-11-26 (the user, step 17 grill): **capstones leave the mat.** Every
  crafted capstone is always on, beside the mat: no slots, never drawn
  (out of the deck). It counts like a card on the mat: its points (x2 with
  its whole recipe on the mat), station and suit combos, named
  collections and requests; restrictions ignore it (only played cards, so a
  restriction can always be kept). Ecosystem's streak becomes every check
  since it was made. The mat keeps its size (the 2 capstone slots are card
  slots). Plays and discards take any number of cards (HAND_PLAY_MAX and
  HAND_DISCARD_MAX go; still HAND_DISCARDS discards a check); tier 1
  flooding: no other change for now (revisit if it still floods).
  Requests at rounds 3-15 (new: Rainbow, all 4 suits on the mat; Grand
  Tour, cards from 5+ stations); restrictions only at 18 (easy) and 21
  (hard); "mostly new cards" (freshFaces) gone. Each Market square pays an
  Unknown Element when crafted; a finished row pays nothing. Main Menu from
  the end screen ends the run (no Continue). Re-tune the breakpoints after.
- 2026-11-24 (the user, step 16): the run's breakpoint gates don't end the
  run while testing (data `BREAKPOINT_GAME_OVER: false`; a miss just earns no
  bonus dice; Overtime still ends on a miss). Checks get a Done button (asks
  if a hand card still fits) and a preview of the picks' combos and points
  before Play. Tier 1 cards: two stand as tall as a tier 2 card, in the shop,
  the Inventory and on the mat. A 💡 on every craftable shop card (fades in
  once a visit). A shop card's suit circle fades when no element of that
  suit is held; owned cards never fade them. The clock's rim dots are gone.

- 2026-11-21: Cutover (the user): the HTML game is frozen and abandoned; the
  game is Godot only, released as the phone APK and the Godot web build;
  the print pipeline is dropped. See "Cutover".
- 2026-11-15: Godot 4 (standard build), GDScript, Compatibility renderer.
- 2026-11-15: Inside this repo under `godot/`, not a new repo.
- 2026-11-15: Design size 390x844, stretch `canvas_items`, aspect `expand`.
- 2026-11-15: Save format identical to the HTML game's `state` JSON.
- 2026-11-15: Port rules first (M1) and prove one screen on the iPhone (M3)
  before building the rest.
- 2026-11-15: M3 go: the user tested the Display Mat preview on the iPhone
  and it looks and feels right. The port continues with M4.
- 2026-11-15: The 5x5 BINGO card (an HTML Settings switch) is retired: not
  ported; the Market is 3 rows of 4. Goldens force `prefs.classicBingo = false`.
- 2026-11-15: `Game.craft(name, picks)` is the safe craft (asks for suit-cost
  picks); `craft_raw()` is the HTML game's unchecked rule, for replay only.
- 2026-11-15: Font = Nunito (user's choice), bundled (`assets/fonts`, OFL),
  for every device and the web. The HTML game still uses system fonts, so
  text widths differ slightly in comparisons.
- 2026-11-15: Styling is code (`Tok` helpers + components), not a Theme
  .tres: every CSS value sits next to the component using it, and the
  comparison checks it.
- 2026-11-17: **Reverses "styling is code":** the user wants to edit the
  game in the Godot editor. Screens and windows become scenes, repeated
  pieces become scenes placed by code, layout numbers are `@export`ed, and
  colours / fonts live in `ui/theme/tokens.tres` (M5.5, before M6). Rules
  and data stay in code. The HTML comparison still runs on every converted
  screen while the HTML reference exists.
- 2026-11-15 (plan review): goldens come from the simulator; rule tables
  are exported from the running game, never copied; no HTML-save import (app saves are upgraded: see Same save format);
  no pixel-difference overlay; comparison page built in M2.
- 2026-11-21 (godot-prompter review, REVIEW.md): **Skills drive each step:**
  the matching godot-prompter skill is loaded before each step (listed on
  the steps) and godot-code-review runs at each step's end, alongside
  ponytail-review. **No parallel agent fan-outs** (they used up the usage
  limit); agents only when asked, one at a time. **Tests stay in
  check.py** (no GUT/gdUnit4: third-party code for little gain over the
  parity, rule, play and screen checks). **A mid-visit quit keeps the
  visit, in Godot only** (the HTML game keeps its behaviour; a deliberate
  parity exception). Low-processor mode on (the screenshot tools turn it
  off to draw every frame).
- 2026-11-22 (card playing, godot-grill with the user): **built first as a
  Challenge Test in the Combo Lab**; real checks switch over once it plays
  right. The test's deck is the **real run's items** (so Dev Panel tweaks
  shape it), the real run is never changed or saved by it. **The last
  check's mat stays** at a check's start; the deck is every owned card not
  on it. **Tap a hand card, then tap a slot** (empty: play there; a card:
  replace it, the old one to the discards); drag maybe later. Mat cards
  leave **only by being replaced** (no plain removal mid-check). The test
  starts with a **round picker** (the check rounds; mat size and challenge
  follow). **Lock-In** in the test plays the real count, shows the reward
  that round would give, then goes back to the lab.
- 2026-11-23 (card playing, the user): the mat stays between checks, but a
  check gets a **budget of plays and discards** (numbers in game_data.json,
  tuned by play; may grow over the run), so the deck can't be cycled
  through. Cards crafted since the last check form a **fresh side deck**
  dealt first; after it the rest are shuffled back into one deck. A
  **lifted card shows the score change** on each slot before it's played.
  Taking control of the mat: **Rehang** (all of a check's plays: the
  whole mat back into the deck, a bigger hand to rebuild from), **Take
  back** (a discard: one mat card back into the hand), **Frame** (one mat
  card stays through a Rehang; its cost still to settle). No time cost
  (no giving up visits). **Element draws:** 1 stock element of a suit
  draws a card with that suit's pip, always 1 for 1 (elements are already
  precious for crafting); an unknown element token draws any card the
  player picks. The convert tray (work queue 7) works during a check, so
  converting for a draw is a choice too.
- 2026-11-23 (card playing, the switch-over, the user): **Frame** holds up
  to 4 squares of mat cards through a Rehang (tier 1 = 1, tier 2/3 = 2, a
  capstone = 4, any mix). **A check in progress is saved** (hand, deck,
  budget) and resumes after the app closes. **Between checks the mat is
  locked in**, not adjustable; the **Combo Lab** is where players try
  combos freely, with all the old mat UI and features from before card
  playing (the two swap: real checks get the hand, the lab gets the old
  free mat). Hand 7, Draw 2, 10 max, 3 plays, 3 discards at every check
  for now. Spending an element on a draw asks first; a lifted card tapped
  onto the Elements page goes back into the hand.
- 2026-11-23 (UI feedback pass, step 6, the user): **mixed feel**: a light,
  quick squish-and-spring on every button, card and menu press (~93%,
  springs back with a small overshoot); game moments get more (a played
  card flies from the hand to its slot and settles, a replaced card slides
  off to the discards). Windows pop in with a soft bounce (backdrop fades,
  window from ~90% with overshoot) and shrink out quickly. **No sound
  yet** (M8; the press helper leaves room for it). **Haptics on key
  moments only** (card played, craft, Lock In), with a Settings switch.
  A **Low motion** switch in Settings with this step.
- 2026-11-23 (tutorial overhaul, step 9, the user; godot-grill):
  **First play is a scripted real run** on a fixed seed (known dice and
  shops): each step waits for the player to do the thing, and **only the
  step's target works** (the rest dimmed, ignoring taps). It runs
  **through the first Lock In** (stations, rolling, crafting, converting,
  the map, the first check played with cards), then the run carries on
  unscripted; it **counts as a real run** (History, trophies, capstones).
  **Everyone gets it once**: their next New Game after the update, old
  players too. **Skip at any time** (asks first); Settings' How to Play
  replays it. **Professor Mouse stays, calmer**: a small docked bubble and
  a spotlight on the one thing to tap, never covering it, never a surprise
  popup. **Later plays: very subtle hints**, not like the tutorial: a tiny
  💡 badge on the thing it's about (one soft fade-in, nothing more); a tap
  shows the hint with "Don't show again"; each shows once a run until
  hidden; Game Rules' switch turns them all off. **The old one-off windows**
  (the 3 How-to-Play slides, Periodic Table intro, 16 Elements, Display
  Mat rules, Challenges tip, Pin tip, Unknown Element tip) fold into
  tutorial steps or hints and stop popping on their own; they stay
  readable in Settings' Tutorial Messages.
- 2026-11-21: Settings switches and title-screen buttons for features that
  don't exist yet (Mini-Games, Auto card, Low motion, 5x5; Mini-Games,
  Combo Lab, Collections, Trophies) stay hidden until their features land.

- 2026-11-23 (the check reworked, the user, after the gameplay-loop talk):
  **The mat clears at every check** (rebuilding it from the newest cards
  was always the heart of a check; carrying strong boards over, or loading
  saved ones, spoiled runs). **"A card laid is a card played"**: nothing
  comes off the mat until the check ends (no Take Back, no mat discards),
  so a check really ends and wasted tier 1 cards can leave holes. **The
  mat's size ends the check** (it grows over a run as before); plays are
  unlimited, 1-5 cards each, **placed automatically** (score never depends
  on position). **Scoring: "anything you make in one play counts twice"**:
  the finished mat scores as before, and every combo made inside a single
  play counts once more (a suit/station/ingredient combo adds its bonus to
  the multiplier again; an item played with its full recipe scores x3, not
  x2; a collection completed in one play adds its bonus again; a combo that
  grows over plays scores at its final size plus the size played together;
  capstone effects only once). Rejected: per-play scores multiplied again
  at the end (compounds too fast), flat per-combo bonuses (a new table, no
  answer for complete items). **The hand refills 1 for 1** after every
  play and discard; **3 discards of up to 5 cards**; element draws (the
  Draw button, flipping the mat to its Elements side) are the paid way to
  grow the hand, up to 10. No check deck (too much management): discards
  out for the check are the deck thinning, a gamble. Supersedes the 2026-11-23
  "Hand 7, Draw 2, 10 max, 3 plays" and step 13's Take Back and mat
  discards.


## Open questions (for the user, when they come up)

- **App identity:** store name, bundle id, developer account names. (M9)
- **iOS builds need a Mac:** own, borrowed or rented? (M9)
- **Mini-games** (from the HTML game): keep any? Deferred.
- **Godot location:** move it out of Downloads (e.g. `C:\Godot\`) so it
  doesn't get cleaned up; update "Setup facts" if it moves.

## Log

One line per batch (details: CHANGELOG.md and git).

- 2026-12-12 (4): Draft & Craft's elements are the 4 suits (saves v4: `_draft_v4`);
  `Draft.payment` decides who pays ("?" after your own) and lights the strip;
  `RefTree.components` drops single elements in this mode. draft_sim: 35% reach the
  Exhibition (31% mid, 36% good before), targets unchanged.
- 2026-12-12 (3): pick/unpick much subtler and low (the user): 220-277 Hz, -8 dB,
  no climbing; meta "quiet" keeps Juice's tap/release off the hand's cards.
- 2026-12-12 (2): Draft & Craft's freeze after Take (`DraftFlow._draft_next` only
  woke the mat for stations, not a second card or badges; a capstone has no row in
  the deck's list, so `MatChoice._take` stopped there). `MAT_TIER1` is the circles'
  size now (`opts.k`), not the picture's. The board: a beaten stop flips (`beat`),
  then the pour, then the gathering by itself (`wait`: the finale's Next stays).
  `Staged` (ui/components): long lists built a few ms a frame. Items 182 to 26 ms
  (kept hidden when closed), the Inventory 88 to 41; first openings 256 to 46-58
  (`main.gd` loads pictures behind the title). `tests/perf.gd` budgets openings.
  Not measured on a phone. The gameplay suggestions: the user said leave them.
- 2026-12-12 (2): sounds remade to the user's brief (Stardew Valley; its words are
  make_sounds.py's voices: wood, bubble, brush). Files are equally loud, so
  sounds.json's db is the balance. New: release (Juice._input), unpick, die,
  travel, craft, snap; steps climb for picks, pack cards, spent elements. Sfx has
  its own random numbers, never the same take twice running; rules_test._sounds
  checks every name. Measured, not heard: the user's ear decides next.
- 2026-12-12: the website was silent: `AudioServer.add_bus()` puts a bus before
  Master in the browser (Godot 4.7.2 web samples), so Master lost the speakers.
  A new bus (music) is `bus_count += 1` too. Every sound +8 dB (the SFX bus).
- 2026-12-11 (7): tier 1 pictures on the mat x1.25 (`ItemCard.MAT_TIER1`); review of
  (6): `Draft.finish` sets a missing leg (older runs in their first challenge), the
  board's track drawn once and only its fill each frame (5.7 to 2.9 ms). Measured,
  desktop, opening a screen: Items 180-260 ms (2,085 nodes; 50 more to free),
  Inventory 90-260 (797), station 50-80, Market 20-85; steady frames are fine.
  Proposed to the user, not started: Items and Inventory built over several frames.
- 2026-12-11 (6): Draft & Craft by Quarks: 24 challenges, 8 stations (the opening
  one and 7 stops), met when the run's total reaches the next stop (MECHANICS.md
  "F2", `Draft._next_leg` / `station_due`; tuned with `tests/draft_sim.gd`,
  `DRAFT_TIERS` 24 rows). The opening: `Draft.welcome`'s 6 elements, then that
  station. `DraftBoard` (`ui/screens/draft_board`): the track round the map, each
  score poured in; the hub's Market is its Map. Saves: SAVE_VERSION 3 moves older
  runs on. The capstone button has the hub's brass rim, its suits over it.
- 2026-12-11 (5): the new corners on every card: ItemCard's only layout now (no
  corners / stations_left / stations_right opts), CardPop's too; the shop's pin
  bottom right. The fan's stacking back to left over right (the user, asked: suits
  and tier show, over stations and points). wide_row: stations beside the suits
  (ItemCard.station_badge). "Play isn't working" (desktop iPad window): the button
  works; a Draft & Craft run starts with 0 elements, so tier 2 cards can't be paid
  for in challenge 1, open question to the user.
- 2026-12-11 (4): points bottom left, the tier badge bottom right (the user),
  replacing (2)'s corners; the fan's stacking flipped with it (right over left), or
  the points would hide. Capstone button over the mat's bottom edge, its suits on an
  arc (MatButtons.CAP_*). Draft & Craft on a tablet: the buttons placed as on a phone
  (deck + strip + Collections in the corners, MatHand.block_h); Classic's tablet
  block is unchanged.
- 2026-12-11 (3): the mat's cards and the Capstones tab's match the hand's
  corners (ItemCard opts.corners; the user said yes); the picked tick there
  moved bottom left. The Inventory's and full cards keep theirs.
- 2026-12-11 (2): hand cards (ItemCard opts.size) have their stations top left, points bottom right; the mat's, Inventory's and full cards keep theirs. The fan's stacking (left over right) stays: the other way hides points and suits (tried, 10 cards). Draft & Craft's hand sits above the suit strip (MatHand.STRIP_CLEAR), its front row full width.
- 2026-12-11: Capstone Activation button in Draft & Craft (the user): MatButtons._capstone in hand:rule's place (Draft.button_cap: the first owned not active), paid by itself with the most-held elements (Draft.activate without picks); the card's flight is CardPop.land_on, the Capstones tab's Activate too. The suit strip showed through the title screen: z_index gone, tree order does it.
- 2026-12-10 (3): sounds (item 2, first pass); Gather picked like a card (MatChoice.GATHER, Draft.gather_suits: one suit per element, a random element of it); packs stay full when OWNED_ODDS skips too many (Draft._draw tops up); iPad mat buttons; capstone choice 7:5 (CardPop.keep_ratio); play toasts over the hand.

- 2026-12-10: Draft & Craft rebalance (the user): cards free to take, tier 2/3 cost their colours to play (Draft.play_price, Hand._after/play); challenges give Classic's dice (Draft.dice: TAKE + breakpoint); Skip and Gather 2 then 3 from its shown pool (gather_count/gather_pool); capstones owned off the board, activated in a challenge with their colours (Draft.activate, s.capsOn reset per challenge; the Capstones tab's Activate); stations all hard, no labels, names without "The" (Draft.short), their capstone played from 6 (CAP_RIVAL: at 3 it scored 150-355 vs ~50), beaten: a pack of their own (station_tier); fewer silvers and owned cards in packs (OWNED_ODDS). UI: RoundButton (Nice, OK, Reroll, the choice's Open/Take/Skip and Gather), TierNumeral (serifed), the capstone choice as cards with a spotlight, packs swoop in and fan out (DraftScreen.reveal) into a deck list, the picked card big, a picked pack lights its deck rows, hand cards 15% bigger. Not retuned: DRAFT_TIERS (draft_sim not rerun on the new costs).
- 2026-12-10 (2): stations full boards, best of 4 (Draft._display; one tier 1 short at 3), capstone from 9 (CAP_RIVAL; from 6 they scored 1100-3500 vs testers' 280-630). Rival scores now: 3: 70-480, 6: 240-1150, 9: 1200-3700, 12: 2200-7000; three tester runs (12-05..12-11) beat the old goals 1.5-3x. Station intro: window, then a "<Station>'s Turn" banner (DraftFlow._turn_banner), then the count. Window: the challenge big under the banner, its icon on the banner (MatChips.glyph_of). 🧵 = the user's spool. Thread trees with items. Count: suit/station icons bounce on the cards (ItemCard.icons_for), side cards a smaller bounce. Sound plan: PLAN item 2.

- 2026-12-03: the Quark Meter on one line (scores on the bar, 24px dice, QuarkMeter.show_potential() for the picked cards); Draft & Craft's Craft buttons on the cards' corners.
- 2026-12-03: Draft & Craft goes straight to the next challenge, gives only the breakpoint's elements, has Classic's header and Collections in its shops; Chicken needs Grain (rules lock re-recorded).
- 2026-12-03: Missions (core/missions.gd, MISSIONS in game_data.json, MissionsWindow; tests/missions_sim finds each one's fewest turns); Zen Mode hides end-game cards never seen in Classic.
- 2026-11-28 (the user, later): the Inventory's '?' asks first (ConfirmDialog); DisplayMatScreen view 'caps' (_caps: Mat.on_mat capstones, 2/3/4 columns by count, 2 rows; mat-card look) with a third tab, the fold button clear of the tabs (_tabs_end); CheckFlow._hand_tap('inv') keeps the Inventory open through a challenge (a toast), and before the deal too; the check's row is six tiles spread evenly (BTN_BIG 64: Discard, Pass, Draw; BTN_SMALL 54: Goal, Collections, the deck), Collections' tile from tools/star_tile.py. Screens mat_caps, mat_caps5.
- 2026-11-28 (the user): the hand's last pick shows HandView.full_card (CardPop.side_card with pic_px = the fan card's picture); DisplayMatScreen.enlarge uses it and corrects the grow-in pivot's offset (it pushed the card off screen); CardPop's picture gets Tok.outline(isz/2); ShopRow on the bench's wood (no Face, no icon box, 86 px picture, white name), suit discs on its badges and recipe chips; every 'suit:' glyph-on-circle switched to 'suitdisc:' (ui:play/ui:discard to v2 too); QuickRules.begin(section) plays inventory_steps (19-31) from the Inventory's '?' (App.inventory_rules); App's top layer (3): an opening/Quick Rules Settings gear, Settings over Quick Rules opens there (its windows follow; Home/How to Play/Reset end Quick Rules first); web.py stamps build files index-<time>.* and ships a self-removing sw.js.
- 2026-11-27: whole-game review (REVIEW.md); review fixes; PLAN.md trimmed.
- 2026-11-27: tutorial strict (Tutorial last in the App for input; animations and the peek card aren't windows; a real window takes taps only inside itself; ui_play decoy taps every step); Mouse on the hub, balloon off the target, x/y counts; desktop web letterboxed (main.gd: KEEP aspect without a touchscreen).
- 2026-11-27: F11 on the web (head_include stops it reaching Godot's canvas); map reveal waits for the map in view (opening doesn't mark neighbours seen); Market Unknown squares open UnknownTip; Display Mat Score and Quark Combos texts.
- 2026-11-27: empty first check: CheckFlow.auto_lock_in (the mat's self-ending check goes through it) shows Mouse's two lines (1/2, 2/2) behind a blocker, then hand_lock_in; not in the tutorial, the final check, a Challenge Test, or once matChecked.
- 2026-11-27: the details' track tip and Mouse's "tap its 🔍" draw the Noto image (no emoji in text); StartLock shows a round 🔍; the opening's Track glow is rings outside the button (draw_arc for round ones), nothing inside.
- 2026-11-27 (the user): icon sheet v2 (art_reference/icon_sheet_v2.png; tools/sheet_icons.py cuts assets/icons/v2): icons.json maps the stations' emoji, ⚛️ 🎲 📌 🔍 and suitdisc:x to it; ItemCard pips are the discs; the mat's hand buttons are the card_<id> tiles; LockInReward.unknown_square is the "?" image. ItemCard's picture scales with the card (not shop/wide).
- 2026-11-27 (the user): Quick Rules' Professor Mouse: tools/mouse_poses.py cleans art_reference/mouse_poses (stray pieces, the coat made opaque) into assets/mouse_qr/*.webp; QuickStep.mouse (a pose; "": MOUSE_TOWARD by step, facing the spot, a lean toward it); QuickRules._place_mouse: on the hub, or on the card's top edge when it sits low; under the card.
- 2026-11-27 (the user): station shop cards: no_name + the Market's name label under (MarketTray.NAME_PX/NAME_H), bigger icon_px; Tok.icon outlines every item picture (Tok._is_item: ITEM_EMOJI values; a caller's material replaces it); MatRules: 3 pages (Next2; App.show_tip mat_rules3), _recipe_tree (double_item); screens all re-accepted (outlines).
- 2026-11-27 (the user): Quick Rules' text: QuickCard.keep_together (NBSP before a {picture}, after one starting a line, on each line's last space run; U+2060 after hyphens: HarfBuzz hides it, ICU won't break there; verified line by line); pictures at PX + 6; more pictures in the steps; the center button's {ui:discard} is {🃏}. The quick test checks every {token} resolves to an image and no device emoji is left in the words.
- 2026-11-27 (the user): Quick Rules is the only tutorial in the menus: the first New Game plays it (no TutorialPick: deleted), How to Play (Play menu, Settings) = App.replay_tutorial() = Quick Rules. The Guided Tutorial stays in the code (RunFlow.new_game(true); its test section starts it there) until the user wants it back.
- 2026-11-27: Quick Rules part 3 (two stations): acts visit/travel (ctx without go_station's first-visit pin), roll (a set roll in RollPopup), gather, bench, craft, pin, todo, detail, close, map, reveal (MapScreen._reveal on qr.stations), floats, pins, track, select, convert, cvopen/cvload/cvgo, clock; waits arrive/roll/gathered/crafted/reveal; QuickStep.tap (a real tap on a spot = Next); extra "pool"; ctx.qr flags paths/track/floats/convert/clock gate the map's paths and clock, the station's Settings and Convert, the 🔍 tracker and Track buttons (QuickRules.no_track). Its own pins (prefs restored; prefs not written in ctx.demo). Screens quick_pool/finds/convert/clock (shot budget per quick state 3000 frames); ui_play --only takes a comma list.
- 2026-11-27: Quick Rules part 2 (the challenge): QuickRules acts inventory/items/deal/play/discard/view/draw and lock_in() (CheckFlow.hand_lock_in defers to it); QuickStep.wait ("mat", "reward", game time); the challenge's cards exported on quick_rules.tscn; Mat.stage honours state.demoStage (an 8-slot mat at turn 3's breakpoints); no Market moment, collection reveal or "New collection!" in ctx.demo. Juice.fly keeps a weakref to its slot. shot_batch waits on a state's `busy`; screens quick_hand, quick_reward.
- 2026-11-27: Quick Rules part 1: QuickRules (ui/tutorial: steps as QuickStep resources; Game.ctx.demo never saved, ctx.qr filters the map and hub; a multi-hole spotlight shader), QuickCard, TutorialPick (How to Play; the first New Game asks once), Play menu Back; emojify takes {ui:...} and tinted {suit:...}. Test section "quick"; screens tutorial_pick, quick_*.
- 2026-11-27: RefTree.suit_row(ringed) gives the breakdown the suit strip's rings; Named Collections' ★ is a drawn star in the banner's icon spot.
- 2026-11-28: Quick Rules trio steps dim the screen behind (the Shade with no holes while a trio is shown).
- 2026-11-28: Play-tester fixes: ✕ tap areas (Tok.grow_hit on ParchDialog's Close and the rest; the bench ✕ 38px on screen); the To-Do details panel no longer free()s itself inside a tap (check.py fails on "freed while a signal is being emitted"); map paths one textured quad each (1,633 draw calls to 210, ~10 ms to ~2 ms a frame on the PC). Hard Mode decisions in MECHANICS.md.
- 2026-11-28: Web virtual keyboard on; tier 1 draws with any element (Hand.suit_cards/suit_card/draws_left), Pass hint; mat layout (capstone chips on the page edge, order chip x1.25 and as the Goal button, icon tabs in checks, chip rows shrink the mat in a check); Hand.together_bonus for the banner; Orders.frozen/state.lastCheck + Game.meter() (the check's score, breakpoints and multiplier stand until the next check), quiet_check gives matBonusDice only (goldens re-recorded); craftedEverything needs the unlocked items; the lifted card's top at a pick's.
- 2026-11-28: Hard Mode playable: ModePick after New Game once a normal game reached its final check (Progress.finished_classic; tutorials play Classic); Game.start_run(capstone, mode); Tok.uses_tag x/3 on the bench parts, Inventory cards, full card and the craft's peek cards (never the hand or mat); Juice.shatter on a last use; HARD badge in History. Challenge targets unchanged (simulating Hard runs is still to do).
- 2026-11-28: UnknownPick._take: the pick grows mid-screen with "+1 <name>" and flies into the Inventory; Planet's recipe reordered (atomic number, Ti with the earth suit: a suit per 4), ShopRow._recipe_rows (2x8 on the bench), CardPop._grid (4x4).
- 2026-11-28: Check buttons: HubBar.HAND swaps Inventory/Market for Discard/Draw (cmp hand:discard/hand:draw, counts as badges, CheckFlow._hand_tap); the mat row Goal | Pass | Collections, Deck as plain icons (no v2 tiles); "Combo From the Hand" banner (x2 chips, centred, no points); Quick Rules mouse: a plain fade. Check screens re-accepted.
- 2026-11-28: The v2 tiles kept above the hand; no Goal button; the page's tabs are view buttons (DisplayMat._view_buttons: Convert's button, the tilted card, a trophy; the open one greyed) left of Pass in a check, under the page's corner between checks; the check's row right under the page (TAB_H no longer under it). Screens re-accepted.
- 2026-11-28: Between checks the line right under the page; MatButtons._tool_row under it (view buttons, Combo Lab or Exit/Clear/💾, Collections star, ?); 🏆 off the search row; the Inventory filter (MatInventory._filter_button: btn_filter.webp bottom-right, a tray of 8 stations and 4 suits, filt_st/filt_su as matFilt). Screens re-accepted.
- 2026-11-28: Review batch: Orders.frozen keys on state.mat (goldens); playing guard on _lift/_flip_view; filter cleared in _exit_tree; one toast; together_bonus/item_broke deleted; Hand.draws_left as a matching (_match); CardPick builds cards as they scroll near (6 a frame); DisplayMat._landings at face value (_place); App.window_open ignores fx (_is_fx: confetti, craft_fx, flying); Market's first row 4 station items, no capstone (goldens; parity --accept trims unused randoms); HandView keeps its nodes (_kept) and the screen keeps the HandView across redraws, _sc reused for the meter and preview; perf.gd times a check tap (budget 30 ms, 7.6 ms on the PC).
- 2026-11-28: Balance: simulator expert (tests/sim_expert.json, sim.py --expert / --search / --clear-at; median final 15,000 on a fresh seed, 3% reach 30,000: testers' 30k+ runs still beat it, their History exports wanted); GRAND_EXHIBITION_TARGET 10000, Grand Gala 2x; LOCKIN_ROUND_ANCHORS re-tuned (400 regular runs, 2 passes); final meter one bar; Convert picture for the top breakpoint; Hard Mode shield on the picture's corner (Tok.uses_tag/corner); tools/view.py for the iPad shape.
- 2026-11-28: iPad hand: wider than a phone (w/h > 0.5), the check's mat stops at the screen's middle (less its row and labels) and HandView.card_w grows to (w - 40)/5; phone screens unchanged. Still to do for iPad: a pass over every screen at 820x1180 (the Station's ITEM SHOP heading overlaps the element names).
- 2026-11-29: The play's own combo window (DisplayMat._together_banner) names each combo: SET_NAMES (Triplet..Decuple) + the station, "k of a Kind" + the item (gold ring), the suit + "Flush", Full Recipe, Collection; one centred line each, icons 40px. Screen state together_all.
- 2026-11-29: Combo row (DisplayMat._place_chips) on one line, gaps closing from chip_gap to MIN_GAP -5 before wrapping (a phone: the challenge + 8); no number on the mat's capstone chips (combo_chips live) or the challenge chip. In a check the hub's To-Do List is Settings (HubBar.HAND jobs). A play that flips the challenge's multiplier (request made, restriction broken): _challenge_flipped bounces its chip and reopens OrderInfo (bounce_rule). Screen state chips_full.
- 2026-11-29: Shared runs (RunCode: compact JSON, gzip, base64 after "ELM1:"; tools/run_code.py unpacks, old JSON too). History Share = all runs, a run's copy = that run; web: navigator.share, else clipboard. checkLog entries carry "m" (the mat's names, sorted); the grand check's ok was judged on 0 (Orders.met total), now its score. Parity re-recorded for "m". Friend's 3 runs: 25.8 KB JSON -> 2.9 K chars.
- 2026-11-29: Simulator: --replay FILE (a shared code or JSON; the tester's route and crafts forced, missing elements handed over, the bot plays the checks): tester's 36,400 run -> bot 37,730 on his cards, so check play is on par and the gap is crafting/route. Planner = expert + P.goals 3 (several capstone trees wanted at once; tests/sim_planner.json; --planner, --search N --planner tunes it, goals 1-5). Tester's 2 full runs in tests/sim_guide. 40 runs seed 3: expert p25/50/75 7.5k/16.2k/20.3k, 68% >=10k; planner 11.7k/15.8k/22.9k, 82%. Next: the user runs the planner search, then breakpoints re-fit on the planner.
- 2026-11-29: Hard Mode shields: shop_row parts' shield under the icon; card_pop 52px; Tok.uses_tag's last use #e8140c with a white outline. hard_station shows a bench with worn parts.
- 2026-11-29: Grand Exhibition medals (the user): GRAND_MEDALS [10000, 20000, 30000] replaces GRAND_EXHIBITION_TARGET; Orders.medal(total) 0-3, MEDALS/MEDAL_NAMES. LockInReward.medal >= 0: the medal window after the final count (CheckFlow._final_lock_in), then confirm_final_lock_in. QuarkMeter grand: 3 segments, Noto medals at their ends. OrderInfo grand: the three medals over their scores. Trophies: grand = Bronze, gala = Silver. Sim 200 runs: regular 58% bronze, ~13% silver, 0% gold; planner 81% / ~43% / 12%. Screen states medal_gold, medal_none; 🥉 fetched (Noto). Known: ui_play run+cards+tips together fails 'then New Items Unlocked' before this change too.
- 2026-11-29: Top breakpoint at 18 -> 9,500, 21 -> 15,500. LockInReward.sc: the mat's combo chips under the meter (MatChips.combo_chips, no taps). Station shop tier 1: no_stations. Inventory: the selected card's StationScreen.wide_row (+ ✕) replaces the BenchPanel/ShopRow (its pin is gone from there). Checks: DisplayMatScreen.last_tap's wide_row in a fixed slot under the page (_viewer, _show_viewer; empty: a faint box); HandView row_overlap 0.12 -> 0.3, lift_over 14 caps the lifted card over the labels; top_y +8.
- 2026-12-03: The batch's A to E built: quick fixes (Market ? paid again after a load: float squares), the Display Mat's top (challenge by the meter, one combo row: row_fit, capstones behind the page), 2 capstones (Mat.caps_on, Game.toggle_capstone), Items screen rows and Hard Mode's My Recipes (Game.recipes, ItemsScreen._book), Zen Mode (mode "zen", ZEN_DICE, Catalog.flies). Next: F, Draft & Craft.
- 2026-12-03: F built: mode "draft". Rules in core/draft.gd (s.draft.phase; s.visits holds Draft.round_of(n), past any classic round, so Orders works unchanged), its screen ui/screens/draft.gd, the card choice on the mat (MatChoice._choice), App._draft_*. Breakpoints DRAFT_TIERS: first guesses from tests/draft_sim.tscn (its bot wins about 30%).
- 2026-12-03: godot-code-review of F, fixed: Convert's Crafting Bench let Draft & Craft craft cards; hints and the tracker on its greyed buttons; the last run's station coming back on resume; History counts challenges beaten; the shop on 360px phones.
- 2026-12-03: Draft & Craft shop: the capstone as its full card (CardPop.full_side, no rule line), packs as the deck button on the bottom row; the 3 card choices span the mat.
- 2026-12-03: A shop item's full card carries the Crafting Bench (CardPop._put_bench; only straight from the shop, never over a panel); ShopRow shows Draft & Craft's prices. Reviewed since 479ec7a. Next: the 3 card choices jump out like New Items Unlocked, the Display Mat lit.
- 2026-12-03: Draft & Craft's card choice: the mat lit (MatChoice._spotlight), the 3 cards jump out once. Item Info gone from the full card (and ItemsScreen.jump_to); its pin is the bench's. Ghosts on hold; H is next, to talk through first.
- 2026-12-03: Draft & Craft's card choice: only the mat and the deck as rows by points (MatChoice._deck_list); Add is on the picked card; it flies into its row (_take).
- 2026-12-03: List view rows (StationScreen.wide_row): icons 1.5x, points by the name, parts under it; 66px tall (was 42), so a challenge's hand starts 24px lower.
- 2026-12-03: 10 early-game collections (77 in all), every collection's bonus at least 5 (Mat.collections).
- 2026-12-03: A challenge's mat spans the screen; capstones' edge now comes out of the hand, not the mat.
- 2026-12-03: The mat's Capstones tab: no effect text.
- 2026-12-03: The shop's Crafting Bench is a drawer behind the hub (StationScreen.drawer; the corner buttons sit on its wood; the hub stays lit and working over a full card's), also under a shop item's full card. The mat is edge to edge; small hand cards leave out their names.
- 2026-12-03: Reviewed since d25aed0, fixed: the hub left over everything after a craft from a full card; a part tapped on that card's bench opened a second card; a shop card hidden by the drawer; Add tapped twice. Challenge buttons: one row under the mat (_check_row), Collections and the deck in the corners.
- 2026-12-03: A full card's Back shows the previous card's list row, small (CardPop._show_prev); gold borders on a challenge's corner buttons.
- 2026-12-03: Hand: no more big lifted card, the last pick over the others at just its name's size (HandView.top). The Inventory has the challenge's layout (_check_row, _add_viewer, _corner); the deck's way back is the hub's "hand" face.
- 2026-12-03: Draft & Craft: 1 of 3 packs by the breakpoint, then 1 of its 3 cards, after every challenge (Draft.packs, choose_pack); stations on the mat; the hub's middle button is the choice's. Decks grow faster: DRAFT_TIERS not retuned (draft_sim plays the packs). Picked hand cards light the live combos they share (_show_glow).
- 2026-12-03: Draft & Craft's rival stations, a first test of station leaders and ghosts (Draft._display, choose_station, rival; OrderInfo._rival): chosen after the 2nd challenge of a group, its score on the 3rd's first breakpoint, its shop once beaten, then the pack. Restrictions kept. To tune: RIVAL, DRAFT_TIERS.
- 2026-12-03: My Recipes: benches only for broken items, Crafted Items (folded) under them in the list view's rows (ItemsScreen._book).
- 2026-12-03: A play's combos window (_together_banner): mid-screen, a line's own icons before its name, fewest on top, one after another. The deck's way back reads Hand.
- 2026-12-03: The Inventory opens as the list with the mat minimised (list_mode, collapsed; _folded: never at a challenge, in a lab or a tutorial); the filter in the corner, Combo Lab beside "?", the fold mid-row. Hard Mode's uses in the lists of what's owned (wide_row's uses).
- 2026-12-04: A challenge's rule big mid-row under the mat (_check_row; Pass beside "?"), restrictions crossed out on both chips (_order_chip). Collections' star stays over its window to close it (CollectionsWindow.from_button).
- 2026-12-04: Review of 706830b..d144706: Draft.packs checks only the packs it draws (80 ms to 8), _display steps its card count toward the score (146 ms to 28 at challenge 3, nearer half the goal).
- 2026-12-04: Draft & Craft: a station visited is StationScreen itself (here(), _short_header, a pack per colour on top: DraftScreen.pack_sale); the first two packs tier I, named (Draft._start_packs); the challenge ladder gone, the mat stays open (DraftFlow._draft_mat). DRAFT_TIERS 1 to 6 lowered to match, by 40-run sims; the full tuning still waits on the user's 100 runs.
- 2026-12-04: App.close_panel: while a challenge is played, every closed panel is back on its hand, never the map.
- 2026-12-04: Packs show their tier on the standard round button (ItemCard.round_rim). _in_check no longer fails on a save without finalCheckPending.
- 2026-12-04: Draft & Craft: the station's display played out on the mat before its challenge (DisplayMatScreen.rival, DraftFlow._station_display), one goal on the meter; shop packs' tiers by visit (PACK_TIERS); the Grand Exhibition as challenge 13 (Draft.FINAL). 150-run sim: 70% past challenge 3, 43% past 6, 32% past 9, 25% past 12, 22% a medal.
- 2026-12-04: Review of Draft & Craft: every phase resumed from a save, Back at each, 4 whole runs through the UI. Fixed: the end screen's lines. The goals of challenges 3 to 6, 9 and 12 lowered: 81% past 3, 54% past 6, 46% past 9, 35% past 12, 27% a medal (150-run sim).
- 2026-12-04: Draft._draw fills a short pack from the better tiers (Earth has only 6 tier I cards).
- 2026-12-04: Draft & Craft (the user): harder stations that give only their shop; a roll there (Draft.roll); packs sold in the Classic-style header, 1 of 3 cards (phase "cards" with a shop open); packs hold only cards with their icon, owned ones greyed; item packs gone (cards don't show item icons). 150-run sim: 63% past challenge 3, 32% past 6, 20% past 9, 10% past 12, 8% a medal.
- 2026-12-04: Draft & Craft, ideas from The Bazaar (the user): a starting station (Draft.begin), cards taken again are upgraded (s.ups, Mat.card), Easy / Medium / Hard rivals whose cards their shop then sells, selling cards (Draft.sell, CardSell). Not wanted yet: special abilities, extra lives. DRAFT_TIERS retuned; 100-run sims, a medium station each time: 53% past challenge 3, 36% past 6, 25% past 9, 18% past 12 (just before the last small rise in goals, always easy won 36%, always hard 10%).
- 2026-12-04: iPad layouts (the user played it at that size): Tok.wide() / Tok.up(); the challenge hand one row (HandView.one_row), its buttons and the last card's row in one strip over it, the mat edge to edge with cards down to 1.15 tall (WIDE_*). New Game: the mode, then the slides (RunFlow.mode_picked).
- 2026-12-04: Draft & Craft (the user): a station's elements show in the gathering window (RollPopup.pool, StationScreen.element_row), not in its shop; no bulbs or Collections there; tier 1 cards sell for nothing, others for an element per suit on them (Draft.pays).
- 2026-12-04: the project audit's fixes (the user: "fix everything"): App and DisplayMatScreen split into child nodes (`app.check_flow`, `mat.hand`, ...): shared state stays on the parent, a part holds one job. Not chosen: a feature-per-autoload event bus (the parts share too much state). theme.tres styles don't apply to a label measured before it's in the tree: such labels keep their own font. A tapped shop card updates only its ring, the bench and Sell (StationScreen.select).
- 2026-12-04: The Display Mat's redraw (the user: "optimize the display mat redraw"): nodes that still look the same are kept in place (DisplayMatScreen.keep: cards by name, look and size; the chip row by what it shows; meter, page, hand); a full check 33 to 11 ms. Not chosen: drawing each part by its own signal (each part must then know every rule that changes it). Its buttons, chips and slots are scenes (put() places the scene's own nodes), a sample mat shows in the editor (EditorSample); shared boxes in ui/theme/styles, 16 repeated colours named in tokens. Left: the 80 or so one-off colours and boxes, where they're used.
- 2026-12-05: Draft & Craft second version built (item I): capstone start, paid cards, station requests and rules (rival orders), 48 badges (core/badges.gd), the capstones' bonuses, Tier IV and galactic packs (a galactic pack never takes Tier IV's place), DRAFT_TIERS retuned on 150-run sims: 82% past 3, 66% past 6, 55% past 9, 47% past 12, 32% a medal. Left: Maglev's skip re-runs Fertilizer/Crystal on the old mat and isn't shown rolling; badges have no chips in the count.
- 2026-12-05: Maglev Train's bonus is Freight (deck's tier 1 cards +3; the user), in place of the skip. Badges on the mat page's top edge from the right (DisplayMatScreen._place_badges) and a Badges tab (_badges, MatButtons 'badges').
- 2026-12-05: Draft & Craft runs in shared codes (the user: "a way to export my runs to you"): the same ELM1 code (History ⧉ Share). Draft.note() logs every choice in s.draft.log ({n, k, got, of, ...}: capstone, pack, card (lv, paid), skip, badge, galactic and its picks, station ("name score"), build, remove) and each challenge (k "check": q, t the breakpoint, goal the station's score, m, elements held, ups); History keeps it as "draft" with the end "deck". tools/run_code.py unpacks it unchanged.
- 2026-12-12: new map art (the user's): `backdrops/map_phone.webp` (9:16) and `map_tablet.webp` (3:4), picked by shape in `MapScreen.art()`, also by the Draft board. One set of station anchors (map.tscn, now their centres) fits both; the layout is the user's own, placed in the editor: don't move it unasked. Straight dashed paths, their whites stronger for the bright grass; winding roads were tried and scrapped for now (the user: simpler, and the reveal animated better; code in git 2c5926e).
- 2026-12-12: Draft & Craft: the reward window holds the gathering (RollPopup.reward, LockInReward.hold); the challenge ends at Nice, the board pours after the gathering.
- 2026-12-12: Draft & Craft reward nodes, the rules: s.draft.nodes (16, `got` once passed), Draft._pay_nodes in finish(); card nodes wait in s.draft.queue, the first open as Draft.prize(), closed by take_prize(names) ([] = Skip and Gather's). Step 3 must show prize() before the usual choices and on resume, and close one with no cards left (everything gold) itself. SAVE_VERSION 5.
- 2026-12-12: Draft & Craft step 3: the reward nodes on the board (DraftBoard), Collect, CardPrize for a node's cards (also on resume); `Juice.to_inventory` shared with RollPopup. Steps 2 and 3 released together.
- 2026-12-12: Draft & Craft tier 1 suits: DRAFT_TIER1_SUITS -> Catalog.draft_card() (Mat.card() uses it in this mode; mat_card() stays Classic's). Saves v6. Hand.mat_full waits while Convert could pay.
- 2026-12-12: Draft & Craft selling (F4 step 4): phase "sell" from Draft._now_ready while s.draft.buyer is set; Draft.sale/sell/most_sold, MatChoice._sell_page. Draft._drop takes a card out with its ups, cardBonus, gains and marks (Black Hole and Ecosystem too).
- 2026-12-12: Draft & Craft: Ecosystem counts activations, never reset (DRAFT_SIGNATURES: a capstone's text in this mode).
- 2026-12-12: Draft & Craft: the capstones' one-time bonuses removed (Draft._built, remove_card, 4 stations, gift badges; the user). Saves v7.
- 2026-12-12: Draft & Craft: a beaten station's map comes last (the user): s.draft.unmapped from finish() until phase "map" -> Draft.advance(), which pays the nodes; DraftFlow._draft_next shows the board. Older saves need nothing: without the flag they go on as before.
- 2026-12-12: Draft & Craft: badges bounce in the count (the user): MatCount.all_beats() scores the mat without the badges, then adds them back one at a time; the difference is each one's beat. A hand card tapped always shows the mat page (MatHand._lift).
- 2026-12-13: Draft & Craft's packs before the map (F7): s.draft.unmapped after every challenge, not only a station's (Draft.stop_unmapped() tells them apart), nodes and stations in Draft.advance(). Saves v9. MatChoice._jump: from the right, a redraw goes on mid-flight (meta "slot": where a card lands). StationPick emits `picked` on its burst and frees itself; RollPopup throws the dice out of burst_at.
- 2026-12-13 (2): hub buttons' own sounds (HubBar.SOUNDS by cmp, the button "quiet" to Juice; make_sounds.py hub_*), every sound's treble cut at 2600 Hz (TOP): low and oaky is the rule for all sounds (the user); the hand's return one soft brush ("hand"); board nodes plain circles paid at once; only the paths from here on the map; the strip's balloons switch in one tap; a card's ⭐ inert (Collections' focus gone).
- 2026-12-13 (3): Settings in the top right corner everywhere, Draft & Craft's Map at the bottom left any time (item O).
- 2026-12-13 (4): Draft & Craft's gathering actions (item P): DRAFT_ACTIONS, Draft.action(), StationPick.tile(), tools/action_icons.py.
- 2026-12-13 (5): StationPick's suits 25% smaller, on the border (SUIT, ARC), for stations and gathering alike. The first of a play-through batch: more notes coming.
- 2026-12-13 (6): stations aim at the 2nd breakpoint: Draft.MOST 0.3 -> 1.0, OPENING 30 -> 120, NEAR (boards tried till 75% of it); at the 2nd breakpoint itself early on, 220-480. Not simulated: to judge by play (the user wants data on it). Station window without its meter (OrderInfo._goal gone). Turn banner centred: labels are measured in the tree. Shot state draft_turn. ui_play's "nothing starts under it" failed once in 3 runs: random, watch it.
- 2026-12-13 (7): Draft & Craft's cards are bought at the choice again (the user): Draft.price()/can_buy(), choose_card spends; Hand no longer knows about costs. Board node cards stay free, packs too. Pass is the hub's middle button with nothing picked, in every mode (HubBar faces pass / pass_lit, MatHand.can_pass(), PASS_AFTER guards a double tap on Play; it still asks while a card fits); Body/Pass gone. "?" gone from every challenge and all of Draft & Craft; Classic keeps it between challenges (the only way to the Inventory's tour). Draft & Craft: MatButtons.show_suits() is the counter under the mat, in the atom button's stead; Gather left of Take; the hand sits on the hub, between the corner buttons (HandView.front_clear: its cards about a fifth smaller on a phone). CardPop faded every suit in this mode (Game.suit_held counts Classic's elements): fixed. Shot state draft_short. Not simulated: how tight buying is, to judge by play. ui_play's random "nothing starts under it" was the test's: the last run's curtain opened the mat anew; it waits for it now.
- 2026-12-13 (8): a beaten station's window: RollPopup.station_pill() (the opening's, shared) over "Challenge Complete!"; LockInReward.success is the station's name. The gathering title: "Choose an Activity!".
- 2026-12-13 (9): a beaten station's rewards read as one (the user): MatChoice.station_head() over the Quark Meter from gathering to selling, while draft.buyer is set (RollPopup adds its own in the same place); Draft._display_cards offers the display's cards, its pack only fills in. Shot state draft_won_cards.
- 2026-12-13 (10): the user's play-test batch. The map: the same track (a redrawn, winding one was turned down at once: keep the path), its stations in the turns' middles and level (DraftBoard._legs), nodes a third apart (Draft.NODE_AT), Draft & Craft's own HubBar on it. Its rewards are gifts: CardPrize "You Found This!", Nice, Draft.take_prize() takes no choice. Cards in the hand: ItemCard opts.hand (name on top, stations 30px). MatChoice._take() flies the big card itself. HubBar.BACKS: Draw blue, Discard red. LockInReward's challenge icon left of the meter.
- 2026-12-13 (11): a capstone in a card choice is 2 places wide (MatChoice._places), from a beaten station too (Draft._display_cards: 1 other card with it); its big card lies in landscape (CardPop.side_card lying). The big card always fits on the screen. No UnlockReveal in Draft & Craft. Shot states draft_cap_cards, draft_cap_big.
- 2026-12-13 (12): Draft & Craft ends at the board's finish, not at challenge 24 (the user; its pace stays as tuned, 20 to 24): Draft.finish_due(), set as draft.grand by advance(); Draft.grand(s) replaces FINAL. Past challenge 23 the breakpoints stay at the 23rd's (Draft.breakpoints). The medal is followed by the end screen, the board was filled before. No "/ 24" on the shutter, History or the menu. SAVE_VERSION 10. Shot state draft_finish.
- 2026-12-14: Draft & Craft's tighter run, F9 steps 1-6 (Release A). Draft.stage(s) (challenges 1-5, 6-12, 13 on) decides cards and rules; dice(), badge costs, reroll(); map nodes "up" and "card"; rules dayOld, shortCircuit, eclipse (order.of). Found in the checks: no station's own rule counts on its display (Cave-In left Deep Mine 114 of 480); stations offered are ones whose rules cost the last mat something; a display draws from all its station's cards, not the better two thirds (OFFERED replaces HARD: the Greenhouse stuck at 220 of 480 at challenge 10), and from challenge 6 its tier 1 cards aren't among those to win. Still weak: the Greenhouse around challenge 12 (about 320 of 700). SAVE_VERSION 11.
