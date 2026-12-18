## New Game's mode pick (MECHANICS.md "Game modes", the user 2026-11-28):
## a card per mode (Classic, Hard, Zen); a tap starts the capstone choice in that
## mode. Shown only once a normal game has been finished (Progress.finished_classic).
class_name ModePick
extends Control

const SCENE := "res://ui/windows/menu/mode_pick.tscn"
## [mode, icon, title, line under it ("": none; the user, 2026-11-28: keep it short)]
const MODES := [
	["classic", "⚗️", "Classic", ""],
	["hard", "💥", "Hard Mode", "Items break after 3 crafts!"],
	["zen", "🧘", "Zen Mode", "No challenges. Fly anywhere!"],
	["draft", "🃏", "Draft & Craft", "Build a deck. Reach the finish!"],
	["mission", "🎯", "Missions", "Short puzzles. Earn 3 stars on each!"],  # across both columns
]
## Draft & Craft's own pick (MECHANICS.md "F12").
const DRAFT_MODES := [
	["draft", "🃏", "Solo", "Beat the stations!"],
	["race", "👻", "Ghost Race", "Make a ghost for a friend!"],
]

var modes: Array = MODES
var on_pick: Callable  # on_pick(mode)


static func ask(on: Control, pick: Callable, of := MODES) -> ModePick:
	var d: ModePick = Tok.make(SCENE)
	d.on_pick = pick
	d.modes = of
	d.size = on.size
	on.add_child(d)
	return d


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var win: Control = $Window
	var cards: GridContainer = $Window/Content/Cards
	var w := minf(420, size.x - 40)
	var inner: float = w - 2 * $Window/Content.position.x
	var cw: float = (inner - cards.get_theme_constant("h_separation")) / cards.columns
	for m in modes:
		if m[0] == "mission":
			$Window/Content.add_child(_card(m, inner))
		else:
			cards.add_child(_card(m, cw))
	$Window/Content.size = Vector2(inner, $Window/Content.get_combined_minimum_size().y)
	var h: float = $Window/Content.position.y + $Window/Content.size.y + 52
	win.size = Vector2(w, h)
	win.position = Vector2((size.x - w) / 2, maxf(20, (size.y - HubBar.H - h) / 2))


func _card(m: Array, cw: float) -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var wood := Frame9.new()  # the hub buttons' wood (the user, 2026-12-04)
	wood.mouse_filter = MOUSE_FILTER_IGNORE
	card.add_child(wood)
	card.custom_minimum_size = Vector2(cw, cw * 0.98 if cw < 200 else 114.0)
	card.set_meta("cmp", "mode:" + m[0])
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.mouse_filter = MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_CENTER  # icon and title in the middle of the square
	var pad := MarginContainer.new()  # clear of the frame
	pad.mouse_filter = MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 12)
	pad.add_child(box)
	card.add_child(pad)
	var ic := Tok.icon(m[1], 40)
	ic.size_flags_horizontal = SIZE_SHRINK_CENTER
	box.add_child(ic)
	var t := Tok.label(m[2], 15, Color.WHITE, 900)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	_shade(t)
	card.gui_input.connect(func(ev): if Tap.tap(ev): _pick(m[0]))
	if m[3] == "":
		return card
	var b := Tok.label(m[3], 12, Color("#ffe9c4"), 700)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(cw - 24, 0)
	_shade(b)
	box.add_child(b)
	return card


## A dark edge, to read on the wood's grain.
static func _shade(l: Label) -> void:
	l.add_theme_color_override("font_outline_color", Color("#2b1708"))
	l.add_theme_constant_override("outline_size", 4)


func _pick(mode: String) -> void:
	get_parent().remove_child(self)  # freed inside its own gui_input: never while the event runs (web)
	queue_free()
	on_pick.call(mode)
