## The title screen (tutorial/0.webp): at every launch, from Settings' Home and
## the end screen's Main Menu. The run underneath is untouched until a button
## says so. Layout A of the home redesign (PLAN.md 3b, the user's mockup
## 2026-12-18): the gear top right, a big Continue (the saved run's mode and
## turn; "Play" with no save) over New Game, and a wooden dock of round
## buttons: Collections, Trophies, History, Combo Lab.
## The layout is ui/screens/welcome.tscn; the dock's buttons are made here.
class_name WelcomeScreen
extends Control

const SCENE := "res://ui/screens/welcome.tscn"
const BALL := 62.0  # a dock button (the hub's Home is 96)
## id, icon, label
const DOCK := [["collections", "📖", "Collections"], ["trophies", "🏆", "Trophies"], ["history", "ui:history", "History"], ["lab", "ui:lab", "Combo Lab"]]

@export var side := 30.0  # the buttons' inset
@export var max_width := 400.0


static func show_on(on: Control) -> WelcomeScreen:
	var w: WelcomeScreen = Tok.make(SCENE)
	w.size = on.size
	if on is App:
		on.dip()
	on.add_child(w)
	return w


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	$Gear.set_meta("cmp", "settings")
	$Gear.gui_input.connect(func(ev): if Tap.tap(ev) and App.current: App.current.open_settings())
	$Actions/Continue.gui_input.connect(func(ev): if Tap.tap(ev): _continue())
	$Actions/NewGame.gui_input.connect(func(ev): if Tap.tap(ev): _new_game())
	for d in DOCK:
		$Dock/Buttons.add_child(_dock_button(d[0], d[1], d[2]))
	_show_save()
	resized.connect(_layout)
	_layout()


## The saved run on Continue: its mode's icon and turn; a fresh start says Play.
func _show_save() -> void:
	var s := Game.state
	var words: VBoxContainer = $Actions/Continue/Row/Words
	var icon := "▶️"
	if not _fresh():
		icon = "🃏" if Draft.on(s) else "⚗️"
		for m in ModePick.MODES:
			if m[0] == s.get("mode") and not Draft.on(s):
				icon = m[1]
	$Actions/Continue/Row/Icon.texture = Data.icon(icon)
	(words.get_node("Label") as Label).text = "Play" if _fresh() else "Continue"
	var sub: Label = words.get_node("Sub")
	sub.visible = not _fresh()
	$Actions/NewGame.visible = not _fresh()  # Play already starts one
	if Draft.on(s):
		sub.text = "Turn %d" % int(s.draft.n)
	elif s.get("mode") == "mission":
		sub.text = "%s · turn %d / %d" % [Missions.of(s).name, int(s.visits), Missions.limit(Missions.of(s))]
	else:
		sub.text = "Turn %d" % int(s.get("visits", 0))


## No run to go back to: Continue starts one (a run still at visit 0 restarts its opening).
func _fresh() -> bool:
	return not Progress.has_save() or int(Game.state.get("visits", 0)) == 0


func _continue() -> void:
	var app := App.current
	if not app:
		return
	_leave()
	if _fresh():
		app.run_flow.new_game()
	elif Draft.phase(Game.state) == "ready":  # its next challenge, curtain and all
		app.draft_flow._draft_home()


## Off the title screen: faded, never cut (App.dip).
func _leave() -> void:
	if App.current:
		App.current.dip()
	queue_free()


func _new_game() -> void:
	var app := App.current
	if not app:
		return
	if not Progress.has_save():
		_leave()
		app.run_flow.new_game()
		return
	ConfirmDialog.ask(app, "Start a new run? Your current save will be erased.", func():
		_leave()
		app.run_flow.new_game())


func _open(id: String) -> void:
	var app := App.current
	match id:
		"collections":
			CollectionsWindow.show_on(get_parent(), true)
		"trophies":
			TrophiesWindow.show_on(get_parent())
		"history":
			HistoryWindow.show_on(app)
		"lab":  # leaves the title screen for the lab
			_leave()
			app.lab_flow.open_combo_lab()


## A dock button: a round ball in the gold rim, its picture on it, its word under it.
func _dock_button(id: String, emoji: String, word: String) -> Control:
	var box := VBoxContainer.new()
	box.name = id.capitalize()
	box.mouse_filter = MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2)
	var b := RoundButton.make("", Color("#f1d9a0"), BALL)
	b.custom_minimum_size = Vector2(BALL, BALL)
	b.size_flags_horizontal = SIZE_SHRINK_CENTER
	b.set_meta("cmp", "home:" + id)
	var pic := Tok.icon(emoji, BALL * 0.62)
	pic.position = Vector2(BALL, BALL) * 0.19
	b.add_child(pic)
	b.pressed.connect(_open.bind(id))
	box.add_child(b)
	var l := Label.new()
	l.text = word
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", preload("res://ui/theme/fonts/nunito_800.tres"))
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", Color("#fff7e0"))
	l.add_theme_color_override("font_outline_color", Color("#2a1608"))
	l.add_theme_constant_override("outline_size", 4)
	box.add_child(l)
	box.custom_minimum_size.x = 76
	return box


## The buttons centred above the dock (at most max_width wide); the gear in the top right.
func _layout() -> void:
	var outer := minf(size.x, max_width)
	var dock: Control = $Dock
	dock.size = Vector2(size.x, 100)
	dock.position = Vector2(0, size.y - dock.size.y)
	var acts: VBoxContainer = $Actions
	acts.size = Vector2(outer - side * 2, acts.get_combined_minimum_size().y)
	acts.position = Vector2((size.x - acts.size.x) / 2, dock.position.y - 22 - acts.size.y)
	$Gear.position = Vector2(size.x - StationScreen.GEAR_ROOM - 6, 10)
