# Badge art: prompts for an image generator

Draft & Craft's station badges (MECHANICS.md). Every badge is made of two parts,
so all 48 come out matching:

1. **The frame**: one per station (8 images). A hexagon (a benzene ring, which
   suits a chemistry game) in the station's colours, with the station's own
   picture in a small round seal at the top. The centre is left empty.
2. **The centre icon**: one per badge (48 images), on a transparent
   background. The game lays it in the frame's centre, the way item emoji are
   laid on cards.

Generating the two parts apart keeps every frame identical and lets the
icons stay as simple as the game's Noto emoji. If a tool can only make whole
badges, join the frame prompt and the icon prompt into one.

## Shared style (add to every prompt)

> Flat vector game icon, bold clean shapes, thick smooth outlines, soft
> single-direction shading, friendly and bright for a children's game, in the
> style of Google Noto emoji. Centred, square 1024×1024, transparent
> background, no text, no letters, no numbers.

## The frame

> A hexagonal badge frame standing on a point, like a merit badge. A thick
> outer rim in {RIM}, a wide inner band in {MAIN} with a thin white inner
> line, and a flat empty centre in {SOFT} taking up the middle 60%. At the
> top point, a small round seal overlapping the rim, {MAIN} with a white
> edge, holding a tiny {EMBLEM}. A soft highlight on the upper left of the
> rim. The centre must stay completely empty.

| Station | {EMBLEM} | {RIM} | {MAIN} | {SOFT} |
|---|---|---|---|---|
| The Ocean | ocean wave 🌊 | #236863 | #3aa9a0 | #e1f2f0 |
| The Power Plant | lightning bolt ⚡ | #55398a | #8a5ce0 | #ece3f9 |
| Greenhouse | sunflower 🌻 | #236a43 | #3aab6d | #e2f1e7 |
| Deep Mine | gem 💎 | #8c6826 | #e2a83e | #f8ecd7 |
| Old Growth Forest | evergreen tree 🌲 | #8c5023 | #e2823a | #f8e4d5 |
| The Bakery | loaf of bread 🍞 | #566f26 | #8cb43e | #eef4dc |
| The City | building crane 🏗️ | #8c3424 | #e2543b | #f8e6e1 |
| The Observatory | telescope 🔭 | #2f4c96 | #4d7cf2 | #e3ebfb |

## The centre icons

One object or small scene each, filling about 70% of the square. Use the
station's {MAIN} colour as the icon's main accent, with white and one or two
neutral colours, so it reads on the frame's {SOFT} centre.

### 🌊 The Ocean (accent #3aa9a0)
- **High Tide:** a tall curling wave lifting a fan of three playing cards on its crest.
- **Low Tide:** a gentle wave pulling back from a sandy shore, leaving two small cards on the wet sand.
- **Treasure Chest:** an open wooden treasure chest spilling gold coins and pearls.
- **Message in a Bottle:** a corked glass bottle with a rolled paper scroll inside, bobbing on a small wave.
- **Ripples:** three concentric ripple rings on water around a single falling droplet.
- **Small School:** two small fish swimming side by side in the same direction.

### ⚡ The Power Plant (accent #8a5ce0)
- **Chain Reaction:** three linked chain loops, each with a lightning bolt, the last one glowing brightest.
- **Power Surge:** a power meter needle swinging into the top of the dial, sparks flying off it.
- **Spare Battery:** a single fully charged battery with a plus sign and a small glow.
- **Live Wire:** a coiled copper wire ending in a crackling spark.
- **Full Charge:** a battery icon with four full bars and a lightning bolt over it.
- **Booster:** a round booster button with an upward arrow and a burst of energy around it.

### 🌻 Greenhouse (accent #3aab6d)
- **Sprout:** a tiny two-leaf sprout pushing out of a mound of soil, with a small sun behind it.
- **Fertilizer:** a watering can pouring sparkling droplets onto a growing seedling.
- **Seed Tray:** a seed tray with four round compartments, a seed in each.
- **Prize Crop:** a giant shiny pumpkin wearing a blue first-prize rosette.
- **Green Thumb:** a cartoon thumbs-up hand in green garden gloves holding a small leaf.
- **Cross-Pollination:** a bee flying between two different flowers along a dotted path.

### 💎 Deep Mine (accent #e2a83e)
- **Bedrock:** a cross-section of layered rock strata with a solid base layer.
- **Rough Diamond:** an uncut rough gemstone half embedded in grey rock, one facet sparkling.
- **Under Pressure:** a heavy stone block pressing down on a lump of coal that is turning into a crystal.
- **Dig Deeper:** a pickaxe and a shovel crossed over a hole leading down into the ground.
- **Metal Detector:** a metal detector sweeping over the ground, a small coin glowing under it.
- **Ore Cart:** a mine cart on a short rail track, heaped with shiny ore nuggets.

### 🌲 Old Growth Forest (accent #e2823a)
- **Deep Roots:** a small tree with a large, spreading root system visible below the ground line.
- **Quiet Forest:** three pine trees under a crescent moon, with a single owl on a branch.
- **Food Chain:** a leaf, a caterpillar and a bird in a small circle joined by arrows.
- **Tree Rings:** a cut tree stump seen from above showing clear growth rings.
- **Hibernation:** a sleeping bear curled up in a cosy den, with a small "z" shape made of leaves (no letters).
- **Forest Floor:** a patch of forest floor with a mushroom, fallen leaves and a pine cone.

### 🍞 The Bakery (accent #8cb43e)
- **Baker's Dozen:** a bakery box overflowing with round bread rolls, one extra roll on top.
- **Secret Recipe:** an old recipe book tied shut with a ribbon and a padlock-shaped wax seal.
- **Fresh from the Oven:** a steaming loaf of bread on a wooden paddle sliding out of an oven door.
- **Layers:** a slice of four-layer cake, each layer a different colour.
- **Sugar Rush:** a wrapped candy with speed lines behind it.
- **Second Helping:** a pie with one slice being lifted out on a server.

### 🏗️ The City (accent #e2543b)
- **Corner Lot:** a small square plot of land on a street corner with a "sold" flag (flag left blank).
- **Rush Hour:** a busy crossroad with tiny cars packed in every lane.
- **Grand Opening:** a red ribbon being cut by a pair of giant scissors in front of a door.
- **High-Rise:** a tall skyscraper reaching above a small cloud.
- **Savings Bank:** a piggy bank with a coin dropping into its slot.
- **Building Permit:** a rolled blueprint with a big green check-mark stamp.

### 🔭 The Observatory (accent #4d7cf2)
- **Telescope:** a brass telescope on a tripod pointed at three stars.
- **Star Chart:** an unrolled star map with stars joined into a constellation.
- **Wishing Star:** a bright five-pointed star with a curved sparkle trail.
- **Shooting Star:** a fast shooting star streaking across a dark blue sky.
- **Constellation:** three groups of stars joined by thin lines, on a deep blue circle.
- **Wormhole:** a swirling purple-and-blue spiral portal with small stars pulled into it.

## New badges (2026-12-25): art still to make
Until then the game shows a Noto emoji in their frames (Recharge: Spare Battery's picture). Same shared style as above.
- **Botanical Beach** (Ocean, accent #3aa9a0): a palm tree and a pink seashell on a small sandy island, a starfish beside them.
- **Overload** (Power Plant, #8a5ce0): a battery cracking open with lightning bolts bursting out of it.
- **Recharge** (Power Plant, #8a5ce0): a battery with a circular arrow curling around it.
- **Full Bloom** (Greenhouse, #3aab6d): a bunch of four flowers, one green, one red, one yellow, one blue.
- **Tall Tree** (Old Growth Forest, #e2823a): one giant redwood tree towering over three tiny trees.
- **Mulch** (Old Growth Forest, #e2823a): a heap of brown leaves and wood chips with a small green sprout in it.
- **Family Recipe** (The Bakery, #8cb43e): a mixing bowl with a wooden spoon and an open recipe book behind it, with a heart on its page.
- **City Hall** (The City, #e2543b): a town hall with columns and a clock tower, a flag on top.
