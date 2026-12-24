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

**Step 1. Quick fixes** (looks only, no rule changes)
- [ ] Ability icons swapped back: passive = the station's icon, active = the capstone's (`Ability.icon_key`; it was the other way since 2026-12-16).
- [ ] Deck view in a challenge: the hub's middle button says Back, not Hand (`app.gd` `show_state("hand")`).
- [ ] The capstone's card at the top of every deck list; never sellable. Today it is filtered out (`MatChoice._deck_list`); also the opening's deck, the sell page, the challenge's deck view, the results' list.
- [ ] A deck size count wherever a full deck shows, every mode (one shared head: `MatChoice.deck_head`). The capstone isn't counted.
- [ ] The combo pop-out over the mat stays on the screen (`MatHand._show_preview`: found, it never wraps or shrinks): a second row first, then smaller.
- [ ] Parts on one row on every card, the capstone choice first; only Planet may take two.
- [ ] Badge choice: each description on its own dark panel, the badge outside it (`MatChoice.effect_text`, `_swap_row`). Check every key word's colour on it.
- [ ] Badge slots full: a new badge tapped lights the "Your Badges" area and asks for the one to replace.

**Step 2. The end of a run** (Draft & Craft)
- [ ] A total of 50,000 ends the run at once: no rewards, the board fills to the flag, the results. Found: `DraftPath.full` also wants all 6 stations behind you, so a big score before or at the 6th still gave rewards. **Changes "stations chain" (2026-12-20):** past 50,000 the stations left are skipped. A lost station's score counts too. Check the Ghost Race (`DraftRace` uses the same test) and older saves.
- [ ] "Best Display" laid out as on the mat (`Mat.pack`: big cards, tier 1 cards stacked), not all one shape (`end_game.gd` `_display`).

**Step 3. Ability rules** (`DraftCaps`, `DRAFT_CAPS`; a test for each; the rules lock re-recorded if it moves)
- [ ] Robot's passive: any station's card on offer is 3 times as likely to be silver or gold (`DraftPacks.roll_shine`); no more silver for Power Plant cards. A choice of 3 has a shiny one about 28% of the time early (10% without Robot), 74% late (32%). Opening packs stay plain. The x3 is a first guess. Its button (+1 a silver card, +2 a gold one) gets weaker with it: watch.
- [ ] Deep Mine's (Maglev Train's) passive: 3 to a slot only. Found: the bonus is +2 points a tier 1 card, not a multiplier; that goes.
- [ ] Ecosystem's passive: also +1 discard (`Hand.discards`).
- [ ] Ecosystem's button: Old Growth Forest icons in the discard pile count in the display's Forest combo, for the rest of that challenge, cards discarded later too (was: take back 3 cards). Limit: a combo tops out at 6 cards (+6).
- [ ] Both checked in a real challenge, not only by reading. Read so far: the passive counts tier 1 cards in the pile, Short Circuit's too, never Flood. **Hole:** Wormhole puts discards under the deck, so with it both give 0; its text should say so, or it isn't offered to Ecosystem.
- [ ] Space Station's button. Checked: it picks from tier 3 only, which is exactly the 20-29 point cards plus Cruise Ship (40, at 35% of the usual chance); only cards that fit and aren't in the deck. Sailboat (21) is tier 2, so never. Cruise Ship in or out: question 4.
- [ ] Fruit Cake's new button: question 2.

**Step 4. The capstone button and numbers**
- [ ] A tap on it shows the capstone in the item viewer, like any hand card. Not active yet: a small window over the button too, with what it does, its cost and Activate. Activate: the window shrinks and flies to the icon at the mat's top left; the button lights as now. Active: the viewer only. Replaces `CapConfirm`.
- [ ] The capstone's and the badges' icons over the mat show the multiplier they add now, as combo icons do. `Badges.mult` has to give each badge's share (their sum unchanged). Badges that give points, not multiplier, show none.

**Step 5. The station header's colour**: question 1 (mock-up: `godot/build/header_colours.png`, not in git). The station shop's header and the map's station preview (`MapScreen.station_card`, also behind the capstone confirm), with light text. The element names and "Tap on items to start crafting" are hard to read today: fixed with it.

**Step 6. Collections window**
- [ ] Every collection a play completes shows in one window, the look of "New collection!"; new ones in gold with a "New" mark. It takes the place of the one-at-a-time reveal and of the collection lines in the play's banner. Tap to hurry.
- [ ] A "<Station> Complete" (8 of them, 7-8 cards) gets a bigger moment in it: the station's art, its own fanfare. Kept subtle otherwise: no hints added (the user: knowing the game is the point).

**Step 7. Confirm the station picked on the board**
- [ ] A window: the badges it can give (its 6-7, less those held) and the cards it can give (`DraftStations.beaten_cards`: its display's, those you can take), icon and name only; a tap opens the details. Then Go, or X to choose again.

**Step 8. The runs, read** (needs question 3)
- [ ] Fetch every run on the server into `godot/playtests/`; with the 6 already there, one report: by capstone (turns, scores, stations won and lost, where runs stall), cards, badges and abilities taken, passed on and never used.
- [ ] Numbered balance proposals. Fixed numbers only, never scaled to the player.

**Step 9. The simulator plays like the user** (asked for in this batch, so simulations are allowed for steps 8-9)
- [ ] `tests/sims/you_sim.gd` has the habits of 4 runs: read them again from all of them, check it against the real runs, then all 8 capstones. A long run: say so before starting.

**Step 10. Classic: a deck of 20, and the capstones' abilities.** Talk first (godot-grill), then build. Decided by the user: 20 cards at most, the capstone apart (21); over it, the player chooses the 20; no limit in Draft & Craft; one capstone chosen for its passive and active, fixed during a challenge; the same abilities and the active button as Draft & Craft. To settle:
  - One capstone at a time replaces today's two (and ends the parked Mega Projects pairs)?
  - Robot: Classic has no silver or gold cards. Metropolis and the costs: Classic pays with 16 elements, not 4 colours.
  - When the 20 are chosen. Proposed: a window before a challenge, last time's deck kept, new cards marked.
  - Hard, Zen and Missions too?

**Step 11. Trick Taking mode.** Brainstorm only, nothing built: MECHANICS.md "H".

**Questions for the user**
1. Header colour: A night navy (recommended: the map discs' colour, and all 4 element colours stand out on it), B walnut, C forest, D the station's own suit colour (as Draft & Craft's banner; the elements of that colour blend in).
2. Fruit Cake's button. a) Layer Cake: this challenge, each complete recipe displayed +2 multiplier (recommended: it goes with its passive, nothing to pick). b) Second Slice: complete recipes score x3, not x2. c) Leftovers: the ingredients of one complete recipe displayed come back to your hand as copies for this challenge. The numbers wait for step 8: in run P27SW8 Fruit Cake beat stations 2.6 to 14 times over, so the capstone as a whole isn't weak.
3. Reading the server's list of runs needs Cloudflare's tool, no longer on this PC: `wrangler` 4.177.0 from npm, about 120 MB unpacked for its two main parts, more with the small ones. Or the user sends the runs' 6-letter codes, no download.
4. Cruise Ship (40 points) in Space Station's 3 cards: out (recommended, it's then exactly 20-29), or in at its lower chance.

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
