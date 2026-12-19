## Ghost Race's small window (MECHANICS.md "F12"), in one of three uses:
##   share(g): the ghost's 6-letter code (sent to the ghost service the first time), and Share
##   enter(done): a code typed on the game's own keypad (the code's letters only), the ghost fetched
##   pick_name(done): 3 nicknames from the list to pick from, and others (Create a Ghost)
## The layout is ui/windows/menu/ghost_code.tscn; its content is built here.
class_name GhostCode
extends ParchDialog

const SCENE := "res://ui/windows/menu/ghost_code.tscn"
const KEYS := 8  # a row of the keypad

var mode := ""
var ghost := {}
var on_done: Callable
var _typed := ""
var _code: Label
var _line: Label
var _busy := false


static func share(on: Control, g: Dictionary) -> GhostCode:
	return _open(on, "share", g)


## done(ghost): it's fetched and kept (Progress.add_ghost).
static func enter(on: Control, done: Callable) -> GhostCode:
	return _open(on, "enter", {}, done)


## done(nickname)
static func pick_name(on: Control, done: Callable) -> GhostCode:
	return _open(on, "name", {}, done)


static func _open(on: Control, m: String, g := {}, done := Callable()) -> GhostCode:
	var d: GhostCode = Tok.make(SCENE)
	d.mode = m
	d.ghost = g
	d.on_done = done
	d.size = on.size
	on.add_child(d)
	return d


func _ready() -> void:
	$Window.title = {"share": "Share Your Ghost", "enter": "Enter a Code", "name": "Your Ghost's Name"}[mode]
	$Window.icon = Data.icon("👻")
	match mode:
		"share": _share()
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

func _share() -> void:
	_text(ghost.get("nick", ""), 16, Tok.PARCH_TEXT, 900)
	_code = _text("······", 40, Color("#3a6fc4"), 900)
	_line = _text("Your friend types this code in Ghost Race.", 13, Tok.PARCH_TEXT, 600)
	var go := _pill("Share", func():
		if _code.text.length() == GhostCodes.LENGTH and RunCode.share("Race my ghost in Elementia! Ghost code: " + _code.text):
			_line.text = "Copied!", 140)
	_content().add_child(go)
	if ghost.has("code"):
		_code.text = ghost.code
		return
	_line.text = "Making its code…"
	GhostCodes.upload(self, ghost, func(code: String):
		if code == "":
			_line.text = "Can't reach the ghost service. Check the internet and try again."
			return
		ghost.code = code  # the list's own entry: sent once
		Progress.save_ghosts()
		_code.text = code
		_line.text = "Your friend types this code in Ghost Race.")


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
	_line.text = "Finding the ghost…"
	var code := _typed
	GhostCodes.download(self, code, func(g: Dictionary, reached: bool):
		_busy = false
		if g.is_empty():
			_line.text = "No ghost with that code." if reached else "Can't reach the ghost service. Check the internet and try again."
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
