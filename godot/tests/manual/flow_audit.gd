## Quitting the app at any step, for each mode: play k steps, the save goes
## to JSON and back as a relaunch would, then Continue and n more steps. Lists
## runs that lost something on the way or that stop moving on.
## `--only edges,<mode>`: leaving at an awkward moment, and the Combo Lab's exits.
## `--only shop`: a relaunch in each of the Station Shop's screens.
##   G --headless --path godot --quit-after 400000 res://tests/manual/flow_audit.tscn -- --only draft [--steps 2,7]   (--fixed-fps 60: as fast as it can)
extends "res://tests/manual/restart_audit.gd"

const AFTER := 10


func _ready() -> void:
	Progress.autosave = false
	Progress.prefs.tutorialSeen = true
	Engine.time_scale = 8.0
	get_window().size = Vector2i(390, 844)
	seed(3)
	var args: Dictionary = load("res://tests/shots/shot.gd")._args()
	var steps: Array = STEPS if not args.has("steps") else Array(args.steps.split(",")).map(func(x): return int(x))
	var only: String = args.get("only", "")
	if only == "shop":
		await _shop()
	elif only.begins_with("edges"):
		await _edges(only.get_slice(",", 1), steps)
	else:
		for mode in MODES if only == "" else only.split(","):
			for k in steps:
				await _reload(mode, k)
	print("\n== FINDINGS ==")
	for f in found:
		print("%s  (%d)  e.g. %s" % [f, found[f].size(), ", ".join(found[f].slice(0, 4))])
	print("flow_audit: DONE")
	get_tree().quit(0)


func _begin(mode: String, k: int) -> void:
	await _fresh_app()
	app.clear_windows()
	app.run_flow._start_mode(mode)
	await _frames(10)
	for i in k:
		await _step()


## As a relaunch: only the saved state is left (Progress.load_all()), the title screen over it.
func _relaunch() -> void:
	var saved = JSON.parse_string(JSON.stringify(Game.state))
	saved.saveVersion = SaveUpgrade.VERSION  # Progress.flush()'s stamp
	var at = Progress.prefs.get("atStation")
	app.queue_free()
	await _frames(3)
	Game.ctx = Game.fresh_ctx()
	Game.state = Game.fresh_state()
	Game.state.merge(SaveUpgrade.upgrade(saved), true)
	Progress.prefs.atStation = at
	Game.resume()
	HandView.deal_at = 0  # as a fresh start
	app = App.make()
	add_child(app)
	app.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	app.show_welcome()
	await _frames(20)


func _title() -> WelcomeScreen:
	for c in app.get_children():
		if c is WelcomeScreen and not c.is_queued_for_deletion():
			return c
	return null


func _over_title() -> String:
	var t := _title()
	return "" if t == null else _names(_windows().filter(func(c): return c != t and c.get_index() > t.get_index() and c != app.mouse))


func _reload(mode: String, k: int) -> void:
	var sc := "%s/k%d" % [mode, k]
	await _begin(mode, k)
	var before := _sig()
	var had: Dictionary = Game.state.duplicate(true)
	await _relaunch()
	if _over_title() != "":
		_note("something opens over the title after a relaunch: " + _over_title(), sc + " [" + before + "]")
	if _title() == null:
		_note("no title after a relaunch", sc)
		return
	for key in ["visits", "items", "emptyElements", "ended"]:
		if JSON.parse_string(JSON.stringify(had.get(key))) != JSON.parse_string(JSON.stringify(Game.state.get(key))):
			_note("%s changed by a relaunch" % key, "%s %s -> %s" % [sc, had.get(key), Game.state.get(key)])
	_title()._leave()  # Continue's own steps: with autosave off it sees no save file and would start a new run
	await _frames(60)
	print("%s  before: %s\n    after relaunch + Continue: %s" % [sc, before, _sig()])
	var seen := {}
	for i in AFTER:
		await _step()
		seen[_sig() + str(Game.state.get("mat")) + str(Game.state.get("items", []).size()) + str(Game.state.get("draft", {}))] = true
	if seen.size() <= 2:
		_note("stands still after a relaunch", sc + " [" + _sig() + "]")


func _shop() -> void:
	var opens := {"shop": func(_s): pass, "badges": DraftShop.open_badges, "sell": DraftShop.open_sale, "craft": DraftShop.open_craft, "upgrade": DraftShop.open_upgrade,
		"cards": func(s): DraftPacks.choose_pack(s, s.draft.opts[0].name)}
	for want: String in opens:
		await _begin("draft", 0)
		for i in 60:
			if Draft.phase(Game.state) == "shop" and _windows().is_empty():
				break
			await _step()
		for n in ["Glass", "Furnace", "Clock", "Tree", "Water"]:
			if not Game.state.items.has(n):
				Game.state.items.append(n)
		Game.state.elements = {"organic": 9.0, "reactive": 9.0, "earth": 9.0, "metal": 9.0}
		Game.draft_do(opens[want])
		await _frames(30)
		var before := _sig()
		await _relaunch()
		_title()._leave()
		await _frames(60)
		print("%s  before: %s\n    after relaunch + Continue: %s" % [want, before, _sig()])
		if Draft.phase(Game.state) != want or app.hub.face != before.get_slice("face=", 1).get_slice(" ", 0):
			_note("another screen after a relaunch", want)
		app.panel_node.draft._to_shop() if want != "shop" else app.panel_node.draft.leave_shop()
		await _frames(90)
		if (Draft.phase(Game.state) == "shop") == (want == "shop"):
			_note("no way out of it after a relaunch", want + " [" + _sig() + "]")


func _edges(mode: String, steps: Array) -> void:
	if mode == "lab":
		await _exits()
		return
	# Leaving to the title, or opening Settings, on every step: what shows up over it later?
	for k in steps:
		for how in ["home", "settings"]:
			await _begin(mode, k)
			_step()  # not waited for: a moment into it
			await _frames(4)
			var at := _sig()
			if how == "home":
				app.show_welcome()
			else:
				app.open_settings()
			await _frames(2)
			var top: Control = app.get_children().filter(func(c): return (c is WelcomeScreen or c is SettingsWindow) and not c.is_queued_for_deletion()).back()
			await _frames(100)
			if not is_instance_valid(top) or top.is_queued_for_deletion():
				_note("%s closed by itself" % how, "%s/k%d [%s]" % [mode, k, at])
				continue
			var over := _windows().filter(func(c): return c != top and c != app.mouse and c.get_index() > top.get_index())
			if not over.is_empty():
				_note("%s over the %s" % [_names(over), "title" if how == "home" else "Settings"], "%s/k%d [%s]" % [mode, k, at])


func _exits() -> void:
	# The Combo Lab from the title, with no run, then left again.
	await _fresh_app()
	_title()._open("lab")
	await _frames(20)
	app.lab_flow.close_combo_lab()
	await _frames(20)
	print("lab, no run, exit: title=%s %s" % [_title() != null, _sig()])
	var near: Array = Data.t("STATION_BY_NAME").keys().filter(func(n): return app.can_travel_to(n))
	for i in 4:
		app.on_hub("home")
		await _frames(20)
	print("    stations to travel to: %d; the middle button tapped 4 times: %s" % [near.size(), _sig()])
	# ... with a run.
	await _begin("classic", 9)
	app.show_welcome()
	await _frames(5)
	_title()._open("lab")
	await _frames(20)
	app.lab_flow.close_combo_lab()
	await _frames(20)
	print("lab, a run, exit: title=%s %s" % [_title() != null, _sig()])
	# New Game, then the mode pick closed: is the old run still there?
	await _begin("classic", 9)
	print("before New Game: " + _sig())
	app.show_welcome()
	await _frames(5)
	app.run_flow.new_game()
	await _until(func(): return _windows().any(func(c): return c is ModePick))
	for c in _windows():
		if c is ModePick:
			c._pick("")
	await _frames(20)
	print("New Game, mode pick closed: title=%s %s" % [_title() != null, _sig()])


## A step that gets through a whole run: the activities tapped, a card played while a challenge has
## plays left, every window's own way on.
func _step() -> void:
	var wins := _windows()
	var w: Control = wins.back() if not wins.is_empty() else null
	if w is RollPopup:
		for st in w.offer:
			var t := _meta(w, "station:" + st)
			if t:
				t.gui_input.emit(_release())
				await _frames(12)
		app.on_hub("home")
	elif w is DraftBoard:
		if w.find_children("*", "StationPick", true, false).is_empty():
			w._tap()
		else:
			_meta(w, "station:" + Game.state.draft.opts[0]).gui_input.emit(_release())
	elif w is StationGives:
		w.find_child("Go", true, false).gui_input.emit(_release())
	elif w is CardPrize:
		w._take()
	elif w is Showdown:
		for b in w.find_children("*", "BaseButton", true, false):
			if b.is_visible_in_tree():
				b.pressed.emit()
	elif w is OrderInfo:
		w._away()
	elif w is LockInReward:
		w._done()
	elif w is MatExpand or w is UnlockReveal or w is GalacticReveal:
		await _frames(30)
		w._gui_input(_release())
	elif w is CollectionFound:
		App._tap(w.find_child("Add", true, false))
	elif w is ParchDialog and not w is ConfirmDialog and not w is MissionsWindow:
		w.close()
	elif w is ConfirmDialog:
		w.find_child("Yes", true, false).gui_input.emit(_release())
	elif w == null and app.hand_mat() and not app.hand_mat().playing and not Game.check_hand().hand.is_empty():
		var mat := app.hand_mat()
		mat.picks.clear()
		mat.picks.append(Game.check_hand().hand[0])
		if Hand.gain(Game.state, Game.ctx, mat.picks.duplicate()) == null:
			app.check_flow.hand_lock_in()
		else:
			mat.hand.hand_play()
	elif w == null and app.panel_node is DisplayMatScreen and app.panel_node.draft.choosing() and not app.panel_node.playing:
		_choose(app.panel_node)
	elif w == null and app.screen is StationScreen and Game.state.get("rolledHere") and not app.hand_mat() and _craft_one():
		pass
	else:
		await super()
		return
	await _frames(25)


## Crafts something that can be made here; false when nothing can.
func _craft_one() -> bool:
	for n in Data.t("STATION_SHOP")[Game.ctx.current]:
		if not Catalog.owns(Game.state, n) and Game.craft_paying(n, Game.suggest_suit_picks(n)):
			return true
	return false


## The first choice on the mat that can be paid for; else Pass.
func _choose(mat: DisplayMatScreen) -> void:
	if not mat.draft.selling():
		for c in mat.find_children("*", "Control", true, false):
			var id: String = str(c.get_meta("cmp", ""))
			if not id.begins_with("choice:") or id.get_slice(":", 1) in ["take", "pass", "big", "spot", "title", "reroll"]:
				continue
			mat.choice = id.trim_prefix("choice:")
			if mat.draft.swapping():
				mat.swap_out = Badges.held(Game.state)[0]
			if mat.draft.chosen():
				break
			mat.choice = ""
	if mat.draft.chosen():
		mat.draft.take_choice()
		for c in app.get_children().filter(func(c): return c is CapConfirm and not c.is_queued_for_deletion()):  # which element pays: the one in place
			c.pressed.emit("Activate")
	else:
		app.draft_flow.draft_skip()
