# Editing Elementia in Godot

How to change how the game looks in the Godot editor, without code.

## Before you start

1. Commit or tell Claude about any earlier edits (`git status` should be
   clean). Claude checks `git status` at the start of every session, so the
   two of you never overwrite each other.
2. Open the editor:
   ```
   "C:/Users/benan/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64.exe" --path "C:/Users/benan/Documents/Elementia-v2/godot" -e
   ```

**Keys:**
- **F5** plays the whole game.
- **F6** plays only the scene you have open.
- **F8** stops.
- **Ctrl+S** saves; **Ctrl+Z** undoes.
- **W** is the move tool; **Q** goes back to selecting.

## Which file is which

In the FileSystem dock the folders are coloured: **orange** screens, **purple**
windows, **yellow** the items and rules' numbers, **green** the rules' code.

**The whole game** is `ui/app.tscn`: the bottom bar, Professor Mouse and the
layers, with the parts of the game's flow (`RunFlow`, `CheckFlow`, ...) as nodes.
Screens and windows are added to it while you play.

**Screens** (`ui/screens/`):

| What you see | Scene |
|---|---|
| The title screen | `welcome.tscn` |
| The map, and where each station sits | `map.tscn` |
| A station: the art, header, labels and shop heading | `station.tscn` |
| The Display Mat and the Inventory (its parts' scripts: `mat/`) | `display_mat.tscn` |
| The Items button's list | `items_screen.tscn` |
| Draft & Craft's first choices | `draft.tscn` |
| Draft & Craft's board: the map, the total's plaque, the track's colours (its script lays the track out) | `draft_board.tscn` |

**Always on screen** (`ui/components/`):

| What you see | Scene |
|---|---|
| The bottom bar: its buttons, the Home circle's faces | `hub_bar.tscn` |
| The Quark bar along the top | `quark_top_bar.tscn` |

**Windows** (`ui/windows/`), by where you meet them:

| Folder | What you see | Scene |
|---|---|---|
| `menu` | Title screen | `ui/screens/welcome.tscn` |
| | Choose a Mode | `mode_pick.tscn` |
| | Missions | `missions_window.tscn` |
| | The elements; the tutorial's first window | `tut_elements.tscn`, `tut_intro.tscn` |
| | Settings, its Game Rules and Tutorial Messages | `settings_window.tscn`, `game_rules.tscn`, `tutorial_messages.tscn` |
| | Trophies, and one tapped | `trophies_window.tscn`, `trophy_detail.tscn` |
| | History | `history_window.tscn` |
| | Run Complete / Game Over | `end_game.tscn` |
| | Developer tools | `dev_tools.tscn`, `dev_panel.tscn` |
| `station` | Choose a capstone | `capstone_choice.tscn` |
| | The roll | `roll_popup.tscn` |
| | Convert, and its element picker | `convert_tray.tscn`, `element_picker.tscn` |
| | An element's card | `element_card.tscn` |
| | Suit-cost balloon | `suit_spend.tscn` |
| | "?": what it is, picking one | `unknown_tip.tscn`, `unknown_pick.tscn` |
| | The turn clock | `clock_info.tscn` |
| `market` | The Market, crafting from it | `market_tray.tscn`, `market_craft.tscn` |
| | Clue gifts | `clue_open.tscn` |
| `mat` | The challenge, its tip and its practice test | `order_info.tscn`, `order_tip.tscn`, `challenge_test.tscn` |
| | The Display Mat's rules | `mat_rules.tscn` |
| | After a challenge | `lock_in_reward.tscn` |
| | A Market square's reward | `row_reward.tscn` |
| | A combo tapped | `combo_info.tscn` |
| | Collections, and one found | `collections_window.tscn`, `collection_found.tscn` |
| | Saved layouts | `layouts_window.tscn` |
| | Picking a card from the deck | `card_pick.tscn` |
| `todo` | The To-Do List, its pins and tip | `todo_tray.tscn`, `pins_tray.tscn`, `pin_tip.tscn` |
| `shared` | "Are you sure?" | `confirm.tscn` |
| | An item's big card | `card_pop.tscn` |
| | Professor Mouse | `mouse_tip.tscn` |

**Tutorials** (`ui/tutorial/`): `quick_rules.tscn` (each step is in the Inspector),
`tutorial.tscn` (the guided one), `hints.tscn` (the light bulbs).

**Pieces.** An edit to one of these changes every copy in the game:

| Piece | Scene |
|---|---|
| Every item card | `ui/components/item_card.tscn` |
| A challenge's cards (hand and display) | `ui/components/band_card.gd` (drawn by code: its measures are the constants on top) |
| Every Draft & Craft badge (its frame, and where its picture sits) | `ui/components/badge_view.tscn` |
| The Crafting Bench's row | `ui/components/shop_row.tscn` |
| An element chip | `ui/pieces/element_chip.tscn` |
| A map station (its disc and ring colours on the top node) | `ui/pieces/map_node.tscn` |
| Every window's frame and title banner | `ui/pieces/parchment_window.tscn` |
| Green button | `ui/pieces/pill_button.tscn` |
| Tan button | `ui/pieces/parch_button.tscn` |
| A trophy (Trophies, Run Complete) | `ui/pieces/trophy_tile.tscn` |
| A row in the Items list | `ui/pieces/ref_row.tscn` |
| A switch or button row in Settings | `ui/pieces/setting_row.tscn`, `plain_row.tscn` |
| A run in History | `ui/pieces/hist_entry.tscn`, `hist_turn.tscn` |
| A pin, and the tracked item's pill | `ui/pieces/pin_chip.tscn`, `tracked_pill.tscn` |
| A collection, a saved layout, a clue | `ui/pieces/collection_row.tscn`, `layout_row.tscn`, `clue_card.tscn` |
| How buttons press, bounce and fly | `ui/theme/juice.tscn` |

**Colours and fonts:**
- **A colour in one place:** select the node and change it in the Inspector (a label's Theme Overrides, a panel's style).
- **The dim behind every window**, and the lighter one behind the trays: `ui/pieces/dim.tscn` and `ui/pieces/scrim.tscn`. One edit changes them all.
- **A colour everywhere at once** (every scene and the code), e.g. the gold:
  ```
  python godot/tools/recolour.py "#e2b25a" "#f0c060" --dry-run
  ```
  This lists every file that uses it. Run it again without `--dry-run` to change them. Each copy keeps its own transparency. Re-open scenes in the editor afterwards.
- **A kind of text everywhere at once:** `ui/theme/theme.tres`. Open it and pick a style: `ParchText` (text on parchment), `ParchValue` (big numbers), `ParchNote` (small notes), `WindowTitle`, ... A label's style is its Theme → Type Variation in the Inspector. Some labels set their own font instead; change those on the label.
- **A box several screens share:** `ui/theme/styles/` (`tile` the mat's blue buttons, `ring_selected` the green ring, `pin_on`, `row_dark`, ...). Round gold and green buttons: `GoldButton` and `ReadyButton` in `ui/theme/theme.tres`. A box only one scene uses is in that scene.
- **The Display Mat:** its buttons are in `ui/screens/display_mat.tscn`, under `Body`; the game places them and hides those not in use, so change their look, not their place. The cards, empty slots and combo chips you see there are a sample: edit `ui/components/item_card.tscn`, `ui/screens/mat/empty_slot.tscn` and `ui/screens/mat/combo_chip.tscn`. A chip's circle colour and a card's picture come from the game.
- `ui/theme/tokens.tres`: the base colours the code draws with (rings, ticks, chips). They apply when the game starts, so press F5. To change one of them in the scenes too, use `recolour.py`.
- **Fonts:** `ui/theme/fonts/` has the Nunito weights.

## What's safe to change

- **Texts:** a label's Text in the Inspector. Words that depend on the game (a station's name, a count) are filled in by the game. Their wording sits on the scene's top node in the Inspector, like `start_text` "Start at %s" (keep the `%s` and `%d`).
- **Colours, fonts, font sizes:** a label's Theme Overrides.
- **Styles:** a panel's or button's Theme Overrides → Styles. Some looks change with the game's state, such as "can craft" against "owned", or pinned against not. Those are on the top node, e.g. `can_style` and `pin_on`.
- **Images:** a TextureRect's Texture. Drag one in from FileSystem.
- **Layout numbers:** on a screen's top node, e.g. the shop's `columns`, `gap` and `card_ratio`, or the mat's `side` and `cols_gap`.
- **Positions:** fixed things (map stations, labels, icons). Drag them with **W**.

## What the game overrides

- **Window position and width:** windows are centred and fitted to the phone. Their height comes from their content.
- **Button widths:** buttons fit their text.
- **Anything built from the data:** which cards, chips, squares and rows appear, and in what order.
- **Holders:** nodes named `Grid`, `Chips`, `Rows`, `Shop`, `Content` or `Items` start empty in the editor. The game fills them.
- **Still drawn in code:** the Quark Meter, To-Do trees, Market squares, the shutter and the animations.

## What lives in the data instead

Items, recipes, points, stations' dice and shop items are in `godot/data/game_data.json`: open it in any text editor. An item is five lines under its station: emoji, name, tier, recipe, points. Then:

- **A new emoji** needs its picture: `python godot/tools/fetch_icons.py`.
- **Check it:** `python godot/tools/check.py fast`. "Rules parity" fails when a rule or an item changed; if you meant it, ask Claude to record it as the new rules.

## After a session

- **To keep your changes:** save, then run these two (the first also takes in new files, such as the `.uid` and `.import` files the editor adds):
  ```
  git -C "C:/Users/benan/Documents/Elementia-v2" add godot
  git -C "C:/Users/benan/Documents/Elementia-v2" commit -m "My edits in the Godot editor"
  ```
- **To throw everything away:** `git -C "C:/Users/benan/Documents/Elementia-v2" checkout -- godot`
- **If something you changed doesn't take,** tell Claude which node and setting: the code is probably overriding it.
