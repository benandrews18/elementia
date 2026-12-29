## New Game's mode pick (MECHANICS.md "Game modes", the user 2026-11-28):
## a card per mode over the title screen's art (PLAN 3b e); a tap starts that
## mode. Draft & Craft's card, across the window, has Play and Race a Ghost on it
## (MECHANICS.md "F12"); the two merge tests share a low row under it. Shown only once the modes are open (Progress.modes_open).
class_name ModePick
extends Control

const SCENE := "res://ui/windows/menu/mode_pick.tscn"
## [mode, icon, title, line under it ("": none; the user, 2026-11-28: keep it short)]
const MODES := [
	["classic", "⚗️", "Classic", ""],
	["hard", "💥", "Hard Mode", "Items break!"],
	["zen", "🧘", "Zen Mode", "No challenges"],
	["mission", "🎯", "Missions", "Earn 3 stars"],
	["draft", "🃏", "Draft & Craft", "Build a deck"],  # across both columns, its buttons on it
	["merge", "🧩", "Merge Mode", "In Draft & Craft"],
	["duel", "🤖", "Merge Duel", "Beat the robot"],
]
## Draft & Craft's buttons: mode, word.
const DRAFT := [["draft", "Play"], ["race", "Race a Ghost"]]

const LOW := ["merge", "duel"]  # low cards, side by side

var on_pick: Callable  # on_pick(mode)


static func ask(on: Control, pick: Callable) -> ModePick:
	var d: ModePick = Tok.make(SCENE)
	d.on_pick = pick
	d.size = on.size
	on.add_child(d)
	return d


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	Progress.modes_seen()
	$Window/Close.set_meta("cmp", "mode:close")
	$Window/Close.gui_input.connect(func(ev): if Tap.tap(ev): _pick(""))  # ✕: back to where it was opened
	var win: Control = $Window
	var cards: GridContainer = $Window/Content/Cards
	var w := minf(420, size.x - 40)
	var inner: float = w - 2 * $Window/Content.position.x
	var cw: float = (inner - cards.get_theme_constant("h_separation")) / cards.columns
	var low := HBoxContainer.new()
	low.add_theme_constant_override("separation", cards.get_theme_constant("h_separation"))
	for m in MODES:
		if m[0] == "draft":
			$Window/Content.add_child(_card(m, inner))
		elif m[0] in LOW:
			low.add_child(_card(m, cw))
		else:
			cards.add_child(_card(m, cw))
	$Window/Content.add_child(low)
	$Window/Content.size = Vector2(inner, $Window/Content.get_combined_minimum_size().y)
	var h: float = $Window/Content.position.y + $Window/Content.size.y + 52
	win.size = Vector2(w, h)
	win.position = Vector2((size.x - w) / 2, maxf(20, (size.y - h) / 2))
	Juice.window_in(win)


func _card(m: Array, cw: float) -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var wood := Frame9.new()  # the hub buttons' wood (the user, 2026-12-04)
	wood.mouse_filter = MOUSE_FILTER_IGNORE
	card.add_child(wood)
	card.custom_minimum_size = Vector2(cw, cw * 0.9 if cw < 200 and not m[0] in LOW else 0.0)
	card.set_meta("cmp", "mode:" + m[0])
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.mouse_filter = MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_CENTER  # icon and title in the middle of the square
	var pad := MarginContainer.new()  # clear of the frame
	pad.mouse_filter = MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 12)
	if m[0] == "draft":  # its icon clear of the frame's top
		pad.add_theme_constant_override("margin_top", 14)
	pad.add_child(box)
	card.add_child(pad)
	if m[0] in LOW:
		box.add_theme_constant_override("separation", 0)
		for side in ["top", "bottom"]:
			pad.add_theme_constant_override("margin_" + side, 11)
	var ic := Tok.icon(m[1], 28 if m[0] in LOW else 40)
	ic.size_flags_horizontal = SIZE_SHRINK_CENTER
	box.add_child(ic)
	var t := Tok.label(m[2], 15, Color.WHITE, 900)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	_shade(t)
	if m[0] != "draft":  # Draft & Craft: its buttons pick
		card.gui_input.connect(func(ev): if Tap.tap(ev): _pick(m[0]))
	if m[3] != "":
		var b := Tok.label(m[3], 13, Color("#ffe9c4"), 700)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_shade(b)
		box.add_child(b)
	if m[0] == "draft":
		box.add_child(_draft_buttons(box))
	return card


## Its buttons, side by side under Draft & Craft's line.
func _draft_buttons(box: VBoxContainer) -> Control:
	box.add_theme_constant_override("separation", 6)
	var pad := MarginContainer.new()
	pad.mouse_filter = MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_top", 4)
	pad.add_theme_constant_override("margin_bottom", 14)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = MOUSE_FILTER_IGNORE
	for d in DRAFT:
		var p: Control = Tok.make("res://ui/pieces/pill_button.tscn")
		p.get_node("Text").text = d[1]
		p.custom_minimum_size = Vector2(0, 42)
		p.size_flags_horizontal = SIZE_EXPAND_FILL
		p.set_meta("cmp", "mode:" + d[0])
		p.gui_input.connect(func(ev): if Tap.tap(ev): _pick(d[0]))
		row.add_child(p)
	pad.add_child(row)
	return pad


## A dark edge, to read on the wood's grain.
static func _shade(l: Label) -> void:
	l.add_theme_color_override("font_outline_color", Color("#2b1708"))
	l.add_theme_constant_override("outline_size", 4)


func _pick(mode: String) -> void:
	get_parent().remove_child(self)  # freed inside its own gui_input: never while the event runs (web)
	queue_free()
	if mode == "":
		App.current.opening = false  # the missions' list set it
		if Game.state.get("ended"):  # opened from the end screen, which is gone
			App.current.show_welcome()
	else:
		on_pick.call(mode)
