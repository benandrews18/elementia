## The redraw budget (review 2026-11-27, fix 6): one state change with each
## screen and panel open, on a late-run save (tests/fixtures/late_run.json),
## best of 5; then opening and closing the two biggest (the user, 2026-12-12),
## the slowest frame of it: a screen that builds all its rows at once shows
## here. A budget about twice the desktop time when it was set: a
## phone is 3-5x slower, so a rebuild that grows past it shows as a stutter.
## Run by tools/check.py full.
extends Node

const TAP_MS := 30.0  # a check's hand: picking a card
const CHECK_MS := 20.0  # a check's whole mat drawn again (its cards, chips and hand are kept)
const CARD_MS := 10.0  # a station's shop: a card onto the Crafting Bench
const OPEN_MS := {"codex": 60.0, "drawer": 80.0}  # 182 and 88 ms when every row was built at once
const CLOSE_MS := 25.0
const DRAFT_MS := {"choices": 30.0, "choice tap": 30.0, "card taken": 30.0, "next stations": 20.0, "board": 90.0}  # Draft & Craft's steps, each the slowest of 3 (review 2026-12-14: the board was 250, a card 60)
const BUDGET_MS := {"map": 20.0, "station": 40.0, "drawer": 15.0, "market": 35.0, "todo": 20.0, "codex": 35.0}


func _ready() -> void:
	await get_tree().process_frame
	Progress.autosave = false
	Game.load_snapshot(JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/late_run.json")))
	var app := App.make()
	app.size = Vector2(390, 844)
	add_child(app)
	await get_tree().process_frame
	var failed := 0
	for where in ["map", "drawer", "market", "todo", "codex", "station"]:
		if where == "station":
			app.close_panel()
			Game.ctx.current = Game.state.lastStation
			Game.ctx.screen = "station"
			Game.state_changed.emit()
		elif where != "map":
			app.open_panel(where)
		await get_tree().process_frame
		var best := 1e9
		for i in 5:
			var t := Time.get_ticks_usec()
			Game.state_changed.emit()
			best = minf(best, (Time.get_ticks_usec() - t) / 1000.0)
			await get_tree().process_frame
		var ok: bool = best <= BUDGET_MS[where]
		failed += 0 if ok else 1
		print("%s  %s %.1f ms (budget %.0f, %d nodes)" % ["ok  " if ok else "FAIL", where, best, BUDGET_MS[where], get_tree().get_node_count()])
	for where in OPEN_MS:
		app.close_panel()
		await get_tree().process_frame
		var slow := [0.0, 0.0]
		for i in 2:  # opening, closing
			var t := Time.get_ticks_usec()
			if i == 0:
				app.open_panel(where)
			else:
				app.close_panel()
			for f in 30:
				await get_tree().process_frame
				slow[i] = maxf(slow[i], (Time.get_ticks_usec() - t) / 1000.0)
				t = Time.get_ticks_usec()
		var fine: bool = slow[0] <= OPEN_MS[where] and slow[1] <= CLOSE_MS
		failed += 0 if fine else 1
		print("%s  %s opens %.1f ms (budget %.0f), closes %.1f ms (budget %.0f)" % ["ok  " if fine else "FAIL", where, slow[0], OPEN_MS[where], slow[1], CLOSE_MS])
	# A shop card tapped, then put back: only its ring and the bench change.
	var shop: Array = StationScreen.shop_entries(StationScreen.here()).filter(func(e): return not Game.state.items.has(e.name))  # an owned one opens nothing
	app.open_card(shop[0].name)
	await get_tree().process_frame
	var best_card := 1e9
	for i in 5:
		var t := Time.get_ticks_usec()
		app.open_card(shop[(i + 1) % 2].name)
		best_card = minf(best_card, (Time.get_ticks_usec() - t) / 1000.0)
		await get_tree().process_frame
	failed += 0 if best_card <= CARD_MS else 1
	print("%s  shop card tap %.1f ms (budget %.0f)" % ["ok  " if best_card <= CARD_MS else "FAIL", best_card, CARD_MS])
	app.open_card("")
	# A check's hand: a tap picking a card (review 10, the user 2026-11-28: the
	# hand's cards are kept between taps, not rebuilt).
	Game.ctx.challengeTest = true
	Game.state.hand = Hand.deal(Game.state)
	app.close_panel()
	app.open_panel("drawer")
	await get_tree().process_frame
	var dm := app.panel_node as DisplayMatScreen
	var nm: String = Game.state.hand.hand[0]
	dm.hand._lift(nm)  # the lifted card's first build
	dm.hand._lift(nm)
	await get_tree().process_frame
	var best_tap := 1e9
	for i in 5:
		var t := Time.get_ticks_usec()
		dm.hand._lift(nm)
		dm.hand._lift(nm)
		best_tap = minf(best_tap, (Time.get_ticks_usec() - t) / 2000.0)
		await get_tree().process_frame
	var tap_ok := best_tap <= TAP_MS
	failed += 0 if tap_ok else 1
	print("%s  check tap %.1f ms (budget %.0f)" % ["ok  " if tap_ok else "FAIL", best_tap, TAP_MS])
	var best_check := 1e9
	for i in 5:
		var t := Time.get_ticks_usec()
		Game.state_changed.emit()
		best_check = minf(best_check, (Time.get_ticks_usec() - t) / 1000.0)
		await get_tree().process_frame
	failed += 0 if best_check <= CHECK_MS else 1
	print("%s  check redraw %.1f ms (budget %.0f)" % ["ok  " if best_check <= CHECK_MS else "FAIL", best_check, CHECK_MS])
	failed += await _draft(app)
	print("perf: PASS" if failed == 0 else "perf: %d over budget" % failed)
	get_tree().quit()


## Draft & Craft late in a run: the steps the player waits on.
func _draft(app: App) -> int:
	Game.ctx.erase("challengeTest")
	app.close_panel()
	Game.start_draft()
	var s := Game.state
	Draft.begin(s, s.draft.opts[0])
	while Draft.phase(s) == "packs":
		DraftPacks.open_start_pack(s)
	for n in Draft.pick_some(DraftPacks.pool(s, DraftPacks.PLAIN), 18):
		Draft.add_card(s, n)
	s.elements = {"metal": 30.0, "organic": 30.0, "reactive": 30.0, "earth": 30.0}
	s.draft.n = 12
	Draft.set_round(s)
	s.mat = []
	for n in s.items:
		if Mat.fits(Mat.on_mat(s) + [Mat.card(s, n)], Mat.stage(s)):
			s.mat.append(n)
	s.draft.phase = "cards"
	app.open_panel("drawer")
	app.draft_flow.process_mode = Node.PROCESS_MODE_DISABLED  # a card taken goes no further
	var dm := app.panel_node as DisplayMatScreen
	var slow := {}
	var time := func(what: String, step: Callable) -> void:
		var t := Time.get_ticks_usec()
		step.call()
		slow[what] = maxf(slow.get(what, 0.0), (Time.get_ticks_usec() - t) / 1000.0)
	for i in 4:
		if i == 1:
			slow.clear()  # the first time's loading is done ahead in the game (DraftFlow.warm())
		s.draft.phase = "cards"
		s.draft.opts = Draft.pick_some(DraftPacks.pool(s, DraftPacks.PLAIN), 3)
		dm.playing = false
		time.call("choices", dm._redraw)
		for f in 20:
			await get_tree().process_frame
		dm.choice = s.draft.opts[0]
		time.call("choice tap", dm._redraw)
		time.call("card taken", dm.draft.take_choice)
		await get_tree().create_timer(0.8).timeout
		time.call("board", func(): DraftBoard.show_on(app).queue_free())
		for d: StationDisplay in DraftStations.displays(s).values():
			for f in 5:
				time.call("next stations", d.step)
	var failed := 0
	for what in DRAFT_MS:
		var ok: bool = slow.get(what, INF) <= DRAFT_MS[what]
		failed += 0 if ok else 1
		print("%s  draft: %s %.1f ms (budget %.0f)" % ["ok  " if ok else "FAIL", what, slow.get(what, INF), DRAFT_MS[what]])
	return failed
