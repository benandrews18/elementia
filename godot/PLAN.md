# Elementia in Godot: the plan

**Every session starts here:** `git status` (the user may have edited scenes
in the editor), then "Where we are" and the queue. Player-facing changes go in
`CHANGELOG.md` (the record the user keeps); the step-by-step history of the
port lives in git (this file before commit "PLAN.md trimmed", 2026-11-27).

## Where we are

The game is complete and playable: Classic, Hard, Zen, Missions and Draft &
Craft, published to the user's Android phone and the website after every
batch. Draft & Craft is what's being worked on; its design and every step
built are in `MECHANICS.md` ("F" to "F14", all built). Reviews: `REVIEW.md` (2026-11-27)
and the log (2026-12-14).

## Work queue

One step at a time, in this order unless the user says otherwise. Finished
steps are in the log, MECHANICS.md and git (this file before commit "PLAN.md
trimmed", 2026-12-14).

R. **Milestone review** (the user, 2026-12-20): plan in `REVIEW.md` (passes R1-R13, findings only, then one fix batch). R1-R5 done 2026-12-20 (32 findings, all accepted as recommended: the user answers only gameplay, big UI and balance items). Order (REVIEW.md "Changed"): R4, R5, fix batch A (code), R6-R10, fix batch B, R11-R12, fix batch C, R13. Fix batch A in three parts: **A1 done 2026-12-20** (findings 3, 22, 23, 26, 28-32; 13's sweep of draft.gd's Grand Exhibition comments). **A2 done 2026-12-20** (comments and code structure: 5, 10, 11, 13, 14, 15, 16, 17, 21, 25; 7 commits, check full passed, published). **A3 done 2026-12-20** (moves and scenes: 20, 24, 27, 2 (`game/` and `print/` now `archive/html_game/`, `archive/print/`), 18 (card_prize and showdown are scenes, their screens identical; end_game kept: its scene already holds the fixed parts, its sections change with the mode), 1 (`godot/README.md`; PLAN's Architecture moved there); found 33 for R11). **R6 done 2026-12-20** (screens at phone and iPad size: findings 34-43, all accepted; the user said yes to 34 (delete the old How to Play, Quick Rules everywhere) and 39 (badge effects without the dark boxes)). **R7 done 2026-12-20** (text: findings 44-52, all wording; Quick Rules' word wins). **R8 done 2026-12-20** (motion: findings 53-61, read from the code; the feel is for the phone check). **R9 done 2026-12-20** (images and sound: findings 62-68; 63-64 done with the user's icon sheet the same day). **R10 done 2026-12-20** (flow: findings 69-76). **Fix batch B, part 1 done 2026-12-20** (69-76: the run is paused behind menus, `App.hold_run`; modes open at turn 6; not driven on the phone). **Part 2 done 2026-12-20** (33-52: menus and words; 41 left, see there). **Part 3 done 2026-12-20** (53-60, 65-68: motion, sound, unused files; 61 and 62 are weighed in R12). **R11 done 2026-12-20** (balance: findings 77-81; the user allowed simulations for it: `tests/sims/you_sim.gd`, their habits). Quick at 6 stops / 50,000 (77): done with "N". Their Ecosystem game read (872XWD: 78, 79). **R12 after "N" below.** Lessons for CLAUDE.md are collected in REVIEW.md "For CLAUDE.md", written up in R13 (the user, 2026-12-20).
N. **One Draft & Craft mode: built 2026-12-20** (MECHANICS.md "F14"): one length (6 stations, 50,000), a challenge every turn from one pool, one a stop, every finished run a ghost. R12 done 2026-12-24 (findings 61, 62, 82-85; 83 parked: an engine built without 3D). **Next: fix batch C**, R13, the phone check. The user plays a few runs; retune only `DRAFT_STOPS` / `DRAFT_TIERS` if the length is off.
0a. **The 2026-12-20 batch** (the user; rules in MECHANICS.md's table: "Run and board", "Elements held", "Draw and discard", "Capstone button"). One step at a time:
   A. Quick fixes: (1) web Share on a desktop copies the code (the Windows "Share 1 item" window came up: `RunCode.share` uses `navigator.share` only on touch screens); (2) a Solo run's end says "You Win!", not "Game Over"; (3) the results screen opens twice at the end (reproduce first); (4) badge choice: Pass on the display mat's top right corner, "Choose a Badge!" just above the mat (both now over "Your Badges"); (5) after a station, its 2 activities shown low, the display down, like the other choices (it's up only in a challenge and when selling); (6) Prized Crop's button: pick a card in the hand or on the mat.
   **A done 2026-12-20** (6) dropped: Prize Crop already offers hand and mat cards (the user: fine as it is). (4) not reproduced: a redraw now follows the page if it moved under its title and Pass.
   **B done 2026-12-20** (Steady Hands and the Blue rule were never built: only noted).
   B. (Draft & Craft only, the user 2026-12-20) Draw and discard once each a challenge, both lit until used, the "pick cards first" note; the 5 reworded badges/rule; old saves load.
   **C done 2026-12-20** (`DraftPath.station_due` chains, `free_at` + the board's faded bar; screen `draft_banked`).
   C. The board: stations chain when the score passes 2+ stops; the banked score a faded bar ahead of the marker.
   **D done 2026-12-20** (`Mat.held_mult`, `HELD_PER_MULT` 3, the count's held beats bounce `MatButtons.suit_ring`). Not seen counting on a device.
   D. Elements held: every 3 of one colour, +1 multiplier for that colour's combos; no new combo icons up top: the counted elements bounce on the element strip when the combo scores; rules lock re-recorded.
   Then: the user shares new ghosts -> retune `DRAFT_STOPS`. Run 1 in: `playtests/2026-12-20_desktop.txt` (a run code, `tools/run_code.py`): Quick Draft, Robot, tier 4 every challenge, the button every challenge; stations at 3,5,7,9,11 (the alternation), 50,000 passed at 10 but the finish waited for the last station: ended at the cap (12), 88,901 total. Rivals far under (212 to beat vs 2,898 scored; 2,640 vs 10,780): `DRAFT_TIERS`/rival aim look low for a strong player.
   E. **Station displays more competitive** (the user, 2026-12-20): the rivals' scores to beat were far under a typical strong player's (212 vs 2,898; 2,640 vs 10,780), and every challenge reached its top breakpoint. A balance pass on the rival aim (`DRAFT_TIERS`, "2nd to 2.5 breakpoint") and the late breakpoints, from the uploaded runs (no simulations unless asked). **Fixed numbers only** (a cribbage-style board, the user 2026-12-20): never goals that follow the player's own scores.
   M. **Done 2026-12-20:** Quick's display grows after stations 1, 2, 4 (full game 1, 3, 5). The redraw budget fails now and then by a few ms on different screens (noise, seen 3 times today).
   L. **Done 2026-12-20:** Lucky Star: the player picks the card to turn Gold-Plated (was random).
   K. **Done 2026-12-20:** Love and Care: every displayed card +1 for good after the count (points bounce); the board's fill one continuous bar, faded only past a station it stops at; The City's starting pack always among the 4.
   J. **Done 2026-12-20:** Cave-In rocks shown (they were off a small display) and obeyed by the station's display too; the first stop at 1,000 on both tracks (first station in 1-3 challenges). Space Station buffed (done 2026-12-20, option 1): +1 multiplier a Metal card displayed; Supply Drop 1 of 3 tier III cards, not kept. Cruise Ship offered at 35% of a normal card's chance (`DRAFT_RARE`).
   I. **Done 2026-12-20:** Rent pays every element of each building, right after the count (won or lost), shown flying to the strip; the active capstone glows with its suits (no tick).
   H. **Station lost to, done 2026-12-20:** 1 activity and selling still (a miss elsewhere: nothing).
   G. **Play notes 2026-12-20, done:** opening packs at the foot (missed by the 12-19 move: it covered the picks after a challenge only); item packs show the name alone; the extra column (Metropolis, Corner Lot) placed right after the open slots, not past locked ones; selling shows itself (cards shrink away, Payout bounces).
   F. **Steady Hands** badge: **done 2026-12-20** (The Observatory, +1 draw a challenge, the user's spirit-level picture).
   Done 2026-12-20: no turn cap in Draft & Craft (only the finish ends a run); Quick stops to a 100,000 finish, then 75,000 (stops 2,250 ... 52,500) with a Building in The City's starting pack (Metropolis started too slowly).
   Parked: the capstone button recharging at each station (hurts Prized Crop; the element changes may be enough).
0. **Quick Draft: a half-length Draft & Craft** (the user, 2026-12-20): **built** (MECHANICS.md "F13"; `Draft.quick/clock/cap`, `DraftPath.stations`, `DRAFT_QUICK_STOPS`). Next: the user plays 2-3 Quick ghosts and uploads them; then retune `DRAFT_QUICK_STOPS` and `QUICK_TARGETS` from them.
1. **Draft & Craft: 4 badges, one capstone with a playstyle** (MECHANICS.md "F10", written 2026-12-14).
   Go given 2026-12-14. **Built: step 0 (pictures open the full card), step 1 (badges), step 2 (one capstone, always on, packs lean), step 3 (its button), step 4 (late-game cards once seen, random element draws), step 5 (a "!" on the star button).** Next: the user plays.
   To judge while playing, from F9 too: are runs too easy or too hard (`DRAFT_TIERS`), which suits run
   short (`DRAFT_STATION_SUITS`), Convert's rate (any 3 of a suit), the lone station icon's pop (`StationPick.LONE`).
   **Capstone abilities, clearer** (the user, 2026-12-15): **built, a to e** (`ui/pieces/ability.gd`, `CapConfirm`). Next: the user plays.
   a. Data: each button gets a name, written like the always-on ones ("Name: what it does").
   b. An ability row: the icon in a gold ring on dark blue (always-on: the capstone's station icon; button: the
      capstone's own picture), the name, a "?" (a tap shows what it does). Two rows under the card's parts,
      in place of the sentence, wherever the card shows its parts. Classic/Hard/Zen keep their one rule.
   c. An ability box (both: icon, name, what it does), one piece used twice: choose-your-capstone, the
      tapped card's box to its right; the full card (faded background), the box under the card.
   d. The mat's capstone button opens a window: the capstone's picture big, the button's name and text,
      "Activate", the elements it costs under it (those missing faded; Activate off without them). Activate:
      the card flies to the corner as now. Already active: the same window, no Activate.
   e. The always-on ability on the mat: see "Open".
   Decided (the user, 2026-12-15): button names as proposed (in DRAFT_CAPS: "Name: text"); the always-on icon first on the mat page's top edge, left.
   After it: **Galactic Events** (MECHANICS.md "F9", step 7; its steps 1-6 are built).
1d. **Galactic effects shown** (the user, 2026-12-17; next): once a galactic card's choice is made, the cards or badges it
   changes shown on a faded background, the change animated (before -> after), "Tap to continue", then the game goes on
   (like Classic's unlock reveal). One shared piece first, the flow working; each effect's own animation later
   ("a big game moment": each should feel unique), not dialled in now.
1e. **Effect icon on cards** (the user, 2026-12-17; after 1d): a card changed by a galactic event or any effect shows
   an icon in the middle of its item picture in the hand (not tappable there); the same icon in the item viewer
   above the hand (under the mat) is tappable: a small pop-out saying what the effect is for that card.
1c. **Challenge flow, showdown, no game over, fixed map** (MECHANICS.md "F11", talked through 2026-12-16).
   Step 3 (activities on the mat) and step 2's no game over built 2026-12-16. Showdown (step 4) built 2026-12-17. Next: the turn clock (the fixed map waits for
   the stops' numbers, shown to the user first). Waits for: the user's images (step 1), the user's old games (station gaps).
1b. **Effects batch** (the user, 2026-12-16; spec: `effects_text.md`, the user's texts). Waits for the
   answers to the open questions in the chat of 2026-12-16 (Big Bang, Collapse/Carbon Copy, Echo vs Crystal,
   planet names, Deep Roots, "display" vs "mat", new badges' stations).
   Answered (the user, 2026-12-16), go given: Prize Crop badge -> Blue Ribbon; planets -> Metalize,
   Organification, Petrify, Supercharge; Crystal removed (Echo: counts as 2 cards for combos);
   Collapse/Carbon Copy: only badges a double helps can be picked, the rest greyed; Big Bang: only cards
   with parts, 2 parts at random; Mirror: an exact copy; Deep Roots: "your first 6 cards" (rule unchanged);
   "display" everywhere; Ice Cream at the Bakery, Synthesis Greenhouse, Fusion Power Plant, Carbon Copy
   the City. Art: `images/Glossy Cosmic Game Icon Collection.png` (4x3, dark background). In this order:
   a. **Score to Beat** (quick): after the station's display is scored, the combo-icon strip shows
      "Score to Beat: X" and holds a moment, so the player sees what happened.
   b. **Texts and renames:** every text in `effects_text.md` into `game_data.json`; the Greenhouse badge
      Prize Crop renamed (proposed: Blue Ribbon, the art fits); "colours" not "suits" (Layers, Classic
      Fruit Cake); "discard pile" wording; Metropolis's Rent lists the building icons on a line below.
   c. **Rule changes in the texts:** Black Hole removed (old saves: drop it from offers); Lucky Star always;
      Crystal never breaks; planets convert all a card's icons; Chain Reaction no limit; Booster and
      Cross-Pollination +1 multiplier a combo (not one card bigger); Under Pressure +1 a full tier 1 stack;
      Deep Roots +5; Quiet Forest 12 cards; Tree Rings +5; Message in a Bottle and Hibernation draw a card
      first next challenge; Layers +2 multiplier. Rules lock re-recorded.
   d. **Keyword styling:** one rich-text helper for every effect text: the keywords bold/coloured, the
      4 colours with their icon on the left, Plays with the card icon, Collection with the star.
   e. **New galactic cards:** Mirror, Echo, Asteroid Mine (pays the card's element cost when played),
      Gravity (+1 multiplier while in hand), Big Bang (a card explodes into all of its parts; 2026-12-17, was up to 2),
      Collapse, Space Dock (+1 badge slot, 1 card fewer in the first hand). Planets renamed.
   f. **New badges:** Ice Cream (+6 multiplier, 1 less each challenge), Synthesis (Organic counts as
      Earth), Fusion (Reactive counts as Metal), Carbon Copy (a copy of a badge you hold).
   **Built 2026-12-16: a, b, c, d;** Galactic Packs offer 3 (the user, 2026-12-16); the art cut
   (`tools/art/cosmic_icons.py`: `badge:<id>`, `galactic:<id>` in icons.json). **e built 2026-12-16** (Collapse's pick: phase "badges" with s.draft.twin, `DraftStations._twin`; Carbon Copy hooks in
   there with s.draft.carbon and s.draft.then = "display"). **f built 2026-12-16** (Ice Cream: s.draft.melt; Synthesis/Fusion in `Badges.groups`, combos only). Reviewed and released to the website 2026-12-16 (phone not connected). Known: perf "drawer closes" ~28 ms of 25 (as before the batch); the history_dev screen fails only after dev_snaps in the batch. Notes for e/f:
   a card's state is keyed by its name and the deck never holds a name twice, so Mirror can't add a real
   copy. Decided (the user, 2026-12-16): Mirror adds a run-only card, shown as "Mirror" with the 🪞 Noto
   picture, that shares everything of the card mirrored but its name (icons, parts, points, plating, station,
   marks). Back end: its own unique name ("Mirror", "Mirror 2", ...) in `s.mirrors {name: original}`;
   `Catalog.mat_card` (and every read by name) answers for it with the original's row under its name; its
   ups/cardBonus/gains/marks copied when made. Sprout: no +1 at first (built 2026-12-16).
   Echo: mark "echo", counts twice in `Mat.groups`. Gravity: mark, +1 multiplier while in the hand at
   Lock In. Asteroid Mine: mark, pays its ITEM_SUIT_COST_TABLE suits when played (`Draft.give_element`).
   Big Bang: cards with an unowned card part; up to 2 random unowned parts in its place. Space Dock:
   `s.draft.dock` +1: `Badges.MOST + dock`, the first hand 1 smaller. Collapse and Carbon Copy share one
   thing: a badge counted twice (`Badges.held` with repeats; `bs.has` -> a count; x2 effects squared);
   the hand/rule badges greyed in the picker (reuse the badge-swap choice). Synthesis/Fusion: in
   `Mat.groups`, Organic also counts as Earth, Reactive as Metal. Ice Cream: +6, -1 each challenge
   (`s.draft.melt`), gone at 0.
   Step e worked out (2026-12-16, nothing built yet): GALACTIC rows with emoji "galactic:<id>"; marks are one per
   card (s.marks), so echo/gravity/asteroid_mine join quasar/prism/meteorite in `cosmic_card`. Gravity in
   `Mat.score` (s.hand.hand minus s.mat). Asteroid Mine in `Hand.play`: `Mat.card(s,n).pips` via give_element.
   Mirror: `Catalog.mat_card` falls back to `Game.state.mirrors[name]` (row of the original, emoji 🪞, add 🪞 to
   fetch_icons); the shown name must read "Mirror" (item_card `_name_box` uses the key). Collapse/Carbon Copy:
   `Badges.count(s,id)` (held + s.draft.twice + carbon), mult/flat lines x count, points' x2 -> pow; the pick
   reuses phase "badges" with s.draft.twin and greyed tiles; `_short()` must ignore freeBadge (Comet too).
   Not taken (the user, 2026-12-16): the other brainstorm ideas (Snowball, Open Sky, Echo Chamber, ...).
   Later thought: the Power Plant badges feel boring.
1c. **Leaving a run, the iPad** (the user, 2026-12-16): audit of menus/tutorials staying over a new
   game when leaving mid-run (`tests/manual/restart_audit.gd`: every mode x 10 depths x Reset / Home-New
   Game / Continue / Back), and an iPad review (`shot_diff.py shoot build/ipad --size=820x1180`).
   Found (2026-12-16); **a-e built and released 2026-12-16** (the user: go, all). The audit re-run: no
   old windows, no wrong mode; Back on a window with no ✕ opens Settings. Left as is: a Draft pack's
   reveal covers the gear (one tap goes on). Also fixed: the mode pick vanished after 50 runs of other
   modes (History's cap): `prefs.modesOpen` remembers it.
   a. `App.end_run()` clears the run, not the screen: How to Play, the capstone choice, Missions,
      gathering, Display Mat rules, a confirm, the end screen stay under the new game, and finishing
      them starts the OLD mode (picked Draft & Craft, got Zen). Fix: end_run frees every window over
      the hub and on the top layer, stops Quick Rules/tutorial/hints/Professor Mouse; awaits and
      callbacks check the run is still the same (`is_same(Game.state, s)`).
   b. A challenge's curtain plays on over the title screen after Home (its dim covers Play).
   c. No way to Settings during gathering, the mat rules, a curtain, a pack's reveal: the top
      layer's gear (the opening's) shows whenever the screen's own is covered.
   d. Android Back does nothing on windows with no ✕ (How to Play, capstone choice, gathering, mat
      rules, end screen, mode pick): Back opens Settings there.
   e. Also seen: the Periodic Table window's title over its text; "Pick a Card" (Supply Drop)
      window far taller than its cards; the mat's empty card-viewer bar (hide until a card is tapped).
   f. iPad: every screen lays out; the element counter strip is tiny there (1d b), Draft & Craft's
      mat leaves a big empty band over the hand.
1e. **Capstone abilities: the mat's icons, then Classic** (the user, 2026-12-16):
   a. The mat's top-left ability icons: a tap shows that effect (never the whole card), in a window with
      the ability's icon big. Shown only while that ability is in effect (always-on: always; the button's:
      once activated).
   b. Swap the pictures: the always-on ability = the capstone's own picture; the button's ability = its
      station's icon (Power Plant for Robot). The Activate button itself keeps the capstone's picture.
   c. Classic gets the capstones' always-on and button abilities too, the Activate button always shown.
      A new mechanic: talk first (several capstones a run, costs in Classic's elements, Classic's own
      capstone rules kept or replaced, Hard/Zen/Missions).
1f. **Done 2026-12-16.** **The "?" count on the Convert/Draw tray** (the user, 2026-12-16): whenever the Convert tray (or a
   challenge's Draw tray) is open, in every mode, the Unknown Elements count sits as a square tile styled
   like the other element tiles, overlapping the tray's top right corner (not a round button).
1g. **Done 2026-12-16.** **Galactic choices on a schedule** (the user, 2026-12-16): Draft & Craft guarantees one galactic
   choice in each stretch of the board, once and only once: between stations 1 and 2 (not from the opening
   station 0), 2 and 4, 4 and 6, 6 and 8 (4 a run; board stops, `s.draft.stop`, not challenge numbers;
   fixed 2026-12-16), after a random challenge inside each stretch, surely at its last one.
1h. **A station banner in Draft & Craft** (the user, 2026-12-16): whenever the player is at a station but
   not playing a hand (gathering, buying cards, packs, badges), a compact heading like Classic's station
   banner: the station's icon big at the top left, its name, a row of the element (suit) icons its pool
   gives. To talk through first (where it sits, what it replaces), then build.
1d. **Later, parked** (the user, 2026-12-16; not built yet): (the HTML game's older ideas: `archive/BACKBURNER.md`)
   a. Gathered elements fly into the element counter strip, not the hub's Inventory button.
   b. Draft & Craft: while choosing a card or badge that costs elements, the strip's element icons
      grow, so it's clear (mostly on a phone, where the strip is small) that they're being spent.
   c. Draft & Craft: a single gathering option says "Tap to gather elements!", not "Choose an
      Activity!"; the run's start (after the opening packs) shows it too, the player taps the
      activity instead of getting the elements for free; that fly-in goes to the strip too (a).
      (The run's start: done 2026-12-18, its own window; the later single options still say "Choose".)
   d. Draft & Craft (the user, 2026-12-18): **build your own starter deck**, or pick a pre-made one per
      capstone (a "constructed" feel). Parked: needs a card collection across runs and a deck builder.
   e. Draft & Craft, if 4 opening packs feel random (2026-12-18): the 2 gift packs plus 6 picks of 1 of 3
      leaning to the capstone's station (12 cards); a full 12-pick draft was the other option.
2. **Sound:** the user's by-ear pass on the phone (`data/sounds.json` is the
   balance, `tools/make_sounds.py` makes the files; the style is written there).
   Music: the user brings their own later.
3. **Draft & Craft: Ghost Race** (MECHANICS.md "F12", designed with the user 2026-12-18). Steps 1-4 built 2026-12-18 (create, race, share by code, built-in ghosts). The user adds built-in ghosts by code: `python godot/tools/add_ghost.py CODE` (into `data/ghosts.json`, empty so far).
3b. **Home screen and menus redesign** (the user, 2026-12-18: the title screen plus everything it opens: Play/Continue,
   New Game, the mode pick, Ghost Race, Missions, History, Trophies, Collections, Settings). Reviewed 2026-12-18
   (shots: welcome, classic_mode, mode_pick, missions, trophies, history_open, coll_menu, settings, race_list).
   Go given 2026-12-18 (the user's mockup: Continue + "Turn 7", New Game, a wood dock of 4 round icons, gear top right).
   **Built: d (the title, 2026-12-18; the Classic window removed); a, b, c (2026-12-18: Sound was in Game Rules, moved to Settings; Music waits for the music; the "?" by the counts skipped, nothing lost but "trophies again once a day"); e (2026-12-18: the mode pick over the title art; Draft & Craft card with Solo / Ghost Race; Ghosts/Missions after it still open over the hub); f and the mode pick's ✕ (2026-12-18).** Done but for the Ghosts/Missions background. Flow like the showdown: reference images, an image-generator
   mockup, then Godot. Proposed layout A: logo up top, one big Continue (the saved run's mode icon + turn) with New
   Game under it, a row of round icon buttons like the hub's bottom bar (Collections, Trophies, History, Combo Lab),
   the gear top right like the hub's; the Classic window goes. (B, not picked: the mode cards on the title itself.)
   Steps, quick ones first:
   a. Every menu window: X top right (no Back), whole rows tappable (no "Open"/"View" pills), the intro sentences
      cut to a count chip and a "?" (History, Trophies, Ghosts, Collections).
   b. Icons: Collections and Trophies stop sharing the trophy (Collections: star/book; Trophies: trophy); real
      images, not device emoji, on the title and the mode pick.
   c. Settings: Sound on/off (it was in Game Rules); Music once there is music.
   d. The title: layout A; History moves there from the Classic window.
   e. New Game -> the mode pick over the title art, not over the old run's hub; mode cards with art, one short line;
      Draft & Craft's Solo / Ghost Race as two buttons on its card (not a second window).
   f. Collections' window matches the others (parchment, not navy inside parchment).
3c. **Whole-game UI review** (the user asked for a plan, 2026-12-18; go given; **step 0 done 2026-12-18**: the rules are
   in CLAUDE.md "UI rules", the scan is `tests/shots/text_floor.gd` lint via `shot_diff.py shoot`). First scan: text ✕ instead of
   the X image (LabBar, How to Play's Hide, Mat Rules, Pin Tip, Order Tip); ∞ ⌫ − as text (Draft start, capstone, Enter
   a Code, dev); info windows with no X (Tutorial Messages, Trophy detail, Clock info, Mat Rules, the tutorial intros);
   34 texts under 11px (combo chips full, capstones tab, showdowns). **Quick fixes done 2026-12-18:** text ✕ dropped, ⌫ -> ⬅️ picture, X on Trophy detail and Clock info; ∞ and − are in Nunito (the scan now asks the font). Left as they are: tutorial tips and steps (Ok/Next), Tutorial Messages (its X is named Back). Next: area 1. The 3b loop, one
   area at a time: shoot that area's states (`--screens <prefix>`), numbered findings against one checklist, the
   user picks, a mockup only for a real redesign, build, release, compact.
   0. First a short **UI rules** sheet (in CLAUDE.md), so every area is judged the same way: parchment windows with
      an X top right; green pill = go, brown wood = other choices, round gold-rimmed = icon buttons; Noto/own images,
      never device emoji; the smallest text; the ink colours; no intro sentences; whole rows tappable. Plus a cheap
      scan over all screens for what a script can catch (windows with no X, tiny text, device emoji).
   Areas, the most seen first: 1 station screen + hub bar; 2 Display Mat, hand, challenges; 3 Draft & Craft (board,
   packs, badges, showdown); 4 map and travel; 5 Market, Items, Inventory, To-Do List; 6 pop-ups and rewards
   (crafts, unlocks, galactic, end screens); 7 tutorials (Quick Rules, hints); 8 Missions, Ghost Race. An iPad pass
   per area (`--size=820x1180`).
   **Area 1, station screen + hub bar: dropped 2026-12-18** (the user saw mockups A and B and kept today's screen; the
   findings were captions, a band for 🔍/atom/pills, a "✓ n" chip, lighter pins, the dice bar, "!" badges). Next: area 2.
   **Area 2 built 2026-12-18** (the user's picks: 1 front row spread on phones, all modes; 2 A: the score pill shows
   the total the picks would bring, "+n" under it, the combo icons over the mat's top edge; 3 no, the squares are
   tabs; 4 the viewer row (`wide_row(viewer)`): suits/stations top right, points bottom right, the name up to 16px,
   checked on Cruise Ship (`viewer_big`); 5 done; 6 no change, and the "Three cards alike" hint can't be a 💡
   since hints are off in Draft & Craft). Next: area 3.
   **Area 3 picks (the user, 2026-12-19):** 2 built (picture, corner icons, ability names; tap = full card); 3 built
   (parchment, still pop-ups; Ability.box, also under a capstone's card view); 5 left as is; 6 built ("Sell Cards?"
   gone). Open: 1 (reward picks with the thumb: a) the choices at the bottom, or b) instant picks with no
   confirm button); 4 (the run's end: review its order of events; Ghost Race ends the moment the progress bar is
   full, solo too; no Grand Exhibition in D&C; the results over the map).
   **Area 6, pop-ups, rewards and end screens: reviewed 2026-12-19, waiting for the user's picks** (shots in
   `build/area6`, sheets `build/area6_sheet0-3.png`; the results mock-up of work queue 8 shot in all 4 modes):
   1. Bonus Dice with none (reward_open): 5 lines ("1,234 Quarks: below the first breakpoint", "Becomes any element
      at your station", "Use it from the Convert menu"): "No bonus dice this time" and the +1 ? only (its ? tile
      already explains it).
   2. New Items Unlocked: the cards on the dark, no button: how it closes isn't shown; a Nice button as the others.
   3. Gathering (expand) and Draft & Craft's "Tap to Gather Elements!": dark navy boxes: parchment like the windows.
   4. "You Found:" two looks: cards on the dark with a floating title (draft_prize), a parchment window
      (draft_found): one, the parchment window.
   5. Results (queue 8 mock-up): BEST DISPLAY is a dark panel inside the parchment (against the UI rules): the
      Display Mat's own tan felt instead, as it looks in play.
   6. Results: the section titles (BEST DISPLAY, BADGES, NEW TROPHIES) look ~10px: 11 at least.
   7. Results: Missions' old "Mission Complete!" dialog and the old EndGame still show today (end_over, end_done,
      mission_won): fine till queue 8 replaces them; nothing to fix there now.
   Fine as they are: Capstone complete, Grand Exhibition medals, Galactic Pack, Choose an Activity.
   The user, 2026-12-19: 1-4 ok (4: several finds at once must sit well together), 5-6 ok; the results screen is
   now built (d0f269d): reviewed as built (`build/area6b`): R1 BEST DISPLAY and the badges' panel still dark navy
   (5), section titles ~9px (6); R2 Classic: the CAPSTONES icon row repeats the Capstones x/8 stat (one icon);
   R3 Mission Complete: no best display, a tall empty top. **Challenge windows (OrderInfo): a design pass**
   (the user: clear names, own icon images, clear descriptions, a quick example with the game's items and icons;
   generated image mock-ups first, rebuilt in Godot for review, then built). Today: 3 layouts (Classic: the ask as
   the title, icons only, no words; D&C rules: "Station Challenge" or the rule's name with a line of text; the
   station's pick: Back/Go), tags in 3 colours, an X and an OK both, Cave-In's icon unrelated to its rule.
   **Built 2026-12-19 (26e2b91):** 1-4, 5 (tan mat), R2 (no Capstones stat; the user kept the icons), station header
   and map preview in `Tok.PARCH_WINDOW` (#fcdf98, the windows' paper; `PARCHMENT` stays the card faces). 6: titles were
   11 already; R3: fine. **Next: the 8 station rule icons (the user makes them from the prompt), then the challenge
   window rebuilt in Godot as a mock-up.**
   **Challenge windows done 2026-12-19** (a2dd595 one shared pool; 8bef2b1 the 22 icons; a32899e..1e960d3): one
   layout for all (badge, name, one line, an example on the felt, the effect's pill), names/lines in CHALLENGE_TEXT;
   Keep Off the Grass a random pair of suits; Cave-In's slots rock cards; Flood redone (wave cards in hand and deck,
   MECHANICS.md); Low Branches tier 1. Parked: Spotlight (a rule that helps: a station's cards score double).
   **Area 3 pick 1 built 2026-12-19:** Draft & Craft's choices (packs, cards, badges, galactic, sell) at the screen's
   foot over the hub, in thumb reach; the deck's list or Your Badges between the header and them; selling's own
   Sell/Done button gone (the hub's says it). Selling keeps the mat on top (picks come from the deck under it); the page slides between places. Every full-screen change dips to dark (`App.dip()`, the user 2026-12-19: never a hard cut). Pick 4 (the run's ending order) folded into area 8.
   **Next in 3c, in this order (the user, 2026-12-19):** area 7 tutorials (Quick Rules, hints; check they suit
   Draft & Craft too, lightly: the tutorial already teaches challenges and cards, the rest is self-explanatory),
   area 8 (Missions, Ghost Race), an iPad pass (needs extra tweaking), the results screen's background.
   Also (the user, 2026-12-19): the station shop's header (name, elements found) should match the map's parchment
   station preview.
   **Area 5 done 2026-12-19 (the user's picks, after mockups):** 1 the Market's lines kept; 2 Item Reference stays
   dark, its search and Sort styled as the Inventory's; 3 "Expand"/"Collapse" (was "Full breakdown"); 4 "To-Do
   List", no instruction line; 5 the To-Do details and the whole To-Do list parchment, its title band the hub's dark
   brown (#44270f); 6 no "Here's your reward". Rule: windows and the To-Do tray parchment, screens dark.
   **Area 5: reviewed 2026-12-19** (16 shots in
   `build/area5`, sheets `build/area5_sheet0-2.png`):
   1. Market: "Tap items to craft and earn" beside its title and "Must be crafted at their own station" beside
      Capstones: intro lines; drop them (the "?" stays).
   2. Item Reference: the search box and the Sort list are Godot's plain dark boxes; style them as the Inventory's
      search (parchment field, a filter icon button).
   3. Item Reference rows: "▸ Full breakdown" under every item: tap the row to unfold it instead, an arrow only.
   4. To-Do List panel: a two-line title "Pinned and Tracked Items" and "Tap items to view details": one line
      "To-Do List" (the hub's name), no instruction line.
   5. To-Do details (Metropolis, Tools): dark navy windows: parchment like the other windows.
   6. "Market item made!": "Here's your reward" under the title: drop it.
   Fine as they are: the Inventory (list, mini, search), Convert, Track it?, the pins row.
   **Area 4 done 2026-12-19 (the user's picks):** 1 keep the magnifiers (they mark the tracked item's whole tree; the To-Do
   overhaul's pick of an item in the capstone's tree already keeps them down); 2 built (🏁 at the finish); 3 built
   (parchment, still an overlay closed by a tap elsewhere, text as it is; also its uses in Quick Rules and the
   capstone pick); 4 keep "YOU ARE HERE"; 5 built (3 short lines: each move starts a round; a challenge every 3; Quarks earn
   bonus dice).
   **Area 4, map and travel: reviewed 2026-12-19** (11 shots in `build/area4`, sheets
   `build/area4_sheet0/1.png`):
   1. Every station has a small magnifier badge (tracked_map: all 8), so it tells nothing: show it only where it
      means something (the tracked item's stations), or drop it.
   2. Draft & Craft's board: the finish still has the Grand Exhibition's museum icon: a finish flag (or the
      capstone) now that it's gone.
   3. The station peek (map_card): a dark brown panel at the top with no X; element names 9-10px under the tiles.
      Parchment with an X like other windows, or leave it as a map overlay (tap elsewhere closes).
   4. "YOU ARE HERE" is a tiny pill under the station: a ring or pin on the station itself instead.
   5. The Round 7 / 24 window (quick_clock): 4 lines of explanation; one line ("Display Mat challenge every 3
      rounds") and the clock.
   Fine as they are: the hub's Travel/Shop, the track pill, the race and Draft & Craft boards' totals, Missions' turn pills.
   **Area 3 #1 and #4 built 2026-12-19 (the user: "Build both"):** the run ends at the count that fills the board (also solo's challenge 24, a ghost finished): no rewards, the board, the results over it; Grand Exhibition gone (older saves in it finish it). Choices: the mat's Take button gone, the hub's middle button takes (tap again to take removed 2026-12-20, the user). Results: total Quarks, "My Collection".
   Was proposed: now: Lock In, count, reward
   window, elements, pack, cards, (sell), the map's pour; a full bar then means another challenge (solo: the Grand
   Exhibition, its medals) or the race's finish; then the results over an empty dark screen. Seen in shots: the
   results' Quarks say 0; "Review my collection" spills out of its button; draft_over (solo, challenge 24) shows
   no results at all. Proposed: after the count, if the total fills the bar (or the ghost has finished, or
   challenge 24 in solo), no reward and no choices: the mat closes, the map pours the score to the top, then the
   results window over the map. Grand Exhibition gone (Draft.grand, its medals; old saves in it: ended, won).
   Rules lock re-recorded. Runs get one challenge shorter in solo (balance).
   **Area 3 #1 options (2026-12-19):** a) the 3 choices at the bottom, above the hub (a big rearrange); b) instant
   picks; b2 (recommended) tap a choice to see it big, tap it again to take it: no Take button at all, the thumb
   stays on the cards.
   **Area 3, Draft & Craft: reviewed 2026-12-19** (21 shots in
   `build/area3`, sheets `build/area3_sheet0/1.png`):
   1. Pack, badge and booster picks show two "go" buttons: a big purple Take/Open in the middle and the hub's
      middle button saying the same. Keep the hub's only.
   2. The capstone's tab (draft_caps_tab): its card is shrunk into the mat, text 5.5-8px (Components, Assembly
      Line, Overdrive). Show it full size like other cards (tap = the card view), or only its picture and name.
   3. Choose Your Capstone: the ability pop-ups are dark navy boxes over the next capstone. Parchment like the
      windows, or inside the card.
   4. draft_over: the screen is empty dark blue with only the element counters and the hub (the end of a run).
      Check whether players see this blank moment; if so, show the run's end at once.
   5. Showdown: combo counts 7.1px (under 11) in the shrunk bands.
   6. Sell Cards: a two-line header ("The Power Plant" / "Sell Cards?") plus a "Sell Items" title in the box: one
      title.
   **Area 2, Display Mat + hand: reviewed 2026-12-18** (shots in
   `build/area2`, sheet `build/area2_sheet.png`). Small fixes only, no new layout:
   1. A full hand (2 overlapping rows): names hidden (Stainless Steel, Clock, Bridge, Robot): fan each row a bit
      wider / lift the back row so every name shows.
   2. The score pop-up (+232 = 400 with the combo chips) covers the mat's top row: put it above the mat, or fade it
      sooner.
   3. The three small square buttons under the mat (atom, deck, trophy): no label, unlike the round ones; make them
      RoundButtons like the hub, or drop one.
   4. The tapped card's bar (Plastic 9 + parts) repeats the card already lifted in the hand: keep only the parts.
   5. Challenge Test's window: a 3-line intro and no X: one short line ("Pick a check") and the X.
   6. The combo chips' counts are 8.8px (under 11) and the empty mat's grey "Three cards alike start a combo" is
      hard to read: 11px, the line as a first-time 💡 hint.
4. To talk through first: **Mega Projects** and **Adventure Mode**.
5. **New mechanics, designed first with godot-grill** (draft ideas: MECHANICS.md):
   Catalysts (a choice of 2-4 passive rule-benders, awarded at points in the
   run), Stakes (difficulty picked at the start, like Balatro's), Station events
   (mid-run effects, good or bad, often a choice). The user, 2026-11-27:
   choosing between 2-4 options is the heart of it.
6. Fixed motions to AnimationPlayer, a loading screen, a colour-blind check
   of the suit colours, profiling on the phone.
7. Release (M9): store builds, app identity.
8. **One results screen for every mode** (the user, 2026-12-19; layout A agreed, mock-up: `tests/shots/results_mock.gd`,
   shot with `tests/shots/shot.tscn -- --screen res://tests/shots/results_mock.gd --mock A:draft` (classic, draft, race, mission)).
   Replaces `EndGame`'s body and the missions' star dialog; done in its own session, clear of Draft & Craft's work.
   Top to bottom on one parchment window (no scroll, a margin kept): the title on the banner; races: a VS line (each side's capstone in a
   round gold rim, the name, the score: "[icon] You 1,500 VS. [icon] Sunny Koala 1,320"); Draft & Craft/races: the capstone's
   full named card, no title (it isn't on the board); missions: the stars, big; **BEST DISPLAY** (the run's
   best-scoring mat on the mat's dark cloth, its cards in two rows, size capped at 80px wide, its score on a gold chip);
   the icon row (Classic: CAPSTONES made; Draft/races: BADGES, 52px, 5 a row; missions: GOAL items); the stats strip
   (small label over a big number, no icons, gold lines between; QUARKS first and the only purple number; Classic:
   Quarks, Items, Item Score, Capstones x/8; Draft: Quarks, Cards, Turns; race: Rounds, Cards (the scores
   are in the VS line); no "Beaten" (the user, 2026-12-19). A tap on CARDS (the challenge's deck button icon,
   `assets/icons/v2/card_deck.png`, by its number) opens the run's final deck; a race: a tap on the ghost's side of the VS
   line (the same icon by its score) opens the ghost's deck: a parchment window with the X, "N cards", every card 3 a row,
   most points first (a deck over ~18 cards scrolls) (the game's deck view only shows the live deck: a new small window); mission: Turns, Quarks, Cards); NEW TROPHIES tiles as now; buttons: round 📖 Collection,
   brown other (Main Menu / Missions), green go (New Game / Rematch / Next Mission). Section titles kept.
   Dropped: the sentence under the title, Biggest Turn, Most Visited, the big headline number.
   Needs: the best display's cards saved per run (new save field next to `bestMatScore`; old saves: no display shown).
   Motion: the cards deal onto the mat, Quarks count up, the badges pop in one by one; quick, never blocking a tap.
   The background: the board (Draft) or the title art. Design approved (the user, 2026-12-19). **Built 2026-12-19** (`EndGame`, `deck_list.tscn`): the best display comes from
   `checkLog` (every lock-in and challenge keeps its cards since 2026-11-29; older saves: no display), so no new save field.
   Run Complete: brown Main Menu, green Continue. Not done: the background (still over the game as before). Next: the user plays.

## Ground rules

- **Godot is the game.** `archive/` (with the HTML prototype in
  `archive/html_game/` and the printed cards in `archive/print/`) is
  frozen history.
- **Content and tables stay in one place:** `data/game_data.json`. Tables
  built from them are computed (`Data.derive()`), never stored or copied
  into GDScript. A new item emoji: `python godot/tools/fetch_icons.py`.
- **The rules lock.** `tests/goldens` (in git) hold recorded rule steps;
  `tests/parity.gd` replays them. A rule change on purpose makes it fail:
  re-record with `parity.tscn -- --accept`, and the commit says why.
- **Rules never touch the screen.** `core/` and `game/` have no nodes, no
  drawing, no timers. Screens call actions and redraw on `state_changed`.
- **Saves:** a rule or data change must still load older saves
  (`SaveUpgrade.upgrade()`, `saveVersion`).
- **Performance:** `check.py full` runs the redraw budget (`tests/perf.gd`).
  Scenes are instanced through `Tok.make()` (a scene nobody holds is re-read
  from disk by every `load()`).
- **One commit per logical change, on `master`.**

## Working with the user (standing rules)

- Each step ends with `check.py full` (or `release` when every screen or the
  hub changed), a commit, then `python godot/tools/web.py "What changed"` (website only:
  the user, 2026-12-20; no phone build unless asked), without asking; then
  the user compacts.
- A step building a new system loads its godot-prompter skill and reports
  the pattern picked (and the one rejected) before code; reviews use
  godot-code-review and ponytail-review/audit; open design questions go
  through godot-grill.
- Ask before any download (file, source, size). Noto emoji are pre-approved
  (`tools/fetch_icons.py`); the Kenney CC0 sound packs too (2026-11-27).
- Never push `master` to the site repo's `main`. The keystore and its
  password stay outside the repo. No personal info in external requests.
- CLAUDE.md: changed only when the user asks (they did, 2026-12-16: modes and workflow added). No parallel agent fan-outs.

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
    states are `tests/shots/shot_states.gd`.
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
| Web build (+ publish: ask first) | `python godot/tools/web.py build \| "What changed"` |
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

- 2026-12-21: the Fruit Cake run P27SW8 read (`playtests/2026-12-21_fruit_cake.json`): 13 turns, stations beaten 2.6 to 14 times over, 43 elements unspent at the end. Opening collections and the ghost rule changed (MECHANICS.md F14).
- 2026-12-20: "N" built: `core/draft/draft_challenges.gd` (every challenge from the seed and the place), `DraftRace` rewritten as the solo run facing a ghost (`s.draft.rounds` in every run, `can_keep`, `round_at`), `Draft.quick/clock/kind` and the per-station challenges gone, save version 14, ghosts' format 2 (`v`), a finished run's ghost kept in its History entry. Tests: `_challenge_tests`, `_race_tests`, ui_play's `_draft_race`. Not played on a phone.
- 2026-12-20: Step 0a.A: results twice (close_panel cleared endShown at the run's end: closed before the count; play test catches it), solo "You Win!", desktop web Share copies, the gather at the foot (`gathering` laid out like a choice; RollPopup uses the page's landing y, header only), `_page_moved` redraw. Not tested on the phone or website by hand.

- 2026-12-24: R12 (speed, web): item pictures 256 px, the game's own loading screen, the engine's files named by content, no dip at launch. Measured: REVIEW.md "R12".

One line per batch, newest first (details: CHANGELOG.md and git; before 2026-12-10: git, this file before "PLAN.md trimmed").

- 2026-12-20: Inventory list rows `wide_row(viewer)`; deck rows' where-mark top left. `App.dip()`: the snapshot `EXPAND_IGNORE_SIZE` (device-pixel image kept its size: zoomed on phones, unseen at 390x844 on desktop).
- 2026-12-20: Draft & Craft choices: the spotlight (glow, title, Pass) placed where the sliding page lands (`_page_y`), not where it starts; `_spotlight` returns its spot (`_find_cmp` found the last redraw's, whose title then outlived it); tap again to take and its pill removed (the hub's middle button only).
- 2026-12-20: Quick Draft built: `s.draft.quick`; `Draft.clock()` (turn n = the full run's 2n-1) for stages, station challenges and displays, shine and Tier IV odds; `breakpoints(n, s)` x0.6; cap 12; 7-stop board (`DraftPath.stations()`), 14 nodes; ghosts keep `quick` (ghost server redeployed to keep it).
- 2026-12-20: Fixed board (`DraftPath.next_leg` reads `DRAFT_STOPS`; `form()`/`LEG` gone; the bar never runs backwards). Older saves keep their current leg till their next station.
- 2026-12-19: One results screen for every mode (work queue 8): `EndGame` rebuilt (best display from `checkLog`, capstone/VS line/stars, icon row, stats, deck windows), missions end on it; tests updated (missions, Main Menu, the finale's display and deck tap).
- 2026-12-19: Board finds (`DraftPath._open_prize`): 7 plain card finds by board half, shine only from owning the card; "up" nodes read as cards (no save change).
- 2026-12-18 (17): Scan quick fixes (3c): "Hide"/lab bar without ✕, ghost keypad ⬅️, `Close` on trophy_detail/clock_info; the lint flags only characters the font lacks.
- 2026-12-18 (16): UI rules in CLAUDE.md; `TextFloor.lint` (emoji as text, parchment windows with no Close) printed by shot_batch, listed by shot_diff in `ui_lint.txt` (a report, not a failure).
- 2026-12-18 (15): Collections in parchment (3b f): `CollectionRow` on parch_box, ink colours, tiles tan-edged; the window's dark Body gone. ModePick ✕ (`_pick("")`: the title screen).
- 2026-12-18 (14): Mode pick (3b e): title art behind (`Art` in mode_pick.tscn), `DRAFT` buttons on the wide Draft & Craft card, `DRAFT_MODES` and screen `race_pick` gone; `mode_picked` starts draft/race/mission directly.
- 2026-12-18 (13): Menus (3b a-c): `SettingRow` button_text "" = no pill; Sound switch moved Game Rules -> Settings (saved at once); intro lines cut (History/Ghosts `Intro` hidden, Trophies/Collections counts short); Collections icon 📖, Trophies 🏆.
- 2026-12-18 (12): Title screen layout A (PLAN 3b d): `WelcomeScreen` has Continue/New Game (moved from the deleted `ClassicMode`), a `HubWood` dock of `RoundButton`s (Collections, Trophies, History, Combo Lab), the gear; screens `welcome`, `welcome_new` (no save: Play, New Game hidden).
- 2026-12-18 (11): Showdown redesign (`Showdown`): plates (`_plate`), muted halves with a gold seam, big scores + VS (`_score_row`), meters on coloured pills, combo icons/capstone icons/badges in one row per tray (`_tray_row`), fixed slots (`_lay`, `_fit`), crown on the winner; capstone button hidden there (rim tagged `mat:capstone:rim`). New screen `draft_showdown_big`.
- 2026-12-18 (11): Ghost Race review fixes: each round keeps its shared challenge (`o`; racing uses the ghost's own, the seed only for older ghosts); Mirrors recorded as the card they copy; loaded ghosts keep galactic marks (`k`) and checked challenges; never the same challenge twice in a row; round `w` dropped. Left: deleting ghosts (needs UI), a rate limit on the service. Note: the redesigned showdown (34299b1) has texts under 11px (`--screens draft_showdown`).
- 2026-12-18 (10): A station rule's window with no station display (a Ghost Race's) showed only its name: its words now under it (`OrderInfo._build`; screen `race_rule`).
- 2026-12-18 (9): Fruit Cake's button: a hand card, then 2 of its ingredients (any; not the deck's: this challenge only; `DraftCaps` press `of`/`opts`, CardPick reopens on its ingredients); Meteorite again on a card: +25 more (in `cardBonus`).
- 2026-12-18 (8): Capstone abilities as two stacked windows (Passive Ability ∞ / Active Ability + its 3 elements; `Ability.box`, the choice screen and the full card); badge offer names black; Your Badges texts capped at the offer's size (`MatChoice._offer_px`), frames fit the longest text (`EffectText.text_h`). Phone not connected.
- 2026-12-18 (7): Sailboat needs Water; the badge picked flies into Your Badges (knocks out the replaced one; no badges by Pass); a ghost's badges under its mat's bottom-right corner (mirroring yours); a ghost race's board: two separate tracks, no red/blue station rings. Phone not connected.
- 2026-12-18 (6): Ghost Race step 4: built-in ghosts (`data/ghosts.json`, cleaned on load, under the player's own in the Ghosts list, no ⧉); `tools/add_ghost.py CODE` adds one from the service (tested live, test ghost deleted). Phone not connected.
- 2026-12-18 (5): Ghost Race step 3: codes in the game (Share from a ghost's ⧉, Enter a Code with a letter keypad, the nickname pick on Create a Ghost); loaded ghosts cleaned; tested against the live service (the test ghost deleted). Phone not connected.
- 2026-12-18 (4): Ghost Race step 2: the Ghosts list, racing a ghost (a showdown every round, its bar on the board, red/blue station rings, first to the finish; a tie), the end with its deck and Rematch. Not played on the phone (not connected).
- 2026-12-18 (3): the ghost code service deployed (`ghost_server/`), tested: store, load, a bad nickname refused, extra fields dropped; the test ghost deleted.
- 2026-12-18 (2): Ghost Race step 1: `DraftRace` (shared challenges by round from the race's seed: 1-2 none, 3-6 requests, 7-10 restrictions, 11+ restrictions and station rules; station node rounds, then 3 stations on the mat; no cap; the finish ends it), each round recorded, the finished ghost in `Progress.ghosts`. Solo unchanged (rules lock passes). Not played on the phone yet.
- 2026-12-18: Ghost Race designed (godot-grill): MECHANICS.md F12; queue item 3. Nothing built.
- 2026-12-18 (8): Station displays: `rival_score` by Draft rules with the station's capstone (`draft.cap`), station passed in (requests can have p null); `station_most` = lerp(2nd, 3rd, 0.5), `station_least` = 2nd (StationDisplay stops once reached). Badge choice's corner badges inside the page (`badge_spot`), no edge room/title lift. Perf: drawer close 27-29 ms vs 25 on this PC with or without the change (machine), choice tap 20-23.

- 2026-12-18 (7): Soft lock (user's snapshot): StationPick's shared picked_i was overwritten by a quick second tap, so one activity was gathered twice (2nd gave nothing) and the popup ended with one left; each pop now keeps its own index/at. _draft_gather's then re-offers any gather left (_catch_up). Play test taps both at once.

- 2026-12-18 (6): Edge badges in choices only in the badges phase; `badge_spot()` shared; the taken badge flies (awaited, mat.playing) onto its spot or the one it replaces, then the rule runs. `yours()`: "Your Badges n/room" row on every badge choice (`Badges.room`), dashed empty places; tap-to-replace only when full.

- 2026-12-18 (5): Galactic: a planet on a card with no icons gives one (`Mat.card`), `_planet` animates it (was an empty tween: a hang); Nebula = Supernova's next tier (`_nova`, never from tier 3); `DraftGalactic.SEEN` + planets: no FxBadge; reveal cards' badges `k` from `ICONS`. Choice screen: no z_index (it drew over windows): the big card reparented to the body, badges and every Pass moved after the station header. Shot draft_fx uses Echo.

- 2026-12-18 (4): Review fixes: `beaten_cards` never a capstone (rule change, MECHANICS updated); `_badge_flies` hides the chip via meta "alpha" (keep()); `ItemCard._shine` on a shared 7 s beat from the clock, skipped while hidden; `_lit_row` erases glows from `mat._glows`; edge badges ignore taps while choosing.

- 2026-12-18 (3): Selling: `DraftPay.SELL_ROOM` 4 (`sell_room`: tier 1 one, else two; `sale_fits` in `sell()`), `MatChoice._pays` header band + suit discs, 2 dashed columns of mini ItemCards (points hidden, tap: back), payout box right; Draft draw with no suit card: a random tier 1 (`Hand.suit_card`); `_mark_where` row icon 29px over the corner, no z_index; `card_pass.png` box cut out; no `star` on mat cards.

- 2026-12-18 (2): Choice screens: Pass its own RoundButton (`MatChoice.PASS_D`, z 1 over the station header) on the mat's top-right; `_edge_badges` also while choosing (title raised by CAP_EDGE), `_badge_flies` lands on its `badgechip`; `Badges.add` swaps in place; tap the picked one (or the big card) to unpick; reroll costs 1 "?" (`reroll_price` {unknown: 1}), `OrderInfo.reroll_button()` with no picture; deck rows glow the picked card's component/station/suit (`MatChoice._related`, MatHand._glow); `ItemCard._shine` tween + `shine.gdshader` (off in shot_batch). Side effect: the shot fixtures' draft path moved (new screens accepted).

- 2026-12-18: Opening: `DraftPacks.START` 4 (a pack kind can come twice), packs in one row; `Draft.welcome` gather `{gift: true}` gives 1 of each suit (`DraftPay.gather`), RollPopup `heading`, `act:quark` icon; `Game.ctx.gift` / `deckReview` hold `_draft_next` back; DraftScreen "Your Deck!" list, hub face `begin` (Start). Side effect: a 12-card deck can sell at the first station (LEAST 6 unchanged). Tests updated.

- 2026-12-17 (10): Badge swap: a Pass RoundButton beside Swap (draft_skip; the rules already allowed ""), held badges' text in frames under them (`MatChoice._swap_row`), the Comet reveal shows the badge's text. Rule test: Pass with 4 keeps them.
- 2026-12-17 (9): `GalacticReveal.open_free()` / `play_free()`: Comet, Solar Flare, Lucky Star, Collapse, Space Dock animated (MatChoice._chosen awaits it); the play test doesn't go through a card-less one.
- 2026-12-17 (8): 1d done: `GalacticReveal` animations per effect (nebula/lucky_star, supernova, pulsar, meteorite, prism, mirror, marks stamp). Card-less effects (Comet, Solar Flare, Lucky Star's random card, Collapse, Space Dock) don't go through it.
- 2026-12-17 (7): 1e done: `DraftGalactic.effects()` (from the run's log; Mirror), `FxBadge` (hand: shown in the picture's middle; viewer row: tappable, pop-out with `FxBadge.said()`), hand cards rebuilt when their effects change. Deck view: `DisplayMatScreen._where()` / `_mark_where()` (hand / discard / mat icon beside each card, unfaded; hand cards now dimmed too), card and list views, Classic too.
- 2026-12-17 (6): 1d started: `GalacticReveal` (planets: pips shake + burst; Big Bang: parts settle, fly to the deck header; others: generic burst); unique animations for the other effects still to do. Big Bang: all parts (rule; may move the balance, no sim). CardPrize elements wrap into rows. `DraftFlow._draft_next` waits while `_showing()` (CardPrize, GalacticReveal, LockInReward, UnlockReveal, OrderInfo, Shutter, MatExpand, Showdown, DraftBoard, CardPick; 20 s cap), one waiting at a time.
- 2026-12-17 (5): Showdown `_winner` (OK, then the push back). `Draft.set_round`: demoStage = (stop+1)/2, max 3 (the user: grows after stations 1, 3, 5; may move the balance, no sim). Planets: `Mat.card` keeps the pip count, all the new colour. The board collects a pending prize before `done`; draft_flow 'ready' runs a pending CardPrize first (the user's stacked You Found + shutter + Expansion).
- 2026-12-17 (4): `Draft.welcome` sets the opening's gather (2 acts, n 2; was 6 given), shown on the mat page (`_gather(..., on_mat)`); balance: 2 fewer elements at the start (no sim run). Deck list never dimmed (`_spotlight`, `_lit_row`); `CardPop.level` (face tint, `Mat.card` at that level; the choice's big card at `next_level`); `_deal_hand` waits for Shutter/OrderInfo; no deal flicks for 3+ cards. Badge ring back to the full box (the user). Showdown: `Showdown.tick` (0.22 s Timer) is both counts' `MatCount.clock`; the station's `quiet_until` = the player's beat count; both meters `show_icon(true)`.
- 2026-12-17 (3): capstone pick: `Ability.rows` stacked, left-aligned, the pair centred, rows 38 (were 34); Metropolis' buildings off the pick screen (`DraftScreen._capstones`).
- 2026-12-17 (2): one "You Found" window for all the nodes passed (`CardPrize.run(app, then, suits)` takes every waiting prize at once; `node_suits`); no stars in the hand (`MatHand`); choices and activities on a full display's page (`_page_room` full: stage 3, all columns, capped 40% of the screen); the challenge window after the doors as before (the shutter-held version reverted at the user's word), always for a station too, and OK flies it to the mat's order chip (`OrderInfo._away`); the board stays under the closing shutter; the showdown as one push (`Showdown._push(p)`: the station side rides down, meets the player's meter, pushes it and the mat; reversed at the end), meters full width stacked, the station's chips under its page, counts start together (`MatCount.showdown` skips `_rival_in`); badge choice ringed alone and flown to the Inventory (`MatChoice._badge_flies`); the big card over the header (z 5); `Game.ctx.prize` holds the mat's choices while the found window is open; dev_chat's logger guarded; `MatChoice.deck_head` over the deck's list (mat and DraftScreen); the sell page without the station tile (`_pays`: label, icons, a Payout box; only `_discs` fly). F11 step 1's poster look still waits for the user's images.
- 2026-12-17: F11 step 4, the showdown: `Showdown` (the player's mat nodes lent and put back, a second hidden `DisplayMatScreen` in rival mode for the station, its `_tally` as a full meter), `MatCount.quiet`/`showdown`; `DraftFlow._station_display` deals the hand after the window; `_turn_banner` and its screen gone (`draft_showdown` instead). Not seen moving on a phone yet.
- 2026-12-16 (13): Homestead's Prize Crop picks from the hand too (`DraftCaps._crops`; its text in DRAFT_CAPS).
- 2026-12-16 (12): F11 no game over: `Draft.finish` tier 0 → the board (stop passed for a lost station, `gather` cleared), `Draft.CAP` 24; the lock-in's miss toasts "No rewards this time" and pours the board. Redraw budget still over (drawer ~95 ms).
- 2026-12-16 (11): `MatChoice.station_head(r, w, bottom)`: the beaten station's band across the top (icon 44, name 31 as at a station), the choice's title and the gear raised over it (mat, RollPopup).
- 2026-12-16 (10): badge choices without a card (`MatChoice.badge_tile`: badge, cost down its corner, a thin-framed text); `EffectText.common_px`/`fit_px` (the size 90% of badge and galactic texts fit, measured all bold; cached per box, ~50 ms once), used by `MatChoice.effect_text`.
- 2026-12-16 (9): F11 step 3: RollPopup's `page` mode (the activities on the mat page, chips spilled where the tapped one popped, flown to the counter's rings, `_bump`); `DraftPay.offer`/`gather(s, st, act)`, a beaten station's `gather.acts` (2 x 2, `Draft.dice(_, true)` 4); StationPick `each`; Home's inert "wait" face. Redraw budget still over on this machine (drawer, draft choices; numbers swing run to run).
- 2026-12-16 (8): the galactic stall: `MatChoice._chosen` goes on (`_draft_next`) after a galactic choice (its CardPick
  closed, or none); a refused Close on the mat (map/ready) goes on too; CheckFlow's Play no longer in a ternary (a
  coroutine there is a script error); `DraftStations.OPENING` 50 (the user). Redraw budget: drawer ~80-97 ms on this
  machine before and after these changes (slower today), left.
- 2026-12-16 (7): 1f: `ConvertTray._unknown_tile` (the "?" square over both trays' top-right corner, every mode; Draw's out of its grid).
- 2026-12-16 (6): 1g: `DraftGalactic.WINDOWS`, one galactic pack offered per stretch (`s.draft.galWins`); the 10% from 8 on.
- 2026-12-16 (5): a component in an item's row (`StationScreen.wide_row`) opens its card; planets' suit-icon art; the play test's draft race (the rival watched for before the hand).
- 2026-12-16 (4): the foil pack art (`assets/ui/pack.webp`, the user's) behind every pack (`MatChoice.pack_wrap`).
- 2026-12-16 (3): 1e a-b: `Ability.pop()` (a tapped capstone or ability icon: its effect, big icon; Classic's chips too),
  always-on = the capstone's picture, the button's = its station's icon, on the mat's edge only once activated (the
  activated card lands on it); Draft & Craft's own capstone chip dropped from the edge (its abilities stand for it).
- 2026-12-16 (2): leaving a run (1c a-e): `App.clear_windows()` in `end_run` (windows' exit hooks cut first), flows'
  timers check `is_same(Game.state, s)`, `Shutter` waits behind the title screen, the top gear over windows with no
  Close (`App._gear_covered`), Back opens Settings there; ParchDialog's banner placed after layout; CardPick as tall
  as its cards; no empty viewer box. `tests/manual/restart_audit.tscn` (not in check.py: ~15 min) re-runs the audit.

- 2026-12-15 (2): the user: a challenge's Draw opens a tray like Convert's (`ConvertTray.mat` set: `toggle_draw`, `_draw_grid`), the
  elements and "?" a tap away over the hub; a tap that draws closes it. The mat's Elements page is view-only now; Draft's suit pill opens the tray in a hand.
- 2026-12-15: capstone abilities, clearer (a-e): `Ability.rows` in a card's Sig (Draft only; Classic keeps its rule and its box),
  `Ability.box` beside the picked capstone and under the full card, `CapConfirm` from the mat's button (Activate faded and dead when short),
  `DisplayMatScreen._place_ability` on the page's top edge before the capstone chips. The Capstones tab's own Activate is unchanged.
- 2026-12-14 (9): F10 review, the user: 1 (Space Station's unseen cards) fine as is; 3 fixed: a paid button's CardPick can't close
  till one is taken (`DraftCaps.must_pick`), reopened by the mat after a restart. 2 fixed too: `drop_card` clears Homestead's `grow`.
- 2026-12-14 (8): F10 step 5, the user: a "!" on the star (Collections) button when a known collection is on screen, every mode;
  the other "!" unchanged (`MatButtons._show_collections`).
- 2026-12-14 (7): F10 step 4: `Catalog.item_open` in Draft & Craft asks only `s.unseen` (set in `Game.start_draft`, empty in the editor);
  `Hand.suit_card` random and no tier 1 there, the element tap draws at once.
- 2026-12-14 (6): F10 step 3, the capstones' buttons (`DraftCaps.press`), texts in `DRAFT_CAPS[..].button`, shown on the card.
  The redraw budget fails on this machine today for the last release too (the machine was loaded): not this change.
- 2026-12-14 (5): badge pictures under the frame's border (`rim_<suit>.png`); F10 step 2: `DraftCaps` (always-on effects),
  no capstone in packs or station rewards, packs lean ×3 to its station, the Capstones tab one big card, Metropolis' buildings in the picker.
- 2026-12-14 (4): F10 steps 0 and 1: an item's picture in a list row opens its full card (`StationScreen.wide_row`);
  4 badges (`Badges.MOST`, `Badges.add`, `choose_badge(id, out)`, Comet's free swap: `s.draft.freeBadge`), no tapped
  badges (`Hand.ONCE`/`use_badge` and `CardPick.badge` gone), the 9 new effects, Sprout from when it's taken (`s.draft.sprout`).
- 2026-12-14 (3), the user: Draft & Craft's badges and capstones talked through and written as F10 (nothing built):
  4 badges with a swap, no tapped ones; one capstone a run, always on, its button an action; packs lean to its station;
  late-game cards once seen in Classic; an element draws a random card of its color, "?" any.
- 2026-12-14 (2), the user: opened cards land on the hub's top edge at the lowest (`DraftScreen._land`); a badge's cost at
  its top right; Draft & Craft's element counters 10% bigger, no strip behind (`StationScreen.suit_pill`); "You Found:".
- 2026-12-14: the review of the last updates, all 15 findings fixed. Draft & Craft's rules are one file per job in
  `core/draft/`; functions over 100 lines split (Quick Rules' `act` words: `QuickRulesActs`); older saves' waiting
  capstones are owned now (saves v12). Lag, desktop: the board opening with a station 266 to 33 ms (its displays are
  worked out while a card is chosen: `DraftFlow._stations_ahead`), choices after gathering 137 to 40, gathering 36 to 14;
  `tests/perf.gd` budgets this mode's steps (`DRAFT_MS`). Not measured on a phone.
- 2026-12-14: Draft & Craft's tighter run, F9 steps 1-6 (Release A). Draft.stage(s) (challenges 1-5, 6-12, 13 on) decides cards and rules; dice(), badge costs, reroll(); map nodes "up" and "card"; rules dayOld, shortCircuit, eclipse (order.of). Found in the checks: no station's own rule counts on its display (Cave-In left Deep Mine 114 of 480); stations offered are ones whose rules cost the last mat something; a display draws from all its station's cards, not the better two thirds (OFFERED replaces HARD: the Greenhouse stuck at 220 of 480 at challenge 10), and from challenge 6 its tier 1 cards aren't among those to win. Still weak: the Greenhouse around challenge 12 (about 320 of 700). SAVE_VERSION 11.
- 2026-12-13: Draft & Craft's packs before the map (F7): s.draft.unmapped after every challenge, not only a station's (Draft.stop_unmapped() tells them apart), nodes and stations in Draft.advance(). Saves v9. MatChoice._jump: from the right, a redraw goes on mid-flight (meta "slot": where a card lands). StationPick emits `picked` on its burst and frees itself; RollPopup throws the dice out of burst_at.
- 2026-12-13 (2): hub buttons' own sounds (HubBar.SOUNDS by cmp, the button "quiet" to Juice; make_sounds.py hub_*), every sound's treble cut at 2600 Hz (TOP): low and oaky is the rule for all sounds (the user); the hand's return one soft brush ("hand"); board nodes plain circles paid at once; only the paths from here on the map; the strip's balloons switch in one tap; a card's ⭐ inert (Collections' focus gone).
- 2026-12-13 (3): Settings in the top right corner everywhere, Draft & Craft's Map at the bottom left any time (item O).
- 2026-12-13 (4): Draft & Craft's gathering actions (item P): DRAFT_ACTIONS, Draft.action(), StationPick.tile(), tools/art/action_icons.py.
- 2026-12-13 (5): StationPick's suits 25% smaller, on the border (SUIT, ARC), for stations and gathering alike. The first of a play-through batch: more notes coming.
- 2026-12-13 (6): stations aim at the 2nd breakpoint: Draft.MOST 0.3 -> 1.0, OPENING 30 -> 120, NEAR (boards tried till 75% of it); at the 2nd breakpoint itself early on, 220-480. Not simulated: to judge by play (the user wants data on it). Station window without its meter (OrderInfo._goal gone). Turn banner centred: labels are measured in the tree. Shot state draft_turn. ui_play's "nothing starts under it" failed once in 3 runs: random, watch it.
- 2026-12-13 (7): Draft & Craft's cards are bought at the choice again (the user): Draft.price()/can_buy(), choose_card spends; Hand no longer knows about costs. Board node cards stay free, packs too. Pass is the hub's middle button with nothing picked, in every mode (HubBar faces pass / pass_lit, MatHand.can_pass(), PASS_AFTER guards a double tap on Play; it still asks while a card fits); Body/Pass gone. "?" gone from every challenge and all of Draft & Craft; Classic keeps it between challenges (the only way to the Inventory's tour). Draft & Craft: MatButtons.show_suits() is the counter under the mat, in the atom button's stead; Gather left of Take; the hand sits on the hub, between the corner buttons (HandView.front_clear: its cards about a fifth smaller on a phone). CardPop faded every suit in this mode (Game.suit_held counts Classic's elements): fixed. Shot state draft_short. Not simulated: how tight buying is, to judge by play. ui_play's random "nothing starts under it" was the test's: the last run's curtain opened the mat anew; it waits for it now.
- 2026-12-13 (8): a beaten station's window: RollPopup.station_pill() (the opening's, shared) over "Challenge Complete!"; LockInReward.success is the station's name. The gathering title: "Choose an Activity!".
- 2026-12-13 (9): a beaten station's rewards read as one (the user): MatChoice.station_head() over the Quark Meter from gathering to selling, while draft.buyer is set (RollPopup adds its own in the same place); Draft._display_cards offers the display's cards, its pack only fills in. Shot state draft_won_cards.
- 2026-12-13 (10): the user's play-test batch. The map: the same track (a redrawn, winding one was turned down at once: keep the path), its stations in the turns' middles and level (DraftBoard._legs), nodes a third apart (Draft.NODE_AT), Draft & Craft's own HubBar on it. Its rewards are gifts: CardPrize "You Found This!", Nice, Draft.take_prize() takes no choice. Cards in the hand: ItemCard opts.hand (name on top, stations 30px). MatChoice._take() flies the big card itself. HubBar.BACKS: Draw blue, Discard red. LockInReward's challenge icon left of the meter.
- 2026-12-13 (11): a capstone in a card choice is 2 places wide (MatChoice._places), from a beaten station too (Draft._display_cards: 1 other card with it); its big card lies in landscape (CardPop.side_card lying). The big card always fits on the screen. No UnlockReveal in Draft & Craft. Shot states draft_cap_cards, draft_cap_big.
- 2026-12-13 (12): Draft & Craft ends at the board's finish, not at challenge 24 (the user; its pace stays as tuned, 20 to 24): Draft.finish_due(), set as draft.grand by advance(); Draft.grand(s) replaces FINAL. Past challenge 23 the breakpoints stay at the 23rd's (Draft.breakpoints). The medal is followed by the end screen, the board was filled before. No "/ 24" on the shutter, History or the menu. SAVE_VERSION 10. Shot state draft_finish.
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
- 2026-12-11 (7): tier 1 pictures on the mat x1.25 (`ItemCard.MAT_TIER1`); review of
  (6): `Draft.finish` sets a missing leg (older runs in their first challenge), the
  board's track drawn once and only its fill each frame (5.7 to 2.9 ms). Measured,
  desktop, opening a screen: Items 180-260 ms (2,085 nodes; 50 more to free),
  Inventory 90-260 (797), station 50-80, Market 20-85; steady frames are fine.
  Proposed to the user, not started: Items and Inventory built over several frames.
- 2026-12-11 (6): Draft & Craft by Quarks: 24 challenges, 8 stations (the opening
  one and 7 stops), met when the run's total reaches the next stop (MECHANICS.md
  "F2", `Draft._next_leg` / `station_due`; tuned with `tests/sims/draft_sim.gd`,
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
- 2026-12-16 (11): 1g fixed: the galactic stretches follow `s.draft.stop` (1, 2-3, 4-5, 6-7), surely at the stretch's last challenge (`DraftPath.station_coming`/`finish_due`); the 10% from challenge 8 is gone (once only).
- 2026-12-16 (12): F1 dev chat + `/devnotes` (`.claude/commands/devnotes.md`); tested end to end in a windowed debug run (note saved, window not in the shot, Esc closes).
