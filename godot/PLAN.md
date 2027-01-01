# Elementia in Godot: the plan

**Every session starts here:** `git status` (the user may have edited scenes
in the editor), then "Where we are" and the queue. Player-facing changes go in
`CHANGELOG.md` (the record the user keeps); the step-by-step history of the
port lives in git (this file before commit "PLAN.md trimmed", 2026-11-27).

## Where we are

The game is complete and playable: Classic, Hard, Zen, Missions and Draft &
Craft, published to the website after every batch. Draft & Craft is what's
being worked on; its design and every step built are in `MECHANICS.md` ("F"
to "F14"). The milestone review (`REVIEW.md`, R1-R13) is done but for its
phone check.

## Work queue

In this order unless the user says otherwise. Only what is open: finished
steps are in the log, MECHANICS.md and git (this file before commit "Review
R13", 2026-12-24).

### The 2026-12-24 batch (the user's notes; first in the queue)

One step at a time, in this order. "Found" is what the code does today.

**Step 1. Quick fixes**: done 2026-12-24 (log).

**Step 2. The end of a run**: done 2026-12-24 (log), with the Tier III and Top Cards packs.

**Step 3. Ability rules**: done 2026-12-24 (log), with Forest's and Greenhouse's Tier III packs filled up. To watch in step 8: Robot's x3 (a shiny card in 28% of early choices, 74% of late ones), Layer Cake's x3.

**Step 4. The capstone button and numbers**: done 2026-12-24 (log).

**Step 5. The station header's colour**: done 2026-12-24 (log).

**Step 6. Collections window**: done 2026-12-24 (log).

**Step 7. Confirm the station picked on the board**: done 2026-12-24 (log).

**Step 8. The runs, read**: done 2026-12-24: `playtests/2026-12-24_report.md` (17 codes fetched, 11 runs on the current board). Its 4 proposals wait for the user. All played before this batch: Robot's x3 and Layer Cake's x3 still to watch in new runs.

**Step 9. The simulator plays like the user**: done 2026-12-24: `playtests/2026-12-24_simulations.md` (80 runs, all 8 capstones). New runs: their codes in `playtests/`, then `tools/read_runs.py` (habits; or a simulation next to the real runs).

**The balance talk** (built, 2026-12-26): every decision, open question and measurement is in **`BALANCE.md`**; read it before going on, keep it current after every answer of the user's. All 8 steps are done. Still to watch in the user's runs: how often the capstone turns gold, the galactic station cards (not simulated).

**Step 10. Classic: a deck of 20, and the capstones' abilities**: done 2026-12-26 (log; MECHANICS.md "F17"). To watch in the user's runs: Classic's balance (not measured), Robot with no passive.

**Step 11. Trick Taking mode.** Paused by the user (2026-12-26). Brainstorm only, nothing built: MECHANICS.md "H".

### The Station Shop: review and polish (asked 2026-12-28; round 1 done, next: the user's notes, round 2)

Goal: sound code, smooth moves between its screens, and a cleaner look. Worked in rounds: round 1 below, then the user's notes, then round 2.
Every screen of it: `python godot/tools/shot_diff.py shoot godot/build/shop draft_shop draft_shop_part draft_shop_pick draft_badges draft_swap draft_boosters draft_cards draft_won_cards draft_sell draft_craft`.

**Found in the code, the screens and the film, 2026-12-28:** all done with S1-S3 and E.

The film: `tests/manual/shop_film.tscn` (every change of screen, a picture each 50 ms). A relaunch in each screen: `flow_audit.tscn -- --only shop`.

**Round 1** (each step built, checked, committed; published together):
- **S1. Sound:** done 2026-12-28 (see the log). Sell and Craft's screen moved out of `mat_choice.gd` with E (`mat_trade.gd`).
- **S2. Moves:** done 2026-12-28 (`mat_moves.gd`): into a screen, the shop is pushed off left and the screen comes in from the right; Back is the reverse; header, element bar and Convert stay. Elements paid fly from the bar to the thing, a sale's into the bar, a pack bursts in the page's middle. Left: the hub's buttons already turn to the shop's while a sale is still counted.
- **S3. Look:** done 2026-12-28: B, C and D; the badges held at the section's right end ("You have 4/4"); no glow round the shop; a small pack's name in two lines at most.
- **S4.** Done 2026-12-28.

**Round 2:** the user's notes from the pictures and a run, small steps. So round 1 keeps sizes, gaps and colours as constants at the top of `mat_shop.gd`.

**Decided (the user, 2026-12-28):**
- **A. Badges:** they still open their own screen, with as few taps as possible: the badge tapped arrives picked, ready for Buy on the hub (built with S1).
- **B. Section names:** plain text on the parchment, no bands, between two thin lines: they must make a clear break between the sections (the user, 2026-12-28).
- **C. Badge texts:** the dark card behind them stays: it stands out and shows which badge the text belongs to.
- **D. The shelf:** no compact row, no added UI; the picked part's big card stays. A checkmark in the top right corner of items the player already has, the text "Upgrade" under them.
- **E. Sell and Craft:** built 2026-12-28 as approved (`mat_trade.gd`): one screen, two tabs, the list, one bench at the foot. Sell rows show what they pay, best first; Craft lists what can be paid for first. **The Crafting Bench, every mode:** the parts lead by an arrow to the finished item on the right, no green Craft button: the hub's middle button is Craft while it's open (greyed: what's missing bounces). X closes it. The whole element bar on it, its strip running in under Convert. On the shop's own screens the hub's button left of the middle is Back (Discard in a challenge), the right one Continue (Draw). The bench riding on the Convert tray and the Market's window keep their own Craft button: the hub's middle one is Close there.

### Recipes instead of collections (the user's go, 2026-12-27)

1. **The swap:** built 2026-12-27, every mode (rules: "Decisions"). **Collections are off altogether for now** (the user, 2026-12-28), the 8 station sets too: `Mat.collections_on`, true brings back their points, window, button and trophies (`Mat.collections(true)`: all of them in the data).
2. **Recipes the player can hunt** (researched 2026-12-27: `playtests/2026-12-27_recipes.md`; the 4th late pack felt forced to the user, 2026-12-28; **recipes stay as they are**, the user: carefully balanced in Classic).
   - The parts shelf: built 2026-12-28 (MECHANICS.md "F15").
   - Craft: built 2026-12-28 (MECHANICS.md "F15").
   - The opening packs: tier 1 but for 2 tier 2 cards: built 2026-12-28. To watch: the first challenges (`tests/sims/openings.tscn`: Homestead opens weakest, about 50-60 from a typical first display).
   - Parked: 6 fixed + 6 random starter cards per capstone, late Tier II packs, a free tier 2 card.
   - The brief: packs, how often they come, how cards appear, and recipes that
   are bottlenecks, impossible or too hard may all change. Never by forcing it: see "Decisions". Wanted: tier 1 and about 10-point tier 2
   recipes early, about 20 points in the middle, tier 3 as a reliable end-game strategy for a player who knows what to look for.

### Crafting in both modes, and merging (talked through 2026-12-28/29; A built, B and C wait for the user)

**What 7 runs showed** (codes GW64JS, E5FHMF, EAMRNW, KZHNPC, JX6X5F, F69HCE, TATFNX; replayed with the real scoring, a few turns only roughly):
no capstone turned gold; of 36 capstone parts 18 were held, 7 offered and not taken, 11 never offered; 3 to 19 elements left over;
1 part bought off the shelf, 20 crafts. Recipes whose item isn't on the mat paid 1 to 9% of a run's score, 55% in GW64JS (Fruit Cake with Secret Recipe).

**The user:** a bonus for an item that isn't on the mat feels strange, it's unclear where it comes from; the item should be on the board. Hunting a recipe,
a capstone's above all, feels close to impossible in Draft & Craft, and is what Classic does well: look at it from Classic's side.
Crafting and upgrading felt really good. Part merging: eager to play-test it, not decided.

**A. Merge Mode** (built 2026-12-29, waits for the user's play-test): its own mode on Draft & Craft, no silver or gold cards
(the user). Rules: MECHANICS.md "F18". To settle from the runs: the x3, whether the capstone's own gold stays, Robot and Space Station.
Runs share by their Run Code; the log has every "merge" and "unmerge".

**A2. Duel Mode** (built 2026-12-29, waits for the user's play-test; "Merge Duel" until that evening). Rules: MECHANICS.md "F19". Ages,
capstones, crafting and stars since 2026-12-30. Measured then (12 robot duels): 13 of 24 capstones finished, about half of them in age 2; 38 / 31 / 24
turns in ages 1 / 2 / 3; 4 crafts a duel; the robots end with about 10 elements unspent, so crafting may be too cheap. To settle by play: the prices,
the other four capstones, age 2 with no elements for who merged nothing in age 1.
Researched 2026-12-29 (Splendor, Splendor Duel, Jaipur, Gwent, 7 Wonders Duel, Super Auto Pets, Cascadia, Stacklands), not built: holding a river
card for later, a robot that blocks, one last turn for the other player once a display is full.

**B. Classic learns from Draft & Craft** (to talk through): Classic has the hunt (stations chosen freely, whole shops). Candidates, best first:
upgrades to silver and gold (it has none); merging, if the test is good; gold capstones; badges; a challenge more often than every 3rd turn.
Not packs or a random shelf. One at a time, each played before the next.

**C. Draft & Craft** (waits for B): any station at a stop, whole shelves (tier 1 and 2), crafting after every turn, a capstone's gold crafted.
Stops and totals stay fixed numbers.

### The animation overhaul (asked 2026-12-26)

Goal: the board reacts to a play by how much it adds ("+X"), each capstone's
button has its own show, and collections on the board move a little.

**Found:** every play looks the same, +5 or +500. `MatHand.hand_play()`: the
collection window, then the combo banner (1.5 s), then `Game._changed()`
redraws the meter at its new score while the cards still fly (0.3 s): the
reward shows before its cause. A capstone's button only flies its window onto
its icon (`CapConfirm.land_on`). The Lock-In count already has its bounces.

**Steps** (one at a time, each released):
1. **A preview page:** built 2026-12-26, `tools/play_feel.html` (the 4 sizes on a mock board, sliders, Copy). The user kept its starting numbers.
2. **The play:** built 2026-12-26 (`ui/screens/mat/play_show.gd`, numbers in `Juice` "Play"). Cards land with weight, the board reacts, "+X" flies from them into the meter, which counts up as it arrives. 4 sizes by share of the station's goal (Classic: the top breakpoint): under 10%, 10%, 25%, 50%; the biggest only for the best play of the challenge so far.
3. **The goal reached:** the play that crosses it lights the whole meter, once a challenge.
4. **The buttons, 2 first:** Coral Reef (a wave takes the hand, the 10 new cards come in on it) and Robot (a scan line over the board, silver and gold cards light up as it passes).
5. **The other 6:** Homestead (the card sprouts leaves, swells, +5), Maglev Train (3 cards streak in on a rail of light), Ecosystem (leaves rise from the discards into the Forest combo), Fruit Cake (complete recipes hop in layers, x2 turns to x3), Metropolis (the new slot rises like a building), Space Station (3 crates drop in; after its balance step).
6. **Collections on the board:** completed, a gold line joins its cards once; after that a slow glint over them, one collection at a time, every few seconds.

**Rules:** never holds up a tap (under about 0.9 s; the next play finishes the
last one's show at once); drawn only, tap areas don't move; `Juice` and its
Inspector numbers; Low motion: just the score counting; no full-screen flash;
`Juice`'s own random numbers, never the dice's; the redraw budget holds.

**Decided (the user, 2026-12-26):** big is a share of the station's goal, the
biggest only for the challenge's best play so far. The biggest: the board
jolts, the cards around ripple, sparks; no whole-screen shake. The combo
banner shows as the cards land, no longer 1.5 s before they fly (replaces
2026-12-03's order).

### After the batch

1. **The phone check** (closes the review), on the user's phone over adb: the
   feel of the motions and tap to hurry, the menus' pause and Continue, the
   Share button, the new Draft & Craft, loading time and memory.
   Also: the redraw budget's "draft: choice tap" sits on its limit (28-31 ms of
   30, 2026-12-24: 2 of 5 runs fail by under 1 ms). See how that tap feels on
   the phone, then make `MatChoice`'s redraw cheaper or set the limit anew.
2. **Draft & Craft's balance**, from the user's next runs (codes read with
   `tools/run_code.py`). Fixed numbers only: `DRAFT_STOPS`, `DRAFT_TIERS`.
   - Asked 2026-12-21: make the stations tougher now, or after a run with the
     new opening packs? (Fruit Cake beat them 2.6 to 14 times over.)
   - To watch: Ecosystem and Homestead take twice as long (REVIEW.md 78); the
     2nd and 3rd stations are the wall, the last ones easy (79).
   - To judge while playing: which suits run short (`DRAFT_STATION_SUITS`),
     Convert's rate, the Power Plant's badges (the user: they feel boring).
3. **Sound:** the user's by-ear pass on the phone (`data/sounds.json` is the
   balance, `tools/make_sounds.py` makes the files). Music: the user brings
   their own; then a Music switch in Settings.
4. **To talk through first, then build:**
   - A station banner in Draft & Craft while at a station but not playing a hand
     (the user, 2026-12-16): the station's icon, name and its elements, like
     Classic's. Choices after a station have one (`MatChoice.station_head`).
   - Mega Projects; Adventure Mode.
   - Catalysts, Stakes, Station events (MECHANICS.md, its first part;
     godot-grill). The user, 2026-11-27: choosing between 2-4 options is the
     heart of it.
5. **Release:** store builds and app identity ("Open questions"); before it, an
   engine built without 3D (REVIEW.md 83: about 5 s off a first visit on a
   Windows PC; needs a compiler download).

**Parked, not built unasked:**
- Gathered elements fly into the element strip, not the Inventory button; the
  strip's icons grow while a choice costs elements; a single gathering option
  says "Tap to gather elements!" (the user, 2026-12-16).
- Draft & Craft: build your own starter deck, or a ready-made one per capstone
  (needs a card collection across runs). If 4 opening packs feel random: 2 gift
  packs plus 6 picks of 1 of 3 (2026-12-18).
- The capstone button recharging at each station (hurts Prized Crop).
- Spotlight: a rule that helps, a station's cards score double.
- iPad: the element strip is tiny, an empty band over Draft & Craft's hand
  (seen 2026-12-16), the Showdown is small (REVIEW.md 41).
- Backgrounds: the results screen's, and Ghosts and Missions over the title art.
- Fixed motions in AnimationPlayer; a colour-blind check of the suit colours.
- The HTML game's older ideas: `archive/BACKBURNER.md`.

## Ground rules

How to work is in `CLAUDE.md`, how the code works and why in `README.md`. Only
here:

- Ask before any download (file, source, size). Noto emoji are pre-approved
  (`tools/fetch_icons.py`); the Kenney CC0 sound packs too (2026-11-27).
- The keystore and its password stay outside the repo. No personal info in
  external requests.
- CLAUDE.md changes only when the user asks (last: 2026-12-24, the review's
  lessons).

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
  ../elementia-site and pushes main, then master to `source`.
- **Exports keep scenes as text** (`editor/export/convert_text_resources_to_binary=false`):
  Godot 4.7.2's binary conversion dropped overrides on instanced children
  (the welcome Play pill's hidden "OK" showed through, web and phone).
- **Always pass `--quit-after <frames>`** to test runs: a script error
  doesn't quit Godot, it just sits there forever. A run cut off there exits
  0 with no pass line, so never trust an exit code or a grep: run checks
  through `tools/check.py`, which needs the pass line too.
- **Which check when:** CLAUDE.md "Checks". An intended visual change: look at
  `build/after/diff_<state>.png`, then `check.py accept` (takes only the states
  the last run shot). The states are `tests/shots/shot_states.gd`.
- Tests run as scenes (`res://tests/x.tscn`), not `-s` scripts, so the
  autoloads (Data, Rng, Game) are there.
- After adding a new `class_name` script, run the import once
  (`G --headless --path godot --import`): class names only register then.
- GDScript can't infer a type from untyped values (`var x := dict.key ...`
  is a parse error): write `var x: bool = ...`.

- Ghost codes (MECHANICS.md "F12"): https://elementia-ghosts.ben-andrews-18.workers.dev, a Cloudflare Worker with KV storage `GHOSTS`, on the user's account; source in `ghost_server/`. Deploy: `cd ghost_server; npx wrangler deploy` (Wrangler signed in on this PC, 2026-12-18). Free plan: about 1,000 new ghosts a day.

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
| Web build (+ publish) | `python godot/tools/web.py build \| "What changed"` |
| Screenshot | `G --path godot --quit-after 300 res://tests/shots/shot.tscn -- --screen <res path> --out <png> [--save <json>] [--scale 2]` |
| Icon sheet | `--screen res://tests/shots/icon_sheet.gd` |
| Before/after screens | `python godot/tools/shot_diff.py shoot godot/build/after [state ...]` (one Godot run) then `... diff godot/build/before godot/build/after` |


## Architecture

In `README.md` (2026-12-20): the folders, the autoloads, one tap's round
trip, the house rules and the glossary.


## Decisions

- 2027-01-01 (the user): new item **Basket** (Greenhouse, unlocked by the Homestead, tier 2, 1 Earth): Plant Fiber + Water, 12 points (Book without its Tools, 13).
- 2026-12-30 (the user): Duel Mode uses the screens that are there: **crafting on the Items screen** as Hard Mode's My Recipes, the goals in **Classic's To-Do List** (replaces the icons along the top and the window of its own).
- 2026-12-30 (the user): Duel Mode has **3 ages** (tier 1, 2, 3), always all played, a **capstone goal** chosen from 3, **crafting** of earlier ages' items for elements, and **stars** (1, 1, 2, capstone 1). The **deck is never trimmed** to what capstones need: other big items stay a way to win. Replaces the one continuous deck and best of 3.
- 2026-12-29 (the user): Duel Mode follows **Draft & Craft's whole UI system and theme** (hub, mat, element strip, deck list for the inventory).
- 2026-12-29 (the user): Merge Duel is called **Duel Mode**. Each player has an **inventory** of every card played or made, for the whole duel: not playable, but parts for any later item.
- 2026-12-29 (the user): the **Unknown Element's icon is the colour wheel** (`suitdisc:any`) everywhere, no longer the "?" square; the same picture as a price of any colour. `assets/icons/v2/unknown.png` is no longer used.
- 2026-12-29 (the user): Duel Mode plays through **one continuous deck** (tier 1, 2, 3) over all its rounds: a round ends when neither player can play onto their display, the next goes on with the same river and deck, and **each player's elements are all that's carried over** (replaces the 2/2/1 slots by tier). No cards peeking behind the river's. A river card can be broken down into a wild element.
- 2026-12-29 (the user): Duel Mode: a turn is **a merge or a card, not both**; **best of 3 rounds**, a round ends when both displays are full, both are cleared between rounds.
- 2026-12-29 (the user): Duel Mode's river has **2 tier 1, 2 tier 2 and 1 tier 3 slot**; a card can be taken only with **its elements already on the display** (replaces the one deck in tier order).
- 2026-12-29 (the user): Duel Mode draws from **one deck in tier order** (1, 2, 3), each tier shuffled; players are to see the whole deck over a full game.
- 2026-12-29 (the user): **merging starts at an icon on the display's open spots**: a tap lists the items to choose from (was: their pictures along the display's foot).
- 2026-12-29 (the user): **Duel Mode**, a pure test of its own: 2 players (a simple robot for now), a display each (the full 8 slots, never growing; first 4 over 4 tier 1 ones), a river of 5 shared cards from every item, one taken a turn. No capstones, packs, Quark Meter or challenges.
- 2026-12-29 (the user): **the merge test is its own mode**, on Draft & Craft (quicker to test than Classic), with no silver or gold items yet: only the merging is on trial.
- 2026-12-29 (the user): upgrading has its own menu in the Station Shop; Craft lists only new items.
- 2026-12-28 (the user): no item names on the Display Mat, for any item; the hand's cards keep theirs. In the hand's top row the pictures are as big as on any card, their foot hidden behind the front row (was: shrunk to fit).
- 2026-12-28 (the user): choosing a capstone shows its two abilities only; what turns it gold is not there (`Ability.box`: only on the run's own capstone's card).
- 2026-12-28 (the user): the Station Shop's look: A to E in the work queue, "The Station Shop: review and polish".
- 2026-12-28 (the user): the Station Shop sells parts: as many as the player can pay for, any 1 element for tier 1, their own for tier 2 (from challenge 7); an owned one turns silver or gold. At a station the elements held are a bar over the hub, the same place and size on all its screens, joined to Convert at its right; Back is the hub's Discard place on the shop's own screens; Continue is the hub's Draw button there (greyed on the shop's own screens), the middle one only buys; no Collections button there. The shop from the top: badges, packs, parts, Sell and Craft.
- 2026-12-28 (the user): **a capstone turns gold with its own full recipe on the mat** (was its station's whole set).
- 2026-12-28 (the user): **collections are out of the game for now**, in every mode: no points for them on the mat.
- 2026-12-28 (the user): **the opening packs** are tier 1 cards but for 1 or 2 low tier 2 ones (about 10 points) per capstone; Metropolis always gets its Building. Built as 2 each: 1 of the capstone's own station, 1 from any of the packs. Replaces the opening's whole collection (2026-12-21).
- 2026-12-28 (the user): **Craft** at any Station Shop: with all the parts of an item in the deck, pay the elements on its card; the parts stay. Never capped by tier or challenge: whoever has the parts can make it. On Classic's Crafting Bench. (Replaces the same day's first version: parts traded in, free.) Claude's details: recipes of 2 parts or more, any station's items, a tier 1 item (no elements on its card) costs any 1, an owned item is upgraded.
- 2026-12-27 (the user): **never force the packs.** Cards on offer are not picked because the player needs them: no guaranteed recipe, no "always one that fits". Make recipes huntable by what packs hold, how often they come, how cards appear, and the recipes themselves. Changes there need data first.
- 2026-12-27 (the user): recipes instead of named collections, every mode. A recipe whose parts are all displayed pays its item's points, with or without the item there; with it, the item scores x2 as before. The window after a play shows the recipes it completed. Only the 8 "<Station> Complete" sets stay; Grand Opening and the Collector challenge aren't offered any more. No "!" on the Collections button. Claude's details: without the item, at least 2 of its parts must be displayed (one Furnace would finish four), and items still locked don't count.
- 2026-12-27 (the user): the challenge hand: no fan. 1 to 5 cards in one row; 6 to 8 are 4 below and the rest above, the 9th below, the 10th above, the top row's names tucked under the bottom row. A tablet keeps its one row. A hand starts with 6 cards (was 7). A picked card keeps its size (raised, ticked): the last one tapped is in the row over the hand (an enlarged card covered its neighbours). Hand and display cards share one face (`BandCard`): a two-line band in the station's colour (points, stations; then tier under the points, elements), icons large (19.5 on a 61-wide card), all in the same circle, never wrapping (3 or 4 elements lap); a bottom row of 4 or of 5 fills the width; no tier on the display. The deck's button is in the row under the mat, Draft & Craft's element counter under it; Collections shows only with a deck or item list.
- 2026-12-26 (the user): Classic, Hard and Zen: at most 20 cards in the deck (`DECK_MAX`), the player's choice, and one capstone at a time with Draft & Craft's abilities (MECHANICS.md "F17"). Missions keep the older effects and two capstones. No gold capstones there. Ends the Mega Projects pairs.
- 2026-12-24 (the user): every collection a play completes, known or new, shows in one window; new ones gold with "New"; a station's whole set bigger, its picture the card's background, with its own fanfare. No hints toward them. Known ones only: the window goes by itself; a new one waits for "Nice!".
- 2026-12-24 (the user): a total of 50,000 ends the run at once, stations not faced yet are skipped (stations still chain below it).
- 2026-12-24 (the user): Tier III packs hold only tier 3 cards (20-29 points) of the suit or station on the pack; Top Cards every 25-29 point card and Cruise Ship (13), which is in no other pack.
- 2026-12-24 (the user): a station with fewer than 3 tier 3 cards (Old Growth Forest, Greenhouse) fills its Tier III pack with its highest-point tier 2 cards.
- 2026-12-24 (the user): abilities. Robot: cards on offer silver or gold 3 times as often. Deep Mine: 3 tier 1 to a slot, no points. Ecosystem: 1 more discard; its button counts the discard pile's Forest icons in the Forest combo; never offered Wormhole. Fruit Cake: Layer Cake, complete recipes x3. Space Station: never Cruise Ship.
- 2026-12-21 (the user): a station lost to a ghost gives no badge or cards. Every station's opening packs hold one whole collection (`DRAFT_START_SETS`); new collections only as a last resort.
- 2026-12-20 (the user): one Draft & Craft mode, no full or Quick. Station 0, stations 1-6, a finish flag at 50,000. A challenge every turn; one shared challenge a stop, 1 of 3 stations to face it at. Any finished run can be shared as a ghost; a race shows the ghost's board every turn, on the same challenges. Old ghosts were dropped.
- 2026-12-20: **Runs are shared by a 6-letter code** (the user), as ghosts are: History's share button sends the run to the ghost service (`POST /run`, `GET /run/CODE`), `tools/run_code.py CODE` reads it.
- 2026-12-20: **Ecosystem's passive** (the user): +1 multiplier for each tier 1 card in the discard pile (was Forest cards discarded).
- 2026-12-20: **The display is full a station earlier** (the user): it grows after stations 1, 2, 4 (Quick 1, 2, 3).
- 2026-12-20: **The board is a cribbage board** (the user): stops, station goals and the finish are fixed numbers, the same for every player; never goals that scale with the player's own scores, not even offered (also in CLAUDE.md). Quick finish 60,000: the full game's first 7 stops (1,000, 3,500, 6,000, 12,000, 22,000, 40,000, 60,000; the user, 2026-12-20, was 75,000 with uneven gaps). Capstones should feel different (Robot strong early, Metropolis big late), not be evened out.
- 2026-12-20: **Draft & Craft: stations chain, elements held score, one draw and one discard** (the user; MECHANICS.md's table): a score past two stops gives two stations in a row; every 3 held elements of one colour +1 multiplier to that colour's combos; draw and discard once each a challenge (Steady Hands +1 draw, Low Tide +1 discard, Spare Battery +2 multiplier if unused, Dig Deeper +2 cards, Blue: no discard). The capstone button stays as it is (a recharge parked).
- 2026-12-20: **Draft & Craft's board is fixed**: the same stops and finish every game (`DRAFT_STOPS`: 1,500 / 3,500 / 6,000 / 12,000 / 22,000 / 40,000 / 60,000 / finish 100,000), set from the 3 ghost-server runs (M3BRG9, MTMJGP, S49GBB). Replaces the form-based legs (the user).
- 2026-12-19: **One shared challenge pool in every mode** (godot-grill with the user): requests, restrictions and rules (Flood, Cave-In, ...) are one list; each mode only sets when it gets harder (Classic: requests to turn 15, easy from then, hard from 21; Draft & Craft stations: requests in stage 1, easy in the middle, hard late; races: requests 3-6, easy 7-10, hard 11+). Gentle rules (Low Branches, Day-Old, Keep Off the Grass) count as easy, the harsh ones as hard. Stations no longer own challenges: each offered station gets one drawn at random when offered, seen before choosing (1 of 3). One challenge per check; the two-suit ban stays a hard restriction. Reroll as before. Replaces STATION_CHALLENGES' request/rule pairs (the table now only gives a rule's home station for its icon till rules have their own).
- 2026-12-18: Showdowns are an arena split (muted red top, navy bottom, plates, two meters, big scores + VS) laid out in fixed slots sized for the biggest display at full size (the hub's room used; shrinking only if a screen can't fit it); trays are edge-to-edge darker bands, no box (the user).
- 2026-12-19: Draft & Craft board finds: plain cards only, tier 1 on the first half, tier 1 or 2+ on the second; silver/gold only by finding a card already owned; no gold, Tier IV or "up" finds (the user).
- 2026-12-18: Station displays score from the 2nd breakpoint to halfway to the 3rd, with their own capstone's passive (the user).

Recorded so they aren't re-argued. Add new ones with the date.

- 2026-12-19: The results screen is one layout for every mode, the best display its hero (layout A; Work queue 8) (the user).
- 2026-12-18: **Draft & Craft opens with 4 packs** (12 cards; `DraftPacks.START`), so the deck is bigger than a hand (7) from challenge 1: the same 6 cards were played every challenge for half the run. Then "Tap to Gather Elements!" (1 of each suit, one tap; was its station's 2 activities, 2 each), then the deck list with Start. A trial: if it feels random, Work queue 1d.e.

- 2026-12-16: **F1 dev chat** (the user): desktop debug runs only (`tools/view.py`, the editor); `godot/dev/dev_chat.gd`, loaded by App when `OS.is_debug_build()`, `dev/*` excluded from every export. An exclusive Window blocks the game's input; notes in `<repo>/.devnotes/` (png + json with the run state, git-ignored). Processed with the `/devnotes` slash command in the desktop app (not a headless `claude -p` watcher: usage), one commit per note.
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

One line per batch, newest first (details: CHANGELOG.md and git; before
2026-12-19: git, this file before commit "Review R13").

- 2027-01-01: Basket added (data only); its 🧺 picture, also the Gather button's, fetched again at 256 px.
- 2026-12-30: Duel Mode on Classic's To-Do List and Items (`RefTree.duel`, `DuelScreen.open`, `Duel.missed`, `ItemsScreen._duel_book`); `DuelGoal` and the hub's Restart and Inventory are gone.
- 2026-12-30: Duel Mode's ages, goals, crafting and stars (`DUEL` in game_data.json, `Duel.next_age`, `wants`, `craft`, `choices`; `DuelGoal`; `MergeList`'s goal marks and More).
- 2026-12-29: Duel Mode's screen on Draft & Craft's hub (`HubBar.DUEL`), the inventory in its deck's rows (`StationScreen.wide_row(..., s)`).
- 2026-12-29: Duel Mode's inventory (`side.had`, read by `DraftMerge.options`); the merge list scrolls.
- 2026-12-29: the colour wheel for the Unknown Element (`LockInReward.unknown_square`, `StationScreen.unknown_ring`).
- 2026-12-29: Duel Mode's one deck, carried elements and Break Down (`game.deck`, `side.mana`, `Duel.mana`, `break_down`, `champion`).
- 2026-12-29: Duel Mode's rounds (`Duel.merge`, `next_round`, `winner`, `done`; `game.wins`, `game.round`).
- 2026-12-29: Duel Mode's tier slots and elements needed (`Duel.SLOTS`, `Duel.missing`, `game.decks`).
- 2026-12-29: Duel Mode's deck by tier (`game.river`, `game.deck`), its count at the top; 8 full slots each.
- 2026-12-29: Duel Mode (`core/duel.gd`, `ui/screens/duel.gd`, kept in `Progress.prefs.duel`); the merge icon and list (`MergeList`, `MatMerge.spots`), shared by both. Play test sections `merge`, `duel`; screens `duel*`, `draft_merge_list`.
- 2026-12-29: Merge Mode (`core/draft/draft_merge.gd`, `ui/screens/mat/mat_merge.gd`, `DRAFT_MERGE` in the data; `s.draft.merges` marks the mode). Play test section `merge`, screens `draft_merge`, `draft_merged`.
- 2026-12-29: the shop's Upgrade (`DraftShop.open_upgrade`, phase "upgrade"; `craftable(s, owned)`, `MatTrade.TABS`): Craft lists new items only. 7 runs replayed; the merge test and Classic's plan written, not built.
- 2026-12-28: S3: the shop's look (`mat_shop.gd`): plain section names, owned parts ticked with "Upgrade".
- 2026-12-28: S2: the shop's screens push each other sideways (`MatMoves`, called from `DisplayMatScreen._redraw` when the phase changes), payments and sales seen in the element bar, packs burst; no Gold box when choosing a capstone.
- 2026-12-28: E built: the Sell and Craft screen (`mat_trade.gd`), the Crafting Bench crafted from the hub in every mode (`App.bench_row()`, `ShopRow.hub_craft`; Home's `cmp` is `craft:<item>` meanwhile, for the tutorials), `StationScreen.stock_bar`, the hub's Back (`HubBar.SHOP_BACK`).
- 2026-12-28: the shop's S1: icons bought or crafted never flew (`find_cmp` looks at direct children only; `find_in` looks deeper), so a hurried second tap on Craft also paid twice; the parts pop in after Sell and Craft; lists open at their top; no Pass in the shop's own screens (`from_shop`), Back asks for anything paid for, a Comet's badge too; coin and craft sounds only once paid; `Juice.to_inventory` frees what it flew. The badge screen: Buy, badges there at once. Tests in `_shelf_buy` and `_draft`.
- 2026-12-28: `BandCard`: no name on the mat.
- 2026-12-28: BandCard: tier squares left of the points, the name on top (also on a tucked card, one line); a challenge's deck button x1.5 (`MatButtons.DECK`) under the element counter.
- 2026-12-28: gold capstones by their own recipe (`DraftCaps.goal`).
- 2026-12-28: collections off (`Mat.collections_on`; the goldens re-recorded), the opening packs (`DraftPacks.start_packs`, `START_TWOS`; `DRAFT_START_SETS` and the item packs gone).
- 2026-12-28: Continue in the hub (`HubBar.SHOP`, `MatChoice.leave_shop`), Convert by the stock bar (`shop_foot`).
- 2026-12-28: Craft costs the card's elements and keeps the parts, on Classic's bench (`MatChoice._bench`: `StationScreen.drawer` with a `ShopRow`, its `price` set).
- 2026-12-28: Craft (`DraftShop.craftable`, `craft`, phase "craft").
- 2026-12-28: the parts shelf (`DraftShop._shelf`, `buy_part`; `MatShop._shelf`), the stock bar (`MatButtons.show_stock`), Back and Continue (`MatChoice.shop_foot`). `CapConfirm.show_price` (was `show_pack`) asks which element pays. The sims don't buy from the shelf.
- 2026-12-27: recipes instead of collections: `Mat.recipes()`, `Mat.recipes_in()`, `CollectionFound` shows both; goldens re-recorded (scores; Collector no longer drawn).
- 2026-12-27: the new challenge hand: `BandCard` (extends `ItemCard`; drawn in `_draw`, icons as children), `HandView.rows_of`, `HAND_START` 6. `ItemCard`'s hand options and the tablet's button block are gone.
- 2026-12-26: the pay window: `CapConfirm.show_pack` (a tier I pack's element chosen, `DraftPacks.choose_pack`'s `mix`; skipped with one kind held); Space Station's window a fixed size (`_most_room`), its elements beside each effect. Shot states `draft_pay`, `draft_core_empty`, `draft_core_two`. Looked at on phone size, not tried on a phone.
- 2026-12-26: step 10: Classic's deck of 20 (`Hand.deck_of`, `DeckPick`) and one capstone with abilities (`DraftCaps.works/box`, `s.capRun`; `CapConfirm` pays with chosen elements). Save version 17. The rules lock re-recorded (101 steps: the capstones' scores and the new key). Tests: `_classic_caps_tests`, `_deck_tests`, play test `abilities`; shot states `classic_*`. Balance not measured, not tried on a phone.
- 2026-12-26: the "any element" icon (`suitdisc:any`, the user's pick A: the 4-colour pie with the elements' rim and shine; also a sale's any-colour payout, was a die); prices larger: packs and badges 26 -> 34 px, the capstone's button 28 -> 32, its window 30 -> 38. Looked at on phone size.
- 2026-12-26: Station Shop: `MatChoice.back_arrow` (`from_shop`), Sell Items a `GlossButton`; the capstone's mark gone from its set's cards (`ItemCard.goal_mark` deleted).
- 2026-12-26: the balance talk's step 8: Ripples +8 a card, Tall Tree x2, Botanical Beach +8; `Badges.open_to` (a Comet gave Ecosystem the Wormhole); `you_sim --aim` (goes for the gold set) and its Space Station plays like the user's run F8BZ7F.
- 2026-12-26: the balance talk's step 7: gold capstones (MECHANICS.md "F16"), `DraftCaps.goal/is_gold/doubles`, `Mat.look`, `ItemCard.goal_mark`, `Ability._goal_box`. Tests: `_gold_tests`, `_draft_gold`; shot states `draft_parts`, `draft_gold` (and `_full`). Not tested on a phone, the balance not measured.
- 2026-12-26: the animation overhaul's step 2: `PlayShow` (`MatHand.power`: 0 to 3 by share of the goal), `QuarkMeter.count_from`; the combo banner no longer blocks; a full mat locks in after 1.3 s (was 0.9). A flying card keeps the hand's shape and lands with an even bounce, never stretched, over everything (the capstone button too) until all have settled; the combo banner is over the hand, never the board (the user, same day). A redraw or the next play ends a landing at once. Shot `play_together` holds the strongest one mid-way.
- 2026-12-25: BALANCE.md step 4: Robot's cards silver 33% of the time (`DraftCaps.shine_odds`, the opening packs and the board's cards too), Ecosystem's discard pile scores half its points (`DraftCaps.points`, `capPoints` in the score).
- 2026-12-25: BALANCE.md step 3: 9 badges replaced (`core/badges.gd`; old ones `gone` in the data, kept by runs that hold them), Mulch's station icons in `s.homes`, Metal Detector's card shown as a find. Noto images till the art is made.
- 2026-12-25: BALANCE.md steps 1-2: packs cost elements and their cards are free, several bought from one offer, the Station Shop (`core/draft/draft_shop.gd`, `ui/screens/mat/mat_shop.gd`: sell, badges, packs, each opening the screen it always had). Tier III costs 2.
- 2026-12-24: the dice marks (`DRAFT_TIERS`) and with them the stations' scores raised (the user), the first mark still easy. `you_sim`, 8 runs a capstone, before -> after: the top mark 59 -> 25% of ordinary challenges, the first 99%; stations lost 7 -> 10%; challenges to 50,000 13.2 -> 12.8 on average (the same, within chance). Now and then an early station's display can't reach its score (145 at challenge 4, 450 wanted).
- 2026-12-24: step 9 of the batch: `you_sim.gd` rewritten from 20 real runs (discard, draw, one big play; cards by what the whole deck scores; badges as often as the user takes them), `tools/read_runs.py`; 80 runs, report in `playtests/2026-12-24_simulations.md`. No game change.
- 2026-12-24: step 8 of the batch: the runs on the server listed with Wrangler (still signed in, read only) and fetched by code from the service; report and proposals in `playtests/2026-12-24_report.md`. No game change.
- 2026-12-24: step 7 of the batch: a station tapped among the 3 on the board opens `StationGives` (`StationPick.ask`), Go or X; what it lists is `DraftStations.gives()`: the badges it can give and its display's cards, plus the station's others when those can fall short of a full choice. A race shows only the badges. Shot states `draft_gives`, `draft_gives_late`. Looked at on phone and iPad sizes.
- 2026-12-24: step 6 of the batch: `CollectionFound` takes every collection a play completes (`ui/pieces/collection_made.tscn` each; `Mat.station_of`: a station's whole set), before the combos' banner, which has no collection lines any more (Quick Rules keeps them: no window there). Sound `station_set`. Shot states `made_new`, `made_many`, `made_known`. Looked at on phone and iPad sizes.
- 2026-12-24: step 5 of the batch: the station header and the map's station card are walnut with light text (`Tok.WALNUT`, `WALNUT_INK`; the same two in `station.tscn`). Looked at on phone and iPad sizes.
- 2026-12-24: step 4 of the batch: the capstone's button shows it in the viewer (`last_tap`), `CapConfirm` is a small window over the button that flies onto the capstone's icon (`land_on`, moved from `CardPop`); each badge's own multiplier (`Badges.shares`, the score's `badges` and `capMult`) in a bubble on its icon (`MatChips.mult_on`). Badges that only make a combo bigger (Small School) show none: the combo does. Seen as stills, the flight not on a phone.
- 2026-12-24: step 3 of the batch: ability rules (`DraftCaps.regrowth`, `layer_cake`, `shine_odds`, `discards`), save version 15 (a half-made choice of a button that no longer has one is dropped); Tier III fill-ins (`DraftPacks._tier3_pool`). Ecosystem played through a whole challenge in `ui_play.gd` `_draft_ecosystem`; its own card counts in the Forest combo once pressed. The rules lock didn't move. Not measured: the balance.
- 2026-12-24: step 2 of the batch: `DraftPath.full` counts to the finish wherever the run stands; Best Display laid out by `Mat.pack` (`end_game.gd` `_display`), Mirrors in it too; Tier III packs all tier 3 (`DraftPacks.ODDS`, `pack_pool`), Top Cards from 25 points (`TOP_LEAST`). To watch: late cards are stronger; tier 3 cards a station has: Ocean 4, Power Plant 3, Greenhouse 2, Deep Mine 3, Forest 1, Bakery 5, City 5, Observatory 7, so Forest and Greenhouse packs never came at Tier III (filled up in step 3) (a pack needs 3).
- 2026-12-24: step 1 of the batch: ability icons swapped (passive = station, active = capstone); Back on the hub in the deck view; the capstone tops every deck list and can't be sold; the deck's size (`Mat.deck_size`, no capstone) by each one; the combo pop-out in 2 lines, then smaller (`MatHand.chip_lines`); parts always on one row but Planet's, a long recipe without its "+" (`CardPop._parts`; the user likes it); badge texts on dark panels; badges full: the held ones framed, "Tap a Badge to Replace". The user's 4 answers are in steps 3, 5 and 8.
- 2026-12-24: the user's batch of 2026-12-24 checked against the code and sorted into 11 steps (Work queue); Trick Taking's notes in MECHANICS.md "H". Nothing built yet.
- 2026-12-24: R13 (docs): the review's lessons are rules in CLAUDE.md, explained in README.md; this file trimmed to what is open; `check.py` runs its tests at the same time.
- 2026-12-24: R12 (speed, web): item pictures 256 px, the game's own loading screen, the engine's files named by content, no dip at launch. Measured: REVIEW.md "R12".
- 2026-12-21: the Fruit Cake run P27SW8 read (`playtests/2026-12-21_fruit_cake.json`): 13 turns, stations beaten 2.6 to 14 times over, 43 elements unspent at the end. Opening collections and the ghost rule changed (MECHANICS.md F14).
- 2026-12-20: "N" built: `core/draft/draft_challenges.gd` (every challenge from the seed and the place), `DraftRace` rewritten as the solo run facing a ghost (`s.draft.rounds` in every run, `can_keep`, `round_at`), `Draft.quick/clock/kind` and the per-station challenges gone, save version 14, ghosts' format 2 (`v`), a finished run's ghost kept in its History entry. Tests: `_challenge_tests`, `_race_tests`, ui_play's `_draft_race`. Not played on a phone.
- 2026-12-20: Step 0a.A: results twice (close_panel cleared endShown at the run's end: closed before the count; play test catches it), solo "You Win!", desktop web Share copies, the gather at the foot (`gathering` laid out like a choice; RollPopup uses the page's landing y, header only), `_page_moved` redraw. Not tested on the phone or website by hand.
- 2026-12-20: Inventory list rows `wide_row(viewer)`; deck rows' where-mark top left. `App.dip()`: the snapshot `EXPAND_IGNORE_SIZE` (device-pixel image kept its size: zoomed on phones, unseen at 390x844 on desktop).
- 2026-12-20: Draft & Craft choices: the spotlight (glow, title, Pass) placed where the sliding page lands (`_page_y`), not where it starts; `_spotlight` returns its spot (`_find_cmp` found the last redraw's, whose title then outlived it); tap again to take and its pill removed (the hub's middle button only).
- 2026-12-20: Quick Draft built: `s.draft.quick`; `Draft.clock()` (turn n = the full run's 2n-1) for stages, station challenges and displays, shine and Tier IV odds; `breakpoints(n, s)` x0.6; cap 12; 7-stop board (`DraftPath.stations()`), 14 nodes; ghosts keep `quick` (ghost server redeployed to keep it).
- 2026-12-20: Fixed board (`DraftPath.next_leg` reads `DRAFT_STOPS`; `form()`/`LEG` gone; the bar never runs backwards). Older saves keep their current leg till their next station.
- 2026-12-19: One results screen for every mode (work queue 8): `EndGame` rebuilt (best display from `checkLog`, capstone/VS line/stars, icon row, stats, deck windows), missions end on it; tests updated (missions, Main Menu, the finale's display and deck tap).
- 2026-12-19: Board finds (`DraftPath._open_prize`): 7 plain card finds by board half, shine only from owning the card; "up" nodes read as cards (no save change).
