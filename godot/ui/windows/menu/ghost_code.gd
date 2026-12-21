## The small window for 6-letter codes (Ghost Race, MECHANICS.md "F12"; History's runs), in one of its uses:
##   share(g): the ghost's 6-letter code (named, then sent to the ghost service, the first time), and Share
##   share_runs(runs): the same for runs from History
##   share_either(run): a finished Draft & Craft run: which of the two
##   enter(done): a code typed on the game's own keypad (the code's letters only), the ghost fetched
##   pick_name(done): 3 nicknames from the list to pick from, and others
## The layout is ui/windows/menu/ghost_code.tscn; its content is built here.
class_name GhostCode
extends ParchDialog

const SCENE := "res://ui/windows/menu/ghost_code.tscn"
const KEYS := 8  # a row of the keypad

var mode := ""
var ghost := {}
var runs := []
var on_done: Callable
var _typed := ""
var _code: Label
var _line: Label
var _busy := false


## named(): its nickname was just picked.
static func share(on: Control, g: Dictionary, named := Callable()) -> GhostCode:
	if g.has("code"):
		return _open(on, "share", g)
	return pick_name(on, func(nick: String):
		g.nick = nick
		if named.is_valid():
			named.call()
		_open(on, "share", g))


static func share_either(on: Control, run: Dictionary) -> GhostCode:
	return _open(on, "either", {}, Callable(), [run])


static func share_runs(on: Control, list: Array) -> GhostCode:
	return _open(on, "runs", {}, Callable(), list)


## done(ghost): it's fetched and kept (Progress.add_ghost).
static func enter(on: Control, done: Callable) -> GhostCode:
	return _open(on, "enter", {}, done)


## done(nickname)
static func pick_name(on: Control, done: Callable) -> GhostCode:
	return _open(on, "name", {}, done)


static func _open(on: Control, m: String, g := {}, done := Callable(), list := []) -> GhostCode:
	var d: GhostCode = Tok.make(SCENE)
	d.mode = m
	d.ghost = g
	d.runs = list
	d.on_done = done
	d.size = on.size
	on.add_child(d)
	return d


func _ready() -> void:
	$Window.title = {"share": "Share Your Ghost", "runs": "Share Your Run" if runs.size() == 1 else "Share Your Runs", "either": "Share", "enter": "Enter a Code", "name": "Your Ghost's Name"}[mode]
	$Window.icon = Data.icon("ui:history" if mode in ["runs", "either"] else "👻")
	match mode:
		"share": _share(ghost, ghost.get("nick", ""), "Your friend types this code in Ghost Race.", "Race my ghost in Elementia! Ghost code: ")
		"runs": _share(runs[0] if runs.size() == 1 else {}, "", "Send this code to share it.", "My Elementia run code: ")
		"either": _either()
		"enter": _enter()
		"name": _names()
	super()


func _content() -> VBoxContainer:
	return $Window/Content


## A line of text, centred.
func _text(t: String, px := 14, color := Tok.PARCH_TEXT, weight := 700) -> Label:
	var l := Tok.label(t, px, color, weight)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content().add_child(l)
	return l


func _pill(t: String, tap: Callable, w := 0.0) -> Control:
	var b: Control = Tok.make("res://ui/pieces/pill_button.tscn")
	b.get_node("Text").text = t
	b.custom_minimum_size = Vector2(w, 46)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if w > 0 else Control.SIZE_FILL
	b.set_meta("cmp", "ghostcode:" + t)
	b.gui_input.connect(func(ev): if Tap.tap(ev): tap.call())
	return b


# ---- share

## A ghost for a friend to race, or the run itself (its choices, for the balance work).
func _either() -> void:
	var on: Control = get_parent()
	var run: Dictionary = runs[0]
	for b in [["Ghost", func(): share(on, run.ghost)], ["Run Code", func(): share_runs(on, [run])]]:
		_content().add_child(_pill(b[0], func():
			close()
			b[1].call()))


## of: what keeps its code once made (the ghost, or the one run: sent once; all runs: made each time).
func _share(of: Dictionary, name_text: String, hint: String, message: String) -> void:
	if name_text != "":
		_text(name_text, 16, Tok.PARCH_TEXT, 900)
	_code = _text("······", 40, Color("#3a6fc4"), 900)
	_line = _text(hint, 13, Tok.PARCH_TEXT, 600)
	_content().add_child(_pill("Share", func():
		if _busy:
			return
		if _code.text.begins_with("·"):  # it failed: again
			_send(of, hint)
		elif RunCode.share(message + _code.text):
			_line.text = "Copied!", 140))
	if of.has("code"):
		_code.text = of.code
	else:
		_send(of, hint)


func _send(of: Dictionary, hint: String) -> void:
	_busy = true
	_line.text = "Making its code..."
	var got := func(code: String):
		_busy = false
		if code == "":
			_line.text = "No internet? Try again."
			return
		of.code = code
		if mode == "share":
			Progress.save_ghosts()
		Progress.save_history()  # a finished run's ghost is kept there
		_code.text = code
		_line.text = hint
	if mode == "share":
		GhostCodes.upload(self, ghost, got)
	else:
		GhostCodes.upload_run(self, RunCode.encode(runs.map(_plain)), got)


## Without its ghost: a code for one is its own.
static func _plain(run: Dictionary) -> Dictionary:
	var r := run.duplicate()
	r.erase("ghost")
	return r


# ---- enter

func _enter() -> void:
	_code = _text("", 34, Color("#3a6fc4"), 900)
	_line = _text("Type your friend's ghost code.", 13, Tok.PARCH_TEXT, 600)
	var pad := GridContainer.new()
	pad.columns = KEYS
	pad.add_theme_constant_override("h_separation", 3)
	pad.add_theme_constant_override("v_separation", 3)
	pad.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for k in GhostCodes.ALPHABET + "<":
		var key: Label = Tok.make("res://ui/pieces/parch_button.tscn")
		key.text = "" if k == "<" else k
		if k == "<":  # delete: the game's arrow, not the phone's ⌫
			var ic := Tok.icon("⬅️", 20)
			ic.position = (Vector2(31, 40) - ic.size) / 2
			key.add_child(ic)
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		key.custom_minimum_size = Vector2(31, 40)
		key.add_theme_font_size_override("font_size", 17)
		key.set_meta("cmp", "key:" + k)
		key.gui_input.connect(func(ev): if Tap.tap(ev): _key(k))
		pad.add_child(key)
	_content().add_child(pad)
	_show_typed()


func _key(k: String) -> void:
	if _busy:
		return
	Sfx.play("pick")
	if k == "<":
		_typed = _typed.left(-1)
	elif _typed.length() < GhostCodes.LENGTH:
		_typed += k
	_show_typed()
	if _typed.length() == GhostCodes.LENGTH:
		_fetch()


func _show_typed() -> void:
	var t := ""
	for i in GhostCodes.LENGTH:
		t += (_typed[i] if i < _typed.length() else "_") + (" " if i < GhostCodes.LENGTH - 1 else "")
	_code.text = t


func _fetch() -> void:
	_busy = true
	_line.text = "Finding the ghost..."
	var code := _typed
	GhostCodes.download(self, code, func(g: Dictionary, reached: bool):
		_busy = false
		if g.is_empty():
			_line.text = "No ghost with that code." if reached else "No internet? Try again."
			_typed = ""
			_show_typed()
			return
		Progress.add_ghost(g)
		close()
		on_done.call(Progress.ghosts[0]))


# ---- name

func _names() -> void:
	_text("Pick a name. Friends see it when they race your ghost.", 13, Tok.PARCH_TEXT, 600)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_content().add_child(box)
	var fill := func():
		for c in box.get_children():
			c.queue_free()
		var w: Array = Data.t("GHOST_NICK_WORDS")
		var seen := {}
		while seen.size() < 3:
			seen["%s %s" % [w[0].pick_random(), w[1].pick_random()]] = true
		for n in seen:
			box.add_child(_pill(n, func():
				close()
				on_done.call(n)))
	fill.call()
	var again := _pill("Other names", func(): fill.call(), 150)
	_content().add_child(again)
