# Draft & Craft: the balance talk (started 2026-12-24)

The one place for this talk's decisions, open questions and measurements, until each part is built (then its rules go to
`MECHANICS.md`, "F" onward). Nothing here is in the game unless it says **Live**. The user decides; every part is simulated
(`tests/sims/you_sim.gd`, `tools/read_runs.py`) before it goes live. Fixed numbers only, never scaled to the player.
Raw findings: `playtests/2026-12-24_report.md` (real runs), `playtests/2026-12-24_simulations.md` (80 simulated).

## The building plan (the user's go: 2026-12-25)
Every step: build, a test for each rule, simulate all 8 capstones (challenges to 50,000, stations lost, elements left; before
and after), the checks, publish, the user plays, compact. Older saves must load in the middle of any choice.

- [x] **1. Buying, the rules** (done 2026-12-25; rules in MECHANICS.md "F15"). `core/draft/`: a phase "shop"; pack prices (`DraftPay.price`, set by
  kind and tier); cards from packs and the beaten station's card free (`choose_card` charges their icons today); a pack taken
  leaves the others on offer; 2 packs, 3 from challenge 7 (`DraftPacks.OFFER`); a station lost: the same shop, without the
  4 elements and the free card. What comes back to the shop: a galactic pack's badge (Comet), Carbon Copy's second choice,
  a reroll, Star Chart. `you_sim` buys while it can pay; the prices tuned here.
- [x] **2. The Station Shop, the screen** (done 2026-12-25, published with step 1): `ui/screens/mat/mat_shop.gd`; also buying more than one pack after an ordinary challenge, their prices on them. Simulated with tier III at 2 (24 runs, `--spend all`): 13.3 challenges (14.2 with 3, within chance), 20 packs a run (was 16), deck 21 (was 18), elements left 5, never an offer out of reach. Maglev Train the quickest again (8), Homestead the slowest (16). For the user to try: longer turns?
- [x] **3. Badges** (done 2026-12-25): the 9 replacements; a held badge that's gone stays till its run ends (`gone` in the data). Overload is never offered to Ecosystem. Art still to make: `assets/badges/prompts.md`.
- [x] **4. Robot** (33% silver for every card of the run: offered, the starting packs', the board's) and **Ecosystem** (discards at half) (done 2026-12-25; numbers below).
- [x] **5. Space Station** (done 2026-12-26; numbers in "Space Station simulated"): paying any 3 elements (a picker by the button that shows what the mix will do), the 4 effects,
  3 of a kind.
- [x] **6. Galactic station cards** (done 2026-12-26): one for each station.
- [x] **7. Gold capstones** (done 2026-12-26; rules in MECHANICS.md "F16"): the set marked on cards, ticked on the capstone's full card, the gold abilities, the x2 display. No odds touched.
  How often runs finish the set with steps 1-6 in was not measured again: the simulator never aims for a set. Read it off the user's next runs in step 8.
- [x] **8. The last pass** (done 2026-12-26; "Step 8" below): all 8 capstones against each other, Ripples and Small School, the marks; a review of the code.

## Dice marks and station scores: Live 2026-12-24
`DRAFT_TIERS`: the top mark hard but possible (25% of ordinary challenges, was 59%), the first very easy (99%).

## Buying packs
| | |
|---|---|
| Decided (the user, 2026-12-25) | Packs carry the price, the cards in them are free. As many packs and badges at a choice as the elements pay for. Set prices by what the pack or badge is, never "any" elements. 2 packs on offer, 3 from challenge 7 (never 4: choices stay quick). Packs after stations too |
| Prices (the user, 2026-12-25, after step 1's simulation) | Tier I: 1 element of any colour. Tier II: 1 of the pack's colour. Tier III: 2. Tier IV and Galactic 4, badges 2 as now |
| Colours | A station's pack: II its main colour (the first of `DRAFT_STATION_SUITS`), III one of each of its two (`DRAFT_PACK_SUITS`). Tier IV, Galactic: one of each |
| Never out of reach | No pack on offer payable: a random tier I pack takes one's place. With 0 elements the packs still show |
| Open | Longer turns; bigger decks draw their best cards less often |

### The Station Shop
Decided (the user, 2026-12-25). After a station: the elements, then 1 of 3 of its cards, free (both only if it was beaten), then
the shop, on one screen, as in Balatro: buy as much as the elements pay for, then go on.

| Section | Holds | A tap opens (the screens there are now) |
|---|---|---|
| Top | Sell cards | the sale: the deck to pick from; one sale a shop, as now |
| Middle | 3 badges with their prices | the badge choice, with the held ones to replace |
| Bottom | 2 packs, 3 from challenge 7, with their prices | the pack opens into the card choice: the deck on top, its 3 cards below |

Each goes smoothly back to the shop, bought or not. What's bought is gone from it; what can't be paid is dimmed. The
elements held stay in sight. One green button goes on to the map. A lost station has the same shop: losing costs only the elements and the
free card, so nobody falls behind for the next 3 challenges.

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
- Built (2026-12-25), small rules settled on the way: "?" pays for a colour you're out of, you choose which; its icons are the 3
  elements paid; the Supply Drop comes first, then Metal's card; the button works even with no card to drop or to turn silver; a
  visiting Reactive card counts for Reactive, but doesn't grow. Texts: `DRAFT_CORE` in the data.
- Dropped: other capstones' abilities; a Core that charges; its colour chosen at the start; Supply Drop recoloured or offering 5.

## Other capstones
- Robot (decided, 2026-12-25): every card offered in the run is silver 33% of the time, the starting packs too (about 4 of 12). Gold as
  now (3 times as often). Today it's 9% silver at the start, 30% at the end.
- Ecosystem (decided, 2026-12-25): passive: every card in the discard pile adds half its points; +1 discard a challenge.
  Replaces +1 multiplier for each Tier 1 card there. Button as now.
- Maglev Train: as it is, though the fastest (the user). Layer Cake's x3: fine.

## Blueprints
**Changed (the user, 2026-12-25): the goal is the "<Station> Complete" collection of the capstone's station, not the capstone's
recipe.** It feels the same, already works, and needs no nudge. No odds are ever bent toward it: it should happen by itself.
Below, read "parts" as that collection's cards. Decided (the user, 2026-12-25): the capstone turns gold, for the
rest of the run, when its own station's set is displayed together; no other station's counts.

| The set (7 cards, Greenhouse 8; all fit a display) | Every card offered in the run | Displayed together |
|---|---|---|
| The user's 11 runs, own station's | 6 | 2 (Metropolis 3 times, Coral Reef once) |
| Simulated, own station's (104 runs; it doesn't aim for sets) | about 1 in 4 | hardly ever |
| Simulated, any station's | about half | |
| The recipe, for comparison | 0-8% | |

First version, for the recipe (2026-12-25): the capstone's recipe is a goal. All its parts in the deck (a sold one doesn't count) turns it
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

Dropped: parts twice as likely in packs (the user: never steer the choices).

| Gold capstone (decided 2026-12-25) | Now | Gold |
|---|---|---|
| Coral Reef | +1 multiplier a card made with Water (and +1 draw each challenge, 2026-12-25: not simulated) | +2 multiplier |
| Robot | Overdrive +1 silver, +2 gold | +2, +4 |
| Homestead | every displayed card +1 for good | +2 |
| Maglev Train | Express draws 3 Tier 1 cards | 5 |
| Ecosystem | discarded cards score half | all their points |
| Fruit Cake | Layer Cake x3 | x4 |
| Metropolis | Expansion +1 slot | +2 |
| Space Station | Supply Drop's card | comes silver |

One-time bonus (decided 2026-12-25): the first display with all the parts and the capstone active scores x2.

## Badges
Strong ones (Ripples, Small School) waited till step 8, which changed Ripples, Tall Tree and Botanical Beach.

| Out | In | Effect | |
|---|---|---|---|
| Green Thumb | Full Bloom | +4 multiplier for each set of the 4 colours' icons displayed | decided |
| Forest Floor | Tall Tree | the biggest card scores x3 | decided |
| Metal Detector | (same name) | each station beaten turns 1 card silver | decided |
| Live Wire | Overload | +5 multiplier, no discards | decided |
| Spare Battery | Recharge | using the capstone's button gives back 1 of the elements paid | decided 2026-12-25; Jump Start (a free button) dropped: too strong |
| Layers | Family Recipe | +2 multiplier for each complete recipe | decided |
| Savings Bank | City Hall | +1 multiplier for each badge held | decided |
| Treasure Chest | Botanical Beach | living things displayed score +5 points | decided; Sunken Treasure dropped |
| Food Chain | Mulch (Old Growth Forest) | discarded cards gain the Forest icon for good | decided |

Living things (`LIVING` in the data): Seaweed, Tree, Apple, Banana, Sunflower, Grain, Yeast, Plant Fiber, Egg, DNA, Life, Salmon,
Orca, Chicken, Cow, Deer, Dinosaur.

**Simulated (2026-12-25, 32 runs, `--spend all`):** 13.7 challenges to 50,000 (13.3 before: within chance), all finished. What each adds to a
display, early / late: Tall Tree 71 / 60%, Overload 59 / 33%, City Hall 31 / 24%, Family Recipe 25 / 15%, Full Bloom 3 / 13%, Botanical Beach
10 / 6%. For comparison Ripples 81 / 84%, Small School 38 / 29%. Not measurable this way: Recharge, Mulch, Metal Detector.
For step 8: Tall Tree may be too strong, Botanical Beach weak (the simulated player doesn't collect living things for it).

## Galactic station cards
Decided (the user, 2026-12-25): as the planets that change colours, but the station's icon is added, none lost, to up to 2 chosen cards.
Built: Splashdown (Ocean), Electrify (Power Plant), Terraform (Greenhouse), Excavate (Deep Mine), Overgrow (Forest), Caramelize (Bakery),
Urbanize (City), Stargaze (Observatory). Only cards without that icon can be picked. As likely as any other effect, so about 3 in 10 of
the effects on offer are now station cards. Not simulated (about 4 galactic packs a run; the simulator takes the first cards it can): look in step 8.

## Step 1 simulated (2026-12-25)
64 runs before (`marks`) and 64 after, 8 a capstone, the button's price kept back when buying packs.

| | Before | After |
|---|---|---|
| Challenges to 50,000 | 12.8 | 13.3 |
| Stations lost | 10% | 13% (Robot 31, Metropolis 21, Space Station 19, Homestead 17) |
| Elements left at the end | 18 | 7 |
| Different cards seen a run (before: 24 runs) | 39 | 47 |
| Every capstone part offered | 0-6% of runs | 0-8% |

- About 9 packs, 14 cards and 8 badges taken a run. Prices as agreed: no change needed for the length.
- **No pack can be paid for** at about 1 offer in 5, most at challenge 4 (45% of runs), the first tier II prices.
  Settled: the prices above and the tier I pack; see "New prices simulated".
- Spending on packs without keeping the button's price (16 runs): 13.8 challenges, no better; Ecosystem and Homestead much slower (2 runs each).
- Blueprints: more packs alone don't finish the recipes.

## New prices simulated (2026-12-25)
40 runs, the same seeds as 40 of step 1's.

| | Step 1's prices | New prices |
|---|---|---|
| No pack payable | 2.8 offers a run | 0.1 |
| Packs bought a run | 9 | 16 |
| Deck at the end | 16.5 | 18.4 cards |
| Elements left | 6 | 7 |
| Challenges to 50,000 | 13.7 | 14.2 (chance could explain it) |

Watch: more than one pack a challenge makes turns longer. To play before tuning.

## Robot and Ecosystem simulated (2026-12-26)
12 runs each before and after, the same seeds.

| | Robot before | Robot after | Ecosystem before | Ecosystem after |
|---|---|---|---|---|
| Challenges to 50,000 | 17.2 | 13.5 | 13.8 | 14.0 |
| Quarks after 8 challenges (middle run) | 4,700 | 11,400 | 16,500 | 9,200 |
| Stations lost | 43% | 14% | 8% | 12% |

- Robot was the slowest; now it's with the others. Ecosystem: the same length, a slower start (12 runs: could be chance). Look again in step 8.
- The simulator left out what is paid after the count (Metropolis' rent, Homestead's growth) until 2026-12-26: both are better than
  every number above says.

## Space Station simulated (2026-12-26)
24 runs before and after, the same seeds.

| | Before | After |
|---|---|---|
| Challenges to 50,000 | 15.9 | 15.6 |
| Quarks after 8 challenges (middle run) | 7,600 | 10,300 |
| Stations lost | 24% | 19% |
| Button used, share of challenges | 42% | 74% |

- Stronger in the middle of a run, hardly shorter: still slower than the others (13 to 14). The simulator pays 3 of one colour whenever
  it can and never weighs a mix, nor what Metal, Organic and Reactive bring later: a player should do better. To settle in step 8, after playing it.
- With 3 of one colour paid, its 3 icons count for that colour's combo too.
- Found here: growth was scored in the challenge it came from (Homestead too, since 2026-12-20). Fixed: it counts from the next one.

## Step 8, the last pass (2026-12-26)
96 runs (12 a capstone), `--spend all`; "aiming" is 48 runs with `--aim` (6 a capstone: the set's cards and its station first, nothing of it sold).

| Capstone | Challenges to 50,000 | Stations lost | Aiming: whole set in the deck | Aiming: turned gold |
|---|---|---|---|---|
| Maglev Train | 8.7 | 4% | 17% | 17% |
| Coral Reef | 11.0 | 7% | 100% | 17% |
| Fruit Cake | 11.1 | 1% | 33% | 0% |
| Metropolis | 11.2 | 4% | 83% | 50% |
| Robot | 13.8 | 14% | 67% | 17% |
| Ecosystem | 14.2 | 8% | 0% | 0% |
| Homestead | 14.6 | 19% | 17% | 0% |
| Space Station | 18.8 | 30% | 50% | 0% |

- One run differs a lot from the next (7 to 34 challenges): 3 runs a capstone say nothing (Metropolis: 19 in 3 runs, 11.2 in 12).
- Marks reached at ordinary challenges: 96 / 80 / 65 / 23%. The top one about 1 in 4, as meant.
- Gold: 1 in 100 runs without aiming. Aiming: the whole set in 46%, at most one card short in 83%, displayed together in 12% (at least:
  the simulator waits to hold the whole set at once, a player can play it in parts); the x2 in 2%.
- Space Station with a better simulated player (the drop that fits best, mixes of 2 and 1 weighed), 12 runs each: 16.2. +1 multiplier
  already at 2 of a colour: 16.8, no help. The Supply Drop's card always silver: 14.6, 19% lost (for 30). Errors about 1.4: likely, not sure.

| Badge: what it adds, early / late | Now | Tried |
|---|---|---|
| Ripples | x2: 77 / 77% | x1.5: 39 / 40; +8 points a card instead: 57 / 32; +5: 36 / 20 |
| Tall Tree | x3: 67 / 56% | x2: 36 / 28 |
| Overload | +5: 66 / 35% (the lost discards not counted) | +4: 59 / 20; +3: 45 / 15 |
| Small School | 45 / 33% | next to Constellation (47 / 34) and City Hall (35 / 29) |
| Botanical Beach | +5: 10 / 6% | +8: 16 / 10; +10: 19 / 12 |

**Decided (the user, 2026-12-26), built:** Ripples +8 points a card of the first play, Tall Tree x2, Botanical Beach +8. **Not changed:** Space
Station ("always silver seems a bit extreme", the drop already helps a lot early; it doesn't feel as weak as simulated), Overload, Small School,
the marks, the other capstones. The gold rule: once the user has played it.

**The user's Space Station run (F8BZ7F, `playtests/2026-12-26_space_station.txt`):** 13 challenges, 1 of 6 stations lost (273 for 276). The button in 10 of
13 challenges (simulated: about half), Metal in 6 of the 10 (1 silver card at the start, 11 at the end), 3 of one colour in 5. The last 4 challenges
scored 7,700 to 15,200. 15 Reactive left at the end. The simulated player now saves for that button and likes Metal.
**Played that way (12 runs): 12.9 challenges, 7% of stations lost, the button in 94% of challenges** (16.2, 30% and 54% before; Ripples, Tall Tree and
Botanical Beach changed in between too). Space Station is level with the others: it was the simulated player that was weak. Done, nothing to fix.

## Also measured
- Elements: about 5 a turn earned, 2 to 4 spent; 5 held at challenges 1-3, 8 at 4-6, 11 at 7-9, 18 at 10-13.
- A pack's tier comes from the stage of the run (I, II from challenge 4, III from 7), not from the dice mark reached.
- Real displays almost never hold all 4 colours (Full Bloom needs a deck built for it).
- **Points beat small multipliers.** Displays in the user's runs multiply by about 30 to 70, so +1 multiplier is only 2 or 3%. On
  80 real displays with a living thing: +5 points each adds about 20 to 30% (Homestead 35% or more, Metropolis 3%), +1
  multiplier for every 2 only 2 to 4%. Rough: growth and badges aren't in the points. Watch City Hall, Family Recipe and Full Bloom.
