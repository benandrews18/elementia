# New mechanics: ideas (draft, 2026-11-27)

This draft is the input for queue step 6. godot-grill settles the open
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

- 3 stars: about one turn over the fewest `tests/missions_sim.tscn` finds.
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
- The simulator (`tests/sim.gd`) needs a simple picking policy, so the
  breakpoints can be tuned again with catalysts in play.
- Old saves load with no catalysts and the White Stake.

## Game modes: decisions (godot-grill, 2026-11-28)

| Decision | Choice | Why | Revisit when |
|---|---|---|---|
| When modes appear | New Game opens a pick of mode cards, only after the first normal game is finished | New players learn Classic first | a mode is meant for beginners |
| First mode built | Hard Mode, then Missions | Smallest rule change, easiest to tune with the simulator | |
| Hard Mode uses | Every item breaks after 3 uses as a craft part | 200 simulated runs: 3 uses ~13 re-crafts a run (Water ~3, Furnace/Tree/Tools ~2, Glass/Wire/Sugar 1; mid-tier items like Clay and Steel sit right on the line); 2 uses ~26, close to single-use tedium | play tests say it's too soft or too harsh |
| Broken item | Gone everywhere (Inventory, challenge deck, Display Mat) until crafted again; a re-craft starts at 3/3 | Simple and easy to feel | |
| Capstones and end-game cards | No exception: none is a part in 3 or more recipes, so they never break | The user | a recipe uses one 3+ times |
| Challenge targets | Same as Classic | Tune after simulating Hard runs | the sim shows Hard runs failing checks much more often |
| Showing uses (x/3) | Craft pop-up cards; the Inventory list; the full card view; the Crafting Bench (below each part's icon, the most important). Never in the hand or on the Display Mat | The user | |
| Last use | The card rises to the middle of the screen and breaks into pieces | The user | |
| Progress | Hard runs count for trophies, Collections and History; History shows a Hard badge | The user | |

### Open / deferred
- Other modes to weigh: Stakes, Catalysts, Station events, a weekly seeded Mission, Zen (no turn limit).

## The 2026-12-03 batch: sub-plans (with the user)

### C. Two capstones and Mega Projects
Decided: at most 2 capstones count on the mat, picked any time before a
challenge's first play, in a picker on the mat's Capstones tab (scroll your
capstone cards). Only the picked ones peek out from behind the mat. The right
pair makes a Mega Project, a new card seen only on the mat; players discover the
pairs. Each capstone is in exactly 2. New simulations later.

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
  breakpoint. The stations' scores are near the challenge's DRAFT_TIERS figure
  (Draft._display), nearer what a 2nd breakpoint would be (the user, 2026-12-04).
- Elements after every challenge: only the breakpoint's, 1 to 3 (the top one adds
  an Unknown Element), with the usual Gather button and window.
- Then a pack (the user, 2026-12-03): choose 1 of 3, then 1 of the 3 cards in it, on
  the Display Mat. Its icon is on every card inside: a station's or an element suit's
  (a suit's also has tier 1 cards of the stations with that colour). Cards already in
  the deck can come too: taken again, they turn silver (double points), then gold (triple;
  the user, 2026-12-04). Gold ones are greyed out, and never all 3. Its tier is the breakpoint reached: I has
  only tier 1 cards and tier 2 cards of 10 points or less; II to IV have more and more
  tier 2 and 3 cards (Draft.ODDS).
- The stations are chosen on the mat too; then straight on to the next challenge.
- A station visit starts with a roll: 3 of its elements, before it can be left.
- The 3 stations are Easy, Medium and Hard (Draft.HARD; the user, 2026-12-04): a harder
  display scores more and has better cards.
- A station visit sells the cards of the display just beaten (owned ones as upgrades), more
  of its own up to 3 tier 1 and 3 tier 2 or 3, always its capstone, and 2 packs, one of each of its colours, of higher tiers
  at each visit (Draft.PACK_TIERS; the user, 2026-12-04).
- Cards cost elements only, not parts, paid in the speech-balloon element picker
  (`SuitSpend`). The capstone needs all its parts in the deck.
- Cards can be sold there only (the user, 2026-12-04): tier 1 for nothing, tier 2 for 1
  random element, tier 3 for 1 random element of one of its own colours, picked. A deck keeps 6.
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

### Missions and ghosts
- Missions and set pieces are one thing: built, see "Missions" above.
- Ghosts: a rival mat from your past runs or a share code, no server. Live
  head-to-head last.
