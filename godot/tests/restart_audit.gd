## Leaving a run and starting another, the way a player does it: for each
## mode, play k steps (the hub's main button, or the top window's main
## button), then leave by Settings' Reset, by Home > Play > New Game, or by
## Home > Play > Continue. After it, lists what the old run left on screen
## (windows, the tutorial, Professor Mouse), whether Settings could be
## reached at all, and whether the next mode starts cleanly.
##   G --headless --path godot --quit-after 400000 res://tests/restart_audit.tscn [-- --size 820x1180]
extends Node

const MODES := ["classic", "hard", "zen", "draft", "mission"]
const STEPS := [0, 1, 2, 3, 4, 6, 9, 14, 20, 28]
const ROUTES := ["reset", "home_new", "home_continue", "back"]
var app: App
var found := {}  # finding -> [scenarios]


func _ready() -> void:
	Progress.autosave = false
	Progress.prefs.tutorialSeen = true
	Progress.history.append({"mode": "classic", "checks": [{"final": true}]})  # the mode pick shows, as for a returning player
	Engine.time_scale = 8.0
	var args: Dictionary = load("res://tests/shot.gd")._args()
	var sz: String = args.get("size", "390x844")
	get_window().size = Vector2i(int(sz.split("x")[0]), int(sz.split("x")[1]))
	seed(3)
	var only: String = args.get("only", "")
	var steps: Array = STEPS if not args.has("steps") else Array(args.steps.split(",")).map(func(x): return int(x))
	for mode in MODES if only == "" else only.split(","):
		for k in steps:
			for route in ROUTES:
				await _scenario(mode, k, route)
	print("\n== FINDINGS ==")
	for f in found:
		print("%s  (%d)  e.g. %s" % [f, found[f].size(), ", ".join(found[f].slice(0, 4))])
	print("restart_audit: DONE")
	get_tree().quit(0)


func _note(what: String, sc: String) -> void:
	if not found.has(what):
		found[what] = []
	found[what].append(sc)
	print("  ! " + what)


func _fresh_app() -> void:
	if is_instance_valid(app):
		app.queue_free()
		for c in get_children():
			c.queue_free()
		await _frames(3)
	Game.state = Game.fresh_state()
	Game.ctx = Game.fresh_ctx()
	Progress.prefs.pinnedItems = []
	if not Progress.finished_classic():  # History keeps only the latest runs
		Progress.history.push_front({"mode": "classic", "checks": [{"final": true}]})
	app = App.make()
	add_child(app)
	app.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _frames(2)
	app.show_welcome()  # a launch
	await _frames(2)


func _until(cond: Callable, n := 600) -> bool:
	for i in n:
		if cond.call():
			return true
		await get_tree().process_frame
	return false


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Windows over the screen: the app's children after the hub, the top layer's, a shown Professor Mouse.
func _windows() -> Array:
	var out := app.get_children().slice(app.hub.get_index() + 1).filter(func(c): return c is Control and c.visible and not c.is_queued_for_deletion() and not App._is_fx(c))
	out.append_array(app._top.get_children().filter(func(c): return c != app._gear and not c.is_queued_for_deletion()))
	if app.mouse.visible:
		out.append(app.mouse)
	return out


func _names(a: Array) -> String:
	return ",".join(a.map(func(c): return c.get_script().get_global_name() if c.get_script() and c.get_script().get_global_name() != "" else str(c.name)))


func _sig() -> String:
	var s := Game.state
	return "mode=%s ph=%s visits=%s panel=%s face=%s win=[%s]%s%s" % [s.get("mode"), Draft.phase(s) if Draft.on(s) else "-", s.get("visits"), app.panel, app.hub.face,
		_names(_windows()), " TUT" if app.tutorial.running() else "", " QR" if QuickRules.running() else ""]


## The top window's main button, else the hub's.
func _step() -> void:
	var wins := _windows()
	var w: Control = wins.back() if not wins.is_empty() else null
	if w is RollPopup:
		app._on_hub("home")
	elif w is ModePick:
		w._pick("classic")
	elif w is HowToPlay:
		w._next(true)
	elif w is CapstoneChoice:
		var names: Array = w.find_children("*", "Control", true, false).filter(func(c): return str(c.get_meta("cmp", "")).begins_with("cap:")).map(func(c): return str(c.get_meta("cmp")).substr(4)).filter(func(n): return n != "start")
		var n: String = names[0] if not names.is_empty() else "Coral Reef"
		w._confirm(n)
		w._start(n, w._card)
	elif w is MissionsWindow:
		var ms: Array = Data.t("MISSIONS")
		w._pick(ms[0].id)
	elif w != null and not _press_named(w, ["Next", "Ok", "OK", "Nice", "Take", "Collect", "Continue", "Yes", "Play", "Start", "Done"]):
		var t: Control = w.find_child("Close", true, false)
		if t == null:
			t = w.find_child("Dim", true, false)
		if t:
			App._tap(t)
		else:
			app._on_hub("home")
	elif w == null:
		if app._screen is DraftScreen and app.hub.muted and Game.state.draft.get("opts", []).size() > 0:
			var m := _meta(app._screen, "start:" + str(Game.state.draft.opts[0]))
			if m:
				m.gui_input.emit(_release())
				await _frames(2)
		if app.panel_node is DisplayMatScreen and app.panel_node.draft.choosing():
			var tiles := app.panel_node.find_children("*", "Control", true, false).filter(func(c): var m: String = str(c.get_meta("cmp", "")); return m.begins_with("choice:") and not m in ["choice:take", "choice:pass", "choice:reroll", "choice:spot", "choice:big"])
			if not tiles.is_empty():
				tiles[0].gui_input.emit(_release())
				await _frames(2)
			var take := _meta(app.panel_node, "choice:take")
			var skip := _meta(app.panel_node, "choice:pass")
			if take and not take.disabled:
				take.pressed.emit()
			elif skip:
				skip.pressed.emit()
			else:
				app._on_hub("home")
		elif app.home_face() == "start" and Game.ctx.get("tracked") == null and not Progress.prefs.pinnedItems.is_empty():
			Game.track(Progress.prefs.pinnedItems[0])
			app._on_hub("home")
		else:
			if app.home_face() == "map" and Game.ctx.get("screen") == "map" or app.home_face() == "shop" and Game.ctx.get("screen") == "map":
				var names: Array = Data.t("STATION_BY_NAME").keys()
				names.shuffle()
				for nm in names:
					if app.can_travel_to(nm):
						Game.ctx.selectedMapStation = nm
						Game.state_changed.emit()
						break
			app._on_hub("home")
	await _frames(25)


func _press_named(w: Node, names: Array) -> bool:
	for n in names:
		var b := w.find_child(n, true, false)
		if b is Control and b.is_visible_in_tree():
			App._tap(b) if not b is BaseButton or not b.disabled else null
			return true
	return false


func _meta(n: Node, tag: String) -> Control:
	for c in n.find_children("*", "Control", true, false):
		if c.get_meta("cmp", "") == tag and not c.is_queued_for_deletion():
			return c
	return null


func _release(at := Vector2.ZERO) -> InputEventMouseButton:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = false
	ev.position = at
	ev.global_position = at
	return ev


## What a finger at p would touch (the control the GUI picks).
func _hit(p: Vector2) -> Control:
	var ev := InputEventMouseMotion.new()
	ev.position = p
	ev.global_position = p
	get_viewport().push_input(ev, true)
	return get_viewport().gui_get_hovered_control()


## A Settings gear on screen that a tap would reach.
func _gear() -> Control:
	for c in app.find_children("*", "Control", true, false):
		if str(c.get_meta("cmp", "")).begins_with("settings") and c.is_visible_in_tree() and not c.is_queued_for_deletion():
			var h := _hit(c.get_global_rect().get_center())
			if h == c or (h and c.is_ancestor_of(h)):
				return c
			print("    gear %s covered by %s cmp=%s size=%s" % [c.get_path(), h.get_path() if h else "nothing", h.get_meta("cmp", "") if h else "", h.size if h else ""])
	return null


func _scenario(mode: String, k: int, route: String) -> void:
	var sc := "%s/k%d/%s" % [mode, k, route]
	await _fresh_app()
	# Launch: Play > New Game > (mode pick) > the mode
	app.get_children().filter(func(c): return c is WelcomeScreen)[0].get_node("Actions/Play").gui_input.emit(_release())
	await _frames(2)
	_classic_mode()._on_pressed("NewGame")
	await _frames(3)
	for c in app.get_children().filter(func(c): return c is ConfirmDialog and not c.is_queued_for_deletion()):
		c.get_node("Window/Content/Buttons/Yes").gui_input.emit(_release())
	await _until(func(): return _windows().any(func(c): return c is ModePick))
	var mp: Array = _windows().filter(func(c): return c is ModePick)
	if mp.is_empty():
		_note("no mode pick after New Game", sc + " [" + _sig() + "]")
		return
	mp[0]._pick(mode)
	await _frames(10)
	for i in k:
		await _step()
	var before := _sig()
	var old := {}
	for c in app.find_children("*", "Control", true, false):
		old[c.get_instance_id()] = true
	var old_wins := _windows()
	print("%s  before: %s" % [sc, before])
	# Leave.
	match route:
		"back":  # Android Back, a few times
			for i in 6:
				app.back()
				await _frames(10)
			print("%s  after Back x6: %s" % [sc, _sig()])
			if _windows().size() > 0:
				_note("Back x6 leaves windows open: " + _names(_windows()), sc)
			return
	var gear := _gear()
	if gear == null:
		_note("no reachable Settings gear", sc + " [" + before + "]")
		app.open_settings()  # go on as if it were
	else:
		App._tap(gear)
	await _frames(3)
	var sw: Array = app.find_children("*", "SettingsWindow", true, false)
	if sw.is_empty():
		_note("the gear opened no Settings", sc)
		return
	if route == "reset":
		sw[0]._on_pressed("Reset")
		await _frames(3)
		var cd: Array = app.find_children("*", "ConfirmDialog", true, false).filter(func(c): return not c.is_queued_for_deletion())
		cd.back().get_node("Window/Content/Buttons/Yes").gui_input.emit(_release())
	else:
		sw[0]._on_pressed("Home")
		await _frames(3)
		var ws: Array = app.get_children().filter(func(c): return c is WelcomeScreen and not c.is_queued_for_deletion())
		if ws.is_empty():
			_note("Home showed no title screen", sc)
			return
		var hit := _hit(ws[0].get_node("Actions/Play").get_global_rect().get_center())
		if hit == null or not (ws[0] == hit or ws[0].is_ancestor_of(hit)):
			_note("title screen's Play is covered by " + (str(hit.get_path()).get_file() if hit else "nothing"), sc)
		ws[0].get_node("Actions/Play").gui_input.emit(_release())
		await _frames(2)
		var cm := _classic_mode()
		if cm == null:
			_note("Play opened no Play menu", sc)
			return
		if route == "home_continue":
			cm._on_pressed("Continue")
			await _frames(60)
			var after := _sig()
			print("%s  after Continue: %s" % [sc, after])
			if app.get_children().any(func(c): return c is WelcomeScreen and not c.is_queued_for_deletion()):
				_note("Continue left the title screen up", sc)
			if int(Game.state.get("visits", 0)) == 0 and Game.state.get("mode") != null and not Draft.on(Game.state) and k > 3:
				pass
			return
		cm._on_pressed("NewGame")
		await _frames(3)
		var cd2: Array = app.get_children().filter(func(c): return c is ConfirmDialog and not c.is_queued_for_deletion())
		if not cd2.is_empty():
			cd2.back().get_node("Window/Content/Buttons/Yes").gui_input.emit(_release())
	await _until(func(): return _windows().any(func(c): return c is ModePick), 900)
	await _frames(20)
	# The new game's opening: only the mode pick should be up.
	var now := _windows()
	var stale := now.filter(func(c): return old.has(c.get_instance_id()))
	if not stale.is_empty():
		_note("old windows survive New Game: " + _names(stale), sc + " [" + before + "]")
	var extra := now.filter(func(c): return not old.has(c.get_instance_id()) and not c is ModePick)
	if not extra.is_empty():
		_note("new game opening shows extra: " + _names(extra), sc + " [" + before + "]")
	if not now.any(func(c): return c is ModePick):
		_note("no mode pick after leaving", sc + " [" + _sig() + "]")
	if app.tutorial.running() or QuickRules.running():
		_note("a tutorial still running after leaving", sc)
	if is_instance_valid(app.panel_node) and old.has(app.panel_node.get_instance_id()):
		_note("old panel still open: " + app.panel, sc)
	# Then a different mode, a few steps: is it that mode, and nothing of the old run?
	var next: String = MODES[(MODES.find(mode) + 1) % MODES.size()]
	for c in now.filter(func(c): return c is ModePick):
		c._pick(next)
	await _frames(10)
	for i in 4:
		await _step()
	var late := _windows().filter(func(c): return old.has(c.get_instance_id()))
	if not late.is_empty():
		_note("old windows still there in the next run: " + _names(late), sc)
	var want_draft := next == "draft"
	if Draft.on(Game.state) != want_draft or (next in ["classic", "hard", "zen"] and Game.state.get("mode") not in [null, next]):
		_note("next run is the wrong mode (%s, wanted %s)" % [Game.state.get("mode"), next], sc + " [" + _sig() + "]")
	print("%s  next %s: %s" % [sc, next, _sig()])


func _classic_mode() -> ClassicMode:
	for c in app.get_children():
		if c is ClassicMode and not c.is_queued_for_deletion():
			return c
	return null
