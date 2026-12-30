## Plays a whole run through the screens (App and its hub), the way a player
## taps: roll, craft what's craftable, go to the map, pick a reachable
## station, travel (locking in on check turns), until the run is over.
## Checks the screens follow and nothing errors. Then the Final Score, the
## Market and the To-Do List, each from a fresh run.
##   G --headless --path godot --quit-after 20000 res://tests/ui_play.tscn [-- --only run|final_score|market|todo|cards|items|settings]
## Headless runs at a fixed frame rate, as fast as the PC allows (no window).
extends Node

var fails := 0
var balloon_done := false
var expansions := 0
var convert_done := false
var finished := {}  # section -> true once it ran to its end (a script error stops one quietly)



func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FAIL " + what)


func _ready() -> void:
	Progress.autosave = false
	Progress.prefs.hints = false  # no 💡 hints (the tips section turns them on)
	Progress.prefs.tutorialSeen = true  # New Game skips the first-play tutorial (its own section plays it)
	Progress.prefs.pinAsked = true  # a 📌 doesn't ask "Track it?" (the todo section asks)
	Engine.time_scale = 20.0  # the Lock-In count and fades, fast
	check(DisplayMatScreen.list_mode and DisplayMatScreen.collapsed, "the Inventory opens as a list, the mat minimised")
	DisplayMatScreen.list_mode = false  # the sections below are on the cards and the mat
	DisplayMatScreen.collapsed = false
	seed(7)
	get_window().size = Vector2i(390, 844)  # a phone: headless has no shape of its own
	var app := App.make()
	add_child(app)
	app.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var only: String = load("res://tests/shots/shot.gd")._args().get("only", "")
	var parts: Array = ["run", "final_score", "market", "todo", "cards", "items", "settings", "welcome", "quick", "pins", "tips", "tutorial", "layouts", "collections", "draft", "merge", "duel", "missions", "dev", "abilities"] if only == "" else Array(only.split(","))
	Progress.prefs.modesOpen = true  # no news of them over the other sections (_run plays till it shows)
	for part in parts:
		await call("_" + part, app)
	for part in parts:
		check(finished.has(part), "the %s section ran to its end (else a script error stopped it)" % part)
	print("ui_play: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	get_tree().quit(0 if fails == 0 else 1)


## The opening, then a whole run turn by turn, then the end screen.
func _run(app: App) -> void:
	# The opening: New Game, pick Coral Reef, confirm; the gift flies in and
	# the run starts at its station.
	Progress.prefs.hiddenTips = []
	Progress.prefs.modesOpen = false
	app.run_flow.new_game()
	await get_tree().process_frame
	await get_tree().process_frame  # its _process has run
	check(app._gear.is_visible_in_tree(), "New Game: the Settings gear over everything from the start")
	check(await _until(func(): return app.get_children().any(func(c): return c is CapstoneChoice)), "New Game: the logo, then the capstone choice")
	var pick: CapstoneChoice = app.get_children().filter(func(c): return c is CapstoneChoice)[0]
	check(Game.state.visits == 0 and app.screen is MapScreen, "the opening waits on the bare map")
	pick._confirm("Coral Reef")
	pick._start("Coral Reef", pick._card)
	# The opening (step 22b): the To-Do List over the bare map, one station
	# (where you start) with YOU ARE HERE; Start locked until something's tracked.
	check(await _until(func(): return app.panel == "todo" and app.home_face() == "start"), "the opening shows the To-Do List; Home reads Start")
	check(app.screen is MapScreen and app.screen._nodes().filter(func(n): return n.visible).size() == 1 and Game.ctx.tracked == null, "the map shows only the starting station; nothing tracked")
	check(app.hub.muted and app.get_node_or_null("StartLock") != null, "Start is locked, a line above it says why")
	check(_find_meta(app.panel_node, "todo:trackglow") != null, "the parts' Track buttons glow while nothing is tracked")
	TodoTray.detail = ""
	app.panel_node._redraw()
	app.on_hub("home")
	check(app.home_face() == "start" and app.screen is MapScreen, "a locked Start does nothing")
	check(TodoTray.detail == "Coral Reef" and _find_meta(app.panel_node, "todo:details") != null, "a locked Start opens the capstone's details again")
	var part: String = Catalog.needs_of(Catalog.entry("Coral Reef").reqs).items[0].name
	_find_meta(app.panel_node, "todo:track:" + part).gui_input.emit(_release())
	check(Game.ctx.tracked == part and not app.hub.muted, "tracking a part unlocks Start")
	app.on_hub("home")
	check(await _until(func(): return app.screen is StationScreen), "Start: the opening lands at a station")
	check(Game.ctx.current == Data.t("CORE_ITEM_STATION")["Coral Reef"] and Progress.is_pinned("Coral Reef"), "at Coral Reef's station, Coral Reef pinned")
	var ring := _find_meta(app, "suits:ring:organic")
	check(ring != null, "the suit counter shows its rings")
	if ring:  # the counter's ring: the suit's balloon with what you hold (the user, 2026-11-26)
		ring.gui_input.emit(_release())
		await get_tree().process_frame
		var sb: Array = app.get_children().filter(func(c): return c is SuitSpend and c.view_counts)
		var held := 0
		for sym in Data.t("SUIT_CORE_ELEMENTS")["organic"]:
			held += int(Catalog.count(Game.state, sym))
		var shown := 0
		for t in (_find_texts(sb[0]) if sb.size() == 1 else []):
			if t.begins_with("×"):
				shown += int(t.substr(1))
		check(sb.size() == 1 and app.panel == "" and _find_meta(sb[0], "suitview:title") != null and shown == held,
			"a suit ring's tap: its balloon, the exact counts held (not Convert)")
		if sb.size() == 1:  # a tap on another ring: its balloon at once (the user, 2026-12-13)
			var other := _find_meta(app, "suits:ring:metal")
			sb[0]._outside(other.get_global_rect().get_center())
			var now: Array = app.get_children().filter(func(c): return c is SuitSpend and not c.is_queued_for_deletion())
			check(now.size() == 1 and now[0].view_suit == "metal", "another suit's tap: straight to its balloon")
			now[0]._outside(other.get_global_rect().get_center())
			check(app.get_children().all(func(c): return not c is SuitSpend or c.is_queued_for_deletion()), "the same suit's tap closes it")
		for c in sb:
			c.queue_free()
	var turns := 0
	var rules_seen := false
	var tip_seen := false
	while not Game.state.get("ended") and not Game.state.get("runComplete") and turns < 60:
		turns += 1
		check(app.screen is StationScreen, "turn %d: at a station" % turns)
		check(app.home_face() == "roll", "turn %d: Home says Roll" % turns)
		app.on_hub("home")  # roll
		var pop: Array = app.get_children().filter(func(c): return c is RollPopup)
		check(pop.size() == 1 and app.home_face() == "gather" and pop[0].has_node("Gather"), "turn %d: the roll's window up, Home says Gather in its spotlight" % turns)
		if not pop.is_empty():
			for t in get_tree().get_processed_tweens():  # the reveal, done: Collect shows
				t.custom_step(10)
			app.on_hub("home")  # tap twice to gather
			check(pop[0].collecting and app.home_face() == "map", "turn %d: Gather collects, Home back to its own face" % turns)
		if not balloon_done:
			balloon_done = _craft_through_balloon(app)
		if not convert_done:
			convert_done = await _convert(app)
		for e in StationScreen.shop_entries(Game.ctx.current):
			if not Catalog.owns(Game.state, e.name) and Catalog.can_craft(Game.state, e) and Game.suit_cost_payable(e.name):
				Game.craft(e.name, Game.suggest_suit_picks(e.name))
		app.on_hub("home")  # map
		await get_tree().process_frame
		check(app.screen is MapScreen, "turn %d: on the map" % turns)
		if Progress.prefs.get("modesNews"):  # said on a quiet map: the roll's window and the crafted cards gone first
			await _until(func(): return not app.window_open())
			app.sync()
			await _until(func(): return not Progress.prefs.get("modesNews"))
			for c in app.get_children().filter(func(c): return c is ModesOpen):
				c.close()
		if turns == 1:
			check(app.screen._fresh.size() > 0, "the first trip to the map grows its neighbours (the opening didn't mark them seen)")
			await _until(func(): return not app.screen.is_processing())
			# Covered (a panel over the map), the reveal waits and nothing is seen yet.
			var here: String = Game.state.lastStation
			Game.state.mapSeen = Catalog.found_stations(Game.state, []).keys()
			app.open_panel("todo")
			app._screen_name = ""
			app.sync()
			for k in 5:
				await get_tree().process_frame
			check(not Game.state.mapSeen.has(Data.t("MAP_ADJ")[here][0]) and app.screen._pending.size() > 0, "a map under the To-Do List keeps its reveal for later")
			app.close_panel()
			check(await _until(func(): return not app.screen.is_processing()) and Game.state.mapSeen.has(Data.t("MAP_ADJ")[here][0]), "the reveal plays once the map is in view")
			await get_tree().create_timer(2.0).timeout
			var found := Catalog.found_stations(Game.state)
			var shown: Array = app.screen._nodes().filter(func(n): return n.visible).map(func(n): return n.station)
			check(shown.size() == found.size() and shown.size() > 1 and shown.size() < app.screen._nodes().size() and MapScreen.fresh_stations().is_empty() and Game.state.mapSeen.size() == found.size(),
				"leaving the first station: its neighbours found (paths grow, they bounce in, once), the rest still hidden")
		await _settle_market(app)  # a crafted Market square: its sequence and its "?" (Nice)
		if app.panel == "market":
			app.close_panel()
		if Game.state.get("finalCheckPending"):
			check(await _until(func(): return app.panel == "drawer" and not _busy(app)), "the Final Score shutter opens the mat")
			_dismiss(app)
			await _choose_deck(app)
			check(app.home_face() == "play" and Game.check_hand() != null, "the final check is played with a hand")
			app.check_flow.hand_lock_in()
			await _medal(app)
			check(await _until(func(): return Game.state.get("runComplete")), "the final count ends the run")
			break
		var options: Array = Data.t("MAP_NODE_POS").keys().filter(func(n): return app.can_travel_to(n))
		Game.ctx.selectedMapStation = options[randi() % options.size()]
		Game.state_changed.emit()
		if turns == 1:  # a tap on the map (not a station) puts the card away
			app.screen.gui_input.emit(_press(Vector2(5, 300)))
			app.screen.gui_input.emit(_release(Vector2(5, 300)))
			check(Game.ctx.selectedMapStation == null, "a tap on the map hides the station card")
			check(app.screen.get_children().any(func(c): return c.has_meta("dust")), "a tap on the map puffs dust")
			Tap._down = null  # the press is remembered: later test taps land elsewhere
			Game.ctx.selectedMapStation = options[0]
			Game.state_changed.emit()
		check(app.home_face() == "travel", "turn %d: Home says Travel" % turns)
		var check_turn := Catalog.is_mat_check_visit(Game.state)
		app.on_hub("home")  # travel
		if check_turn:
			check(await _until(func(): return app.panel == "drawer" and not _busy(app)), "turn %d: the shutter opens the mat" % turns)
			var rules: Array = app.get_children().filter(func(c): return c is MatRules)
			check(rules.size() == (0 if rules_seen else 1), "turn %d: the run's first check (only) opens the Display Mat rules" % turns)
			for r in rules:
				r.close()  # Got it: on to the check
			rules_seen = true
			if Orders.current(Game.state) != null and not tip_seen:
				var grew := func() -> bool:  # the mat grew this turn too: its window (which can open a moment later) first
					for c in app.get_children().filter(func(c): return c is MatExpand and not c.is_queued_for_deletion()):
						expansions += 1
						c.queue_free()
						c.on_done.call()
					return app.get_children().any(func(c): return c is ParchDialog and c.tip_id == "orderTip")
				check(await _until(grew), "turn %d: the first challenge: its tip first" % turns)
				for c in app.get_children().filter(func(c): return c is ParchDialog and c.tip_id == "orderTip"):
					c.close()
				tip_seen = true
			if Orders.current(Game.state) != null:
				check(await _until(func(): return app.get_children().any(func(c): return c is OrderInfo or c is MatExpand)), "turn %d: the challenge (or the expansion) shows" % turns)
			_dismiss(app)
			await _choose_deck(app)
		if app.panel == "drawer":
			var hd = Game.check_hand()
			check(hd != null and hd.hand.size() == mini(Hand.start(), hd.hand.size() + hd.deck.size()) and app.home_face() == "play" and app.hub.hand, "turn %d: check turn: a hand (up to %d), Play in the middle" % [turns, Hand.start()])
			check(Game.state.mat.size() == Util.get_or(Game.state, "matPlays", []).reduce(func(a, p): return a + p.size(), 0), "turn %d: the mat cleared for the check (only this check's plays on it)" % turns)
			# Play a card at a time while one fits (the hand refills), as a player would.
			var mat := app.hand_mat()
			while hd != null and mat != null and Game.check_hand() != null and not mat.playing:
				var fit: Array = hd.hand.filter(func(n): return Hand.gain(Game.state, Game.ctx, [n]) != null)
				if fit.is_empty():
					break
				mat.picks = [fit[0]]
				mat.hand.hand_play()
				for c in app.get_children():  # a collection the play found: its window first; Add
					if c is CollectionFound and not c.is_queued_for_deletion():
						c.get_node("Window/Content/Add").gui_input.emit(_release())
						await get_tree().process_frame
						await get_tree().process_frame
			if mat != null:
				mat.picks = []
			var final_chk: bool = Game.state.get("finalCheckPending") == true
			app.check_flow.hand_lock_in()
			var ask := app.get_children().filter(func(c): return c is ConfirmDialog)
			if final_chk:
				await _medal(app)
			elif not ask.is_empty():  # "your run ends here": yes
				check(Game.lock_in_ends_run(), "asked only when the Lock-In ends the run")
				ask[0].on_yes.call()
				ask[0].queue_free()
			else:  # the count, then the Bonus Dice window; Nice travels
				var reward := Orders.reward_for(Game.mat_score().total, Orders.check_round(Game.state))
				check(app.hub.greyed, "turn %d: Lock In greys while it counts" % turns)
				check(await _until(func(): return app.get_children().any(func(c): return c is LockInReward)), "turn %d: the Bonus Dice window opens" % turns)
				var dlg: LockInReward = app.get_children().filter(func(c): return c is LockInReward)[0]
				check(dlg.dice == mini(reward, 3) and dlg.unknown == (reward >= 4), "turn %d: shows the reward" % turns)
				var qm := dlg.get_node_or_null("MeterBar/Meter") as QuarkMeter
				check(qm != null and qm._passed == reward, "turn %d: the reward's quark meter shows the breakpoints passed" % turns)
				check(not app.hub.greyed, "turn %d: Lock In back to colour after the count" % turns)
				dlg._done()
				check(await _until(func(): return app.screen is StationScreen and app.panel == ""), "turn %d: the fade lands at the station" % turns)
				check(Game.state.get("hand") == null, "turn %d: the hand is gone after the check" % turns)
		await get_tree().process_frame
	check(Progress.prefs.get("modesOpen") == true and not Progress.prefs.get("modesNews"), "the modes opened on the way, and it was said")
	print("ui_play: %d turns, visits %d, %s, %d items, best mat %d" % [turns, Game.state.visits,
		"run complete" if Game.state.get("runComplete") else "game over" if Game.state.get("finalGameOver") else "?", Game.state.items.size(), Game.state.bestMatScore])
	check(Game.state.get("runComplete") or Game.state.get("finalGameOver"), "the run ended properly")
	check(balloon_done, "crafted something through the suit-spend balloon")
	check(convert_done, "converted through the Convert tray")
	check(Game.state.visits < 12 or expansions > 0, "the mat-expansion reveal showed")
	check(await _until(func(): return app.get_children().any(func(c): return c is EndGame)), "the end screen shows")
	# "Review my collection", then closing the mat: the end screen comes back.
	var shown := func(cls): return app.get_children().any(func(c): return is_instance_of(c, cls) and not c.is_queued_for_deletion())
	for c in app.get_children():
		if c is EndGame:
			c.queue_free()
	app.open_panel("drawer")
	app.close_panel()
	if Game.state.get("ended"):  # Run Complete: Overtime goes on, no end screen again
		check(await _until(func(): return shown.call(EndGame)), "closing the mat after the run ends brings the end screen back")
	# New Game from there: the capstone choice, and the end screen stays gone.
	for c in app.get_children():
		if c is EndGame:
			c.queue_free()
	app.run_flow.new_game()
	# A normal game is finished now: New Game offers the modes first (Hard Mode).
	check(await _until(func(): return shown.call(ModePick)) and not shown.call(EndGame) and Progress.modes_open(),
		"New Game after a finished game: the mode pick, not the end screen")
	var mp: ModePick = app.get_children().filter(func(c): return c is ModePick)[0]
	check(_find_meta(mp, "mode:classic") != null and _find_meta(mp, "mode:hard") != null, "the mode pick: Classic and Hard cards")
	Progress.prefs.hiddenTips = []
	mp._pick("hard")
	check(await _until(func(): return shown.call(CapstoneChoice)), "a mode tapped: the logo, then the capstone choice")
	for c in app.get_children():
		if c is CapstoneChoice:
			check(c.mode == "hard", "the capstone choice starts the picked mode")
			c.queue_free()
	finished.run = true


## One of the pack's 3 cards the deck doesn't have.
func _new_card(but := "") -> String:
	var new: Array = Game.state.draft.opts.filter(func(n): return n != but and not Game.state.items.has(n))
	if new.is_empty():  # all to upgrade or to pay for: a free new one in its place
		Game.state.draft.opts[0] = DraftPacks.pool(Game.state, ["MATERIAL"]).filter(func(n): return n != but)[0]
		new = [Game.state.draft.opts[0]]
		Game.state_changed.emit()
	return new[0]


## Draft & Craft (MECHANICS.md "F2"): a capstone to start, a group of 3
## challenges by its buttons, the station's cards skipped, then a miss.
## After the first station a card is taken, whatever it is and whatever the
## starting capstone brings: the run goes on (the user, 2026-12-12: it hung on
## cards to sell, a capstone taken).
## A Ghost Race: the ghost's display in the showdown at a station and in an ordinary turn (MECHANICS.md "F14").
func _draft_race(app: App) -> void:
	await _until(func(): return not _busy(app))
	app.end_run()
	for c in app.get_children().filter(func(c): return c is EndGame or c is CardPop or c is OrderInfo or c is ParchDialog):
		c.free()
	var g := {"nick": "Brave Otter", "cap": "Robot", "seed": 9, "v": DraftRace.FORMAT, "deck": ["Glass"], "stations": [1],
		"rounds": range(6).map(func(i): return {"m": ["Glass"], "q": 5.0, "b": [], "a": 0.1 * i, "o": {"id": "rainbow", "p": null}})}
	app.run_flow.race(g)
	var s := Game.state
	Draft.begin(s, s.draft.opts[0])
	s.draft.nodes = []
	while Draft.phase(s) == "packs":
		DraftPacks.open_start_pack(s)
	Draft.welcome(s)
	while not DraftPay.gathering(s).is_empty():
		DraftPay.gather(s, DraftPay.gathering(s).opts[0])
	for turn in 2:
		if turn == 1:  # the station's rewards: straight to an ordinary turn
			for c in app.get_children().filter(func(c): return c is LockInReward or c is RollPopup or c is DraftBoard):
				c.free()
			Game.ctx.erase("gathering")
			for k in ["gather", "rival", "unmapped", "buyer"]:
				s.draft.erase(k)
			s.draft.merge({"phase": "ready", "opts": []}, true)
			Game.state_changed.emit()
		app.draft_flow._draft_home()
		check(await _until(func():
			for c in app.get_children().filter(func(c): return c is OrderInfo):
				c.queue_free()
			return Draft.phase(s) == "check" and app.hand_mat() != null and not _busy(app)), "race %d: the hand" % (turn + 1))
		check(Orders.current(s).id == "rainbow", "race %d: the ghost's own challenge" % (turn + 1))
		app.draft_flow._draft_lock_in(true)
		check(await _until(func(): return app.get_children().any(func(c): return c is Showdown)), "race %d: a showdown" % (turn + 1))
		var sd: Array = app.get_children().filter(func(c): return c is Showdown)
		check(sd.size() == 1 and sd[0].foe.nick == "Brave Otter" and sd[0].foe.cards == ["Glass"], "race %d: against the ghost's display" % (turn + 1))
		for i in 30:
			if _showdown_ok(app) != null:
				_showdown_ok(app).pressed.emit()
			if await _until(func(): return s.draft.rounds.size() > turn or app.get_children().any(func(c): return c is LockInReward) or _showdown_ok(app) != null) and _showdown_ok(app) == null:
				break
		if s.draft.rounds.size() <= turn:  # the reward window counts it once tapped
			Game.finish_draft_check()
		check(s.draft.rounds.size() == turn + 1, "race %d: counted" % (turn + 1))
	for c in app.get_children().filter(func(c): return c is LockInReward or c is RollPopup or c is DraftBoard or c is Showdown):
		c.free()
	Game.ctx.erase("gathering")
	app.end_run()
	await get_tree().process_frame


func _draft_takes(app: App) -> void:
	for t in [["Coral Reef", "", "shop"], ["Homestead", "a card offered", "check"]]:  # never a capstone: one a run (2026-12-14)
		await _until(func(): return not _busy(app))  # the last run's curtain would open the mat anew
		app.end_run()
		for c in app.get_children().filter(func(c): return c is EndGame or c is CardPop or c is OrderInfo or c is ParchDialog):
			c.free()
		Game.start_draft()
		var s := Game.state
		s.draft.opts[0] = t[0]
		Draft.begin(s, t[0])
		s.draft.nodes = []  # no node's cards first
		while Draft.phase(s) == "packs":
			DraftPacks.open_start_pack(s)
		Draft.welcome(s)
		while not DraftPay.gathering(s).is_empty():  # the opening's gift
			DraftPay.gather(s, DraftPay.gathering(s).opts[0])
		Game.start_draft_check()
		s.checkLog = [{"v": s.visits, "q": 300.0}]
		Draft.finish(s, 4)
		while not DraftPay.gathering(s).is_empty():  # a station's: each activity
			DraftPay.gather(s, DraftPay.gathering(s).opts[0])
		s.erase("hand")
		if t[1] != "":
			s.draft.erase("shop")  # no shop: straight on
			s.draft.erase("buyer")
		else:
			if not s.items.has("Wire"):  # a tier 1 card to sell, to its own station
				s.items[-1] = "Wire"
			s.draft.buyer = Catalog.mat_card("Wire").stations[0]
			s.draft.opts[0] = DraftPacks.pool(s, ["MATERIAL"])[0]
		app.open_panel("drawer")
		await get_tree().process_frame
		app.panel_node.choice = s.draft.opts[0]
		app.on_hub("home")
		if Data.t("CAPSTONES").has(t[1]):
			check(Game.state.items.has(t[1]) and app.get_children().any(func(c): return c is CardPop), "draft: %s taken, its card shows" % t[1])
			await get_tree().create_timer(2.0).timeout
			check(Draft.phase(s) != "check" and app.panel_node.playing, "draft: nothing starts under it")
			for c in app.get_children().filter(func(c): return c is CardPop):
				c.queue_free()
		check(await _until(func(): return Draft.phase(s) == t[2] and (t[2] == "check" or app.panel_node is DisplayMatScreen and not app.panel_node.playing)),
			"draft: %s, %s taken: on to %s (%s)" % [t[0], "a card" if t[1] == "" else t[1], t[2], Draft.phase(s)])
		check(not app.get_children().any(func(c): return c is UnlockReveal), "draft: no New Items Unlocked")
		if t[2] == "shop":
			await _draft_sells(app)
	await _until(func(): return not app.get_children().any(func(c): return c is Shutter) and app.hand_mat() != null and not _busy(app))
	for i in 60:  # its curtain, its windows
		await get_tree().process_frame
	app.end_run()
	for c in app.get_children().filter(func(c): return c is EndGame or c is CardPop or c is OrderInfo or c is ParchDialog or c is Shutter or c is UnlockReveal):
		c.queue_free()
	await get_tree().process_frame


## A beaten station buys cards of the deck (the user, 2026-12-12): 7 here, so one can go.
func _draft_sells(app: App) -> void:
	var s := Game.state
	var dm: DisplayMatScreen = app.panel_node
	var plain: Array = s.items.filter(func(n): return not Data.t("CAPSTONES").has(n) and n != "Wire")
	s.items = s.items.filter(func(n): return Data.t("CAPSTONES").has(n)) + ["Wire"] + plain.slice(0, 6)  # 7 cards: one can go
	dm._redraw()
	await get_tree().process_frame
	_find_meta(dm, "shop:sell").gui_input.emit(_release())
	await get_tree().process_frame
	check(app.hub.face == "done" and not app.hub.muted and _find_meta(dm, "choice:take") == null, "sell: none picked, Done (the hub's)")
	var of: Array = s.items.filter(func(n): return not Data.t("CAPSTONES").has(n))
	of.erase("Wire")
	of.push_front("Wire")  # tier 1: its own station gives 1 of its elements
	var tap := func(n: String): _find_meta(dm, "inv:" + n).gui_input.emit(_release())
	dm.inventory.flush()
	check(Mat.is_capstone(Mat.card(s, s.items[0])) and _find_meta(dm, "inv:" + s.items[0]) == null and dm.inv_cards.size() == 7, "sell: never the capstone")
	var pays := DraftPay.sale(s, [of[0]])
	tap.call(of[0])
	await get_tree().process_frame
	check(dm.draft.sale == [of[0]] and pays == {"any": 1} and _find_meta(dm, "inv:" + of[0]).has_node("Lit") and _find_meta(dm, "sell:" + pays.keys()[0]) != null and _find_meta(dm, "sell:card:" + of[0]) != null, "sell: a row tapped is picked, its icon and what it pays on the mat")
	check(app.hub.face == "sell", "sell: then Sell")
	tap.call(of[1])
	check(dm.draft.sale == [of[0]] and is_instance_valid(dm.toast), "sell: 6 cards stay")
	tap.call(of[0])
	check(dm.draft.sale.is_empty(), "sell: tapped again, not picked")
	tap.call(of[0])
	await get_tree().process_frame
	var had: float = s.elements.values().reduce(func(a, b): return a + b, 0.0)
	s.draft.unmapped = true  # as after a station: the map comes after the shop
	app.on_hub("home")
	check(s.items.has(of[0]) and is_instance_valid(dm.draft.payout), "sell: the cards shrink away first, the Payout bounces")
	await _until(func(): return not s.items.has(of[0]))
	check(not s.items.has(of[0]) and s.elements.values().reduce(func(a, b): return a + b, 0.0) == had + pays.values()[0], "sell: sold, its elements in")
	app.on_hub("home")  # a second tap does nothing
	check(await _until(func(): return Draft.phase(s) == "shop" and not dm.playing and _find_meta(dm, "shop:sell") != null) and not DraftShop.can_sell(s), "sell: back in the shop, sold once")
	_find_meta(dm, "shop:sell").gui_input.emit(_release())
	check(Draft.phase(s) == "shop" and is_instance_valid(dm.toast), "sell: not twice")
	_find_meta(app.hub, "shop:continue").gui_input.emit(_release())
	check(await _until(func(): return _find_meta(app, "draft:board") != null) and Draft.phase(s) == "ready" and not DraftPath.unmapped(s), "sell: then the map")
	_find_meta(app, "draft:board")._tap()
	check(await _until(func(): return Draft.phase(s) == "check"), "sell: then the next challenge")
	check(not app.get_children().any(func(c): return String(c.get_meta("cmp", "")).begins_with("sell:")), "sell: nothing left over the screen")


## Merge Mode: started from New Game's card, parts played, merged by a tap on the item's picture, undone, merged for
## good, counted; its shop has no Upgrade.
func _merge(app: App) -> void:
	await _until(func(): return not _busy(app))
	app.end_run()
	for c in app.get_children().filter(func(c): return c is EndGame or c is CardPop or c is OrderInfo or c is ParchDialog or c is CapstoneChoice):
		c.free()
	var pick := ModePick.ask(app, app.run_flow._start_mode)
	_find_meta(pick, "mode:merge").gui_input.emit(_release())
	await get_tree().process_frame
	var s := Game.state
	check(DraftMerge.on(s) and app.screen is DraftScreen, "merge: New Game's card starts it")
	s.draft.opts[0] = "Coral Reef"
	Draft.begin(s, "Coral Reef")
	s.draft.nodes = []
	while Draft.phase(s) == "packs":
		DraftPacks.open_start_pack(s)
	Draft.welcome(s)
	s.draft.erase("gather")
	s.items = ["Coral Reef", "Sand", "Limestone", "Wire", "Battery", "Water", "Magnet", "Tools"]
	Game.start_draft_check()
	Game.deal_hand()
	s.hand.merge({"hand": ["Sand", "Limestone", "Wire", "Battery"], "deck": ["Water", "Magnet", "Tools"]}, true)
	HandView.deal_at = 0.0
	app.open_panel("drawer")
	await get_tree().process_frame
	var dm: DisplayMatScreen = app.panel_node
	dm.playing = false
	dm._redraw()
	check(_find_meta(dm, "merge:spot") == null, "merge: nothing to merge yet")
	dm.picks = ["Sand", "Limestone"]
	await dm.hand.hand_play()
	check(dm.page.get_children().filter(func(c): return c.get_meta("cmp", "") == "merge:spot").size() == dm._empties.size() and s.mat == ["Sand", "Limestone"], "merge: its parts played, the icon on every open spot")
	var pick_merge := func(item: String) -> bool:  # the list opened, the item tapped, if it's there
		_find_meta(dm, "merge:spot").gui_input.emit(_release())
		var list: MergeList = app.get_children().filter(func(c): return c is MergeList)[0]
		var row := _find_meta(list, "merge:" + item)
		if row:
			row.gui_input.emit(_release())
		else:
			list.close()
		return row != null
	check(pick_merge.call("Glass"), "merge: the icon lists Glass")
	check(s.mat == ["Glass"] and dm.mat_nodes.has("Glass") and dm.mat_nodes.size() == 1 and _find_meta(dm, "merge:spot") == null, "merge: tapped, Glass in their place")
	check(str(int(Catalog.mat_card("Glass").points) * int(Data.t("DRAFT_MERGE").x)) in _find_texts(dm.mat_nodes.Glass), "merge: its face shows the points it scores")
	check(app.get_children().filter(func(c): return c is BandCard and c.has_meta("flying")).size() == 2, "merge: the 2 parts fly into it")
	_find_meta(dm, "merge:undo").gui_input.emit(_release())
	check(s.mat == ["Sand", "Limestone"] and _find_meta(dm, "merge:undo") == null and _find_meta(dm, "merge:spot") != null, "merge: undone")
	pick_merge.call("Glass")
	dm.picks = ["Wire", "Battery"]
	await dm.hand.hand_play()
	check(_find_meta(dm, "merge:undo") == null and DraftMerge.choices(s, Game.ctx).any(func(r): return r.name == "Clock"), "merge: more to choose from; no undo after a play")
	pick_merge.call("Light Bulb")
	check(s.mat == ["Light Bulb"], "merge: a merged item merged again")
	dm.browse(true)
	check(dm._where("Sand") == "mat" and dm._where("Water") != "mat", "merge: the parts aren't in the deck's list as left to draw")
	dm.browse(false)
	var sc: Dictionary = Game.mat_score()
	var beats := MatCount.all_beats(s, Game.ctx)
	var pts: float = beats.reduce(func(t, x): return t + x.points, 0.0)
	var mult: float = beats.reduce(func(t, x): return t + x.mult, 1.0)
	check(roundi(pts * mult * sc.orderMult) == roundi(sc.total), "merge: the count adds up to the score")
	check(await _until(func(): return not app.get_children().any(func(c): return c.has_meta("flying"))), "merge: nothing left over the screen")
	Game.finish_draft_check()
	check(s.draft.log.any(func(e): return e.k == "merge" and e.got == "Light Bulb") and s.draft.rounds[-1].m == ["Light Bulb"], "merge: kept in the run")
	for k in ["gather", "prize", "rival"]:
		s.draft.erase(k)
	DraftShop.stock(s, "The Ocean")
	DraftShop.back(s)
	app.close_panel()
	app.open_panel("drawer")
	await get_tree().process_frame
	dm = app.panel_node
	check(_find_meta(dm, "shop:craft") != null and _find_meta(dm, "shop:upgrade") == null, "merge: the shop sells and crafts, no Upgrade")
	app.close_panel()
	app.end_run()
	check(Progress.history[0].get("merge", false) and not Progress.history[0].has("ghost"), "merge: marked in History, no ghost")
	await get_tree().process_frame
	finished.merge = true


## A whole Duel Mode game against the robot, over a run that stays as it was.
func _duel(app: App) -> void:
	await _until(func(): return not _busy(app))
	var run := JSON.stringify(Game.state)
	Progress.prefs.erase("duel")
	var pick := ModePick.ask(app, app.run_flow.mode_picked)
	_find_meta(pick, "mode:duel").gui_input.emit(_release())
	await get_tree().process_frame
	var d: DuelScreen = app.get_children().filter(func(c): return c is DuelScreen)[0]
	await get_tree().process_frame
	var offer: MergeList = app.get_children().filter(func(c): return c is MergeList)[0]
	check(not d.my_turn() and offer.rows.size() == 3 and not offer.has_node("Window/Close"), "duel: a capstone to choose first")
	_find_meta(offer, "merge:" + d.game.offer[0]).gui_input.emit(_release())
	check(d.my_turn() and d._river.size() == Duel.RIVER and get_tree().paused, "duel: New Game's card starts it, the player first, the run held")
	var g := d.game
	g.sides[0].cap = "Robot"
	g.river[0] = "Sand"
	g.river[1] = "Limestone"
	g.river[2] = "Water"
	d._redraw()
	_find_meta(d, "river:0").gui_input.emit(_release())
	check(g.sides[0].mat == ["Sand"] and d.nodes[0].has("Sand") and not d.my_turn(), "duel: a card tapped goes on the player's display, the robot's turn")
	_find_meta(d, "river:1").gui_input.emit(_release())
	check(g.sides[0].mat == ["Sand"], "duel: no taking out of turn")
	check(await _until(func(): return d.my_turn()) and g.sides[1].mat.size() == 1, "duel: the robot takes one too")
	g.river[1] = "Limestone"
	g.sides[1].mat = ["Water"]
	d._redraw()
	g.river[4] = Data.t("MAT_CARDS").filter(func(c): return c.tier == "CREATION" and c.pips.size() == 2)[0].name
	d._redraw()
	_find_meta(d, "river:4").gui_input.emit(_release())
	check(d.my_turn() and d.get_node("River").get_children().filter(func(c): return c.get_meta("cmp", "") == "river:needs").size() >= 2, "duel: a card whose elements aren't there shows them, and stays")
	d.get_node("Hub").pressed.emit("market")
	_find_meta(d, "river:4").gui_input.emit(_release())
	check(g.sides[0].mana.wild == 1 and _find_meta(d.get_node("YouChips"), "suits:?").text == "1" and not d.my_turn() and not d._breaking, "duel: broken down, a wild element shows, the turn is over")
	await _until(func(): return d.my_turn())
	g.river[1] = "Limestone"
	d._redraw()
	check(_find_meta(_find_meta(d, "river:1"), "river:merges") != null, "duel: the river shows what makes something to merge")
	_find_meta(d, "river:1").gui_input.emit(_release())
	check(_find_meta(d, "merge:spot") == null, "duel: no merging in the robot's turn")
	await _until(func(): return d.my_turn())
	_find_meta(d, "merge:spot").gui_input.emit(_release())
	var list: MergeList = app.get_children().filter(func(c): return c is MergeList)[0]
	_find_meta(list, "merge:Glass").gui_input.emit(_release())
	check(g.sides[0].mat == ["Glass"] and not d.my_turn(), "duel: merged, that was the turn")
	var pins := JSON.stringify(Progress.prefs.pinnedItems)
	d.get_node("Hub").pressed.emit("jobs")
	var todo: TodoTray = d.get_children().filter(func(c): return c is TodoTray)[0]
	check(_find_meta(todo, "todo:quest:Robot") != null and _find_meta(todo, "todo:row:Computer") != null and _find_meta(todo, "todo:bar:0/5") != null, "duel: Classic's To-Do List, open on the capstone's parts")
	_find_meta(todo, "todo:row:Computer").gui_input.emit(_release())
	check(_find_meta(todo, "todo:row:Battery") != null and not _find_meta(todo, "todo:track:Battery").visible, "duel: a part opens to its own, nothing to track")
	_find_meta(todo, "todo:pill").gui_input.emit(_release())
	await get_tree().process_frame
	var items: ItemsScreen = d.get_children().filter(func(c): return c is ItemsScreen)[0]
	items.flush()
	check(_find_meta(items, "duel:missed") == null and not items._order.any(func(o): return o[0].name == "Homestead") and items._order[0][0].name == "Robot", "duel: Pin an Item opens Items; nothing to craft in age 1, no other capstones")
	App.pin("Museum")
	check(g.sides[0].pin == "Museum" and items._order[1][0].name in ["Museum", "Robot"] and items._order[1][1] and JSON.stringify(Progress.prefs.pinnedItems) == pins, "duel: an item pinned, the run's pins as they were")
	App.pin("Robot")
	App.current.show_card("Museum")
	check(g.sides[0].cap == "Robot" and g.sides[0].pin == "Museum" and not app.get_children().any(func(c): return c is CardPop), "duel: the capstone stays pinned, no card of the run opens")
	d.get_node("Hub").pressed.emit("home")
	check(RefTree.duel == null and d.get_node("Hub").face != "close", "duel: Close, the lists are the run's again")
	g.turn = Duel.ROBOT
	d._changed()
	d.get_node("Hub").pressed.emit("home")
	check(g.passes == 0, "duel: the hub's middle button is out in the robot's turn")
	d.get_node("Hub").pressed.emit("inv")
	items = d.get_children().filter(func(c): return c is ItemsScreen and not c.is_queued_for_deletion())[0]
	_find_meta(items, "duel:inventory").gui_input.emit(_release())
	var bag: Control = items
	check(["Sand", "Limestone", "Glass"].all(func(n): return _find_meta(bag, "had:" + n) != null), "duel: the inventory shows what was played and made")
	d.get_node("Hub").pressed.emit("home")
	ItemsScreen.crafted = false
	check(not bag.visible and g.passes == 0, "duel: Close, back to the displays")
	await _until(func(): return d.my_turn())
	d._leave()
	await get_tree().process_frame
	Progress.prefs.duel = JSON.parse_string(JSON.stringify(Progress.prefs.duel))  # a relaunch
	d = DuelScreen.show_on(app)
	g = d.game
	await get_tree().process_frame
	var ask: Array = app.get_children().filter(func(c): return c is ConfirmDialog)
	check(g.sides[0].mat == ["Glass"] and d.my_turn() and ask.size() == 1 and ask[0].on_no == d.restart, "duel: left and picked again, it goes on, or a new one")
	ask.map(func(c): c.free())
	for i in 200:
		if not await _until(func(): return d.my_turn() or g.over) or g.over:
			break
		var can := range(Duel.RIVER).filter(func(k): return Duel.can_take(g.sides[0], Duel.card(g, k)))
		if can.is_empty():
			d.get_node("Hub").pressed.emit("home")
		else:
			d.take(can[0])
	check(g.over and d.get_node("End").visible and d.get_node("Hub").face == "next", "duel: an age played to its end")
	g.sides[0].mana = {"wild": 0, "metal": 1}
	g.sides[0].had = ["Glass"]
	g.sides[0].mat = []
	d.get_node("Hub").pressed.emit("home")
	check(g.age == 2 and not g.over and g.sides[0].mat.is_empty() and Catalog.mat_card(g.river[0]).tier == Duel.TIERS[1], "duel: the next age on a cleared board, tier 2")
	g.turn = Duel.YOU
	d._changed()
	d.get_node("Hub").pressed.emit("inv")
	items = d.get_children().filter(func(c): return c is ItemsScreen and not c.is_queued_for_deletion())[0]
	items.flush()
	check(_find_meta(_find_meta(items, "missed:Water"), "craft:Water") != null and _find_meta(items, "missed:Glass") == null, "duel: Items has a bench for each missed item")
	check(_find_meta(items, "duel:stock") != null, "duel: Items shows the elements there are to spend")
	_find_meta(_find_meta(items, "missed:Magnet"), "craft:Magnet").gui_input.emit(_release())
	check(g.sides[0].had.has("Magnet") and g.sides[0].mana.metal == 0 and g.sides[0].mat.is_empty() and not d.my_turn() and RefTree.duel == null, "duel: a missed part crafted there, back to the displays")
	d._think.kill()
	g.sides[0].had += Duel.parts("Robot")
	g.turn = Duel.YOU
	d._changed()
	var stars := int(g.stars[0])
	check(d.get_node("Hub").button("codex").has_node("Glow"), "duel: every part there, Merge glows")
	d.get_node("Hub").pressed.emit("codex")
	_find_meta(app.get_children().filter(func(c): return c is MergeList)[0], "merge:Robot").gui_input.emit(_release())
	check(g.sides[0].capped and int(g.stars[0]) == stars + 1 and not d.my_turn(), "duel: the capstone finished from the merge list")
	d._think.kill()
	g.age = 3
	g.stars = [2, 0]
	g.sides[0].mat = ["Clock"]
	g.turn = Duel.ROBOT
	Duel.pass_turn(g)
	Duel.pass_turn(g)
	d._changed()
	check(Duel.done(g) and d.get_node("End/Won").text == "You win!" and d.get_node("Hub").face == "begin", "duel: the third age over, the most stars win")
	d.get_node("Hub").pressed.emit("home")
	await get_tree().process_frame
	app.get_children().filter(func(c): return c is MergeList).map(func(c): c.free())
	check(not d.game.over and d.game.age == 1 and d.game.offer.size() == 3 and d.game.sides[0].mat.is_empty() and not d.get_node("End").visible, "duel: Play Again, a new one")
	d.get_node("Close").gui_input.emit(_release())
	await get_tree().process_frame
	check(not app.get_children().any(func(c): return c is DuelScreen) and app.get_children().any(func(c): return c is WelcomeScreen) and JSON.stringify(Game.state) == run, "duel: ✕, the title screen; the run untouched")
	for c in app.get_children().filter(func(c): return c is WelcomeScreen):
		c.free()
	Progress.prefs.erase("duel")
	finished.duel = true


func _draft(app: App) -> void:
	var real: Array = Data.t("DRAFT_TIERS")
	var keep := real.duplicate()  # the first breakpoints within any hand's reach
	for i in 3:
		real[i] = [1, 2, 3, 100000]
	for c in app.get_children().filter(func(c): return c is EndGame or c is CapstoneChoice):
		c.queue_free()
	app.close_panel()
	Game.start_draft()
	await get_tree().process_frame
	check(app.screen is DraftScreen and app.home_face() == "visit" and app.hub.muted and Game.state.draft.opts.size() == 3, "draft: its own screen, 3 capstones to choose from")
	Game.state.draft.opts[0] = "Homestead"
	Game.state.draft.opts[1] = "Robot" if Game.state.draft.opts[2] != "Robot" else "Maglev Train"
	app.screen._redraw()
	var cap: String = Game.state.draft.opts[0]
	_find_meta(app.screen, "start:" + cap).gui_input.emit(_release())
	await get_tree().process_frame
	check(not app.hub.muted, "draft: one picked")
	_map_looked_at(app, "choosing a capstone")
	app.on_hub("home")
	await get_tree().process_frame
	check(app.home_face() == "open", "draft: its packs to open")
	check(app.screen.find_children("*", "", true, false).filter(func(c): return c.has_meta("cmp") and c.get_meta("cmp") == "draft:pack").all(func(c): return (c.get_global_transform() * Rect2(Vector2.ZERO, c.size)).end.x <= app.size.x), "draft: the 4 packs fit across")
	for k in DraftPacks.START:
		app.on_hub("home")
		check(await _until(func(): return _find_meta(app.screen, "draft:reveal") != null), "draft: a pack fans out its cards")
		for f in 4:  # its cards are built one a frame
			await get_tree().process_frame
		_find_meta(app.screen, "draft:reveal").gui_input.emit(_release())
		for f in 2:  # they set off
			await get_tree().process_frame
		var low := 0.0  # the furthest down a card's bottom edge gets
		for f in 60:
			for t in get_tree().get_processed_tweens():
				t.custom_step(0.02)
			for c in app.screen.find_children("*", "CardPop", true, false):
				low = maxf(low, (c.get_global_transform() * Rect2(Vector2.ZERO, c.size)).end.y)
		check(await _until(func(): return _find_meta(app.screen, "draft:reveal") == null), "draft: tapped, they fly into the deck's list")
		check(low > 0 and low <= app.size.y - HubBar.H + 1, "draft: they never go below the hub's top (%d of %d)" % [low, app.size.y - HubBar.H])
	check(Game.state.items.size() == 1 + 3 * DraftPacks.START and Mat.caps_owned(Game.state) == [cap], "draft: 12 cards and the capstone owned")
	check(await _until(func(): return app.home_face() == "gather"), "draft: first the opening's elements")
	var home_st: String = DraftStations.rival(Game.state, int(Game.state.visits)).station
	check(DraftPay.offer(Game.state).size() == 1, "draft: one thing to tap")
	var open_pop: RollPopup = app.get_children().filter(func(c): return c is RollPopup)[0]
	check(await _until(func(): return _find_meta(open_pop, "station:" + home_st) != null), "draft: Gather Elements to tap")
	_find_meta(open_pop, "station:" + home_st).gui_input.emit(_release())
	for t in get_tree().get_processed_tweens():
		t.custom_step(0.5)
	await get_tree().process_frame
	check(DraftPay.gathering(Game.state).is_empty() and Data.t("ELEMENT_SUIT_LABEL").keys().all(func(su): return Catalog.count(Game.state, su) == 1), "draft: tapped, 1 of each element")
	for f in 30:
		for t in get_tree().get_processed_tweens():
			t.custom_step(0.5)
		await get_tree().process_frame
	check(app.home_face() == "gather", "draft: Gather on the middle button")
	app.on_hub("home")  # Gather collects them
	for f in 10:
		for t in get_tree().get_processed_tweens():
			t.custom_step(0.5)
		await get_tree().process_frame
	var _ok_begin: bool = await _until(func(): return app.home_face() == "begin")
	check(_ok_begin, "draft: then the deck, Start on the middle button")
	check(app.screen is DraftScreen and app.screen._rows.size() == 1 + 3 * DraftPacks.START, "draft: the whole deck listed")
	for t in get_tree().get_processed_tweens():
		t.custom_step(10)
	app.on_hub("home")
	var their_turn := func():  # its window, its turn's banner, its count, swept away
		for c in app.get_children().filter(func(c): return c is OrderInfo):
			c.queue_free()
		return app.panel_node is DisplayMatScreen and app.panel_node.rival.is_empty() and not app.panel_node.playing
	var kept := 0  # cards from a node's pack
	for n in 3:
		if n == 0:  # a station: its window, then the hand at once; its display only in the showdown (the user, 2026-12-16)
			check(await _until(func(): return their_turn.call() and app.hand_mat() != null), "draft 1: the hand, no station's turn first")
			check(app.panel_node.rival.is_empty() and Draft.tiers(int(Game.state.visits)).one == Game.state.draft.rival.score, "draft 1: its display unseen, its score the one breakpoint")
			Game.state.draft.rival.score = 1.0  # beaten by any hand
		check(await _until(func(): return app.hand_mat() != null and not _busy(app)), "draft %d: the hand on the mat" % (n + 1))
		_map_looked_at(app, "draft %d's hand" % (n + 1))
		if n == 0:  # the element counter under the mat: a tap, the element side; again, the cards
			var strip := _find_meta(app.panel_node, "mat:suits")
			check(strip != null, "draft: the element counter")
			check(["metal", "organic", "reactive", "earth", "?"].all(func(x): return _find_meta(app.panel_node, "suits:ring:" + x) != null) and strip.get_global_rect().end.x <= app.get_global_rect().end.x, "draft: all five in it, even at 0, on the screen")
			check(_find_meta(app.panel_node, "tab:Elements") == null and _find_meta(app.panel_node, "btn:rules") == null and (app.hub.face.begins_with("pass") and not app.hub.muted or app.hub.face == "play" and app.hub.muted), "draft: no atom or ? button; nothing picked, the hub says Play greyed (Pass a moment later)")
			if strip:
				strip.gui_input.emit(_release())
				await get_tree().process_frame
				check(is_instance_valid(app.panel_node.draw_tray), "draft: its tap opens Draw's tray")
				_find_meta(app.panel_node, "mat:suits").gui_input.emit(_release())
				await get_tree().process_frame
				check(app.panel_node.draw_tray == null and app.panel_node.view == "mat", "draft: tapped again, the tray goes")
				for v in ["elements", "badges", "caps"]:  # a hand card tapped, picked or put back: the cards again (the user, 2026-12-12)
					app.panel_node.view = v
					app.panel_node._redraw()
					app.panel_node.hand._lift(Game.state.hand.hand[0])
					check(app.panel_node.view == "mat", "draft: a hand card tapped on %s, the cards" % v)
				app.panel_node.hand._lift("")
		for k in 2:  # the challenges tip, the challenge
			for c in app.get_children().filter(func(c): return c is ParchDialog or c is OrderInfo):
				c.queue_free()
			await get_tree().process_frame
			await get_tree().process_frame
		if n == 0:  # the Capstone Activation button (the user, 2026-12-11)
			var held: Dictionary = Game.state.elements.duplicate()
			Game.state.elements = {"metal": 1.0, "reactive": 1.0}  # Reactive: a card can still be played, the challenge goes on
			app.panel_node._redraw()
			check(_find_meta(app.panel_node, "mat:suits").z_index == 0, "draft: the element counter never shows through a window or the title screen")
			check(_find_meta(app.panel_node, "mat:capstone:suit2").modulate.a == 1.0 and _find_meta(app.panel_node, "mat:capstone:suit0").modulate.a < 1.0, "draft: the capstone button's suits, those short faded")
			_find_meta(app.panel_node, "mat:capstone").gui_input.emit(_release())
			var conf: CapConfirm = app.get_children().filter(func(c): return c is CapConfirm)[-1]
			check(conf.get_node("Window/Content/ActRow/Activate").modulate.a < 1.0 and conf.get_node("Window/Content/ActRow/Suits").get_child(0).modulate.a < 1.0, "draft: its window, Activate and the short suits faded")
			await get_tree().process_frame
			await get_tree().process_frame
			check(_find_meta(app.panel_node, "hand:viewer:" + cap) != null and conf.get_node("Window").get_global_rect().end.y <= _find_meta(app.panel_node, "mat:capstone").get_global_rect().position.y, "draft: the capstone in the viewer, its window over the button")
			conf.get_node("Window/Content/ActRow/Activate").gui_input.emit(_release())
			check(Mat.caps_on(Game.state).is_empty(), "draft: short of elements, Activate does nothing")
			conf.free()
			Game.state.elements = {"metal": 1.0, "organic": 1.0, "earth": 1.0}
			Game.state.emptyElements = 1  # here too
			var hh: Dictionary = Game.state.hand
			hh.discards.append(hh.deck.pop_back())  # something for any button to do: Ecosystem's discard, Homestead's card on the mat
			if Game.state.mat.is_empty():
				Game.state.mat.append(hh.hand.filter(func(n): return Hand.fits(Game.state, [n]))[0])
				hh.hand.erase(Game.state.mat[0])
			_find_meta(app.panel_node, "mat:capstone").gui_input.emit(_release())
			check(Mat.caps_on(Game.state).is_empty(), "draft: a tap only opens its window")
			app.get_children().filter(func(c): return c is CapConfirm)[-1].get_node("Window/Content/ActRow/Activate").gui_input.emit(_release())
			check(Mat.caps_on(Game.state) == [cap] and Game.state.elements.is_empty(), "draft: the capstone activated, its elements paid (%s)" % cap)
			for c in app.get_children().filter(func(c): return c is CardPick):  # its button's choice, not made
				c.free()
			Game.state.draft.erase("press")
			check(app.get_children().any(func(c): return c is CapConfirm), "draft: its window flies")
			app.panel_node._redraw()
			check(app.panel_node.chip_nodes["cap:" + cap].modulate.a == 0.0, "draft: its icon on the mat waits for it")
			check(await _until(func(): return not app.get_children().any(func(c): return c is CapConfirm)), "draft: the window gone")
			check(app.panel_node.chip_nodes["cap:" + cap].modulate.a == 1.0, "draft: onto its icon on the mat")
			app.panel_node.last_tap = ""
			_find_meta(app.panel_node, "mat:capstone").gui_input.emit(_release())
			check(_find_meta(app.panel_node, "hand:viewer:" + cap) != null and not app.get_children().any(func(c): return c is CapConfirm), "draft: active, a tap only shows it in the viewer")
			app.panel_node.hand._lift(Game.state.hand.hand[0])
			check(_find_meta(app.panel_node, "hand:viewer:" + cap) == null, "draft: a hand card tapped, the viewer shows that")
			app.panel_node.hand._lift("")
			await get_tree().process_frame
			check(_find_meta(app.panel_node, "mat:capstone:glow") != null and _find_meta(app.panel_node, "mat:capstone:suitglow0") != null and _find_meta(app.panel_node, "mat:capstone:suit0").modulate.a == 1.0, "draft: active, it and its suits glow")
			var ab := _find_meta(app.panel_node, "mat:ability:button")
			check(ab != null and app.panel_node.chip_nodes["cap:" + cap] == ab, "draft: active, its capstone's icon on the mat's edge")
			if ab:
				ab.gui_input.emit(_release())
				var pops := app.get_children().filter(func(c): return _find_meta(c, "ability:pop") != null)
				check(pops.size() == 1 and not app.get_children().any(func(c): return c is CardPop and not c.is_queued_for_deletion()), "draft: a tap pops its effect, not the card")
				for c in pops:
					c.free()
			for e in Data.t("ENTRIES"):  # no card shows a single element (the user, 2026-12-12)
				if RefTree.components(e).any(func(r): return r.kind == "element"):
					check(false, "draft: %s shows an element" % e.name)
			app.show_card("Water")
			var t1_card: CardPop = app.get_children().filter(func(c): return c is CardPop)[-1]
			check(not t1_card.get_node("Card/Components").visible and t1_card.get_node("Card/Parts").get_child_count() == 0, "draft: a card made of elements only shows no cost")
			t1_card.free()
			Game.state.elements = held
			app.panel_node._redraw()
		var h: Dictionary = Game.check_hand()
		if n == 1:  # two station rules on the hand
			var real_order = Game.state.get("order")
			var first: String = h.hand[0]
			Game.state.lastCheckedMat = [first]
			Game.state.order = {"id": "dayOld", "p": "The Bakery", "round": int(Game.state.visits)}
			app.panel_node._redraw()
			var of := func(): return app.panel_node.hand_view.get_children().filter(func(c): return c.get_meta("hand", "") == first and not c.is_queued_for_deletion())[0]
			check(of.call().get_node("Badge/Num").text == "0", "draft 2: Day-Old, a card from the last challenge shows 0")
			Game.state.order.id = "shortCircuit"
			app.panel_node._redraw()
			check(of.call().get_node("Badge/Num").text != "0", "draft 2: its points again")
			var left: int = h.deck.size()
			app.panel_node.picks = [first]
			await app.panel_node.hand.hand_play()
			check(Game.state.mat == [first] and h.discards.size() == 2 and h.deck.size() == maxi(0, left - 3), "draft 2: Short Circuit, played, 2 more cards gone")
			Game.state.order = real_order
		for i in 20:
			for card in h.hand.duplicate():
				Hand.play(h, Game.state, [card])
		Game.state_changed.emit()
		if n == 2:  # the next stop within reach
			Game.state.draft.leg.to = Draft.quarks(Game.state) + 1
		elif n == 1:  # stations chain now (the user, 2026-12-20): the stop out of reach this time
			Game.state.draft.leg.to = 1e9
		if n == 0:  # the first score passes two reward nodes (the user, 2026-12-12): elements, then a card
			Game.state.draft.nodes[0] = {"k": "elements", "suit": "metal", "n": 2}
			Game.state.draft.nodes[1] = {"k": "card"}
		app.check_flow.hand_lock_in()
		for c in app.get_children().filter(func(c): return c is ConfirmDialog):  # a card left that still fits
			c.queue_free()
			app.draft_flow._draft_lock_in(true)
		if n == 0:  # the showdown: both displays, both meters, the station's cards its own
			var sd: Control = _find_meta(app, "showdown")
			check(sd != null and app.get_children().filter(func(c): return c is Showdown).size() == 1, "draft 1: the showdown")
			for i in 30:  # it takes a few seconds; then the winner's OK
				if _showdown_ok(app) != null:
					_showdown_ok(app).pressed.emit()
				if await _until(func(): return not is_instance_valid(sd) or _showdown_ok(app) != null) and not is_instance_valid(sd):
					break
			check(not is_instance_valid(sd) and app.panel_node.page.get_parent() == app.panel_node.body and app.panel_node._qm.get_parent() == app.panel_node.body, "draft 1: counted, the player's mat put back")
		check(await _until(func(): return app.get_children().any(func(c): return c is LockInReward)), "draft %d: the reward" % (n + 1))
		for c in app.get_children().filter(func(c): return c is LockInReward):
			var dice: int = c.dice
			var extra: bool = c.unknown
			c._done()
			var held0: float = Game.state.elements.values().reduce(func(a, b): return a + b, 0.0)
			check(app.hub.face != "gather" and c.is_queued_for_deletion(), "draft %d: Nice, the window gone, no Gather" % (n + 1))
			var pop: RollPopup = app.get_children().filter(func(p): return p is RollPopup)[0]
			var offer := pop.offer
			var st: String = Game.state.draft.rival.station if n == 0 else offer[-1]
			check(pop.page != null and _find_meta(pop, "roll:title").text == ("Tap the Activities!" if n == 0 else "Choose an Activity!"), "draft %d: the activities on the mat, under their title" % (n + 1))
			check(offer == [st, st] if n == 0 else offer.size() == 3, "draft %d: a station's 2 activities, else 3 stations" % (n + 1))
			var soon: Control = _find_meta(pop, "roll:soon")
			check(soon != null and soon.get_child_count() == dice + int(extra), "draft %d: the elements to come under the activities" % (n + 1))
			if n == 0:  # both activities tapped quickly, before the first pops: each its own (a soft lock, 2026-12-18)
				for a in pop.find_children("*", "", true, false).filter(func(c): return c.get_meta("cmp", "") == "station:" + st):
					a.gui_input.emit(_release())
				for tw in get_tree().get_processed_tweens():
					tw.custom_step(0.5)
				await get_tree().process_frame
				check(DraftPay.gathering(Game.state).is_empty(), "draft 1: both activities tapped at once, both gathered")
			for k in (0 if n == 0 else 1):
				_find_meta(pop, "station:" + st).gui_input.emit(_release())
				for tw in get_tree().get_processed_tweens():
					tw.custom_step(0.5)
				await get_tree().process_frame
				check(DraftPay.gathering(Game.state).is_empty() == (k == 1 or n > 0), "draft %d: tap %d, its elements come" % [n + 1, k + 1])
			var held: float = Game.state.elements.values().reduce(func(a, b): return a + b, 0.0)
			check(held - held0 == dice, "draft %d: as many elements as promised" % (n + 1))
			for tw in get_tree().get_processed_tweens():
				tw.custom_step(10)
			check(await _until(func(): return not is_instance_valid(pop)), "draft %d: they fly in by themselves, then on" % (n + 1))
		for t in get_tree().get_processed_tweens():
			t.custom_step(10)
		if n == 0:  # the station beaten: its elements, 1 of 3 of its display's cards free, then its shop (sell, badges, packs); only then the map
			Game.state.draft.leg.to = Draft.quarks(Game.state) * 1.2  # the fixed first stop is beyond a test hand: this score passes its 2 nodes
			check(await _until(func(): return app.panel == "drawer" and Draft.phase(Game.state) == "cards" and _find_meta(app.panel_node, "choice:reroll") != null) and _find_meta(app, "draft:board") == null and not Game.state.draft.nodes[0].has("got"), "draft 1: the station's cards to choose from, no map yet")
			var played: Array = Game.state.draft.rival.cards
			check(Game.state.draft.opts.all(func(x): return played.has(x)) or played.filter(func(x): return Draft.can_take(Game.state, x) and DraftPacks.open_at(x, 1)).size() < DraftPacks.choice_size(Game.state), "draft 1: from the display it played")
			check(_find_meta(app.panel_node, "draft:beaten") != null, "draft 1: the station's header over them")
			var had: float = Game.state.elements.values().reduce(func(a, b): return a + b, 0.0)
			var shown: Array = Game.state.draft.opts.duplicate()
			Game.state.emptyElements = 1
			app.panel_node._redraw()
			_find_meta(app.panel_node, "choice:reroll").pressed.emit()
			await get_tree().process_frame
			await get_tree().process_frame
			check(Game.state.elements.values().reduce(func(a, b): return a + b, 0.0) == had and int(Game.state.emptyElements) == 0 and Game.state.draft.opts != shown and _find_meta(app.panel_node, "choice:" + Game.state.draft.opts[0]) != null, "draft 1: rerolled for a ? element, other cards on the mat")
			check(_find_meta(app.panel_node, "choice:reroll") == null, "draft 1: once a choice")
			check(_find_meta(app.hub, "shop:back") == null, "draft 1: a won card isn't the shop's: no arrow")
			_find_meta(app.panel_node, "choice:pass").pressed.emit()
			check(Game.state.draft.log.any(func(e): return e.k == "skip"), "draft 1: Pass, no card")
			check(await _until(func(): return Draft.phase(Game.state) == "shop" and _find_meta(app.panel_node, "shop:badges") != null) and app.home_face() == "buy" and app.hub.muted, "draft 1: then its shop, Buy greyed with nothing picked")
			await _shelf_buy(app)
			check(await _until(func(): return not app.panel_node._scroll.visible) and Game.state.draft.opts.all(func(p): return _find_meta(app.panel_node, "choice:" + p.name) != null), "draft 1: its packs in it, no deck list")
			_find_meta(app.panel_node, "shop:badge:" + Game.state.draft.shop.badges[0]).gui_input.emit(_release())
			check(await _until(func(): return Draft.phase(Game.state) == "badges" and app.panel_node.choice != ""), "draft 1: a badge tapped: the badges to choose from, it picked")
			check(app.home_face() == "buy" and Game.state.draft.opts.all(func(b): var t: Control = _find_meta(app.panel_node, "choice:" + b); return t.position == t.get_meta("slot")), "draft 1: Buy, its badges there at once")
			_find_meta(app.hub, "shop:back").gui_input.emit(_release())
			check(await _until(func(): return Draft.phase(Game.state) == "shop") and app.panel_node.choice == "" and _find_meta(app.hub, "shop:back") == null, "draft 1: Back: in the shop, no Back there")
			_find_meta(app.panel_node, "shop:badges").gui_input.emit(_release())
			await get_tree().process_frame
			var badge: String = Game.state.draft.opts[0]
			check(_find_meta(app.panel_node, "choice:" + badge) != null and _find_meta(app.panel_node, "draft:beaten") != null, "draft 1: its badges on the mat, under its header")
			Game.state.elements = {}
			Game.state.emptyElements = 0
			app.panel_node._redraw()
			check(_find_meta(app.panel_node, "choice:pass") == null and _find_meta(app.panel_node, "badge:cost0").modulate.a < 1.0, "draft 1: no Pass in the shop's screens, only Back; its price faded, short of it")
			_find_meta(app.panel_node, "choice:" + badge).gui_input.emit(_release())
			await get_tree().process_frame
			check(_find_meta(app.panel_node, "choice:take") == null, "draft 1: no Take button: the hub's middle button takes it")
			_find_meta(app.panel_node, "choice:" + badge).gui_input.emit(_release())
			await get_tree().process_frame
			check(Draft.phase(Game.state) == "badges" and app.panel_node.choice == badge, "draft 1: tapped again, still only picked")
			app.on_hub("home")
			await get_tree().process_frame
			check(not Badges.has(Game.state, badge) and Draft.phase(Game.state) == "badges", "draft 1: the badge can't be paid")
			Game.state.elements = DraftPay.price(badge).merged({"metal": 4.0}, true)
			app.panel_node._redraw()
			app.on_hub("home")
			check(await _until(func(): return Badges.has(Game.state, badge)), "draft 1: the badge bought (once it lands in the corner)")
			check(await _until(func(): return Draft.phase(Game.state) == "shop" and not app.panel_node.playing and _find_meta(app.panel_node, "shop:badges") != null) and _find_meta(app.panel_node, "shop:badge:" + badge) == null, "draft 1: back in the shop, the badge gone from it")
			for sold in 2:  # a pack bought and passed on: the shop again, without it
				if Game.state.draft.opts.is_empty():
					break
				Game.state.elements = {"metal": 4.0, "organic": 4.0, "reactive": 4.0, "earth": 4.0}
				app.panel_node._redraw()
				var p: Dictionary = Game.state.draft.opts[0]
				_find_meta(app.panel_node, "choice:" + p.name).gui_input.emit(_release())
				check(app.home_face() == "open", "draft 1: a pack picked: Open")
				app.on_hub("home")
				_pay_pack(app)
				await get_tree().process_frame
				check(Draft.phase(Game.state) in ["cards", "galactic"], "draft 1: the pack opens")
				_find_meta(app.hub, "shop:back").gui_input.emit(_release())
				var ask: Array = app.get_children().filter(func(c): return c is ConfirmDialog and not c.is_queued_for_deletion())
				check(Draft.phase(Game.state) in ["cards", "galactic"] and ask.size() == 1, "draft 1: the arrow asks before leaving a paid pack")
				ask[0].queue_free()
				app.panel_node.draft._to_shop()
				check(await _until(func(): return Draft.phase(Game.state) == "shop") and not Game.state.draft.opts.any(func(o): return o.name == p.name), "draft 1: back in the shop, the pack gone")
			_find_meta(app.panel_node, "shop:sell").gui_input.emit(_release())
			check(await _until(func(): return Draft.phase(Game.state) == "sell" and app.home_face() == "done"), "draft 1: 12 cards: some to sell, Done with none picked")
			_find_meta(app.hub, "shop:continue").gui_input.emit(_release())
			check(Draft.phase(Game.state) == "sell" and app.hub.off.market and _find_meta(app.panel_node, "convert") != null, "draft 1: Continue greyed in the shop's own screens, Convert by the elements")
			_find_meta(app.hub, "shop:back").gui_input.emit(_release())
			check(await _until(func(): return Draft.phase(Game.state) == "shop") and DraftShop.can_sell(Game.state), "draft 1: the arrow: out of the sale, still to be had")
			_find_meta(app.panel_node, "shop:sell").gui_input.emit(_release())
			await _until(func(): return Draft.phase(Game.state) == "sell")
			app.on_hub("home")
			check(await _until(func(): return Draft.phase(Game.state) == "shop" and app.home_face() == "buy" and not app.hub.off.market) and DraftShop.can_sell(Game.state), "draft 1: none sold, back in the shop")
			app.on_hub("home")
			check(Draft.phase(Game.state) == "shop", "draft 1: Buy with nothing picked stays in the shop")
			_find_meta(app.hub, "shop:continue").gui_input.emit(_release())
		if n > 0:
			check(await _until(func(): return app.panel_node.draft._draft_cards()) and _find_meta(app, "draft:board") == null and DraftPath.unmapped(Game.state), "draft %d: gathered, then the choices, no map yet" % (n + 1))
			await get_tree().process_frame
			var pack: String = Game.state.draft.opts.filter(func(p): return p.kind != "galactic")[0].name
			check(app.panel == "drawer" and _find_meta(app.panel_node, "choice:" + pack) != null, "draft %d: packs on the mat" % (n + 1))
			_find_meta(app.panel_node, "choice:" + pack).gui_input.emit(_release())
			app.on_hub("codex")
			app.on_hub("codex")
			app.on_hub("inv")
			check(app.panel == "drawer", "draft %d: closing a panel is back on the mat" % (n + 1))
			app.close_panel(false)
			if n == 1:  # closed with a node's card waiting: it comes first
				Game.state.draft.prize = {"node": 1, "cards": ["Glass"], "from": {"kind": "suit", "name": "earth"}, "shine": {}}
				Game.state.draft.gather = {"n": 4, "opts": ["The City"]}  # and its elements still to gather, before that
			app.draft_flow._draft_resume()
			if n == 1:
				check(_find_meta(app, "draft:prize") == null, "draft 2: the elements to gather come first")
				_find_meta(app, "station:The City").gui_input.emit(_release())
				check(await _until(func(): return not DraftPay.gathering(Game.state).size() > 0), "draft 2: gathered from the station")
				for t in get_tree().get_processed_tweens():
					t.custom_step(10)
				kept -= Game.state.items.size()  # taken as it opens
				app.on_hub("home")
				check(await _until(func(): return _find_meta(app, "draft:prize") != null), "draft 2: then the node's card")
				check(not app.panel_node.draft._draft_cards(), "draft 2: no choice before the node's card")
				_find_meta(app, "prize:nice").pressed.emit()
				kept += Game.state.items.size()
				check(DraftPath.prize(Game.state).is_empty() and Game.state.items.has("Glass") and await _until(func(): return _find_meta(app, "draft:prize") == null), "draft 2: Nice, it's in the deck")
			check(app.panel == "drawer" and app.panel_node.draft.choosing(), "draft %d: a saved run opens on the mat" % (n + 1))
			app.panel_node.choice = pack
			app.sync_hub()
			check(app.home_face() == "open" and not app.hub.muted, "draft %d: the hub's middle button opens the pack" % (n + 1))
			_map_looked_at(app, "draft %d's packs" % (n + 1))
			Game.state.elements = {}
			Game.state.emptyElements = 0
			app.panel_node._redraw()
			app.on_hub("home")
			check(Draft.phase(Game.state) == "pick", "draft %d: not enough elements, not opened" % (n + 1))
			Game.state.elements = {"metal": 4.0, "organic": 4.0, "reactive": 4.0, "earth": 4.0}
			app.panel_node._redraw()
			var cost := DraftPay.payment(Game.state, app.panel_node.draft.price())
			check(["metal", "organic", "reactive", "earth"].filter(func(x): return _find_meta(app.panel_node, "suits:ring:" + x).has_node("Lit")).size() == cost.use.size(), "draft %d: the counter lights what it costs" % (n + 1))
			var any: bool = app.panel_node.draft.price().has(DraftPay.ANY)
			app.on_hub("home")
			if any:  # which element pays: another than the one in place
				check(Draft.phase(Game.state) == "pick", "draft %d: asks which element pays" % (n + 1))
				var ask: CapConfirm = app.get_children().filter(func(c): return c is CapConfirm)[-1]
				var other: String = "metal" if ask.mix != ["metal"] else "earth"
				_find_meta(ask, "core:pick:" + other).gui_input.emit(_release())
				await get_tree().process_frame
				_find_meta(ask, "pack:pay").gui_input.emit(_release())
				check(Game.state.elements[other] == 3.0, "draft %d: the one chosen paid" % (n + 1))
			check(Game.state.elements.values().reduce(func(a, b): return a + b, 0.0) == 16.0 - cost.use.values().reduce(func(a, b): return a + b, 0), "draft %d: paid" % (n + 1))
			await get_tree().process_frame
			check(app.home_face() == "add" and app.hub.muted, "draft %d: then Add, muted with no card picked" % (n + 1))
			check(_find_meta(app.panel_node, "choice:" + str(Game.state.draft.opts[0])) != null, "draft %d: its 3 cards on the mat" % (n + 1))
			var buy := _new_card()
			_find_meta(app.panel_node, "choice:" + buy).gui_input.emit(_release())
			await get_tree().process_frame
			var held_now: Dictionary = Game.state.elements.duplicate()
			app.on_hub("home")
			check(Game.state.elements == held_now, "draft %d: the pack's card is free" % (n + 1))
			check(Game.state.items.size() == 1 + 3 * DraftPacks.START + n + kept, "draft %d: one taken" % (n + 1))
			var in_list: Array = app.panel_node.inv_cards.keys()
			check(Mat.is_capstone(Mat.card(Game.state, in_list[0])), "draft %d: the capstone tops the deck's list" % (n + 1))
			var rows: Array = in_list.slice(1).map(func(x): return Mat.card(Game.state, x).points)
			var sorted := rows.duplicate()
			sorted.sort()
			check(rows.size() == 3 * DraftPacks.START + n + kept and rows.size() == Mat.deck_size(Game.state) and rows == sorted, "draft %d: it's in the deck's list, lowest points first" % (n + 1))
			check(await _until(func(): return not app.panel_node.playing and Draft.phase(Game.state) in ["pick", "map", "stations", "ready"]), "draft %d: it flies into the deck" % (n + 1))
			if Draft.phase(Game.state) == "pick":  # the packs left: more can be bought
				check(not Game.state.draft.opts.any(func(p): return p.name == pack) and _find_meta(app.panel_node, "choice:pass") != null, "draft %d: the other packs again, the one bought gone" % (n + 1))
				_find_meta(app.panel_node, "choice:pass").pressed.emit()
		check(await _until(func(): return _find_meta(app, "draft:board") != null), "draft %d: the rewards taken, then the board" % (n + 1))
		check(app.panel_node.draft._draft_cards() == false, "draft %d: no card choice before the board" % (n + 1))
		var board: DraftBoard = _find_meta(app, "draft:board")
		check(board.score.to > board.score.from and board.total < Draft.quarks(Game.state) and board._hub.muted and _find_meta(board, "draft:map") != null, "draft %d: the score pours in" % (n + 1))
		if n == 0:
			check(board.score.beat == 0 and board._face_down == 0, "draft 1: the station's stop empty till it flips")
			check(await _until(func(): return not is_instance_valid(board) or board._face_down == -1 and not board._ended), "draft 1: it flips over before the pour")
		board._tap()
		check(board._face_down == -1 and board.at == board.score.to and board.total == Draft.quarks(Game.state) and not board._hub.muted, "draft %d: a tap, all of it in" % (n + 1))
		check(board.score.nodes == ([0, 1] if n == 0 else []) and board._popped.size() == board.score.nodes.size(), "draft %d: the reward nodes it passed have popped" % (n + 1))
		check(board.score.due == (n == 2), "draft %d: a station only when its stop's reached" % (n + 1))
		if n == 0:  # the elements found and the card: gifts, one window (the user, 2026-12-17)
			check(await _until(func(): return _find_meta(app, "draft:prize") != null), "draft 1: no tap, what it found")
			check(is_instance_valid(board) and not app.panel_node.draft._draft_cards() and not _find_meta(app, "draft:board").has_meta("fx"), "draft 1: the board still open under them")
			var prize: CardPrize = _find_meta(app, "draft:prize")
			var of: Array = prize.cards
			check(of.size() == 1 and Game.state.items.has(of[0]) and prize._up[0] == (prize._levels[0] > 0) and _find_meta(prize, "prize:found") != null, "draft 1: one card, shiny only if the deck had it, the elements under it")
			var was_up: bool = prize._up[0]
			_find_meta(prize, "prize:nice").pressed.emit()
			check(DraftPath.prize(Game.state).is_empty(), "draft 1: taken")
			check(await _until(func(): return _find_meta(app, "draft:prize") == null), "draft 1: Nice, and they're gone")
			kept = 0 if was_up else 1  # in the deck already as the window opened: a new card, or one upgraded
		# no tap: it closes by itself, then the next challenge
		if n == 2:  # the station's reached: the next one chosen on the board (the user, 2026-12-12)
			check(await _until(func(): return _find_meta(app, "board:stations") != null) and not app.panel_node.draft._draft_cards(), "draft 3: 3 stations on the map")
			board._tap()
			check(is_instance_valid(board) and not board.has_meta("fx"), "draft 3: a tap beside them does nothing")
			var pick: String = Game.state.draft.opts[0]
			check(_find_meta(board, "board:challenge") != null and DraftChallenges.GENTLE.has(Game.state.draft.order.id), "draft 3: its challenge above them")
			var asked: String = Game.state.draft.order.id
			var gives := DraftStations.gives(Game.state, pick)
			check(not gives.cards.is_empty() and gives.badges.size() >= 6, "draft 3: what the station could give")
			for step in ["Close", "Go"]:  # looked at and closed; again, and taken
				_find_meta(board, "station:" + pick).gui_input.emit(_release())
				await get_tree().process_frame
				var ask: StationGives = app.get_children().filter(func(c): return c is StationGives and not c.is_queued_for_deletion())[0]
				check(ask.get_node("Window/Content/Badges").get_child_count() == gives.badges.size() and ask.get_node("Window/Content/Cards").get_child_count() == gives.cards.size(), "draft 3: a station tapped, its badges and cards")
				ask.get_node("Window/Content/Cards").get_child(0).gui_input.emit(_release())
				await get_tree().process_frame
				var card: Array = app.get_children().filter(func(c): return c is CardPop and not c.is_queued_for_deletion())
				check(card.size() == 1 and card[0].entry.name == gives.cards[0] and card[0].get_index() > ask.get_index(), "draft 3: a card tapped, its details over the window")
				for c in card:
					c.free()
				check(Draft.phase(Game.state) == "stations", "draft 3: not chosen yet")
				ask.find_child(step, true, false).gui_input.emit(_release())
				await get_tree().process_frame
			check(await _until(func(): return Draft.phase(Game.state) in ["ready", "check"]) and Game.state.draft.rival.station == pick and Game.state.draft.rival.order.id == asked, "draft 3: tapped, it's the next challenge's rival, on that challenge")
	check(await _until(func(): return Draft.phase(Game.state) == "check" and int(Game.state.draft.n) == 4), "draft: then the next challenge")
	check(not app.get_children().any(func(c): return c is OrderInfo), "draft 4: its challenge, read already, not shown again")
	check(await _until(func(): return their_turn.call() and app.hand_mat() != null and not _busy(app)), "draft 4: the hand")
	Game.state.draft.rival.score = 1000000.0
	app.draft_flow._draft_lock_in(true)
	for i in 30:  # the showdown first, its winner OK'd
		if _showdown_ok(app) != null:
			_showdown_ok(app).pressed.emit()
		if await _until(func(): return app.get_children().any(func(c): return c is RollPopup) or _showdown_ok(app) != null) and app.get_children().any(func(c): return c is RollPopup):
			break
	var lost_pop: Array = app.get_children().filter(func(c): return c is RollPopup)
	check(lost_pop.size() == 1 and lost_pop[0].offer.size() == 1 and not Game.state.get("ended") and int(Game.state.draft.n) == 5, "draft: a station lost to: 1 of its activities (the user, 2026-12-20)")
	if lost_pop.size() == 1:
		_find_meta(lost_pop[0], "station:" + lost_pop[0].offer[0]).gui_input.emit(_release())
		for tw in get_tree().get_processed_tweens():
			tw.custom_step(0.5)
	check(await _until(func(): return DraftPay.gathering(Game.state).is_empty() and Draft.phase(Game.state) == "shop"), "draft: then its shop, as a beaten one's")
	for i in 4:
		real[i] = keep[i]
	for c in app.get_children().filter(func(c): return c is EndGame or c is DraftBoard):
		c.free()
	app.end_run()
	await get_tree().process_frame
	check(app.screen is MapScreen and Progress.history[0].mode == "draft" and int(Progress.history[0].visits) == 4, "draft: in History; the map again after it")
	Game.start_draft()  # the count that fills the board ends the run: no rewards, the board fills, the results over it (the user, 2026-12-19)
	Draft.begin(Game.state, Game.state.draft.opts[0])
	while Draft.phase(Game.state) == "packs":
		Game.draft_do(DraftPacks.open_start_pack)
	Draft.welcome(Game.state)
	while not DraftPay.gathering(Game.state).is_empty():  # the opening's gift
		DraftPay.gather(Game.state, DraftPay.gathering(Game.state).opts[0])
	Game.state.draft.merge({"n": 20, "phase": "map", "unmapped": true, "stop": DraftPath.STATIONS - 1, "leg": {"from": 0.0, "to": 900.0}, "nodes": []}, true)
	Game.state.checkLog = [{"v": Draft.round_of(18), "q": 300.0}, {"v": Draft.round_of(19), "q": 300.0}]
	Game.state.draft.erase("rival")
	Draft.set_round(Game.state)
	app.open_panel("drawer")
	check(app.panel_node.stage() == 0 and Mat.stage(Game.state) == 3, "finale: the mat drawn as last seen till it's shown growing")
	app.draft_flow._draft_next()
	check(await _until(func(): return Draft.phase(Game.state) == "check" and app.hand_mat() != null and not _busy(app)) and not Draft.grand(Game.state), "finale: short of the finish, a challenge as any")
	var grew := func(): return app.get_children().filter(func(c): return c is MatExpand and not c.is_queued_for_deletion())
	check(await _until(func(): return not grew.call().is_empty()) and not app.has_node("OrderInfo") and app.panel_node.stage() == 3, "finale: the bigger mat's reveal first")
	for c in grew.call():
		c.queue_free()
		c.on_done.call()
	if app.has_node("OrderInfo"):
		app.get_node("OrderInfo").queue_free()
	app.panel_node.playing = false
	Game.state.draft.leg.to = Draft.quarks(Game.state)  # this count fills the board
	Game.state.checkLog[0].m = Game.state.items.slice(0, 3)  # the best count's cards: the test's counts are made up, with none
	app.draft_flow._draft_lock_in(true)
	check(await _until(func(): return _find_meta(app, "draft:board") != null), "finale: the count, then the board")
	var last: DraftBoard = _find_meta(app, "draft:board")
	await get_tree().process_frame
	check(not app.get_children().any(func(c): return c is EndGame), "finale: no results while the board pours (they opened twice: the user, 2026-12-20)")
	check(last.score.get("end") and last.score.to == DraftPath.STATIONS and last.score.due and app.panel == "" and not app.get_children().any(func(c): return c is LockInReward), "finale: no rewards, the mat closed, the score fills the path to its end")
	check(await _until(func(): return app.get_children().any(func(c): return c is EndGame)) and Game.state.ended and Game.state.draft.won and is_instance_valid(last) and not last.is_queued_for_deletion(),
		"finale: the run's won, the results over the board")
	var res: EndGame = app.get_children().filter(func(c): return c is EndGame)[0]
	await get_tree().create_timer(3.0).timeout
	var ends: Array = app.get_children().filter(func(c): return c is EndGame)
	check(ends.size() == 1 and ends[0] == res and is_instance_valid(res) and not res.is_queued_for_deletion(), "finale: the results open once (the user, 2026-12-20: they opened twice), got %d" % ends.size())
	check(_find_meta(res, "end:display") != null and _find_meta(res, "end:display").find_children("*", "ItemCard", true, false).size() > 0,
		"finale's results: the best display's cards")
	_find_meta(res, "end:deck").gui_input.emit(_release())
	await get_tree().process_frame
	var dl: Array = app.get_children().filter(func(c): return c is ParchDialog and c.has_node("Window/Content/Scroll/Grid") and not c.is_queued_for_deletion())
	check(dl.size() == 1 and dl[0].get_node("Window/Content/Scroll/Grid").get_child_count() > 0, "a tap on CARDS: the final deck")
	for d in dl:
		d.queue_free()
	for c in app.get_children().filter(func(c): return c is EndGame):
		c.queue_free()
	app.end_run()
	await get_tree().process_frame
	await _draft_takes(app)
	await _draft_race(app)
	# A galactic choice, its card picked: on to the board by itself (it stopped on the mat; the user, 2026-12-16)
	Game.start_draft()
	Draft.begin(Game.state, Game.state.draft.opts[0])
	while Draft.phase(Game.state) == "packs":
		Game.draft_do(DraftPacks.open_start_pack)
	Draft.welcome(Game.state)
	while not DraftPay.gathering(Game.state).is_empty():  # the opening's gift
		DraftPay.gather(Game.state, DraftPay.gathering(Game.state).opts[0])
	Game.state.draft.merge({"n": 3, "phase": "galactic", "opts": ["pulsar"], "unmapped": true, "stop": 1, "leg": {"from": 0.0, "to": 300.0}}, true)
	Game.state.draft.erase("rival")
	Game.state.checkLog = [{"v": Draft.round_of(2), "q": 300.0}]
	Draft.set_round(Game.state)
	app.open_panel("drawer")
	app.panel_node.choice = "pulsar"
	app.panel_node.draft._chosen()
	var gpick: Array = app.get_children().filter(func(c): return c is CardPick)
	check(gpick.size() == 1, "galactic: its card to pick")
	if gpick.size() == 1:
		gpick[0]._take(DraftGalactic.cosmic_cards(Game.state)[0])
	check(await _until(func(): return app.get_children().any(func(c): return c is GalacticReveal and c._end_ok)), "galactic: the change shown on its card, then a tap")
	for r in app.get_children().filter(func(c): return c is GalacticReveal):
		r._close()
	check(await _until(func(): return _find_meta(app, "draft:board") != null), "galactic: then the board, never stuck on the mat")
	Game.state.draft.merge({"phase": "galactic", "opts": ["stargaze"]}, true)  # a station's icon added
	DraftGalactic.choose_galactic(Game.state, "stargaze")
	var star: String = DraftGalactic.cosmic_cards(Game.state)[0]
	var rv := GalacticReveal.open(app, "stargaze", star)
	DraftGalactic.cosmic_card(Game.state, star)
	rv.play([])
	check(await _until(func(): return rv._end_ok) and rv._card._stations.get_child(-1).get_meta("st") == "The Observatory", "galactic: a station card's icon shown on its card")
	rv._close()
	app.end_run()
	await get_tree().process_frame
	await _draft_core(app)
	await _draft_ecosystem(app)
	await _draft_gold(app)
	finished.draft = true


## A pack of any colour asks which element pays: the one in place.
## The Station Shop's shelf: an item tapped, what pays for it lit in the stock bar, bought, its gap left.
func _shelf_buy(app: App) -> void:
	var dm: DisplayMatScreen = app.panel_node
	var s := Game.state
	var was := [s.elements.duplicate(), int(s.emptyElements), s.items.duplicate(), s.get("ups", {}).duplicate()]
	s.elements = {"metal": 2.0, "earth": 1.0}
	s.emptyElements = 0
	dm._redraw()
	var n: String = s.draft.shop.shelf[0]
	_find_meta(dm, "choice:" + n).gui_input.emit(_release())
	await get_tree().process_frame
	check(dm.choice == n and app.home_face() == "buy" and not app.hub.muted and _find_meta(dm, "shop:card") != null, "shelf: an item tapped: its card, Buy")
	check(["metal", "earth"].any(func(su): return _find_meta(dm, "suits:take:" + su) != null), "shelf: the element that pays is lit in the stock bar")
	app.on_hub("home")
	_pay_pack(app)
	check(await _until(func(): return _find_meta(dm, "choice:" + n) == null), "shelf: bought, it's off the shelf")
	check(app.get_children().any(func(c): return c.has_meta("flying")), "shelf: its icon flies into the deck")
	check(s.items.has(n) and s.draft.shop.shelf[0] == "" and Draft.phase(s) == "shop" and s.elements.values().reduce(func(a, b): return a + b, 0.0) == 2.0, "shelf: in the deck for 1 element, still in the shop")
	# Craft, on Classic's bench: the elements paid, the parts kept.
	for p in ["Furnace", "Clock"]:
		if not s.items.has(p):
			s.items.append(p)
	s.items.erase("Diamond")
	s.elements = {"earth": 2.0}
	dm._redraw()
	_find_meta(dm, "shop:craft").gui_input.emit(_release())
	check(await _until(func(): return Draft.phase(s) == "craft" and _find_meta(dm, "craft:bench") != null) and app.home_face() == "craft", "craft: the Crafting Bench")
	_find_meta(app.hub, "shop:back").gui_input.emit(_release())
	for nm in s.draft.shop.shelf.filter(func(x): return x != ""):
		check((_find_meta(dm, "shelf:owned:" + nm) != null) == s.items.has(nm), "shelf: %s, ticked only if owned" % nm)
	check(dm.page.offset_transform_position.x < 0 and _find_meta(dm, "shop:badges").scale.x == 1.0, "craft: Back, the shop slides in from the left")
	check(MatMoves.cost({"any": 1}, {"metal": 1}) == {"metal": 1} and MatMoves.cost({"earth": 1}, {}) == {"earth": 1}, "paying: the elements that leave the bar")
	for nm in ["Robot", "Homestead"]:  # the run's own capstone says what turns it gold, one to choose only what it does
		var boxes := Ability.box(nm, 250)
		check((_find_meta(boxes, "ability:goal") != null) == (DraftCaps.cap(s) == nm and not s.draft.has("gold")), "abilities: %s, the Gold box only on the run's own" % nm)
		boxes.free()
	check(await _until(func(): return Draft.phase(s) == "shop" and _find_meta(dm, "shop:craft") != null) and dm.choice == "", "craft: Back in the shop")
	_find_meta(dm, "shop:craft").gui_input.emit(_release())
	await get_tree().process_frame
	dm.inventory.flush()
	dm.draft.pick_craft("Diamond")
	await get_tree().process_frame
	check(dm.choice == "Diamond" and _find_meta(dm, "suits:take:earth") != null, "craft: picked, on the bench, what it takes lit")
	if DraftShop.can_turn(s, "sell"):  # the other tab and back
		_find_meta(dm, "trade:tab:sell").gui_input.emit(_release())
		check(Draft.phase(s) == "sell" and app.home_face() == "done" and _find_meta(dm, "sell:bench") != null, "craft: its Sell tab")
		_find_meta(dm, "trade:tab:craft").gui_input.emit(_release())
		check(Draft.phase(s) == "craft" and app.home_face() == "craft", "sell: its Craft tab")
	_find_meta(dm, "bench:close").gui_input.emit(_release())
	check(Draft.phase(s) == "shop", "craft: the bench's X: the shop")
	_find_meta(dm, "shop:craft").gui_input.emit(_release())
	await get_tree().process_frame
	dm.inventory.flush()
	dm.draft.pick_craft("Diamond")
	await get_tree().process_frame
	_find_meta(app.hub, "craft:Diamond").gui_input.emit(_release())
	app.on_hub("home")
	check(int(s.get("ups", {}).get("Diamond", 0)) == 0 and dm.playing, "craft: a second tap in a hurry isn't an upgrade")
	check(await _until(func(): return s.items.has("Diamond") and not dm.playing) and s.items.has("Furnace") and s.items.has("Clock") and s.elements.is_empty(), "craft: 2 elements paid, the parts kept, the item in the deck")
	await get_tree().process_frame
	check(not DraftShop.craftable(s).has("Diamond") and _find_meta(dm, "row:Diamond") == null, "craft: owned now: off the list")
	if Draft.phase(s) == "shop":
		_find_meta(dm, "shop:upgrade").gui_input.emit(_release())
	else:
		_find_meta(dm, "trade:tab:upgrade").gui_input.emit(_release())
	await get_tree().process_frame
	dm.inventory.flush()
	dm.draft.pick_craft("Diamond")
	await get_tree().process_frame
	check(Draft.phase(s) == "upgrade" and app.home_face() == "upgrade" and dm.choice == "Diamond" and _find_meta(dm, "row:up") != null and not dm.draft.chosen(), "upgrade: its own menu, out of elements")
	s.elements = {"earth": 2.0}
	dm._redraw()
	app.sync_hub()
	app.on_hub("home")
	check(int(s.ups.get("Diamond", 0)) == 1, "upgrade: the hub's button turns it silver")
	await _until(func(): return not dm.playing)
	_find_meta(app.hub, "shop:back").gui_input.emit(_release())
	check(await _until(func(): return Draft.phase(s) == "shop" and _find_meta(dm, "shop:craft") != null), "upgrade: then the shop")
	s.elements = was[0]
	s.emptyElements = was[1]
	s.items = was[2]  # the deck as it was, for the checks after this
	s.ups = was[3]
	dm._redraw()


func _pay_pack(app: App) -> void:
	for c in app.get_children().filter(func(c): return c is CapConfirm and not c.is_queued_for_deletion()):
		_find_meta(c, "pack:pay").gui_input.emit(_release())


## Space Station's Core through the screen: 3 elements tapped in its window, one put back, a "?" for a colour
## not held; Activate; the Supply Drop, then the card to turn silver, each in its window.
func _draft_core(app: App) -> void:
	Game.start_draft()
	Game.state.draft.opts[0] = "Space Station"
	Draft.begin(Game.state, "Space Station")
	while Draft.phase(Game.state) == "packs":
		Game.draft_do(DraftPacks.open_start_pack)
	Draft.welcome(Game.state)
	var s := Game.state
	s.draft.merge({"nodes": [], "badges": []}, true)
	Game.start_draft_check()
	app.open_panel("drawer")
	await _until(func(): return app.hand_mat() != null and not _busy(app))
	for c in app.get_children().filter(func(c): return c is OrderInfo or c is ParchDialog or c is Shutter):
		c.queue_free()
	await get_tree().process_frame
	s.elements = {"metal": 1.0, "earth": 5.0}
	s.emptyElements = 1
	var dm: DisplayMatScreen = app.panel_node
	dm._redraw()
	dm.buttons._capstone_tap("Space Station")
	var win: CapConfirm = app.get_children().filter(func(c): return c is CapConfirm)[-1]
	var act: Control = win.get_node("Window/Content/ActRow/Activate")
	var tap := func(tag: String) -> void:
		_find_meta(win, tag).gui_input.emit(_release())
		await get_tree().process_frame
	await get_tree().process_frame
	var room: Rect2 = win.get_node("Window").get_rect()
	act.gui_input.emit(_release())
	check(Mat.caps_on(s).is_empty(), "core: Activate does nothing with no elements chosen")
	for su in ["metal", "earth", "reactive"]:
		await tap.call("core:pick:" + su)
	check(win.mix == ["metal", "earth", "reactive"] and win.short.is_empty() and ["metal", "earth", "reactive"].all(func(su): return _find_meta(win, "core:line:" + su) != null) and _find_meta(win, "core:line:any") == null, "core: 3 elements chosen, a line for each (%s)" % [win.mix])
	await get_tree().process_frame
	check(win.get_node("Window").get_rect() == room, "core: the window stays as it was (%s, %s)" % [room, win.get_node("Window").get_rect()])
	await tap.call("core:pick:earth")
	check(win.mix.size() == 3, "core: a 4th isn't taken")
	await tap.call("core:slot2")
	check(win.mix == ["metal", "earth"] and act.modulate.a < 1.0, "core: a tap on a place takes it out")
	await tap.call("core:pick:organic")
	act.gui_input.emit(_release())
	check(DraftCaps.core(s) == {"metal": 1, "earth": 1, "organic": 1} and s.elements == {"earth": 4.0} and int(s.emptyElements) == 0, "core: paid, the ? for the colour not held (%s)" % [s.elements])
	var picks := func() -> Array: return app.get_children().filter(func(c): return c is CardPick and not c.is_queued_for_deletion())
	check(picks.call().size() == 1 and s.draft.press.id == "Space Station", "core: its Supply Drop to choose")
	var drop: String = DraftCaps.press_cards(s)[0]
	picks.call()[-1]._take(drop)
	await get_tree().process_frame
	check(s.mat.has(drop) and s.draft.press.id == "Silver" and picks.call().any(func(c): return c.deck == "press"), "core: then a card to turn silver, in its own window")
	var plain: String = DraftCaps.press_cards(s)[0]
	picks.call().filter(func(c): return c.deck == "press")[-1]._take(plain)
	await get_tree().process_frame
	check(Mat.level(s, plain) == 1 and not s.draft.has("press"), "core: silver, and nothing left to choose")
	await _until(func(): return not app.get_children().any(func(c): return c is CapConfirm or c is CardPick))
	dm._redraw()
	_find_meta(dm, "mat:ability").gui_input.emit(_release())
	var pops := app.get_children().filter(func(c): return _find_meta(c, "ability:pop") != null)
	check(pops.size() == 1, "core: a tap on its icon says what it does now")
	for c in pops:
		c.free()
	app.end_run()
	await get_tree().process_frame


## Ecosystem's two abilities in a challenge played through the screen: 1 more discard, its button
## pressed first, Forest cards discarded after it, the mat's combo, the count and the Quarks written down.
func _draft_ecosystem(app: App) -> void:
	Game.start_draft()
	Game.state.draft.opts[0] = "Ecosystem"
	Draft.begin(Game.state, "Ecosystem")
	while Draft.phase(Game.state) == "packs":
		Game.draft_do(DraftPacks.open_start_pack)
	Draft.welcome(Game.state)
	var s := Game.state
	s.draft.merge({"nodes": [], "badges": []}, true)
	var woods: Array = ["Sand", "Clay", "Tree", "Deer", "Canoe"]
	s.items = ["Ecosystem"] + woods + ["Water", "Glass", "Steel", "Wire", "Sugar", "Tools", "Rubber"]
	Game.start_draft_check()
	app.open_panel("drawer")
	await _until(func(): return app.hand_mat() != null and not _busy(app))
	for c in app.get_children().filter(func(c): return c is OrderInfo or c is ParchDialog or c is Shutter):
		c.queue_free()
	await get_tree().process_frame
	s.erase("order")
	s.draft.rival.score = 1.0
	var h: Dictionary = Game.check_hand()
	h.hand = woods.duplicate()
	h.deck = ["Water", "Glass", "Steel", "Wire", "Sugar", "Tools", "Rubber"]
	h.discards = []
	var dm: DisplayMatScreen = app.panel_node
	check(int(h.tosses) == int(Data.t("DRAFT_DISCARDS")) + 1, "Ecosystem: 1 more discard in a real challenge")
	dm._redraw()
	dm.picks = ["Tree", "Deer"]
	await dm.hand.hand_play()
	check(await _until(func(): return not dm.playing), "Ecosystem: 2 Forest cards played")
	var now := func() -> Dictionary: return Mat.score(Mat.on_mat(s), s, Game.ctx)
	var forest := func(sc: Dictionary) -> int:
		var g: Array = sc.combos.station.filter(func(x): return x.name == "Old Growth Forest")
		return 0 if g.is_empty() else int(g[0].k)
	var m0: Dictionary = now.call()
	s.elements = {}
	for su in Data.t("ITEM_SUIT_COST_TABLE")["Ecosystem"]:
		s.elements[su] = s.elements.get(su, 0.0) + 1.0
	check(dm.activate("Ecosystem") and not s.draft.has("press") and not app.get_children().any(func(c): return c is CardPick), "Ecosystem: its button pressed, no window to choose from")
	for c in app.get_children().filter(func(c): return c is CardPop):
		c.queue_free()
	await get_tree().process_frame
	var m1: Dictionary = now.call()
	dm.picks = ["Sand", "Clay"]
	dm.hand.hand_discard()
	await get_tree().process_frame
	var m2: Dictionary = now.call()
	var half := func() -> String: return "+%d" % ceili(h.discards.reduce(func(a, n): return a + Mat.card(s, n).points, 0.0) / 2.0)
	check(h.discards == ["Sand", "Clay"] and m2.sigs[0].label == half.call() and m2.base > m1.base and forest.call(m1) == 3 and forest.call(m2) == 5, "Ecosystem: 2 Forest cards discarded: half their points, and on top of the mat's 2 and its own card, 5 in the Forest combo (%s, %s)" % [m2.sigs, m2.combos.station])
	dm.picks = ["Canoe"]
	dm.hand.hand_discard()
	await get_tree().process_frame
	var m3: Dictionary = now.call()
	check(forest.call(m3) == 6 and m3.sigs[0].label == half.call() and m3.base > m2.base and m3.mult > m2.mult and m2.mult > m1.mult, "Ecosystem: a third: the combo and the passive grow (%s)" % [m3.combos.station])
	check(h.tosses == int(Data.t("DRAFT_DISCARDS")) - 1, "Ecosystem: both discards used")
	var bub: Label = _find_meta(dm, "mat:ability").get_node_or_null("Mult")
	check(bub != null and bub.visible and bub.text == half.call(), "Ecosystem: its points on its icon")
	check(dm.chip_nodes.has("station:Old Growth Forest"), "Ecosystem: the Forest combo on the mat (%s)" % [dm.chip_nodes.keys()])
	var beats := MatCount.score_beats(Mat.on_mat(s), m3)
	check(beats.any(func(b): return b.cards == ["Ecosystem"] and b.points == m3.capPoints) and beats.reduce(func(a, b): return a + b.points, 0.0) == m3.base + m3.colBonus, "Ecosystem: its points a beat of the count")
	check(beats.reduce(func(a, b): return a + b.mult, 0.0) == m3.mult - 1 and m3.total > m0.total, "Ecosystem: the count adds up to its multiplier")
	app.draft_flow._draft_lock_in(true)
	for i in 30:  # the showdown, its winner's OK
		if _showdown_ok(app) != null:
			_showdown_ok(app).pressed.emit()
		if await _until(func(): return _showdown_ok(app) != null or app.get_children().any(func(c): return c is LockInReward)) and _showdown_ok(app) == null:
			break
	check(app.get_children().any(func(c): return c is LockInReward), "Ecosystem: counted, the station beaten, its reward")
	Game.finish_draft_check()  # as the reward's Nice does
	check(not s.checkLog.is_empty() and int(s.checkLog[-1].q) == int(m3.total), "Ecosystem: the Quarks written down are the count's (%s, %s)" % [s.checkLog, m3.total])
	app.end_run()
	for c in app.get_children().filter(func(c): return c is Showdown or c is LockInReward or c is EndGame or c is ParchDialog or c is Shutter):
		c.queue_free()
	await get_tree().process_frame


## A capstone turns gold through the screen: its set marked in the hand, the last cards played, the
## count's x2, the moment itself, the Quarks written down.
func _draft_gold(app: App) -> void:
	Game.start_draft()
	Game.state.draft.opts[0] = "Coral Reef"
	Draft.begin(Game.state, "Coral Reef")
	while Draft.phase(Game.state) == "packs":
		Game.draft_do(DraftPacks.open_start_pack)
	Draft.welcome(Game.state)
	var s := Game.state
	s.draft.merge({"nodes": [], "badges": []}, true)
	var need: Array = DraftCaps.goal("Coral Reef")
	s.items = ["Coral Reef"] + need + ["Glass", "Steel", "Wire"]
	s.ups = {}
	s.demoStage = 3
	Game.start_draft_check()
	app.open_panel("drawer")
	await _until(func(): return app.hand_mat() != null and not _busy(app))
	for c in app.get_children().filter(func(c): return c is OrderInfo or c is ParchDialog or c is Shutter):
		c.queue_free()
	await get_tree().process_frame
	s.erase("order")
	s.draft.rival.score = 1.0
	var h: Dictionary = Game.check_hand()
	h.hand = need.slice(-2) + ["Glass"]
	h.deck = ["Steel", "Wire"]
	h.discards = []
	s.mat = need.slice(0, -2)
	var dm: DisplayMatScreen = app.panel_node
	dm._redraw()
	dm.picks = need.slice(-2)
	dm.hand.hand_play()
	var found := func() -> Array: return app.get_children().filter(func(c): return c is CollectionFound and not c.is_queued_for_deletion())
	if await _until(func(): return not found.call().is_empty() or not dm.playing) and not found.call().is_empty():  # recipes it completes
		found.call()[0].close()
	check(await _until(func(): return not dm.playing), "gold: the last 2 played")
	check(not Game.mat_score().has("goldX"), "gold: no x2 with the button off")
	s.capsOn = ["Coral Reef"]
	dm._redraw()
	var sc: Dictionary = Game.mat_score()
	check(sc.get("goldX") == 2 and sc.total == Util.js_round((sc.base + sc.colBonus) * sc.mult * sc.orderMult * 2) and Ability.gold_one("Coral Reef", "always"), "gold: the display scores x2 with the button on (%s)" % sc.total)
	var said := [false]
	app.child_entered_tree.connect(func(n): said[0] = said[0] or n.get_meta("cmp", "") == "gold:say")
	app.draft_flow._draft_lock_in(true)
	for i in 30:
		if _showdown_ok(app) != null:
			_showdown_ok(app).pressed.emit()
		if await _until(func(): return _showdown_ok(app) != null or app.get_children().any(func(c): return c is LockInReward)) and _showdown_ok(app) == null:
			break
	check(app.get_children().any(func(c): return c is LockInReward) and s.draft.has("gold") and (said[0] or not Juice.on()), "gold: turned at the count, said, then the reward")
	Game.finish_draft_check()
	check(int(s.checkLog[-1].q) == int(sc.total) and s.draft.has("doubled"), "gold: the Quarks written down are the count's, x2 used (%s, %s)" % [s.checkLog, sc.total])
	app.end_run()
	for c in app.get_children().filter(func(c): return c is Showdown or c is LockInReward or c is EndGame or c is ParchDialog or c is Shutter):
		c.queue_free()
	await get_tree().process_frame


## Missions (core/missions.gd): picked from the list, out of turns, tried again, won.
func _missions(app: App) -> void:
	for c in app.get_children().filter(func(c): return c is EndGame or c is CapstoneChoice):
		c.queue_free()
	app.end_run()
	app.run_flow._start_mode("mission")
	await get_tree().process_frame
	var win: MissionsWindow = app.get_children().filter(func(c): return c is MissionsWindow)[0]
	win._pick("idea")
	check(await _until(func(): return Game.state.get("mode") == "mission"), "missions: a tap on one starts it")
	check(await _until(func(): return not app.get_children().any(func(c): return c is Shutter)), "missions: its curtain parts")
	var ask := func(): return app.get_children().filter(func(c): return c is ConfirmDialog and not c.is_queued_for_deletion())
	Game.do_roll()
	app.on_hub("market")
	check(app.panel == "" and app.home_face() == "map", "missions: no Market")
	Game.state.visits = 9
	app.on_hub("home")
	check(ask.call().size() == 1 and not Game.state.ended, "missions: leaving on the last turn asks first")
	ask.call()[0].queue_free()
	await get_tree().process_frame
	app.go_map(true)
	var ends := func(): return app.get_children().filter(func(c): return c is EndGame and not c.is_queued_for_deletion())
	check(await _until(func(): return ends.call().size() == 1 and EndGame.title_text() == "So Close!"), "missions: out of turns, the results")
	ends.call()[0].get_node("Window/Foot/TryAgain").gui_input.emit(_release())  # green: Try Again
	check(await _until(func(): return not Game.state.ended and int(Game.state.visits) == 1), "missions: Try Again starts it over")
	check(await _until(func(): return not app.get_children().any(func(c): return c is Shutter)), "missions: again")
	Game.state.items += ["Glass", "Wire", "Battery"]
	Game.craft_raw("Light Bulb")
	await get_tree().create_timer(3.0).timeout  # the card flies away first
	check(await _until(func(): return ends.call().size() == 1 and EndGame.title_text() == "Mission Complete!"), "missions: won, the results")
	var eg: EndGame = ends.call()[0]
	check(eg.has_node("Window/Foot/NextMission"), "missions: won offers Next Mission")
	eg.get_node("Window/Foot/Other").gui_input.emit(_release())  # brown: Missions
	await get_tree().process_frame
	check(app.get_children().any(func(c): return c is MissionsWindow), "missions: back to the list")
	for c in app.get_children().filter(func(c): return c is MissionsWindow or c is ModePick):
		c.queue_free()
	finished.missions = true


## The run's last turn (24): leaving the station plays the "Final Score!"
## shutter and opens the mat; Home counts it and the run is complete.
func _final_score(app: App) -> void:
	Progress.trophies = {}  # an earlier section may have won them today
	Game.start_run("Coral Reef")
	await get_tree().process_frame
	Game.state.visits = int(Data.t("RUN_COMPLETE_VISIT"))
	Game.state.rolledHere = true
	Game.state_changed.emit()
	check(app.home_face() == "map", "turn 24: Home says Map")
	app.on_hub("home")
	check(Game.state.get("finalCheckPending") == true, "turn 24: the final check is pending")
	check(await _until(func(): return app.panel == "drawer" and not _busy(app)), "turn 24: the shutter opens the mat")
	for k in 2:  # a fresh run's first check and challenge: the rules, then the challenges tip
		await get_tree().process_frame
		for c in app.get_children().filter(func(c): return c is ParchDialog and c.tip_id in ["matRules", "orderTip"]):
			c.close()
	check(await _until(func(): return app.get_children().any(func(c): return c is OrderInfo)), "turn 24: the Grand Exhibition shows")
	_dismiss(app)
	check(app.home_face() == "play" and Game.check_hand() != null, "turn 24: the final check is played with a hand")
	app.check_flow.hand_lock_in()
	await _medal(app)
	check(await _until(func(): return Game.state.get("runComplete") == true), "turn 24: the count completes the run")
	check(await _until(func(): return app.get_children().any(func(c): return c is EndGame and c._completing)), "turn 24: Run Complete shows")
	var eg: EndGame = app.get_children().filter(func(c): return c is EndGame)[0]
	var tiles := eg.find_children("*", "TrophyTile", true, false)
	check(not tiles.is_empty(), "Run Complete: the trophies won, as tiles")
	tiles[0].gui_input.emit(_release())
	var about: Array = app.get_children().filter(func(c): return c is TrophyDetail)
	check(about.size() == 1 and about[0].id == tiles[0].id, "a tap on one says what it's for")
	about[0].close()
	finished.final_score = true


## The final count's medal window (the user, 2026-11-29): the medal the
## score earns, the meter in its three medal segments; Nice ends the run.
func _medal(app: App) -> void:
	var total: float = Game.mat_score().total
	check(await _until(func(): return app.get_children().any(func(c): return c is LockInReward)), "the final count: the medal window opens")
	var dlg: LockInReward = app.get_children().filter(func(c): return c is LockInReward)[0]
	check(dlg.medal == Orders.medal(total) and Game.state.get("runComplete") != true, "it shows the score's medal, before the run completes")
	var qm := dlg.get_node_or_null("MeterBar/Meter") as QuarkMeter
	check(qm != null and qm._grand and qm._passed == mini(Orders.medal(total), 3), "its meter: the medal segments passed")
	dlg._done()


## Converts 3 of the first element held 3+ into one Fe (or C) through the
## tray: FROM from the picker, TO from the picker, then the arrow.
func _convert(app: App) -> bool:
	var three: Array = Game.state.elements.keys().filter(func(s): return Game.state.elements[s] >= 3)
	if three.is_empty():
		return false
	var from: String = three[0]
	var to := "Fe" if from != "Fe" else "C"
	var before_from := Catalog.count(Game.state, from)
	var before_to := Catalog.count(Game.state, to)
	app.open_panel("convert")
	check(app.home_face() == "close", "Convert open: Home says Close")
	var tray: ConvertTray = app.panel_node
	for side in ["from", "to"]:
		tray._pick(side)
		var p: ElementPicker = app.get_children().filter(func(c): return c is ElementPicker).back()  # the last one's freed only at frame end
		p.queue_free()
		p.on_pick.call(from if side == "from" else to)
	tray.do_convert()
	check(Catalog.count(Game.state, from) == before_from - 3 and Catalog.count(Game.state, to) == before_to + 1, "converted 3 %s into 1 %s" % [from, to])
	check(tray.from == "" and tray.to == "", "the tray resets after converting")
	app.close_panel()
	# A short suit tax's badge: Convert, an element of that suit already set to make.
	var row := ShopRow.make(Catalog.entry("Tree"), 300, func(_n, _r): pass, func(_n): pass)
	var saved: Dictionary = Game.state.elements
	Game.state.elements = {}
	add_child(row)
	var tax: Array = row.find_children("*", "Panel", true, false).filter(func(n): return str(n.get_meta("cmp", "")).begins_with("tax:short:"))
	if not tax.is_empty():
		Tap._down = null
		tax[0].gui_input.emit(_release())
		check(app.panel_node is ConvertTray and Data.t("SUIT_CORE_ELEMENTS")["organic"].has((app.panel_node as ConvertTray).to), "a short suit tax opens Convert on an element of that suit")
		app.close_panel()
	row.queue_free()
	Game.state.elements = saved
	await get_tree().process_frame
	return true


## The Market's moments, as crafts land: the run's first square ever opens
## the tray; a later one only puts "!" on the Market button; every square
## pays one "?" on Nice, a finished row nothing more. (The crafts are
## stood in for by owning the items: the screens react to the same state.)
func _market(app: App) -> void:
	for c in app.get_children():
		if c is EndGame:
			c.queue_free()
	Game.start_run("Coral Reef")
	await get_tree().process_frame
	var row: Array = Market.lines()[0].map(func(i): return Game.state.bingoCard[i])
	var own := func(n):
		Game.state.items.append(n)
		Market.check_lines(Game.state)
		Game._changed()
	var q: int = Util.get_or(Game.state, "emptyElements", 0)
	own.call(row[0])
	check(await _until(func(): return app.panel == "market"), "the first Market square opens the tray")
	check(await _nice(app) and await _until(func(): return Util.get_or(Game.state, "emptyElements", 0) == q + 1), "its ? is paid on Nice")
	check(await _until(func(): return app.panel == ""), "the tray closes again after the square")
	own.call(row[1])
	check(await _nice(app) and app.panel == "" and Game.state.get("marketUnseen") == true, "a later square: its ? window without the tray, and the Market button marked")
	check(await _until(func(): return Util.get_or(Game.state, "emptyElements", 0) == q + 2 and Game.state.pendingBingoClears.is_empty()), "Nice pays the square's ?")
	app.on_hub("market")
	check(app.panel == "market" and not Game.state.marketUnseen and app.home_face() == "map", "the Market button opens the tray (Home reads Map) and clears its mark")
	await get_tree().process_frame
	_vtap(_find_meta(app.panel_node, "market:unknown").get_global_rect().get_center())
	check(await _until(func(): return app.get_children().any(func(c): return c is ParchDialog and c.get_index() > app.panel_node.get_index())) and app.panel == "market", "a Market Unknown square opens its window over the tray")
	for c in app.get_children().filter(func(c): return c is ParchDialog):
		c.queue_free()
	Tap._down = null  # the later sections send bare releases
	await get_tree().process_frame
	app.on_hub("home")
	check(app.panel == "", "Home closes the tray")
	own.call(row[2])
	await _nice(app)
	own.call(row[3])
	await _nice(app)
	check(await _until(func(): return Util.get_or(Game.state, "emptyElements", 0) == q + 4 and Game.state.bingoLinesCompleted.has(0)), "a finished row: its squares paid, the row nothing more")
	# Crafting a square from the open Market: its Crafting Bench, Craft.
	await get_tree().process_frame
	var name := ""
	for i in Market.lines()[1] + Market.lines()[2]:  # (every square has a suit cost: the balloon pays it)
		if not Catalog.owns(Game.state, Game.state.bingoCard[i]):
			name = Game.state.bingoCard[i]
			break
	var e: Dictionary = Catalog.entry(name)
	var needs := Catalog.needs_of(e.reqs)
	for it in needs.items:  # what it takes, handed over
		if not Catalog.owns(Game.state, it.name):
			Game.state.items.append(it.name)
	for sym in needs.els:
		Game.state.elements[sym] = needs.els[sym]
	var cost := Game.suit_cost_need(name)
	for su in cost:  # the suit cost, in the suit's first element
		var el: String = Data.t("SUIT_CORE_ELEMENTS").get(su, Data.t("SUIT_CORE_ELEMENTS").values()[0])[0]
		Game.state.elements[el] = Catalog.count(Game.state, el) + cost[su]
	_squares_reset(app)
	if app.panel != "market":  # the row's own tray may still be open (the button would close it)
		app.on_hub("market")
	var bench := MarketCraft.open(app, name)
	var shop_row: ShopRow = bench.get_node("Bench").get_children().filter(func(c): return c is ShopRow)[0]
	var plays := app.market_plays
	shop_row.on_craft.call(name, Rect2(100, 400, 60, 35))  # its Craft button
	if not Game.suit_cost_need(name).is_empty():
		_pay_balloon(app, Game.suit_cost_need(name))
	check(Catalog.owns(Game.state, name), "crafted %s from its Market square" % name)
	check(await _until(func(): return not is_instance_valid(bench) or bench.is_queued_for_deletion()), "the Crafting Bench closes once it's made")
	check(await _until(func(): return app.market_plays > plays), "the square bounces in the open tray")
	check(await _nice(app), "its ? window")
	check(await _until(func(): return not app.market_playing), "and the tray settles")
	# The tray closed in the middle of its bounces: the sequence still ends
	# (it used to stop on the freed tray, its tap blocker left on screen).
	var kids := app.get_child_count()
	app.market_flow._market_sequence([0], [])
	app.close_panel()
	check(await _until(func(): return not app.market_playing) and app.get_child_count() <= kids, "a tray closed mid-bounce: the sequence still ends, nothing left blocking taps")
	app.close_panel()
	finished.market = true


## The To-Do List, a quest log: the hub button opens it (Home reads Close);
## the hint opens the breakdowns down to its suggestion; a quest shows its
## parts bar and folds on a tap; a tree row's 🔍 tracks (and pins) a part; a
## new pin asks "Track it?", and "Don't ask again" remembers the answer.
func _todo(app: App) -> void:
	Game.start_run("Coral Reef")
	await get_tree().process_frame
	Progress.prefs.pinnedItems = ["Metropolis"]
	TodoTray.expanded.clear()
	TodoTray.hint_open = false
	app.on_hub("jobs")
	check(app.panel == "todo" and app.home_face() == "close", "the To-Do List opens (Home reads Close)")
	var tray: TodoTray = app.panel_node
	tray.hint_open = true
	tray._open_hint_paths()
	var hint = Game.todo_hint()
	check(hint != null and TodoTray.expanded.has("refroot/Metropolis"), "the hint opens the breakdown it's in (%s)" % [hint.name if hint else null])
	tray.hint_open = false
	tray._redraw()
	await get_tree().process_frame
	var pc := RefTree.parts(Catalog.entry("Metropolis"))
	check(_find_meta(app.panel_node, "todo:bar:%d/%d" % [pc.x, pc.y]) != null, "the quest shows its parts bar (%d/%d)" % [pc.x, pc.y])
	TodoTray.detail = ""
	tray._redraw()
	_find_meta(app.panel_node, "todo:quest:Metropolis").gui_input.emit(_release())
	check(TodoTray.detail == "Metropolis" and _find_meta(app.panel_node, "todo:details") != null, "a tap on an item opens its details panel")
	await get_tree().process_frame
	var cost := _find_meta(app.panel_node, "suitcost:Metropolis")
	if cost and cost.get_child_count() > 0:  # step 27: a suit icon explains itself
		cost.get_child(0).gui_input.emit(_release())
		await get_tree().process_frame
		var sv: Array = app.get_children().filter(func(c): return c is SuitSpend and c.view_suit != "")
		check(sv.size() == 1 and _find_meta(sv[0], "suitview:title") != null and not _find_texts(sv[0]).any(func(t): return t.begins_with("×")),
			"a suit icon's tap: the suit's balloon, its name over its elements, no counts")
		for c in sv:
			c.queue_free()
	await get_tree().create_timer(0.5).timeout  # slid in
	_vtap(_find_meta(app.panel_node, "todo:close").get_global_rect().get_center())  # a real tap: the panel it's in is rebuilt under it
	Tap._down = null
	check(TodoTray.detail == "" and _find_meta(app.panel_node, "todo:details") == null, "✕ closes the details panel")
	await get_tree().process_frame
	_find_meta(app.panel_node, "todo:quest:Metropolis").gui_input.emit(_release())
	await get_tree().process_frame
	var comp: String = Catalog.needs_of(Catalog.entry("Metropolis").reqs).items.filter(func(it): return not Catalog.owns(Game.state, it.name))[0].name
	Game.set_tracked(null)
	await get_tree().process_frame
	check(_find_meta(app.panel_node, "todo:tip") != null, "untracked, the list says how to track a part")
	var find_track := func(): return _find_meta(app.panel_node, "todo:track:" + comp)
	find_track.call().gui_input.emit(_release())
	check(Game.ctx.tracked == comp and Progress.is_pinned(comp), "a tree row's 🔍 tracks %s and pins it (its own quest)" % comp)
	await get_tree().process_frame
	var rows: Array = app.panel_node._list.get_children().filter(func(c): return String(c.get_meta("cmp", "")).begins_with("todo:quest:") and not c.is_queued_for_deletion())
	check(not rows.is_empty() and rows[0].get_meta("cmp") == "todo:quest:" + comp, "the tracked item tops the list")
	_find_meta(app.panel_node, "todo:below").gui_input.emit(_release())
	check(TodoTray.detail == "", "a tap under the rows closes the details panel")
	TodoTray.detail = "Metropolis"
	app.panel_node._redraw()
	await get_tree().process_frame
	check(TodoTray.lead() == "Metropolis", "the quest holding the tracked part leads")
	await get_tree().process_frame
	find_track.call().gui_input.emit(_release())
	check(Game.ctx.tracked == null, "a second tap stops tracking it")
	app.on_hub("jobs")
	check(app.panel == "", "the To-Do List button closes it again")
	# Pinning never tracks by itself: the first pin asks.
	Progress.prefs.pinAsked = false
	Progress.prefs.autoTrackOnPin = false
	App.pin("Plastic")
	var ask := app.get_children().filter(func(c): return c is ConfirmDialog and not c.is_queued_for_deletion())
	check(Progress.is_pinned("Plastic") and Game.ctx.tracked == null and ask.size() == 1, "a new pin asks \"Track it?\" and doesn't track")
	ask[0].get_node("Window/Content/Buttons/Yes").gui_input.emit(_release())
	check(Game.ctx.tracked == "Plastic" and not Progress.prefs.pinAsked, "Track it tracks it")
	App.pin("Plastic")
	App.pin("Plastic")
	ask = app.get_children().filter(func(c): return c is ConfirmDialog and not c.is_queued_for_deletion())
	check(ask.size() == 1, "asked again while Don't ask again is off")
	_find_meta(ask[0], "confirm:check").gui_input.emit(_release())
	ask[0].get_node("Window/Content/Buttons/Cancel").gui_input.emit(_release())
	check(Progress.prefs.pinAsked and not Progress.prefs.autoTrackOnPin and Game.ctx.tracked == null, "Don't ask again + Not now: Auto-track on pin stays off")
	await get_tree().process_frame
	App.pin("Plastic")
	App.pin("Plastic")
	check(not app.get_children().any(func(c): return c is ConfirmDialog and not c.is_queued_for_deletion()), "never asked again")
	Progress.prefs.pinAsked = true
	Progress.prefs.pinnedItems = ["Metropolis"]
	finished.todo = true


## Card pop-ups: a station's element chip opens Convert on it; an element card; an item's
## card drills into a component (Back returns), pins, and an element part
## swaps to the element card; a tap closes each.
func _cards(app: App) -> void:
	# Hard Mode's uses left (the user, 2026-11-28): on the full card and the
	# Inventory's cards, never on the hand's card.
	Game.start_run("Coral Reef", "hard")
	Game.state.items.append("Water")
	Game.state.itemUses = {"Water": 1}
	app.show_card("Water")
	var hp := app.get_children().filter(func(c): return c is CardPop)
	var hand_card := CardPop.side_card("Water", 120, true)
	check(hp.size() == 1 and _find_meta(hp[0], "uses") != null and hand_card.find_child("Uses", true, false) == null,
		"hard: x/3 on the full card, not on the hand's")
	hand_card.free()
	for c in hp:
		c.queue_free()
	app.open_panel("drawer")
	await get_tree().process_frame
	check(_find_meta(app.panel_node, "uses") != null, "hard: x/3 on the Inventory's cards")
	app.close_panel()
	# An Unknown Element spent (the user, 2026-11-28): the pick shows "+1 <name>" and flies in.
	Game.state.emptyElements = 1
	var up := UnknownPick.open(app)
	var sym0: String = Catalog.sorted_dice(Catalog.station(Game.ctx.current))[0]
	var had := Catalog.count(Game.state, sym0)
	up._take(sym0, up.get_node("Window/Chips").get_child(0))
	check(Catalog.count(Game.state, sym0) == had + 1 and app.get_children().any(func(c): return c is Label and c.text.begins_with("+1 ")),
		"an Unknown Element's pick: +1 and its name on screen")
	# The run's first check with no item cards (the user, 2026-11-27): Mouse's
	# two lines (1/2, 2/2, the next check's turn), then the Lock In as usual.
	Game.start_run("Coral Reef")
	Game.state.items = Game.state.items.filter(func(n): return Catalog.entry(n) == null)  # elements only
	Game.ctx.travelPromptFor = "The Power Plant"
	app.open_panel("drawer")
	await get_tree().process_frame
	var eh = Game.check_hand()
	check(eh != null and eh.hand.is_empty() and eh.deck.is_empty(), "an empty first check: no cards to deal")
	for p in ["codex", "todo", "market", "convert", "drawer"]:
		app.open_panel(p)
		if p != "drawer" and p != "convert":
			check(app.home_face() in ["close", "map"], "a challenge: the hub's middle button closes %s" % p)
		app.on_hub("home") if p != "drawer" else app.close_panel()
		check(app.panel == "drawer" and app.hand_mat() != null, "a challenge: Back from %s is the challenge, never the map" % p)
	var next_turn := Orders.check_round(Game.state) + int(Data.t("MAT_CHECK_EVERY"))
	app.check_flow.auto_lock_in()
	await get_tree().process_frame
	var said: String = app.mouse.get_node("Bubble/Text").get_parsed_text()
	check(app.mouse.showing and said.begins_with("Looks like you haven't crafted") and app.mouse.get_node("Bubble/Tour/Step").text == "1/2" and app.has_node("EmptyCheckBlock"), "an empty first check: Mouse says so (1/2), the game waits")
	app.mouse.next_step.emit()
	said = app.mouse.get_node("Bubble/Text").get_parsed_text()
	check(said.contains("turn %d!" % next_turn) and app.mouse.get_node("Bubble/Tour/Step").text == "2/2", "then when the next check is (2/2): %s / %s" % [said, app.mouse.get_node("Bubble/Tour/Step").text])
	app.mouse.next_step.emit()
	check(not app.mouse.showing and await _until(func(): return app.get_children().any(func(c): return c is LockInReward)), "then the Lock In as usual (no bonus dice)")
	for c in app.get_children():
		if c is LockInReward or c.name == "EmptyCheckBlock":
			c.queue_free()
	Game.start_run("Coral Reef")
	app.close_panel()
	await get_tree().process_frame
	var open := func(cls): return app.get_children().filter(func(c): return is_instance_of(c, cls) and not c.is_queued_for_deletion())
	var chip: Control = app.screen.get_node("Scroll/Page/Chips").get_child(0)
	var press := _release()
	press.pressed = true
	chip.gui_input.emit(press)
	chip.gui_input.emit(_release())
	var sym: String = Catalog.sorted_dice(Catalog.station(Game.ctx.current))[0]
	check(app.panel == "convert" and app.panel_node.to == sym, "a station's element chip opens Convert with it picked to convert into")
	app.close_panel()
	# The list view (the user, 2026-11-26): rows across the screen, a tap puts
	# the item on the Crafting Bench; the next arrival is back in the card view.
	StationScreen.list_mode = true
	app.screen._redraw()
	await get_tree().process_frame
	var first: String = StationScreen.shop_entries(Game.ctx.current)[0].name
	var lrow := _find_meta(app.screen, "st:" + first)
	check(lrow != null and lrow.size.x > app.size.x * 0.9, "the list view's rows stretch across the screen")
	if lrow:
		lrow.gui_input.emit(_release())
		await get_tree().process_frame
		check(app.screen.open_card == first and _find_meta(app.screen, "bench") != null, "a list row's tap: the item on the Crafting Bench")
	Game.ctx.screen = "map"
	Game.state_changed.emit()
	Game.ctx.screen = "station"
	Game.state_changed.emit()
	await get_tree().process_frame
	check(not StationScreen.list_mode, "arriving at a station: the card view again")
	# The Crafting Bench: a missing element in the card's recipe opens Convert on it.
	var shop: Array = StationScreen.shop_entries(Game.ctx.current)
	var want = shop.filter(func(e): return e.reqs.any(func(r): return r.kind == "element" and Catalog.count(Game.state, r.name) == 0))
	if want.is_empty():
		check(false, "a station card needs an element not held (for the bench test)")
	else:
		app.open_card(want[0].name)
		await get_tree().process_frame
		var missing: String = want[0].reqs.filter(func(r): return r.kind == "element" and Catalog.count(Game.state, r.name) == 0)[0].name
		var need := _find_meta(app.screen, "need:" + missing)
		check(need != null, "the bench's recipe marks %s as missing" % missing)
		check(app.hub.face == "craft" and app.hub.muted and _find_meta(app.screen._drawer, "suits:ring:?") != null, "Craft greyed in the hub, the whole element bar on the bench")
		app.on_hub("home")
		check(app.screen.open_card == want[0].name, "a greyed Craft stays on the bench")
		if need:
			need.gui_input.emit(_press(Vector2.ZERO))
			need.gui_input.emit(_release())
			check(app.panel == "convert" and app.panel_node.to == missing, "a missing element on the Crafting Bench opens Convert with it on the To side")
			check(app.panel == "convert" and app.panel_node.bench_item == want[0].name and is_instance_valid(app.panel_node._bench) and _find_meta(app.panel_node._bench, "craft:" + want[0].name) != null,
				"and the card's Crafting Bench rides on the tray, Craft and all")
		app.close_panel()
		app.open_card("")
	# The bench's picture and its component icons open the full card (step 21).
	var with_part: Array = shop.filter(func(e): return e.reqs.any(func(r): return r.kind != "element"))
	if not with_part.is_empty():
		app.open_card(with_part[0].name)
		await get_tree().process_frame
		var row := _find_meta(app.screen, "row:" + with_part[0].name)
		var opens: Array = row.find_children("*", "Control", true, false).filter(func(c): return c.has_meta("opens")) if row else []
		for o in opens:
			o.gui_input.emit(_press(Vector2.ZERO))
			o.gui_input.emit(_release())
			var pops: Array = app.get_children().filter(func(c): return c is CardPop and not c.is_queued_for_deletion())
			check(not pops.is_empty() and pops[-1].entry.get("name") == o.get_meta("opens"), "the bench's %s opens the full card of %s" % ["picture" if o.name == "IconBox" else "component", o.get_meta("opens")])
			for c in pops:
				c.queue_free()
		check(opens.size() >= 2, "the bench's picture and a component icon open cards")
		app.open_card("")
	# A hand card's pop-out (crafted): no ⚛ marks or ticks on its parts.
	var plain := CardPop.side_card(want[0].name if not want.is_empty() else "Water", 150, true)
	app.add_child(plain)
	var quarks := plain.find_children("*", "TextureRect", true, false).filter(func(t): return t.texture != null and t.texture.resource_path.ends_with("btn_quark.webp"))
	check(quarks.is_empty(), "a hand card's pop-out has no ⚛ convert marks")
	plain.queue_free()
	# The mat's combo chips and 🏆.
	var three: Array = StationScreen.shop_entries(Game.ctx.current).filter(func(e): return Catalog.mat_card(e.name) != null).slice(0, 3).map(func(e): return e.name)
	for n in three:
		if not Game.state.items.has(n):
			Game.state.items.append(n)
	Game.state.mat = three.duplicate()
	app.open_panel("drawer")
	await get_tree().process_frame
	var chipn: Control = app.panel_node.chip_nodes.get("station:" + Game.ctx.current)
	check(chipn != null, "three cards from this station: its combo chip")
	if chipn:
		Tap._down = null
		chipn.gui_input.emit(_release())
		var ci: Array = open.call(ComboInfo)
		check(ci.size() == 1 and ComboInfo.cards_for("station", Game.ctx.current).size() >= 3, "a tap on a combo chip lists the cards making it")
		for c in ci:
			c.queue_free()
	check(_find_meta(app.panel_node, "hand:collections") == null, "no Collections button while they're out of the game")
	# As at a challenge (the user, 2026-12-03): the view buttons, the filter and
	# "?" in a row under the mat.
	var dmi := app.panel_node as DisplayMatScreen
	check(_find_meta(dmi, "tab:Elements").position.y == _find_meta(dmi, "btn:rules").position.y and _find_meta(dmi, "hand:lab").position.y == _find_meta(dmi, "btn:rules").position.y and _find_meta(dmi, "inv:filter").position.y == _find_meta(dmi, "inv:listview").position.y,
		"as at a challenge: the views, the Combo Lab and ? in a row under the mat, the filter in the corner")
	dmi.inventory.flush()
	var shown_n: int = dmi.inv_cards.size()
	_find_meta(dmi, "inv:filter").gui_input.emit(_release())
	var names0: Array = dmi.inv_cards.keys()
	var st0: String = ""
	for st in Data.t("STATION_TRACKER_ORDER"):  # a station some cards have and some don't
		var k := names0.filter(func(n): return Catalog.mat_card(n).stations.has(st)).size()
		if k > 0 and k < names0.size():
			st0 = st
			break
	print("filter test: %s of %d cards" % [st0, names0.size()])
	_find_meta(dmi, "filter:" + st0).gui_input.emit(_release())
	dmi.inventory.flush()
	var kept: Array = dmi.inv_cards.keys()
	check(DisplayMatScreen.filt_st.has(st0) and kept.size() < shown_n and kept.all(func(n): return Catalog.mat_card(n).stations.has(st0)),
		"the filter: a station tapped shows only its cards")
	_find_meta(dmi, "inv:filterclear").gui_input.emit(_release())
	dmi.inventory.flush()
	check(DisplayMatScreen.filt_st.is_empty() and dmi.inv_cards.size() == shown_n, "Clear shows everything again")
	DisplayMatScreen.filter_open = false
	Game.state.mat = []
	app.close_panel()
	# A crafted card leaves the Crafting Bench.
	var craftable = shop.filter(func(e): return Catalog.can_craft(Game.state, e) and Game.suit_cost_payable(e.name) and not Catalog.owns(Game.state, e.name))
	if not craftable.is_empty():
		app.open_card(craftable[0].name)
		app.show_card(craftable[0].name)
		var full: CardPop = app.get_children().filter(func(c): return c is CardPop).back()
		await get_tree().process_frame
		check(full.bench_row() != null and app.home_face() == "craft" and _find_meta(app.hub, "craft:" + craftable[0].name) != null and not app.hub.muted, "a shop item's full card has a Crafting Bench below, Craft in the hub")
		app.hub.pressed.emit("codex")
		await get_tree().process_frame
		check(app.panel == "codex" and not is_instance_valid(full) and app.hub.z_index == 0, "the hub works under it, and closes the card")
		app.close_panel()
		app.show_card(craftable[0].name)
		full = app.get_children().filter(func(c): return c is CardPop).back()
		app.show_card("Water")
		check(full.entry.name == "Water" and app.get_children().filter(func(c): return c is CardPop and not c.is_queued_for_deletion()).size() == 1, "a part tapped on its bench opens in the same card")
		full.show_item(craftable[0].name)
		full = app.get_children().filter(func(c): return c is CardPop).back()
		if not Game.state.items.is_empty():
			full.show_item(Game.state.items[0], true)
			check(not full.is_queued_for_deletion() and full._bench == null, "a crafted part opened from it: no bench, still open")
		app.panel = "drawer"
		full.show_item(craftable[0].name)
		check(full._bench == null, "none over the Display Mat")
		app.panel = ""
		full.show_item(craftable[0].name)
		app.hub.pressed.emit("home")
		if not Game.state.items.has(craftable[0].name):
			_pay_balloon(app, Game.suit_cost_need(craftable[0].name))
		check(Game.state.items.has(craftable[0].name), "the hub's Craft makes it")
		var was: String = Game.ctx.screen
		app.on_hub("home")
		check(Game.ctx.screen == was and app.home_face() != "craft", "a second tap in a hurry isn't the Map's")
		check(app.screen.open_card == "", "a crafted card leaves the Crafting Bench")
		check(full.is_queued_for_deletion(), "and its full card closes")
		await get_tree().process_frame
		check(app.hub.z_index == 0, "the hub back in its place")
	# The shop cards' bottom-left circle: the tracked item's icon on what it
	# still needs (a tap: the To-Do List, lit there), else the pin.
	var top_item = shop.filter(func(e): return not Catalog.owns(Game.state, e.name) and not Catalog.still_needed(Game.state, e.name).is_empty())
	if not top_item.is_empty():
		Game.ctx.tracked = top_item[0].name
		Game._changed()
		await get_tree().process_frame
		var comp = Catalog.still_needed(Game.state, top_item[0].name).filter(func(n): return _find_meta(app.screen, "st:slot:" + n) != null)
		check(_find_meta(app.screen, "st:slot:" + top_item[0].name) != null, "the tracked item's own card has the pin circle")
		if not comp.is_empty():
			var slot := _find_meta(app.screen, "st:slot:" + comp[0])
			slot.gui_input.emit(_press(Vector2.ZERO))
			slot.gui_input.emit(_release())
			check(app.panel == "todo" and TodoTray.focus == comp[0] and TodoTray.expanded.has("refroot/" + top_item[0].name), "a component's tracked-item circle opens the To-Do List, its breakdown open to it")
			app.close_panel()
			check(TodoTray.focus == "", "closing the To-Do List lets go of it")
		Game.ctx.tracked = null
	app.show_element_card(sym)
	check(open.call(ElementCard).size() == 1, "an element card opens")
	open.call(ElementCard)[0].get_node("Card").gui_input.emit(_release())
	await get_tree().process_frame
	check(open.call(ElementCard).is_empty(), "a tap closes the element card")
	# Every card's components in one row inside the card, the longest smaller, bar Planet (its 16 elements wrap).
	var odd := []
	var small := []
	for n in Data.t("CORE_ITEM_NAMES"):
		app.show_card(n)
		var cp: CardPop = open.call(CardPop)[0]
		var row: Control = cp.get_node("Card/Parts")
		if n != "Planet" and (row.size.y > 32 * CardPop.FIT + 1 or row.get_children().any(func(c): return not c.is_queued_for_deletion() and c.position.x + c.size.x > row.size.x + 1)):
			odd.append(n)
		if cp.last_scale < CardPop.FIT:
			small.append(n)
		cp.free()
	check(odd.is_empty() and small == ["Cruise Ship"],
		"card views: every recipe on one row %s; only the longest smaller %s" % [odd, small])
	# The combo pop-out: any number of combos stays inside its width, in 2 lines at most.
	for many in [3, 12, 40]:
		var pop_chips: Array = range(many).map(func(_i): return MatChips._counted(MatChips._icon_circle("⚡", Color.WHITE, Color.TRANSPARENT, 0, true), 3))
		var lines := MatHand.chip_lines(pop_chips, 368)
		var tops := {}
		for c: Control in lines.get_children():
			tops[c.position.y] = true
		check(lines.size.x * lines.scale.x <= 368.5 and tops.size() == (1 if many == 3 else 2), "combo pop-out: %d combos fit" % many)
		lines.free()
	app.show_card("Bridge")
	var pop: CardPop = open.call(CardPop)[0]
	check(not pop.get_node("Actions/Back").visible, "a fresh card has no Back")
	var item_part = pop.get_node("Card/Parts").get_children().filter(func(c): return c.has_meta("cmp") and not c is Label).front()
	check(item_part != null, "Bridge shows an item among its components")
	if item_part != null:
		item_part.gui_input.emit(_release())
		check(pop.entry.name != "Bridge" and pop.get_node("Actions/Back").visible, "a component opens its card, with Back")
		pop.get_node("Actions/Back").gui_input.emit(_release())
		check(pop.entry.name == "Bridge" and not pop.get_node("Actions/Back").visible, "Back returns to Bridge")
	var was := Progress.is_pinned("Bridge")
	pop.get_node("Actions/Pin").gui_input.emit(_release())
	check(Progress.is_pinned("Bridge") != was, "📌 on the card pins it")
	pop.get_node("Actions/Pin").gui_input.emit(_release())
	pop.get_node("Card").gui_input.emit(_release())
	await get_tree().process_frame
	check(open.call(CardPop).is_empty(), "a tap closes the card")
	app.show_card("Steel")  # elements and an item
	pop = open.call(CardPop)[0]
	var el_part = pop.get_node("Card/Parts").get_children().filter(func(c): return c is Label and c.has_meta("cmp")).front()
	check(el_part != null, "Steel shows an element among its components")
	if el_part != null:
		el_part.gui_input.emit(_release())
		await get_tree().process_frame
		check(open.call(CardPop).is_empty() and open.call(ElementCard).size() == 1, "an element component swaps to its element card")
	for c in open.call(ElementCard) + open.call(CardPop):
		c.queue_free()
	await get_tree().process_frame
	# After a craft (C5): the small card, flying off by itself; a capstone's
	# card with its banner, then (once closed) the items it unlocked.
	for c in app.get_children():  # rolls the run section never collected: the reveal waits for a clear screen
		if c is RollPopup:
			c.free()
	Game.last_tax = {}
	Game.crafted.emit("Glass")  # two kept items (Sand, Limestone), no elements
	var peeks := func(): return app.get_children().filter(func(c): return c.has_meta("peek") and not c.is_queued_for_deletion())
	var fx := func(): return app.get_children().filter(func(c): return c.has_meta("craft_fx") and not c.is_queued_for_deletion())
	check(peeks.call().size() == 1, "a craft pops up its small card")
	var keeps: Array = fx.call().filter(func(c): return c is ItemCard)
	check(keeps.size() == 2 and keeps[0].get_index() < app.hub.get_index(), "a craft's kept items peek up from behind the hub")
	check(await _until(func(): return peeks.call().is_empty()), "the small card flies into the Inventory")
	check(await _until(func(): return fx.call().is_empty()), "the kept items go back down, freed")
	var el_item: Dictionary = Data.t("ENTRIES").filter(func(e): return e.tier != "CAPSTONE" and e.reqs.any(func(r): return r.kind == "element" and not r.catalyst))[0]
	var n_spent: int = el_item.reqs.filter(func(r): return r.kind == "element" and not r.catalyst).size()
	Game.crafted.emit(el_item.name)
	check(fx.call().size() == 1 and fx.call()[0].get_child_count() == n_spent, "a craft's spent elements rise onto its card, one square each (%s: %d)" % [el_item.name, n_spent])
	check(await _until(func(): return fx.call().is_empty() and peeks.call().is_empty()), "they pop and are freed; the card flies off")
	Game.state.items.append("Metropolis")
	Game.crafted.emit("Metropolis")
	var cel: Array = open.call(CardPop)
	check(cel.size() == 1 and cel[0].entry.name == "Metropolis", "a capstone opens its card")
	check(await _until(func(): return fx.call().is_empty()), "a capstone's craft pieces play out over its card and are freed")
	if cel.size() == 1:
		cel[0].queue_free()
	check(await _until(func(): return open.call(UnlockReveal).size() == 1), "then New Items Unlocked")
	for c in open.call(UnlockReveal):
		c.queue_free()
	Game.state.items.erase("Metropolis")
	finished.cards = true


## The Items screen: the hub's Items opens it (Home reads Close); search
## keeps only matches; a row opens its breakdown; 📌 on a row pins; Item
## Info on a card opens the screen at that item; Items again closes it.
func _items(app: App) -> void:
	Game.start_run("Coral Reef")
	app.close_panel()
	await get_tree().process_frame
	app.on_hub("codex")
	check(app.panel == "codex" and app.home_face() == "close", "the hub's Items opens the Items screen (Home reads Close)")
	var scr: ItemsScreen = app.panel_node
	scr.flush()
	app.on_hub("codex")
	check(app.panel == "" and is_instance_valid(scr) and not scr.visible, "closed, it's hidden")
	app.on_hub("codex")
	check(app.panel_node == scr and scr.visible and scr._scroll.scroll_vertical == 0, "opened again: the same one, its rows kept")
	var rows := func(): return scr._rows.filter(func(r): return is_instance_valid(r) and not r.is_queued_for_deletion())
	var open_items: Array = Data.t("ENTRIES").map(func(e): return e.name).filter(func(n): return Catalog.item_open(Game.state, n))
	var uniq := {}
	for n in open_items:
		uniq[n] = true
	check(rows.call().size() == uniq.size(), "one row per open item (%d)" % uniq.size())
	scr.get_node("Bar/Search").text_changed.emit("steel")
	var shown: Array = rows.call().filter(func(r): return r.visible)
	check(not shown.is_empty() and shown.all(func(r): return ItemsScreen._matches(Catalog.entry(r.item), "steel")), "searching keeps only the matches")
	scr.get_node("Bar/Search").text_changed.emit("")
	var row: RefRow = rows.call().filter(func(r): return r.item == "Bridge")[0]
	row.gui_input.emit(_press(Vector2(100, 400)))  # a finger that drags the list by this row
	row.gui_input.emit(_release(Vector2(100, 340)))
	await get_tree().process_frame
	check(not TodoTray.expanded.has("refroot/Bridge"), "dragging the list by a row doesn't open it (Tap)")
	var ds: DragScroll = app.get_children().filter(func(c): return c is DragScroll)[0]
	var bar: VScrollBar = scr._scroll.get_v_scroll_bar()
	check(scr._scroll.scroll_deadzone > 100000, "Godot's own list drag is off (DragScroll's instead)")
	row = rows.call().filter(func(r): return r.item == "Bridge")[0]
	await get_tree().process_frame
	var y0 := bar.value
	var lpm := OS.low_processor_usage_mode
	ds._input(_press(Vector2(100, 600)))  # the finger goes down on a row (rows stop input: Godot's drag never saw them)
	row.gui_input.emit(_press(Vector2(100, 600)))
	for i in 8:
		ds._input(_drag(Vector2(100, 600 - 12 * (i + 1))))
	check(absf(bar.value - (y0 + 96 - 12)) < 1.0, "a drag on a row scrolls the list with the finger (past the slop: %.0f -> %.0f)" % [y0, bar.value])
	check(not OS.low_processor_usage_mode, "every frame drawn while a finger is down")
	var held := bar.value
	ds._input(_release(Vector2(100, 504)))
	row.gui_input.emit(_release(Vector2(100, 504)))
	for i in 5:
		await get_tree().process_frame
	check(not TodoTray.expanded.has("refroot/Bridge"), "a drag never taps the row")
	check(bar.value > held, "a quick release flings the list on")
	ds._input(_press(Vector2(100, 400)))
	row.gui_input.emit(_press(Vector2(100, 400)))
	ds._input(_release(Vector2(100, 400)))
	row.gui_input.emit(_release(Vector2(100, 400)))
	var stopped := bar.value
	await get_tree().process_frame
	await get_tree().process_frame
	check(bar.value == stopped and not TodoTray.expanded.has("refroot/Bridge"), "a press on a flinging list stops it and isn't a tap")
	check(OS.low_processor_usage_mode == lpm, "low processor mode back once nothing moves")
	bar.value = y0
	DragScroll.caught = false  # the later checks press rows without _input (which resets it each press)
	row = rows.call().filter(func(r): return r.item == "Bridge")[0]
	row.gui_input.emit(_press(Vector2(100, 400)))
	row.gui_input.emit(_release(Vector2(103, 404)))  # a tap: the finger stayed put
	Tap._down = null  # the other checks send bare releases
	await get_tree().process_frame
	check(TodoTray.expanded.has("refroot/Bridge"), "a tap on a row opens its breakdown")
	row = rows.call().filter(func(r): return r.item == "Bridge")[0]
	check(row.get_node("Tree").get_child_count() > 0, "the breakdown shows under the row")
	var apple: RefRow = rows.call().filter(func(r): return r.item == "Apple")[0]
	var banana: RefRow = rows.call().filter(func(r): return r.item == "Banana")[0]
	Game._changed()
	check(rows.call().has(apple) and rows.call().has(banana) and rows.call().size() == uniq.size(), "a change keeps the rows it doesn't touch (not rebuilt)")
	var was := Progress.is_pinned("Banana")
	banana.get_node("Pin").gui_input.emit(_release())
	await get_tree().process_frame
	check(Progress.is_pinned("Banana") != was and (rows.call().filter(func(r): return r.item == "Banana")[0].get_parent().name == "PinTable") == Progress.is_pinned("Banana"),
		"📌 on a row pins it (into the Pinned table)")
	check(rows.call().has(apple) and (not is_instance_valid(banana) or not rows.call().has(banana)), "pinning makes only that row again")
	if Progress.is_pinned("Banana") != was:
		Progress.toggle_pin("Banana")
	app.on_hub("codex")
	check(app.panel == "", "Items again closes it")
	finished.items = true


## Collections: a station's set complete on the mat brings its window
## (Nice!: found, a Star); its row has no on/off switch;
## from the title screen a clue costs Stars and opens as a gift; Combo Lab
## swaps in a sandbox run and Exit puts the real one back, unsaved.
func _collections(app: App) -> void:
	Mat.collections_on = true  # out of the game for now, kept working
	for c in app.get_children().slice(app.hub.get_index() + 1):
		if c is Control:
			c.queue_free()
	Game.load_snapshot(JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/mat_visit18.json")))
	Progress.prefs.everUnlockedMatCollections = ["ocean-complete", "city-complete"]
	Game.state.mat = []
	for c in Mat.collections():
		if c.id in ["bakery-complete", "deep-mine-complete"]:
			for n in c.items:
				if not Game.state.mat.has(n):
					Game.state.mat.append(n)
	Progress.prefs.collectionClues = {}
	Progress.prefs.stars = 7
	app.close_panel()
	for i in 2:
		await get_tree().process_frame
	var top := func(cls): return app.get_children().filter(func(c): return is_instance_of(c, cls) and not c.is_queued_for_deletion())
	check(top.call(CollectionFound).size() == 1 and top.call(CollectionFound)[0].collections.map(func(c): return c.id) .all(func(id): return id in ["bakery-complete", "deep-mine-complete"]) and top.call(CollectionFound)[0].collections.size() == 2, "two complete on the mat, never found: one window for both")
	top.call(CollectionFound)[0].get_node("Window/Content/Add").gui_input.emit(_release())
	check(Progress.prefs.everUnlockedMatCollections.has("bakery-complete") and Progress.prefs.stars == 9, "both found for good, a Star each")
	await get_tree().process_frame
	var cw := CollectionsWindow.show_on(app)
	await get_tree().process_frame
	var row = cw.get_node("Window/Content/Scroll/Pad/Rows").get_children().filter(func(r): return not r.is_queued_for_deletion())[0]
	check(row.get_node_or_null("Toggle") == null, "a found collection has no on/off switch (the mat changes only by playing)")
	var rws: Array = cw.get_node("Window/Content/Scroll/Pad/Rows").get_children().filter(func(r): return r is CollectionRow and not r.is_queued_for_deletion())
	var ids: Array = rws.map(func(r): return r.get_meta("collection"))
	var near: Array = ids.filter(func(i): return Progress.prefs.everUnlockedMatCollections.has(i)).map(func(i): return CollectionRow.closeness(Mat.collections().filter(func(c): return c.id == i)[0]))
	var sorted_near := near.duplicate()
	sorted_near.sort()
	sorted_near.reverse()
	check(near == sorted_near and _find_meta(cw, "coll:legend").visible and _find_meta(cw, "coll:more") != null, "in a run: found collections closest-to-done first, a legend, how many are left")
	var on_mat_item: String = Game.state.mat[0] if not Game.state.mat.is_empty() else ""
	var tile := _find_meta(cw, "coll:item:" + on_mat_item) if on_mat_item != "" else null
	check(on_mat_item == "" or tile == null or tile.get_meta("place") == "mat", "a tile says its item is on the mat")
	cw.close()
	cw = CollectionsWindow.show_on(app, true)
	cw.get_node("Window/Content/Shop/One").gui_input.emit(_release())
	check(Progress.prefs.stars == 9 - int(Data.t("CLUE_COST")) and top.call(ClueOpen).size() == 1, "one clue: its Stars spent, a gift to open")
	var gift: ClueOpen = top.call(ClueOpen)[0]
	gift._card()
	check(gift.get_node("Window/Content/CardHolder").get_child_count() == 1 and gift.get_node("Window/Content/Next/Text").text == "Done", "the gift opens to its clue card")
	gift.get_node("Window/Content/Next").gui_input.emit(_release())
	check(top.call(ClueOpen).is_empty(), "Done closes it")
	cw.close()
	var real := Game.state
	app.lab_flow.open_combo_lab()
	check(Game.ctx.get("comboLab") == true and Game.state != real and Game.state.items.size() > real.items.size() and not app.hub.visible, "Combo Lab: a sandbox run, every item, no hub")
	var ldm := app.panel_node as DisplayMatScreen
	var it: String = Game.state.items.filter(func(n): return Catalog.mat_card(n) != null and not Mat.is_capstone(Catalog.mat_card(n)))[0]
	ldm.on_card_input(_release(), it)
	await get_tree().process_frame
	check(Game.state.mat.has(it) and _find_meta(ldm, "hand:viewer:" + it) != null and _find_meta(ldm, "mat:add") == null, "the lab: a tap puts a card on the mat and in its compact row (no Add / Remove)")
	ldm.on_card_input(_release(), it)
	check(not Game.state.mat.has(it) and ldm.selected == it, "a second tap takes it off; it stays on the bench")
	ldm.on_card_input(_release(), it)
	app.lab_flow.close_combo_lab()
	check(Game.state == real and app.hub.visible and not Game.ctx.get("comboLab", false), "Exit puts the real run back")
	Mat.collections_on = false
	# The Challenge Test (card playing, tried in the lab): a copy of the run at
	# the picked check, a hand to play; Lock In goes back to the lab.
	var real_mat: Array = real.mat.duplicate()
	app.lab_flow.open_combo_lab()
	var lab := Game.state
	app.get_node("LabBar/Test").gui_input.emit(_release())
	var pick: Array = top.call(ParchDialog).filter(func(d): return d.has_node("Window/Content/Rounds/R12"))
	check(pick.size() == 1, "Challenge Test opens the round picker")
	pick[0].get_node("Window/Content/Rounds/R12").gui_input.emit(_release())
	await get_tree().process_frame
	for c in top.call(OrderInfo):
		c.queue_free()
	var hd: Dictionary = Game.state.get("hand", {})
	check(Game.state != real and Game.state != lab and int(Game.state.visits) == 12 and Game.state.order != null, "the test: a copy of the run at check 12, with its challenge")
	check(hd.get("hand", []).size() == int(Data.t("HAND_START")) and Game.state.mat.is_empty(), "the hand dealt; the mat cleared for the check")
	var dm := app.panel_node as DisplayMatScreen
	check(not dm._scroll.visible and _find_meta(app.hub, "hand:discard") != null and _find_meta(dm, "hand:lockin") == null and _find_meta(app.hub, "hand:draw") != null, "the hand in place of the item list; Discard and Draw on the hub (Inventory and Market), no Lock In")
	check(_find_meta(dm, "tab:Elements") != null and app.hub.visible and app.hub.hand and app.hub.face.begins_with("pass") and not app.hub.muted, "the page's tabs show in a check too (the user, 2026-11-28); the hub's middle button is Pass with nothing picked")
	check(app.hub.off.get("jobs") == true and _find_meta(dm, "settings") != null and app.hub.get_node("Inv/Label").text == "Discard" and app.hub.get_node("Market/Label").text == "Draw" and app.hub.off.get("inv") == true, "the To-Do List greyed, Settings in the corner (the user, 2026-12-13); Discard greyed with nothing picked")
	var vb := _find_meta(dm, "tab:Display Mat")
	check(_find_meta(dm, "hand:goal") == null and vb != null and _find_meta(dm, "hand:pass") == null and _find_meta(dm, "btn:rules") == null and vb.modulate != Color.WHITE,
		"no Goal, Pass or ? button; the page's view buttons, the one showing greyed")
	check(_find_meta(dm, "hand:deck") != null, "the deck's button")
	_find_meta(dm, "hand:deck").gui_input.emit(_release())
	check(dm.browsing and dm._scroll.visible and _find_meta(dm, "hand") == null, "the deck tapped: the whole Inventory, no hand")
	check(_find_meta(dm, "mat:add") == null, "browsing: no Add / Remove (the mat changes only by playing)")
	check(app.hub.face == "hand" and not app.hub.muted, "the hub's middle button: Back to Hand")
	app.hub.pressed.emit("home")
	check(not dm.browsing and not dm._scroll.visible and _find_meta(dm, "hand:deck") != null, "Back to your hand")
	var page_was: Panel = dm.page
	var first: String = hd.hand[0]
	dm.hand._lift(first)
	check(dm.page == page_was and dm.picks == [first], "picking a card doesn't rebuild the mat")
	check(dm._qm._gain.visible and not app.hub.muted, "picked: what it adds shows under the score; Play in full colour")
	check(_find_meta(dm.page, "hand:landing") != null, "picked: the slot it would take lights up")
	var deck_n: int = hd.deck.size()
	app.on_hub("home")
	check(Game.state.mat == [first] and hd.hand.size() == int(Data.t("HAND_START")) and hd.deck.size() == deck_n - 1 and Game.state.matPlays == [[first]], "Play: the card on the mat, the hand refilled 1 for 1")
	var flying := func(): return app.get_children().filter(func(c): return c.has_meta("flying") and not c.is_queued_for_deletion()).size()
	dm = app.panel_node as DisplayMatScreen
	check(flying.call() == 1 and dm.mat_nodes[first].modulate.a == 0.0, "the played card flies to its slot (hidden there until it lands)")
	check(HandView._arrive.has(hd.hand[-1]), "the refill rises from below")
	var counted: float = dm._sc.total
	check(dm._qm.score() < counted, "the score waits for the cards to land")
	dm.hand._lift(hd.hand[0])
	check(dm._qm.score() == counted and is_instance_valid(dm.play_show), "picking the next card meanwhile: the score is whole at once, the landing goes on")
	dm.hand._lift(hd.hand[0])
	check(MatHand.power(50, 1000, 0) == 0 and MatHand.power(100, 1000, 0) == 1 and MatHand.power(250, 1000, 0) == 2 and MatHand.power(500, 1000, 0) == 3, "a play lands by its share of the goal")
	check(MatHand.power(600, 1000, 700) == 2 and MatHand.power(-5, 1000, 0) == 0, "the strongest only for the best play so far")
	check(await _until(func(): return flying.call() == 0 and dm.mat_nodes[first].modulate.a == 1.0), "the flight ends: its copy freed, the card shows in its slot")
	for i in 3:  # the pick put back: its redraw first
		await get_tree().process_frame
	PlayShow.start(dm, [first], {first: Rect2(20, 600, 90, 120)}, 0.0, 3, {"combos": [{"kind": "component", "name": "Steel", "k": 3}], "complete": [], "cols": []})
	var fast := Engine.time_scale
	Engine.time_scale = 1.0  # a landing is over in one of the fast frames
	var ps: PlayShow = dm.play_show
	check(await _until(func(): return is_instance_valid(ps) and is_instance_valid(ps._banner)) and dm.mat_nodes[first].modulate.a == 0.0, "down but not settled: still over the capstone button")
	check(dm.play_show._banner.position.y > dm.page.position.y + dm.page.size.y, "the play's combos show over the hand, not the board")
	Engine.time_scale = fast
	dm._redraw()
	check(flying.call() == 0 and dm.play_show == null and dm.mat_nodes[first].modulate.a == 1.0 and dm.mat_nodes[first].offset_transform_scale == Vector2.ONE and dm.page.offset_transform_position == Vector2.ZERO and dm._qm.score() == counted, "a redraw mid-landing: everything in its place, the score whole")
	dm._redraw()
	var afresh := DisplayMatScreen.make()
	app.add_child(afresh)
	await get_tree().process_frame
	await get_tree().process_frame
	check(_mat_look(dm) == _mat_look(afresh), "the mat kept from one redraw to the next looks like a new one")
	afresh.free()
	dm.hand._lift(hd.hand[0])
	var on_mat: Array = dm.mat_nodes.values().map(func(c): return Rect2(c.position, c.size).grow(-2))
	var lit: Array = []
	for n in dm.page.get_children():
		for l in n.get_children():
			if l.get_meta("cmp", "") == "hand:landing":
				lit.append(Rect2(l.position, l.size))
	check(not lit.is_empty() and not lit.any(func(r): return on_mat.any(func(m): return m.intersects(r))), "a pick's landing lights only open slots, never a card already there")
	dm.hand._lift("")
	# Face value (the user, 2026-11-28): every bigger card in the hand lights a whole slot, never half of one.
	var bigs: Array = hd.hand.filter(func(n): return not Mat.is_tier1(Catalog.mat_card(n)))
	var full_h: float = dm.mat_nodes[first].size.y if not Mat.is_tier1(Catalog.mat_card(first)) else -1.0
	if not bigs.is_empty() and full_h > 0:
		var r: Array = dm.hand._landings([bigs[0]])
		check(r.size() == 1 and absf(r[0].size.y - full_h) < 1.0, "a bigger card's landing is a whole slot (%s)" % [r])
	var was_found: Array = Progress.prefs.everUnlockedMatCollections.duplicate()
	var mat_was: Array = Game.state.mat
	# A challenge's cards (BandCard): every icon on its line, in the card, all one size.
	for nm in ["Sand", "Planet", "Cruise Ship", "Water", "Lighthouse"]:
		var c: Dictionary = Mat.card(Game.state, nm)
		for o in [{"hand": true}, {"mini": true}]:
			var bc := BandCard.of(nm, o)
			bc.size = Vector2(72, 130) if o.has("hand") else Vector2(90, 62)
			add_child(bc)
			var icons: Array = bc.get_node("Stations").get_children() + bc.get_node("Pips").get_children()
			var lines := {}
			for ic in icons:
				lines[roundi(ic.global_position.y - bc.global_position.y)] = true
			check(icons.size() == c.stations.size() + c.pips.size() and lines.size() <= (2 if o.has("hand") else 1) and icons.all(func(ic): return ic.size.is_equal_approx(icons[0].size) and Rect2(bc.global_position, bc.size).encloses(ic.get_global_rect())), "%s's icons: one size, no wrapping, on the card (%s)" % [nm, o])
			check(bc.get_node("Badge/Num").text == str(int(c.points)) and bc.icons_for("station", c.stations[0]).size() == 1, "%s: its points and its station" % nm)
			bc.free()
	# 5 in one row; then 4 below, the top row building to 4; the 9th below, the 10th on top.
	for n in range(1, 11):
		var rows := HandView.rows_of(range(n))
		check(rows.map(func(r): return r.size()) == ([n] if n <= 5 else [4, n - 4] if n <= 8 else [5, n - 5]), "a hand of %d: %s" % [n, rows])
	var wr := StationScreen.wide_row("Bicycle", 354)
	var glows := wr.find_children("*", "", true, false).map(func(n): return n.get_meta("glow", ""))
	check(Mat.card(Game.state, "Bicycle").pips.all(func(su): return glows.has("suit:" + su)) and Mat.card(Game.state, "Bicycle").stations.all(func(st): return glows.has("station:" + st)), "an item's row: its suits and stations")
	var part: Control = wr.find_children("*", "", true, false).filter(func(n): return String(n.get_meta("glow", "")).begins_with("component:") and n.get_parent() != wr)[0]
	Tap._down = null
	part.gui_input.emit(_release())
	var part_pops := app.get_children().filter(func(c): return c is CardPop)
	check(part_pops.size() == 1 and "component:" + part_pops[0].entry.name == part.get_meta("glow"), "an item's row: a component tapped, its card")
	for c in part_pops:
		c.free()
	wr.free()
	# A recipe a play completes: its window first (the item, its parts, what it pays), then the cards land.
	var col := {"items": ["Glass", "Wire", "Battery"]}
	var plays_was: Array = Game.state.matPlays.duplicate(true)
	var hand_before: Array = hd.hand.duplicate()
	var items_before: Array = Game.state.items.duplicate()
	Game.state.mat = col.items.slice(1)
	hd.hand[0] = col.items[0]
	for n in col.items:
		if not Game.state.items.has(n):
			Game.state.items.append(n)
	Game._changed()
	dm = app.panel_node as DisplayMatScreen
	dm.hand._lift(col.items[0])
	dm.hand.hand_play()
	await get_tree().process_frame
	var reveal: Array = top.call(CollectionFound)
	check(reveal.size() == 1 and reveal[0].collections.any(func(c): return c.id == "recipe:Light Bulb" and c.items.size() == 3) and not reveal[0].get_node("Window/Content/Add").visible and not Game.state.mat.has(col.items[0]), "a play that completes a recipe: its window first, no button, the card not played yet")
	check(await _until(func(): return Game.state.mat.has(col.items[0])), "then the card lands")
	check(top.call(CollectionFound).is_empty(), "the recipe's window went by itself, no second one")
	# A recipe and a new station set in one window; recipes alone: it goes by itself.
	var bulb := {"id": "recipe:Light Bulb", "name": "Light Bulb", "items": col.items, "bonus": 10.0}
	var bakery: Dictionary = Mat.collections(true).filter(func(c): return c.id == "bakery-complete")[0]
	Progress.prefs.everUnlockedMatCollections = []
	var cf := CollectionFound.show_on(app, [bakery, bulb])
	await get_tree().process_frame
	var made := cf.get_node("Window/Content/CardHolder/Rows").get_children()
	check(cf.collections == [bulb, bakery] and made.size() == 2 and not made[0].get_node("Over/New").visible and made[1].get_node("Over/New").visible, "one window: the new one marked, a station's set last")
	check(made[1].get_node("Art").visible and not made[0].get_node("Art").visible and made[0].get_node("Pad/Box/Plate/Head/Bonus").text == "+10", "a station's set has its picture; a recipe says what it pays")
	check(Progress.is_found(bakery.id) and cf.get_node("Window/Content/Add").visible, "the new one found, waits for Nice")
	cf.get_node("Window/Content/Add").gui_input.emit(_release())
	CollectionFound.show_on(app, [bulb])
	check(await _until(func(): return top.call(CollectionFound).is_empty()), "none new: it goes by itself")
	await _until(func(): return flying.call() == 0)
	Game.state.matPlays = plays_was
	hd.hand.assign(hand_before)
	Game.state.items = items_before
	Progress.prefs.everUnlockedMatCollections = was_found
	Game.state.mat = mat_was
	Game._changed()
	dm = app.panel_node as DisplayMatScreen
	# Combo cards: those in a live group (a gold border).
	var by_st := {}
	for n in Game.state.items:
		var mc = Catalog.mat_card(n)
		if mc != null and not Mat.is_capstone(mc) and not Mat.is_tier1(mc):
			by_st[mc.stations[0]] = by_st.get(mc.stations[0], []) + [mc]
	for st in by_st:
		if by_st[st].size() >= 3:
			var three: Array = by_st[st].slice(0, 3)
			var lone = Catalog.mat_card("Water")
			var cm := MatChips.combo_members(three + [lone], Mat.score(three + [lone], {"visits": 12}, {}))
			check(three.all(func(c): return cm.has(c.name)), "three cards of a station: all combo cards")
			break
	# Several picked: Discard throws them all out, for one discard.
	var two: Array = hd.hand.slice(0, 2)
	dm.hand._lift(two[0])
	dm.hand._lift(two[1])
	check(dm.picks == two and _find_meta(dm, "hand:viewer:" + two[1]) != null, "two hand cards picked: the last tapped in the row above")
	var raised := dm.hand_view.get_children().filter(func(c): return c.picked).map(func(c): return c.item)
	check(dm.hand_view.get_child_count() == hd.hand.size() and raised.size() == 2 and two.all(func(n): return raised.has(n)), "both ticked in their places, every card still there")
	dm.hand._lift(two[1])
	check(dm.picks == [two[0]], "a picked card tapped again goes back; the other stays picked")
	dm.hand._lift(two[1])
	var tosses: int = hd.tosses
	var held: Array = hd.hand.duplicate()
	Tap._down = null
	_find_meta(app.hub, "hand:discard").gui_input.emit(_release())
	check(hd.hand.size() == int(Data.t("HAND_START")) and hd.discards == two and hd.tosses == tosses - 1, "Discard: both cards out for one discard, the hand refilled")
	check(flying.call() == 2 and hd.hand.filter(func(n): return not held.has(n)).all(func(n): return HandView._arrive.has(n)), "the discards fly off, the refills rise")
	dm = app.panel_node as DisplayMatScreen
	_find_meta(dm, "hand:deck").gui_input.emit(_release())
	dm.inventory.flush()
	var faded := func(n): return _find_meta(dm, "inv:" + n) != null and _find_meta(dm, "inv:" + n).modulate != Color.WHITE
	var deck_left: Array = Game.state.items.filter(func(n): return not (Game.state.mat.has(n) or hd.hand.has(n) or hd.discards.has(n)) and _find_meta(dm, "inv:" + n) != null and Data.t("ITEM_TIER").get(n) != "CAPSTONE")
	check(faded.call(two[0]) and faded.call(first) and faded.call(hd.hand[0]) and (deck_left.is_empty() or not faded.call(deck_left[0])), "browsing: the mat's, the hand's and the discards faded, the deck's not")
	await get_tree().process_frame
	check(_find_meta(dm, "where:hand") != null and _find_meta(dm, "where:discard") != null and _find_meta(dm, "where:mat") != null, "browsing: each one's place on its corner (the user, 2026-12-17)")
	app.hub.pressed.emit("home")
	dm = app.panel_node as DisplayMatScreen
	dm.hand._lift(hd.hand[0])
	dm.blank_tap(_release())
	check(dm.picks.is_empty(), "a tap on a blank space lets go of the picks")
	var sc_was: Dictionary = dm._sc
	dm._sc = sc_was.duplicate(true)
	dm._sc.combos.station = [{"name": Catalog.mat_card(hd.hand[0]).stations[0], "k": 3, "bonus": 1.0}]
	dm.hand._lift(hd.hand[0])
	var glowing := dm.glows.size()
	dm.hand._lift(hd.hand[0])
	dm._sc = sc_was
	check(glowing > 0 and dm.glows.is_empty() and dm.viewer.get_children().all(func(c): return c.is_queued_for_deletion()), "a live combo's icon glows on the picked card; put back, no glow and nothing in the row")
	dm.on_card_input(_press(Vector2.ZERO), first)
	dm.on_card_input(_release(), first)
	var big := _find_meta(app, "mat:big")
	check(Game.state.mat.has(first) and dm.selected == "" and big != null and big.get_meta("card") == first, "a mat card tapped: shown big over its place; nothing comes off the mat")
	check(_find_meta(dm, "convert") == null, "no Convert in the check's corner (it's on the Elements page)")
	if big:
		var bc: Control = big.get_child(1)
		await get_tree().create_timer(0.5).timeout  # its grow-in done
		var br := Rect2(bc.get_global_transform().origin, bc.size * bc.scale)
		check(Rect2(app.global_position, app.size).encloses(br), "the big card is all on screen %s" % br)
		big.get_node("Close").gui_input.emit(_release())
		await get_tree().process_frame
		check(not is_instance_valid(big) or big.is_queued_for_deletion(), "a tap anywhere puts it back")
	# An owned capstone: its chip beside the mat; a tap shows its card.
	var cap: String = Data.t("CAPSTONES").filter(func(c): return c != "Robot" and not Catalog.owns(Game.state, c))[0]  # Robot has no passive to show
	Game.state.items.append(cap)
	Game.state.capRun = {"cap": cap}
	dm._redraw()
	var cap_chip = dm.chip_nodes.get("cap:" + cap)
	check(cap_chip != null and not dm.mat_nodes.has(cap), "an owned capstone: a chip beside the mat, no slot")
	if cap_chip != null:
		Tap._down = null
		cap_chip.gui_input.emit(_release())
	var pops: Array = app.get_children().filter(func(c): return _find_meta(c, "ability:pop") != null)
	check(pops.size() == 1 and top.call(CardPop).is_empty(), "a capstone's chip tapped: its effect, not its card (the user, 2026-12-16)")
	for c in pops:
		c.free()
	for c in top.call(CardPop):
		c.queue_free()
	# The Capstones tab: two owned, a tap picks the one in use (before the first play).
	dm.view = "caps"
	var mat_then: Array = Game.state.mat
	Game.state.mat = []
	var other: String = Data.t("CAPSTONES").filter(func(n): return not Game.state.items.has(n))[0]
	Game.state.items.append(other)
	dm._redraw()
	var cap_card := _find_meta(dm, "caps:" + other) as Control
	check(cap_card != null, "the Capstones tab shows the owned capstones")
	if cap_card != null:
		Tap._down = null
		cap_card.gui_input.emit(_release())
		check(DraftCaps.cap(Game.state) == other, "a tap there picks the one in use")
	Game.state.items.erase(other)
	Game.state.capRun = {}
	Game.state.erase("capsOn")
	Game.state.mat = mat_then
	dm.view = "mat"
	Game.state.items.erase(cap)
	dm._redraw()
	dm = app.panel_node as DisplayMatScreen
	app.on_hub("inv")
	check(app.panel == "drawer", "Discard (the Inventory's place) can't close the Inventory during a challenge")
	var row_y: float = _find_meta(dm, "tab:Display Mat").position.y
	check(_find_meta(dm, "hand:collections") == null and _find_meta(dm, "hand:deck").position.y == row_y + dm.buttons._deck_down() and _find_meta(dm, "hand:deck").position.x > dm.size.x / 2, "the hand: the deck across from the view buttons, no Collections")
	dm.browse(true)
	check(_find_meta(dm, "hand:collections") == null and _find_meta(dm, "hand:deck").position.y == row_y + dm.buttons._deck_down(), "the deck's list: no Collections, the way back where the deck was")
	dm.browse(false)
	# Element draws on the mat's Elements tab; Convert works as ever.
	var esym := ""
	for sym in Data.t("CLASSIC_ELEMENTS"):
		if Hand.suit_card(hd, sym) != "":
			esym = sym
			break
	Game.state.elements = {esym: 2}
	Game.state.emptyElements = 1
	Game._changed()
	dm = app.panel_node as DisplayMatScreen
	check(_find_meta(dm, "convert") == null, "no Convert in the mat's corner during a check")
	dm.view = "elements"
	dm._redraw()
	check(_find_meta(dm, "convert") != null, "Convert on the Elements page")
	dm.view = "mat"
	app.open_panel("convert")
	check(app.panel_node is ConvertTray and (app.panel_node as ConvertTray).to == "" and app.hub.face == "close", "its tray is the usual one")
	check(is_instance_valid(dm) and not dm.is_queued_for_deletion() and dm.visible, "Convert opens over the mat (the mat stays open under it)")
	var over := _find_meta(app.floats, "convert")
	check(over != null, "the Convert button shows over its tray")
	if over:
		Tap._down = null
		over.gui_input.emit(_release())
		check(app.panel == "drawer" and app.panel_node == dm, "a tap on it closes the tray, back to the same mat")
		app.open_panel("convert")
	app.on_hub("home")
	check(app.panel == "drawer" and Game.state.get("hand") == hd, "closing it goes back to the hand")
	dm = app.panel_node as DisplayMatScreen
	Tap._down = null
	_find_meta(app.hub, "hand:draw").gui_input.emit(_release())
	var tray: ConvertTray = dm.draw_tray
	check(dm.view == "mat" and tray != null and _find_meta(tray, "el:" + esym) != null and app.hub.active.get("market", false), "Draw opens its tray of elements over the hand")
	var suit_cards := Hand.suit_cards(hd, esym)
	var want_card: String = suit_cards[-1]  # the player's pick, not just the deck's first
	var n_hand: int = hd.hand.size()
	_find_meta(tray, "el:" + esym).gui_input.emit(_release())
	check(dm.draw_tray == null, "a tapped element: the tray goes")
	var picks_el: Array = top.call(CardPick)
	var shown: int = 0 if picks_el.size() != 1 else picks_el[0].find_children("*", "Control", true, false).filter(
		func(c): return str(c.get_meta("cmp", "")).begins_with("pick:") and c.get_meta("cmp") != "pick:tier1").size()
	check(picks_el.size() == 1 and hd.hand.size() == n_hand and shown == suit_cards.size(),
		"Elements tab: a tapped element opens a pick of its suit's deck cards and every tier 1 card (%d of %d)" % [shown, suit_cards.size()])
	if picks_el.size() == 1:
		var pc = _find_meta(picks_el[0], "pick:" + want_card)
		check(pc != null and pc.mouse_filter == Control.MOUSE_FILTER_PASS, "the pick's cards let a drag scroll")
		Tap._down = null
		Tap._scrolled = true  # a drag that scrolled the list
		pc.gui_input.emit(_release())
		check(hd.hand.size() == n_hand, "a drag on a card never takes it")
		Tap._scrolled = false
		pc.gui_input.emit(_release())
	check(hd.hand.size() == n_hand + 1 and hd.hand.has(want_card) and Catalog.count(Game.state, esym) == 1, "Elements tab: a tapped element is spent on the card picked")
	dm = app.panel_node as DisplayMatScreen
	var hand_was: Array = hd.hand.duplicate()
	while hd.hand.size() < Hand.most():
		hd.hand.append(hd.deck.pop_back())
	ConvertTray.toggle_draw(dm)
	_find_meta(dm.draw_tray, "el:?").gui_input.emit(_release())
	check(top.call(CardPick).is_empty() and dm.draw_tray != null and dm.get_children().any(func(c): return c is Label and c.text == "Your hand is full."), "the ? with a full hand: says so, no card pick, the tray stays")
	hd.deck += hd.hand.filter(func(n): return not hand_was.has(n))
	hd.hand = hand_was
	_find_meta(dm.draw_tray, "el:?").gui_input.emit(_release())
	var cps: Array = top.call(CardPick)
	var pick_card: String = hd.deck[-1]
	check(cps.size() == 1, "the ? opens the card pick")
	if cps.size() == 1:
		cps[0]._take(pick_card)
	check(hd.hand.has(pick_card) and int(Game.state.emptyElements) == 0 and app.panel == "drawer", "an Unknown Element picks any card from the deck")
	dm = app.panel_node as DisplayMatScreen
	dm.view = "elements"
	dm._redraw()
	dm.hand._lift(hd.hand[0])
	check(dm.view == "mat" and dm.picks.size() == 1, "picking a card on the Elements page turns back to the mat")
	dm.hand._lift("")
	dm.hand._played_at = -MatHand.PASS_AFTER
	check(app.hub.face.begins_with("pass"), "put back, the hub says Pass")
	app.on_hub("home")
	var done_ask: Array = top.call(ConfirmDialog)
	check(done_ask.size() == 1 and Game.check_hand() != null, "Done with a card that still fits: asks first")
	if done_ask.size() == 1:
		done_ask[0].on_yes.call()
		done_ask[0].queue_free()
	check(await _until(func(): return not top.call(LockInReward).is_empty()), "Lock In counts, then the reward")
	top.call(LockInReward)[0].on_done.call()
	top.call(LockInReward)[0].queue_free()
	check(Game.state == lab and not Game.state.has("hand") and app.get_node("LabBar/Test").text.contains("Challenge") and not app.hub.visible, "then back to the lab")
	app.lab_flow.close_combo_lab()
	check(Game.state == real and real.mat == real_mat, "the real run is untouched")
	finished.collections = true


## Saved Layouts (the Combo Lab's now: the run's mat is locked in): the
## mat's 💾 opens it; a name and 💾 save the mat; a tap on its row puts it
## back; 🗑 asks, then deletes it.
## Draft & Craft's bottom left button, any time (the user, 2026-12-13): its map, and back as it was.
func _map_looked_at(app: App, when: String) -> void:
	var was := JSON.stringify(Game.state)
	var panel := app.panel
	_find_meta(app.hub, "draft:map").gui_input.emit(_release())
	var board: DraftBoard = _find_meta(app, "draft:board")
	check(board != null and board.score.is_empty() and _find_meta(board, "settings") != null, "%s: Map opens the map, Settings in its corner" % when)
	if board:
		_find_meta(board, "draft:map").gui_input.emit(_release())
		check(board.is_queued_for_deletion() and app.panel == panel and JSON.stringify(Game.state) == was, "%s: the map closed, all as it was" % when)


func _layouts(app: App) -> void:
	Game.load_snapshot(JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/mat_visit18.json")))
	Game.ctx.travelPromptFor = null  # between checks
	Progress.prefs.savedMatLayouts = []
	app.close_panel()
	app.open_panel("drawer")
	await get_tree().process_frame
	var locked_mat := app.panel_node as DisplayMatScreen
	check(locked_mat.locked() and _find_meta(locked_mat, "btn:💾") == null and _find_meta(locked_mat, "btn:Clear") == null and _find_meta(locked_mat, "hand:lab") != null,
		"between checks the mat is locked: no 💾, Clear or Last, a Combo Lab button")
	var run_items: Array = Game.state.items.duplicate()
	_find_meta(locked_mat, "hand:lab").gui_input.emit(_release())
	check(Game.ctx.get("comboLab") and Game.state.items == run_items and Game.state.mat.size() > 0, "the Inventory's Combo Lab: this run's items and mat")
	await get_tree().process_frame
	var mat_before: Array = Game.state.mat.duplicate()
	var save_btn: Button = app.panel_node.find_children("*", "Button", true, false).filter(func(b): return b.get_meta("cmp", "") == "btn:💾")[0]
	save_btn.pressed.emit()
	var top := func(cls): return app.get_children().filter(func(c): return is_instance_of(c, cls) and not c.is_queued_for_deletion())
	check(top.call(LayoutsWindow).size() == 1, "the mat's 💾 opens Saved Layouts")
	var lw: LayoutsWindow = top.call(LayoutsWindow)[0]
	lw.get_node("Window/Content/SaveRow/Row/Name").text = "Test mat"
	lw.get_node("Window/Content/SaveRow/Row/Save").gui_input.emit(_release())
	check(Progress.prefs.savedMatLayouts.size() == 1 and Progress.prefs.savedMatLayouts[0].items == mat_before, "💾 saves the mat under its name")
	await get_tree().process_frame
	Game.clear_mat()
	var rows := func(): return lw.get_node("Window/Content/Scroll/Pad/Rows").get_children().filter(func(r): return not r.is_queued_for_deletion())
	rows.call()[0].load_pressed.emit()
	check(Game.state.mat == mat_before and top.call(LayoutsWindow).is_empty(), "a row puts its layout back on the mat, and closes")
	LayoutsWindow.show_on(app)
	lw = top.call(LayoutsWindow)[0]
	lw.get_node("Window/Content/Scroll/Pad/Rows").get_children()[0].delete_pressed.emit()  # the new window's row (rows holds the closed one)
	var ask: Array = top.call(ConfirmDialog)
	check(ask.size() == 1, "🗑 asks first")
	ask[0].get_node("Window/Content/Buttons/Yes").gui_input.emit(_release())
	check(Progress.prefs.savedMatLayouts.is_empty(), "then deletes it")
	lw.close()
	await get_tree().process_frame
	check(app.get_node_or_null("LabBar") == null and _find_meta(app.panel_node, "hand:exit") != null, "a run's lab: no top bar, an exit in the corner")
	_find_meta(app.panel_node, "hand:exit").gui_input.emit(_release())
	await get_tree().process_frame
	check(not Game.ctx.get("comboLab") and app.panel == "drawer" and (app.panel_node as DisplayMatScreen).locked(), "Exit: back to the run's Inventory")
	var inv_mat := app.panel_node as DisplayMatScreen
	inv_mat.on_card_input(_release(), run_items[0])
	await get_tree().process_frame
	check(_find_meta(app.panel_node, "hand:viewer:" + run_items[0]) != null, "the Inventory: a tapped card shows its compact row")
	finished.layouts = true


## Professor Mouse and the tips: the first walkthrough tip (Roll) shows once,
## ✕ closes it, "✕ Hide" turns the tips off; the first "?" ever held brings
## the Unknown Element tip; How to Play runs its two windows and 7 steps.
func _tips(app: App) -> void:
	check(app.hints.hints.all(func(h): return h.target != "convert" and h.when != "check" and not h.when.contains("drawer") and h.pose is String),
		"no 💡 on Convert, the Inventory or a challenge; the new Mouse poses (the user, 2026-11-28)")
	# A clean screen: earlier sections jump between states mid-animation and
	# can leave a pop-up or an input block behind (a player can't).
	for c in app.get_children().slice(app.hub.get_index() + 1):
		if c is Control:
			c.queue_free()
	app.mouse._queue.clear()  # and no tip from an earlier section (Settings turns the tips back on)
	app.mouse.hide_tip()
	# The 💡 hints (Hints): one at a time, on the thing itself; a tap and
	# Mouse says it; once a run; "Don't show again" hides just that one.
	Progress.prefs.hints = true
	Progress.prefs.hiddenTips = []
	Game.start_run("Coral Reef")
	app.close_panel()
	var badge := func(): return app.hints._badge if app.hints._on != null and is_instance_valid(app.hints._badge) else null
	check(await _until(func(): return badge.call() != null and app.hints._on.id == "roll"), "a 💡 on Roll")
	check(badge.call() != null and badge.call().get_parent() == app.hub.button("home") and not app.mouse.showing, "on the Roll button itself; Mouse waits for a tap")
	Tap._down = null
	badge.call().gui_input.emit(_release())
	var said: String = app.mouse.get_node("Bubble/Text").text
	check(app.mouse.showing and said.contains("Roll") and app.mouse.get_node("Bubble/Hide/Row/Label").text == app.hints.hide_text, "a tap: Mouse says it, with Don't show again ('%s')" % said)
	check(app.hints.seen("roll") and badge.call() == null, "tapped: seen this run, the 💡 gone")
	app.mouse.get_node("Bubble/Hide").gui_input.emit(_release())
	check(not app.mouse.showing and Progress.tip_hidden("roll") and Hints.enabled(), "Don't show again hides just that hint")
	check(app.mouse.get_node("Bubble/Hide/Row/Label").text != app.hints.hide_text, "and Mouse's Hide is itself again")
	Game.state.hintsSeen = []
	for i in 10:
		await get_tree().process_frame
	check(badge.call() == null or app.hints._on.id != "roll", "a hidden hint stays hidden (next run too)")
	Progress.prefs.hiddenTips = []
	check(await _until(func(): return badge.call() != null and app.hints._on.id == "roll"), "unhidden, it's back")
	Game.state.rolledHere = true
	Game._changed()
	check(await _until(func(): return app.hints.seen("roll")), "its moment passed while it was out: seen this run")
	Progress.prefs.hints = false
	check(await _until(func(): return badge.call() == null and app.hints._on == null), "hints off: no 💡")
	Game.state.emptyElements = 1
	Game._changed()
	for i in 3:
		await get_tree().process_frame
	check(not app.get_children().any(func(c): return c is UnknownTip), "the first \"?\" held: no window (it's a hint)")
	# The map's tracked-item badges say what they mean when tapped.
	Game.ctx.tracked = "Coral Reef"
	app.go_map()
	check(await _until(func(): return app.screen is MapScreen and app.screen.get_node("Area/Badges").get_child_count() > 0), "the map shows the tracked item's badges")
	for b: Control in app.screen.get_node("Area/Badges").get_children():
		Tap._down = null
		b.gui_input.emit(_release())
		var bub = app.screen._bubble
		var txt: String = bub.get_child(0).get_parsed_text() if is_instance_valid(bub) else ""
		check(txt.contains("tracking") or txt.contains("are here"), "a tapped badge says what it means ('%s')" % txt)
	app.show_elements()
	var dialogs := func(): return app.get_children().filter(func(c): return c is ParchDialog and not c.is_queued_for_deletion())
	check(dialogs.call().size() == 1, "The 16 Elements: the periodic table")
	dialogs.call()[0].pressed.emit("Next")
	await get_tree().process_frame
	var els: Array = dialogs.call().filter(func(c): return c is TutElements)
	check(els.size() == 1 and els[0].get_node("Window/Content/Scroll/Grid").get_child_count() == 16, "then the 16 elements")
	els[0].pressed.emit("Next")
	await get_tree().process_frame
	check(dialogs.call().is_empty(), "Next closes it")
	finished.tips = true


## Tracking: a 📌 on an Items row tracks it (the pill shows it); the 🔍
## button opens the pins tray, a chip there stops (and restarts) tracking; the
## pill opens the item's card with its tracking banner.
func _pins(app: App) -> void:
	Game.start_run("Coral Reef")
	app.close_panel()
	await get_tree().process_frame
	check(Game.ctx.tracked == null, "a new run tracks nothing (the player picks before Start)")
	Game.track("Coral Reef")
	await get_tree().process_frame
	var floats := func(): return app.floats.get_children().filter(func(c): return not c.is_queued_for_deletion())
	var btn = func(): return floats.call().filter(func(c): return c.get_meta("cmp", "") == "pins").front()
	check(floats.call().size() == 2, "the 🔍 button and the tracked pill")
	app.open_items()
	await _until(func(): return app.panel_node._rows.any(func(r): return r.item == "Steel"))  # its rows come a few a frame
	var row: RefRow = app.panel_node._rows.filter(func(r): return r.item == "Steel")[0]
	row.get_node("Pin").gui_input.emit(_release())
	await get_tree().process_frame
	check(Game.ctx.tracked == "Coral Reef" and Progress.is_pinned("Steel"), "a 📌 tap pins, tracking stays (Auto-track on pin is off)")
	Game.track("Steel")
	app.close_panel()
	await get_tree().process_frame
	btn.call().gui_input.emit(_release())
	check(app.panel == "pins" and app.panel_node is PinsTray, "🔍 opens the pins tray")
	await get_tree().process_frame
	var chips: Array = app.panel_node.get_node("Tray/Body/Col/Chips").get_children().filter(func(c): return c is PinChip and not c.is_queued_for_deletion())
	var steel: PinChip = chips.filter(func(c): return c.get_node("Row/Name").text == "Steel")[0]
	steel.gui_input.emit(_release())
	check(Game.ctx.tracked == null, "the tracked chip stops tracking")
	await get_tree().process_frame
	check(btn.call().get_child_count() == 1, "nothing tracked: \"!\" on the 🔍 button")
	chips = app.panel_node.get_node("Tray/Body/Col/Chips").get_children().filter(func(c): return c is PinChip and not c.is_queued_for_deletion())
	chips.filter(func(c): return c.get_node("Row/Name").text == "Steel")[0].gui_input.emit(_release())
	check(Game.ctx.tracked == "Steel", "a chip tracks it again")
	btn.call().gui_input.emit(_release())
	check(app.panel == "", "🔍 again closes the tray")
	await get_tree().process_frame
	# On the map, a tap on the map itself puts the tray away; the Inventory's
	# fold button minimises the mat to a row of icons, a tap on it brings it back.
	Game.go_map()
	await get_tree().process_frame
	btn.call().gui_input.emit(_release())
	check(app.panel == "pins", "the pins tray on the map")
	Tap._down = null
	app.screen._on_map_tap(_release(Vector2(5, 300)))
	check(app.panel == "", "a tap on the map puts the pins tray away")
	app.open_panel("drawer")
	await get_tree().process_frame
	var fold := _find_meta(app.panel_node, "mat:fold")
	check(fold != null, "the mat's fold button")
	if fold:
		Tap._down = null
		fold.gui_input.emit(_release())
		check(DisplayMatScreen.collapsed and _find_meta(app.panel_node, "mat:mini") != null and _find_meta(app.panel_node, "mat:page") == null, "fold: the mat minimised to its row of icons")
		Tap._down = null
		_find_meta(app.panel_node, "mat:mini").gui_input.emit(_release())
		check(not DisplayMatScreen.collapsed and _find_meta(app.panel_node, "mat:page") != null, "a tap on the row shows the mat again")
	app.close_panel()
	Tap._down = null
	await get_tree().process_frame
	var pill: Control = floats.call().filter(func(c): return c.get_meta("cmp", "") != "pins")[0]
	pill.gui_input.emit(_release())
	var pops: Array = app.get_children().filter(func(c): return c is CardPop)
	check(pops.size() == 1 and pops[0].get_children().any(func(c): return c is TextureRect and c.texture != null and c.texture.resource_path.ends_with("btn_search.webp")), "the pill opens its card with the tracking banner")
	pops[0].queue_free()
	Progress.toggle_pin("Steel")
	finished.pins = true


## The title screen: Settings' Home and the end screen's Main Menu open it
## over the run (which stays as it was); Play opens the Classic window;
## Continue closes both.
func _welcome(app: App) -> void:
	Game.start_run("Coral Reef")
	app.close_panel()
	await get_tree().process_frame
	var top := func(cls): return app.get_children().filter(func(c): return is_instance_of(c, cls) and not c.is_queued_for_deletion())
	var visits: int = Game.state.visits
	app.open_settings()
	top.call(SettingsWindow)[0].get_node("Window/Content/Buttons/Home").gui_input.emit(_release())
	await get_tree().process_frame
	check(top.call(WelcomeScreen).size() == 1 and top.call(SettingsWindow).is_empty() and Game.state.visits == visits, "Settings' Home: the title screen, the run untouched")
	app.open_settings()  # Settings from the title screen, then Home: still one title screen
	top.call(SettingsWindow)[0].get_node("Window/Content/Buttons/Home").gui_input.emit(_release())
	await get_tree().process_frame
	check(top.call(WelcomeScreen).size() == 1, "Home over the title screen doesn't stack a second one")
	var fx: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/trophies_history.json"))
	var kept := [Progress.trophies, Progress.history]
	Progress.trophies = fx.trophies
	Progress.history = fx.history
	Progress.history[1].mode = "hard"
	top.call(WelcomeScreen)[0].get_node("Dock/Buttons/Trophies").get_child(0).pressed.emit()
	check(top.call(TrophiesWindow).size() == 1, "the title screen's Trophies opens them")
	var tw: TrophiesWindow = top.call(TrophiesWindow)[0]
	var tiles: Array = tw.get_node("Window/Content/Scroll/Pad/Grid").get_children()
	check(tiles.size() == Trophies.all().size() and tw.get_node("Window/Content/Count").text.begins_with("5 / %d earned" % tiles.size()), "every trophy, 5 earned")
	tiles[0].gui_input.emit(_release())
	check(top.call(TrophyDetail).size() == 1 and top.call(TrophyDetail)[0].get_node("Window").title == "First Run", "a tile opens its detail")
	top.call(TrophyDetail)[0].get_node("Window/Content/Ok").gui_input.emit(_release())
	tw.close()
	await get_tree().process_frame
	top.call(WelcomeScreen)[0].get_node("Dock/Buttons/History").get_child(0).pressed.emit()
	check(top.call(HistoryWindow).size() == 1, "the title screen's History opens History")
	var hw: HistoryWindow = top.call(HistoryWindow)[0]
	var rows: Array = hw.get_node("Window/Content/Scroll/Rows").get_children()
	check(_find_meta(rows[1], "hist:hard") != null and _find_meta(rows[0], "hist:hard") == null, "a Hard Mode run has its HARD badge")
	check(rows.size() == 2, "one row per finished run")
	rows[0].get_node("Body/Line/Row").gui_input.emit(_release())
	await get_tree().process_frame
	var first: HistEntry = hw.get_node("Window/Content/Scroll/Rows").get_children().filter(func(c): return not c.is_queued_for_deletion())[0]
	check(first.get_node("Body/Detail").visible and first.get_node("Body/Detail/Pad/Turns").get_child_count() == fx.history[0].visitLog.size(), "a tap opens its turn-by-turn log")
	fx.history[0].code = "K7QM2P"  # sent before: no internet needed
	first.get_node("Body/Line/Copy").gui_input.emit(_release())
	var shared: Array = top.call(GhostCode)
	check(shared.size() == 1 and shared[0]._code.text == "K7QM2P" and shared[0].get_node("Window").title == "Share Your Run", "a run's share button shows its 6-letter code")
	shared[0].close()
	hw.close()
	Progress.trophies = kept[0]
	Progress.history = kept[1]
	check(top.call(WelcomeScreen)[0].get_node("Actions/Continue/Row/Words/Sub").text == "Turn %d" % visits, "Continue shows the saved run's turn")
	Progress.prefs.modesOpen = false  # no save file here: it starts a game, straight in
	top.call(WelcomeScreen)[0].get_node("Actions/Continue").gui_input.emit(_release())
	await get_tree().process_frame
	check(top.call(WelcomeScreen).is_empty(), "Continue closes the title screen")
	check(not get_tree().paused, "and the run goes on")
	await _held(app)
	app.run_flow._show_end(false)
	top.call(EndGame)[0].get_node("Window/Foot/Other").gui_input.emit(_release())  # brown: Main Menu
	await get_tree().process_frame
	check(top.call(WelcomeScreen).size() == 1 and top.call(EndGame).is_empty(), "the end screen's Main Menu: the title screen")
	check(int(Game.state.get("visits", 0)) == 0, "and the run is over: Play starts a new one")
	top.call(WelcomeScreen)[0].queue_free()
	finished.welcome = true


## The run stands still behind the title screen and Settings (review 69), the
## Combo Lab comes back to the title (71), a closed mode pick loses nothing (72),
## the modes' news (76).
func _held(app: App) -> void:
	var top := func(cls): return app.get_children().filter(func(c): return is_instance_of(c, cls) and not c.is_queued_for_deletion())
	await _until(func(): return top.call(CapstoneChoice).size() == 1)  # no save file here: Continue started a game
	app.end_run()
	Game.start_run("Coral Reef")
	await get_tree().process_frame
	var run := Game.state
	var closed := [false]
	Shutter.play(app, "Test", "", func(): closed[0] = true)
	app.open_settings()
	for i in 90:
		await get_tree().process_frame
	check(get_tree().paused and not closed[0], "Settings: a curtain under it waits")
	var sw: SettingsWindow = top.call(SettingsWindow)[0]
	sw._on_pressed("Rules")
	await get_tree().create_timer(0.5).timeout
	check(get_tree().paused and top.call(GameRules).size() == 1, "the Game Rules opened from it hold the run too")
	top.call(GameRules)[0].close()
	check(await _until(func(): return not get_tree().paused and closed[0]), "all closed: the curtain goes on")
	check(await _until(func(): return top.call(Shutter).is_empty()), "to its end")
	app.show_welcome()
	top.call(WelcomeScreen)[0]._open("lab")
	await get_tree().process_frame
	check(not get_tree().paused and app.panel_node is DisplayMatScreen and top.call(WelcomeScreen).is_empty(), "the Combo Lab from the title screen runs")
	app.lab_flow.close_combo_lab()
	await get_tree().process_frame
	check(top.call(WelcomeScreen).size() == 1 and Game.state == run and get_tree().paused, "its exit: the title screen again, the run as it was")
	Progress.prefs.modesOpen = true
	app.run_flow.new_game()
	check(top.call(ModePick).size() == 1, "New Game: the mode pick")
	top.call(ModePick)[0]._pick("")
	await get_tree().process_frame
	check(is_same(Game.state, run) and top.call(WelcomeScreen).size() == 1, "closed: the run is still there")
	top.call(WelcomeScreen)[0]._leave()
	await get_tree().process_frame
	Progress.prefs.modesNews = true
	Game.go_map()
	check(await _until(func(): return top.call(ModesOpen).size() == 1), "the modes' news shows on the map")
	top.call(ModesOpen)[0].close()
	Game.state_changed.emit()
	for i in 5:
		await get_tree().process_frame
	check(top.call(ModesOpen).is_empty() and not Progress.prefs.modesNews, "once")


## The Play menu's Back and How to Play; Quick Rules from there (every step,
## the real run untouched, back to the menu at the end; ✕ and Back ask
## first); the first New Game asks which tutorial, Quick Rules then goes
## on into that new game.
func _quick(app: App) -> void:
	Game.start_run("Coral Reef")
	Game.state.items = ["Water", "Sand"]
	app.close_panel()
	await get_tree().process_frame
	var top := func(cls): return app.get_children().filter(func(c): return is_instance_of(c, cls) and not c.is_queued_for_deletion())
	var real := Game.state
	var pins: Array = Progress.prefs.pinnedItems.duplicate()
	var menu := WelcomeScreen.show_on(app)
	app.replay_tutorial()  # Settings' How to Play
	check(QuickRules.running() and Game.ctx.get("demo") and Game.state != real and not menu.visible and not app.hub.visible, "Quick Rules: its own run, the menu and the hub out of sight")
	var q := QuickRules.current
	# Every picture is one of the game's images (no device emoji), and nothing wraps alone.
	var token := RegEx.create_from_string("[{]([^}]+)[}]")
	var bad := []
	for st in q.steps:
		var words: String = q._words(st.say)
		for m in token.search_all(words):
			if Data.icon(m.get_string(1)) == null:
				bad.append(m.get_string())
		for ch in token.sub(words, "", true):
			if ch.unicode_at(0) >= 0x2190 and ch != "×":
				bad.append(ch)
	check(bad.is_empty(), "Quick Rules' pictures are all the game's images (%s)" % ", ".join(bad))
	check(QuickCard.keep_together("a b c {🧺}\n{⚛️} x y") == "a b c {🧺}\n{⚛️} x y", "a picture keeps to its word, a line's last two words wrap together")
	var steps := 0
	var dealt := false
	var tapped := false
	var no_mouse := []  # steps without Professor Mouse
	while QuickRules.running() and steps < 80:
		steps += 1
		for k in 3:
			await get_tree().process_frame
		check(await _until(func(): return q._card.visible), "step %d's card shows (after what it waits for)" % q.i)
		check(not q.steps[q.i].section_only, "step %d: the Inventory part's own steps never show in the full Quick Rules" % q.i)
		if Array(q.steps[q.i].act).any(func(a): return a.begins_with("trio:")):
			await get_tree().process_frame
			var trio := q.get_children().filter(func(c): return c is CardPop and c.has_meta("lifted"))
			check(trio.size() == 3 and trio.all(func(c): return Rect2(Vector2.ZERO, q.size).encloses(Rect2(c.position, c.size * c.scale))), "step %d: \"same icons\": three cards side by side, on screen" % q.i)
		if q.steps[q.i].act.has("deal"):
			dealt = Game.check_hand() != null and Game.check_hand().hand.size() == q.hand_cards.size()
		if q.steps[q.i].wait == "reward":
			check(Game.state.mat.size() == 8 and Game.state.mat.has("Egg") and Game.state.hand.discards == ["Sand", "Bone"], "the challenge: 8 cards on the mat, the Egg drawn with an element, Sand and Bone discarded")
		if q.i == 4:
			check(app.hub.visible and app.hub.button("home").visible and not app.hub.button("inv").visible, "the hub rises with only its middle button")
		if q.steps[q.i].spot.size() > 0:
			check(q._shade.visible, "step %d spotlights what it's about" % q.i)
		if q.steps[q.i].act.has("market"):
			check(app.panel == "market", "the Market opens")
		if not (q._mouse.visible and q._mouse.texture != null):
			no_mouse.append(q.i)
		if q.steps[q.i].act.has("visit:Old Growth Forest"):
			check(app.screen is StationScreen and Game.state.items.is_empty() and Progress.prefs.pinnedItems.is_empty(), "part 3: at the Old Growth Forest, nothing crafted or pinned yet")
		if q.steps[q.i].act.has("track:Tree"):
			check(Game.ctx.get("tracked") == "Tree" and not Tutorial.find_all("tracked").is_empty() and not Tutorial.find_all("map:find:").is_empty(), "the Tree tracked: the pill, and 🔍 marks on the map")
		if q.i == q.steps.size() - 1:
			check(["Sand", "Water", "Limestone"].all(func(n): return Catalog.owns(Game.state, n)) and int(Game.state.visits) == 2 and not Tutorial.find_all("clock").is_empty(),
				"the tour: Sand, Water and Limestone (after a conversion) crafted, two turns on the clock")
		if not tapped and q.steps[q.i].tap.has("hub:home"):  # a real tap there does what Next does
			tapped = true
			var at: Vector2 = app.hub.button("home").get_global_rect().get_center()
			var was := q.i
			for down in [true, false]:
				var ev := InputEventMouseButton.new()
				ev.button_index = MOUSE_BUTTON_LEFT
				ev.pressed = down
				ev.global_position = at
				q._gui_input(ev)
			Tap._down = null  # the other sections' taps are releases alone
			check(q.i == was + 1, "a tap on the step's spot goes on, like Next")
			continue
		q._card.pressed.emit("Next")
	check(not QuickRules.running() and steps == q.steps.filter(func(st): return not st.section_only).size(), "Next through every step to the end (%d)" % steps)
	check(dealt, "the challenge's hand was dealt")
	check(no_mouse.is_empty(), "Professor Mouse is on every step (missing: %s)" % [no_mouse])
	check(Game.state == real and Game.state.items == ["Water", "Sand"] and Progress.prefs.pinnedItems == pins and not Game.ctx.has("demo"), "the real run and the pins are as they were")
	check(menu.visible and app.hub.visible and app.hub.button("market").visible and app.panel == "", "back at the title screen, the hub whole")
	# ✕ and Back ask first.
	QuickRules.begin(app, Callable())
	await get_tree().process_frame
	app.back()
	var asks: Array = QuickRules.current.get_children().filter(func(c): return c is ConfirmDialog)
	check(asks.size() == 1 and QuickRules.running(), "Back asks before leaving Quick Rules")
	QuickRules.current._card.pressed.emit("Leave")
	check(QuickRules.current.get_children().filter(func(c): return c is ConfirmDialog).size() == 1, "and ✕ doesn't ask twice")
	asks[0].on_yes.call()
	check(not QuickRules.running() and Game.state == real, "Yes leaves it")
	menu.queue_free()
	for w in top.call(WelcomeScreen):
		w.queue_free()
	# The first New Game plays Quick Rules (no choice), then goes into that game.
	Progress.prefs.erase("tutorialSeen")
	app.run_flow.new_game()
	check(await _until(func(): return QuickRules.running()), "the first New Game plays Quick Rules")
	check(Progress.prefs.tutorialSeen and not app.tutorial.running(), "once only, and not the Guided Tutorial")
	QuickRules.current.finish()
	check(await _until(func(): return not top.call(CapstoneChoice).is_empty()), "at its end: the new game's capstone choice")
	for c in top.call(CapstoneChoice):
		c.queue_free()
	finished.quick = true


## Settings and the rules: the gear opens Settings; Game Rules' switch is
## saved by Save (turning tips back on restores the hidden ones); Tutorial
## Messages opens each tip window and ✕ goes back to Settings; Reset asks
## first; the mat's "?" opens the rules (Next: Quark Combos, Got it closes).
func _settings(app: App) -> void:
	Game.start_run("Coral Reef")
	app.close_panel()
	await get_tree().process_frame
	var top := func(cls): return app.get_children().filter(func(c): return is_instance_of(c, cls) and not c.is_queued_for_deletion())
	var gear: Control = app.screen.get_node("Top").get_children().filter(func(c): return c.get_meta("cmp", "") == "settings")[0]
	gear.gui_input.emit(_release())
	check(top.call(SettingsWindow).size() == 1, "the gear opens Settings")
	var sw: SettingsWindow = top.call(SettingsWindow)[0]
	Progress.prefs.hints = false  # tips off, one hidden
	Progress.prefs.hiddenTips = ["order"]
	sw.get_node("Window/Content/Rules").pressed.emit()
	await get_tree().process_frame
	check(top.call(GameRules).size() == 1 and top.call(SettingsWindow).is_empty(), "Game Rules opens in its place")
	var gr: GameRules = top.call(GameRules)[0]
	var tips: SettingRow = gr.get_node("Window/Content/Tips")
	gr.get_node("Window/Content/SaveRow/Save").gui_input.emit(_release())  # unchanged: stays off
	check(Progress.prefs.hints == false and Progress.prefs.hiddenTips == ["order"], "Save keeps a switch as it is")
	await get_tree().process_frame
	app.open_settings("rules")
	gr = top.call(GameRules)[0]
	tips = gr.get_node("Window/Content/Tips")
	# Press feedback (Juice): a pressed row squishes, a release springs it back.
	tips.gui_input.emit(_press(Vector2(200, 400)))
	check(await _until(func(): return tips.offset_transform_scale.x < 0.94), "a pressed row squishes (Juice)")
	get_viewport().push_input(_release(Vector2(-50, -50)))  # off the window: no tap
	check(await _until(func(): return is_equal_approx(tips.offset_transform_scale.x, 1.0)), "and springs back on release")
	Tap._down = null
	tips.gui_input.emit(_release())
	check(tips.on, "a tap flips the switch")
	check(gr.get_node("Window/Content/Vibration").on and not gr.get_node("Window/Content/LowMotion").on, "Vibration starts on, Low motion off")
	gr.get_node("Window/Content/LowMotion").gui_input.emit(_release())
	gr.get_node("Window/Content/SaveRow/Save").gui_input.emit(_release())
	check(Progress.prefs.hints == true and Progress.prefs.hiddenTips.is_empty(), "tips back on: saved, and the hidden tips come back")
	check(Progress.prefs.lowMotion == true and Juice.calm(), "Low motion saved: no press motion")
	var leaving := func(): return app.get_children().any(func(c): return c.has_meta("leaving"))
	check(not leaving.call(), "Low motion: Save closed the window at once (no shrinking out)")
	app.open_settings("rules")
	gr = top.call(GameRules)[0]
	check(gr.get_node("Window").offset_transform_scale == Vector2.ONE and gr.get_node("Window").modulate.a == 1.0, "Low motion: a window opens without popping")
	gr.close()
	Progress.prefs.lowMotion = false
	# A tap hurries a show, and only while it runs (Hurry); a press doesn't stop a fade halfway (Juice._tween).
	var speed := Engine.time_scale
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	var hurry := Hurry.on(app)
	hurry._input(press)
	hurry._input(press)
	check(is_equal_approx(Engine.time_scale, speed * Hurry.FAST), "a tap hurries a show, once")
	hurry.free()
	check(is_equal_approx(Engine.time_scale, speed), "the show over: normal speed")
	var fading := Control.new()
	app.add_child(fading)
	Juice.pop_in(fading)
	Juice.cfg._spring(fading, 0.9, 0.01, Tween.TRANS_SINE)
	check(await _until(func(): return fading.modulate.a > 0.99), "pressed as it fades in: the fade goes on")
	fading.free()
	await get_tree().process_frame
	check(top.call(GameRules).is_empty(), "Save closes Game Rules")
	app.open_settings("rules")
	gr = top.call(GameRules)[0]
	check(gr.get_node("Window").offset_transform_scale.x < 1.0, "a window pops in (grows from Juice.pop_from)")
	gr.close()
	check(top.call(GameRules).is_empty() and leaving.call(), "a closed window is out of the way at once, shrinking out in its holder")
	check(await _until(func(): return not leaving.call()), "and its holder is freed")
	app.open_settings("tuts")
	var wins := {"PinTip": PinTip, "BoardChecks": MatRules, "Challenges": ParchDialog, "Unknown": UnknownTip, "Elements": ParchDialog}
	for row in wins:
		var tm: TutorialMessages = top.call(TutorialMessages)[0]
		tm.get_node("Window/Content/" + row).pressed.emit()
		await get_tree().process_frame
		var shown: Array = top.call(wins[row])
		check(top.call(TutorialMessages).is_empty() and not shown.is_empty(), "Tutorial Messages: %s opens its window" % row)
		for c in shown:
			c.queue_free()
		await get_tree().process_frame
		app.open_settings("tuts")
	var tm2: TutorialMessages = top.call(TutorialMessages)[0]
	tm2.get_node("Window/Close").gui_input.emit(_release())
	await get_tree().process_frame
	check(top.call(SettingsWindow).size() == 1, "✕ on Tutorial Messages goes back to Settings")
	top.call(SettingsWindow)[0].get_node("Window/Content/Buttons/Reset").gui_input.emit(_release())
	check(top.call(ConfirmDialog).size() == 1, "Reset asks first")
	for c in top.call(ConfirmDialog) + top.call(SettingsWindow):
		c.queue_free()
	app.open_panel("drawer")
	await get_tree().process_frame
	var help: Control = app.panel_node.get_node("Body").get_children().filter(func(c): return c.get_meta("cmp", "") == "btn:rules")[0]
	var state_was := Game.state
	help.gui_input.emit(_release())
	var asks: Array = top.call(ConfirmDialog)
	check(asks.size() == 1 and not QuickRules.running(), "the Inventory's \"?\" asks first")
	for d in asks:
		d.on_yes.call()
		d.free()
	var qr := QuickRules.current
	check(QuickRules.running() and qr.i == qr.inventory_steps.x and qr.last == qr.inventory_steps.y, "the Inventory's \"?\": Quick Rules from its Inventory step")
	if QuickRules.running():
		qr._go(qr.i + 1)  # the gifts
		qr._go(qr.i + 1)
		check(qr.steps[qr.i].section_only and is_instance_valid(qr._pop) and qr._pop.entry.name == "Deer", "after the gifts: one of them, the Deer, explained like the Salmon")
		qr._go(qr.inventory_steps.y + 1)  # past its last step: over
		await get_tree().process_frame
		check(not QuickRules.running() and is_same(Game.state, state_was) and app.panel == "drawer", "after its last step: the run put back, the Inventory again")
		app.inventory_rules()
		for d in top.call(ConfirmDialog):
			d.on_yes.call()
			d.free()
		await get_tree().process_frame
		await get_tree().process_frame
		check(app._gear.is_visible_in_tree(), "over Quick Rules: the Settings gear")
		app._gear.gui_input.emit(_release())
		check(app._top.get_children().any(func(c): return c is SettingsWindow), "its Settings over Quick Rules")
		for c in app._top.get_children():
			if c is SettingsWindow:
				c.free()
		QuickRules.current.ask_leave()
		var ask: Array = QuickRules.current.get_children().filter(func(c): return c is ConfirmDialog)
		check(ask.size() == 1, "✕ asks first")
		QuickRules.current.finish()
		await get_tree().process_frame
		check(not QuickRules.running() and app.panel == "drawer", "and leaves at once")
	# Back (Android) / Escape: the top window, then the panel, never a quit.
	for c in app.get_children():  # rolls earlier sections never collected
		if c is RollPopup:
			c.free()
	app.open_panel("drawer")
	app.open_settings()
	app.back()
	await get_tree().process_frame
	check(top.call(SettingsWindow).is_empty() and app.panel == "drawer", "Back closes the top window first")
	app.back()
	check(app.panel == "", "then the panel")
	app.back()  # nothing open: nothing happens
	check(ProjectSettings.get_setting("application/config/quit_on_go_back") == false, "Back never quits the app")
	app.close_panel()
	finished.settings = true


## Dev mode: five taps on Settings' version show Dev Tools; its switch
## shows the 🛠 button; the panel's Jump sets the turn and marks the run;
## five more taps hide it all again.
func _dev(app: App) -> void:
	Game.start_run("Coral Reef")
	await get_tree().process_frame
	var top := func(cls): return app.get_children().filter(func(c): return is_instance_of(c, cls) and not c.is_queued_for_deletion())
	app.open_settings()
	var sw: SettingsWindow = top.call(SettingsWindow)[0]
	var ver: Control = sw.get_node("Window/Content/Version")
	for i in 4:
		ver.gui_input.emit(_release())
	check(not sw.get_node("Window/Content/DevTools").visible, "four taps on the version: nothing yet")
	ver.gui_input.emit(_release())
	check(sw.get_node("Window/Content/DevTools").visible and Progress.prefs.devUnlocked, "the fifth shows Dev Tools")
	sw.get_node("Window/Content/DevTools").pressed.emit()
	await get_tree().process_frame
	var dt: DevTools = top.call(DevTools)[0]
	dt.get_node("Window/Content/DevMode").gui_input.emit(_release())
	var fab: Button = app.get_node("Dev/Fab")
	check(Progress.prefs.devMode and fab != null, "Developer mode shows the 🛠 button")
	dt.close()
	fab.pressed.emit()
	var dp: DevPanel = app.get_node("Dev").get_child(1)
	check(dp.visible and not Game.state.get("dev"), "🛠 opens the Dev Panel; the run isn't a dev run yet")
	var turn: SpinBox = dp.get_node("V/Scroll/Body").get_child(0).get_child(1)
	turn.value = 9
	dp.get_node("V/Scroll/Body").get_child(0).get_child(2).pressed.emit()  # Set
	check(int(Game.state.visits) == 9 and Game.state.dev and (dp.get_node("V/Head/Flag") as Label).text == "dev run", "Jump's Set: turn 9, a dev run")
	dp.hide()
	app.lab_flow.open_combo_lab()
	var lab_hides: bool = not (app.get_node("Dev") as CanvasLayer).visible
	app.lab_flow.close_combo_lab()
	check(lab_hides and (app.get_node("Dev") as CanvasLayer).visible, "Combo Lab hides the 🛠 button (its panel could save over the real run); Exit brings it back")
	app.open_settings()
	sw = top.call(SettingsWindow)[0]
	for i in 5:
		sw.get_node("Window/Content/Version").gui_input.emit(_release())
	await get_tree().process_frame
	check(not Progress.prefs.devUnlocked and not Progress.prefs.devMode and app.get_node_or_null("Dev") == null, "five more taps hide Dev Tools and the button")
	sw.close()
	finished.dev = true


## Taps on everything the step isn't asking for (the hub's buttons, spots
## round the screen) change nothing: the user, 2026-11-27: the tutorial lets
## you do only what Mouse asks.
func _decoys(app: App, at: int) -> void:
	var tut := app.tutorial
	var st: TutorialStep = tut.steps[at]
	var spots: Array = [Vector2(30, 70), Vector2(195, 300), Vector2(360, 200), Vector2(60, 520), Vector2(330, 600)]
	for b in ["home", "inv", "jobs", "market", "codex"]:
		spots.append(app.hub.button(b).get_global_rect().get_center())
	var keep := func(): return [tut.i, app.panel, Game.ctx.get("screen"), Game.ctx.get("current"), TodoTray.detail, Game.ctx.get("tracked"),
		JSON.stringify(Game.state), app.get_children().slice(app.hub.get_index() + 1).filter(func(c): return c is Control and c.visible and c.mouse_filter != Control.MOUSE_FILTER_IGNORE and not c.has_meta("peek")).size()]  # windows, not animations
	for pos: Vector2 in spots:
		var avoid: Array = Tutorial.find_all(st.target) if st.target.ends_with("*") else ([tut._target] if tut._target else [])
		if avoid.any(func(t): return is_instance_valid(t) and t.get_global_rect().grow(app.mouse.pad + 4).has_point(pos)) or tut._in_bubble(pos):
			continue
		var before: Array = keep.call()
		_vtap(pos)
		await get_tree().create_timer(0.3).timeout
		var after: Array = keep.call()
		var diff := range(before.size()).filter(func(k): return before[k] != after[k]).map(func(k): return "%d:%s->%s" % [k, str(before[k]).left(40), str(after[k]).left(40)] if k != 6 else "state")
		check(after == before, "step %d (%s, %s): a tap at %s off what Mouse asks changes nothing %s" % [at, st.target, st.until, pos, diff])


## The first-play tutorial, played with real taps through
## the viewport (so its lock is tested too): the first New Game starts it,
## each step's target shows and a tap on it moves on; taps elsewhere are
## swallowed; free steps are played like a player would; it ends after the
## first Lock In. Then Skip, and resuming a step whose bench closed.
func _tutorial(app: App) -> void:
	for c in app.get_children().slice(app.hub.get_index() + 1):
		if c is Control:
			c.queue_free()
	app.close_panel()
	app.mouse.hide_tip()
	Progress.prefs.erase("tutorialSeen")
	Progress.prefs.hints = true  # the 💡 hints stay quiet while it runs
	Progress.prefs.hiddenTips = []
	app.run_flow.new_game(true)  # out of the menus for now (the user, 2026-11-27)
	var tut := app.tutorial
	check(await _until(func(): return tut.running()), "the Guided Tutorial starts")
	var guard := 0
	var swallowed := false
	while tut.running() and guard < 120:
		guard += 1
		var at := tut.i
		var st: TutorialStep = tut.steps[at]
		await get_tree().process_frame
		check(app.hints._on == null, "step %d: no 💡 hint while the tutorial runs" % at)
		if st.free:
			if st.done_if == "screen:map":
				for e in StationScreen.shop_entries(Game.ctx.current):
					if not Catalog.owns(Game.state, e.name) and Catalog.can_craft(Game.state, e) and Game.suit_cost_payable(e.name):
						Game.craft(e.name, Game.suggest_suit_picks(e.name))
				app.on_hub("home")
			elif st.done_if == "settled":
				await _until(func(): return app.get_children().any(func(c): return c is OrderInfo or c is MatExpand) or Tutorial.met("settled"))
				_dismiss(app)
			else:  # Lock In, the Bonus Dice window, the fade
				app.check_flow.hand_lock_in()
				check(await _until(func(): return app.get_children().any(func(c): return c is LockInReward)), "tutorial: Lock In counts, then the Bonus Dice window")
				for c in app.get_children():
					if c is LockInReward:
						c._done()
		elif st.until == "next":
			check(await _until(func(): return app.mouse.showing and app.mouse.get_node("Bubble/Tour/Next").is_visible_in_tree()), "step %d: Mouse's Next shows" % at)
			await _decoys(app, at)
			_vtap(app.mouse.get_node("Bubble/Tour/Next").get_global_rect().get_center())
		else:
			for c in app.get_children():  # a window of the game's own ("New collection!"): closed as a player would
				if c is CollectionFound:
					c.queue_free()
			var found := await _until(func(): return tut._target != null and is_instance_valid(tut._target) and not tut._aside)
			check(found, "step %d: its target %s shows" % [at, st.target])
			if not found:
				break
			if not swallowed and st.target == "hub:home":  # a tap elsewhere does nothing
				swallowed = true
				_vtap(app.hub.button("codex").get_global_rect().get_center())
				await get_tree().process_frame
				check(app.panel != "codex" and tut.i == at, "a tap off the target is swallowed")
			await get_tree().create_timer(1.2).timeout  # popups finish moving in, fades end
			await _decoys(app, at)
			if st.target == "todo:track:*":  # the opening's details panel: Mouse shows over it, and it stays open
				check(app.mouse.visible and not tut._aside, "the track step's Mouse shows over the details panel")
				_vtap(Tutorial.find("todo:close").get_global_rect().get_center())
				await get_tree().process_frame
				check(TodoTray.detail != "" and tut.i == at, "the details panel can't be closed mid-tutorial")
			var r0: Rect2 = tut._target.get_global_rect()
			if st.target == "hand":  # a card in the hand, not the gaps
				r0 = tut._target.get_children().filter(func(c): return c.has_meta("hand"))[0].get_global_rect()
			_vtap(r0.get_center())
		check(await _until(func(): return tut.i != at or not tut.running()), "step %d (%s) moves on" % [at, st.target if st.target else st.until])
	check(not tut.running() and Game.state.visits == 4 and Game.state.items.has("Soil") and Game.state.items.has("Limestone"), "the tutorial runs to the first Lock In (visit %d)" % Game.state.visits)
	check(int(Progress.prefs.tutorialStep) == -1 and Progress.prefs.tutorialSeen and not app.mouse.showing, "then it's over for good")
	# Skip: asks, then ends it.
	app.run_flow.new_game(true)
	check(await _until(func(): return tut.running()), "a fresh Guided Tutorial")
	app.mouse.skip.emit()
	var ask := app.get_children().filter(func(c): return c is ConfirmDialog)
	check(ask.size() == 1 and tut.running(), "Skip asks first")
	if ask.size() == 1:
		ask[0].on_yes.call()
		ask[0].queue_free()
	check(not tut.running() and Progress.prefs.tutorialStep == -1, "Yes ends it")
	# Settings' How to Play: Quick Rules, on its own practice game.
	var run := Game.state
	app.replay_tutorial()
	check(QuickRules.running() and not tut.running(), "How to Play replays Quick Rules")
	QuickRules.current.finish()
	check(Game.state == run, "and leaves the game as it was")
	for k in 30:  # the logo's moment, then the capstone choice: cleared for the next sections
		await get_tree().process_frame
	for c in app.get_children().slice(app.hub.get_index() + 1):
		if c is Control:
			c.queue_free()
	Progress.prefs.tutorialSeen = true
	for c in app.get_children():
		if c is CapstoneChoice:
			c.queue_free()
	# Resume: saved on the bench's Craft (the bench closed with the app): back to the card.
	Game.start_run("Coral Reef")
	Game.state.rolledHere = true
	Game.state.elements = {"H": 1, "O": 1}
	app.close_panel()
	Progress.prefs.tutorialStep = 11  # two steps before it since step 22b (track a part, Start)
	tut.resume()
	check(tut.i == 9, "resuming on Craft with the bench closed goes back to the shop (step %d)" % tut.i)
	tut.finish()
	Tap._down = null  # the real taps' last press: later sections tap with releases only
	finished["tutorial"] = true


## A tap through the viewport, as a finger would (Tutorial._input sees it).
func _vtap(at: Vector2) -> void:
	Tap._down = Vector2(-999, -999)  # a stale press elsewhere, as on a phone: the press must be seen
	for ev in [_press(at), _release(at)]:
		ev.position = at
		get_viewport().push_input(ev, true)  # in the viewport's own coordinates


## All a Display Mat shows but the hand: what, where, its text and shade.
func _mat_look(dm: DisplayMatScreen) -> Array:
	return dm.body.find_children("*", "Control", true, false).filter(func(c): return not dm.hand_view.is_ancestor_of(c)) 		.map(func(c): return [c.get_class(), c.get_meta("cmp", ""), c.get_global_rect(), c.modulate, c.get("text"), c.is_visible_in_tree()])


## The first node under n tagged with meta "cmp" == tag (or null).
## The showdown's OK once the winner shows (it waits hidden in the scene till then).
func _showdown_ok(app: Node) -> Control:
	var ok := _find_meta(app, "showdown:ok")
	return ok if ok and ok.is_visible_in_tree() else null


func _find_meta(n: Node, tag: String) -> Control:
	if n.has_meta("cmp") and n.get_meta("cmp") == tag and not n.is_queued_for_deletion():
		return n
	for c in n.get_children():
		var f := _find_meta(c, tag)
		if f:
			return f
	return null


func _release(at := Vector2.ZERO) -> InputEventMouseButton:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = false
	ev.position = at  # DragScroll reads the viewport's
	ev.global_position = at
	return ev


func _drag(at: Vector2) -> InputEventMouseMotion:
	var ev := InputEventMouseMotion.new()
	ev.position = at
	ev.global_position = at
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	return ev


func _press(at: Vector2) -> InputEventMouseButton:
	var ev := _release(at)
	ev.pressed = true
	return ev


## The handed-over ingredients aren't new Market squares (only the craft is).
## Waits for a Market "?" window and taps its Nice. False if none came.
var _row_tip_seen := false


func _nice(app: App) -> bool:
	if not await _until(func(): return app.get_children().any(func(c): return c is RowReward and not c.is_queued_for_deletion())):
		return false
	var rw: RowReward = app.get_children().filter(func(c): return c is RowReward and not c.is_queued_for_deletion())[0]
	if not _row_tip_seen:  # its "?" explains Unknown Elements
		_row_tip_seen = true
		Tap._down = null
		rw.find_children("*", "Panel", true, false).filter(func(n): return n.get_meta("cmp", "") == "row:unknown")[0].gui_input.emit(_release())
		var tips: Array = app.get_children().filter(func(c): return c is UnknownTip)
		check(tips.size() == 1, "the Market reward's ? opens the Unknown Element window")
		for t in tips:
			t.queue_free()
	rw.queue_free()
	rw.on_done.call()
	return true


## Lets the Market's moments end, tapping Nice on each "?" window.
func _settle_market(app: App) -> bool:
	return await _until(func():
		for c in app.get_children():
			if c is RowReward and not c.is_queued_for_deletion():
				c.queue_free()
				c.on_done.call()
		return not app.market_playing)


func _squares_reset(app: App) -> void:
	app.squares_card = ""
	app.market_flow._market_check()


## Is the shutter still playing?
func _busy(app: App) -> bool:
	return app.get_children().any(func(c): return c is Shutter)


## Closes the mat-expansion reveal (going on to the challenge) and the
## challenge window, as taps would.
func _dismiss(app: App) -> void:
	for c in app.get_children():
		if c is MatExpand:
			expansions += 1
			c.queue_free()
			c.on_done.call()
	for c in app.get_children():
		if c is OrderInfo:
			c.queue_free()


## More cards than a deck holds: its window, as it opens.
func _choose_deck(app: App) -> void:
	if Game.state.get("hand") != null or not Hand.must_choose(Game.state):
		return
	var windows := func(): return app.get_children().filter(func(c): return c is DeckPick)
	check(await _until(func(): return not windows.call().is_empty()), "too many cards: the deck window")
	if not windows.call().is_empty():
		windows.call()[0].pressed.emit("Start")
		await get_tree().process_frame


## Waits (up to ~600 frames) until cond() is true.
func _until(cond: Callable) -> bool:
	for i in 600:
		if cond.call():
			return true
		await get_tree().process_frame
	return false


## Crafts the first craftable item here that has a suit cost through the
## balloon, tapping like a player (one more from the element with the most
## spare each time). Checks it's crafted and exactly recipe + cost was spent.
func _craft_through_balloon(app: App) -> bool:
	for e in StationScreen.shop_entries(Game.ctx.current):
		if Catalog.owns(Game.state, e.name) or Game.suit_cost_need(e.name).is_empty() 				or not Catalog.can_craft(Game.state, e) or not Game.suit_cost_payable(e.name):
			continue
		var before := 0.0
		for v in Game.state.elements.values():
			before += v
		var n := Catalog.needs_of(e.reqs)
		var spend := 0.0
		for sym in n.els:
			if not e.reqs.any(func(r): return r.name == sym and r.kind == "element" and r.catalyst):
				spend += n.els[sym]
		var need := Game.suit_cost_need(e.name)
		for su in need:
			spend += need[su]
		app.craft_flow.craft_tap(e.name, Rect2(100, 400, 60, 35))
		var bl: Array = app.get_children().filter(func(c): return c is SuitSpend)
		check(bl.size() == 1 and need.keys().all(func(su): return _find_meta(bl[0], "suitspend:need:" + su) != null), "the balloon's title: Choose, with each suit still to pay")
		_pay_balloon(app, need)
		var after := 0.0
		for v in Game.state.elements.values():
			after += v
		check(Catalog.owns(Game.state, e.name), "balloon crafted " + e.name)
		check(is_equal_approx(before - after, spend), "%s: spent %d elements, recipe + suit cost is %d" % [e.name, before - after, spend])
		return true
	return false


## Taps the open balloon like a player until it crafts: one more from the
## element with the most spare, for each suit still short.
func _pay_balloon(app: App, need: Dictionary) -> void:
	var b: SuitSpend = app.get_children().filter(func(c): return c is SuitSpend).back()
	var guard := 0
	while is_instance_valid(b) and not b.is_queued_for_deletion() and guard < 20:
		guard += 1
		var tapped := false
		for su in need:
			if b._picked_for(su) >= need[su]:
				continue
			var best := ""
			var spare := 0.0
			for el in Data.t("SUIT_CORE_ELEMENTS")[su]:
				var left: float = Catalog.count(Game.state, el) - b._reserved().get(el, 0) - b._picks.get(el, 0)
				if left > spare:
					best = el
					spare = left
			b._tap(best, su, int(Catalog.count(Game.state, best) - b._reserved().get(best, 0)))
			tapped = true
			break
		if not tapped:
			break


## Every Label's text under n.
func _find_texts(n: Node) -> Array:
	var out := []
	if n is Label:
		out.append(n.text)
	for c in n.get_children():
		out.append_array(_find_texts(c))
	return out


## Classic's capstone button and its deck of DECK_MAX: a challenge with too many cards asks which, then
## the button is paid with chosen elements.
func _abilities(app: App) -> void:
	DisplayMatScreen.collapsed = false
	Game.start_run("Robot")
	await get_tree().process_frame
	var top := func(cls): return app.get_children().filter(func(c): return is_instance_of(c, cls) and not c.is_queued_for_deletion())
	var s := Game.state
	var most := int(Data.t("DECK_MAX"))
	var plain: Array = Data.t("ITEM_TIER").keys().filter(func(n): return Catalog.mat_card(n) != null and not Mat.is_capstone(Catalog.mat_card(n)))
	s.items = plain.slice(0, most + 4)
	s.items.append("Robot")
	for sym in Data.t("ELEMENT_SUIT"):
		s.elements[sym] = 2
	s.visits = 12
	s.matChecked = true
	s.sawMatRules = true
	s.sawOrderTip = true
	s.matExpandSeen = 9
	app._travel(Game.ctx.current if Game.ctx.get("current") else "The Ocean")
	check(await _until(func(): return not top.call(OrderInfo).is_empty()), "the challenge's window")
	if top.call(OrderInfo).is_empty():
		return
	top.call(OrderInfo)[0].queue_free()
	check(await _until(func(): return not top.call(DeckPick).is_empty()), "too many cards: the deck window")
	if top.call(DeckPick).is_empty():
		return
	check(s.get("hand") == null, "nothing dealt before the deck is chosen")
	var win: DeckPick = top.call(DeckPick)[0]
	win.close()
	check(is_instance_valid(win) and not win.is_queued_for_deletion(), "Back doesn't close it")
	var out: String = win._in[0]
	win._take(out)
	win.pressed.emit("Start")
	check(s.get("hand") == null, "Start does nothing with a card missing")
	var other: String = Hand.cards_owned(s).filter(func(n): return n != out and not win._in.has(n))[0]
	win._take(other)
	win._take(out)
	check(not win._in.has(out) and win._in.size() == most, "never over the most")
	win.pressed.emit("Start")
	check(await _until(func(): return s.get("hand") is Dictionary and top.call(DeckPick).is_empty()), "Start: the hand is dealt")
	var all: Array = s.hand.hand + s.hand.deck
	check(all.size() == most and all.has(other) and not all.has(out) and s.deckPick.has(other), "from the chosen deck")
	# The button.
	var dm := app.panel_node as DisplayMatScreen
	check(dm != null and _find_meta(dm, "check:capstone") != null or dm.buttons.cap_room() > 0, "the capstone's button on the mat")
	dm.view = "mat"
	dm._redraw()
	dm.buttons._capstone_tap("Robot")
	await get_tree().process_frame
	var ask: Array = top.call(CapConfirm)
	check(ask.size() == 1 and ask[0].mix.size() == 3 and ask[0].short.is_empty(), "its window: elements that pay already in place")
	if ask.size() == 1:
		var held: int = s.elements.values().reduce(func(a, n): return a + n, 0)
		ask[0].pressed.emit("Activate")
		check(await _until(func(): return Mat.caps_on(s) == ["Robot"]), "Activate: it's on")
		check(s.elements.values().reduce(func(a, n): return a + n, 0) == held - 3, "3 elements paid")
	for c in top.call(ParchDialog):
		c.queue_free()
	app.on_hub("home")
	finished.abilities = true
