## A run's start (New Game, the mode, the capstone choice, missions) and its
## end screens.
class_name RunFlow
extends Node

@onready var app: App = get_parent()


## The end screen, once per ending (game over, Run Complete, then an
## Overtime ending); crafting everything ends the run here.
func _maybe_end() -> void:
	var s := Game.state
	if app.market_playing:  # the end waits for the Market's own moment
		return
	var key := "ended" if s.get("ended") or s.get("craftedEverything") else ("complete" if s.get("runComplete") and int(s.visits) <= int(Data.t("RUN_COMPLETE_VISIT")) else "")  # on in Overtime: no second one after a relaunch
	if key == "" or key == Game.ctx.get("endShown", ""):
		return
	Game.ctx.endShown = key
	var party: bool = key == "complete" or (s.get("craftedEverything") and not s.get("ended"))
	if s.get("craftedEverything") and not s.get("ended"):
		s.ended = true
		Game._changed.call_deferred()  # not inside this state_changed handler
	_show_end.call_deferred(party)


func _show_end(party: bool) -> void:
	if get_tree().paused:  # a menu opened meanwhile: once it closes
		Game.ctx.endShown = ""
		return
	if Game.state.get("mode") == "mission":
		_mission_end()
		return
	var e := EndGame.make()
	e.size = app.size
	if Draft.on(Game.state):  # over the board (the user, 2026-12-19); it goes with the results
		var on: Array = app.get_children().filter(func(c): return c is DraftBoard and not c.is_queued_for_deletion())
		var board: DraftBoard = on[0] if not on.is_empty() else DraftBoard.show_on(app)
		e.tree_exited.connect(func(): if is_instance_valid(board): board.queue_free())
	app.add_child(e)
	if party or Draft.on(Game.state) and Game.state.draft.get("won"):
		app.craft_flow._confetti()


## New Game: the mode pick once the modes are open (the run before goes on
## until one is started: closing the pick loses nothing), else straight in: Classic,
## the first time Quick Rules before it (guided: the Guided Tutorial).
func new_game(guided := false) -> void:
	if guided:  # Professor Mouse: out of the menus for now (the user, 2026-11-27); tests start it here
		_open_game(func():
			_start_mode()
			app.tutorial.start())
	elif not Progress.prefs.get("tutorialSeen"):  # a brand new player: Quick Rules, then this game (the user, 2026-11-27: no choice)
		_open_game(func():
			Progress.prefs.tutorialSeen = true
			Progress.save_all()
			QuickRules.begin(app, _start_mode))
	elif Progress.modes_open():
		ModePick.ask(app, mode_picked)
	else:
		mode_picked("classic")


## "Start a new run?" (the title's New Game, Settings' Reset), then yes.
func ask_new_game(on: Control, yes: Callable) -> void:
	var line := "Start a new run?"
	if Game.state.get("mode") == "mission":
		line = "Leave this mission and start a new run?"
	elif int(Game.state.get("visits", 0)) > 0:
		line = "Start a new run? This one goes to History."
	ConfirmDialog.ask(on, line, yes)


## The run before goes into History; a fresh one waits on the bare map while
## the Elementia logo shows, then `then`.
func _open_game(then: Callable) -> void:
	app.dip()
	app.end_run()
	app.opening = true
	var logo := TextureRect.new()  # the logo: bounces in, a second on screen
	logo.texture = load("res://assets/banners/elementia-logo.webp")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.size = Vector2(app.size.x * 0.9, app.size.x * 0.9 * 0.55)
	logo.position = (app.size - logo.size) / 2 - Vector2(0, HubBar.H / 2)
	logo.pivot_offset = logo.size / 2
	logo.scale = Vector2(0.6, 0.6)
	logo.modulate.a = 0
	logo.mouse_filter = Control.MOUSE_FILTER_STOP
	app.add_child(logo)
	var tw := logo.create_tween()
	tw.tween_property(logo, "modulate:a", 1.0, 0.2)
	tw.parallel().tween_property(logo, "scale", Vector2(1.05, 1.05), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(logo, "scale", Vector2.ONE, 0.15)
	tw.tween_interval(0.5)
	tw.tween_property(logo, "modulate:a", 0.0, 0.2)
	tw.tween_callback(func():
		logo.queue_free()
		then.call())


## The modes just opened (Progress.modes_open()): said once, on a quiet map
## (the user, 2026-12-20).
func _modes_news() -> void:
	if not is_inside_tree() or get_tree().paused or Game.ctx.get("demo") or Game.ctx.get("comboLab") or Game.state.get("ended"):
		return
	if Progress.modes_open() and Progress.prefs.get("modesNews") and app.screen is MapScreen and app.panel == "" and not app.window_open() and not app.tutorial.running():
		ModesOpen.show_on(app)


## A mode chosen: the game in brief first, every game until hidden (step 25);
## not for Draft & Craft or Missions, other games (the user, 2026-12-04).
## Missions and ghosts: their list first, the run before ends when one is started.
func mode_picked(mode: String) -> void:
	if mode in ["race", "mission"]:
		_start_mode(mode)
	elif mode in ["draft", "quick"]:
		_open_game(_start_mode.bind(mode))
	else:
		_open_game(func(): HowToPlay.play(app, _start_mode.bind(mode)))


## The picked mode's own start: Draft & Craft's packs, the missions' list, or
## the capstone choice.
func _start_mode(mode := "classic") -> void:
	if mode == "mission":
		app.opening = true
		MissionsWindow.show_on(app)
		return
	if mode == "race":  # the ghosts to race, or Create a Ghost (MECHANICS.md "F12")
		HistoryWindow.show_ghosts(app)
		return
	if mode in ["draft", "quick"]:
		app.opening = false
		Game.start_draft(false, {}, "", mode == "quick")
		return
	var c := CapstoneChoice.make()
	c.mode = mode
	c.size = app.size
	app.add_child(c)


## A Ghost Race against g ({}: Create a Ghost); the run before ends first (Rematch, the ghost list).
func race(g := {}, nick := "", quick := false) -> void:
	app.end_run()
	app.opening = false
	Game.start_draft(true, g, nick, quick)


## A mission's curtain, its name and goal on it.
func start_mission(id: String) -> void:
	if not (Game.state.get("mode") == "mission" and Game.state.get("ended")):  # another run was still on
		app.dip()
		app.end_run()
	app.opening = false
	var m := Missions.by_id(id)
	Shutter.play(app, m.name, "%s in %d turns!" % [Missions.goal(m, false), Missions.limit(m)], func():
		Game.start_mission(id)
		app.close_panel(), "MISSION")  # after it: closing one over an ended run brings its end back


## A mission's end: its stars (once the last craft's card is away), or out of turns.
func _mission_end() -> void:
	var s := Game.state
	var won := int(s.get("missionStars", 0))
	if won > 0:
		await get_tree().create_timer(1.8, false).timeout
		while is_inside_tree() and app.window_open():
			await get_tree().create_timer(0.4, false).timeout
	if not is_inside_tree() or not is_same(Game.state, s):
		return
	if won > 0:
		app.craft_flow._confetti()
	var e := EndGame.make()  # the results, as every mode's (its stars, Next Mission / Try Again)
	e.size = app.size
	app.add_child(e)
