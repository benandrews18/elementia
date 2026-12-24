# The simulator plays like the user, 2026-12-24

`tests/sims/you_sim.gd`, 10 runs a capstone (80), today's rules; next to the user's 9 solo runs on this board
(`tools/read_runs.py <output>`). All together: 13 challenges to 50,000 (middle run), the user 12. Its button
presses, elements left and decks are like theirs. By capstone the averages are good to about 1 challenge either way.

| Capstone | Simulator, average (range) | The user | Middle total after 8 | Stations lost now / x1.5 / x2 / x3 |
|---|---|---|---|---|
| Maglev Train | 9.3 (8-10) | - | 43,761 | 0 / 2 / 3 / 5% |
| Fruit Cake | 11.0 (9-14) | 12, 12 | 27,783 | 0 / 2 / 5 / 12% |
| Metropolis | 11.5 (10-15) | 11 | 28,755 | 5 / 8 / 12 / 27% |
| Coral Reef | 12.9 (10-17) | 10 | 15,878 | 0 / 13 / 20 / 43% |
| Ecosystem | 14.1 (11-19) | 14 | 14,108 | 7 / 15 / 30 / 52% |
| Robot | 14.1 (11-18) | 10 | 12,114 | 3 / 17 / 28 / 48% |
| Homestead | 15.9 (10-24) | 10 | 7,308 | 27 / 42 / 45 / 62% |
| Space Station | 16.4 (12-20) | 15, 14 | 7,304 | 15 / 35 / 48 / 72% |

**Plays worse than the user with** Homestead, Robot and Coral Reef (10 challenges each for them): their numbers here are
too low, the stations lost too high.

- **Stations by challenge** (score over the one to beat, middle; lost now / x1.5 / x2): 2-6: 7.1 times, 4 / 11 / 14%;
  7-9: 3.8 times, 8 / 15 / 24%; 10 on: 2.4 times, 10 / 26 / 37%.
- **Buttons, how much more the display scores** (middle; the capstone's own icons and points with it): Fruit Cake
  +107% (Layer Cake x3), Robot +73%, Ecosystem +48%.

**Badges: how much more the same display scores with one** (to challenge 6 / after):

| | |
|---|---|
| Strong | Ripples 71 / 69%, Small School 42 / 28, Telescope 26 / 24, Constellation 41 / 23, Secret Recipe 20 / 18, Sugar Rush 44 / 18, Full Charge 23 / 15, Rush Hour 33 / 13, Power Surge 19 / 13 |
| Middle | Tree Rings 15 / 16, Fresh from the Oven 10 / 17, Synthesis 6 / 15, Fusion 9 / 15, Deep Roots 22 / 11, Second Helping 3 / 12, Blue Ribbon 8 / 11, Baker's Dozen 17 / 9, Cross-Pollination 10 / 9, Food Chain 13 / 8, Chain Reaction 12 / 8, Under Pressure 16 / 7, Bedrock 15 / 7, Building Permit 3 / 8, Grand Opening 8 / 7, Rough Diamond 11 / 5, High-Rise 1 / 7 |
| Weak | Live Wire 4 / 5, Green Thumb 5 / 5, Layers 3 / 4, Spare Battery 2 / 4, Metal Detector 3 / 4, Forest Floor 1 / 3, Treasure Chest 8 / 2, Booster 1 / 2, Savings Bank 0 / 1 |

Not to be trusted: Ice Cream (67 / 28: counted as never melted), Quiet Forest and Shooting Star (0: the simulator's decks
are over 12 cards; its card is picked at the deal). Not measured: badges that draw, discard or pay.

- **Cards** (share of the display's score lost without it, when played): most Light Bulb, Banana, Apple 47%, Clock 46%,
  Chocolate 45%; least Magnet 15%, Fireworks 18%, Bone 20%, Rubber 21%, Fabric, Plant Fiber 22%.

## For the balance talk (nothing changed yet: the user decides)

1. Space Station is the slowest for both. Ecosystem is within reach after today's change: play it first.
2. Station goals: not x2 everywhere. The first ones are far too easy, the last ones much less: x2 to challenge 6, x1.5 at
   7-9, the last ones as they are.
3. The weak badges above: the colour ones (+5 a card) and Layers, Spare Battery, Savings Bank, Booster.
4. Ripples may be too strong; the user took it 1 time of 7.
5. Maglev Train is the fastest: a real run on this board first.
