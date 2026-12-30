# Draft & Craft: the design (begun as mechanics ideas, 2026-11-27)

This draft is the input for a later step (PLAN.md, "To talk through first"). godot-grill settles the open
decisions first; the outcome goes into PLAN.md's Decisions. The user's lead:
choosing between 2-4 options gives players a strong sense of control, even
when the choice is to take on more difficulty.

## Catalysts

A catalyst changes a reaction without being used up, which fits a
chemistry game. A catalyst is a run-long passive card. You hold up to 5;
when you're full, a new one replaces one you pick.

**Gathering (dice)**
- *Lodestone:* each roll's first die is always a Metal element.
- *Rain Barrel:* +1 die at the Ocean and the Greenhouse.
- *Lucky Pip:* once a visit, tap a die to roll it again.
- *Field Notes:* every station you visit for the first time rolls +2 dice.

**Converting and costs**
- *Philosopher's Stone:* Convert costs 2, not 3.
- *Isotope:* an Unknown Element counts as two of the element you pick.
- *Bunsen Burner:* the first craft each visit pays no suit cost.
- *Bulk Order:* a tier 1 craft makes two cards.

**The Display Mat (the Balatro core)**
- *Matched Set:* suit combos count as one card bigger.
- *Station Pride:* station combos give ×1.5 more.
- *Recipe Book:* a full recipe played together scores ×4, not ×3.
- *Collector:* each completed collection adds +2 mult.
- *Chain Reaction:* each play in a check adds +0.25 mult for the rest of
  the check.
- *Minimalist:* ×2 if the mat ends with an empty slot (a risk).
- *Noble Display:* Metal cards score +5 points each (one per suit:
  *Greenhouse Glass* for Organic, and so on).

**The hand**
- *Steady Hands:* +1 discard.
- *Deep Pockets:* hand size 8.
- *Free Sample:* the first element draw each check is free.

**Travel and the Market**
- *Express Pass:* one more visit before the next check.
- *Market Regular:* Market squares pay two "?".

**Volatile catalysts (strong, with a cost: from events or higher Stakes)**
- *Overclock:* +2 dice a roll, but suit costs +1.
- *Unstable Compound:* ×2 mult, but a random hand card is discarded after
  each play.
- *Glass Cannon:* +50% score, but one fewer card on the mat.

## When catalysts are awarded (proposal)

- **After every Lock In: pick 1 of N**, where N follows the tier you
  reached. Just through gives 2 choices; the best tier gives 4. A better
  check means more control, not just more points. You can always skip and
  take 1 "?" instead.
- **Crafting a capstone:** a pick of 3 from a "rare" set (stronger effects).
- **Station events** (below): sometimes a Volatile catalyst as one of the
  choices.

That's about 8 picks in a 24-turn run, so builds take shape by mid-run.

## Stakes (chosen at the start, each adds to the ones before)

Names to fit the lab theme: lab coats, or safety-goggle colours.

1. **White:** the game as it is.
2. **Red:** the first check pays no bonus dice.
3. **Green:** breakpoints rise faster (+15% a check).
4. **Black:** some catalysts on offer are Fixed: they can't be replaced.
5. **Blue:** one fewer discard.
6. **Purple:** breakpoints rise even faster.
7. **Orange:** some catalysts are Fragile: they break after 3 checks.
8. **Gold:** Convert costs 4, and some catalysts cost an element each
   check to keep.

Winning on a Stake unlocks the next one. The best Stake won shows on the
title screen and in History.

## Missions (built 2026-12-03; godot-grill)

| Decision | Choice | Why | Revisit when |
|---|---|---|---|
| Start | Partway through a run: items in hand, 9-12 turns at most | Short puzzles | |
| Goals | Craft certain items, reach a mat score (the mat arranged freely), or craft a capstone | The user | |
| Dice | The same on every try (from the mission, turn and station) | A retry is a better plan | |
| Challenges, Market | None | Only the goal | |
| Unlocking | The next two unfinished are open | One hard mission never blocks | |
| Rewards | 1-3 stars by turns used, kept apart from the game's Stars | Reason to replay | a reward for all stars is wanted |
| End-game cards | A mission shows only once its cards were seen in Classic (the capstone that unlocks them made in Classic or Hard); Zen Mode leaves unseen ones out too | The user | "seen" should mean more, e.g. stations visited |
| How many | 8, in `MISSIONS` (game_data.json) | | |

- 3 stars: about one turn over the fewest `tests/sims/missions_sim.tscn` finds.
- Later, perhaps: a weekly one from a date seed.

## Station events

- Arriving at a station sometimes (around 1 visit in 4, never during the
  tutorial) opens an event card with 2-3 choices. Some examples:
  - **Traveling Merchant:** trade 3 elements for a catalyst pick, or walk
    on.
  - **High Tide (the Ocean):** lose 2 elements, or skip this roll for an
    Unknown Element.
  - **Lab Accident:** take a Volatile catalyst, or clean up (lose a turn's
    roll).
  - **Festival:** this roll doubles, but the next trip costs an extra turn.
  - **Power Cut (the Power Plant):** Reactive crafts cost +1 until you
    leave, or pay 1 Metal to fix it.
- Events bend the run without ending it. Each has a "safe" choice.

## Notes for building

- The rules go in `core/` (a `Catalysts` table in game_data.json, with code
  only where an effect needs it). Recorded runs hold no catalysts, so the
  rules lock stays as it is until catalysts are switched on.
- The breakpoints may need tuning with catalysts in play: from play tests
  (simulations only if the user asks).
- Old saves load with no catalysts and the White Stake.

## Game modes: decisions (godot-grill, 2026-11-28)

| Decision | Choice | Why | Revisit when |
|---|---|---|---|
| When modes appear | New Game opens a pick of mode cards once 2 challenges of a Classic game are played (turn 6; the user, 2026-12-20: was a finished game), and a window says they opened | New players learn Classic first | a mode is meant for beginners |
| First mode built | Hard Mode, then Missions | Smallest rule change, easiest to tune with the simulator | |
| Hard Mode uses | Every item breaks after 3 uses as a craft part | 200 simulated runs: 3 uses ~13 re-crafts a run (Water ~3, Furnace/Tree/Tools ~2, Glass/Wire/Sugar 1; mid-tier items like Clay and Steel sit right on the line); 2 uses ~26, close to single-use tedium | play tests say it's too soft or too harsh |
| Broken item | Gone everywhere (Inventory, challenge deck, Display Mat) until crafted again; a re-craft starts at 3/3 | Simple and easy to feel | |
| Capstones and end-game cards | No exception: none is a part in 3 or more recipes, so they never break | The user | a recipe uses one 3+ times |
| Challenge targets | Same as Classic | Tune from play tests | play tests show Hard runs failing checks much more often |
| Showing uses (x/3) | Craft pop-up cards; the Inventory list; the full card view; the Crafting Bench (below each part's icon, the most important). Never in the hand or on the Display Mat | The user | |
| Last use | The card rises to the middle of the screen and breaks into pieces | The user | |
| Progress | Hard runs count for trophies, Collections and History; History shows a Hard badge | The user | |

### Open / deferred
- Other modes to weigh: Stakes, Catalysts, Station events, a weekly seeded Mission, Zen (no turn limit).

## The 2026-12-03 batch: sub-plans (with the user)

### C. Two capstones and Mega Projects (dropped 2026-12-26: one capstone at a time, "F17"; two only in Missions)
Decided: at most 2 capstones count on the mat, picked any time before a
challenge's first play, in a picker on the mat's Capstones tab (scroll your
capstone cards). Only the picked ones peek out from behind the mat. The right
pair makes a Mega Project, a new card seen only on the mat; players discover the
pairs. Each capstone is in exactly 2.

Proposed pairs: stations on far sides of the map (2+ moves apart; the only set
of 8 that gives every capstone two). **Names and powers: not confirmed yet.**

| Pair | Mega Project | Power |
|---|---|---|
| Coral Reef + Robot | Atlantis | Sunken Treasure: every card you discard gives +1 multiplier |
| Coral Reef + Homestead | The Ark | Two by Two: each station with exactly 2 cards gives +3 multiplier |
| Space Station + Robot | Mars Colony | Room to Grow: each empty slot gives +1 multiplier |
| Space Station + Homestead | Moon Garden | Low Gravity: you hold 2 more cards |
| Maglev Train + Fruit Cake | Sweet Express | Full Steam: each play gives more than the last (+1, +2, +3...) |
| Maglev Train + Metropolis | Grand Central | Interchange: cards with 2 or more stations score x3 |
| Ecosystem + Fruit Cake | Gingerbread Forest | Fairy Tale: your lowest card scores as much as your highest |
| Ecosystem + Metropolis | Garden City | Evergreen: cards that were on your last challenge's mat score x2 |

### D. Hard Mode and the Item Reference
- Classic stays without durability; Hard Mode is durability (decided).
- A broken item isn't "needed" when everything it feeds is already owned.
- Item Reference: the crafting bench's layout, slightly smaller, no "Crafting
  Bench" text; Pin at the picture's top left; station icons x1.5, no names; a
  "Full breakdown" button. Both modes.
- Hard Mode only: Craft, for an item made at a station before and now broken.
  Never a spare copy. Broken items still show in shops.

### E. Zen Mode
Helicopter travel always, no challenges, always 6 dice, no durability (decided).

### F. Draft & Craft (first version: the user, 2026-12-03)
Decided:
- Start (the user, 2026-12-04): choose 1 of the 8 stations, then open 2 tier I packs of 3
  cards (6 cards). Each is of a random kind: one of the station's colours, the station, or a
  common tier 1 item found there (it and cards made with it).
- 12 challenges, 4 groups of 3, each harder than the last, then the Grand Exhibition
  (the user, 2026-12-04: its medals are DRAFT_TIERS' last row). Missing the first
  breakpoint ends the run; any medal, or none, at the Exhibition is a win.

| Challenge | Rule | Reward (after the elements) |
|---|---|---|
| 1st of a group | None | A pack |
| 2nd | A request | A pack, then choose 1 of 3 stations to face next |
| 3rd | Beat the station's own display (at 9 and 12 a restriction too) | Only that station's shop |

- A station challenge (the user, 2026-12-04): the station's cards come onto the mat and
  are counted as the player's are; then they're swept off and that score is the only
  breakpoint. The stations' scores are from the challenge's 2nd breakpoint to halfway to its 3rd ("2 to 2.5",
  the user 2026-12-18; was 75% to 100% of the 2nd: StationDisplay, DraftStations.MOST/station_least), scored by Draft &
  Craft's rules with the station's own capstone's passive on (2026-12-18; was Classic's, no passive), no badges or upgrades;
  the opening one's up to 50 (OPENING; **assumed**: 6 cards, and losing ends the run) (the user, 2026-12-13).
  Its score isn't shown before its turn: only counted (the user, 2026-12-13).
- Elements after every challenge: only the breakpoint's, 1 to 3 (the top one adds
  an Unknown Element), with the usual Gather button and window.
- Then a pack (the user, 2026-12-03): choose 1 of 3, then 1 of the 3 cards in it, on
  the Display Mat. Its icon is on every card inside: a station's or an element suit's
  (a suit's also has tier 1 cards of the stations with that colour). Cards already in
  the deck can come too: taken again, they turn silver (double points), then gold (triple;
  the user, 2026-12-04). Gold ones are greyed out, and never all 3. Its tier is the breakpoint reached: I has
  only tier 1 cards and tier 2 cards of 10 points or less; II to IV have more and more
  tier 2 and 3 cards (DraftPacks.ODDS).
- The stations are chosen on the mat too; then straight on to the next challenge.
- A station visit starts with a roll: 3 of its elements (all six shown over the dice), before it can be left.
- The 3 stations are Easy, Medium and Hard (Draft.HARD; the user, 2026-12-04): a harder
  display scores more and has better cards.
- A station visit sells the cards of the display just beaten (owned ones as upgrades), more
  of its own up to 3 tier 1 and 3 tier 2 or 3, always its capstone, and 2 packs, one of each of its colours, of higher tiers
  at each visit (Draft.PACK_TIERS; the user, 2026-12-04).
- Cards cost elements only, not parts, paid in the speech-balloon element picker
  (`SuitSpend`). The capstone needs all its parts in the deck.
- Cards can be sold there only (the user, 2026-12-04): tier 1 for nothing, tier 2
  and 3 for an element of each suit on the card. A deck keeps 6.
- A pack there is a choice of 1 of 3 cards, for 3 elements of its colour.
- No durability in this mode for now.

Defaults to build with, unless the user says otherwise:
- Pack colours (each suit at 4 stations): Ocean and Forest Organic/Earth;
  Greenhouse and Bakery Organic/Reactive; Deep Mine and City Metal/Earth; Power
  Plant and Observatory Metal/Reactive.
- Prices: tier 1, 1 element of either station colour; tier 2 and 3, the card's
  usual suit cost (ITEM_SUIT_COST_TABLE; the user); a capstone, its suit cost and its
  parts, which stay in the deck.
- x = the bonus dice the breakpoint gives (1 to 3); the top breakpoint's Unknown
  Element too.
- Breakpoints: LOCKIN_ROUND_ANCHORS rescaled for a small deck, tuned by simulation.
- Opens from New Game's mode pick.
- Later: a full 3-at-a-time draft; building a deck from cards crafted before.

### F2. Draft & Craft, second version (godot-grill with the user, 2026-12-04)
> 2026-12-19: stations' own challenges (request early, rule later) are replaced by one shared pool in every mode, drawn at random for each offered station and scaled by stage (PLAN.md Decisions).
Replaces the first version's start, shops, selling and station rewards.

| Decision | Choice | Why | Revisit when |
|---|---|---|---|
| Start | Choose 1 of 3 capstones, unbuilt, in the mat's Capstones tab; its station gives the starting packs: 4 tier I packs, 12 cards (the user, 2026-12-18; was 2), then "Tap to Gather Elements!" (1 of each), then the deck shown with Start | A plan and an identity from turn one; a deck bigger than the hand from challenge 1 | the same cards every challenge |
| Building a capstone | Pay its usual suit cost (3 elements) from the Capstones tab, any time outside a challenge's plays; then its power, points and icons count | The user: elements need a job without shops | builds come too early (sims: one capstone takes 13% to 90%+) |
| One-time bonus on building | None (the user, 2026-12-12: removed; they were never shown, and moving them to the stations was turned down) | A capstone is one card with one power | |
| More capstones | On rival displays in later rounds (their own station's), never in a card choice (the user, 2026-12-18; from 2026-12-04 one could come in the card choice after a challenge, taking 2 of the 3 places); 2 on the mat at most (the toggle picks) | 7 Wonders Duel's wonders | |
| Paying for cards | **Changed by F15: packs are paid for, cards are free.** | The user, 2026-12-25 | |
| Nothing taken | Skipping is always allowed and pays 1 element of the pack's colour (a display: of the station's colours) | The user | |
| Silver and gold in packs | Mixed in all run; gold rare | The user | playtests |
| Shops | Gone: no station shop, roll, selling or shop packs | Streamlines the mode | |
| After a regular challenge | Elements, then 1 of 2 packs (3 until 2026-12-19), then 1 of its 3 cards | Kept | |
| After a station | 1 of 3 badges, then 1 of 3 cards from its display | The user | |
| Rival difficulty | (2026-12-18: all aim at the 2nd to 2.5 breakpoint, their capstone's passive on; 2026-12-13: the 2nd) Easy / Medium / Hard kept; a harder display has stronger cards to take afterwards; every station offers 3 badges | The user: good players will go for it | |
| Run and board (the user, 2026-12-11; replaces 12 challenges with a station every 3rd) | No fixed number of challenges (2026-12-13; was 24): the run ends at the count whose score fills the track to its finish: no rewards or choices after it, the board fills, the results over it; stations not faced yet are skipped (the user, 2026-12-24); no Grand Exhibition (the user, 2026-12-19; was: the Grand Exhibition next). No turn cap: only the finish ends a run (the user, 2026-12-20; solo ended at challenge 24 short of it); a Ghost Race also at the round its ghost finished. The pace is tuned for 20 to 24, and the user likes it. Opening: the 6 elements of the starting capstone's station, then its station challenge at once. After it 7 stops on a crib-board track of the run's total Quarks: a station challenge comes only when the total reaches the next stop. The stops are fixed, the same every game (the user, 2026-12-20; was form-based legs): 1,000 (the user, 2026-12-20: the first station within 1-3 challenges for nearly every run; was 1,500), 3,500, 6,000, 12,000, 22,000, 40,000, 60,000 and the finish at 100,000 (`DRAFT_STOPS`, from 3 runs: the finish at about turns 16, 20 and 23). Stations chain: a score past two stops gives two station challenges in a row (the user, 2026-12-20; was never two in a row, and after a single mat challenge only with its top breakpoint). The bar is the run's total, filled in one go; it stops at a station it reaches and only the score past that station shows faded; the station's own count then fills the leftover and its score together (the user, 2026-12-20; was a marker slowing near each stop, the faded bar sometimes shown without a station) | The user: 2-3 challenges between stations, 2 when doing well, 1 rare. Simulated runs: 1: 10%, 2: 62%, 3: 21%, 4+: 7% | playtests |
| Elements held (the user, 2026-12-20) | Every 3 elements of one colour held: +1 multiplier for that colour's combos. They aren't combo icons themselves; a colour not in the display's combos adds nothing. Shown by the counted elements bouncing on the element strip as the combo scores, not by more combo icons | Elements visibly help every challenge; spending them is a trade-off | it swings scores too much |
| Draw and discard (the user, 2026-12-20) | Once each a challenge. The draw works as now (paid with an element); one discard, of any number of cards. Both buttons lit until used; Discard with nothing picked says to pick cards first. Draft & Craft only (the user). Low Tide: +1 discard. Spare Battery: +2 multiplier for an unused discard. Dig Deeper: discards draw 2 extra cards. Steady Hands (The Observatory, built 2026-12-20): +1 draw. Not built, from the old ideas list: the Blue rule (no discard) | Fewer numbers and icons; clearer buttons | |
| Capstone button | Kept as it is, activated every challenge if paid for (the user, 2026-12-20: it's the main element sink, and held elements now score; a recharge per station is parked: it hurts Prized Crop) | | runs where it's still always worth it |
| Station challenges | In the first half (to 12): a request that suits the station's own cards; from 13: the station's rule; the display gets the same request or rule | The user | |
| Station rules | Ocean Flood (only ingredient combos count); Power Plant High Voltage (Reactive cards +5); Greenhouse Crop Rotation (no colour combos; +1 multiplier per colour); Deep Mine Cave-In (2 slots blocked); Forest Low Branches (tier 3 cards score half); Bakery Oven Timer (2 plays); City Keep Off the Grass (Organic and Reactive cards score half); Observatory Eclipse (tier 1 cards score 0) | Each station's cards dodge its own rule | |
| Badges | All 49 (6 per station, 7 at The Observatory with Steady Hands: the user, 2026-12-20; the list below); held for the rest of the run | The user | |
| A station lost to | 1 of its activities (2 elements) and the same Station Shop (F15); a miss elsewhere: nothing |
| Tier III pack | Only tier 3 cards (20-29 points) of the suit or station on it; never Cruise Ship; a station with fewer than 3 (Forest, Greenhouse) adds its highest-point tier 2 cards (the user, 2026-12-24; was 40% tier 3) | The user | |
| Top Cards pack ("Tier IV" in the code) | Every tier 3 card of 25-29 points, and Cruise Ship at its own lower chance (the user, 2026-12-24; was the top quarter). Never before challenge 7; rare at 7-12; likely at 13-18; certain from 19 if not seen yet; once a run | The user | |
| Galactic packs | Rare among the pack choices, free; they change the deck, after Balatro's Tarot cards; card removal is one of them | The user | |
| Space Station | Mission Control: +1 multiplier for each tier 3 card on your mat, in every mode | The user disliked Orbit | |
| Ecosystem | In Draft & Craft +1 multiplier for each time it's been activated this run; a challenge without it loses nothing (Classic: checks in a row) | The user, 2026-12-12 | |
| Early elements | Breakpoints 2 and up hard to reach in challenges 1-3, so 1-2 elements each; the first breakpoint generous | The user | playtests |

Badges (6 per station; art prompts in `assets/badges/prompts.md`):
- Ocean: High Tide (start with 2 more cards; at most still 10), Low Tide (2 more discards), Botanical Beach (living things score +8 points), Message in a Bottle (once a challenge, take back a discarded card), Ripples (your first play's cards score +8 points), Small School (2 cards of one station already make a combo).
- Power Plant: Chain Reaction (+1 multiplier for each play after the first, up to +3), Power Surge (5+ cards in one play: +3 multiplier), Recharge (the capstone's button gives back 1 of the elements paid), Overload (+5 multiplier, no discards; never offered to Ecosystem), Full Charge (cards drawn with an element +5), Booster (Reactive combos count one card bigger).
- Greenhouse: Sprout (+1 multiplier, +1 more after each station beaten), Fertilizer (after each challenge the lowest-point card you played gains +2 points for good), Seed Tray (card choices of 4), Prize Crop (silver x3, gold x4), Full Bloom (+4 multiplier for each set of the 4 suits' icons displayed), Cross-Pollination (ingredient combos count one card bigger).
- Deep Mine: Bedrock (tier 1 cards +3), Rough Diamond (your first tier 1 card scores 20), Under Pressure (3 full stacks: +3 multiplier), Dig Deeper (once a challenge, look at your next 5 cards and take one), Metal Detector (each station beaten turns 1 plain card silver), Ore Cart (+1 Metal element after each challenge).
- Forest: Deep Roots (starting cards +8), Quiet Forest (deck of 14 or fewer: +3 multiplier), Mulch (discarded cards gain the Forest icon for good), Tree Rings (cards played last challenge +4), Hibernation (keep one hand card for the next challenge), Tall Tree (the biggest card scores x2).
- Bakery: Baker's Dozen (4+ cards in one play: +13 points), Secret Recipe (a recipe counts with one ingredient missing), Fresh from the Oven (your 2 newest cards score double), Family Recipe (+2 multiplier for each complete recipe), Sugar Rush (finish in 2 plays: +4 multiplier), Second Helping (once a challenge, swap your whole hand).
- City: Corner Lot (1 extra slot), Rush Hour (a full mat: +3 multiplier), Grand Opening (each collection +2 multiplier), High-Rise (tier 3 cards +8), City Hall (+1 multiplier for each badge held), Building Permit (one card a challenge ignores the station's rule).
- Observatory: Telescope (see your next 3 cards), Star Chart (see inside packs before choosing), Wishing Star (once a challenge, draw any card from your deck), Shooting Star (a random card scores x3 each challenge), Constellation (+1 multiplier per 3 different stations on the mat), Wormhole (dropped by the user, 2026-12-04: it broke "a card laid is a card played"; **assumed** replacement on the same art: your discarded cards go to the bottom of your deck instead of out).

#### Open / deferred (assumed until the user says otherwise)
- **assumed** Silver: 8% of pack cards at challenge 1 rising to 20% by 12; gold 1% rising to 5%.
- **decided** (the user, 2026-12-16) Galactic packs on a schedule: one on offer in each stretch of the board, once and only once: between stations 1-2, 2-4, 4-6, 6-8 (board stops, not challenge numbers; corrected the same day), after a random challenge inside it, surely at its last; no other chance. Replaces the 10% from challenge 3 below.
- **assumed** Galactic packs: from challenge 2, a 10% chance that one of the 3 pack choices is galactic; it shows 2 effects, take 1 or skip. Effects (Tarot model): Black Hole (remove up to 2 cards: Hanged Man), Nebula (up to 2 cards each turned into a card of the next item tier from its station; tier 3 can't: the user, 2026-12-18, was one plating step: Strength), Supernova (turn a card into a random card one tier up from its station: Death), Mercury / Venus / Earth / Jupiter (up to 3 cards: all their icons become Metal / Organic / Earth / Reactive; a card with none gets one, 2026-12-18: Star, Moon, Sun, World), Comet (a random badge: Judgement), Solar Flare (double your elements, up to +5: Hermit), Lucky Star (the card you choose turns gold: the user, 2026-12-20, was a random one: Wheel of Fortune), and a card's own mark: Pulsar (+10 points: Hierophant), Quasar (+1 multiplier: Empress), Prism (counts as every colour: Lovers), Crystal (x2 points, 1 in 4 it breaks after the challenge: Glass), Meteorite (+25 points, no icons: Tower).
- **assumed** Tier IV pack odds per pack choice: 5% at challenges 7-12, 45% at 13-18, then certain.
- ~~A capstone in the card choice~~: never (the user, 2026-12-18); on rival displays only.
- **assumed** Station requests: Ocean and Forest Common Thread; Power Plant Reactive Set; Greenhouse Rainbow; Deep Mine and Bakery Full Recipe; City and Observatory Metal Set.
- **assumed** Mission Control replaces Orbit in Classic too: the rules lock is re-recorded.
- **assumed** (from the plan's review) Corner Lot: Metropolis's extra column with only its top slot open. Shooting Star's card is picked when the hand is dealt. Savings Bank counts the elements held when the hand is dealt. Meteorite keeps its stations, loses its suit icons. Galactic effects never touch capstones.

### F3. Draft & Craft: suit elements (built 2026-12-12)
The four suits are the only elements in this mode: Organic, Reactive, Earth, Metal.
A token is the usual white square with its suit's border and the suit's icon in the
middle: no symbol, number or name of an element. Classic, Hard, Zen and Missions
don't change.

| Decision | Choice | By |
|---|---|---|
| What's shown | Suit tokens for gathering, stock and spending | The user |
| Cards | No element ingredients anywhere. A tier 1 card made only of elements shows only its suit (F5); item ingredients stay (combos use them) | The user |
| "?" when buying cards | Pays by itself for each suit icon you're short of; your own elements always go first | The user |
| Highlight | With a card picked at a choice, the suits that will pay light up on the counter, "?" too; only when it can be bought | The user |
| The counter | At the right end of the row under the mat, all five always, at 0 too; a tap opens the mat's Elements page, over a choice Convert | The user, 2026-12-13 (Convert: **assumed**) |
| "?" for capstones | Pays for an activation too, and the same highlight isn't needed there (one tap, no picking) | **assumed** |
| "?" otherwise | Still takes any card from the deck, still swaps a challenge | **assumed** |
| Odds | As now: a random element, seen as its suit (4 elements each, so 1 in 4) | **assumed** |
| Convert | Still 3 for 1, but any 3 of a colour now count (today: 3 of the same element), so it's easier. Its "?" goes: it does nothing in this mode today | **assumed** |

What's there already: prices, cards drawn with an element, gathering and badges all work
by suit. Only the stock and the pictures are by element, so this is mostly a smaller
mode, not new rules.

**Step 1. Suit tokens** (rules, save and pictures in one commit: each needs the others)
- Stock: `s.elements` keeps its shape, keyed by suit (`{"metal": 3}`). `Data.derive` adds
  the 4 suits to `ELEMENT_SUIT`, `ELEMENT_COLOR` and `ELEMENT_NAMES` as their own element,
  so the code that looks an element's suit up (`Hand.suit_draw`, `draws_left`, the strip,
  Savings Bank, Solar Flare) works unchanged. Never in `CORE_ELEMENT_SYMS`, which Classic rolls from.
- `core/draft/draft.gd`: one `give_element(s, suit)` for the 5 places that add an element (`welcome`,
  `skip`, `finish`, Ore Cart, Homestead).
- Nothing left to choose when paying, so the picker goes: `DraftPay.price`, `_pay`, `_covers`,
  the `picks` of `choose_card`, `activate` and `build`, `SuitSpend`'s `price` / `either` /
  `on_pay`. The Capstones tab's Activate pays at once, as the mat's button does.
- Save: `SAVE_VERSION` 4, `Progress._draft_v4` adds a Draft & Craft run's elements up by suit.
- Pictures: `StationScreen.element_chip` (the mat's Elements page, Convert's grid, Skip and
  Gather), `RollPopup._chip`, `ConvertTray._big_box`; `ElementPicker` offers the 4 suits.
- Words: `CardPick`'s message ("Spend 1 Metal to take a Metal card...").
- Dev Panel: 4 counters in this mode. Run codes: `tools/run_code.py` reads `metal3` (its
  pattern only takes symbols); old codes still read.

**Step 2. "?" pays, and the highlight**
- `DraftPay.payment(s, need)` -> `{use: {suit: n}, unknown: n, short: [suits]}`: the only place
  that decides who pays. `lacks`, `cant_play`, `_spend`, `can_activate` and the strip all
  read it, so what lights up is what's spent.
- The strip (`StationScreen.suit_pill`): the "?" ring. `MatHand._show_preview` lights the
  rings of `payment()`: it runs on every pick; the strip itself is only rebuilt with the mat.
  Off again when the cards are put back, played, or can't be played.
- Cards a "?" can cover are no longer faded in the hand, nor "Not enough".
- Unknown Element tip: this mode's own text (today's sends you to a station's Convert).
- Check at 360 px: five rings beside the capstone button.

**Step 3. Ingredients off the cards**
- One filter, `RefTree.components(e)`: all of `reqs`, or only its items in Draft & Craft.
  Used by the full card (`CardPop._parts`), the list rows (`MatInventory.row_parts`) and the
  Items screen's breakdowns (`RefTree`), which can be opened during a run.
- A full card with no parts left: no "Components" title or line, and it closes up.
  Planet (16 elements) becomes a small card with its 4 suits.
- A tapped suit icon's balloon (`SuitSpend.show_suit`): the suit's name and how many you
  hold, not its four elements.

**Step 4. Balance, then finish**
- Baseline (100 runs, seed 1, 2026-12-12), runs reaching the Exhibition: 31% mid, 36% good.
  Run `draft_sim` again: the bot spends "?" on plays now. It never converts, so Convert's
  easier rate needs the user's play-tests. `DRAFT_TIERS` only if it moves past ~5 points.
- After: 35% mid (34% on seed 2), 35% good. `DRAFT_TIERS` unchanged.
- Screens `draft*`, CHANGELOG, PLAN log, `check.py full`, phone and website.

Tests: rules (an old save's elements by suit; a "?" covers one short suit; two short suits
with one "?" refused and nothing spent; own elements first; `payment()` equals what's spent;
Planet's 4 suits), `ui_play --only draft` (rings lit on a pick, dark when put back; no symbol
on any card or token), and the rules lock untouched: Classic didn't move.

Main risk: a "?" also takes any deck card, so paying with it by itself can use up one the
player was saving. The lit "?" ring is the only warning before Play.

### F4. Draft & Craft: reward nodes on the board, one reward window, selling (go given 2026-12-12)

| Decision | Choice | By |
|---|---|---|
| Reward window | Nice turns the dice into the elements in the same window, the meter still on top; Gather as usual; then the board. A beaten station's window (its icon and name, "Challenge Complete!") too | The user (the station's: **assumed**) |
| Nodes | 2 smaller nodes between stations, 16 in all, evenly spread, a third of the way each (2026-12-13); the stations in the middle of the track's turns, left and right level | The user |
| Rewards | Elements, "?", a single plain card: tier 1 on the board's first half, tier 1 or 2+ (half each) on its second. Silver or gold only when the deck has the card (35% of finds may be owned ones, as packs); never Tier IV (2026-12-19; was: gold or Tier IV, and packs) | The user |
| Pack node | A gift: its 3 cards are shown, Nice, all 3 fly into the deck. Nothing to choose, no gathering instead (2026-12-13; was: keep any of them) | The user |
| Single card | A gift too (2026-12-13) | The user |
| Seen ahead | Nothing: every node is a plain circle, gold once passed (2026-12-13; was its kind of reward) | The user |
| Collected | Once the score is in, one after another (2026-12-13): "You Found:", elements and "?" in a little window, cards fanned out as a starting pack's; Nice and they fly into the Inventory | The user |
| The 16 | 6 elements (2 of one suit; 3 in the second half), 3 "?", 7 single cards (2026-12-19: the 3 "up" finds, always one of the deck's cards upgraded, became cards) | The user |
| Nothing it can give | Every card gold already: Skip and Gather's 2 or 3 elements instead | **assumed** |
| Selling | **Since F15: once in the Station Shop.** To the station just faced, up to a display of 4 squares (tier 1 one, the rest two; the user, 2026-12-18) | The user |
| After a beaten station | **See F15** | |
| Sale price | (Tier 1: changed by F6.) 1 element of the card's suit, tier 1 too. Silver pays 2, gold 3. Double for a card that belongs to the station buying | The user, 2026-12-12 (several suits on a card: each element one of them at random: **assumed**) |
| Not for sale | Capstones; a deck keeps 6 cards, as when there were shops | The user, 2026-12-12 |

**Step 1. One reward window.** `LockInReward` shows the elements itself after Nice, with
`RollPopup`'s chips (shared, not copied). `DraftFlow._draft_lock_in`: the challenge ends
(`_to_pour` around `finish_draft_check`) at Nice, then Gather, then `DraftBoard` with that
pour, then the choices. Classic's Bonus Dice window doesn't change.

**Step 2. The rules (done 2026-12-12).** `Draft` makes `s.draft.nodes` at the start of a run and pays the nodes a
score passes in `finish`: elements and "?" at once, cards into a saved queue, so closing the
app never loses one. A queued reward comes before any other step on resume. `SAVE_VERSION` 5:
a run under way gets its nodes, those already passed marked collected, not paid.
`Draft.note` logs them for shared codes; `draft_sim` takes its rewards too, so it still plays.

**Step 3. The board (done 2026-12-12).** The nodes are circles on the track (`DraftBoard._place_nodes`),
each lighting as the Quarks pass, its elements or "?" popping out (`_gift`). Then the board goes on by
itself to the card window (`CardPrize`): cards tapped on and off, or the elements in
their place, picked as on the mat; one button. On resume it opens over the mat first.

**Step 4. Selling (done 2026-12-12).** The last phase, "sell", after a beaten station's choices
(`Draft.now_ready`, `s.draft.buyer`): the station and what the
picked cards pay on the mat, the deck's list under it, its rows tapped on and off, one button (Sell,
or Done with none picked). Their icons sit over the payout. A die: one of a card's several suits, at random. (F6: each picked icon has its station on its corner, lit if it's the buyer's.)
Skipped when the deck has only 6 cards. Saved, so it resumes; `Draft.note` logs it. A sold card
loses its upgrade and bonuses, and can be found again.

**Step 5. Finish (done 2026-12-12).** Rules tests, `ui_play --only draft`, the `draft*` screens, CHANGELOG, PLAN
log, `check.py full`, phone and website.

Risk: up to 16 more rewards make runs easier (35% reached the Exhibition in the last sim).
`DRAFT_TIERS` stays as it is until the user has played it.

### F5. Draft & Craft: tier 1 cards cost 1 element (the user, 2026-12-12; taken back the same day: F6)
**Gone:** it made cards far too hard to play (the user's play-test). Kept from it: a challenge
doesn't end while Convert could still pay for a card.

Playing a tier 1 card costs 1 element of its own suit, shown as an icon in its upper
right corner, as on every other card. Draft & Craft only: Classic, Hard, Zen and Missions
don't change (the rules lock proves it). Replaces "tier 1: free" (F2, 2026-12-10).

| Decision | Choice | By |
|---|---|---|
| Price | 1 element, of the suit closest to its usual recipe; a "?" pays as for any card | The user |
| Shown | The suit's icon, upper right, only in this mode | The user |
| Which suit | The table below: the suit most of its own elements have; a tie goes to the element the item is known for | **assumed** |
| Counts as an icon | Yes, like the other cards' icons: suit combos, suit packs, requests and rules | **assumed** |
| Spending an element to draw a card | No change: any suit still draws any tier 1 card (the user, 2026-11-28) | **assumed** |

| Suit | Tier 1 cards |
|---|---|
| Organic (10) | Water, Seaweed, Sugar, Yeast, DNA, Natural Gas, Rubber, Plastic, Plant Fiber, Fabric |
| Earth (8) | Sand, Glass, Clay, Concrete, Soil, Furnace, Tools, Aluminum Alloy |
| Reactive (5) | Fireworks, Fertilizer, Bone, Battery, Limestone |
| Metal (5) | Wire, Magnet, Steel, Stainless Steel, Brass |

Ties or near: Wire (copper), Battery (potassium), Sand (silicon), Steel (iron). Limestone
has 2 Organic elements to 1 Reactive, but it's calcium rock, and Reactive has few cards.

**How.** The table goes in `data/game_data.json`. `Mat.card(s, name)` adds the icon when
`Draft.on(s)`; `Catalog.mat_card` stays Classic's, so every place that reads its `pips` in
this mode must get the icon too: `Draft.play_price` (drop the tier 1 exception), `shows` and
`matches` (tier 1 cards are matched by their station's suits now), `ItemCard`, `CardPop`, the mat's filters. Icons gained or marked still
don't add to the price. A run under way starts paying; a station on offer or faced gets its
score counted again with the new icons (saves v6).

**Built 2026-12-12.** Found on the way: a challenge ends by itself once nothing in the hand
or deck can be paid for (as before, but tier 1 cards used to prevent it). It now waits while
Convert (3 of a suit to 1) could still pay for a card (`Draft.could_pay`).

**Check:** rules tests (price, "?", combos, packs, Classic unchanged), `ui_play --only draft`,
the `draft*` screens, CHANGELOG, phone and website.

Risk: free tier 1 cards were what you could always play. Elements only come after a challenge,
so a hand can now be unplayable, worst in the opening one (6 elements, 6 mostly tier 1 cards).
To watch when the user plays it; if it's too tight, a bigger welcome or more elements per
challenge. No simulation.

### F6. Draft & Craft: choose where you gather (the user, 2026-12-12; built the same day)

| Decision | Choice | By |
|---|---|---|
| Gathering | After every normal challenge: 1 of 3 random stations as big round icons, in the reward window; a tap pops it and the dice give that station's suits | The user |
| A station's suits | 3 icons over it, which are the odds: each element is one of the 3 at random. 2 of one suit where it's the main one, 3 different where the Classic dice are spread over 3 | The user |
| Which | `DRAFT_STATION_SUITS` in `game_data.json`, to tune as the mode is tested (in all: Organic 7, Earth 6, Reactive 6, Metal 5) | The user, the table too |
| A station beaten | Only its own icon to tap; always 6 elements (was 4) | The user |
| The opening's gift | Its station's 3 icons twice (was its 6 Classic dice) | **assumed** |
| The next station | Chosen on the board as soon as it's reached, after the rewards passed are collected, with the same icons; before the packs | The user |
| Tier 1 cards | Free, no suit, as before F5 | The user |
| Selling tier 1 | To its own station: 1 random element of that station's 3 (silver 2, gold 3). Anywhere else: nothing | The user |
| Selling the rest | As F4: double to its own station | The user |
| Sell list | No "x2" on the rows; a picked card's icon has its station on its corner, lit if it's the one buying | The user |
| Packs and Skip and Gather | Still by `DRAFT_PACK_SUITS` (2 suits a station) | **assumed** |

**How.** `Draft.finish` leaves the elements in `s.draft.gather` {n, opts}; `DraftPay.gather()` pays them.
Saved, so a closed app asks again: `DraftFlow._catch_up` runs what waits (`Draft.waiting()`): gathering,
a node's cards, the next station. `StationPick` is the icons, in `RollPopup` and `DraftBoard`. Saves v8.

To watch: free tier 1 cards and chosen elements both make runs easier; `DRAFT_TIERS` unchanged until the user has played it.

### F7. Draft & Craft: every reward before the map (the user, 2026-12-13; built the same day)

Replaces the order in F4 ("after any other challenge the map still comes right after gathering")
and F6 ("the next station: before the packs").

| After | Order |
|---|---|
| A normal challenge | Gather, packs to buy (F15), the map (the score, the nodes passed, the next station if its stop's reached), the next challenge |
| A station beaten | Gather, 1 of 3 of the cards on its display, free (its pack fills in if fewer are left to take), the Station Shop (F15), the map, the next challenge |

**How.** `Draft.finish` sets `s.draft.unmapped` after every challenge; `Draft.advance()` pays the nodes
and offers the stations. Saves v9: a run choosing its station gets its packs first.

### F8. Draft & Craft: gathering is something to do (the user, 2026-12-13; built the same day)

Gathering and the map both ask "Choose a Station", with the same icons. Gathering now offers
things to do (Collect Shells, Bake Cookies); only the map asks for a station. Rules unchanged:
each action is its station's, with the same 3 suits as odds.

| Decision | Choice | By |
|---|---|---|
| Actions | 2 per station, 1 to 3 words, none named after a card | The user |
| Title | "Choose an Activity!" (was "Let's Gather") | The user |
| Look | The action's own picture, the 3 suits round its top as now; a rounded square, so it doesn't pass for a station | The user |
| A station beaten | One of that station's own actions | The user |
| Motion | Today's pop, nothing new | The user |
| Which of the 2 | They take turns by the challenge's number, so reopening the app shows the same one and saves don't change | **assumed** |
| The opening's gift | As now: the station's name over the dice, nothing to choose | **assumed** |

| Station | Action (picture) | Action (picture) | In reserve |
|---|---|---|---|
| The Ocean | Collect Shells (a spiral shell and a scallop) | Build a Sandcastle (a sandcastle, a red bucket) | Explore a Tide Pool |
| The Bakery | Bake Cookies (a tray of cookies) | Bake Bread (a baguette and a round loaf on a wooden peel) | |
| Old Growth Forest | Go Hiking (a hiking boot) | Forage (a basket of berries) | Climb a Tree (Tree is a card) |
| Deep Mine | Dig for Gems (a pickaxe in a rock, coloured gems) | Explore a Cave (a lantern at a cave's mouth) | Go Mining |
| The City | Hunt for Scrap (a heap of gears, pipes and a can) | Demolition (a wrecking ball breaking a brick wall) | Fix the Road, Lay Bricks |
| The Observatory | Stargaze (a night sky, a shooting star over a hill) | Research (a microscope) | Blast Off |
| The Power Plant | Tinker (a screwdriver and a wrench, crossed, a small gear) | Build a Circuit (a green circuit board, a red light lit) | Recharge |
| Greenhouse | Plant Seeds (a clay pot, a trowel, seeds) | Pick Flowers (a bunch of pink and purple tulips) | Harvest Crops |

**Art prompt** (one 4x4 sheet, in the table's order; attach `art_reference/icon_sheet_v2.png` for the style):

> A sprite sheet of 16 game icons in an even 4x4 grid, square image, on a plain flat light grey
> background. Match the attached sheet's style: glossy cartoon icons for a children's game, bright
> colours, soft shading, a thick unbroken black outline round each whole icon. Each icon is one simple,
> chunky picture that reads at thumbnail size, centred in its cell, all the same size, with wide empty
> space between them. No text, letters, numbers, frames, people, hands, glow or shadows outside the outline.
> Row 1: a spiral seashell with a scallop shell; a sandcastle with a small red bucket; a baking tray of
> chocolate chip cookies; a baguette and a round loaf on a wooden baker's peel.
> Row 2: a brown hiking boot; a wicker basket full of berries; a pickaxe stuck in a grey rock with red,
> green and purple gems; a lit lantern in front of a dark cave mouth.
> Row 3: a heap of scrap metal with gears, a bent pipe and a tin can; a wrecking ball smashing a red brick
> wall; a round-cornered scene of a night sky with stars and one shooting star over a dark hill; a microscope.
> Row 4: a crossed screwdriver and wrench with a small gear; a green circuit board with one glowing red
> light; a clay pot of soil with a trowel and a few seeds; a bunch of pink and purple tulips tied with a ribbon.

**How.** `DRAFT_ACTIONS` in `game_data.json`: each station's [name, icon key], `DraftPay.action()` the one to show;
`StationPick.tile()` draws them for `RollPopup` only, `DraftBoard` keeps the stations. `tools/art/action_icons.py` cuts
`art_reference/action_sheet.png` into `assets/icons/actions/`. `DraftPay.gather()` and the saves didn't change.

**Check:** a test that every station has 2 actions with art and that they take turns; `ui_play --only draft`,
the gathering screens; CHANGELOG, phone and website.

### F9. Draft & Craft: a tighter run (from the user's 2 runs, 2026-12-14; steps 1-6 built, step 7 waits for the user's play-test)

**Why.** Two whole runs (shared codes). Run 1: 185 elements gained, the cards taken would have cost 28; the
deck's main cards in place by challenge 9. Run 2 (the current version): 178 gained, 106 unspent at the end; 14 of
the 15 cards from map packs sold; 7 of 8 cards the same from challenge 18 on. Station rules showed up 2 and 4
times, always from challenge 13. A pack's tier came from the score, so a good score gave tier 3 by challenge 3 and 7.

| Decision | Choice | By |
|---|---|---|
| Tier 3 cards' price | As now, 1 element an icon (2); they come later instead | The user, 2026-12-14 |
| Cards by the run's stage | Early: tier 1, and tier 2 of 10 points. Middle: all tier 2, a small chance of a tier 3 (10% a card, up to 21 points). Late: everything | The user, 2026-12-14; the 10% and the 21 points **proposed** |
| Where a stage starts | By the challenge just played: 1-5 early, 6-12 middle, 13 on late | The user, 2026-12-14 |
| Dice after a challenge | 1, 2 or 3 by the breakpoint (the top one keeps its "?"); a station 3 (was 6). The opening's 6 stay | The user (1 to 3); station **proposed** |
| Dice shown first | The dice about to be rolled, in a row under the activities to choose from | The user, 2026-12-14 |
| Badges cost | 2 elements of the station's colours, each badge its own fixed pair (below). Pass takes none | The user, 2026-12-14; the pairs **proposed** |
| Skip and Gather | Goes: passing on cards gives nothing. It would pay as much as a challenge now | **proposed** |
| Reroll | A card choice drawn anew, once a choice, for one "?" element (was 1-3 of any colour by the stage; the user, 2026-12-18); in Gather's place | **proposed** |
| Map packs | Gone: single cards (2) and one of your own cards a level up (3) in their 5 places | The user (no packs); mix **proposed** |
| Station rules | From the middle stage on (was challenge 13) | **proposed** |
| Choosing a station | A tap opens a second window with the station's challenge: Back to the 3, or Go | The user, 2026-12-14 |
| New rules | Day-Old, Eclipse (the color one) and Short Circuit, in place of those stations' old rules | The user, 2026-12-14 |
| Mat expansion | Classic's reveal, the first time the bigger mat shows. Grows after the board's stations 1, 2 and 4; Quick: 1, 2 and 3 (the user, 2026-12-20: the full 8 slots gave a big power spike, so a station earlier; was 1, 3, 5 and 1, 2, 4; `DRAFT_GROW_AT`, `DRAFT_QUICK_GROW_AT`) | The user |
| Breakpoints | Unchanged until it's been played: slower decks lower the scores | **proposed** |

| Station | Rule now | New rule |
|---|---|---|
| The Bakery | Oven Timer: 2 plays | **Day-Old**: cards from your last challenge score 0 |
| The Observatory | Eclipse: tier 1 cards score 0 | **Eclipse**: your deck's main color scores 0 |
| The Power Plant | High Voltage: Reactive cards +5 (a help, not a rule) | **Short Circuit**: each play discards 2 random cards from your hand |

A card scoring 0 still counts for combos. The other 5 stay (Flood, Crop Rotation, Cave-In, Low Branches, Keep Off the Grass).

**Badge prices** (O organic, E earth, M metal, R reactive; a color's own badge costs two of it):

| Station | Prices |
|---|---|
| The Ocean | Ripples OO, Small School OO, High Tide OE, Message in a Bottle OE, Low Tide EE, Botanical Beach EE |
| The Power Plant | Overload RR, Booster RR, Chain Reaction RM, Power Surge RM, Recharge MM, Full Charge MM |
| Greenhouse | Full Bloom OO, Sprout OE, Fertilizer EE, Cross-Pollination OR, Seed Tray ER, Prize Crop RR |
| Deep Mine | Metal Detector MM, Ore Cart ME, Bedrock EE, Rough Diamond MO, Under Pressure EO, Dig Deeper OO |
| Old Growth Forest | Tall Tree EE, Deep Roots EE, Quiet Forest EO, Tree Rings EO, Mulch OO, Hibernation OO |
| The Bakery | Secret Recipe OO, Baker's Dozen OO, Family Recipe OR, Sugar Rush OR, Fresh from the Oven RR, Second Helping RR |
| The City | High-Rise MM, Corner Lot EM, Grand Opening EE, Building Permit MR, City Hall ER, Rush Hour RR |
| The Observatory | Telescope MM, Wishing Star MM, Star Chart MR, Constellation MR, Shooting Star RR, Wormhole RR |

**The budget on paper** (both runs' scores and choices, not simulated; through challenge 23, the opening's 6 counted):

| | In | Cards | Capstones | Badges | Left for rerolls and Galactic Events |
|---|---|---|---|---|---|
| Run 1 | about 114 | 19 | 6 | 16 | 73 (it hardly used its capstones) |
| Run 2 | about 118 | 30 | 45 | 16 | 27 |

**Steps.** One commit each, the game playable after each; `check.py fast --only draft`, and a rules test with the rule.

1. **The expansion reveal.** Never plays here: `MatExpand.fresh_rect` waits for Classic's rounds (`MAT_GROW_ROUNDS`
   against `s.visits`, 300+ in this mode) and `DraftFlow._draft_home` skips `CheckFlow._check_intro`. Grown = `Mat.stage(s)`
   over `s.matExpandSeen` when the stage is the mode's own (`demoStage`). The choices after challenges 6, 12 and 18
   already draw the bigger mat: `DisplayMatScreen._stage()` stays at the stage seen till the reveal. Plays before the
   challenge's window: `_check_intro` with what follows as a parameter, so a station's challenge uses it too. Classic's path as it is.
2. **Cards by stage.** `Draft.part(s)`, 1 to 3, from the challenge just played (6 and 13; 13 is `LATE` already). Packs' tier
   and `ODDS` by it (the early limit, `FIRST_MOST`, is there already; the middle's tier 3 one beside it, in `pack_pool`).
   `s.draft.tier` stays the breakpoint reached: `station_due` and the dice need it. The same limit for a beaten station's
   cards (`_display_cards`, `station_tier`), the fill-ins when a pack runs short, single finds, Supernova; Tier IV in the
   late stage only (`TOP_ODDS`). A station's own display keeps all its cards.
3. **The budget.** `Draft.dice()`; "+1 element" singular. `RollPopup` draws the dice to come under its activities, with
   the reward window's die (`more`, and the "?" if one's due); the tapped activity throws them as now. A badge's price is
   its `cost` in `BADGES` (game_data.json), two suits; a test: 2 of its own station's colours each, every pair the station
   has used. Paid with the cards' `payment()` / `_spend()`; `choose_badge("")` is Pass. `gather_suits`/`gather_count` stay
   only for a find that's all gold already. `DraftPacks.reroll()`: takes one "?" element (2026-12-18), flagged in
   `s.draft.rerolled` till the choice ends, draws without the cards just shown. `MatChoice`: a badge shows its 2 suits, faded
   when short (as cards' `dim_suits`), Pass on its own button on the mat's top-right corner (2026-12-18), Reroll where the Gather panel was.
4. **Map finds.** `_nodes()`: "pack" and "pack2" out, "up" in: an owned card not gold, offered as a prize, so
   `_add` upgrades it and `CardPrize` shows its silver face with no new window. (2026-12-19: "up" gone, see F4's Rewards.)
5. **Station rules.** The 3 rules: `STATION_RULES`, `STATION_CHALLENGES`, `Orders.KINDS`; scoring in `Mat._ruled_points`
   (Eclipse's colour set in the order when the stations are offered), Short Circuit in `Hand.play`. No station's own rule counts on its
   own display (`rival_score`): with rules from challenge 6, Cave-In left Deep Mine 114 of its 480 (2026-12-14). `station_order` asks the stage, not `LATE` (capstones keep `LATE`).
   `DraftBoard._offer`: a tap no longer bursts the icon but opens a small window over the 3: the station, its challenge
   (`OrderInfo.name_of` / `line_of`; the early stage's requests too), the X and Go. Only Go calls `choose_station` and bursts it, so Back
   costs nothing and the 3 stay the same. `StationPick` gets a "confirm" switch, off for gathering (one tap, as now). The challenge's own window
   after the curtain goes for a station chosen this way: it was just read (**proposed**; the opening one keeps it, and the icon still opens it). Offered: 3 of the 5 whose rules cost your last mat the most, so a rule always bites.
6. **Release A**: save v11, `check.py full`, the changed screens, CHANGELOG, phone and website. **Then the user plays it.**
7. **Galactic Events** (Release B, after that play). After challenges 5 and 12, before the map moves on: 1 of 2
   events, 6 elements of any colour, or Pass. Each changes a group of cards, shown before and after. First set:
   *Color Shift* (all your cards of one color turn another: the group's color combo stays), *Station Star* (all your
   cards of one station a level up), *Alloy* (all your tier 1 cards gain a color icon), *Meteor Shower* (all your cards of one
   color +5 points), *Big Bang* (your 3 lowest cards become random ones of this stage). One of the 2 always suits the
   deck's main color or station. Effects in `core/draft/draft_galactic.gd` through `s.ups`, `s.gains`, `s.cardBonus`, read by `Mat.card()`;
   only Color Shift needs a new key (`s.recolor`, card by card). Galactic Packs stay. Prices stay the printed icons'.

**Saves.** v11: nodes not passed yet that were packs become the new finds; a prize already
open stays; a station already chosen keeps its score with its station's new rule; `matExpandSeen` = the stage now, so an
old run shows no late reveal. A missing `rerolled` is "not yet".

**Nothing else moves.** Every change sits behind `Draft.on(s)`, `DraftStations.rule(s)` or data only this mode reads. Classic, Hard,
Zen, Missions and Quick Rules use `Mat.score`, `Hand.play`, `MatExpand` and `StationPick` too: the rules lock (`tests/goldens`)
must pass **without** re-recording, `ui_play` still sees Classic's reveal, and gathering keeps its one-tap pick.

**Godot.** Rules stay in `core/` (static, no nodes), changed only through `Game.draft_do`; numbers and texts in
`game_data.json`; screens redraw from `Game.state_changed`. Reused: `RoundButton`, `CardPrize`, `StationPick`, `MatExpand`,
`OrderInfo.rule_text`. No new autoload, no new scene until step 7.

**Parked.** Tier 3 at a higher price; elements paying to change single cards (the first idea, 2026-12-14); badges you
switch on; steeper late goals (after Release A's runs).

### F10. Draft & Craft: 4 badges, one capstone with a playstyle (talked through with the user, 2026-12-14; built)

**Why.** A run takes about 8 badges and drops none, so there's little to decide. Badges you tap have no room in the UI and
nothing says they can be tapped. A capstone's effect is the same at any station and only on when it's paid for. Now: 4 badges,
all passive; one capstone a run, its own effect always on, and its button for something outside the rules.

Draft & Craft only. Until a step is built, the older rows above (F2 on) say what the game does; the step replaces them.
**Every number here is a first guess: the user's play decides.**

#### Badges

| Decision | Choice | By |
|---|---|---|
| How many | 4 at most | The user |
| A 5th | It replaces one of the 4: pick the new one, tap the one that goes. Passing stays | The user |
| Its price | The new badge's usual 2 elements, nothing back for the old one, which can be offered again | Agreed |
| What a badge already did | Stays when it goes (Fertilizer's points, Ore Cart's elements) | **assumed** |
| Comet (Galactic Pack) | A free badge; with 4 held it's offered with the same swap, and can be refused | Agreed |
| Sprout | Grows from when it's taken, not from the run's start (taken late it was worth up to +8 at once) | Agreed |
| Tapped badges | None left; same names and pictures | The user |
| Cruise Ship (a tier 3 card) | +1 multiplier for each badge held (was: each capstone, now never more than 1) | Agreed |

| Badge | New effect | Was |
|---|---|---|
| Message in a Bottle | Your best discarded card still scores its points. | tapped |
| Dig Deeper | Each discard draws 1 extra card. | tapped |
| Wishing Star | Your highest card is always in your first hand. | tapped |
| Second Helping | Cards in your second play score double. | tapped |
| Telescope | Your lowest card scores as much as your highest. | tapped |
| Layers | All 4 colors on your mat: double your Quarks. | +1 a color (from Fruit Cake) |
| Constellation | +1 multiplier for each different station on your mat. | +1 every 3 (from Coral Reef) |
| High-Rise | +1 multiplier for each tier 3 card on your mat. | +8 points each (from Space Station) |
| Full Charge | Every card scores +3. | cards drawn with an element +5 (from Robot) |

#### Capstones

| Decision | Choice | By |
|---|---|---|
| How many | One a run, the one chosen at the start; none in packs or from stations | The user |
| Always on | Its effect, from the first challenge; its icon always at the mat's top left | The user |
| The button | Its usual 3 elements, once a challenge | The user |
| Its own points (34-39) and color icons | Count only once the button is pressed, that challenge | The user |
| Packs | Lean to its station: in about 2 of 5 choices (1 in 5 now), nothing on screen says so | The user; the 2 in 5 agreed |
| Classic, Hard, Zen, Missions | Keep today's capstone effects | The user |

"A Forest card": any card showing that station's icon.

| Capstone | Always on | Button |
|---|---|---|
| Coral Reef | Each card made with Water: +1 multiplier. +1 draw each challenge (the user, 2026-12-25). | The tide turns: your hand goes back into the deck, then draw 10. |
| Robot | Any card of the run (offered, the opening packs', the board's) is silver 33% of the time, gold 3 times as often as usual (the user, 2026-12-25; was 3 times as likely, never the opening packs'). | This challenge, each silver card on your mat: +1 multiplier, each gold one +2. |
| Homestead, "Love and Care" | Every card on your display gains +1 for good, right after the count (the user, 2026-12-20; was Greenhouse cards only). | One card on your mat gains +5 for good. |
| Maglev Train | Tier 1 cards stack 3 to a slot (the user, 2026-12-24: no +2 points any more). | Draw 3 tier 1 cards from your deck. |
| Ecosystem | The cards in your discard pile score half their points, silver and growth counted, the sum rounded up, before the multiplier (the user, 2026-12-25; was +1 multiplier for each tier 1 card there). +1 discard each challenge (2026-12-24). Never offered Wormhole: it leaves no discard pile. | The discard pile's Forest icons count in the display's Forest combo for the rest of the challenge, cards discarded later too (the user, 2026-12-24; was take back 3). |
| Fruit Cake | [Water], [Sugar] and [Furnace] are always included in recipes (all recipes; the icons in the text). | "Layer Cake": complete recipes score x3 instead of x2 this challenge (the user, 2026-12-24; was 2 ingredients into the hand). |
| Metropolis, "Rent" | Each building on your mat pays every element on its card, right after the count, won or lost (the user, 2026-12-20; was 1). | 1 extra slot this challenge. |
| Space Station, "The Core" | Its button costs any 3 elements; each colour paid adds its own effect this challenge (table in BALANCE.md "Space Station"; the user, 2026-12-25). | Play 1 of 3 Tier III cards (20-29 points, never Cruise Ship) this challenge, never kept. |

- **Homestead's growth** is added after silver or gold, never multiplied by them (a complete recipe still doubles it).
- **Rent**: Log Cabin, Building, Lighthouse, Skyscraper, Library, Museum, University; no limit (the user: a board of buildings isn't
  that strong). Not Farm or Bridge. It's a slow start on purpose: none come before challenge 6, and no Building is given at
  the start (the user). Where the capstone is chosen, the 7 pictures show under Metropolis; no mark on the cards in the run (the user).
- **Space Station's random cards**: any card but capstones, tier 3 from the first challenge too. Only ones that fit, not in your deck or on the
  mat; it stays for that challenge, and is a play of its own. Late-game cards only if seen (**assumed**).
- **Fruit Cake** (**assumed**): recipes only, not ingredient combos. A card complete without any of its ingredients on the mat scores x2; the
  bonus for a recipe made in one play still needs a real ingredient in that play.
- **Telescope** (**assumed**): the capstone isn't counted, and a card a station's rule sets to 0 stays 0.
- **Paying** (the user, 2026-12-14): every button pays first, and one with nothing to do isn't pressed. Its pick window stays open till a
  card is taken (Ecosystem's 2nd and 3rd are optional) and opens again if the app closed before.

#### Cards and draws

| Decision | Choice | By |
|---|---|---|
| Late-game cards | All 22 can come, in their own packs and card choices, whatever the capstone; the early, middle and late limits hold | The user |
| Only if seen | The capstone that unlocks them was made in Classic or Hard (Zen's and Missions' rule). The run's own capstone doesn't open them by itself | The user ("must"); Hard counts: **assumed** |
| Testing | Run from Godot on this machine: all seen. The phone and the website follow the real rule | The user |
| An element's draw | A random card of its color from the deck, no choosing; none left: faded, nothing spent | The user |
| "?" | Choose any card in the deck, as now | The user |
| Tier 1 cards | No color icon, so only by normal draws, "?" and capstone buttons | The user |

#### Steps

One commit each, the game playable after each; `check.py fast --only draft` as it's built, `full` at its end, a rules test with each rule, CHANGELOG, phone and website.

1. **Badges** (built 2026-12-14). The swap's 4 show under the choice, in the deck list's place (`MatChoice._swap_row`, shot state `draft_swap`).
   - `Badges.MOST := 4`; `DraftStations.choose_badge(s, id, out := "")`: refused at 4 without an `out` that's held. `Draft.note` keeps `out`.
   - Swap on the mat (`MatChoice`, phase "badges"): with 4 held, a picked badge shows the 4 held to tap; Take lights once one is chosen.
   - Comet with 4 held: phase "badges" with that one, marked free; after it `DraftPacks.after_cards`, not the station's cards. Below 4: as now.
   - Sprout: `s.draft.sprout`, the stations beaten when it's taken (missing in an older save: 0).
   - New effects: `Badges.points` (Second Helping as Ripples with `matPlays[1]`, Full Charge), `mult` (Constellation, High-Rise),
     `flat` (Message in a Bottle: the best of `h.tossed`, the names discarded, not on the mat), `Hand.discard` (Dig Deeper), `Hand.deal` (Wishing Star),
     `Mat.score` (Layers through `layered`; Telescope once every card's points are known). Texts in `BADGES`.
   - Goes: `Hand.ONCE`, `badge_cards`, `badge_why`, `use_badge`, `h.used`, `h.drawn`; `_use_badge` and the badges on the Elements page
     (`display_mat.gd`); `CardPick.badge`; their tests and the shot state's badges.
   - Cruise Ship's count and its `DRAFT_SIGNATURES` text.
   - An older run with more than 4 keeps them; the next one taken replaces one.
2. **One capstone, always on, and the packs** (built 2026-12-14: `core/draft/draft_caps.gd`, `DRAFT_CAPS`, `DRAFT_BUILDINGS`; Classic effects off in Draft & Craft via `Mat.mods().draft`; no save step: an older run keeps its extra capstones as cards, the first one owned is the run's).
   - `core/draft/draft_caps.gd` (`DraftCaps`), as `Badges`: the run's capstone and its always-on effect. Texts: `DRAFT_CAPS` in the data, {always, button}, for
     `DRAFT_SIGNATURES`' capstones; `CardPop` shows both. `DRAFT_BUILDINGS`: the 7 names.
   - In a Draft & Craft run `Mat.score` and `Mat.layout` leave out Classic's capstone effects and ask `DraftCaps`. A station's display is scored
     on a bare state, so it keeps Classic's and its goals don't move.
   - Where each one goes: Coral Reef, Ecosystem (`h.discards`) in the multiplier; Maglev Train through `Mat.mods()`; Fruit Cake in `Mat.is_complete`;
     Robot in `Draft.next_level` and the opening packs; Homestead and Rent after a challenge passed (beside Ore Cart, so the elements show in the same
     throw; each of a random icon of its building); Space Station: `s.draft.core` {colour: n}, the elements paid, read through `DraftCaps.core()` (nothing unless its button is on).
   - Homestead's growth: `s.grow` {card: points}, added last in `Mat.card()`; `drop_card` clears it.
   - The icon at the top left shows what it gives now ("+3"), dim when nothing.
   - Choosing at the start: both effects under each capstone, short; Metropolis' 7 pictures.
   - No more capstones: `CAP_CHOICE`, `offer_display_cards`' `cap` and the 2-wide places go; `can_take` refuses them. The mat's Capstones tab stays: it shows the capstone's card as big as fits in the mat, at the full card's proportions (the user).
   - Packs: the capstone's station 3 times as likely in `DraftPacks.packs()`.
   - Saves: an older run's first capstone is the run's; the others stay as cards, without effects.
   - Until step 3 the button gives the capstone's points and icons only.
3. **The buttons** (built 2026-12-14: `DraftCaps.can_press/press/press_cards/press_pick`, `CardPick` "press", `s.draft.cap` the run's capstone; a button with nothing to do isn't pressed).
   - `DraftPay.activate` stays the payment; the action in `DraftCaps`. `CardPick` for the choices (Homestead from the mat, Ecosystem from the discards, Fruit
     Cake from the hand, Space Station from its 3).
   - Never past 10 cards in the hand. Metropolis' slot: the top of an extra column, as Corner Lot's; with both, that column's 2 slots.
   - Space Station's card is in `s.mat`, never in `s.items`: what changes cards for good (Fertilizer, growth, Crystal) skips it.
   - Robot counts cards played after the press too.
   - Then **the user plays**: goals (`DRAFT_TIERS`), Rent, Fruit Cake's early strength, Homestead's monster card.
4. **Cards and draws** (built 2026-12-14; an older run without `s.unseen` sees them all).
   - `s.unseen` set at the start as in Zen; in this mode `Catalog.item_open` asks only that. Empty with `OS.has_feature("editor")`; the checks set their own.
     An older run gets it from what's been made. A station's display can play them too: watch the late goals.
   - `Hand.suit_draw` picks at random here; `draws_left` and `suit_cards` without tier 1. A tap on an element draws at once, no `CardPick`; "?" as now.
     Classic, Hard, Zen and Quick Rules keep choosing. Help and hint texts that say you choose.
5. **The collections' sign** (gone 2026-12-27, with the named collections; decided and built 2026-12-14, every mode: a "!" on the star button when `MatChips.starred()` has a known collection on screen; every other "!" stays; the cards' ⭐ stays for now). The star on cards goes; a sign on the Collections button,
   bottom left, shows when the cards in hand can finish a collection. The user said "!", but the combo row's "!" already means a collection not
   found yet: proposed, the star itself on the button. Open: this mode only, or everywhere?

0. **Done first, everywhere (the user, 2026-12-14):** tapping an item's picture in a list row (the viewer under the mat,
   the inventory's list, a station's rows) opens its full card over the screen (`StationScreen.wide_row`).

**Nothing else moves.** The rules lock (`tests/goldens`) must pass **without** re-recording. No new autoload. F9's Galactic Events come after this; its prices
then count with Rent.

**Parked.** "Skyline" (each City card +5 for every one played before it), a random Observatory card visiting the hand each challenge, a Building given at the start, a limit on Rent.

### F11. Draft & Craft: fewer screens round a challenge, the showdown, no game over (talked through with the user, 2026-12-16; built)

| Decision | Choice | By |
|---|---|---|
| Challenge intro | One screen: the challenge drawn across the shutter doors (station icon, challenge no., the rule as an icon sum, rewards as icons and numbers); the doors part through it; the rule's icon flies to a chip by the Quark Meter and stays while playing. Replaces the separate challenge window. Look waits for the user's generated images | The user (poster: recommended) |
| Station's turn | After the player: the player's display is committed, slides down over the hand; the station's empty mat and header come down from the top; its cards slide in from the right. No "<Station>'s Turn" banner, no station count first, no sweep | The user |
| Layout | Mats shrunk as little as possible: station header at the top, its mat, 2 Quark Meters side by side, the player's mat, the button hub; each side's combos counted on its own side | The user |
| Counting | Both meters count together, bouncing in unison combo for combo, until one mat runs out and the other keeps going; sounds don't clash | The user |
| Meter while playing | Counts as usual; the display is counted again in the showdown | The user |
| Winner | The higher score; a tie is the player's | The user |
| Losing | No challenge ends a Draft & Craft run (replaces "missing the first breakpoint ends the run" and the opening's) | The user |
| A lost station | Its Quarks count as usual; no rewards at all, not even elements | The user |
| A beaten station | Its rewards on the Display Mat: both its activities, titled "Tap the Activities!"; each pops and shows its elements where it was: 2 each, 4 in all (was 3; replaces "3 each", which rested on a wrong "6 as now") | The user, 2026-12-16 |
| Every challenge's reward | The activity choice on the Display Mat, no Gather window or button: the tapped one pops, the others vanish at once, its elements show where it was and fly into the element strip by themselves | The user |
| Run's end and goal | The Quark finish stays and is the goal: reach it in as few turns as possible (like cribbage: same total, better runs). Turn 24 a hard cap | The user |
| Map | A fixed layout: station stops at set Quark totals; each gap = 3 challenges scored halfway between Classic's breakpoints 1 and 2 (replaces `DraftPath.next_leg`'s form-based gaps). After a win or a loss, on to the next stop | The user |
| Passing a stop | The track stops at the station; the Quarks beyond it still count, shown as "potential": the path past the stop faded out, filled in once the station challenge is done | The user |
| Turn clock | A clock counting up, top left of the map, on the left end of the Quark Meter that pours into the progress bar; when the pour is done the clock's number goes up. The animation to be dialled in with the user (offer a tuning page). End screen: "Finished in N turns", best kept | The user |

#### Open
- Two stations in a row (today: never): wait for the user's old games, to tune the gaps on real data.
- The stops' actual Quark numbers: worked out from Classic's tables and shown to the user before committing.

#### Steps (proposed order)
1. The shutter poster (after the user's images).
2. No game over; the fixed map with "potential" Quarks; the turn clock. **No game over built 2026-12-16** (`Draft.finish`: a miss goes to the board with nothing, a lost station's stop passed; `Draft.CAP` 24 ends the run). History's count of challenges (`Draft.beaten`) now counts misses too.
3. Activities on the mat, elements flying in, no Gather. **Built 2026-12-16** (RollPopup's `page` mode; the hub's Home greyed "Next" meanwhile; a short page shrinks the activities).
4. The showdown. **Built 2026-12-17** (`Showdown`, ui/windows/mat/showdown.gd; the station's turn before the hand removed). Plan as built:
   - A station challenge's start: no `_turn_banner`, no station count, no `rival_out` (`DraftFlow._draft_home`'s ready branch):
     the intro, then the hand at once; the meter's one breakpoint is the station's score (`Draft.tiers`, as now).
   - Its Lock In (`DraftFlow._draft_lock_in`, foe != null): no `_count_then` for the player; `Showdown` plays, then the win
     (total >= foe.score: `LockInReward` as now) or the miss path.
   - `Showdown` (new, `ui/windows/mat/showdown.gd`, over the mat): the real mat's page tweened down over the hand (just
     over the hub), scaled to fit; a second `DisplayMatScreen` (`rival` = foe, `playing` = true) for the station's side,
     in the top region under `MatChoice.station_head`'s band, sliding down from above, its cards in from the right
     (`MatCount._rival_in`); the 2 meters side by side between the mats (station's left, player's right).
   - Both counts at once: each mat's `count.play_lock_in` (same 0.22 s beat, so they bounce in unison); the station's
     sounds muted while the player's still play.
   - Risk to check first: a second `DisplayMatScreen` (it connects `Game.state_changed`, assumes `App.current.panel_node`).
     Fallback: draw the station's cards as `ItemCard`s in slots from `Mat.layout`, counted with `MatCount.score_beats`.

### F12. Draft & Craft: Ghost Race (godot-grill with the user, 2026-12-18; built)

**Changed by F14 (2026-12-20):** no Create a Ghost, challenges by place on the board (not by round), races on the solo run's stations. The codes, the two bars, the showdown and the finish are still as here.
Race another player's recorded run, offline: their mats come from a code, compared with yours after every round.

| Decision | Choice | By |
|---|---|---|
| Where | Draft & Craft asks Solo or Ghost Race. Ghost Race: built-in ghosts, Load (paste / an opened link), Create a ghost | The user (recommended) |
| Solo | Unchanged (station displays, station-only rules) | The user (recommended) |
| A ghost | Any finished Ghost Race run (only finished runs can be saved or sent). "Create a ghost" = a race with no opponent yet; a race against a ghost can be shared back (rematch chain). Solo runs can't be ghosts (different schedule) | The user / derived |
| Shared rounds | Every round's challenge description comes from one random list in the code, the same for both: rounds 1-2 none, 3-6 requests, 7-10 restrictions, 11+ all the restriction types and the 8 station rules mixed at random | The user |
| Comparing | After every round, a showdown: your mat against the ghost's mat of the same round (not the same map node). Winning an ordinary round gives nothing extra; rewards come from your own breakpoints as in solo | The user |
| Map | Solo's map (F11): your own Quark stops and finds. The opponent's finds never shown. A second bar, each in its own track (two clear side-by-side paths, the user 2026-12-18), like a cribbage board: the ghost's Quark total by round | The user |
| Station nodes | Reached at your own stops; no station display to beat. Win or lose, after that round's showdown (not on the map, unlike solo) a Display Mat choice of 3 stations, as every other choice; then its rewards (1 of its 3 badges, 1 of 3 cards from its unplayed display; the user, 2026-12-18). The node shows the station chosen, no winner's colour (the user, 2026-12-18; replaces red/blue rings) | The user |
| Winner | First to the finish; same round: more Quarks. No round cap: a race goes on until someone finishes (a ghost always finished its own run). Ends at once: winner screen with both bars, both full decks to look through, Rematch, Share. No Grand Exhibition | The user (recommended) |
| Ghost info | Nickname, capstone and badges (as they stood at that round); its mats in showdowns; its full deck at the end | The user |
| Sharing | Short codes (6 letters) through a small online service storing ghosts only; typed in the game (the user, 2026-12-18; replaces the QR) | The user |

#### Open / deferred (assumed until the user says otherwise)
- **decided** (the user, 2026-12-18) "Restrictions" = Classic's restriction challenges; round 11+ mixes all of them with the 8 station rules.
- **assumed** The code holds: version, nickname, the descriptions' seed, per round the mat (cards, silver/gold, effect marks, slots), its score and any badge gained, and the final deck. Scores are stored, so a later rules change never changes a ghost's results. The player shares only a 6-letter code; the service keeps the ghost (see Sharing above).
- **assumed** A nickname of up to 10 letters, chosen on Create a ghost; no real names.
- **decided** A tap skips or speeds up a showdown (they're short anyway). Scores stored in the code; nickname up to 10 letters (the user, 2026-12-18).
- **decided** (the user, 2026-12-18) No round cap in a race (replaces the 24 assumed).
- **decided** (the user, 2026-12-18) Any number of ghosts kept, to send any time: a Ghosts list that looks like the run History (capstone, final score, ...). **assumed** One race in progress saved at a time, apart from the solo save.
- **decided** (the user, 2026-12-18, the plan's review) Round 1 an ordinary round (no opening display); a tie at the finish (same round, same Quarks) is a draw; solo's breakpoints kept (a race is harder: may move the balance, judged by play); nicknames picked from a list (GHOST_NICK_WORDS: no typed text goes online), given at random for now, a pick in step 3; the shared challenges from the race's own seed, apart from the card luck.
- Built-in ghosts: made by the user in Create a ghost, shipped with the game.

#### Steps (proposed order)
1. Create a ghost: the race's shared descriptions, recording each round (mat, score, badges) and the final deck; nickname. **Built 2026-12-18** (`DraftRace`, core/draft/draft_race.gd; Draft & Craft asks Solo or Ghost Race (`ModePick.DRAFT_MODES`); a station node's round marked in `race.stations`, then `phase` "stations" on the mat; the finish ends it (`DraftRace.finish`); the ghost kept in `Progress.ghosts`, user://ghosts.json). Ghost Race starts Create directly till step 2 adds the list.
2. A race against a recorded ghost on this device: the second bar, a showdown every round, red/blue station nodes, the finish screen and deck review. **Built 2026-12-18**: Ghost Race opens the Ghosts list (`HistoryWindow.show_ghosts`: History's rows, Create a Ghost on top, a tap asks to race); `DraftRace.foe` (the ghost's round as the showdown's rival: its nickname, capstone and badges in the header, its card levels; only real card names), `ghost_score` (the beats rebuilt with its badges, the total its own); `DraftRace.advance` (first to the finish, the same round more Quarks, a tie; the ghost done first: lost); a round's `w` and `a` (board place) kept; the board's blue bar beside the gold one, (red/blue station rings removed 2026-12-18; two separate tracks); the end: the result, both totals, the ghost's deck, Rematch.
3. The code: Share (a 6-letter code), Load (typed in). **Service live 2026-12-18**: `ghost_server/` (a Cloudflare Worker + KV, the user's account): POST /ghost -> {code}, GET /ghost/CODE. It keeps only a ghost's fields and "Word Word" nicknames; the game must still drop unknown card names on load. **Game side built 2026-12-18**: `GhostCodes` (upload, download, `clean()`: only listed nicknames, real capstones, cards and badges, levels 0-2, marks dropped); `GhostCode` window: Create a Ghost picks a name first (3 from the list, Other names), a ghost row's ⧉ shows its code (sent once, kept as `code`) with Share, Enter a Code (the game's own letter keypad, the code's 31 letters) fetches it into the Ghosts list and asks to race. Android export has the internet permission. `tests/manual/ghost_live.tscn`: a by-hand round trip with the live service.
4. Built-in ghosts (the user plays them). **Built 2026-12-18**: `data/ghosts.json` (`GhostCodes.built_in()`, each through `clean()`), listed under the player's own, no ⧉; added by code with `python godot/tools/add_ghost.py CODE`.

### F13. Quick Draft: a half-length run (godot-grill with the user, 2026-12-20)

**History:** since F14 its length is the only one; see there for the numbers now.

Draft & Craft in 10-12 turns, every progression kept in the same order, twice as fast. Beside the full run, to test both.

| Decision | Choice | Why | Revisit when |
|---|---|---|---|
| Where it's picked | A "Quick" button on Draft & Craft's card in New Game, between Solo and Ghost Race; the Ghosts list has Create, Quick, Enter a Code | One tap, easy to tell apart | it replaces the full run |
| Rewards | The same as the full run, each turn (1 of 2 packs, its cards, elements by breakpoint, station badges) | The user | play-tests say the deck is too thin |
| The clock | Everything that climbs with the challenge count climbs twice as fast: card stages (`MIDDLE`, `LATE`), challenge kinds (requests, easy, hard), station displays' strength, the challenge's `DRAFT_TIERS` row (turn n uses row 2n-1) | Same progression in half the turns | - |
| Smaller deck | The score targets on the fast clock are scaled down (one factor, **assumed** 0.6 to start), so the half-sized deck can reach them | The user picked lower targets over a bigger deck or bigger rewards | after the first short runs |
| Stations | 6 stops after the opening, then the finish | The user | - |
| Track | The full game's first 7 stops, finish **60,000**: 1,000 / 3,500 / 6,000 / 12,000 / 22,000 / 40,000 (the user, 2026-12-20: gaps growing steadily; was finish 75,000, from a Robot run and a Metropolis run: 1,000 (was 2,250: the first station in 1-3 challenges, the user) / 7,500 / 17,500 / 26,000 / 40,000 / 52,500; was 3,000 ... 70,000, finish 100,000): Robot about 11 challenges, Metropolis about 20 before its new Rent and Building. Capstones are meant to feel different (Robot fast early, Metropolis big late) | Two runs (`playtests/2026-12-20_desktop.txt`, `2026-12-20_metropolis.txt`) | more Quick runs, after step D |
| Turn cap | None: only the finish ends a run (the user, 2026-12-20; was 12) | - | - |
| Ghost Races | Only against a ghost of the same length: a ghost records `quick`, and is raced at its own length | Fair races | - |
| Board | Stops: the start, halfway up the left, the two top turns, halfway down the right, the middle of the last U bend, halfway up the final stretch, the finish (the user, 2026-12-20) | | |

Unchanged: hand size, plays per challenge, capstone abilities, the run ending the moment the board fills, saves (a run keeps the length it started with; older saves are full runs).

### F14. One mode, every run a ghost (the user, 2026-12-20; built the same day)

| Decision | Choice | By |
|---|---|---|
| Modes | One Draft & Craft: the full run is cut, Quick's length is the one. Its card in New Game: Play, Race a Ghost | The user |
| The board | Station 0 (the opening one), stations 1-6, the finish flag: `DRAFT_STOPS` 1,000 / 3,500 / 6,000 / 12,000 / 22,000 / 35,000, finish 50,000 | The user (the flag's 50,000 and 6 stations); the stops between: assumed |
| The clock | `DRAFT_TIERS` holds the real rows (12, then the last stays); middle stage from challenge 4, late from 7; the mat grows after stations 1, 2, 3 | Quick's, written out |
| A stop | ONE challenge, shown above the 3 stations; the player picks which to face it at, then visits it. A tap on a station shows what beating it could give (its badges not held, the cards that can be offered; not the display's score), a tap on one its details; Go takes it, X looks at another (2026-12-24). In a race only the badges: the cards would be the ghost's display | The user |
| Between stations | Every turn has its own challenge: requests most right after a station, harder ones toward the next, and harder further along the board | The user |
| The pool | All 22 types. Stations 0-2 from the gentle 8 (the 7 requests, Low Branches); stations 3-6 from the other 14 in any order, none twice | The user: 3-6 mixed, not in bands |
| Where they come from | The run's seed and the place on the board alone (`DraftChallenges`), never the player's cards; the least seen so far first, so each type shows about once a run | So both racers have the same |
| Ghosts | Every run is recorded; one that reached the finish is a ghost: in the Ghosts list to race, and shared from History's ⧉ (Ghost, or Run Code). Its name is picked as it's shared. Create a Ghost is gone | The user |
| A race | The ghost's display is faced every turn, stations too (no station display). Same place on the board, same challenge; a stretch the ghost had left by then: its display of the same turn. Each picks their own stations. A station lost to the ghost gives what any lost station gives (F15). No Reroll | The user; no Reroll: so it stays the same puzzle |
| Old saves | Older ghosts leave the list; a full or Quick run goes on, on the one board; a race goes on without its ghost | The user |

Length (`you_sim`, 24 runs with the user's habits, 2026-12-20): about 17 challenges, 11 for the fastest, 30 for the slowest (Ecosystem); their own runs were 12-22.

**The opening packs (the user, 2026-12-28; before: one whole collection of the station's):** 4 packs of 3: the station's own, one of each of its two colours, one colour again. Tier 1 cards but for 2 tier 2 ones of 10 points: 1 of the station's own (The City's: the Building, for Metropolis' Rent), 1 from any of the packs (`DraftPacks.start_packs`).

### F15. Buying: packs with a price and the Station Shop (the user, 2026-12-25)

| Decision | Choice |
|---|---|
| Packs | Cost elements; 1 of the 3 cards inside is free. As many as the player can pay for; the rest stay on offer till they go on. 2 on offer, 3 from challenge 7 (`DraftPacks.OFFER`) |
| Prices | Set by what the pack is (`DraftPay.pack_price`). Tier I: 1 element of any colour (the one most is left of, the capstone's button set aside). Tier II: 1 of its colour (a station's: its main one). Tier III: 2 of its colour (a station's: 1 of each of its two). Tier IV and galactic: 1 of each colour. Badges: their own 2 |
| Nothing to pay for | When none of the packs drawn can be paid for, a random tier I pack takes one's place (`DraftPacks._payable`). With no elements at all the packs still show (the user, 2026-12-25) |
| After an ordinary challenge | Only packs. Once one was bought and no other can be paid for, the run goes on by itself |
| After a station | Elements, 1 of 3 of its cards free (both only if beaten; lost: 2 elements), then the Station Shop: sell cards (once), the parts shelf, 3 of its badges, packs. Each opens its own screen and comes back (Back, bottom left; it asks first in an opened pack, which is paid for) |
| Parts shelf (the user, 2026-12-28) | 3 random tier 1 items of the station, 1 element of any colour each; from challenge 7 also 3 of its tier 2, for their own element ("New stock!" the first time). Each once a visit, as many as can be paid for; an owned one is upgraded. Never picked by what the player needs |
| Craft (the user, 2026-12-28) | Beside Sell: an item whose parts (2 or more) are all in the deck, for the elements on its card (a tier 1 item, with none: any 1). The parts stay. Any station's items, any tier, as often as can be paid for |
| Upgrade (the user, 2026-12-29) | Its own button and tab beside Sell and Craft: the owned items it has all the parts of, for the same price, silver then gold. Craft lists new items only |
| A station lost | The same shop: losing costs only the free card and 2 elements, so nobody falls behind |

Badges replaced 2026-12-25 (the list: BALANCE.md "Badges"): the old ones are marked `gone` in the data, never offered, kept by a run that has them. Mulch's icons: `s.homes` {card: [stations]}, read by `Mat.card()`. Metal Detector's card comes as a find (`DraftPath.prize()`). Overload is never offered to Ecosystem (it lives off its discards).

Code: `core/draft/draft_shop.gd` (`s.draft.shop`), its screen `ui/screens/mat/mat_shop.gd`; older saves in the middle of a choice: `SaveUpgrade._draft_v16`.

### F16. Gold capstones (the user, 2026-12-25; built 2026-12-26)

| Decision | Choice |
|---|---|
| Goal | **Every item of the capstone's own recipe on the display together** (the user, 2026-12-28; was its station's whole set). `DraftCaps.goal`. Fruit Cake's Sugar and Furnace count as there, by its own ability. No odds are bent toward it |
| Gold | From that display on, for the rest of the run: one ability stronger (texts: `DRAFT_CAPS`' `always_gold` / `button_gold`, one line: `gold`). It counts in that very display |
| x2 | Once a run: the first display with the whole recipe and the button on. Turned gold with the button off, the x2 still waits for the next time the recipe is shown |
| Space Station | Its Supply Drop's card is silver for that challenge only (`s.draft.guests`, read by `Mat.level`) |
| Metropolis | 2 slots; with Corner Lot 3, a second extra column |
| Shown | Nothing on the recipe's own cards (the user, 2026-12-26); the recipe ticked on the capstone's full card; gold: its card, its button and the stronger ability's icon |

State: `s.draft.gold`, `s.draft.doubled` (the challenge each happened in), noted when the score is recorded (`DraftCaps.after`), so the count and the Quarks written down agree.

### F17. Classic: a deck of 20 and the capstones' abilities (the user, 2026-12-26; built the same day)

| Decision | Choice |
|---|---|
| Modes | Classic, Hard and Zen. Missions, and stations' displays, keep the older effects (`CAPSTONE_SIGNATURES`) |
| Deck | 20 cards at most (`DECK_MAX`), the capstone apart. With more, a window before the challenge: the last deck picked already (free places: the most points), cards made since marked "New" |
| Capstone | One in use, picked on the Capstones tab until the challenge's first card or its button. The first one made is in use at once |
| Abilities | Draft & Craft's passive and button; its points and icons count once the button is pressed, once a challenge. Zen has no challenges: always on |
| Price | The same colours, paid with any element of each; the player can swap which. An Unknown Element pays for none |
| Robot | No passive; Overdrive: +1 multiplier for each Reactive card displayed |
| Space Station | Metal: +1 multiplier for every 3 / 2 / 1 Metal cards displayed (no silver cards in Classic) |
| Coral Reef | No "+1 draw": Classic's draws aren't counted |
| Gold | None in Classic |
| Elements given | Rent and Space Station's Reactive: a random element of that colour |

State: `s.capRun` (what `s.draft` holds in Draft & Craft; `DraftCaps.box`), `s.deckPick`.

### F18. Merge Mode, a test (the user, 2026-12-29; built the same day)

Draft & Craft with a recipe's parts merged into its item on the display. Its own card on New Game.

| Decision | Choice |
|---|---|
| Merge | All of an item's parts displayed, 2 at least (its elements don't matter): a 🧩 shows on every open spot (a full display: in its corner). A tap lists the items with their parts and what each changes in the score, best first; a tap on one merges, never by itself |
| What happens | The parts leave the display for this challenge, the item takes their place, the free slots can be played into. It uses no play. The deck doesn't change |
| Which items | Any unlocked one, owned or not; never one already displayed, never a capstone. One with no room for it is grey. The deck's own copy can't be played beside a merged one |
| Points | x3 (`DRAFT_MERGE.x`, a guess to tune); Fruit Cake's button adds its extra. A recipe with its item displayed from the hand: x2 as ever. An item that isn't displayed pays nothing, for the stations' displays too |
| Counts as displayed | For the next merge, combos, Family Recipe, Metropolis' rent, the capstone's gold. Its parts no longer do |
| Undo | On the merged card, until the next play. A full display doesn't end the challenge while something can be merged or undone |
| Silver and gold | None: no card twice, no Upgrade in the shop. Left out: Robot and Space Station (their abilities need silver), Blue Ribbon, Metal Detector, Lucky Star (`DRAFT_MERGE.off`). The capstone itself still turns gold |
| Ghosts | None from this mode; a run shares by its Run Code, with every merge in its log |

State: `s.draft.merges` (`DraftMerge`): there, it's this mode; emptied as a hand is dealt.

### F19. Duel Mode, a test (the user, 2026-12-29; built the same day)

Two players, a display each, a river of 5 shared cards between them. Its own card on New Game; it never touches the run.

| Decision | Choice |
|---|---|
| Players | The player (below) against a robot (above). The player starts |
| Ages (the user, 2026-12-30) | 3, all always played. Age 1's deck is every tier 1 item (28), age 2's tier 2 (33), age 3's tier 3 (31), each shuffled, the whole of it (the user: no trimmed deck). An age ends when neither player can play onto their display; the next clears the displays and what's left of the river and deck |
| River | 5 cards, filled from the age's deck. How many are left shows at the top |
| Taking a card | The player must have every element on it, as many of each (the user, 2026-12-29): on the display, or carried over. They aren't spent. Tier 1 cards have none; merging needs none. A card out of reach is dark, the elements missing on its foot |
| Elements carried over (the user, 2026-12-29) | All a player has at the end of an age go into the next, the only thing that does beside the inventory. Shown as Draft & Craft's element strip under the display (`StationScreen.suit_pill`), wild ones as its colour wheel (the user, 2026-12-29) |
| Break down (Claude's, the user went on with it, 2026-12-29) | Any river card, for a wild element: the whole turn. A wild one stands in for any missing element and is spent. Only while the display has room for a river card, so a full one can't go on gathering |
| A turn | One thing: take 1 card, merge once, craft once, break 1 card down, or finish the capstone. A merge scores as in "F18", with no undo: the turn is over |
| Capstone (the user, 2026-12-30) | Chosen from 3 at the start, the robot gets another; both are seen. With all its parts in the inventory, finishing it is a turn and gives a star; it takes no place on the display, its parts stay. It isn't the only way to win: the big items score too. Coral Reef, Maglev Train, Robot and Ecosystem for now (13 to 17 items behind each; the other four have 22 to 32) |
| Pinned item | One item beside the capstone, pinned with the 📌 on the Items screen, only to be shown its parts; it goes once made |
| Crafting (the user, 2026-12-30) | An item of an earlier age, so a missed card doesn't ruin the duel: tier 1 for any 1 carried element, tier 2 for the one printed on it and any other (`DUEL.craft`). They are spent (of any: what there's most of; a wild one last). Into the inventory only, never the display: having taken it in its own age is better. The whole turn, and not with a full display. From the Items screen, as Hard Mode's My Recipes (the user, 2026-12-30): a Crafting Bench for each missed item with its price, what the goals want first |
| Inventory (the user, 2026-12-29) | Every card a player has taken or made stays in it for the whole duel. Never played from it, but any of it can be a part of a later item. A part on the display leaves it (freeing its place), the rest come from the inventory. Claude's, to confirm: a part is never used up; an item in the inventory can't be made again; merged items of an earlier age score nothing now. On top of the Items screen, folded to its heading, in the rows of Draft & Craft's deck list (`StationScreen.wide_row`), the most points first |
| Display | 8 full slots (1 card, or 2 tier 1), the biggest mat (the user, 2026-12-29; was 4 over 4 for 1 tier 1 card). It never grows |
| Screen (the user, 2026-12-29) | Draft & Craft's UI system and theme: its dark page and mat, and its wooden hub (`HubBar.DUEL`): To-Do List, Items, Pass in the middle (Next, New duel, Close), Break Down, Merge (every merge there is; it glows when the capstone can be finished). Coming back to a duel asks whether to keep playing or start a new one. Both scores and won rounds on the top line |
| Shown | On the river's cards, in the player's turn: a 🧩 on one that makes something new to merge, a colour wheel on one that would spend a wild element; no "+x" points (the user, 2026-12-29) |
| Stars (the user, 2026-12-30; was best of 3) | Ages 1 and 2 give 1, age 3 gives 2, a finished capstone 1 (`DUEL.stars`, `cap_star`). The most stars win; as many each: who won age 3. Claude's, to confirm: the players start in turns; a tie is nobody's age |
| Pass | A player who can do nothing passes by themselves; the button passes any time. Two passes in a row end the age |
| Robot | Finishes its capstone; merges what adds points, an element it doesn't have (`Duel.BASE`) or a part of its capstone (`Duel.GOAL`); else takes the card worth the most to its own display now, with what it could merge then and a share of the recipes it's a part of, or crafts a part worth more; breaks down the card it wants least when one element short of a card worth over twice as much. It doesn't look at the player's |
| Goals on the screen (the user, 2026-12-30) | Classic's To-Do List (`TodoTray`; it replaced a line of icons along the top): the capstone and the pinned item, their parts as a tree. The robot's capstone at the top opens the robot's. Both screens are Classic's own: `RefTree.duel` says whose items they show. A goal's picture on the river's cards it wants. The merge list has what leads to a goal first, then the 3 best for points, the rest behind More |
| Left out | Packs, gifts, Quark Meter, challenges, growing, History, trophies |

State: `Progress.prefs.duel` (`Duel`'s header); each side is a small Merge Mode run, so `Mat` and `DraftMerge` read it as any.

### G. Adventure Mode: station leaders
- Decided: its own mode; no game over; leaders replace the normal challenges.
- A leader's mat holds only its station's items, scaled to the round. Beat its
  score for the station's badge.
- Proposed weaknesses, in two loops. Cards from the stronger station lower the
  leader's score:
  - Ocean floods the Mine; the Mine undermines the City; City lights blind the
    Observatory; the Observatory predicts the Ocean's tides.
  - The Forest shades the Greenhouse; its fresh fruit beats the Bakery; the
    Bakery's ovens overload the Power Plant; the Power Plant's smoke chokes the
    Forest.
- Proposed: the player picks which leader to face; a badge also gives a power for
  the rest of the run (the Catalysts above); 8 badges open a final champion.

### H. Trick Taking mode (the user's notes, 2026-12-24; brainstorm, nothing decided or built)
- **Players:** open. 2 feels like cribbage, 4 like euchre.
- **Deal:** 6 cards each from the whole item card deck; 1 mulligan of any number of them.
- **Play:** one card at a time, in turns, onto one shared center stack. You score the combos your card makes with the
  cards before it, your opponent's or your own, over 2, 3, 4, 5... cards in a row (cribbage's runs and 15s): suit
  flushes, collections, complete items, every combo.
- **Count:** then each player scores their own 6 cards as a small Display Mat.
- **To settle:** the players (proposed: 2, against the computer first); how long a game is and what wins it; whether the
  6 cards are enough to make a collection or a recipe often; how a combo across the stack is shown; new screens.

### Missions and ghosts
- Missions and set pieces are one thing: built, see "Missions" above.
- Ghosts: Draft & Craft's Ghost Race, see "F12" and "F14". Live head-to-head last.

- 2026-12-19 (the user): Flood is now 2 Flood cards in the first hand + 3 shuffled into the deck (`Hand.FLOOD_HAND/FLOOD_DECK`): the wave only, 0 points, no station/suit/recipe, never played (only discarded); run-only names "Flood", "Flood 2"... like Mirror (`Catalog.is_flood`). The old Flood (only shared-part combos) is scrapped. Low Branches halves tier 1 (was tier 3). Keep Off the Grass: a random pair of suits. Cave-In's slots show rock cards.
