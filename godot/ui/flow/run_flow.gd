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


## New Game (restartRun() / startNewRun()): the finished run goes into
## History; a fresh run waits on the bare map: the Elementia logo, the
## mode, its how-to-play slides (the first New Game: Quick Rules instead;
## guided: the Guided Tutorial), then the capstone is chosen (playClassicIntro()).
func new_game(guided := false) -> void:
	app.end_run()
	app._opening = true
	var logo := TextureRect.new()  # #introLogo: bounces in, a second on screen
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
		var choose := func():  # the modes once a normal game is done (MECHANICS.md); tutorials play Classic
			if Progress.finished_classic():
				ModePick.ask(app, mode_picked)
			else:
				mode_picked("classic")
		if guided:  # the Guided Tutorial (Professor Mouse): out of the menus for now (the user, 2026-11-27); tests start it here
			_start_mode()
			app.tutorial.start()
		elif not Progress.prefs.get("tutorialSeen"):  # a brand new player: Quick Rules, then this game (the user, 2026-11-27: no choice)
			Progress.prefs.tutorialSeen = true
			Progress.save_all()
			QuickRules.begin(app, _start_mode)
		else:
			choose.call())


## A mode chosen: the game in brief first, every game until hidden (step 25);
## not for Draft & Craft or Missions, other games (the user, 2026-12-04).
func mode_picked(mode: String) -> void:
	if mode in ["draft", "race", "mission"]:
		_start_mode(mode)
	else:
		HowToPlay.play(app, _start_mode.bind(mode))


## The picked mode's own start: Draft & Craft's packs, the missions' list, or
## the capstone choice.
func _start_mode(mode := "classic") -> void:
	if mode == "mission":
		app._opening = true
		MissionsWindow.show_on(app)
		return
	if mode == "race":  # the ghosts to race, or Create a Ghost (MECHANICS.md "F12")
		HistoryWindow.show_ghosts(app)
		return
	if mode == "draft":
		app._opening = false
		Game.start_draft()
		return
	var c := CapstoneChoice.make()
	c.mode = mode
	c.size = app.size
	app.add_child(c)


## A Ghost Race against g ({}: Create a Ghost); the run before ends first (Rematch, the ghost list).
func race(g := {}, nick := "") -> void:
	app.end_run()
	app._opening = false
	Game.start_draft(true, g, nick)


## A mission's curtain, its name and goal on it.
func start_mission(id: String) -> void:
	app._opening = false
	var m := Missions.by_id(id)
	Shutter.play(app, m.name, "%s in %d turns!" % [Missions.goal(m, false), Missions.limit(m)], func():
		Game.start_mission(id)
		app.close_panel(), "MISSION")  # after it: closing one over an ended run brings its end back


## A mission's end: its stars (once the last craft's card is away), or out of turns.
func _mission_end() -> void:
	var s := Game.state
	var m := Missions.of(s)
	var won := int(s.get("missionStars", 0))
	if won > 0:
		await get_tree().create_timer(1.8).timeout
		while is_inside_tree() and app.window_open():
			await get_tree().create_timer(0.4).timeout
	if not is_inside_tree() or not is_same(Game.state, s):
		return
	var again := func(): start_mission(m.id)
	var list := func():
		app.end_run()
		_start_mode("mission")
	if won > 0:
		app.craft_flow._confetti()
		ConfirmDialog.ask(app, "%s\nYou did it in %d turn%s!%s" % ["{⭐}".repeat(won), int(s.visits), "" if int(s.visits) == 1 else "s",
			"" if won == 3 else "\n%d or fewer earns %d stars." % [int(m.turns[2 - won]), won + 1]], list,
			{"title": "Mission Complete!", "yes_text": "Missions", "no_text": "Try Again", "on_no": again})
	else:
		ConfirmDialog.ask(app, "You ran out of turns.\nThe dice will be the same next time!", again,
			{"title": "So Close!", "yes_text": "Try Again", "no_text": "Missions", "on_no": list})
