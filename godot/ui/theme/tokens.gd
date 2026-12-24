## The game's colours, as one
## resource: open ui/theme/tokens.tres in the Godot editor and every colour
## is a colour picker in the Inspector. Tok reads these at startup, so a
## change shows everywhere the next time the game runs.
class_name Tokens
extends Resource

@export_group("Text")
@export var ink := Color("#e8edf4")  ## main text on the dark screens
@export var ink2 := Color("#b3becd")  ## secondary text
@export var mute := Color("#7d8899")  ## faint text
@export var card_ink := Color("#181614")  ## text on cream cards

@export_group("Surfaces")
@export var bg := Color("#0f2733")  ## the screen behind everything
@export var bg_soft := Color("#122e3c")
@export var card := Color("#163544")  ## drawers, trays, panels
@export var sunken := Color("#1c4257")  ## inset boxes
@export var parchment := Color("#f2e6cc")  ## item card faces
@export var parch_window := Color("#fcdf98")  ## a box drawn as the parchment windows' paper (panel_parchment.webp)
@export var walnut := Color("#4a2e18")  ## the station header and the map's station card
@export var walnut_ink := Color("#ffecc8")  ## the text on it
@export var line := Color("#2a5a72")  ## borders
@export var line2 := Color("#1c4257")

@export_group("Accents")
@export var ok := Color("#3fb46c")  ## green: owned, can do
@export var bad := Color("#f0674c")  ## red: missing, remove
@export var gold := Color("#e2b25a")  ## gold: highlights, edges
@export var gold_soft := Color("#3a2e14")  ## dark gold fill

@export_group("Parchment and wood")
@export var parch_ink := Color("#3b2412")  ## headings and values on parchment
@export var parch_text := Color("#5e4026")  ## text on parchment
@export var parch_note := Color("#8a6a48")  ## small notes on parchment
@export var glow := Color("#ffe08a")  ## pale gold: titles on dark, lit edges
@export var ready := Color("#4fe583")  ## bright green: picked, ready to do

@export_group("Shared by several screens")
@export var have_fill := Color("#16301f")  ## dark green fill: owned, switched on
@export var cream := Color("#fff3c4")  ## a challenge's round picture
@export var element_ink := Color("#221f1a")  ## an element's letters on its tile
@export var star_gold := Color("#ffd166")  ## stars and gold numbers on dark
@export var star_deep := Color("#f5b400")  ## stars on parchment
@export var gold_bright := Color("#ffd35a")  ## the brightest gold: glows, upgraded points
@export var bronze := Color("#a8730f")  ## dark gold edges on parchment
@export var need_ink := Color("#a3311d")  ## dark red: a part you lack, on parchment
@export var ivory := Color("#fff7e0")  ## titles on dark wood
@export var wood_dark := Color("#2b1d0e")  ## dark wood boxes
@export var wood_edge := Color("#d9a441")  ## the gold edge on wood and picked rows
@export var row_face := Color("#f3e6c8")  ## a list row's parchment
@export var row_line := Color("#c9a571")  ## its edge
@export var pin_face := Color("#e9e4da")  ## a pin button
@export var pin_line := Color("#b9b0a0")  ## its edge
