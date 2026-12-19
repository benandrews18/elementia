## History (renderHistory(); the Classic window's History row): this
## device's finished runs, newest first, one HistEntry each (a tap opens its
## turn-by-turn log), scrolling past half the screen's height; ⧉ Share
## sends them all as a short code (RunCode; a run's own ⧉ just that run):
## the phone's share menu on the web, else the clipboard. The title
## banner sits at the left, Export at the right (.hist-header). The layout
## is ui/windows/menu/history_window.tscn. In Developer mode, Runs / Dev runs tabs
## (runs changed with the Dev Panel are kept apart; dev.js).
class_name HistoryWindow
extends ParchDialog

const SCENE := "res://ui/windows/menu/history_window.tscn"

@export var max_list := 0.5  # of the screen's height (.histrows max-height:50vh)
@export var banner_x := 46.5  # the banner's left edge in the window
@export var tab_off: StyleBox  # .hist-tab
@export var tab_on: StyleBox  # .hist-tab.on

static var dev_tab := false  # Dev runs shown (kept while the game runs, like the HTML's histTab)
static var _as_ghosts := false  # the next one opened is the Ghosts list

var _ghosts := false  # Ghost Race's list (MECHANICS.md "F12"): the ghosts kept, Create a Ghost over them

var _empty_text := ""  # the scene's (real runs)
var _open := {}  # run index -> its log shown


static func show_on(on: Control) -> HistoryWindow:
	return ParchDialog.open(on, SCENE) as HistoryWindow


## The Ghosts list: like History, a tap on one races it.
static func show_ghosts(on: Control) -> HistoryWindow:
	_as_ghosts = true
	var w := show_on(on)
	_as_ghosts = false
	return w


func _ready() -> void:
	_ghosts = _as_ghosts
	$Window.icon = Data.icon("👻" if _ghosts else "🕓")  # left out if the game has no image for it
	if _ghosts:
		$Window.title = "Ghosts"
		$Window/Content/Intro.text = "Tap a ghost to race it, ⧉ to share it."
		$Window/Content/Empty.text = "No ghosts yet. Finish a Ghost Race to make one!"
		$Window/Export.visible = false
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		for b in [["Create a Ghost", "create"], ["Enter a Code", "enter"]]:
			var p: Control = Tok.make("res://ui/pieces/pill_button.tscn")
			p.get_node("Text").text = b[0]
			p.custom_minimum_size = Vector2(0, 46)
			p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			p.set_meta("cmp", "ghosts:" + b[1])
			p.gui_input.connect(func(ev): if Tap.tap(ev): _ghost_button(b[1]))
			row.add_child(p)
		$Window/Content.add_child(row)
		$Window/Content.move_child(row, $Window/Content/Intro.get_index() + 1)
	var ex: Control = $Window/Export
	var glyph := Tok.copy_glyph(HistEntry.MUTE, 12)
	glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ex.get_node("Row").add_child(glyph)
	ex.get_node("Row").move_child(glyph, 0)
	ex.gui_input.connect(func(ev): if Tap.tap(ev): _export())
	_empty_text = $Window/Content/Empty.text
	$Window/Content/Tabs.visible = Progress.prefs.get("devMode") == true and not _ghosts
	for t in ["Runs", "Dev"]:
		var b: Button = get_node("Window/Content/Tabs/" + t)
		b.pressed.connect(func():
			dev_tab = t == "Dev"
			_open = {}
			_build())
	_build()
	super()


func _build() -> void:
	var rows: VBoxContainer = $Window/Content/Scroll/Rows
	for c in rows.get_children():
		c.queue_free()
	var runs := _runs()
	for t in ["Runs", "Dev"]:
		var b: Button = get_node("Window/Content/Tabs/" + t)
		var on: bool = (t == "Dev") == _dev()
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, tab_on if on else tab_off)
		b.add_theme_color_override("font_color", Color("#241d10") if on else Tok.PARCH_TEXT)
	var empty: Label = $Window/Content/Empty
	empty.text = "No dev runs yet — runs you change with the Dev Panel land here when they end." if _dev() and not _ghosts else _empty_text
	empty.visible = runs.is_empty()
	$Window/Content/Scroll.visible = not runs.is_empty()
	for i in runs.size():
		if _ghosts:
			rows.add_child(_ghost_row(runs[i]))
			continue
		var e := HistEntry.make()
		e.fill(runs[i], _open.has(i))
		var at := i
		e.toggled.connect(func():
			if _open.has(at):
				_open.erase(at)
			else:
				_open[at] = true
			_build())
		var run: Dictionary = runs[i]
		e.copied.connect(func(_json):
			if RunCode.share(RunCode.encode([run])):
				e.show_copied())
		rows.add_child(e)


## Create a Ghost: its name first, then the race; Enter a Code: the ghost fetched, then race it?
func _ghost_button(id: String) -> void:
	if id == "create":
		GhostCode.pick_name(App.current, func(nick: String):
			queue_free()
			App.current.run_flow.race({}, nick))
		return
	GhostCode.enter(App.current, func(g: Dictionary):
		_build()
		_ask_race(g))


func _ask_race(g: Dictionary) -> void:
	ConfirmDialog.ask(App.current, "Race %s?" % g.nick, func():
		queue_free()
		App.current.run_flow.race(g), {"title": "Ghost Race", "yes_text": "Race!"})


## A ghost as a History row: its nickname, rounds, Quarks and capstone; a tap asks to race it.
func _ghost_row(g: Dictionary) -> HistEntry:
	var e := HistEntry.make()
	e.fill({"nick": g.get("nick", ""), "visits": int(g.get("n", g.rounds.size())), "mode": "ghost", "score": g.get("quarks", 0), "itemScore": 0,
		"capstones": [g.cap] if Data.t("ITEM_TIER").has(str(g.get("cap", ""))) else []}, false)
	e.set_meta("cmp", "ghost:" + str(g.get("nick", "")))
	e.toggled.connect(_ask_race.bind(g))
	e.copied.connect(func(_j): GhostCode.share(App.current, g))  # its ⧉: the code to send
	e.get_node("Body/Line/Copy").visible = not g.get("builtin", false)  # the game's own: everyone has it
	return e


func _dev() -> bool:
	return dev_tab and Progress.prefs.get("devMode") == true


func _runs() -> Array:
	return Progress.ghosts + GhostCodes.built_in() if _ghosts else Progress.dev_history if _dev() else Progress.history


## ⧉ Share: every run as one code, then "Copied!" for a moment if it went
## to the clipboard.
func _export() -> void:
	if not RunCode.share(RunCode.encode(_runs())):
		return
	var l: Label = $Window/Export/Row/Text
	l.text = "Copied!"
	l.create_tween().tween_callback(func(): l.text = "Share").set_delay(1.8)  # dies with the label


func _layout() -> void:
	var scroll: ScrollContainer = $Window/Content/Scroll
	scroll.custom_minimum_size.y = minf($Window/Content/Scroll/Rows.get_combined_minimum_size().y, size.y * max_list)
	super()
	$Window/Banner.position.x = banner_x
	var ex: Control = $Window/Export
	ex.size = ex.get_combined_minimum_size()
	ex.position.x = $Window.size.x - 38 - ex.size.x
