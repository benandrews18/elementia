# Draft & Craft: the balance talk (started 2026-12-24)

The one place for this talk's decisions, open questions and measurements, until each part is built (then its rules go to
`MECHANICS.md`, "F" onward). Nothing here is in the game unless it says **Live**. The user decides; every part is simulated
(`tests/sims/you_sim.gd`, `tools/read_runs.py`) before it goes live. Fixed numbers only, never scaled to the player.
Raw findings: `playtests/2026-12-24_report.md` (real runs), `playtests/2026-12-24_simulations.md` (80 simulated).

## Order of building
1. Buying packs and the Station Shop. 2. Badges. 3. Robot, Ecosystem. 4. Space Station. 5. Galactic station cards. 6. Blueprints. Each: build,
simulate, publish, play.

## Dice marks and station scores: Live 2026-12-24
`DRAFT_TIERS`: the top mark hard but possible (25% of ordinary challenges, was 59%), the first very easy (99%).

## Buying packs
| | |
|---|---|
| Decided (the user, 2026-12-25) | Packs carry the price, the cards in them are free. As many packs and badges at a choice as the elements pay for. Set prices by what the pack or badge is, never "any" elements. 2 packs on offer, 3 from challenge 7 (never 4: choices stay quick). Packs after stations too |
| Agreed sizes | Tier I 1, II 2, III 3, Tier IV and Galactic 4, badges 2 as now |
| Proposed colours | A colour's pack: that colour, 1 to 3 times. A station's pack: I its main colour (the first of `DRAFT_STATION_SUITS`), II one of each of its two (`DRAFT_PACK_SUITS`), III its 3 icons. Tier IV, Galactic: one of each colour |
| Open | Longer turns; bigger decks draw their best cards less often |

### The Station Shop
Decided (the user, 2026-12-25): after a station challenge one screen with 3 badges, 3 cards and packs, as in Balatro: buy as
much as the elements pay for, then go on. Replaces the badge choice, the card choice and the sale, one after another.

Proposed:
- Packs in it: the same number as elsewhere (2, 3 from challenge 7).
- Its cards cost the colour icons on them, as now; a Tier 1 card (no icons) 1 of the station's main colour.
- Selling there too, so a sale can pay for something.
- A pack bought opens over the shop, 1 of its 3 cards is taken, then back.
- A station lost: the shop with packs and selling only; badges and its cards are the prize for winning.

## Space Station
Decided (the user, 2026-12-25): no build-up over the run. The passive starts with the button. The button costs any 3
elements, and the mix decides the passive: each colour's effect at 1, 2 or 3 by how many were paid; mixes add up (20
combinations). Supply Drop is always the same: 1 of 3 Tier 3 cards, this challenge, its own colours.

| Paid | 1 | 2 | 3 |
|---|---|---|---|
| Metal | a Tier 1 card (1-9 points) silver, for good | a Tier 2 card (10-19) | a Tier 3 card (20-29) |
| Earth | Tier 1 cards in the discard pile score half | Tier 1 and 2 | all |
| Organic | Organic cards displayed +1 point for good | all displayed +1 | all displayed +2 |
| Reactive | at the end, 1 Reactive for every 3 Reactive cards displayed | every 2 | every one |

- Decided (2026-12-25): Metal's card is chosen in the hand or on the display, of that tier or lower; one already silver can't be.
  3 of a kind also +1 multiplier for each card of that colour displayed.
- Watch: 3 Reactive with 6 displayed pays 3 and gives 6 back (the user: a deck built for it should pay off). Metal, Organic and Reactive add nothing to the challenge
  they're paid in.
- Dropped: other capstones' abilities; a Core that charges; its colour chosen at the start; Supply Drop recoloured or offering 5.

## Other capstones
- Robot (decided, 2026-12-25): silver and gold more often, as now (3 times); 3 to 4 silver among the 12 starting cards (proposed: 30% each).
- Ecosystem (decided, 2026-12-25): passive: every card in the discard pile adds half its points; +1 discard a challenge.
  Replaces +1 multiplier for each Tier 1 card there. Button as now.
- Maglev Train: as it is, though the fastest (the user). Layer Cake's x3: fine.

## Blueprints
Decided (the user, 2026-12-25): the capstone's recipe is a goal. All its parts in the deck (a sold one doesn't count) turns it
gold, with a stronger passive or button; better still all on the display with the capstone active: a one-time bonus. A To-Do list
ticks them. Parts are marked on cards, not on packs. Never forced on an offer.

**Why parts are rare** (the user's 11 recent runs): 5 ordinary challenges a run, the only ones with packs; of the packs taken 2 are
Galactic, so 2 or 3 hold cards. Cards seen: 18 from stations, 8 from packs, 5 on the board: 25 different ones of 92.

| Every part offered in a run (24 simulated, 3 a capstone: rough) | Now | x2 the offers | x4 |
|---|---|---|---|
| Robot | 3% | 22% | 65% |
| Coral Reef | 6% | 26% | 60% |
| Fruit Cake | 1% | 13% | 53% |
| Ecosystem | 0% | 8% | 39% |
| Space Station | 0% | 8% | 36% |
| Metropolis | 0% | 5% | 27% |
| Maglev Train | 0% | 4% | 22% |
| Homestead | 0% | 3% | 22% |

Proposed: buying packs first, then measure again; then, if still rare, parts twice as likely in packs.

| Gold capstone (decided 2026-12-25) | Now | Gold |
|---|---|---|
| Coral Reef | +1 multiplier a card made with Water | +2 |
| Robot | Overdrive +1 silver, +2 gold | +2, +4 |
| Homestead | every displayed card +1 for good | +2 |
| Maglev Train | Express draws 3 Tier 1 cards | 5 |
| Ecosystem | discarded cards score half | all their points |
| Fruit Cake | Layer Cake x3 | x4 |
| Metropolis | Expansion +1 slot | +2 |
| Space Station | Supply Drop's card | comes silver |

One-time bonus (decided 2026-12-25): the first display with all the parts and the capstone active scores x2.

## Badges
Strong ones (Ripples, Small School) wait till the end (the user).

| Out | In | Effect | |
|---|---|---|---|
| Green Thumb | Full Bloom | +4 multiplier for each set of the 4 colours' icons displayed | decided |
| Forest Floor | Tall Tree | the biggest card scores x3 | decided |
| Metal Detector | (same name) | each station beaten turns 1 card silver | decided |
| Live Wire | Overload | +5 multiplier, no discards | decided |
| Spare Battery | Jump Start | the capstone's button is free | decided; proposed: never offered with Space Station (paying is its choice) |
| Layers | Family Recipe | +2 multiplier for each complete recipe | decided |
| Savings Bank | City Hall | +1 multiplier for each badge held | decided |
| Treasure Chest | an Ocean badge for living things (animals, fruits, plants, trees); name proposed: Tide Pool | +1 multiplier for every 2 displayed | decided; Sunken Treasure dropped (now Ecosystem's passive) |
| Food Chain | Mulch (Old Growth Forest) | discarded cards gain the Forest icon for good | decided |

Living things (proposed list, 16): Seaweed, Tree, Apple, Banana, Sunflower, Grain, Yeast, Plant Fiber, Egg, DNA, Life, Salmon,
Orca, Chicken, Cow, Deer; Dinosaur the 17th.

## Galactic station cards
Decided (the user, 2026-12-25): as the planets that change colours, but the station's icon is added, none lost, to up to 2 chosen cards.

## Also measured
- Elements: about 5 a turn earned, 2 to 4 spent; 5 held at challenges 1-3, 8 at 4-6, 11 at 7-9, 18 at 10-13.
- A pack's tier comes from the stage of the run (I, II from challenge 4, III from 7), not from the dice mark reached.
- Real displays almost never hold all 4 colours (Full Bloom needs a deck built for it).
