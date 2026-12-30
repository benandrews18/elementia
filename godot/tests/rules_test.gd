## Hand-written rule tests for actions the golden runs don't play (PLAN.md,
## "Rules parity"), with expectations taken from the HTML game's code.
##   G --headless --path godot --quit-after 600 res://tests/rules_test.tscn
extends Node

var fails := 0


func parity_diff(a: Variant, b: Variant) -> String:
	return load("res://tests/parity.gd").diff(a, b, "")


func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FAIL " + what)


## A run in progress at `station` on visit 5, before rolling.
func fresh(station := "The Ocean") -> Dictionary:
	Game.state = Game.fresh_state()
	Game.state.visits = 5
	Game.state.mat = []
	Game.ctx = {"current": station, "screen": "station", "travelPromptFor": null, "selectedMapStation": null, "lockInCommitted": false}
	return Game.state



## Stations by the run's Quarks (the user, 2026-12-11), from a run whose opening station is beaten.
func _board(s: Dictionary) -> void:
	var leg: Dictionary = s.draft.leg
	s.draft.tier = 1
	check(not DraftPath.station_due(s), "board: no station before its stop")
	s.checkLog.append({"v": s.visits, "q": leg.to})
	check(DraftPath.station_due(s) and DraftPath.board_at(s) == 1, "board: stations chain: right after a station, its stop reached is enough (the user, 2026-12-20)")
	check(is_equal_approx(DraftPath.free_at(float(Data.t("DRAFT_STOPS")[0])), 1.0) and DraftPath.free_at(0.0) == 0.0 and DraftPath.free_at(1e9) == DraftPath.STATIONS, "board: the banked score's place on the board")
	s.draft.unmapped = true
	check(not DraftPath.station_due(s), "board: not before its score is on the board")
	s.draft.erase("unmapped")
	s.draft.stop = DraftPath.STATIONS - 1
	check(not DraftPath.station_due(s), "board: the last leg is to the finish")
	var end := s.duplicate(true)
	end.draft.merge({"phase": "map", "unmapped": true}, true)
	end.draft.leg.to = Draft.quarks(end) + 1
	Draft.advance(end)
	check(not Draft.grand(end) and DraftPath.board_at(end) < DraftPath.STATIONS, "board: short of the finish, on it goes")
	end.draft.merge({"phase": "map", "unmapped": true, "n": 30}, true)
	Draft.set_round(end)
	end.draft.leg.to -= 1
	check(not Draft.grand(end) and Orders.draw(end, int(end.visits), null) != null and Draft.breakpoints(30) == Draft.breakpoints(Draft.LAST), "board: no last turn: past 24, still a challenge")
	Draft.advance(end)
	check(end.ended and end.draft.won and not Draft.grand(end) and DraftPath.board_at(end) == DraftPath.STATIONS, "board: an older save past its count at the finish: the run's won")
	var fin := s.duplicate(true)
	fin.checkLog = Util.get_or(fin, "checkLog", [])
	fin.draft.merge({"phase": "check", "stop": DraftPath.STATIONS - 1, "n": 10, "leg": {"from": 0.0, "to": Draft.quarks(fin) + 50.0}}, true)
	check(Draft.ends(fin, 60.0) and not Draft.ends(fin, 40.0), "board: the count that fills it ends the run")
	var early := fin.duplicate(true)  # stations still ahead: 50,000 ends it all the same (the user, 2026-12-24)
	early.draft.merge({"stop": 2, "leg": {"from": 3500.0, "to": 6000.0}}, true)
	var short: float = Data.t("DRAFT_STOPS")[-1] - Draft.quarks(early)
	check(Draft.ends(early, short) and not Draft.ends(early, short - 1), "board: the finish reached with stations left ends the run")
	early.checkLog.append({"v": Draft.round_of(10), "q": short})
	early.draft.erase("gather")
	Draft.finish(early, 0)
	check(early.ended and early.draft.won and DraftPath.board_at(early) == DraftPath.STATIONS and early.draft.opts.is_empty(), "board: won there, no rewards, no more stations")
	fin.checkLog.append({"v": Draft.round_of(10), "q": 60.0})
	fin.draft.erase("gather")
	Draft.finish(fin, 2)
	check(fin.ended and fin.draft.won and not fin.draft.has("gather") and fin.draft.opts.is_empty(), "board: filled at the count: won, no rewards, no Grand Exhibition (the user, 2026-12-19)")
	s.draft.merge({"stop": 1, "grand": true}, true)
	check(not DraftPath.station_due(s), "board: the Grand Exhibition is never a station's")
	s.draft.erase("grand")
	var stops: Array = Data.t("DRAFT_STOPS")
	var at := []
	for k in [0, 3, DraftPath.STATIONS - 1]:
		var t := s.duplicate(true)
		t.draft.stop = k
		t.checkLog = [{"v": Draft.round_of(9), "q": 4.0 * Data.t("DRAFT_TIERS")[8][1]}]  # a big score moves no stop
		DraftPath.next_leg(t)
		at.append([t.draft.leg.from, t.draft.leg.to])
	check(stops.size() == DraftPath.STATIONS and at == [[0.0, float(stops[0])], [float(stops[2]), float(stops[3])], [float(stops[-2]), float(stops[-1])]], "board: fixed stops, the last one the finish")
	check(DraftPath.new_nodes().size() == 14 and stops[-1] == 50000 and range(1, stops.size() - 1).all(func(i): return stops[i + 1] - stops[i] >= stops[i] - stops[i - 1]), "board: 6 stations, then the finish at 50,000 (the user, 2026-12-20)")


## Every sound the game plays is in data/sounds.json, its files there (a wrong name is only silence).
func _sounds() -> void:
	var rx := RegEx.create_from_string("Sfx\\.play(?:\\.bind)?\\(([^)]*)")
	var name_rx := RegEx.create_from_string("\"(\\w+)\"")
	var dirs := ["res://ui"]
	var played := {}
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		dirs.append_array(Array(DirAccess.get_directories_at(d)).map(func(x): return d + "/" + x))
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd"):
				for m in rx.search_all(FileAccess.get_file_as_string(d + "/" + f)):
					for q in name_rx.search_all(m.get_string(1)):
						played[q.get_string(1)] = true
	for n in HubBar.SOUNDS.values():
		played[n] = true
	check(played.size() > 10, "sounds: the game's calls found")
	for n in played:
		check(Sfx._table.has(n), "sounds: %s is in sounds.json" % n)
	for n in Sfx._table:
		check(played.has(n), "sounds: %s is played somewhere" % n)
		for f in Sfx._table[n].files:
			check(Sfx._stream(f) != null, "sounds: %s's file %s" % [n, f])


# Handed from one part to the next (the parts run in _ready's order):
var keep_state: Dictionary  # the Classic run, kept while the other modes play (_mode_tests)
var ds: Dictionary  # the Draft & Craft run (_draft_tests on)
var big: Array  # the tier 2-3 cards, and a capstone (_hand_tests)
var capst: String


func _ready() -> void:
	Progress.autosave = false
	_sounds()
	_basics()
	_mat_tests()
	_run_tests()
	_craft_and_pins()
	_saves_and_dev()
	_hand_tests()
	_mode_tests()
	_draft_tests()
	_draft_save_tests()
	_selling_tests()
	_classic_mat_tests()
	_classic_caps_tests()
	_deck_tests()
	_safe_area()
	_challenge_tests()
	_race_tests()
	_merge_tests()
	_duel_tests()
	_badge_tests()
	print("rules_test: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	get_tree().quit(0 if fails == 0 else 1)


## Util, converting, "?", suit costs, the Market's rows, a challenge reroll.
func _basics() -> void:
	# Util
	check(Util.js_round(2.5) == 3 and Util.js_round(-2.5) == -2, "js_round halves up like Math.round")
	check(Util.stable_sort([[1, "a"], [0, "b"], [1, "c"]], func(x, y): return x[0] - y[0]).map(func(x): return x[1]) == ["b", "a", "c"], "stable_sort keeps ties in order")
	check(Orders.key({"id": "collector", "p": null}) == "collector:null", "order keys match JS")

	# Convert 3:1
	var s := fresh()
	s.elements = {"H": 4}
	check(Game.convert_elements("H", "O") and s.elements == {"H": 1.0, "O": 1.0} and s.converts == 1, "convert 3 H -> 1 O")
	check(not Game.convert_elements("H", "O"), "convert needs 3")
	check(not Game.convert_elements("O", "O"), "convert to itself refused")

	# "?" spend: only this station's elements
	s = fresh("The Ocean")
	s.emptyElements = 1
	var ocean_die: String = Catalog.station("The Ocean").dice[0]
	check(not Game.spend_unknown("Zz"), "? refuses an element the station doesn't have")
	check(Game.spend_unknown(ocean_die) and s.emptyElements == 0 and Catalog.count(s, ocean_die) == 1 and s.qSpent == 1, "? spent on a station element")
	check(not Game.spend_unknown(ocean_die), "no ? left")

	# Suit costs: paid exactly, from the suit's own elements, sparing the recipe
	var item := ""
	for n in Data.t("ITEM_SUIT_COST_TABLE"):
		var e = Catalog.entry(n)
		if e != null and Data.t("ITEM_SUIT_COST_TABLE")[n].size() == 1:
			item = n
			break
	check(item != "", "found an item with one suit cost")
	s = fresh()
	var e = Catalog.entry(item)
	var suit: String = Data.t("ITEM_SUIT_COST_TABLE")[item][0]
	var need: Dictionary = Catalog.needs_of(e.reqs).els
	s.items = Catalog.needs_of(e.reqs).items.map(func(x): return x.name)
	for sym in need:
		s.elements[sym] = need[sym]
	var payer: String = Data.t("SUIT_CORE_ELEMENTS")[suit].filter(func(x): return not need.has(x))[0]
	check(not Game.suit_cost_payable(item), "%s: suit cost not payable with only the recipe" % item)
	s.elements[payer] = 1
	check(Game.suit_cost_payable(item), "%s: payable with one spare %s" % [item, payer])
	check(not Game.craft_paying(item, {}), "unpaid suit cost refused")
	check(not Game.craft_paying(item, {payer: 2}), "overpaying refused")
	check(Game.craft_paying(item, {payer: 1}) and Catalog.owns(s, item) and Catalog.count(s, payer) == 0, "%s crafted, %s paid" % [item, payer])

	# Market row rewards
	s = fresh()
	s.pendingBingoClears = [0, 2]
	check(Game.collect_market_rewards() == 2 and s.emptyElements == 2 and s.pendingBingoClears.is_empty(), "two finished rows pay two ?")

	# Challenge reroll: a ? for a different challenge
	s = fresh()
	s.visits = 18  # restrictions only from round 18 (the user, 2026-11-26)
	s.lastCheckedMat = ["Water"]
	s.order = {"id": "drought", "p": "organic", "round": 18}
	s.usedOrders = ["drought:organic"]
	s.emptyElements = 1
	check(Game.reroll_order() and Orders.key(s.order) != "drought:organic" and s.emptyElements == 0 and s.usedOrders.size() == 2, "reroll swaps the challenge for a ?")
	check(not Game.reroll_order(), "no reroll without a ?")


## The mat: placing, a full mat, capstone room.
func _mat_tests() -> void:
	# Mat: placing, full mat, capstone room, Last
	var s := fresh()
	s.visits = 19  # fully grown
	var t2: Array = Data.t("MAT_CARDS").filter(func(c): return c.tier == "CREATION").map(func(c): return c.name).slice(0, 9)
	var cap: String = Data.t("CAPSTONES")[0]
	s.items = t2 + [cap]
	for i in 8:
		check(Game.toggle_mat_card(t2[i]) == "", "place card %d" % i)
	check(Game.toggle_mat_card(t2[8]) == "The display mat is full.", "9th card refused")
	s.mode = "mission"  # the older capstones: two at most, on or off
	check(Mat.has(Mat.on_mat(s), cap) and Mat.on_mat(s).size() == 9, "a mission: an owned capstone counts, beside the full mat")
	check(Mat.on_mat({"mat": [cap], "items": []}).is_empty(), "a capstone in an old save's mat, not owned: gone")
	check(Game.toggle_mat_card(cap) == "" and not Mat.has(Mat.on_mat(s), cap) and not s.mat.has(cap), "a capstone taken off the mat")
	check(Game.toggle_mat_card(cap) == "" and Mat.has(Mat.on_mat(s), cap), "and put back")
	var caps3: Array = Data.t("CAPSTONES").slice(0, 3)
	check(Mat.caps_on({"items": caps3}) == caps3.slice(0, 2), "three capstones, none picked: the first two count")
	s.items += caps3.slice(1)
	Game.toggle_capstone(caps3[1])
	check(Game.toggle_capstone(caps3[2]) == "" and Mat.caps_on(s) == caps3.slice(1), "a third picked: the first makes way")
	s.hand = {"hand": []}
	Game.ctx.challengeTest = 12
	check(Game.toggle_capstone(cap) != "" and Mat.caps_on(s) == caps3.slice(1), "no swapping once a challenge's card is played")
	s.erase("hand")
	Game.ctx.erase("challengeTest")
	s.items = t2 + [cap]
	s.erase("capsOn")
	s.mode = "classic"
	check(Game.toggle_mat_card(t2[0]) == "" and Game.toggle_mat_card(t2[1]) == "", "cards come off")


## A run: starting, trophies, History, the last turn, overtime.
func _run_tests() -> void:
	# Starting a run
	var capstone: String = Data.t("CAPSTONES")[2]
	Game.start_run(capstone)
	var s: Dictionary = Game.state
	var home: String = Data.t("CORE_ITEM_STATION")[capstone]
	var gift := Catalog.sorted_dice(Catalog.station(home))
	check(int(s.visits) == 1 and Game.ctx.current == home, "run starts at the capstone's station")
	var homes: Dictionary = Data.t("CORE_ITEM_STATION")
	check(s.bingoCard.size() == 12 and not s.bingoCard.has(capstone) and s.bingoCard.slice(0, 4).filter(func(n): return homes[n] == home).size() >= 3 and s.bingoCenterChosen,
		"Market rows drawn around the capstone: its station's row, the capstone itself not on the card")
	var short := Market.capstone_choices().filter(func(c): var card := Market.draw_row_card(c); return card.size() != 12 or card.any(func(n): return not Data.t("ITEM_TIER")[n] in ["COMPONENT", "CREATION"]))
	check(short.is_empty(), "every capstone's Market: 12 squares, tier 2 and 3 only (%s)" % [short])
	check(Progress.is_pinned(capstone), "capstone pinned")
	var logged := 0
	for k in s.visitLog[0].elements:
		logged += s.visitLog[0].elements[k]
	check(logged == gift.size() and s.elements.keys().size() > 0, "starting gift given and logged on turn 1")

	# Trophies: awarded once a day, repeats count, the run counts toward totals once
	Game.state.runComplete = true
	Progress.trophies = {}
	Progress.prefs.erase("lifetime")
	var stars_before: int = Progress.prefs.stars
	var won := Progress.award_trophies()
	check(won.size() > 0 and Progress.trophies.has("first-run") and Progress.prefs.stars == stars_before + won.size() * int(Data.t("STARS_TROPHY")), "trophies awarded with Stars")
	check(Progress.prefs.lifetime.runs == 1 and Game.state.lifetimeCounted, "run counted toward totals")
	check(Progress.award_trophies().is_empty() and Progress.prefs.lifetime.runs == 1, "same day: nothing again, not counted twice")
	Progress.trophies["first-run"].last = "2000-01-01"
	check(Progress.award_trophies().is_empty(), "a new day, the same run: nothing again")
	Game.state.erase("trophiesWon")  # another run
	var again := Progress.award_trophies()
	check(again.size() == 1 and again[0].again == 2 and Progress.trophies["first-run"].n == 2, "a new day earns it again (x2)")

	# History and a save round trip (a scratch file, never the real save)
	Progress.history = []
	Progress.record_history()
	check(Progress.history.size() == 1 and Progress.history[0].capstones == [] and int(Progress.history[0].visits) == 1, "run recorded in history")
	Progress._write("user://_rules_test.json", Game.state)
	var back: Dictionary = Progress._read("user://_rules_test.json", {})
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://_rules_test.json"))
	check(parity_diff(back, Game.state) == "", "save round trip: " + parity_diff(back, Game.state))

	# The last turn's final score is in: leaving it isn't a challenge again
	s = fresh()
	s.visits = int(Data.t("RUN_COMPLETE_VISIT"))
	check(Catalog.is_mat_check_visit(s), "turn 24 is a challenge")
	s.runComplete = true
	check(not Catalog.is_mat_check_visit(s), "Overtime starts without playing turn 24's again")

	# Overtime: every Lock-In risks the run; visit 40 ends it
	s = fresh()
	s.visits = 26  # not a regular check visit: only Overtime makes it risky
	s.runComplete = true
	s.matChecked = true
	check(Game.lock_in_ends_run(), "Overtime: an empty mat's Lock-In ends the run")
	Game.ctx.selectedMapStation = "The City"
	Game.confirm_lock_in()
	check(s.ended and s.finalGameOver and int(s.visits) == 26, "Overtime game over, no travel")
	s = fresh()
	s.visits = int(Data.t("MAX_VISITS"))
	s.runComplete = true
	Game.go_map()
	check(s.ended and s.reachedHardLimit, "visit 40: the run ends")


## Crafting, Collections, layouts, the To-Do hint, pins and tracking.
func _craft_and_pins() -> void:
	# craft() asks for suit-cost picks; craft_raw() is only the replayed rule
	var s := fresh()
	var costly := ""
	for n in Data.t("ITEM_SUIT_COST_TABLE"):
		if Catalog.entry(n) != null and not Data.t("ITEM_SUIT_COST_TABLE")[n].is_empty():
			costly = n
			break
	for it in Catalog.needs_of(Catalog.entry(costly).reqs).items:  # its item components, owned
		s.items.append(it.name)
	for sym in Catalog.needs_of(Catalog.entry(costly).reqs).els:
		s.elements[sym] = 5
	for su in Game.suit_cost_need(costly):
		for el in Data.t("SUIT_CORE_ELEMENTS")[su]:
			s.elements[el] = Catalog.count(s, el) + 5
	check(not Game.craft(costly), "%s: craft() refuses without paying its suit cost" % costly)

	# Off for now: a whole station set on the mat scores no bonus, is no find, has no trophy.
	var whole: Array = Mat.collections(true).filter(func(c): return c.id == "bakery-complete")[0].items
	s = fresh()
	s.visits = 19
	s.items = whole.duplicate()
	s.mat = whole.duplicate()
	var off: Dictionary = Mat.score(whole.map(func(n): return Mat.card(s, n)), s, {})
	check(off.cols.is_empty() and Progress.undiscovered_on_mat().is_empty() and not Trophies.all().any(func(t): return t.id.begins_with("collections")), "collections: out of the game")
	Mat.collections_on = true
	check(Mat.score(whole.map(func(n): return Mat.card(s, n)), s, {}).total > off.total, "collections: back with the switch")
	var sets := Mat.collections().map(Mat.station_of).filter(func(st): return st != "")
	check(sets.size() == 8 and Mat.collections().size() == 8 and Data.t("STATION_BG").keys().all(func(st): return sets.has(st)), "each station has its Complete collection")

	# Collections: discovery pays a Star; clues cost Stars and can discover
	s = fresh()
	s.visits = 19
	var col: Dictionary = Mat.collections()[0]
	s.items = col.items.duplicate()
	s.mat = col.items.duplicate()
	Progress.prefs.everUnlockedMatCollections = []
	Progress.prefs.stars = 0
	check(Progress.undiscovered_on_mat().map(func(c): return c.id) == [col.id], "a completed collection waits to be discovered")
	Progress.discover_collection(col.id)
	check(Progress.undiscovered_on_mat().is_empty() and Progress.prefs.stars == int(Data.t("STARS_DISCOVERY")), "discovered, one Star")
	Progress.prefs.stars = int(Data.t("CLUE_COST")) * 2 + 1
	var clues := Progress.buy_clues(5)
	check(clues.size() == 2 and Progress.prefs.stars == 1, "two clues bought with the Stars there were")
	check(clues.all(func(c): return not c.c.id == col.id), "clues are for hidden collections")
	Mat.collections_on = false

	# Saved layouts
	Progress.prefs.savedMatLayouts = []
	Progress.save_layout("  Mine ")
	s.mat = []
	Progress.load_layout(0)
	check(Progress.prefs.savedMatLayouts[0].name == "Mine" and s.mat == col.items, "a saved layout loads back")

	# The To-Do List's hint (computeTodoHint()); the HTML game answers Glass,
	# craftable now, for Metropolis, on this state with these pins.
	Game.load_snapshot(JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/station_visit7.json")))
	Progress.prefs.pinnedItems = ["Metropolis", "Plastic"]
	var hint = Game.todo_hint()
	check(hint != null and hint.name == "Glass" and hint.can_now and hint.roots == ["Metropolis"] and hint.homes.has("The City"), "the hint: %s" % [hint])
	Game.load_snapshot(JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/mat_visit18.json")))
	for t in [[["Space Station", "Fruit Cake", "Speedboat"], "Rocket", ["Space Station"]],  # Apple needs Sugar since 2026-11-21: not craftable here
			[["Metropolis"], "Wheel", ["Metropolis"]], [["Homestead", "Coral Reef"], "Farm", ["Homestead"]]]:
		Progress.prefs.pinnedItems = t[0]
		var h = Game.todo_hint()
		check(h != null and h.name == t[1] and h.can_now and h.roots == t[2], "the hint for %s: %s %s (expected %s)" % [t[0], h.name if h else null, h.roots if h else null, t[1]])
	Progress.prefs.pinnedItems = ["Glass"]
	Game.state.items.append("Glass")
	check(Game.todo_hint() == null, "no hint once everything pinned is owned")

	# Tracking (selectedJobItem): a 📌 tap pins without tracking (unless
	# Auto-track on pin); 🔍 Track pins and tracks; unpinning the tracked
	# item, or crafting it, stops tracking it; what it still needs "feeds" it.
	fresh()
	Progress.prefs.pinnedItems = []
	Game.ctx.tracked = null
	Game.toggle_pin("Metropolis")
	check(Progress.is_pinned("Metropolis") and Game.ctx.tracked == null, "a pin doesn't track")
	Game.toggle_pin("Metropolis")
	Progress.prefs.autoTrackOnPin = true
	Game.toggle_pin("Metropolis")
	Progress.prefs.autoTrackOnPin = false
	check(Game.ctx.tracked == "Metropolis", "Auto-track on pin tracks")
	Game.toggle_pin("Metropolis")
	Game.track("Metropolis")
	check(Progress.is_pinned("Metropolis") and Game.ctx.tracked == "Metropolis", "tracking pins the item")
	var still: Array = Catalog.still_needed(Game.state, "Metropolis")
	check(not still.is_empty() and Game.feeds_tracked(still[0]) and not Game.feeds_tracked("Metropolis"), "what the tracked item still needs feeds it (not itself)")
	Game.toggle_pin("Metropolis")
	check(not Progress.is_pinned("Metropolis") and Game.ctx.tracked == null, "unpinning the tracked item stops tracking it")
	var leaf := ""  # an item made of elements only
	for x in Data.t("ENTRIES"):
		if Catalog.needs_of(x.reqs).items.is_empty() and Data.t("ITEM_SUIT_COST_TABLE").get(x.name, []).is_empty():
			leaf = x.name
			break
	s = fresh()
	for sym in Catalog.needs_of(Catalog.entry(leaf).reqs).els:
		s.elements[sym] = 9
	Game.track(leaf)
	check(Game.craft(leaf) and Game.ctx.tracked == null, "crafting the tracked item (%s) stops tracking it" % leaf)


## Saving and loading, save versions, Developer mode.
func _saves_and_dev() -> void:
	# A save made mid-visit resumes at that station (Godot only); leaving
	# for the map forgets it.
	fresh()
	Game.go_station("The City")
	Game.ctx = {"current": null, "screen": "map", "travelPromptFor": null, "selectedMapStation": null, "lockInCommitted": false}
	Game.resume()
	check(Game.ctx.current == "The City" and Game.ctx.screen == "station", "a mid-visit save resumes at the station")
	Game.go_map()
	Game.resume()
	check(Game.ctx.current == null and Game.ctx.screen == "map", "after leaving, a save resumes on the map")

	# Saving: the temp file is swapped in over the old save; a write cut off
	# half-way (only the temp file) leaves the last good save; a file of the
	# wrong kind reads as the default.
	var path := "user://rules_test_save.json"
	Progress._write(path, {"visits": 3})
	Progress._write(path, {"visits": 4})
	check(Progress._read(path, null) == {"visits": 4.0} and not FileAccess.file_exists(path + ".tmp"), "a save replaces the last one")
	FileAccess.open(path + ".tmp", FileAccess.WRITE).store_string("{\"visi")
	check(Progress._read(path, null) == {"visits": 4.0}, "a cut-off write keeps the last good save")
	FileAccess.open(path, FileAccess.WRITE).store_string("[1]")
	check(Progress._read(path, {}) == {} and Progress._read(path, null) == null, "a file of the wrong kind reads as the default")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + ".tmp")
	# Save versions: an unversioned (older) save upgrades and loads without
	# the stamp; the stamp never lands on the live run.
	check(SaveUpgrade.upgrade({"visits": 2, "saveVersion": 1}) == {"visits": 2}, "a versioned save loads without its stamp")
	check(SaveUpgrade.upgrade({"visits": 2}) == {"visits": 2}, "an unversioned save upgrades to the current version")

	# Dev mode (dev.js): a jump marks the run; its clock, check round and
	# challenge follow the turn; grants skip the cost; snapshots round-trip;
	# a dev run's History entry goes to its own list.
	var s := fresh()
	Dev.grant([""])
	Dev.grant_tree("")
	Dev.remove("Robot")
	check(not s.get("dev"), "dev: a grant or remove that changes nothing leaves a real run")
	Dev.grant_tree("Robot")
	check(Catalog.owns(s, "Robot") and Catalog.component_closure("Robot").all(func(n): return Catalog.owns(s, n)), "dev: an item granted with its tree")
	Dev.set_turn(7)
	check(s.dev and int(s.visits) == 7 and s.matChecked and int(s.checkRound) == 6 and int(s.order.round) == 6, "dev: turn 7 is after the turn-6 check, with its challenge")
	Dev.set_turn(2)
	check(s.checkRound == null and s.order == null and not s.matChecked, "dev: turn 2 is before any check")
	Dev.element("H", 2)
	Dev.element("H", -5)
	check(not s.elements.has("H"), "dev: an element never goes below 0")
	Dev.snap_path = "user://rules_test_snaps.json"
	Dev.snap_save("t")
	check(not Dev.snap_import("{\"x\": 1}") and Dev.snap_import(JSON.stringify({"items": ["Water"], "visits": 3})), "dev: import takes a snapshot or a bare state")
	Dev.snap_load(1)  # "t": the run as saved
	check(Game.state.items.has("Robot") and Game.state.dev and Game.ctx.screen == "map", "dev: a snapshot loads on the map")
	DirAccess.remove_absolute("user://rules_test_snaps.json")
	Progress.history = []
	Progress.dev_history = []
	Progress.record_history()
	check(Progress.history.is_empty() and Progress.dev_history.size() == 1 and Progress.dev_history[0].dev, "dev: the run goes to Dev runs, not History")
	# The Dev Panel's testing options (prefs; only with Developer mode on).
	s = fresh()
	s.rolledHere = false
	Game.ctx.current = "The Ocean"
	var prefs_was: Dictionary = Progress.prefs.duplicate(true)
	Progress.prefs.devMode = true
	Progress.prefs.devDice = 6
	Progress.prefs.devDiceUnknown = true
	check(Game.do_roll().size() == 6 and int(s.emptyElements) == 1 and s.dev, "dev: at least 6 dice a roll and an Unknown Element; the run becomes a dev run")
	s.visits = int(Data.t("BREAKPOINT_GATE_VISIT"))
	while not Catalog.is_sunset_visit(s):
		s.visits += 1
	s.mat = []
	check(not Game.lock_in_ends_run(), "a missed breakpoint doesn't end the run (off while testing, the user 2026-11-24)")
	s.runComplete = true  # a gate: a mat scoring nothing would end the run
	s.mat = []
	check(Game.lock_in_ends_run(), "dev: a missed gate ends the run")
	Progress.prefs.devNoGameOver = true
	check(not Game.lock_in_ends_run(), "dev: not with No game over on")
	Progress.prefs.devMode = false
	check(Game.lock_in_ends_run(), "dev: the options only work with Developer mode on")
	Progress.prefs = prefs_was


## Playing cards at a Classic challenge (core/hand.gd).
func _hand_tests() -> void:
	# Card playing at checks (core/hand.gd)
	var by_tier := {}
	for n in Data.t("CORE_ITEM_NAMES"):
		var mc = Catalog.mat_card(n)
		if mc != null and not ["Metropolis", "Maglev Train"].has(n):  # those two reshape the mat
			by_tier[mc.tier] = by_tier.get(mc.tier, []) + [n]
	big = by_tier.keys().filter(func(t): return t != "MATERIAL" and t != "CAPSTONE").reduce(func(a, t): return a + by_tier[t], [])
	capst = by_tier.CAPSTONE[0]
	var s := fresh()
	s.visits = 2  # stage 0: three open slots
	s.items = big.slice(0, 12) + ["H"]
	s.mat = big.slice(0, 2)
	s.matPlays = [big.slice(0, 2)]
	Rng.feed(range(20).map(func(i): return 0.37))
	var hd := Hand.deal(s)
	Rng.feed(range(20).map(func(i): return 0.37))
	check(Hand.deal(s).hand == hd.hand, "hand: the shuffle comes from Rng (repeatable)")
	check(s.mat.is_empty() and s.matPlays.is_empty(), "hand: a check's deal clears the mat and its plays")
	check(hd.hand.size() == 6 and hd.deck.size() == 6 and hd.discards.is_empty(), "hand: deals 6, the rest is the deck")
	check((hd.hand + hd.deck).all(func(n): return n != "H"), "hand: the deck is the owned mat cards")
	check(Hand.draw(hd, 3) == 3 and hd.hand.size() == 9 and Hand.draw(hd, 2) == 1 and hd.hand.size() == 10, "hand: draws never past 10")
	check(hd.tosses == int(Data.t("HAND_DISCARDS")) and not hd.has("plays"), "hand: a check's discards; plays aren't counted")
	# The fresh side deck: cards crafted since the last check come first.
	s.visits = 6
	s.visitLog = [{"items": [big[2]]}, {"items": []}, {"items": []}, {"items": [big[10]]}, {"items": [big[11], "H"]}, {"items": [big[0]]}]
	Rng.feed(range(20).map(func(i): return 0.37))
	hd = Hand.deal(s)
	check(hd.fresh == [big[10], big[11], big[0]] and hd.hand.slice(0, 3).all(func(n): return hd.fresh.has(n)) and not hd.fresh.has(big[2]), "hand: the fresh side deck (crafted since the last check) is dealt first")
	check(hd.deck.all(func(n): return not hd.fresh.has(n)) and hd.hand.size() + hd.deck.size() == 12, "hand: then the rest, one deck")
	# Plays: 1-5 hand cards, packed automatically, refilled 1 for 1, nothing comes back.
	hd = {"deck": big.slice(6, 8), "hand": big.slice(1, 5), "discards": [], "fresh": [], "tosses": 1}
	s.visits = 2
	s.mat = big.slice(0, 1)
	s.matPlays = [big.slice(0, 1)]
	var g = Hand.gain(s, {}, [big[1]])
	check(g != null and is_equal_approx(g, Mat.score(Mat.on_mat({"mat": [big[0], big[1]]}), s, {}).total - Mat.score(Mat.on_mat(s), s, {}).total) and s.mat == [big[0]], "hand: the preview gives the score change and changes nothing")
	check(Hand.play(hd, s, [big[1]]) == "" and s.mat == [big[0], big[1]] and hd.hand.size() == 4 and hd.hand.has(big[6]) and hd.deck.size() == 1, "hand: a play packs onto the mat and refills the hand 1 for 1")
	check(s.matPlays == [[big[0]], [big[1]]], "hand: each play's cards are kept for the scoring")
	check(Hand.gain(s, {}, [big[2], big[3]]) == null, "hand: no preview when it doesn't fit")
	check(Hand.score_after(s, {}, [big[2], big[3]]) == null and not Hand.fits(s, [big[2], big[3]]), "hand: no score after, no fit, when it doesn't fit")
	var sa = Hand.score_after(s, {}, [big[1]])
	check(sa != null and is_equal_approx(sa.total - Mat.score(Mat.on_mat(s), s, {}).total, Hand.gain(s, {}, [big[1]])), "hand: the score after a play less the score now is its gain")
	check(Hand.play(hd, s, [big[2], big[3]]).begins_with("There's no room") and s.mat.size() == 2, "hand: a play must fit whole")
	check(Hand.play(hd, s, ["Nope"]) != "" and Hand.play(hd, s, []) != "", "hand: only hand cards")
	check(not Hand.mat_full(hd, s), "hand: a free slot: the check goes on")
	check(Hand.play(hd, s, [big[2]]) == "" and s.mat.size() == 3 and Hand.mat_full(hd, s), "hand: nothing in the hand or deck fits: the mat is full")
	var held: int = hd.hand.size()
	hd.deck = [big[9]]
	check(Hand.discard(hd, [big[4]]) == "" and hd.hand.size() == held and hd.hand.has(big[9]) and hd.discards.has(big[4]) and hd.tosses == 0, "hand: a discard costs one and refills 1 for 1")
	check(Hand.discard(hd, [big[9]]) == "No discards left this challenge." and hd.hand.has(big[9]), "hand: no discards past the budget")
	hd = {"deck": [], "hand": big.slice(0, 7), "discards": [], "fresh": [], "tosses": 1}
	s.mat = []
	s.matPlays = []
	hd = {"deck": [], "hand": big.slice(0, 7), "discards": [], "fresh": [], "tosses": 1}

	# "Anything you make in one play counts twice" (Mat.together).
	var trio: Array = []
	var tsu := ""
	for su in Data.t("ELEMENT_SUIT_LABEL").keys():
		var with_su: Array = big.filter(func(n): return Catalog.mat_card(n).pips.has(su))
		if with_su.size() >= 3:
			trio = with_su.slice(0, 3)
			tsu = su
			break
	s.visits = 20  # the whole mat open
	s.mat = trio.duplicate()
	s.matPlays = trio.map(func(n): return [n])
	var apart: Dictionary = Mat.score(Mat.on_mat(s), s, {})
	s.matPlays = [trio.duplicate()]
	var togeth: Dictionary = Mat.score(Mat.on_mat(s), s, {})
	check(trio.size() == 3 and togeth.mult > apart.mult and togeth.together.combos.any(func(x): return x.kind == "suit" and x.name == tsu), "together: a suit combo played in one play adds its bonus again (%s vs %s)" % [togeth.mult, apart.mult])
	s.matPlays = []
	check(Mat.score(Mat.on_mat(s), s, {}).total == apart.total, "together: cards played one at a time score as the mat always did")
	# Between checks the check's own result stands (the user, 2026-11-28).
	var fz := {"visits": 4, "checkRound": 3, "mat": ["B", "A"], "lastCheck": {"v": 3, "total": 120.0, "mult": 0.75, "mat": ["A", "B"]}}
	var fc := [{"name": "B"}, {"name": "A"}, {"name": "Coral Reef"}]  # a capstone crafted since: always on, still frozen
	check(Orders.frozen(fz) != null and Orders.mult_for(fc, fz) == 0.75, "between checks: the check's challenge multiplier stays, a new capstone too")
	fz.hand = {}
	check(Orders.frozen(fz) == null, "in a check's hand: the mat scores live")
	fz.erase("hand")
	fz.checkRound = 6
	check(Orders.frozen(fz) == null, "the next check started: the mat scores live")
	# The bonus counts sets made inside the play only (the user, 2026-11-28).
	s.mat = trio.slice(0, 2)
	s.matPlays = [[trio[0]], [trio[1]]]
	var other: Array = big.filter(func(n): return not Catalog.mat_card(n).pips.has(tsu) and not trio.has(n))
	var mixed: Array = [trio[2], other[0]]
	check(Mat.together(Mat.on_mat({"mat": mixed}), {"matPlays": [mixed]}).combos.is_empty(), "together: a set finished with the mat's cards earns no from-the-hand bonus")
	s.mat = []
	s.matPlays = []
	# Cruise Ship's Grand Voyage (the user, 2026-11-26): +1 multiplier per capstone crafted this run.


## Hard Mode, Zen and Missions.
func _mode_tests() -> void:
	# Hard Mode (the user, 2026-11-28): an item breaks on its 3rd use as a part.
	keep_state = Game.state
	Game.state = Game.fresh_state()
	Game.state.mode = "hard"
	Game.state.items = ["Water", "Tree"]
	Game.state.mat = ["Water"]
	Game._wear(["Water"], "Seaweed")
	Game._wear(["Water"], "Cloud")
	var left := Game.uses_left("Water")
	Game._wear(["Water"], "Banana")
	check(left == 1 and not Catalog.owns(Game.state, "Water") and not Game.state.mat.has("Water") and Game.ctx.broken == ["Water"],
		"hard: an item breaks on its 3rd use, off the mat too")
	Game._wear(["Tree"], "Water")
	check(Game.uses_left("Tree") == 2 and not Game.state.itemUses.has("Water"), "hard: a part wears once; a re-crafted item starts fresh")
	Game.state.visitLog = [{"station": "The Ocean", "items": ["Water", "Seaweed"], "elements": {}}]
	Game.state.items = ["Water"]
	check(Game.recipes() == ["Seaweed", "Water"], "hard: My Recipes lists what was made this run, the broken ones first")
	Game.state.mode = "classic"
	check(Game.uses_left("Tree") == -1 and Game.recipes().is_empty(), "classic: no uses, no My Recipes")
	Game.state.mode = "zen"
	Game.state.visits = 24
	Game.state.lastStation = "The Ocean"
	Game.go_map()
	check(not Game.state.finalCheckPending and not Game.state.ended and not Catalog.is_mat_check_visit(Game.state) and Catalog.flies(Game.state),
		"zen: no challenges, no last turn, travel anywhere")
	Game.go_station("The City")
	check(Game.do_roll().size() == 6, "zen: 6 dice")
	var keep_prefs := Progress.prefs.duplicate(true)
	var keep_past := Progress.history
	Progress.history = []
	Progress.prefs.missions = {}
	Progress.prefs.capstonesEverCrafted = []
	var cards: Dictionary = Data.t("CORE_ITEM_STATION")
	check(Data.t("MISSIONS").all(func(m): return (m.items + m.get("craft", [])).all(func(n): return cards.has(n)) and Data.t("STATION_BY_NAME").has(m.start) and (m.has("craft") != m.has("score")) and m.turns[0] < m.turns[1] and m.turns[1] < m.turns[2]),
		"missions: real cards and stations, one goal, turns in order")
	var shown := Progress.missions().size()
	Progress.prefs.capstonesEverCrafted = ["Space Station"]
	check(shown == Data.t("MISSIONS").size() - 1 and Progress.missions().size() == shown + 1, "missions: hidden until its end-game cards were seen in Classic")
	check(Progress.open_missions().map(func(m): return m.id) == ["idea", "apple"], "missions: two open at a time")
	Game.start_mission("idea")
	var rolls := Game.do_roll()
	Game.start_mission("idea")
	check(Game.do_roll() == rolls and rolls.size() == 4 and Progress.prefs.pinnedItems == ["Light Bulb"], "missions: the same dice on every try")
	Game.state = JSON.parse_string(JSON.stringify(Game.state))  # a save and load
	Game.go_map()
	Game.go_station("The Power Plant")
	Game.state.items += ["Glass", "Wire", "Battery"]
	check(not Game.state.ended and not Catalog.is_mat_check_visit(Game.state), "missions: no challenges")
	Game.craft_raw("Light Bulb")
	check(Game.state.ended and Game.state.missionStars == 3 and Progress.mission_stars("idea") == 3 and Progress.open_missions().size() == 3, "missions: the goal made ends it with its stars; the next one opens")
	Game.start_mission("show")
	Game.state.items += ["Tree", "Deer", "Canoe", "Log Cabin", "Salmon"]
	Game.place_mat_cards(["Tree", "Deer", "Canoe", "Log Cabin", "Salmon"])
	check(Game.state.ended == (Game.mat_score().total >= 300) and Game.state.ended, "missions: a mat score is a goal too (%d)" % Game.mat_score().total)
	Game.start_mission("idea")
	Game.state.visits = 9
	Game.go_map()
	check(Game.state.ended and not Game.state.has("missionStars") and Progress.mission_stars("idea") == 3, "missions: out of turns; the best stars stay")
	Game.start_run("Robot", "zen")
	Game.craft_raw("Robot")
	Game.state.items += ["Robot", "Space Station"]
	check(not Catalog.item_open(Game.state, "Biofuel") and Catalog.item_open(Game.state, "Planet") and Progress.prefs.capstonesEverCrafted == ["Space Station"],
		"zen: only end-game cards seen in Classic")
	Progress.prefs = keep_prefs
	Progress.history = keep_past


## Draft & Craft: a run, buying, "?", activating, the station rules, the board's rewards.
func _draft_tests() -> void:
	Game.start_draft()
	ds = Game.state
	check(Draft.phase(ds) == "start" and ds.draft.opts.size() == 3 and ds.draft.opts.all(func(n): return Data.t("CAPSTONES").has(n)) and DraftPacks.open_start_pack(ds).is_empty(),
		"draft: 1 of 3 capstones first")
	for st in Data.t("STATION_BY_NAME"):
		for t in 20:
			var sp := DraftPacks.start_packs(ds, st)
			if sp.size() != DraftPacks.START or sp.any(func(p): return p.cards.size() != 3 or p.cards.any(func(n): return not DraftPacks.shows(n, p)) or p.kind == "item" and not p.cards.has(p.name)):
				check(false, "draft: %s's starting packs: %s" % [st, sp])
			var dealt := []
			for p in sp:
				dealt.append_array(p.cards)
			var twos: Array = dealt.filter(func(n): return Data.t("ITEM_TIER")[n] != "MATERIAL")
			if twos.size() != DraftPacks.START_TWOS or not Catalog.mat_card(sp[0].cards[0]).stations.has(st) or dealt.any(func(n): return dealt.count(n) > 1) \
					or twos.any(func(n): return Data.t("ITEM_TIER")[n] != "COMPONENT" or Catalog.mat_card(n).points > DraftPacks.FIRST_MOST and n != "Building"):
				check(false, "draft: %s's starting packs: tier 1 and 2 low tier 2 cards, one its own: %s" % [st, dealt])
	check(DraftPacks.start_packs(ds, "The City").any(func(p): return p.kind == "station" and p.cards.has("Building")), "draft: The City's starting pack holds a Building (the user, 2026-12-20)")
	ds.draft.opts = ["Coral Reef", "Robot", "Homestead"]
	check(not Draft.begin(ds, "Fruit Cake") and Draft.begin(ds, "Coral Reef") and ds.items == ["Coral Reef"]
		and Mat.caps_owned(ds) == ["Coral Reef"] and Mat.caps_on(ds).is_empty(), "draft: the capstone chosen is owned (off the board till activated); its station's packs to open")
	check(ds.draft.opts.all(func(p): return p.kind != "station" or p.name == "The Ocean"), "draft: the packs are its station's")
	var first: Array = []
	for i in DraftPacks.START:
		first += Game.draft_do(DraftPacks.open_start_pack)
	check(first.all(func(n): return Data.t("ITEM_TIER")[n] == "MATERIAL" or Catalog.mat_card(n).points <= 12), "draft: the first packs are tier I")
	check(first.size() == 3 * DraftPacks.START and first.duplicate().all(func(n): return first.count(n) == 1) and ds.items == ["Coral Reef"] + first and Draft.phase(ds) == "ready" and DraftPacks.open_start_pack(ds).is_empty(), "draft: 4 packs of 3 different cards")
	var d_foe = DraftStations.rival(ds, int(ds.visits))
	check(d_foe != null and d_foe.station == "The Ocean" and d_foe.score > 0 and d_foe.score <= DraftStations.OPENING, "draft: the first challenge is the starting capstone's station's, an easy display")
	var d_wait := Draft.welcome(ds)
	var d_first_acts: Array = DraftPay.offer(ds)
	var d_gift: Array = DraftPay.gather(ds, "The Ocean")
	check(d_wait and d_first_acts.size() == 1 and d_gift.map(func(g): return g.sym) == Data.t("ELEMENT_SUIT_LABEL").keys() and Data.t("ELEMENT_SUIT_LABEL").keys().all(func(su): return Catalog.count(ds, su) == 1)
		and DraftPay.gathering(ds).is_empty() and not Draft.welcome(ds), "draft: first 1 of each element, one tap, once")
	check(ds.elements.keys().all(func(k): return Data.t("ELEMENT_SUIT_LABEL").has(k)), "draft: only suits held, no single elements")
	Game.start_draft_check()
	Game.deal_hand()
	check(Game.check_hand() != null and ds.hand.hand.size() == Hand.start() and Orders.current(ds).hash() == d_foe.order.hash() and Orders.tiers(int(ds.visits)).one == d_foe.score,
		"draft: challenge 1, the station's score to beat")
	ds.erase("hand")
	var d_open: Dictionary = ds.duplicate(true)
	check(DraftPath.board_at(d_open) == 0 and DraftPath.beaten_stations(d_open).is_empty(), "board: at the start till the opening station's beaten")
	d_open.checkLog = [{"v": d_open.visits, "q": 100.0}]
	Draft.finish(d_open, 4)
	check(Draft.phase(d_open) == "cards" and int(d_open.draft.stop) == 0 and d_open.draft.leg.from == 0 and d_open.draft.leg.to > 100 and DraftPath.beaten_stations(d_open) == ["The Ocean"]
		and DraftPath.board_at(d_open) == 0 and not d_open.draft.nodes.any(func(d): return d.has("got")), "board: the opening station beaten, its score waits for its rewards")
	var d_late: Dictionary = JSON.parse_string(JSON.stringify(d_open))  # saved in between
	d_late.draft.nodes[0] = {"k": "unknown", "n": 1}
	d_late.draft.leg.to = 200.0
	DraftPay.gather(d_late, "The Ocean")
	DraftPacks.skip(d_late)
	DraftShop.leave(d_late)
	check(Draft.phase(d_late) == "map" and Draft.waiting(d_late) and not d_late.draft.nodes[0].has("got"), "board: after its cards and the selling, the map")
	var d_unk := int(Util.get_or(d_late, "emptyElements", 0))
	Draft.advance(d_late)
	check(Draft.phase(d_late) == "ready" and d_late.draft.nodes[0].get("got") and int(d_late.emptyElements) == d_unk + 1, "board: its nodes paid then, and the next challenge")
	d_open.draft.erase("unmapped")
	check(DraftPath.board_at(d_open) > 0 and DraftPath.board_at(d_open) < 1, "board: the opening station beaten, its score starts the track")
	_board(d_open)
	ds.draft.erase("rival")  # the mat challenges below go on from here
	var fresh := func() -> String: return ds.draft.opts.filter(func(n): return not ds.items.has(n))[0]
	var d_before: int = ds.elements.values().reduce(func(a, b): return a + b, 0)
	check(Draft.finish(ds, 2).is_empty() and Draft.waiting(ds) and int(DraftPay.gathering(ds).n) == 2 and DraftPay.gathering(ds).opts.size() == 3 and DraftPay.gather(ds, "Nowhere").is_empty(), "gather: first 1 of 3 stations to gather from")
	ds.draft.gather.opts[0] = "The Ocean"
	var rolled := DraftPay.gather(ds, "The Ocean")
	check(rolled.all(func(g): return g.sym in ["organic", "earth"]) and ds.elements.values().reduce(func(a, b): return a + b, 0) == d_before + 2 and not Draft.waiting(ds) and DraftPay.gather(ds, "The Ocean").is_empty() and ds.draft.log[-1].k == "gather",
		"gather: that station's suits only, once, logged")
	var d_suit_n := {}
	for st in Data.t("STATION_BY_NAME"):
		check(DraftPay.station_suits(st).size() == 3 and Data.t("DRAFT_PACK_SUITS")[st].any(func(su): return DraftPay.station_suits(st).has(su)), "gather: %s shows 3 suits" % st)
		var d_acts := [0, 1, 2].map(func(k): return DraftPay.action({"draft": {"n": k}}, st))
		check(d_acts[0] != d_acts[1] and d_acts[0] == d_acts[2] and d_acts.all(func(a): return Data.icon(a[1]) != null), "gather: %s's two actions in turn, with art" % st)
		for su in DraftPay.station_suits(st):
			d_suit_n[su] = d_suit_n.get(su, 0) + 1
	check(d_suit_n.size() == 4 and d_suit_n.values().min() >= 5, "gather: no suit is rare over all the stations")
	check(rolled.size() == 2 and [1, 2, 3, 4].map(Draft.dice) == [1, 2, 3, 3] and Draft.dice(1, true) == 4 and Draft.phase(ds) == "pick" and int(ds.draft.n) == 2 and ds.draft.opts.size() == DraftPacks.OFFER[0], "draft: an element per breakpoint, up to 3, a station 4; then 2 packs")
	var d_purse: Dictionary = ds.elements
	ds.elements = {"organic": 9999.0, "earth": 9999.0, "metal": 9999.0, "reactive": 9999.0}
	for pack_n in [3, 6, 7]:  # the last choice of a stage, and the late one's first (n - 1 is the challenge just played)
		var pack_tier := Draft.stage_at(pack_n)
		for t in 30:
			for p in DraftPacks.packs(ds, pack_tier):
				ds.draft.merge({"phase": "pick", "n": pack_n + 1, "opts": [p]}, true)
				DraftPacks.choose_pack(ds, p.name)
				var o: Array = ds.draft.opts
				if o.any(func(n): return Data.t("ITEM_TIER")[n] == "CAPSTONE"):  # late: 2 of the places (tested below)
					continue
				if o.size() != 3 or o[0] == o[1] or o[1] == o[2] or o[0] == o[2] or not o.any(func(n): return Draft.can_take(ds, n)) or o.any(func(n): return not DraftPacks.shows(n, p) \
						or not DraftPacks.open_at(n, pack_tier) or pack_tier == 3 and (Catalog.mat_card(n).points > 29 or Catalog.mat_card(n).points < 20 and not p.name in ["Greenhouse", "Old Growth Forest"])):
					check(false, "draft: a tier %d pack %s holds %s" % [pack_tier, p, o])
	ds.elements = d_purse
	ds.draft.erase("shop")
	ds.draft.n = 2
	check([1, 3, 4, 6, 7].map(Draft.stage_at) == [1, 1, 2, 2, 3] and not DraftPacks.open_at("Computer", 1) and DraftPacks.open_at("Computer", 2) and not DraftPacks.open_at("Rocket", 2) and DraftPacks.open_at("Rocket", 3)
		and DraftPacks.open_at("Clock", 1) and not DraftPacks.open_at("Sailboat", 1) and DraftPacks.open_at("Sailboat", 2) and DraftPacks.open_at("Water", 1), "stages: which cards come when (the user, 2026-12-14)")
	var d_mid: Dictionary = ds.duplicate(true)
	d_mid.draft.n = 8
	var d_t3 := 0
	for t in 600:
		d_t3 += DraftPacks.draw_cards(d_mid, {"kind": "suit", "name": "metal"}, 2, 3).filter(func(n): return Data.t("ITEM_TIER")[n] == "CREATION").size()
	check(d_t3 > 100 and d_t3 < 270, "stages: a tier 3 card now and then in the middle (%d of 1800)" % d_t3)
	# A card on offer is free (its pack was paid for), and so is playing it.
	var d_t2: String = DraftPacks.pool(ds, ["COMPONENT"]).filter(func(n): return Catalog.mat_card(n).pips.size() == 1)[0]
	var d_t2su: String = Catalog.mat_card(d_t2).pips[0]
	var d_other := "metal" if d_t2su != "metal" else "organic"
	var d_dr: Dictionary = ds.duplicate(true)
	var d_sym: String = Data.t("ELEMENT_SUIT").keys().filter(func(k): return not Catalog.mat_card("Engine").pips.has(Data.t("ELEMENT_SUIT")[k]))[0]
	d_dr.elements = {d_sym: 1.0}
	var d_dhand := {"deck": ["Engine", "Water"], "hand": []}
	check(Hand.suit_draw(d_dhand, d_dr, d_sym) == "" and d_dhand.hand == ["Water"], "draw: none of its colour left, a tier 1 card")
	ds.draft.merge({"phase": "cards", "opts": [d_t2], "shine": {}}, true)
	ds.elements = {d_other: 1.0}
	check(DraftPay.short_suits(ds, d_t2).is_empty() and DraftPacks.choose_card(ds, d_t2) and ds.items.has(d_t2) and ds.elements == {d_other: 1.0}, "draft: a card on offer is free")
	check(ds.draft.log[-1].k == "card" and ds.draft.log[-1].got == d_t2, "draft: a choice goes in the run's log (for a shared code)")
	var d_t1: String = DraftPacks.pool(ds, ["MATERIAL"])[0]
	var d_free: Array = Data.t("ITEM_TIER").keys().filter(func(n): return Data.t("ITEM_TIER")[n] == "MATERIAL" and Catalog.mat_card(n) != null)
	check(d_free.all(func(n): return Mat.card(ds, n).pips.is_empty()), "draft: no tier 1 card has a suit")
	check(DraftPacks.shows("Wire", {"kind": "suit", "name": "metal"}) and not DraftPacks.matches("Wire", {"kind": "suit", "name": "metal"}), "draft: a suit pack has the tier 1 cards of its stations")
	ds.draft.phase = "check"
	var d_hd := {"deck": [], "hand": [d_t2, d_t1], "discards": [], "fresh": [], "tosses": 0}
	ds.elements = {}
	check(not Hand.mat_full(d_hd, ds) and Hand.play(d_hd, ds, [d_t2]) == "" and ds.mat == [d_t2] and ds.elements.is_empty(), "draft: playing a card is free")
	# A "?" pays for a suit you're short of, your own first (the user, 2026-12-12).
	var d_pay := {"mode": "draft", "draft": {}, "elements": {"metal": 1.0}, "emptyElements": 1}
	check(DraftPay.payment(d_pay, {"metal": 1}) == {"use": {"metal": 1}, "unknown": 0, "short": []}, "draft: a ? isn't spent on a suit you have")
	check(DraftPay.payment(d_pay, {"metal": 2}) == {"use": {"metal": 1}, "unknown": 1, "short": []} and DraftPay.lacks(d_pay, {"metal": 1, "earth": 1}).is_empty(), "draft: a ? covers one missing")
	check(DraftPay.lacks(d_pay, {"metal": 1, "earth": 1, "organic": 1}) == ["earth", "organic"], "draft: one ? doesn't cover two")
	DraftPay.spend(d_pay, {"metal": 2})
	check(d_pay.elements.is_empty() and d_pay.emptyElements == 0, "draft: what pays is what's spent")
	_pack_prices(ds)
	ds.mat = []
	ds.matPlays = []
	ds.draft.merge({"phase": "cards", "opts": [d_t1], "from": {"kind": "suit", "name": "earth"}}, true)
	check(DraftPacks.choose_card(ds, d_t1) and ds.items.has(d_t1), "draft: a tier 1 card is free to take")
	ds.draft.merge({"phase": "cards", "opts": [DraftPacks.pool(ds, ["MATERIAL"])[0]], "from": {"kind": "suit", "name": "earth"}}, true)
	var d_held: Dictionary = ds.elements.duplicate()
	DraftPacks.skip(ds)
	check(ds.elements == d_held and Draft.phase(ds) != "cards", "draft: Pass, nothing taken, nothing for it")
	var d_re: Dictionary = ds.duplicate(true)
	d_re.elements = {"metal": 3.0, "earth": 1.0}
	d_re.emptyElements = 1
	d_re.draft.n = 8
	d_re.draft.erase("buyer")
	d_re.draft.merge({"phase": "cards", "opts": ["Glass", "Wire", "Robot"], "from": {"kind": "suit", "name": "metal"}}, true)
	check(DraftPacks.reroll_price(d_re) == {"unknown": 1} and DraftPacks.reroll_price(d_re.merged({"emptyElements": 0}, true)).is_empty(), "reroll: one ? element, none without")
	check(DraftPacks.reroll(d_re) and d_re.elements == {"metal": 3.0, "earth": 1.0} and int(d_re.emptyElements) == 0 and d_re.draft.opts.size() == 3 and d_re.draft.opts.has("Robot")
		and not d_re.draft.opts.has("Glass") and not d_re.draft.opts.has("Wire") and not DraftPacks.reroll(d_re), "reroll: other cards, a capstone stays, once")
	DraftPacks.skip(d_re)
	check(not d_re.draft.has("rerolled"), "reroll: the next choice can be again")
	var d_costs := {}
	for d_b in Data.t("BADGES"):
		var d_pair: Array = d_b.cost.duplicate()
		d_pair.sort()
		d_costs[d_b.station] = d_costs.get(d_b.station, {}).merged({str(d_pair): true})
		check(d_b.cost.size() == 2 and d_b.cost.all(func(su): return DraftPay.station_suits(d_b.station).has(su)), "badges: %s costs 2 of its station's colours" % d_b.id)
	check(d_costs.keys().all(func(st): return d_costs[st].size() >= 3), "badges: a station's cost different pairs")
	var d_up: String = d_t1
	var d_plain: float = Catalog.mat_card(d_up).points
	for lv in [1, 2]:
		ds.draft.merge({"phase": "cards", "opts": [d_up], "shine": {}}, true)
		check(DraftPacks.choose_card(ds, d_up) and Mat.level(ds, d_up) == lv and Mat.on_mat({"mat": [d_up], "items": ds.items, "ups": ds.ups})[0].points == d_plain * (lv + 1),
			"draft: a card the deck has is upgraded, its points x%d" % (lv + 1))
	ds.draft.merge({"phase": "cards", "opts": [d_up], "shine": {}}, true)
	check(not DraftPacks.choose_card(ds, d_up), "draft: not past gold")
	var d_shiny: String = DraftPacks.pool(ds, ["MATERIAL"])[0]
	ds.draft.merge({"phase": "cards", "opts": [d_shiny], "shine": {d_shiny: 1}}, true)
	check(Draft.next_level(ds, d_shiny) == 1 and DraftPacks.choose_card(ds, d_shiny) and Mat.level(ds, d_shiny) == 1, "draft: a silver card from a pack comes silver")
	var d_shone := 0
	ds.draft.n = 24
	for k in 400:
		d_shone += DraftPacks.roll_shine(ds, ["a"]).get("a", 0)
	check(d_shone > 20 and d_shone < 100, "draft: silver and gold now and then (%d)" % d_shone)  # 56 on average, sd 8
	ds.draft.n = 2
	check(not Draft.can_take(ds, "Robot") and DraftCaps.cap(ds) == "Coral Reef", "draft: one capstone a run, the one chosen at the start")
	# Activating (the user, 2026-12-10): in a challenge, its colours paid, onto the capstone side, 2 at most.
	ds.draft.phase = "check"
	ds.hand = Hand.deal(ds)  # Coral Reef's button: the hand back, 10 drawn
	var d_cards: int = ds.hand.hand.size() + ds.hand.deck.size()
	ds.elements = {"organic": 4.0}
	check(DraftPay.activate(ds, "Coral Reef") and Mat.caps_on(ds) == ["Coral Reef"] and ds.elements == {"organic": 1.0} and not DraftPay.can_activate(ds, "Coral Reef"), "draft: a capstone activated with its colours, once a challenge")
	check(ds.hand.hand.size() == mini(Hand.most(), d_cards) and ds.hand.hand.size() + ds.hand.deck.size() == d_cards, "capstone button: Coral Reef, the hand back into the deck, 10 drawn")
	ds.erase("hand")
	check(not DraftPay.can_activate(ds, "Robot"), "draft: not without the elements")
	check(not DraftPay.activate(ds, "Robot") and ds.elements == {"organic": 1.0}, "draft: the button spends nothing when short")
	ds.capsOn = []
	ds.draft.phase = "ready"
	ds.elements = {"metal": 3.0, "reactive": 1.0}
	ds.mat = []
	ds.draft.phase = "ready"
	ds.draft.n = 3
	Draft.set_round(ds)
	ds.checkLog = [{"v": ds.visits, "q": 500.0}]
	ds.draft.merge({"stop": 0, "leg": {"from": 0.0, "to": 400.0}}, true)  # the next stop's reached
	Game.start_draft_check()
	check(Orders.current(ds) != null, "draft: a challenge every turn")
	Draft.finish(ds, 4)
	check(Draft.phase(ds) == "pick" and DraftPath.board_at(ds) == 0 and not DraftPath.station_due(ds) and not DraftPath.stop_unmapped(ds), "draft: the packs first, the score not on the board yet")
	ds.elements = {"organic": 9.0, "earth": 9.0, "metal": 9.0, "reactive": 9.0}
	check(not DraftPacks.choose_pack(ds, "Nothing") and DraftPacks.choose_pack(ds, ds.draft.opts.filter(func(p): return p.kind != "galactic")[0].name) and ds.emptyElements >= 1, "draft: a tier IV pack, an Unknown Element")
	ds.draft.shine = {}
	check(DraftPacks.choose_card(ds, ds.draft.opts.filter(func(n): return Draft.can_take(ds, n))[0]) and Draft.phase(ds) == "pick" and ds.draft.opts.size() == DraftPacks.OFFER[Draft.stage(ds) - 1] - 1, "draft: the chosen card joins the deck, the other packs still on offer")
	DraftShop.leave(ds)
	check(Draft.phase(ds) == "map", "draft: then the map")
	check(DraftPath.station_coming(ds), "draft: a station comes next, known before the score is on the board")
	Draft.advance(ds, DraftStations.displays(ds))
	check(Draft.phase(ds) == "stations" and Draft.waiting(ds) and ds.draft.opts.size() == 3 and DraftPath.board_at(ds) == 1, "draft: the total at the next stop: 3 stations to choose from")
	var g_ok := true  # the window before the choice: all a win can offer is in it, at every stage
	for n in [4, 10, 16]:
		var gs: Dictionary = ds.duplicate(true)
		gs.draft.n = n
		var foe_st: String = gs.draft.opts[0]
		gs.draft.rivals[foe_st] = StationDisplay.new(gs, foe_st).best()
		var g := DraftStations.gives(gs, foe_st)
		gs.draft.rival = gs.draft.rivals[foe_st].merged({"station": foe_st})
		gs.draft.n = n + 1  # beaten
		for k in 10:
			DraftStations.offer_display_cards(gs)
			g_ok = g_ok and gs.draft.opts.all(func(c): return g.cards.has(c) or not Draft.can_take(gs, c)) and Badges.offer(gs, foe_st).all(func(b): return g.badges.has(b))
	check(g_ok, "draft: a station's window before the choice has every badge and card a win can offer")
	check(DraftStations.choose_station(ds, ds.draft.opts[1]) and DraftStations.rival(ds, int(ds.visits)) != null and Draft.phase(ds) == "ready", "draft: chosen, then its challenge")
	var r_ok := true
	for n in 4:
		ds.draft.n = n * 6 + 3
		ds.draft.stop = n
		Draft.set_round(ds)
		for st in Data.t("STATION_BY_NAME"):
			var b := StationDisplay.new(ds, st).best()
			var full: Array = b.cards.map(func(x): return Catalog.mat_card(x))
			var more: Array = DraftPacks.pool(ds, DraftPacks.PLAIN, "", true).filter(func(x): return Catalog.mat_card(x).stations.has(st) and not b.cards.has(x) and Mat.fits(full + [Catalog.mat_card(x)], Mat.stage(ds), Mat.mods({"visits": ds.visits, "order": b.order})))
			r_ok = r_ok and b.cards.size() >= 3 and b.score > 0 and (more.is_empty() or n == 0)
	check(r_ok, "draft: every station's display is a full board (one card short at the first stop)")
	ds.draft.stop = 1
	for n in [4, 10]:
		ds.draft.n = n
		Draft.set_round(ds)
		for st in Data.t("STATION_BY_NAME"):
			var r_sc: float = StationDisplay.new(ds, st, DraftStations.station_most(ds)).best().score
			var r_two: float = Data.t("DRAFT_TIERS")[n - 1][1]
			var r_top: float = lerpf(r_two, Data.t("DRAFT_TIERS")[n - 1][2], 0.5)
			check(r_sc <= r_top and r_sc >= r_two / 2, "draft: %s's score at %d is from about the 2nd breakpoint to 2.5, not over (%d of %d-%d)" % [st, n, r_sc, r_two, r_top])
	ds.draft.n = 4
	ds.draft.stop = 0
	Draft.set_round(ds)
	ds.draft.merge({"phase": "stations", "opts": ["The Ocean"]}, true)
	ds.draft.rivals = {"The Ocean": StationDisplay.new(ds, "The Ocean").best()}
	check(DraftStations.choose_station(ds, "The Ocean") and Draft.phase(ds) == "ready" and Orders.tiers(int(ds.visits)).one == ds.draft.rival.score
		and Orders.reward_for(ds.draft.rival.score, int(ds.visits)) == 4 and Orders.reward_for(ds.draft.rival.score - 1, int(ds.visits)) == 0, "draft: the station's score is the one breakpoint, the top one")
	Game.start_draft_check()
	check(Orders.current(ds) != null and DraftChallenges.GENTLE.has(Orders.current(ds).id) and Orders.current(ds).hash() == ds.draft.rival.order.hash(), "draft: a station's challenge: the one set when it was chosen, a gentle one early on")
	ds.emptyElements = 1
	check(not Game.reroll_order() and ds.emptyElements == 1, "draft: a station's challenge can't be swapped")
	# The station rules (MECHANICS.md "F2"), each on a state of its own.
	var r_round := Draft.round_of(17)
	var r_of := func(id: String) -> Dictionary:
		return {"mode": "draft", "visits": r_round, "matPlays": [], "mat": [], "order": {"id": id, "p": "The City", "round": r_round}}
	var r_t1: Dictionary = Catalog.mat_card(Data.t("ITEM_TIER").keys().filter(func(n): return Data.t("ITEM_TIER")[n] == "MATERIAL" and Catalog.mat_card(n) != null)[0])
	var r_is_react := func(n): return Catalog.mat_card(n) != null and not Mat.is_tier1(Catalog.mat_card(n)) and Catalog.mat_card(n).pips == ["reactive"]
	var r_react: Dictionary = Catalog.mat_card(Data.t("ITEM_TIER").keys().filter(r_is_react)[0])
	var r_ecl: Dictionary = r_of.call("eclipse")
	r_ecl.order.of = "reactive"
	var r_dark := Mat.score([r_t1, r_react, r_react, r_react], r_ecl, {})
	check(r_dark.base == r_t1.points and r_dark.combos.suit.size() == 1 and Mat.zeroes(r_ecl, [r_t1, r_react]) == [r_react.name], "station rule: Eclipse, the main colour scores 0, its combo counts")
	var r_old: Dictionary = r_of.call("dayOld")
	r_old.lastCheckedMat = [r_react.name]
	check(Mat.score([r_t1, r_react], r_old, {}).base == r_t1.points and Mat.zeroes(r_old, [r_t1, r_react]) == [r_react.name], "station rule: Day-Old, the last challenge's cards score 0")
	var r_short: Dictionary = r_of.call("shortCircuit")
	r_short.merge({"draft": {}, "demoStage": 3})
	var r_hand := {"hand": ["Water", "Sand", "Wire", "Glass"], "deck": ["Clay", "Brass", "Steel", "Wood"], "discards": [], "fresh": [], "tosses": 1}
	check(Hand.play(r_hand, r_short, ["Water"]) == "" and r_hand.discards.size() == 2 and r_hand.discards.all(func(n): return n in ["Sand", "Wire", "Glass"]) and r_hand.hand.size() == 4 and r_hand.tosses == 1 and r_hand.deck.size() == 1,
		"station rule: Short Circuit, a play discards 2 of the cards held, the hand refills")
	var r_deck := {"items": ["Water", "Robot"] + Data.t("ITEM_TIER").keys().filter(r_is_react).slice(0, 3)}
	var r_pass: Array = ["Sugar", "Water", "Yeast"].map(func(n): return Catalog.mat_card(n))
	var r_plain: float = Mat.score(r_pass, {"visits": ds.visits, "order": null}, {}).total
	check(DraftStations.rival_score(ds, r_pass, {"id": "fullRecipe", "p": "The Bakery", "round": int(ds.visits)}, "The Bakery").total >= r_plain, "station display: its capstone's passive on (The Bakery: Fruit Cake)")
	check(DraftStations.main_suit(r_deck) == "reactive" and DraftStations.rival_score(ds, [r_react], {"id": "eclipse", "p": "The City", "of": "reactive", "round": int(ds.visits)}).total > 0, "station rule: Eclipse takes the deck's main colour, never the station's own")
	check(Mat.score([r_react], r_of.call("keepOffGrass"), {}).base == r_react.points * 0.5, "station rule: Keep Off the Grass, Reactive cards half")
	var r_grass: Dictionary = r_of.call("keepOffGrass")
	r_grass.order.of = "earth|metal"
	var r_pairs := {}
	for k in 60:
		r_pairs[Orders.half_pair(k)] = true
	check(Mat.score([r_react], r_grass, {}).base == r_react.points and r_pairs.size() == 6, "station rule: Keep Off the Grass, its own 2 suits (6 pairs)")
	var r_three := [r_react, r_react, r_react]
	var r_crop := Mat.score(r_three, r_of.call("cropRotation"), {})
	var r_bare := Mat.score(r_three, {"visits": r_round}, {})
	check(r_crop.combos.suit.is_empty() and r_bare.combos.suit.size() == 1 and r_crop.mult == r_bare.mult - Mat.combo_bonus(Mat.groups(r_three).su) + 1,
		"station rule: Crop Rotation, no colour combos, +1 per colour")
	var r_flood: Dictionary = r_of.call("flood").merged({"items": Data.t("ITEM_TIER").keys().filter(func(n): return Catalog.mat_card(n) != null and not Mat.is_capstone(Catalog.mat_card(n))).slice(0, 20)}, true)
	var r_fh := Hand.deal(r_flood)
	var r_fl := func(a: Array): return a.filter(Catalog.is_flood).size()
	check(r_fl.call(r_fh.hand) == Hand.FLOOD_HAND and r_fl.call(r_fh.deck) == Hand.FLOOD_DECK and r_fh.hand.size() == Hand.start()
		and Hand.play(r_fh, r_flood, ["Flood"]) != "" and Catalog.mat_card("Flood 3").points == 0 and Catalog.mat_card("Flood 3").pips.is_empty()
		and Hand.discard(r_fh, ["Flood", "Flood 2"], r_flood) == "" and r_fl.call(r_fh.hand) <= Hand.FLOOD_DECK, "station rule: Flood, its cards in the hand and deck, never played, discarded")
	check(Mat.layout([], 3, Mat.mods(r_of.call("caveIn"))).kinds.count("locked") == Mat.layout([], 3).kinds.count("locked") + 2, "station rule: Cave-In, 2 slots blocked")
	var r_ds: Dictionary = ds.duplicate(true)
	r_ds.draft.n = 17
	var r_bakery := StationDisplay.new(r_ds, "The Bakery").best()
	check(r_bakery.order.hash() == DraftStations.order(r_ds).hash(), "draft: a station's display faces its challenge too")
	check(r_bakery.cards.has("Fruit Cake"), "draft: in the second half a display holds its station's capstone")
	r_ds.draft.merge({"phase": "check", "rival": r_bakery.merged({"station": "The Bakery", "round": Draft.round_of(17)})}, true)
	Draft.finish(r_ds, 4)
	check(not r_ds.draft.opts.has("Fruit Cake") and not r_ds.draft.opts.is_empty(), "draft: a beaten station's capstone never offered (one a run)")
	r_ds.draft.seed = 12345
	r_ds.draft.stop = 3
	var r_offers := range(20).map(func(_i):
		DraftStations.offer_stations(r_ds)
		return [r_ds.draft.opts, r_ds.draft.order, r_ds.draft.rivals.values().map(func(r): return r.order.id)])
	check(r_offers.all(func(o): return o[0].size() == 3 and o[1].hash() == r_offers[0][1].hash() and o[2].all(func(id): return id == o[1].id)) and DraftChallenges.MIXED.has(r_offers[0][1].id), "draft: 3 stations offered, one challenge for them all, the same each time asked")
	var d_lost: Dictionary = ds.duplicate(true)
	Draft.finish(d_lost, 0)
	check(DraftPay.gathering(d_lost).opts == ["The Ocean"] and DraftPay.offer(d_lost).size() == 1 and int(DraftPay.gathering(d_lost).n) == 2 and d_lost.draft.buyer == "The Ocean" and Draft.phase(d_lost) == "shop"
		and d_lost.draft.shop.badges.size() == 3 and d_lost.draft.opts.size() == DraftPacks.OFFER[Draft.stage(d_lost) - 1], "draft: a station lost to: 1 of its activities, 2 elements, and the same shop")
	var d_shown: Array = ds.draft.rival.cards
	Draft.finish(ds, 4)
	check(DraftPay.gathering(ds).opts == ["The Ocean"] and DraftPay.offer(ds).size() == 2 and DraftPay.gather(ds, "The Ocean", 1).size() == 2 and DraftPay.gather(ds, "The Ocean", 1).is_empty()
		and not DraftPay.gathering(ds).is_empty() and DraftPay.gather(ds, "The Ocean", 0).size() == 2 and DraftPay.gathering(ds).is_empty(), "draft: a station beaten: both its activities, 2 elements each, once each")
	check(Draft.phase(ds) == "cards" and ds.draft.opts.size() <= 3
		and (ds.draft.opts.all(func(n): return d_shown.has(n)) or d_shown.filter(func(n): return Draft.can_take(ds, n) and DraftPacks.open_at(n, Draft.stage(ds)) and (Draft.stage(ds) == 1 or Data.t("ITEM_TIER")[n] == "COMPONENT")).size() < 3) and ds.draft.from.name == "The Ocean", "draft: a station beaten: 1 of 3 of the cards it played")
	var d_purse2: Dictionary = ds.elements.duplicate()
	DraftPacks.skip(ds)
	check(Draft.phase(ds) == "shop" and ds.elements == d_purse2 and DraftShop.open_badges(ds) and Draft.phase(ds) == "badges" and ds.draft.opts.size() == 3
		and ds.draft.opts.all(func(b): return Data.t("BADGE_BY_ID")[b].station == "The Ocean"), "shop: then the Station Shop, with 3 of its badges")
	var d_badge: String = ds.draft.opts[0]
	var d_bcost := DraftPay.price(d_badge)
	var d_poor: Dictionary = ds.duplicate(true)
	d_poor.elements = {}
	d_poor.emptyElements = 0
	check(not DraftStations.choose_badge(d_poor, d_badge) and DraftStations.choose_badge(d_poor, "") and not Badges.has(d_poor, d_badge) and Draft.phase(d_poor) == "shop" and d_poor.draft.shop.badges.has(d_badge), "shop: a badge not paid for isn't had; Pass, back to the shop")
	var d_swap: Dictionary = ds.duplicate(true)
	d_swap.draft.badges = ["sprout", "bedrock", "live_wire", "layers"]
	d_swap.elements = {}
	for su in d_bcost:
		d_swap.elements[su] = float(d_bcost[su])
	var d_four: Dictionary = d_swap.duplicate(true)
	check(DraftStations.choose_badge(d_four, "") and Badges.held(d_four) == ["sprout", "bedrock", "live_wire", "layers"] and Draft.phase(d_four) == "shop", "badges: with 4 held, Pass keeps them")
	check(not DraftStations.choose_badge(d_swap, d_badge) and not DraftStations.choose_badge(d_swap, d_badge, "high_tide") and DraftStations.choose_badge(d_swap, d_badge, "bedrock")
		and Badges.held(d_swap) == ["sprout", d_badge, "live_wire", "layers"] and d_swap.elements.is_empty(), "badges: 4 at most; a 5th takes the place of one picked, for its price")
	var sp := {"draft": {"badges": [], "stop": 3}}
	check(Badges.add(sp, "sprout") and sp.draft.sprout == 3 and Badges.mult(sp, [], 0) == 0, "badges: Sprout grows from when it's taken, nothing at first")
	sp.draft.stop = 5
	check(Badges.mult(sp, [], 0) == 2, "badges: Sprout, +1 for each station beaten since")
	for su in d_bcost:
		ds.elements[su] = 2.0
	check(not DraftStations.choose_badge(ds, "nothing") and DraftStations.choose_badge(ds, d_badge) and d_bcost.keys().all(func(su): return Catalog.count(ds, su) == 2 - d_bcost[su]) and Badges.has(ds, d_badge) and Draft.phase(ds) == "shop" and ds.draft.shop.badges.size() == 2 and not ds.draft.shop.badges.has(d_badge), "shop: a badge bought, the other 2 still on offer")
	check(int(ds.draft.stop) == 1 and DraftPath.beaten_stations(ds).size() == 2, "board: a station beaten, one stop further")
	check(Mat.stage(ds) == 1 and Data.t("DRAFT_TIERS").size() == Draft.LAST + 1, "draft: the board's first station passed: the mat grows (the user, 2026-12-17)")
	ds.draft.n = 7
	Draft.set_round(ds)
	check(Mat.stage(ds) == 1, "draft: the mat grows every 6 challenges")
	ds = JSON.parse_string(JSON.stringify(ds))  # a save and load
	check(DraftShop.leave(ds) and not ds.draft.has("shop") and not ds.draft.has("buyer") and Draft.phase(ds) == "map", "shop: left after a save and load, on to the map")
	check(Draft.on(ds) and Mat.stage(ds) == 1 and Draft.number(int(ds.visits)) == 7 and DraftCaps.cap(ds) == "Coral Reef", "draft: the same after a save and load")
	# The board's reward nodes (the user, 2026-12-12): 2 a leg, paid once as the Quarks pass them.
	var d_kinds := {}
	var d_nodes := DraftPath.new_nodes()
	for d in d_nodes:
		d_kinds[d.k] = d_kinds.get(d.k, 0) + 1
	check(d_nodes.size() == 2 * DraftPath.STATIONS and d_kinds == {"elements": 6, "unknown": d_kinds.unknown, "card": 8 - d_kinds.unknown}, "nodes: 14 in their mix")
	var dn: Dictionary = ds.duplicate(true)
	dn.erase("ended")
	dn.draft = {"phase": "check", "n": 4, "opts": [], "stop": 0, "leg": {"from": 0.0, "to": 1000.0},  # an old save's "up": a card
		"nodes": [{"k": "elements", "suit": "metal", "n": 2}, {"k": "unknown", "n": 1}, {"k": "up"}, {"k": "card"}, {"k": "unknown", "n": 1}, {"k": "unknown", "n": 1}]}
	dn.checkLog = [{"v": Draft.round_of(4), "q": 333.0}]
	dn.elements = {}
	dn.emptyElements = 0
	DraftPath.pay_nodes(dn)
	check(dn.elements.is_empty(), "nodes: not a Quark early")
	dn.checkLog[0].q = 900.0
	DraftPath.pay_nodes(dn)
	DraftPath.pay_nodes(dn)
	check(dn.elements == {"metal": 2.0} and dn.emptyElements == 1 and DraftPath.prize(dn).is_empty() and dn.draft.log.size() == 2, "nodes: a score passing two pays both, once, and logs them")
	dn.draft.stop = 1
	DraftPath.pay_nodes(dn)
	dn = JSON.parse_string(JSON.stringify(dn))  # the app closed before they're taken
	var d_prize := DraftPath.prize(dn)
	check(d_prize.node == 2 and d_prize.cards.size() == 1 and dn.draft.queue.size() == 1, "nodes: a card waits through a save, the next node's after it")
	var d_card: String = d_prize.cards[0]
	check(Data.t("ITEM_TIER")[d_card] == "MATERIAL" and d_prize.shine.is_empty(), "nodes: the board's first half, a plain tier 1 card")
	var d_lv: int = Mat.level(dn, d_card) + 1 if dn.items.has(d_card) else 0
	check(DraftPath.take_prize(dn).is_empty() and dn.items.has(d_card) and Mat.level(dn, d_card) == d_lv, "nodes: shiny only when the deck has it")
	var d_single := DraftPath.prize(dn)
	check(int(d_single.node) == 3 and d_single.cards.size() == 1 and d_single.shine.is_empty() and not DraftPacks.top_cards().has(d_single.cards[0]), "nodes: then the second half's card, plain, never Tier IV")
	dn.ups[d_single.cards[0]] = Draft.GOLD
	if not dn.items.has(d_single.cards[0]):
		dn.items.append(d_single.cards[0])
	check(DraftPath.take_prize(dn).size() == DraftPay.gather_count(dn) and DraftPath.prize(dn).is_empty(), "nodes: gold already, elements instead")
	var d_v4 := {"mode": "draft", "saveVersion": 4, "visits": Draft.round_of(4), "items": [], "elements": {"metal": 1.0}, "checkLog": [{"v": Draft.round_of(3), "q": 500.0}],
		"draft": {"phase": "ready", "n": 4, "opts": [], "stop": 1, "leg": {"from": 0.0, "to": 1000.0}}}
	d_v4 = SaveUpgrade.upgrade(d_v4)
	check(d_v4.draft.nodes.map(func(d): return d.has("got")).count(true) == 3 and d_v4.draft.nodes[2].get("got") and d_v4.elements == {"metal": 1.0}, "save: a run under way gets its nodes, the passed ones unpaid")
	var d_v10 := SaveUpgrade.upgrade({"mode": "draft", "saveVersion": 10, "visits": Draft.round_of(8), "demoStage": 1, "items": ["Water"], "elements": {}, "draft": {"phase": "ready", "n": 8, "opts": [],
		"nodes": [{"k": "pack", "tier": 1}, {"k": "pack", "tier": 2}, {"k": "card"}], "prize": {"node": 0, "cards": ["Glass", "Wire"], "from": {}, "shine": {}}}})
	var d_rules := SaveUpgrade.upgrade({"mode": "draft", "saveVersion": 10, "visits": Draft.round_of(14), "demoStage": 2, "items": ["Water"], "elements": {}, "order": {"id": "ovenTimer", "p": "The Bakery", "round": Draft.round_of(14)},
		"draft": {"phase": "check", "n": 14, "opts": [], "rival": {"station": "The Bakery", "round": Draft.round_of(14), "cards": [], "score": 900.0, "order": {"id": "ovenTimer", "p": "The Bakery", "round": Draft.round_of(14)}}}})
	check(DraftStations.rule(d_rules) == "dayOld" and d_rules.draft.rival.order.id == "dayOld" and d_rules.draft.rival.score == 900, "save: a station chosen keeps its score, with its new rule")
	check(d_v10.draft.nodes == [{"k": "up"}, {"k": "card"}, {"k": "card"}] and d_v10.draft.prize.cards.size() == 2 and int(d_v10.matExpandSeen) == 1, "save: the board's packs are single finds, the open one kept, no late reveal")
	var grows := range(7).map(func(k):
		var gs := {"mode": "draft", "draft": {"n": 5, "stop": k}}
		Draft.set_round(gs)
		return gs.demoStage)
	check(grows == [0, 1, 2, 3, 3, 3, 3], "draft: the mat grows after stations 1, 2, 3 (the user, 2026-12-20)")
	var d_v13 := SaveUpgrade.upgrade({"mode": "draft", "saveVersion": 13, "visits": Draft.round_of(15), "demoStage": 3, "items": ["Water"], "elements": {}, "checkLog": [{"v": Draft.round_of(14), "q": 30000.0}],
		"draft": {"phase": "ready", "n": 15, "stop": 7, "leg": {"from": 60000.0, "to": 90000.0}, "nodes": range(16).map(func(_i): return {"k": "card"}), "queue": [15], "seed": 5, "race": {"rounds": []}}})
	check(d_v13.draft.stop == 6 and d_v13.draft.leg.to == 50000.0 and d_v13.draft.nodes.size() == 14 and d_v13.draft.queue.is_empty() and d_v13.draft.rounds == [] and not DraftRace.on(d_v13), "save: a full game goes on, on the one board; a race without its ghost")
	var d_grown := {"mode": "draft", "visits": Draft.round_of(7), "demoStage": 1, "draft": {"phase": "check"}}
	check(MatExpand.due(d_grown) and not MatExpand.due(d_grown.merged({"matExpandSeen": 1})) and not MatExpand.due({"visits": 7}) and MatExpand.due({"visits": 6, "checkRound": 6}), "expansion: once, in Draft & Craft too; Classic's on its turns")
	var d_three := ["Wire", "Steel", "Brass"]
	var d_v5 := {"mode": "draft", "saveVersion": 7, "visits": Draft.round_of(4), "items": [], "elements": {}, "draft": {"phase": "ready", "n": 4, "opts": [], "nodes": [],
		"rival": {"station": "Deep Mine", "round": Draft.round_of(4), "cards": d_three, "score": 1.0, "order": null}}}
	d_v5 = SaveUpgrade.upgrade(d_v5)
	check(d_v5.draft.rival.score == floorf(DraftStations.rival_score(d_v5, d_three.map(func(n): return Catalog.mat_card(n)), null).total) and d_v5.draft.rival.score > 1, "save: the station faced scores without tier 1 suits")
	var d_stops := SaveUpgrade.upgrade({"mode": "draft", "saveVersion": 7, "visits": Draft.round_of(4), "items": ["Water"], "elements": {}, "checkLog": [{"v": Draft.round_of(3), "q": 1500.0}], "draft": {"phase": "stations", "n": 4, "opts": ["Deep Mine"], "nodes": [], "stop": 0, "tier": 4, "leg": {"from": 0.0, "to": 400.0}, "rivals": {"Deep Mine": {"cards": d_three, "score": 1.0, "order": null}}}})
	check(Draft.phase(d_stops) == "pick" and d_stops.draft.opts.size() == DraftPacks.OFFER[0], "save: a run choosing its station gets its packs first")
	d_stops.draft.phase = "map"
	Draft.advance(d_stops)
	check(Draft.phase(d_stops) == "stations", "save: then its station again")


## Older saves of Draft & Craft load (SaveUpgrade); then the run's last challenge.
func _draft_save_tests() -> void:
	# Saves of the first version (SAVE_VERSION 2): no shops.
	var d_old := {"mode": "draft", "saveVersion": 1, "items": ["Water"], "draft": {"phase": "shop", "n": 4, "opts": [], "shop": {"station": "The Ocean", "cards": ["Coral Reef"]}}}
	var d_up_old := SaveUpgrade.upgrade(d_old.duplicate(true))
	check(d_up_old.draft.phase == "ready" and not d_up_old.draft.has("shop") and not d_up_old.draft.has("caps"), "save: a run in a shop goes on to the next challenge")
	d_old.draft = {"phase": "ready", "n": 4, "opts": [], "caps": ["Robot"]}
	check(SaveUpgrade.upgrade(d_old.duplicate(true)).items == ["Water", "Robot"], "save: a capstone not built yet is owned")
	d_old.draft = {"phase": "cards", "n": 4, "opts": ["Egg"], "shop": {"station": "The Ocean"}}
	check(SaveUpgrade.upgrade(d_old.duplicate(true)).draft.phase == "ready", "save: a shop pack's card choice too")
	d_old.draft = {"phase": "start", "n": 1, "opts": Data.t("STATION_BY_NAME").keys(), "shop": {}}
	var d_st_old := SaveUpgrade.upgrade(d_old.duplicate(true))
	check(d_st_old.draft.phase == "start" and d_st_old.draft.opts.size() == 3 and d_st_old.draft.opts.all(func(n): return Data.t("CAPSTONES").has(n)), "save: choosing a station: capstones now")
	d_old.draft = {"phase": "pick", "n": 5, "opts": [{"kind": "suit", "name": "earth"}], "shop": {}}
	check(SaveUpgrade.upgrade(d_old.duplicate(true)).draft.phase == "pick", "save: a pack choice stays")
	# Saves from before the board (SAVE_VERSION 3): 12 challenges, every 3rd a station's.
	var d_v2 := {"mode": "draft", "saveVersion": 2, "visits": Draft.round_of(6), "demoStage": 1, "items": ["Water"], "checkLog": [{"v": Draft.round_of(5), "q": 900.0}],
		"order": {"id": "suitSet", "p": "metal", "round": Draft.round_of(6)},
		"draft": {"phase": "check", "n": 6, "opts": [], "log": [], "rival": {"station": "The City", "score": 10, "cards": [], "order": null, "round": Draft.round_of(6)}}}
	var d_v3 := SaveUpgrade.upgrade(d_v2.duplicate(true))
	check(d_v3.draft.n == 11 and d_v3.visits == Draft.round_of(11) and DraftStations.rival(d_v3, int(d_v3.visits)) != null and int(d_v3.order.round) == int(d_v3.visits)
		and d_v3.draft.stop == 2 and d_v3.draft.leg.to > 900, "save: an older run goes on at the same point of the longer one, its station's challenge too")
	var d_first := {"mode": "draft", "saveVersion": 2, "visits": Draft.round_of(1), "items": ["Water"], "elements": {}, "checkLog": [{"v": Draft.round_of(1), "q": 400.0}],
		"draft": {"phase": "check", "n": 1, "opts": [], "log": []}}
	d_first = SaveUpgrade.upgrade(d_first)
	Draft.finish(d_first, 2)
	check(d_first.draft.has("leg") and d_first.draft.leg.to > 400, "save: an older run in its first challenge still gets its next stop")
	d_v2.draft.n = 13
	d_v2.visits = Draft.round_of(13)
	check(Draft.grand(SaveUpgrade.upgrade(d_v2.duplicate(true))), "save: at the Grand Exhibition, still there")
	var d_far := {"mode": "draft", "saveVersion": 9, "visits": Draft.round_of(20), "elements": {}, "checkLog": [{"v": Draft.round_of(19), "q": 900.0}],
		"draft": {"phase": "ready", "n": 20, "stop": DraftPath.STATIONS - 1, "leg": {"from": 0.0, "to": 800.0}}}
	check(Draft.grand(SaveUpgrade.upgrade(d_far.duplicate(true))), "save: past the finish already: the Grand Exhibition")
	d_far.draft.leg.to = 1000.0
	check(not Draft.grand(SaveUpgrade.upgrade(d_far)), "save: not there yet: on to it")
	# Saves from before suit elements (SAVE_VERSION 4): added up by suit; other modes' stay.
	var d_els := {"mode": "draft", "saveVersion": 3, "elements": {"Fe": 2.0, "Cu": 1.0, "K": 1.0}, "draft": {"phase": "ready", "n": 3}}
	check(SaveUpgrade.upgrade(d_els.duplicate(true)).elements == {"metal": 3.0, "reactive": 1.0}, "save: a run's elements added up by suit")
	d_els.mode = "classic"
	check(SaveUpgrade.upgrade(d_els.duplicate(true)).elements == d_els.elements, "save: Classic's elements as they were")
	ds.draft.merge({"n": Draft.LAST, "phase": "check", "stop": 6, "rival": {"station": "The City", "score": 10, "cards": [], "round": Draft.round_of(Draft.LAST)}}, true)
	Game.state = ds
	Draft.set_round(ds)
	Draft.finish(ds, 4)
	check(not ds.ended and Draft.phase(ds) == "cards" and ds.draft.from.name == "The City" and Draft.stage(ds) == 3, "draft: the last station beaten: a tier III pack of its own")
	DraftPacks.skip(ds)
	DraftShop.leave(ds)
	Draft.advance(ds)
	check(Draft.phase(ds) == "ready", "draft: then on")


## Draft & Craft: what a pack costs, several bought from one offer, and older saves in the middle of a choice.
func _pack_prices(of: Dictionary) -> void:
	var s: Dictionary = of.duplicate(true)
	s.draft.erase("shop")
	s.draft.erase("buyer")
	var ocean := {"kind": "station", "name": "The Ocean"}
	var metal := {"kind": "suit", "name": "metal"}
	var want := [[{"any": 1}, {"any": 1}, 2], [{"organic": 1}, {"metal": 1}, 2], [{"organic": 1, "earth": 1}, {"metal": 2}, 3]]
	for i in 3:
		s.draft.n = [2, 5, 8][i]
		check(DraftPay.pack_price(s, ocean) == want[i][0] and DraftPay.pack_price(s, metal) == want[i][1] and DraftPay.pack_price(s, DraftGalactic.GALACTIC).size() == 4
			and DraftPacks.OFFER[Draft.stage(s) - 1] == want[i][2], "packs: tier %d's set prices, how many on offer" % (i + 1))
	for st in Data.t("STATION_BY_NAME"):
		check(range(3).all(func(i): return DraftPay.pack_price({"draft": {"n": [2, 5, 8][i]}}, {"kind": "station", "name": st}).values().reduce(func(a, x): return a + x, 0) == [1, 1, 2][i]), "packs: %s's cost 1, 1 and 2" % st)
	# Any colour: the one most is left of beside the button's price; a "?" only with none.
	var any_s := {"mode": "draft", "items": ["Robot"], "draft": {"cap": "Robot"}, "elements": {}, "emptyElements": 1}
	check(DraftPay.payment(any_s, {"any": 1}) == {"use": {}, "unknown": 1, "short": []}, "packs: any colour, a ? pays with none held")
	any_s.elements = DraftPay.cap_price("Robot").merged({"earth": 1.0})
	check(not DraftPay.cap_price("Robot").has("earth") and DraftPay.payment(any_s, {"any": 1}).use == {"earth": 1}, "packs: any colour, never the button's while another is held")
	any_s.merge({"elements": {}, "emptyElements": 0}, true)
	check(DraftPay.lacks(any_s, {"any": 1}) == ["any"], "packs: any colour, nothing held")
	# None that can be paid: a tier I pack among them, as many on offer as before.
	for n in [5, 8]:
		s.draft.n = n
		s.emptyElements = 0
		for held in [{"organic": 1.0}, {}]:
			s.elements = held
			for t in 20:
				var out := DraftPacks.offered(s)
				check(out.size() == DraftPacks.OFFER[Draft.stage(s) - 1] and (held.is_empty() or out.any(func(p): return DraftPay.can_open(s, p))), "packs: one can always be paid for (%s)" % [out])
	s.elements = {"organic": 1.0}
	s.draft.shop = {"station": "", "packs": [ocean.merged({"tier": 1})], "badges": [], "sold": false}
	DraftShop.back(s)
	check(DraftPacks.choose_pack(s, "The Ocean") and s.elements.is_empty() and s.draft.opts.all(func(c): return DraftPacks.open_at(c, 1)), "packs: a late tier I pack holds tier I's cards")
	DraftPacks.skip(s)
	# Two packs: one bought, its card free, the other still there; none left to pay for: on.
	s.draft.n = 2
	s.draft.merge({"phase": "pick", "opts": [], "shine": {}, "badges": []}, true)
	s.emptyElements = 0
	s.elements = {}
	s.draft.shop = {"station": "", "packs": [metal, ocean], "badges": [], "sold": false}
	DraftShop.back(s)
	check(Draft.phase(s) == "pick" and s.draft.opts.size() == 2 and not DraftPacks.choose_pack(s, "metal"), "packs: none to pay for, still shown, none opens")
	s.elements = {"metal": 1.0, "organic": 1.0}
	var one: Dictionary = s.duplicate(true)
	one.elements = {"metal": 1.0}
	check(DraftPacks.choose_pack(one, "metal") and one.elements.is_empty() and Draft.phase(one) == "cards", "packs: paid for, then opened")
	# A tier I pack paid with the element chosen, a "?" too; one not held or too many: not opened.
	for pick in [["metal", {"organic": 1.0}, 1], ["?", {"metal": 1.0, "organic": 1.0}, 0]]:
		var own: Dictionary = s.duplicate(true)
		own.emptyElements = 1
		check(not DraftPacks.choose_pack(own, "The Ocean", {"metal": 2, "organic": 1}) and not DraftPacks.choose_pack(own, "The Ocean", {"earth": 1, "reactive": 1}), "packs: 1 element, no more")
		check(DraftPacks.choose_pack(own, "The Ocean", {pick[0]: 1}) and own.elements == pick[1] and int(own.emptyElements) == pick[2], "packs: paid with the %s chosen (%s)" % [pick[0], own.elements])
	DraftPacks.skip(one)
	check(Draft.phase(one) in ["map", "ready"] and not one.draft.has("shop"), "packs: the rest can't be paid for: on")
	DraftPacks.choose_pack(s, "metal")
	DraftPacks.choose_card(s, s.draft.opts.filter(func(n): return Draft.can_take(s, n))[0])
	check(Draft.phase(s) == "pick" and s.draft.opts.map(func(p): return p.name) == ["The Ocean"] and s.elements == {"organic": 1.0}, "packs: a second one can be bought")
	check(DraftShop.leave(s) and not DraftShop.leave(s) and s.draft.log[-1].k == "leave" and s.draft.log[-1].of == ["The Ocean"], "packs: or left, logged")
	# A Station Shop: a badge a Comet brought isn't sold too.
	DraftShop.stock(s, "The Ocean")
	var had: String = s.draft.shop.badges[0]
	Badges.add(s, had)
	DraftShop.back(s)
	check(Draft.phase(s) == "shop" and s.draft.shop.badges.size() == 2 and not s.draft.shop.badges.has(had), "shop: a badge held by now isn't on offer")
	# Its parts shelf.
	var sh: Dictionary = s.duplicate(true)
	sh.elements = {"metal": 1.0}
	sh.emptyElements = 0
	sh.draft.n = Draft.LATE  # the challenge before the late stage was the last played
	DraftShop.stock(sh, "The Bakery")
	check(sh.draft.shop.shelf.size() == DraftShop.SHELF and sh.draft.shop.shelf.all(func(n): return Data.t("ITEM_TIER")[n] == "MATERIAL" and Catalog.mat_card(n).stations.has("The Bakery")), "shelf: 3 tier 1 items of the station")
	DraftShop.back(sh)
	var part: String = sh.draft.shop.shelf[1]
	var lv := Mat.level(sh, part) + 1 if sh.items.has(part) else 0
	check(not DraftShop.buy_part(sh, part, {"earth": 1}) and not DraftShop.buy_part(sh, "") and DraftShop.buy_part(sh, part) and sh.elements.is_empty() and sh.items.has(part) and Mat.level(sh, part) == lv and sh.draft.shop.shelf[1] == "", "shelf: any 1 element buys one, its place left empty")
	check(not DraftShop.buy_part(sh, part) and not DraftShop.buy_part(sh, sh.draft.shop.shelf[0]), "shelf: once each, and never unpaid")
	sh.draft.n = Draft.LATE + 1
	DraftShop.stock(sh, "The Bakery")
	var two: Array = sh.draft.shop.shelf.filter(func(n): return Data.t("ITEM_TIER")[n] == "COMPONENT")
	check(two.size() == DraftShop.SHELF and sh.draft.shop.get("fresh") and not DraftPay.part_price(two[0]).has(DraftPay.ANY), "shelf: tier 2 too from the late stage, for their own elements")
	DraftShop.back(sh)
	sh.elements = {}
	for su in DraftPay.part_price(two[0]):
		sh.elements[su] = float(DraftPay.part_price(two[0])[su])
	sh.items.erase(two[0])
	sh.items.append(two[0])
	Util.get_or(sh, "ups", {}).erase(two[0])
	check(DraftShop.buy_part(sh, two[0]) and Mat.level(sh, two[0]) == 1 and sh.elements.is_empty(), "shelf: one owned turns silver")
	# Crafting: the parts in the deck and the elements on its card.
	var cr: Dictionary = sh.duplicate(true)
	cr.items = ["Coral Reef", "Furnace", "Wire"]
	cr.ups = {}
	cr.elements = {"earth": 5.0}
	cr.emptyElements = 0
	DraftShop.back(cr)
	check(DraftShop.craftable(cr).is_empty() and not DraftShop.open_craft(cr), "craft: closed without all the parts of an item")
	cr.items.append("Clock")
	check(DraftShop.open_craft(cr) and Draft.phase(cr) == "craft" and not DraftShop.craft(cr, "Battery") and DraftShop.craft(cr, "Diamond"), "craft: only what every part is there for, any tier")
	check(cr.items == ["Coral Reef", "Furnace", "Wire", "Clock", "Diamond"] and cr.elements == {"earth": 3.0} and cr.draft.log[-1].k == "craft", "craft: its card's 2 elements paid, the parts kept")
	check(Draft.phase(cr) == "shop" and DraftShop.craftable(cr).is_empty() and not DraftShop.open_craft(cr) and DraftShop.open_upgrade(cr) and Draft.phase(cr) == "upgrade", "craft: made, it's no longer there but under Upgrade")
	check(DraftShop.craft(cr, "Diamond") and Mat.level(cr, "Diamond") == 1 and cr.items.count("Diamond") == 1 and not DraftShop.craft(cr, "Diamond") and cr.elements == {"earth": 1.0}, "upgrade: silver; short of elements, nothing")
	cr.emptyElements = 1
	check(DraftShop.craft(cr, "Diamond") and Mat.level(cr, "Diamond") == 2 and cr.emptyElements == 0 and Draft.phase(cr) == "shop", "upgrade: a ? pays for one missing; gold, nothing more to upgrade: the shop")
	cr.items = ["Coral Reef", "Sand", "Furnace", "Limestone", "Water"]
	check(DraftShop.craftable(cr).all(func(n): return Data.t("ITEM_TIER")[n] != "CAPSTONE"), "craft: never a capstone")
	var tn: Dictionary = cr.duplicate(true)
	tn.items = ["Coral Reef", "Furnace", "Clock", "Water", "Sand", "Wire", "Glass", "Plastic"]
	tn.ups = {}
	tn.draft.phase = "craft"
	tn.draft.shop = {"station": "The City", "packs": [], "badges": [], "sold": false}
	check(DraftShop.turn(tn, "sell") and Draft.phase(tn) == "sell" and DraftShop.turn(tn, "craft") and Draft.phase(tn) == "craft" and not DraftShop.turn(tn, "craft"), "craft: to selling and back")
	tn.items.append("Diamond")
	var can_up := not DraftShop.craftable(tn, true).is_empty()
	check(can_up and DraftShop.craftable(tn).all(func(n): return not tn.items.has(n)) and DraftShop.craftable(tn, true).all(func(n): return tn.items.has(n)), "craft: only new items; upgrade: only owned ones")
	check(DraftShop.turn(tn, "upgrade") and Draft.phase(tn) == "upgrade" and DraftShop.turn(tn, "craft"), "upgrade: its own tab")
	tn.draft.shop.sold = true
	check(not DraftShop.turn(tn, "sell") and Draft.phase(tn) == "craft", "craft: no selling twice")
	cr.elements = {"metal": 1.0, "organic": 1.0}
	if DraftShop.open_craft(cr):
		var made: String = DraftShop.craftable(cr).filter(func(n): return Mat.is_tier1(Catalog.mat_card(n)))[0]
		check(DraftShop.craft(cr, made, {"metal": 1}) and cr.elements == {"organic": 1.0}, "craft: a tier 1 item for any 1 element, the one chosen")
	else:
		check(false, "craft: a tier 1 item from its parts")
	DraftShop.stock(sh, "The Bakery")
	check(not sh.draft.shop.has("fresh"), "shelf: New stock! once a run")
	sh.draft.shop.erase("shelf")  # a save from before the shelf
	DraftShop.back(sh)
	check(sh.draft.shop.shelf.is_empty() and DraftShop.leave(sh), "shelf: an older save's shop has none")
	# Saves from the choices one after another (version 15).
	var old := func(more: Dictionary) -> Dictionary:
		var o: Dictionary = of.duplicate(true)
		o.saveVersion = 15
		o.draft.erase("shop")
		o.draft.merge({"n": 5, "rival": {"station": "The Ocean", "score": 10, "cards": ["Water", "Sand", "Salmon"], "round": 0}, "badges": []}, true)
		o.draft.merge(more, true)
		return SaveUpgrade.upgrade(JSON.parse_string(JSON.stringify(o)))
	var at_badges: Dictionary = old.call({"phase": "badges", "buyer": "The Ocean", "opts": ["high_tide"]})
	check(Draft.phase(at_badges) == "cards" and at_badges.draft.shop.badges == ["high_tide"], "save: a badge choice open: its card, then the badges in the shop")
	var at_cards: Dictionary = old.call({"phase": "cards", "buyer": "The Ocean", "opts": ["Water"], "from": ocean})
	DraftPacks.skip(at_cards)
	check(Draft.phase(at_cards) == "shop" and at_cards.draft.shop.badges.is_empty(), "save: a station's cards open: then the shop, its badge chosen already")
	check(Draft.phase(old.call({"phase": "sell", "buyer": "The Ocean", "opts": []})) == "shop", "save: selling: in the shop")
	var at_pick: Dictionary = old.call({"phase": "pick", "opts": [metal, ocean]})
	check(Draft.phase(at_pick) == "pick" and at_pick.draft.shop.packs.size() == 2 and DraftShop.leave(at_pick), "save: packs on offer: still there")
	var at_twin: Dictionary = old.call({"phase": "badges", "buyer": "The Ocean", "opts": ["bedrock"], "badges": ["bedrock", "carbon_copy"], "twin": "carbon", "then": "display", "freeBadge": true})
	check(DraftStations.choose_badge(at_twin, "bedrock") and Draft.phase(at_twin) == "cards" and at_twin.draft.carbon == "bedrock", "save: Carbon Copy's pick open: then the station's card")


## Draft & Craft: selling cards to a beaten station.
func _selling_tests() -> void:
	# Selling to a beaten station (MECHANICS.md "F4", step 4).
	var d_sell := {"mode": "draft", "visits": Draft.round_of(4), "elements": {}, "items": ["Robot", "Water", "Sand", "Wire", "Steel", "Glass", "Clay", "Brass"],
		"ups": {"Water": 1}, "cardBonus": {"Water": 2, "Sand": 2}, "draft": {"phase": "cards", "n": 4, "opts": [], "stop": 1, "leg": {"from": 0.0, "to": 1000.0}}}
	var d_one: String = DraftPacks.pool(d_sell, ["COMPONENT"]).filter(func(n): return Catalog.mat_card(n).pips.size() == 1)[0]
	d_sell.items.append(d_one)
	d_sell.ups[d_one] = 2
	var d_suit: String = Catalog.mat_card(d_one).pips[0]
	DraftShop.stock(d_sell, "The Ocean")
	DraftPacks.after_cards(d_sell)
	check(Draft.phase(d_sell) == "shop" and DraftShop.open_sale(d_sell) and DraftPay.sell(d_sell, []).is_empty() and DraftShop.open_sale(d_sell) and Draft.phase(d_sell) == "sell", "sell: from the shop; nothing sold, it can be opened again")
	var d_v6 := SaveUpgrade.upgrade({"mode": "draft", "saveVersion": 6, "visits": Draft.round_of(4), "items": ["Fruit Cake"], "elements": {},
		"draft": {"phase": "badges", "n": 4, "opts": ["prize_crop"], "from": {"kind": "gift"}, "scout": true}})
	check(Draft.phase(d_v6) == "ready" and d_v6.draft.opts.is_empty() and not d_v6.draft.has("scout"), "save: a capstone's one-time bonus still to take: on without it")
	d_sell = JSON.parse_string(JSON.stringify(d_sell))
	d_sell.draft.buyer = ""
	check(DraftPay.most_sold(d_sell) == 2 and DraftPay.sale(d_sell, ["Water", "Sand", d_one]) == {d_suit: 3}, "sell: its own suit, gold 3; tier 1 nothing away from its station")
	d_sell.draft.buyer = Catalog.mat_card("Water").stations[0]
	check(DraftPay.sale(d_sell, ["Water"]) == {"any": 2} and DraftPacks.pool(d_sell, DraftPacks.PLAIN, "", true).all(func(n): return not DraftPay._sale_suits(d_sell, n).is_empty()), "sell: a silver tier 1 card 2 of its station's elements; every card has a suit")
	d_sell.ups.Water = 2
	check(DraftPay.sale(d_sell, ["Water"]) == {"any": 3}, "sell: a gold one 3")
	d_sell.draft.buyer = Catalog.mat_card(d_one).stations[0]
	check(DraftPay.sale(d_sell, [d_one]) == {d_suit: 6}, "sell: other cards double to their own station")
	d_sell.draft.buyer = "Nowhere"
	var d_kept: Array = d_sell.items.duplicate()
	for bad in [["Robot"], ["Sand", "Sand"], ["Nope"], ["Water", "Sand", "Wire"]]:
		DraftPay.sell(d_sell, bad)
	check(d_sell.items == d_kept and d_sell.elements.is_empty() and Draft.phase(d_sell) == "sell", "sell: no capstones, nothing twice, 6 cards stay")
	check(DraftPay.sale_fits(["Water", "Sand", "Water", "Sand"]) and DraftPay.sale_fits(["Engine", "Water", "Sand"]) and not DraftPay.sale_fits(["Engine", "Clock", "Water"]), "sell: a display of 4: tier 1 one square, the rest two")
	var d_got := DraftPay.sell(d_sell, ["Water", d_one])
	check(d_got.size() == 3 and d_got.all(func(g): return g.sym == d_suit) and d_sell.elements.values().reduce(func(a, b): return a + b, 0.0) == 3
		and d_sell.items.size() == 7 and d_sell.ups.is_empty() and d_sell.cardBonus == {"Sand": 2.0} and Draft.phase(d_sell) == "shop" and not DraftShop.open_sale(d_sell)
		and d_sell.draft.log[-1].k == "sell", "sell: paid, the cards and what was on them gone, logged; once a shop")
	d_sell.draft.shop.sold = false
	d_sell.items.resize(7)
	check(not DraftShop.can_sell(d_sell), "sell: nothing over 6 cards, no selling")
	ds.draft.grand = true
	Game.start_draft_check()
	var d_few: Dictionary = ds.duplicate(true)
	var d_earth := {"kind": "suit", "name": "earth"}
	d_few.items.append_array(DraftPacks.pack_pool(d_few, d_earth, 1))
	d_few.ups = {}
	for n in d_few.items:
		d_few.ups[n] = 2
	var d_filled := DraftPacks.draw_cards(d_few, d_earth, 1, 3)
	check(d_filled.size() == 3 and d_filled.any(func(n): return not d_few.items.has(n)), "draft: a pack always has a card to add, even with its tier all gold")
	check(Orders.current(ds).id == "grand" and Orders.medals() == Data.t("DRAFT_TIERS")[-1], "draft: then the Grand Exhibition, its own medals")
	ds.mat = []
	Game.finish_draft_check()
	check(ds.ended and ds.draft.won and Draft.beaten(ds) == int(ds.draft.n) and DraftPath.board_at(ds) == DraftPath.STATIONS, "draft: the run is won, medal or not")
	check(ds.draft.log[-1].k == "check" and ds.draft.log[-1].n == ds.draft.n and ds.draft.log[-1].m == [], "draft: a challenge's display and score go in the log")
	ds.merge({"ended": false, "ecoStreak": 1, "mat": []}, true)
	ds.draft.erase("grand")
	ds.items.append("Ecosystem")
	ds.capsOn = ["Ecosystem"]
	ds.draft.merge({"n": 4, "phase": "check"}, true)
	Game.finish_draft_check()
	check(ds.ecoStreak == 2 and ds.lastCheckedMat == [], "draft: Ecosystem grows with each challenge it's activated in")
	ds.merge({"ended": false, "capsOn": []}, true)
	ds.draft.merge({"n": 4, "phase": "check"}, true)
	Game.finish_draft_check()
	check(ds.ecoStreak == 2, "draft: and keeps it through one without it")
	ds.ended = false
	ds.draft.n = 4
	var miss_q := Draft.quarks(ds)
	Draft.finish(ds, 0)
	check(not ds.ended and int(ds.draft.n) == 5 and Draft.phase(ds) == "map" and DraftPay.gathering(ds).is_empty() and ds.draft.opts.is_empty() and Draft.quarks(ds) == miss_q,
		"draft: a miss goes on to the board with no rewards")
	ds.draft.merge({"n": 40, "phase": "check"}, true)
	Draft.finish(ds, 3)
	check(not ds.ended, "draft: no turn cap: only the finish ends a run (the user, 2026-12-20)")


## Back to the Classic run: Grand Voyage, reading a card, draws, capstones, challenges, the Market.
func _classic_mat_tests() -> void:
	var keep_hist := Progress.history
	Progress.prefs.erase("modesOpen")
	Game.state = Game.fresh_state()
	Progress.history = [{"mode": "hard", "checks": [{"v": 3}, {"v": 6}]}, {"checks": [{"v": 3}]}]
	Game.state.checkLog = [{"v": 3}]
	var no := Progress.modes_open()
	Game.state.checkLog = [{"v": 3}, {"v": 6}]
	Game.state.mode = "zen"
	no = no or Progress.modes_open()
	Game.state.mode = "classic"
	check(not no and Progress.modes_open() and Progress.prefs.modesNews, "the modes open at a Classic game's second challenge, and that's news")
	Progress.prefs.erase("modesOpen")
	Game.state = Game.fresh_state()
	Progress.history = [{"checks": [{"v": 3}, {"v": 6}]}]  # an older entry: no mode
	check(Progress.modes_open(), "or with one in History")
	Progress.modes_seen()
	check(not Progress.prefs.modesNews and Progress.modes_open(), "said once, open for good")
	Game.state = Game.fresh_state()  # a challenge saved on the way to a station
	Game.state.merge({"visits": 3, "lastStation": "Deep Mine", "checkFor": "The City", "hand": {}}, true)
	Game.ctx = Game.fresh_ctx()
	Game.resume()
	check(Game.ctx.travelPromptFor == "The City" and Game.ctx.selectedMapStation == "The City", "a saved challenge is still on after a relaunch")
	Game.state.erase("hand")
	Game.ctx = Game.fresh_ctx()
	Game.resume()
	check(Game.ctx.travelPromptFor == null and Game.ctx.selectedMapStation == "The City", "one not dealt yet starts from its curtain")
	Game.ctx = Game.fresh_ctx()
	Progress.history = keep_hist
	Game.state = keep_state
	var s: Dictionary = Game.state  # the Classic run the hand tests played
	Game.ctx.erase("broken")
	var gv := Game.fresh_state()
	gv.visits = 20
	gv.items = ["Cruise Ship", "Coral Reef", "Robot"]
	gv.mat = ["Cruise Ship"]
	var sv: Dictionary = Mat.score(Mat.on_mat(gv), gv, {})
	var sig: Array = sv.sigs.filter(func(x): return x.name == "Cruise Ship")
	gv.mat = []  # the same capstones (always on), no Cruise Ship
	var none: Dictionary = Mat.score(Mat.on_mat(gv), gv, {})
	var cb := func(sc): return sc.combos.suit.reduce(func(t, x): return t + x.bonus, 0) + sc.combos.station.reduce(func(t, x): return t + x.bonus, 0) + sc.combos.component.reduce(func(t, x): return t + x.bonus, 0)
	check(sv.mult - none.mult - (cb.call(sv) - cb.call(none)) == 2 and sig.size() == 1 and sig[0].label == "+2", "Grand Voyage (%s vs %s)" % [sv.mult, none.mult] + ": Grand Voyage: +1 multiplier per capstone crafted, its own chip")
	var whole = null
	for n in Data.t("CORE_ITEM_NAMES"):
		var mc = Catalog.mat_card(n)
		if mc != null and not Mat.is_capstone(mc) and Mat.direct_items(mc).size() in [1, 2, 3] and Mat.direct_items(mc).all(func(x): return Catalog.mat_card(x) != null) and not ["Metropolis", "Maglev Train"].has(n):
			whole = [n] + Mat.direct_items(mc)
			break
	s.mat = whole.duplicate()
	s.matPlays = whole.map(func(n): return [n])
	var b1: float = Mat.score(Mat.on_mat(s), s, {}).base
	s.matPlays = [whole.duplicate()]
	var t1: Dictionary = Mat.score(Mat.on_mat(s), s, {})
	check(t1.together.complete.has(whole[0]) and is_equal_approx(t1.base - b1, Catalog.mat_card(whole[0]).points), "together: an item played with its whole recipe scores x3, not x2")
	check(Mat.together(Mat.on_mat({"mat": [whole[0]]}), s).combo == 0 and Mat.together(Mat.on_mat({"mat": [whole[0]]}), s).complete.is_empty(), "together: a play only counts on a mat that has all of it")

	# A recipe pays its item's points with or without the item (the user, 2026-12-27).
	var rs := {"items": [], "visits": 3, "mat": ["Glass", "Wire", "Battery"]}
	var rsc: Dictionary = Mat.score(Mat.on_mat(rs), rs, {})
	var rn: Array = rsc.recipes.map(func(r): return r.name)
	check(rn.has("Light Bulb") and rn.has("Clock") and rsc.colBonus == rsc.recipes.reduce(func(a, r): return a + Catalog.mat_card(r.name).points, 0.0), "recipes: complete without the item, its points (%s)" % [rn])
	rs.mat = ["Glass", "Wire", "Battery", "Light Bulb"]
	var rsd: Dictionary = Mat.score(Mat.on_mat(rs), rs, {})
	check(not rsd.recipes.any(func(r): return r.name == "Light Bulb") and rsd.completeNames == ["Light Bulb"] and rsd.base == rsc.base + 2 * Catalog.mat_card("Light Bulb").points, "recipes: with the item there too, its points x2 as ever, not x3")
	rs.mat = ["Furnace"]
	check(Mat.score(Mat.on_mat(rs), rs, {}).recipes.is_empty(), "recipes: one card alone completes none")
	rs.mat = ["Glass", "Wire"]
	check(not Mat.recipes(Mat.on_mat(rs), rs).any(func(r): return r.name == "Light Bulb"), "recipes: a part missing, nothing")
	for n in Data.t("UNLOCKED_BY"):
		var need: Array = Mat.direct_items(Catalog.mat_card(n)) if Catalog.mat_card(n) != null else []
		rs.mat = need
		check(not Mat.recipes(Mat.on_mat(rs), rs).any(func(r): return r.name == n), "recipes: %s is still locked: nothing said of it" % n)
	check(Mat.recipes_in(Mat.on_mat({"mat": ["Glass", "Wire", "Battery"]}), rsc).size() == rsc.recipes.size(), "recipes: all of them in the window's list")

	# One place reads a card (Mat.card): bonus, marks, gained icons, upgrades (Draft & Craft, 2026-12-04).
	var egg: Dictionary = Catalog.mat_card("Egg")
	var mcs := {"items": ["Egg"], "ups": {"Egg": 1}, "cardBonus": {"Egg": 2}, "gains": {"Egg": ["metal"]}}
	check(Mat.card({}, "Egg") == egg and Mat.card(mcs, "Egg").points == (egg.points + 2) * 2 and Mat.card(mcs, "Egg").pips.size() == egg.pips.size() and Mat.card(mcs, "Egg").pips.all(func(p): return p == "metal")
		and Mat.card(mcs, "Egg", 0).points == egg.points + 2, "card: a bonus, a silver upgrade, its icons converted, at another level")
	mcs.marks = {"Egg": "meteorite"}
	check(Mat.card(mcs, "Egg").pips.is_empty() and Mat.card(mcs, "Egg").points == (egg.points + 2 + Mat.METEORITE) * 2, "card: Meteorite, more points, no icons")
	mcs.marks = {"Egg": "prism"}
	check(Mat.card(mcs, "Egg").pips.size() == 4, "card: Prism, every colour")
	var mhd := {"deck": ["Egg"], "hand": [], "discards": [], "fresh": [], "tosses": 0}
	mcs.marks = {}
	check(Hand.suit_cards(mhd, Data.t("SUIT_CORE_ELEMENTS").metal[0], mcs) == ["Egg"] and Hand.suit_cards(mhd, Data.t("SUIT_CORE_ELEMENTS").metal[0]).is_empty(), "card: a gained icon draws it")

	# Draws paid from stock.
	var hd: Dictionary = {"deck": big.slice(4, 12), "hand": [], "discards": [], "fresh": [], "tosses": 1}
	var twant: String = hd.deck[3]
	var tsuit: String = Catalog.mat_card(twant).pips[0]
	var tsym: String = Data.t("SUIT_CORE_ELEMENTS")[tsuit][0]
	var tfirst: String = hd.deck.filter(func(n): return Catalog.mat_card(n).pips.has(tsuit))[0]
	s.elements = {tsym: 1}
	check(Hand.suit_draw(hd, s, tsym) == "" and hd.hand == [tfirst] and not s.elements.has(tsym), "hand: 1 element draws the deck's first card with its suit")
	check(Hand.suit_draw(hd, s, tsym) != "" and hd.hand.size() == 1, "hand: none left to spend")
	s.elements[tsym] = 1
	var tcards: Array = Hand.suit_cards(hd, tsym)
	if not tcards.is_empty():
		check(Hand.suit_draw(hd, s, tsym, "Nothing") != "" and s.elements[tsym] == 1, "hand: a card not in the deck spends nothing")
		check(Hand.suit_draw(hd, s, tsym, tcards[-1]) == "" and hd.hand.has(tcards[-1]) and not s.elements.has(tsym), "hand: an element draws the card picked")
	s.emptyElements = 1
	s.elements = {tsym: 2}
	var same_suit: int = hd.deck.filter(func(n): return Catalog.mat_card(n).pips.has(tsuit) or Mat.is_tier1(Catalog.mat_card(n))).size()
	check(Hand.draws_left(hd, s) == mini(1 + mini(2, same_suit), mini(Hand.most() - hd.hand.size(), hd.deck.size())), "hand: the draws left: elements against cards of their suit or tier 1, plus Unknown Elements")
	# Each card counts once (review 4): Planet has every suit, but 3 elements of 3 suits draw it once.
	var suits3: Array = Data.t("ELEMENT_SUIT_LABEL").keys().slice(0, 3)
	var pl := {"deck": ["Planet"], "hand": [], "discards": [], "fresh": [], "tosses": 0}
	var ps := {"elements": {}, "emptyElements": 0}
	for su in suits3:
		ps.elements[Data.t("SUIT_CORE_ELEMENTS")[su][0]] = 1
	check(Hand.draws_left(pl, ps) == 1, "hand: a card of several suits is one draw (%d)" % Hand.draws_left(pl, ps))
	var org: String = Data.t("SUIT_CORE_ELEMENTS")["organic"][0]
	var two_org: Array = Data.t("ENTRIES").filter(func(e): return e.tier != "MATERIAL" and Catalog.mat_card(e.name) != null and Catalog.mat_card(e.name).pips == ["organic"]).slice(0, 2).map(func(e): return e.name)
	var od := {"deck": two_org, "hand": [], "discards": [], "fresh": [], "tosses": 0}
	check(Hand.draws_left(od, {"elements": {org: 1, Data.t("SUIT_CORE_ELEMENTS")["metal"][0]: 1}}) == 1, "hand: an element of a suit no card has draws nothing")
	s.elements = {}
	twant = hd.deck[-1]
	check(Hand.pick_draw(hd, s, twant) == "" and hd.hand.has(twant) and not hd.deck.has(twant) and s.emptyElements == 0, "hand: an Unknown Element draws any card")
	check(Hand.pick_draw(hd, s, hd.deck[0]) != "", "hand: no token, no pick")

	# Capstones: never dealt, always counted (the user, 2026-11-26).
	s.items = big.slice(0, 12) + [capst]
	s.mat = []
	Rng.feed([])
	check(not (Hand.deal(s).hand + Hand.deal(s).deck).has(capst), "hand: capstones are never in the deck")
	s.mat = [big[0]]
	s.capsOn = [capst]
	check(Mat.score(Mat.on_mat(s), s, {}).base > Mat.score(Mat.on_mat({"mat": [big[0]]}), s, {}).base, "a capstone's points count without playing it")
	# No limit on cards per play or discard.
	s.visits = 20  # the whole mat
	s.mat = []
	s.matPlays = []
	hd = {"deck": [], "hand": big.slice(0, 7), "discards": [], "fresh": [], "tosses": 1}
	check(Hand.play(hd, s, big.slice(0, 6)) == "" and s.mat.size() == 6, "hand: any number of cards in one play")
	hd = {"deck": big.slice(10, 12), "hand": big.slice(0, 7), "discards": [], "fresh": [], "tosses": 1}
	check(Hand.discard(hd, big.slice(0, 7)) == "" and hd.discards.size() == 7, "hand: any number of cards in one discard")
	# Challenges: restrictions ignore capstones, requests count them; the new requests.
	var capc = Catalog.mat_card(capst)
	var su0: String = capc.pips[0] if not capc.pips.is_empty() else "metal"
	check(Orders.ok("drought", [capc], su0, s), "a restriction ignores an always-on capstone")
	var suits: Array = Data.t("ELEMENT_SUIT_LABEL").keys()
	var four := []
	for su in suits:
		for n in Data.t("CORE_ITEM_NAMES"):
			var mc = Catalog.mat_card(n)
			if mc != null and not Mat.is_capstone(mc) and mc.pips.has(su) and not four.has(mc):
				four.append(mc)
				break
	check(Orders.ok("rainbow", four, null, s) and not Orders.ok("rainbow", four.slice(0, 3).filter(func(c): return c.pips.size() == 1), null, s), "Rainbow: all 4 suits")
	var by_st := {}
	for n in Data.t("CORE_ITEM_NAMES"):
		var mc = Catalog.mat_card(n)
		if mc != null and not Mat.is_capstone(mc) and mc.stations.size() == 1 and not by_st.has(mc.station):
			by_st[mc.station] = mc
	var tour: Array = by_st.values()
	check(Orders.ok("grandTour", tour.slice(0, 5), null, s) and not Orders.ok("grandTour", tour.slice(0, 4), null, s), "Grand Tour: cards from 5 stations")
	s.visits = 15
	check(Orders.draw(s, 15, null) == null or Orders.KINDS[Orders.draw(s, 15, null).id][0] == "request", "round 15: a request")
	check(Orders.draw(s, 18, null) == null or Orders.KINDS[Orders.draw(s, 18, null).id][1] == "easy", "round 18: an easy restriction")
	check(Orders.draw(s, 21, null) == null or Orders.KINDS[Orders.draw(s, 21, null).id][1] == "hard", "round 21: a hard restriction")
	# The Market: each square made pays a "?", a row nothing more.
	var ms := fresh()
	Market.ensure_card(ms)
	ms.items = ms.bingoCard.slice(0, 3)
	Market.check_lines(ms)  # an older save: what's owned was paid already, but the last craft
	check(ms.pendingBingoClears == [2] and ms.marketSquaresPaid.size() == 3, "Market: an old save pays only the square just made")
	ms = JSON.parse_string(JSON.stringify(ms))  # saved and loaded
	Market.check_lines(ms)
	check(ms.pendingBingoClears.size() == 1, "Market: a loaded save pays no square twice")
	ms.items.append(ms.bingoCard[3])
	Market.check_lines(ms)
	check(ms.pendingBingoClears.map(func(x): return int(x)) == [2, 3] and ms.bingoLinesCompleted.has(0), "Market: a square pays; its finished row pays nothing more")

	s.visits = 20
	s.mat = [big[5]]
	s.matPlays = []
	var gb: float = Mat.score(Mat.on_mat(s), s, {}).total
	check(Hand.gain(s, {}, [big[0]], gb) == Hand.gain(s, {}, [big[0]]), "hand: a preview with the mat's score passed in gives the same change")


## The safe area (main.gd).
## Classic's capstones: one in use, its passive always on, its button paid with elements once a challenge.
func _classic_caps_tests() -> void:
	var plain: Array = Data.t("ITEM_TIER").keys().filter(func(n): return Catalog.mat_card(n) != null and not Mat.is_capstone(Catalog.mat_card(n)))
	var with := func(su: String) -> Array: return plain.filter(func(n): return Catalog.mat_card(n).pips.has(su))
	var ready := func(cap: String, mat := []) -> Dictionary:  # a challenge under way, every element held
		var s := Game.fresh_state()
		s.mode = "classic"
		s.visits = 9
		s.items = [cap] + mat
		s.capRun = {"cap": cap}
		for sym in Data.t("ELEMENT_SUIT"):
			s.elements[sym] = 3
		s.hand = {"hand": [], "deck": [], "discards": [], "fresh": [], "tosses": 1}
		s.mat = mat.duplicate()
		s.matPlays = [mat.duplicate()]
		Game.state = s
		return s
	for mode in ["classic", "hard", "zen"]:
		check(DraftCaps.works({"mode": mode}), "%s plays with the abilities" % mode)
	check(not DraftCaps.works({"mode": "mission"}) and not DraftCaps.works({}), "a mission and a bare state don't")

	# One in use: the first made at once, another picked before the first card only.
	var s := Game.fresh_state()
	s.mode = "classic"
	Game.state = s
	Game.ctx = Game.fresh_ctx()
	for n in ["Robot", "Ecosystem"]:
		var need := Catalog.needs_of(Catalog.entry(n).reqs)
		s.items += need.items.map(func(it): return it.name).filter(func(x): return not s.items.has(x))
		for sym in need.els:
			s.elements[sym] = need.els[sym]
		check(Game.craft_raw(n), "%s made" % n)
	check(DraftCaps.cap(s) == "Robot" and Mat.caps_on(s).is_empty(), "the first capstone made is in use, its button off")
	check(Game.toggle_capstone("Ecosystem") == "" and DraftCaps.cap(s) == "Ecosystem", "another picked instead")
	s.hand = {"hand": [], "deck": [], "discards": [], "fresh": [], "tosses": 4}
	Game.ctx.challengeTest = 12
	check(Game.toggle_capstone("Robot") == "" and s.hand.tosses == 3 and Game.toggle_capstone("Ecosystem") == "" and s.hand.tosses == 4, "Ecosystem's discard comes and goes with it")
	s.mat = [plain[0]]
	check(Game.toggle_capstone("Robot") != "" and DraftCaps.cap(s) == "Ecosystem", "not once a card is played")

	s = Game.fresh_state()
	s.mode = "zen"
	s.items = ["Robot", "Homestead"]
	Game.state = s
	Game.ctx = Game.fresh_ctx()
	check(Game.toggle_capstone("Homestead") == "" and Mat.caps_on(s) == ["Homestead"], "Zen has no challenges: the one picked is always on")

	# The button: its colours in elements, once, never "?".
	s = ready.call("Robot", with.call("reactive").slice(0, 4))
	var before: float = Mat.score(Mat.on_mat(s), s, {}).total
	var held: int = s.elements.values().reduce(func(a, n): return a + n, 0)
	check(DraftPay.suggest(s, DraftPay.cap_price("Robot")).size() == 3 and DraftPay.activate(s, "Robot"), "Robot's button pressed")
	check(s.elements.values().reduce(func(a, n): return a + n, 0) == held - 3 and Mat.caps_on(s) == ["Robot"], "3 elements paid, it's on")
	check(DraftCaps.mult(s, Mat.on_mat(s)) == 4 and Mat.score(Mat.on_mat(s), s, {}).total > before, "+1 multiplier for each Reactive card")
	check(not DraftPay.activate(s, "Robot"), "once a challenge")
	s = ready.call("Robot")
	s.elements = {}
	s.emptyElements = 5
	check(not DraftPay.can_activate(s, "Robot"), "an Unknown Element pays for none")
	s = ready.call("Robot")
	check(not DraftPay.activate(s, "Robot", {Data.t("SUIT_CORE_ELEMENTS").earth[0]: 3}) and Mat.caps_on(s).is_empty(), "the wrong colours: refused, nothing on")
	check(DraftCaps.kinds(s, "Robot") == ["button"], "Robot has no passive here")

	# Space Station's Core paid with chosen elements: Metal's multiplier, no silver.
	var metal: Array = with.call("metal").slice(0, 6)
	var m: String = Data.t("SUIT_CORE_ELEMENTS").metal[0]
	var e: String = Data.t("SUIT_CORE_ELEMENTS").earth[0]
	for row in [[1, 2], [2, 3], [3, 6]]:
		s = ready.call("Space Station", metal)
		var mix := {m: row[0]}
		if row[0] < 3:
			mix[e] = 3 - row[0]
		check(DraftPay.activate(s, "Space Station", mix) and DraftCaps.mult(s, Mat.on_mat(s)) == row[1], "%d Metal paid: +%d for 6 Metal cards" % row)
		check(s.capRun.get("press", {}).get("id") != "Silver", "no silver in Classic")

	# Metropolis pays elements, Homestead's points stay; each once a challenge.
	s = ready.call("Metropolis", ["Log Cabin", "Building"])
	held = s.elements.values().reduce(func(a, n): return a + n, 0)
	var rent := DraftCaps.rent(s)
	var got: int = rent.reduce(func(a, r): return a + r[1].size(), 0)
	check(got > 0 and s.elements.values().reduce(func(a, n): return a + n, 0) == held + got and rent.all(func(r): return r[1].all(func(x): return Data.t("ELEMENT_SUIT").has(x))), "Metropolis: rent in elements")
	check(DraftCaps.rent(s).is_empty(), "paid once a challenge")
	s = ready.call("Homestead", metal.slice(0, 2))
	var pts: float = Mat.card(s, metal[0]).points
	DraftCaps.grow(s)
	DraftCaps.after(s)
	check(Mat.card(s, metal[0]).points == pts + 1, "Homestead: +1 for good")

	# The next challenge starts with the button off.
	s = ready.call("Robot")
	DraftPay.activate(s, "Robot")
	s.items += metal
	Hand.deal(s)
	check(Mat.caps_on(s).is_empty() and s.capRun == {"cap": "Robot"}, "the next challenge: the button off again")

	# An older run with two on: the first stays.
	var old := Game.fresh_state()
	old.mode = "classic"
	old.saveVersion = 16
	old.items = ["Robot", "Homestead"]
	old.capsOn = ["Homestead", "Robot"]
	old.erase("capRun")
	SaveUpgrade.upgrade(old)
	check(DraftCaps.cap(old) == "Homestead" and Mat.caps_on(old).is_empty(), "an older run keeps the first of its two capstones")


## Classic's deck: DECK_MAX cards at most, the player's choice.
func _deck_tests() -> void:
	var most := int(Data.t("DECK_MAX"))
	var plain: Array = Data.t("ITEM_TIER").keys().filter(func(n): return Catalog.mat_card(n) != null and not Mat.is_capstone(Catalog.mat_card(n)))
	var s := Game.fresh_state()
	s.mode = "classic"
	s.items = plain.slice(0, most) + ["Robot"]
	check(not Hand.must_choose(s) and Hand.deck_of(s).size() == most, "%d cards and a capstone: no choice" % most)
	s.items = plain.slice(0, most + 6) + ["Robot"]
	check(Hand.must_choose(s) and Hand.deck_of(s).size() == most, "more: %d of them" % most)
	s.deckPick = plain.slice(6, most + 5)  # one of the last deck since sold: a free place
	var d := Hand.deck_of(s)
	var left: Array = s.items.filter(func(n): return Hand.cards_owned(s).has(n) and not d.has(n))
	check(s.deckPick.all(func(n): return d.has(n)) and d.size() == most, "the last deck kept, topped up")
	check(left.all(func(n): return Mat.card(s, n).points <= Mat.card(s, d[-1]).points), "with the most points")
	var h := Hand.deal(s)
	check(h.hand.size() + h.deck.size() == most and (h.hand + h.deck).all(func(n): return d.has(n)), "dealt from the deck only")
	s.mode = "mission"
	check(not Hand.must_choose(s) and Hand.deck_of(s).size() == most + 6, "a mission: every card")


func _safe_area() -> void:
	# The safe area (main.gd): a 1080x2400 phone drawn at 390 design pixels
	# wide, a 96px notch strip and a 48px gesture bar -> the app moves in.
	var ins: Vector2 = load("res://main.gd").safe_insets(Rect2i(0, 96, 1080, 2400 - 96 - 48), Vector2i.ZERO, Vector2i(1080, 2400), Vector2(390, 866.7))
	check(ins.distance_to(Vector2(96, 48) * 866.7 / 2400) < 0.01, "safe area insets: %s" % ins)
	check(load("res://main.gd").safe_insets(Rect2i(0, 0, 390, 844), Vector2i.ZERO, Vector2i(390, 844), Vector2(390, 844)) == Vector2.ZERO, "a desktop window: no inset")

## The 9 badges of 2026-12-25 (BALANCE.md "Badges"), each its rule.
func _new_badges(hs: Callable, row: Callable, cards: Array, two_parts: String) -> void:
	var total := func(ids: Array, on: Array, more := {}) -> Dictionary:
		var t: Dictionary = hs.call(ids).merged({"items": on, "mat": on, "matPlays": [on], "demoStage": 3, "elements": {}}, true).merged(more, true)
		return Mat.score(Mat.on_mat(t), t, {})
	check(total.call(["botanical_beach"], ["Deer", "Glass"]).base == total.call([], ["Deer", "Glass"]).base + 8, "badges: Botanical Beach, +8 a living thing only")
	check(total.call(["ripples"], ["Orca", "Glass"], {"matPlays": [["Glass"], ["Orca"]]}).base == total.call([], ["Orca", "Glass"]).base + 8, "badges: Ripples, +8 a card of the first play only")
	check(Data.t("LIVING").all(func(n): return Data.t("ITEM_TIER").has(n)), "badges: the living things are items")
	var big: float = maxf(row.call("Orca").points, row.call("Glass").points)
	check(total.call(["tall_tree"], ["Orca", "Glass"]).base == total.call([], ["Orca", "Glass"]).base + big, "badges: Tall Tree, the biggest card x2")
	check(total.call(["tall_tree", "telescope"], ["Orca", "Glass"]).base == 4 * big, "badges: Telescope copies Tall Tree's card")
	check(total.call(["city_hall", "bedrock", "high_tide"], ["Glass"]).badges.city_hall == 3, "badges: City Hall, itself too")
	var four: Array = Data.t("ELEMENT_SUIT_LABEL").keys().map(func(su): return cards.filter(func(n): return row.call(n).pips == [su])[0])
	check(total.call(["full_bloom"], four).badges.full_bloom == 4 and not total.call(["full_bloom"], four.slice(1)).get("badges", {}).has("full_bloom"), "badges: Full Bloom, a set of all 4 only")
	check(total.call(["family_recipe"], [two_parts] + Mat.direct_items(row.call(two_parts))).badges.get("family_recipe", 0) >= 2, "badges: Family Recipe, +2 a complete recipe")
	check(total.call(["overload"], ["Glass"]).badges.overload == 5 and int(Hand.deal(hs.call(["overload", "low_tide"])).tosses) == 0, "badges: Overload, +5 and no discard")
	var eco_s: Dictionary = hs.call([])
	eco_s.draft.cap = "Ecosystem"
	check(Badges.can_give(hs.call([]), "The Power Plant").has("overload") and not Badges.can_give(eco_s, "The Power Plant").has("overload"), "badges: Overload never offered to Ecosystem")
	var eco_open := Badges.open_to(eco_s).map(func(b): return b.id)
	check(Badges.open_to(hs.call([])).size() == eco_open.size() + 2 and not eco_open.has("wormhole") and not eco_open.has("overload"), "badges: nor Wormhole, by a Comet either")
	check(Data.t("STATION_BY_NAME").keys().all(func(st): return Badges.can_give(hs.call([]), st).all(func(b): return not Data.t("BADGE_BY_ID")[b].get("gone"))), "badges: a gone one is never offered")
	var mu: Dictionary = hs.call(["mulch"])
	var mh := Hand.deal(mu)
	var tossed: String = mh.hand.filter(func(n): return not Mat.card(mu, n).stations.has("Old Growth Forest"))[0]
	var before_st: Array = Mat.card(mu, tossed).stations
	Hand.discard(mh, [tossed], mu)
	Hand.mulch(mu, [tossed])
	check(Mat.card(mu, tossed).stations == before_st + ["Old Growth Forest"] and Mat.groups([Mat.card(mu, tossed)]).st["Old Growth Forest"] == 1, "badges: Mulch, the Forest icon once, for good, in the combos")
	Draft.drop_card(mu, tossed)
	check(not mu.homes.has(tossed), "badges: Mulch's icon goes with the card")
	var de: Dictionary = hs.call(["metal_detector"])
	Draft._detect(de)
	var turned: String = de.draft.prize.cards[0]
	var size_was: int = de.items.size()
	DraftPath.take_prize(de)
	check(Mat.level(de, turned) == 1 and de.items.size() == size_was and DraftPath.prize(de).is_empty(), "badges: Metal Detector, a plain card of the deck silver")
	var re: Dictionary = hs.call(["recharge"])
	re.draft.merge({"phase": "check"}, true)
	re.merge({"items": ["Robot"] + four, "elements": DraftPay.cap_price("Robot"), "emptyElements": 0, "capsOn": [], "hand": {"deck": [], "hand": [], "discards": [], "tosses": 1}}, true)
	var paid_n: int = DraftPay.cap_price("Robot").values().reduce(func(a, b): return a + b, 0)
	check(DraftPay.activate(re, "Robot") and re.elements.size() == 1 and DraftPay.cap_price("Robot").has(re.elements.keys()[0]) and paid_n > 1 and re.elements.values()[0] == 1, "badges: Recharge, 1 of the elements paid back")


## Space Station's Core (BALANCE.md "Space Station"): what each colour does at 1, 2 and 3 paid.
func _core_tests(cp: Callable, plain_cards: Array) -> void:
	var row := func(n): return Catalog.mat_card(n)
	var of := func(su: String, tier: String) -> String: return plain_cards.filter(func(n): return row.call(n).pips == [su] and row.call(n).tier == tier)[0]
	var tiers: Array = DraftCaps.TIERS.map(func(t): return plain_cards.filter(func(n): return row.call(n).tier == t)[0])
	var on := func(mix: Dictionary, mat: Array, more := {}) -> Dictionary:
		var c: Dictionary = cp.call("Space Station")
		c.items = ["Space Station"] + tiers + mat
		c.merge({"mat": mat, "matPlays": [mat], "elements": {}, "capsOn": ["Space Station"], "hand": {"hand": [], "deck": [], "discards": [], "tosses": 1}}, true)
		c.draft.core = mix
		return c.merged(more, true)
	var mats: Array = plain_cards.filter(func(n): return row.call(n).pips.has("reactive")).slice(0, 4)
	check(DraftCaps.core(on.call({"earth": 1}, [], {"capsOn": []})).is_empty(), "core: nothing before the button")
	check(DraftPay.cap_price("Space Station") == {DraftPay.ANY: 3} and Mat.card(on.call({"earth": 2, "metal": 1}, []), "Space Station").pips.count("earth") == 2, "core: any 3 elements, its icons those paid")
	for n in [1, 2, 3]:
		var ea: Dictionary = on.call({"earth": n}, [])
		ea.hand.discards = tiers
		check(DraftCaps.points(ea) == ceili(tiers.slice(0, n).reduce(func(a, x): return a + row.call(x).points, 0.0) / 2.0), "core: Earth %d, the discard pile at half up to tier %d" % [n, n])
		var me: Dictionary = on.call({"metal": n}, [])
		me.hand.hand = tiers
		check(DraftCaps._plain(me) == tiers.slice(0, n), "core: Metal %d, a card up to tier %d" % [n, n])
		var re: Dictionary = on.call({"reactive": n}, mats)
		check(DraftCaps.rent(re).size() == [1, 2, 4][n - 1] and re.elements == {"reactive": float([1, 2, 4][n - 1])} and DraftCaps.rent(re).is_empty(), "core: Reactive %d, back once, of 4 cards" % n)
		var org: String = of.call("organic", "COMPONENT")
		var ear: String = of.call("earth", "COMPONENT")
		var gr: Dictionary = on.call({"organic": n}, [org, ear])
		DraftCaps.grow(gr)
		check(gr.get("grow", {}).is_empty(), "core: Organic, nothing grown before the score is recorded")
		DraftCaps.after(gr)
		check(gr.grow == [{org: 1}, {org: 1, ear: 1}, {org: 2, ear: 2}][n - 1], "core: Organic %d, growth %s" % [n, gr.grow])
	var shown: Array = mats.map(row)
	check(DraftCaps.mult(on.call({"reactive": 3}, mats), shown) == 4 and DraftCaps.mult(on.call({"reactive": 2, "earth": 1}, mats), shown) == 0, "core: 3 of a colour, +1 multiplier a card of it")
	var pr: Dictionary = on.call({"metal": 1, "earth": 2}, [])
	pr.hand.hand = [tiers[0]]
	DraftCaps.press(pr, "Space Station")
	DraftCaps.press_done(pr)
	check(pr.draft.has("press"), "core: left for the title, the pick is still owed")
	check(pr.draft.press.id == "Space Station" and DraftCaps.press_pick(pr, DraftCaps.press_cards(pr)[0]) and pr.draft.press.id == "Silver" and DraftCaps.must_pick(pr)
		and DraftCaps.press_pick(pr, tiers[0]) and Mat.level(pr, tiers[0]) == 1 and not pr.draft.has("press"), "core: the Supply Drop, then a card to turn silver")
	check(Data.t("DRAFT_CORE").values().all(func(l): return l.size() == 3) and DraftCaps.core_lines({"metal": 1, "earth": 2}).size() == 2, "core: a line for every amount")


## Draft & Craft's score badges (core/badges.gd): each alone, on a mat it
## suits, scores more than no badge.
func _badge_tests() -> void:
	var cards: Array = Data.t("ITEM_TIER").keys().filter(func(n): return Catalog.mat_card(n) != null)
	var row := func(n): return Catalog.mat_card(n)
	var of_pip := func(su: String, t1 := false) -> Array:
		return cards.filter(func(n): return row.call(n).pips == [su] and Mat.is_tier1(row.call(n)) == t1 and row.call(n).stations.size() == 1)
	var react: Array = of_pip.call("reactive")
	var t1s: Array = cards.filter(func(n): return Mat.is_tier1(row.call(n)) and row.call(n).points < 20)
	var top: String = cards.filter(func(n): return row.call(n).tier == "CREATION")[0]
	var two_parts: String = cards.filter(func(n): return Mat.direct_items(row.call(n)).size() >= 2 and Mat.direct_items(row.call(n)).all(func(i): return Catalog.mat_card(i) != null))[0]
	var part: String = Mat.direct_items(row.call(two_parts))[0]
	# a mat of 5 plays' worth: a 5-card play then a 3-card one
	var mat: Array = [t1s[0], react[0], of_pip.call("organic")[0], of_pip.call("metal")[0], of_pip.call("earth")[0], top, two_parts, part]
	var base := {"mode": "draft", "visits": Draft.round_of(4), "demoStage": 3, "mat": mat, "items": mat.duplicate(), "elements": {"organic": 3},
		"matPlays": [mat.slice(0, 5), mat.slice(5)], "lastCheckedMat": [mat[3]], "ups": {mat[4]: 1}, "draft": {"n": 4, "phase": "check", "badges": []},
		"hand": {"deck": [], "hand": [], "discards": ["x"], "tosses": 1, "tossed": [cards.filter(func(n): return not mat.has(n))[0]], "bank": 3, "star": mat[2]}}
	var more := func(id: String, s: Dictionary) -> bool:
		var with: Dictionary = s.duplicate(true)
		with.draft.badges = [id]
		return Mat.score(Mat.on_mat(with), with, {}).total > Mat.score(Mat.on_mat(s), s, {}).total
	var failed := []
	for id in ["treasure_chest", "ripples", "chain_reaction", "power_surge", "spare_battery", "live_wire", "full_charge",
			"tall_tree", "overload", "city_hall", "full_bloom", "family_recipe",
			"prize_crop", "green_thumb", "cross_pollination", "bedrock", "rough_diamond", "deep_roots", "quiet_forest",
			"food_chain", "tree_rings", "forest_floor", "bakers_dozen", "fresh_oven", "layers", "high_rise", "savings_bank", "shooting_star", "constellation",
			"second_helping", "telescope"]:
		if not more.call(id, base):
			failed.append(id)
	check(failed.is_empty(), "badges: each scores more on a mat that suits it (not: %s)" % [failed])
	# The count: a beat for each badge that scores, all of them adding up to the score (the user, 2026-12-12).
	var every: Dictionary = base.duplicate(true)
	every.draft.badges = Data.t("BADGES").map(func(b): return b.id)
	var beats := MatCount.all_beats(every, {})
	var every_sc := Mat.score(Mat.on_mat(every), every, {})
	var sum := func(k: String) -> float: return beats.reduce(func(a, b): return a + b[k], 0.0)
	check(is_equal_approx(sum.call("points"), every_sc.base + every_sc.colBonus) and is_equal_approx(sum.call("mult"), every_sc.mult - 1), "badges: the count's beats add up to the score")
	var shares: Dictionary = every_sc.get("badges", {})
	check(not shares.is_empty() and shares.values().reduce(func(a, n): return a + n, 0) == Badges.mult(every, Mat.on_mat(every), every_sc.cols.size(), Badges.groups(Mat.groups(Mat.on_mat(every)), every)) and not shares.values().has(0), "badges: each one's own multiplier, on its icon (%s)" % shares)
	var quiet := []
	for b in Data.t("BADGES"):
		var one: Dictionary = base.duplicate(true)
		one.draft.badges = [b.id]
		if more.call(b.id, base) != MatCount.all_beats(one, {}).any(func(x): return x.get("badge") == b.id):
			quiet.append(b.id)
	check(quiet.is_empty(), "badges: each that adds to the score has its beat, the rest none (not: %s)" % [quiet])
	var pair := func(a: String, b: String) -> Dictionary:  # 2 cards, played together
		return base.merged({"mat": [a, b], "items": [a, b], "matPlays": [[a, b]], "ups": {}}, true)
	var same_station: Array = cards.filter(func(n): return not Mat.is_tier1(row.call(n)) and row.call(n).stations == row.call(react[0]).stations and row.call(n).pips != row.call(react[0]).pips)
	check(more.call("small_school", pair.call(react[0], same_station[0])), "badges: Small School, 2 of a station a combo")
	var trio: Dictionary = base.merged({"mat": react.slice(0, 3), "items": react.slice(0, 3), "matPlays": [react.slice(0, 3)], "ups": {}}, true)
	check(react.size() >= 3 and more.call("booster", trio), "badges: Booster, a Reactive combo +1 multiplier")
	check(more.call("secret_recipe", pair.call(two_parts, part)), "badges: Secret Recipe, one part missing")
	var full: Dictionary = base.merged({"demoStage": 0, "mat": mat.slice(1, 4), "items": mat.slice(1, 4), "matPlays": [mat.slice(1, 4)]}, true)
	check(more.call("rush_hour", full) and more.call("sugar_rush", full), "badges: Rush Hour and Sugar Rush, a full mat")
	var stacks: Dictionary = base.merged({"mat": t1s.slice(0, 6), "items": t1s.slice(0, 6), "matPlays": [t1s.slice(0, 6)]}, true)
	check(more.call("under_pressure", stacks), "badges: Under Pressure, 3 full stacks")
	Mat.collections_on = true
	var col: Array = Mat.collections()[0].items
	check(more.call("grand_opening", base.merged({"mat": col, "items": col, "matPlays": [col]}, true)), "badges: Grand Opening, a collection")
	Mat.collections_on = false
	var ruled: Dictionary = base.merged({"order": {"id": "lowBranches", "p": "Old Growth Forest", "round": Draft.round_of(4)}}, true)
	check(more.call("building_permit", ruled), "badges: Building Permit, one card free of the rule")
	check(Mat.card(base.merged({"draft": {"badges": ["prize_crop"]}}, true), mat[4]).points == row.call(mat[4]).points * 3, "badges: Prize Crop, silver x3")
	check(Mat.score(Mat.on_mat(base), base, {}).total == Mat.score(Mat.on_mat(base), base.merged({"draft": {"n": 4}}, true), {}).total, "badges: none held, nothing changes")
	# The hand badges.
	var deck: Array = cards.filter(func(n): return not Mat.is_tier1(row.call(n))).slice(0, 30)
	var hs := func(ids: Array) -> Dictionary:
		return {"mode": "draft", "visits": Draft.round_of(4), "items": deck.duplicate(), "elements": {"organic": 2}, "draft": {"cap": "Robot", "n": 4, "badges": ids}}
	var plain := Hand.deal(hs.call([]))
	var s1: Dictionary = hs.call(["high_tide", "low_tide"])
	var h1 := Hand.deal(s1)
	check(h1.hand.size() == plain.hand.size() + 2 and h1.tosses == plain.tosses + 1 and plain.tosses == 1, "badges: High Tide 2 more cards, Low Tide 1 more discard (Draft & Craft: 1 a challenge)")
	var held_s := {"mode": "draft", "draft": {}, "elements": {"metal": 7, "organic": 5, "earth": 2}}
	check(Mat.held_mult(held_s, {"su": {"metal": 3, "organic": 1, "earth": 4}}) == {"metal": 2} and Mat.held_mult({"mode": "classic", "elements": {"metal": 9}}, {"su": {"metal": 3}}).is_empty(),
		"Draft & Craft: every 3 elements of a colour held, +1 multiplier for that colour's combo; none without one (the user, 2026-12-20)")
	check(int(Hand.deal(hs.call(["steady_hands"])).pulls) == 2 and ResourceLoader.exists("res://assets/badges/steady_hands.png"), "badges: Steady Hands, 1 more draw a challenge")
	var one_h := Hand.deal(hs.call([]))
	var sd1: Dictionary = hs.call([])
	sd1.elements = {"organic": 3}
	sd1.emptyElements = 2
	check(Hand.draws_left(one_h, sd1) <= 1 and (Hand.suit_card(one_h, "organic", sd1) == "" or Hand.suit_draw(one_h, sd1, "organic") == "" and Hand.suit_draw(one_h, sd1, "organic") != "" and Hand.draws_left(one_h, sd1) == 0),
		"Draft & Craft: one draw a challenge (the user, 2026-12-20)")
	var s2: Dictionary = hs.call(["wormhole"])
	var h2 := Hand.deal(s2)
	var out: String = h2.hand[0]
	check(Hand.discard(h2, [out], s2) == "" and h2.deck.back() == out and h2.discards.is_empty(), "badges: Wormhole, a discard under the deck")
	var sd: Dictionary = hs.call(["dig_deeper"])
	var hd := Hand.deal(sd)
	var n_hand: int = hd.hand.size()
	check(Hand.discard(hd, hd.hand.slice(0, 2), sd) == "" and hd.hand.size() == n_hand + 2, "badges: Dig Deeper, a discard draws 2 more")
	var sw: Dictionary = hs.call(["wishing_star"])
	var best_pts: float = deck.map(func(n): return Mat.card(sw, n).points).max()
	check(range(5).all(func(_i): return Hand.deal(sw).hand.any(func(n): return Mat.card(sw, n).points == best_pts)), "badges: Wishing Star, the highest card in the first hand")
	var s3: Dictionary = hs.call(["hibernation", "message_bottle"])
	var h3 := Hand.deal(s3)
	Hand.discard(h3, h3.hand.slice(0, 2), s3)
	var best_of := func(a: Array) -> String: return a.reduce(func(x, n): return n if Mat.card(s3, n).points > Mat.card(s3, x).points else x)
	var want := [best_of.call(h3.hand), best_of.call(h3.discards)]
	Hand.hibernate(h3, s3)
	var next := Hand.deal(s3)
	check(s3.draft.get("kept") == null and want.all(func(n): return next.hand.has(n)), "badges: Message in a Bottle (the hand's best) and Hibernation (the discard pile's) drawn first next time")
	var lot := Mat.layout([], 0, Mat.mods(hs.call(["corner_lot"])))
	check(lot.cols == Mat.layout([], 0).cols + 1 and lot.kinds.filter(func(x): return x != "locked").size() == Mat.layout([], 0).kinds.filter(func(x): return x != "locked").size() + 1,
		"badges: Corner Lot, one more slot")
	_new_badges(hs, row, cards, two_parts)
	# The run badges.
	var rs: Dictionary = hs.call(["seed_tray", "star_chart", "fertilizer", "ore_cart"])
	rs.draft.merge({"phase": "check", "opts": []}, true)
	rs.mat = deck.slice(0, 3)
	var low: String = rs.mat.duplicate().reduce(func(a, n): return n if Mat.card(rs, n).points < Mat.card(rs, a).points else a)
	var low_pts: float = Mat.card(rs, low).points
	var metal_before: int = rs.elements.keys().filter(func(e): return Data.t("ELEMENT_SUIT").get(e) == "metal").map(func(e): return int(rs.elements[e])).reduce(func(a, b): return a + b, 0)
	var rgot := Draft.finish(rs, 1)
	check(Mat.card(rs, low).points == low_pts + 2, "badges: Fertilizer, the lowest-point card played +2 for good")
	check(rgot.any(func(g): return Data.t("ELEMENT_SUIT").get(g.sym) == "metal") and rs.elements.keys().filter(func(e): return Data.t("ELEMENT_SUIT").get(e) == "metal").map(func(e): return int(rs.elements[e])).reduce(func(a, b): return a + b, 0) >= metal_before + 1,
		"badges: Ore Cart, a Metal element")
	check(Draft.phase(rs) == "pick" and rs.draft.opts.all(func(p): return p.kind == "galactic" or p.has("cards") and p.cards.size() == 4), "badges: Star Chart, packs' cards seen; Seed Tray, 4 of them")
	var rpack: Dictionary = rs.draft.opts.filter(func(p): return p.kind != "galactic")[0]
	var seen: Array = rpack.cards
	rs.elements = {"organic": 9.0, "earth": 9.0, "metal": 9.0, "reactive": 9.0}
	check(DraftPacks.choose_pack(rs, rpack.name) and rs.draft.opts == seen, "badges: Star Chart, the pack holds the cards seen")
	# Tier IV and galactic packs (MECHANICS.md "F2").
	var tops := DraftPacks.top_cards()
	check(not tops.is_empty() and tops.all(func(n): return Data.t("ITEM_TIER")[n] == "CREATION") and DraftPacks.pack_pool(hs.call([]), DraftPacks.TOP, 4) == tops.filter(func(n): return not deck.has(n)),
		"packs: Tier IV holds the top tier 3 cards")
	check(tops.size() == 13 and tops.has("Cruise Ship") and tops.all(func(n): return n == "Cruise Ship" or Catalog.mat_card(n).points >= 25 and Catalog.mat_card(n).points <= 29), "packs: Top Cards: 25-29 points and Cruise Ship %s" % [tops])
	var fill := func(st: String) -> Array:
		var of := DraftPacks.pack_pool({"mode": "draft", "items": []}, {"kind": "station", "name": st}, 3)
		of.sort()
		return of
	check(fill.call("Old Growth Forest") == ["Dinosaur", "Fossil", "Salmon"] and Data.t("STATION_BY_NAME").keys().all(func(st): return fill.call(st).size() >= 3), "packs: a station short of tier 3 cards filled with its best tier 2 (%s, %s)" % [fill.call("Old Growth Forest"), fill.call("Greenhouse")])
	for su in Data.t("ELEMENT_SUIT_LABEL"):  # how many tier 3 cards a pack can show
		check(DraftPacks.pack_pool({"mode": "draft", "items": []}, {"kind": "suit", "name": su}, 3).size() >= 4, "packs: tier III %s has enough cards" % su)
	var late: Dictionary = hs.call([])
	late.draft.n = 20
	var offer := [{"kind": "suit", "name": "earth"}, {"kind": "suit", "name": "metal"}, {"kind": "suit", "name": "organic"}]
	DraftPacks._special_packs(late, offer)
	check(offer.any(func(p): return p.kind == "top") and late.draft.topSeen, "packs: Tier IV certain from 19 if not seen yet")
	offer = [{"kind": "suit", "name": "earth"}]
	DraftPacks._special_packs(late, offer)
	check(not offer.any(func(p): return p.kind == "top"), "packs: Tier IV once a run")
	for t in 20:  # one galactic pack a stretch at most, none before station 1 (the user, 2026-12-16)
		var run: Dictionary = hs.call([])
		var got := []
		for stop in range(0, 8):
			run.draft.stop = stop
			for k in 3:
				var o := [{"kind": "suit", "name": "earth"}, {"kind": "suit", "name": "metal"}]
				DraftPacks._special_packs(run, o)
				if o.any(func(p): return p.kind == "galactic"):
					got.append(stop)
		var per := DraftGalactic.WINDOWS.map(func(w): return got.filter(func(d): return d >= w[0] and d <= w[1]).size())
		if got.has(0) or per.any(func(c): return c > 1):
			check(false, "packs: one galactic a stretch at most (%s)" % [got])
			break
	var lastg: Dictionary = hs.call([])  # the stretch's last challenge: surely
	lastg.draft.merge({"stop": 7, "leg": {"to": 0}, "unmapped": true}, true)
	var lo := [{"kind": "suit", "name": "earth"}]
	DraftPacks._special_packs(lastg, lo)
	check(lo.any(func(p): return p.kind == "galactic") and lastg.draft.galWins == [3], "packs: galactic surely at the stretch's last chance")
	var gal := func(id: String) -> Dictionary:
		var g: Dictionary = hs.call([])
		g.draft.merge({"phase": "galactic", "opts": [id]}, true)
		g.elements = {"organic": 2.0, "metal": 1.0}
		check(DraftGalactic.choose_galactic(g, id), "galactic: %s chosen" % id)
		return g
	var g0: Dictionary = hs.call([])
	g0.draft.merge({"phase": "pick", "opts": [DraftGalactic.GALACTIC.duplicate()]}, true)
	g0.elements = {"organic": 1.0, "earth": 1.0, "metal": 1.0, "reactive": 1.0}
	check(DraftPacks.choose_pack(g0, "Galactic Pack") and Draft.phase(g0) == "galactic" and g0.draft.opts.size() == 3
		and g0.draft.opts.all(func(id): return Data.t("GALACTIC_BY_ID").has(id)), "galactic: a pack of 3 effects")
	DraftPacks.skip(g0)
	check(Draft.phase(g0) != "galactic", "galactic: skipped, free and nothing given")
	var c0: String = deck[0]
	var neb: Dictionary = gal.call("nebula")
	var neb_from: String = DraftGalactic.cosmic_cards(neb)[0]
	var neb_had: Array = neb.items.duplicate()
	DraftGalactic.cosmic_card(neb, neb_from)
	DraftGalactic.cosmic_done(neb)
	var neb_new: Array = neb.items.filter(func(n): return not neb_had.has(n))
	var tiers := ["MATERIAL", "COMPONENT", "CREATION"]
	check(not neb.items.has(neb_from) and neb_new.size() == 1 and tiers.find(Catalog.mat_card(neb_new[0]).tier) == tiers.find(Catalog.mat_card(neb_from).tier) + 1
		and Catalog.mat_card(neb_new[0]).stations.any(func(st): return Catalog.mat_card(neb_from).stations.has(st)) and Draft.phase(neb) != "galactic", "galactic: Nebula, a card of the next item tier from its station; fewer picked, on")
	check(DraftGalactic.effects(neb, neb_new[0]).is_empty(), "galactic: no icon for an effect the card shows")
	var luck: Dictionary = gal.call("lucky_star")
	var luck_on: String = DraftGalactic.cosmic_cards(luck)[-1]
	check(Draft.phase(luck) == "galactic" and DraftGalactic.cosmic_card(luck, luck_on) and Mat.level(luck, luck_on) == Draft.GOLD and Draft.phase(luck) != "galactic", "galactic: Lucky Star, the card chosen turns Gold-Plated (the user, 2026-12-20)")
	var nova: Dictionary = gal.call("supernova")
	var nova_from: String = DraftGalactic.cosmic_cards(nova)[0]
	DraftGalactic.cosmic_card(nova, nova_from)
	check(not nova.items.has(nova_from) and nova.items.size() == deck.size(), "galactic: Supernova, a card turned into another")
	var ven: Dictionary = gal.call("venus")
	DraftGalactic.cosmic_card(ven, c0)
	check(Mat.card(ven, c0).pips == ["organic"], "galactic: Organification, its icons converted to Organic")
	var ven_t1: Array = ven.items.filter(func(n): return Mat.is_tier1(Catalog.mat_card(n)))
	if not ven_t1.is_empty():
		ven.draft.cosmic.left = 2
		DraftGalactic.cosmic_card(ven, ven_t1[0])
		check(Mat.card(ven, ven_t1[0]).pips == ["organic"], "galactic: a tier 1 card converted gets the icon")
	var homes: Array = Data.t("GALACTIC").filter(func(x): return x.has("home"))
	check(homes.size() == 8 and homes.all(func(x): return Catalog.station(x.home) != null and x.emoji == Catalog.station(x.home).emoji), "galactic: a card for each station")
	for hg in homes:
		var hm: Dictionary = gal.call(hg.id)
		var on: Array = DraftGalactic.cosmic_cards(hm).slice(0, 2)
		check(on.all(func(n): return not row.call(n).stations.has(hg.home)), "galactic: %s, only cards without its icon" % hg.name)
		for n in on:
			DraftGalactic.cosmic_card(hm, n)
		check(on.all(func(n): return Mat.card(hm, n).stations == row.call(n).stations + [hg.home]) and Draft.phase(hm) != "galactic" and DraftGalactic.effects(hm, on[0]).is_empty(), "galactic: %s, its icon added, none lost, then on" % hg.name)
	var few: Dictionary = gal.call("urbanize")
	few.items = few.items.filter(func(n): return Mat.is_capstone(row.call(n))) + [DraftGalactic.cosmic_cards(few)[0]]
	check(DraftGalactic.cosmic_card(few, few.items[-1]) and Draft.phase(few) != "galactic" and not DraftGalactic.usable(few, "urbanize"), "galactic: no card left to change: on, and not offered")
	var pul: Dictionary = gal.call("pulsar")
	DraftGalactic.cosmic_card(pul, c0)
	check(Mat.card(pul, c0).points == row.call(c0).points + 10, "galactic: Pulsar, +10 for good")
	var pri: Dictionary = gal.call("prism")
	DraftGalactic.cosmic_card(pri, c0)
	check(Mat.card(pri, c0).pips.size() == 4, "galactic: Prism, every colour")
	var met: Dictionary = gal.call("meteorite")
	DraftGalactic.cosmic_card(met, c0)
	check(Mat.card(met, c0).points == row.call(c0).points + 25 and Mat.card(met, c0).pips.is_empty(), "galactic: Meteorite, +25 and no icons")
	met.draft.merge({"phase": "galactic", "cosmic": {"id": "meteorite", "left": 1}}, true)
	DraftGalactic.cosmic_card(met, c0)
	check(Mat.card(met, c0).points == row.call(c0).points + 50, "galactic: Meteorite again on the same card, +25 more")
	var qua: Dictionary = gal.call("quasar")
	DraftGalactic.cosmic_card(qua, c0)
	check(Mat.score([Mat.card(qua, c0)], qua, {}).mult == Mat.score([row.call(c0)], hs.call([]), {}).mult + 1, "galactic: Quasar, +1 multiplier on the mat")
	var com: Dictionary = gal.call("comet")
	check(Badges.held(com).size() == 1 and Draft.phase(com) != "galactic", "galactic: Comet, a random badge")
	var com4: Dictionary = hs.call(["sprout", "bedrock", "live_wire", "layers"])
	com4.draft.merge({"phase": "galactic", "opts": ["comet"]}, true)
	com4.elements = {}
	DraftGalactic.choose_galactic(com4, "comet")
	var com_b: String = com4.draft.opts[0]
	var com5: Dictionary = com4.duplicate(true)
	check(Draft.phase(com4) == "badges" and DraftStations.choose_badge(com4, com_b, "sprout") and Badges.has(com4, com_b) and not Badges.has(com4, "sprout")
		and Draft.phase(com4) != "cards" and not com4.draft.has("freeBadge"), "galactic: Comet with 4 badges, free, in one's place; then on")
	check(DraftStations.choose_badge(com5, "") and Badges.held(com5).size() == 4 and Draft.phase(com5) != "badges", "galactic: or refused")
	var sun: Dictionary = gal.call("solar_flare")
	check(sun.elements.values().reduce(func(a, n): return a + n, 0.0) == 6.0, "galactic: Solar Flare, the elements doubled")
	# The new galactic cards (the user, 2026-12-16).
	var ech: Dictionary = gal.call("echo")
	DraftGalactic.cosmic_card(ech, c0)
	check(Mat.groups([Mat.card(ech, c0)]).cp[c0] == 2, "galactic: Echo, counts as 2 cards for combos")
	var grav: Dictionary = gal.call("gravity")
	DraftGalactic.cosmic_card(grav, c0)
	grav.hand = {"hand": [c0]}
	grav.mat = []
	var grav_in := Mat.gravity(grav)
	grav.mat = [c0]
	check(grav_in == 1 and Mat.gravity(grav) == 0, "galactic: Gravity, +1 multiplier while in the hand")
	var ast: Dictionary = gal.call("asteroid_mine")
	ast.hand = Hand.deal(ast)
	var a0: String = ast.hand.hand[0]
	DraftGalactic.cosmic_card(ast, a0)
	var ast_was: float = ast.elements.values().reduce(func(a, n): return a + n, 0.0)
	check(Hand.play(ast.hand, ast, [a0]) == "" and ast.elements.values().reduce(func(a, n): return a + n, 0.0) == ast_was + Mat.card(ast, a0).pips.size(),
		"galactic: Asteroid Mine, its elements back when played")
	var bang: Dictionary = gal.call("big_bang")
	var bangs: Array = DraftGalactic.cosmic_cards(bang)
	if not bangs.is_empty():
		var parts: Array = DraftGalactic._parts(bang, bangs[0])
		DraftGalactic.cosmic_card(bang, bangs[0])
		check(not bang.items.has(bangs[0]) and bang.items.size() == deck.size() - 1 + parts.size()
			and parts.all(func(n): return bang.items.has(n)), "galactic: Big Bang, a card into all its parts")
	var dock: Dictionary = hs.call(["sprout", "bedrock", "live_wire", "layers"])
	dock.draft.merge({"phase": "galactic", "opts": ["space_dock"]}, true)
	DraftGalactic.choose_galactic(dock, "space_dock")
	check(not Badges.full(dock) and Hand.deal(dock).hand.size() == Hand.start() - 1, "galactic: Space Dock, a 5th badge, 1 card fewer to start")
	var clp: Dictionary = hs.call(["small_school", "bedrock", "live_wire"])
	clp.draft.merge({"phase": "galactic", "opts": ["collapse"]}, true)
	check(DraftGalactic.usable(clp, "collapse") and not DraftGalactic.usable(hs.call(["small_school"]), "collapse"), "galactic: Collapse offered with a badge it can double")
	DraftGalactic.choose_galactic(clp, "collapse")
	check(Draft.phase(clp) == "badges" and not DraftStations.choose_badge(clp, "small_school") and DraftStations.choose_badge(clp, "bedrock")
		and Badges.held(clp) == ["bedrock"] and Badges.count(clp, "bedrock") == 2 and Draft.phase(clp) != "badges", "galactic: Collapse, 1 badge counts twice, the rest gone")
	var tone: Array = deck.filter(func(n): return Mat.is_tier1(row.call(n)) and not Mat.is_capstone(row.call(n))).slice(0, 1)
	if not tone.is_empty():
		var once: Dictionary = hs.call(["bedrock"])
		check(Mat.score(tone.map(row), clp, {}).base == Mat.score(tone.map(row), once, {}).base + 3, "galactic: Collapse, Bedrock's +3 twice")
	# The new badges (the user, 2026-12-16).
	var ice: Dictionary = hs.call([])
	Badges.add(ice, "ice_cream")
	var ice_m := Badges.mult(ice, [], 0)
	ice.draft.melt = 5
	var ice_m5 := Badges.mult(ice, [], 0)
	ice.mat = []
	Draft._badges_after(ice)
	check(ice_m == 6 and ice_m5 == 1 and not Badges.has(ice, "ice_cream"), "badges: Ice Cream, +6, 1 less each challenge, gone at 0")
	var syn: Dictionary = hs.call(["synthesis", "fusion"])
	var sg := Badges.groups({"st": {}, "cp": {}, "su": {"organic": 2, "earth": 1, "reactive": 3}}, syn)
	check(sg.su.earth == 3 and sg.su.metal == 3 and sg.su.organic == 2, "badges: Synthesis and Fusion, Organic counts as Earth, Reactive as Metal")
	var cc: Dictionary = hs.call(["small_school", "bedrock"])
	cc.draft.merge({"phase": "badges", "opts": ["carbon_copy"], "rival": {"station": "The City", "cards": []}}, true)
	cc.elements = {"metal": 1.0, "reactive": 1.0}
	DraftShop.stock(cc, "The City")
	check(Badges.offer(hs.call(["small_school"]), "The City").all(func(b): return b != "carbon_copy"), "badges: Carbon Copy offered only with a badge to copy")
	check(DraftStations.choose_badge(cc, "carbon_copy") and Draft.phase(cc) == "badges" and not DraftStations.choose_badge(cc, "small_school")
		and DraftStations.choose_badge(cc, "bedrock") and Badges.count(cc, "bedrock") == 2 and Draft.phase(cc) == "shop", "badges: Carbon Copy, a held badge counts twice; then back to the shop")
	var mir: Dictionary = gal.call("mirror")
	var was_state = Game.state
	Game.state = mir
	DraftGalactic.cosmic_card(mir, c0)
	var mrow = Catalog.mat_card("Mirror")
	check(mir.items.has("Mirror") and mrow != null and mrow.points == row.call(c0).points and mrow.pips == row.call(c0).pips
		and Catalog.shown("Mirror") == "Mirror" and mrow.emoji == Catalog.MIRROR, "galactic: Mirror, a copy of a card under its own name")
	var mir2: Dictionary = mir.duplicate(true)
	mir2.draft.merge({"phase": "galactic", "cosmic": {"id": "mirror", "left": 1}}, true)
	Game.state = mir2
	DraftGalactic.cosmic_card(mir2, "Mirror")
	check(mir2.items.has("Mirror 2") and mir2.mirrors["Mirror 2"] == c0 and Catalog.shown("Mirror 2") == "Mirror", "galactic: a Mirror of a Mirror copies the card")
	check(DraftPay.sellable(mir2, "Mirror") and not DraftPay.sellable(mir2, "Robot"), "sell: a Mirror sells as the card it copies, a capstone never")
	Game.state = was_state
	var cs: Dictionary = hs.call([])
	cs.elements = {"earth": 3.0}
	cs.draft.merge({"phase": "pick", "n": 14, "tier": 2, "opts": [{"kind": "suit", "name": "earth"}]}, true)
	Rng.feed(range(80).map(func(_i): return 0.01))
	DraftPacks.choose_pack(cs, "earth")
	Rng.feed([])
	check(not cs.draft.opts.is_empty() and cs.draft.opts.all(func(n): return Data.t("ITEM_TIER")[n] != "CAPSTONE"), "packs: never a capstone")
	cs.draft.rival = {"station": "The City", "cards": DraftPacks.pool(cs, ["MATERIAL"]).slice(0, 4) + ["Metropolis"]}
	DraftStations.offer_display_cards(cs)
	check(cs.draft.opts.size() == 3 and not cs.draft.opts.has("Metropolis"), "station: never its capstone")
	# The capstone's always-on effect (DraftCaps, the user 2026-12-14): Draft & Craft's, never Classic's.
	var cp := func(cap: String) -> Dictionary:
		var c: Dictionary = hs.call([])
		c.items = c.items.filter(func(n): return Data.t("ITEM_TIER")[n] != "CAPSTONE") + ([cap] if cap != "" else [])  # the test deck's own capstones out
		c.draft.cap = cap
		return c
	var plain_cards: Array = cards.filter(func(n): return Data.t("ITEM_TIER")[n] != "CAPSTONE")
	var water: Array = plain_cards.filter(func(n): return Mat.direct_items(row.call(n)).has("Water")).slice(0, 2)
	var dry: Array = plain_cards.filter(func(n): return not Mat.direct_items(row.call(n)).has("Water")).slice(0, 2)
	var reef: Dictionary = cp.call("Coral Reef")
	check(Mat.score(water.map(row), reef, {}).mult == Mat.score(water.map(row), cp.call(""), {}).mult + 2
		and Mat.score(dry.map(row), reef, {}).mult == Mat.score(dry.map(row), cp.call(""), {}).mult, "capstone: Coral Reef, +1 multiplier a Water card")
	check(int(Hand.deal(reef).pulls) == int(Hand.deal(cp.call("Robot")).pulls) + 1, "capstone: Coral Reef, 1 more draw a challenge")
	var maglev: Dictionary = cp.call("Maglev Train")
	var t1: Dictionary = Catalog.mat_card(Data.t("ITEM_TIER").keys().filter(func(n): return Catalog.mat_card(n) != null and Mat.is_tier1(Catalog.mat_card(n)))[0])
	check(Mat.score([t1], maglev, {}).base == Mat.score([t1], cp.call(""), {}).base and Mat.mods(maglev).stack == 3, "capstone: Maglev Train, tier 1 3 to a slot, no points of its own")
	var robo: Dictionary = cp.call("Robot")
	var pp: String = Data.t("ITEM_TIER").keys().filter(func(n): return Catalog.mat_card(n) != null and Catalog.mat_card(n).stations.has("The Power Plant") and not robo.items.has(n) and Data.t("ITEM_TIER")[n] != "CAPSTONE")[0]
	var shone := {"Robot": [0, 0, 0], "": [0, 0, 0]}  # plain, silver, gold
	for who in shone:
		var sh: Dictionary = cp.call(who)
		sh.draft.n = Draft.LAST
		for i in 3000:
			shone[who][DraftPacks.roll_shine(sh, ["a"]).get("a", 0)] += 1
	check(Draft.next_level(robo, pp) == 0 and absf(shone.Robot[1] / 3000.0 - DraftCaps.PLATED) < 0.04 and absf(shone[""][1] / 3000.0 - DraftPacks.SILVER[1]) < 0.03 and shone.Robot[2] > 1.8 * shone[""][2], "capstone: Robot, a card on offer silver a third of the time, gold 3 times as often %s" % shone)
	check(DraftCaps.ability("Robot", "always")[1].contains("%d%%" % roundi(DraftCaps.PLATED * 100)), "capstone: Robot's text says its odds")
	var opened := {"Robot": 0, "Homestead": 0}
	var found := {"Robot": 0, "Homestead": 0}
	for who in opened:
		for i in 40:
			var op: Dictionary = cp.call(who)
			op.merge({"items": [who], "ups": {}}, true)
			op.draft.merge({"phase": "packs", "n": 1, "opts": [{"kind": "suit", "name": "metal", "cards": ["Glass", "Wire", "Steel"]}, {"cards": []}]}, true)
			DraftPacks.open_start_pack(op)
			opened[who] += op.ups.size()
			op.draft.merge({"nodes": [{"k": "card"}, {"k": "card"}], "queue": [0]}, true)
			DraftPath._open_prize(op)
			found[who] += op.draft.prize.shine.size()
	check(opened.Robot > 20 and opened.Robot < 65 and opened.Homestead == 0, "capstone: Robot, its starting cards too, about a third; nobody else's %s" % opened)
	check(found.Robot > 3 and found.Robot < 27 and found.Homestead == 0, "capstone: Robot, the board's cards too %s" % found)
	var home: Dictionary = cp.call("Homestead")
	var gh: String = plain_cards.filter(func(n): return row.call(n).stations.has("Greenhouse"))[0]
	home.items.append(gh)
	home.mat = [gh]
	var gh_pts: float = Mat.card(home, gh).points
	check(DraftCaps.grow(home) == [gh] and DraftCaps.grow(home).is_empty(), "capstone: Homestead, every card displayed grows, once a challenge")
	check(Mat.card(home, gh).points == gh_pts, "capstone: Homestead, the count's own score never has the growth")
	DraftCaps.after(home)
	home.ups = {gh: 1}
	check(Mat.card(home, gh).points == row.call(gh).points * 2 + 1 and gh_pts == row.call(gh).points, "capstone: Homestead, +1 for good after a challenge, never doubled by silver")
	var eco: Dictionary = cp.call("Ecosystem")
	var eco_t1: Array = plain_cards.filter(func(n): return Mat.is_tier1(row.call(n))).slice(0, 3)
	var eco_hi: String = plain_cards.filter(func(n): return not Mat.is_tier1(row.call(n)))[0]
	eco.hand = {"hand": eco_t1 + [eco_hi], "deck": [], "discards": [], "fresh": [], "tosses": 1}
	eco.items += eco_t1 + [eco_hi]
	eco.ups = {eco_hi: 1}
	var eco_was: Dictionary = Mat.score([row.call(eco_hi)], eco, {})
	Hand.discard(eco.hand, eco_t1 + [eco_hi], eco)
	var pile_pts := func() -> float: return eco.hand.discards.reduce(func(a, n): return a + Mat.card(eco, n).points, 0.0)
	var half := ceili(pile_pts.call() / 2.0)
	var eco_now := Mat.score([row.call(eco_hi)], eco, {})
	check(eco_now.base == eco_was.base + half and eco_now.mult == eco_was.mult and DraftCaps.sig(eco, [], []).label == "+%d" % half and half > row.call(eco_hi).points, "capstone: Ecosystem, the discard pile scores half its points, a silver card's too")
	eco.hand.discards.erase(eco_t1[0])
	check(DraftCaps.points(eco) == ceili(pile_pts.call() / 2.0) and DraftCaps.points(eco) < half, "capstone: Ecosystem, a card taken back no longer counts")
	var cake: Dictionary = cp.call("Fruit Cake")
	var needs_pantry: Array = Data.t("ITEM_TIER").keys().filter(func(n): return Catalog.mat_card(n) != null and Mat.direct_items(Catalog.mat_card(n)).size() >= 2 and Mat.direct_items(Catalog.mat_card(n)).all(func(i): return DraftCaps.PANTRY.has(i)))
	if not needs_pantry.is_empty():
		var pc: Dictionary = Catalog.mat_card(needs_pantry[0])
		check(Mat.is_complete(pc, [pc], 0, DraftCaps.pantry(cake)) and not Mat.is_complete(pc, [pc]), "capstone: Fruit Cake, Water, Sugar and Furnace always in recipes")
	var city: Dictionary = cp.call("Metropolis")
	var bld: String = Data.t("DRAFT_BUILDINGS")[0]
	city.items.append(bld)
	city.mat = [bld]
	city.elements = {}
	var paid := DraftCaps.rent(city)
	check(paid == [[bld, Mat.card(city, bld).pips]] and city.elements.values().reduce(func(a, n): return a + n, 0.0) == Mat.card(city, bld).pips.size() and DraftCaps.rent(city).is_empty(), "capstone: Metropolis, rent: every element on each building, once a challenge")
	_core_tests(cp, plain_cards)
	_gold_tests(cp)
	var cruise := range(400).filter(func(_i): return DraftPacks.rare_ok("Cruise Ship")).size()
	check(cruise > 80 and cruise < 200 and DraftPacks.rare_ok("Engine"), "draft: Cruise Ship offered at its own lower chance (35%), others always")
	var lean := {}
	for i in 300:
		var ls: Dictionary = cp.call("Fruit Cake")
		ls.draft.merge({"phase": "packs", "n": 4}, true)
		DraftPacks.offer_packs(ls)
		for o in ls.draft.opts:
			if o.kind == "station":
				lean[o.name] = lean.get(o.name, 0) + 1
	check(lean.get("The Bakery", 0) > lean.values().max() * 0.8, "packs: lean to the capstone's station (%s)" % lean)
	# Its button (F10 step 3): paid as before, then its action.
	var press := func(cap: String) -> Dictionary:
		var c: Dictionary = cp.call(cap)
		c.draft.phase = "check"
		c.mat = []
		c.capsOn = []  # none pressed yet this challenge
		c.hand = Hand.deal(c)
		c.elements = {}
		for su in Data.t("ITEM_SUIT_COST_TABLE")[cap]:
			c.elements[su] = c.elements.get(su, 0.0) + 1.0
		return c
	var fc: Dictionary = press.call("Fruit Cake")
	var baked: Dictionary = Catalog.mat_card(Data.t("ITEM_TIER").keys().filter(func(n): return Catalog.mat_card(n) != null and not Mat.is_capstone(Catalog.mat_card(n)) and Mat.direct_items(Catalog.mat_card(n)).size() == 2 and Mat.direct_items(Catalog.mat_card(n)).all(func(i): return Catalog.mat_card(i) != null))[0])
	var dish: Array = [baked] + Mat.direct_items(baked).map(func(i): return Catalog.mat_card(i))
	var plain_dish := Mat.score(dish, fc, {})
	check(DraftPay.activate(fc, "Fruit Cake") and not fc.draft.has("press") and Mat.score(dish, fc, {}).base >= plain_dish.base + baked.points and Mat.score([t1], fc, {}).base == Mat.score([t1], cp.call(""), {}).base, "capstone button: Fruit Cake, a complete recipe x3, not x2")
	var beat_pts := 0.0
	for b in MatCount.score_beats(dish, Mat.score(dish, fc, {})):
		beat_pts += b.points
	check(beat_pts == Mat.score(dish, fc, {}).base + Mat.score(dish, fc, {}).colBonus and plain_dish.completeNames.has(baked.name), "capstone button: Fruit Cake, the count shows it all")
	var rb: Dictionary = press.call("Robot")
	var silver: String = rb.items[0]
	rb.ups = {silver: 1}
	var rb_before: int = Mat.score([Mat.card(rb, silver)], rb, {}).mult
	check(DraftPay.activate(rb, "Robot") and Mat.score([Mat.card(rb, silver)], rb, {}).mult == rb_before + 1, "capstone button: Robot, +1 a silver card")
	var hm: Dictionary = press.call("Homestead")
	var hm_hand: Array = hm.hand.hand
	hm.hand.hand = []
	check(not DraftPay.can_activate(hm, "Homestead"), "capstone button: Homestead, nothing on the mat or in the hand: not pressed")
	hm.mat = [hm.items[0]]
	hm.hand.hand = [hm.items[1]]
	var hm_pts: float = Mat.card(hm, hm.items[1]).points
	check(DraftPay.activate(hm, "Homestead") and DraftCaps.press_cards(hm) == [hm.items[0], hm.items[1]] and DraftCaps.press_pick(hm, hm.items[1])
		and Mat.card(hm, hm.items[1]).points == hm_pts + 5 and not hm.draft.has("press"), "capstone button: Homestead, a card on the mat or in the hand +5 for good")
	hm.hand.hand = hm_hand
	var grown: String = hm.items[0]
	Draft.drop_card(hm, grown)
	check(not hm.grow.has(grown), "capstone button: Homestead's growth goes with the card")
	var ec: Dictionary = press.call("Ecosystem")
	check(Hand.discards(ec) == Hand.discards(cp.call("")) + 1 and int(ec.hand.tosses) == Hand.discards(ec), "capstone: Ecosystem, 1 more discard")
	var woods: Array = plain_cards.filter(func(n): return row.call(n).stations.has("Old Growth Forest"))
	woods.sort_custom(func(a, b): return int(Mat.is_tier1(row.call(a))) > int(Mat.is_tier1(row.call(b))))
	var shown_w: Array = [row.call(woods[0]), row.call(woods[1])]
	ec.hand.hand = woods.slice(2, 4)
	ec.hand.tosses = 0
	ec.hand.discards = []
	check(not DraftPay.can_activate(ec, "Ecosystem"), "capstone button: Ecosystem, no Forest card discarded, no discard left: not pressed")
	ec.hand.tosses = 2
	check(DraftPay.activate(ec, "Ecosystem") and not ec.draft.has("press"), "capstone button: Ecosystem, pressed before discarding")
	Hand.discard(ec.hand, [woods[2]], ec)
	var g3: Array = Mat.score(shown_w, ec, {}).combos.station.filter(func(x): return x.name == "Old Growth Forest")
	Hand.discard(ec.hand, [woods[3]], ec)
	var g4: Array = Mat.score(shown_w, ec, {}).combos.station.filter(func(x): return x.name == "Old Growth Forest")
	check(g3.size() == 1 and g4.size() == 1 and int(g3[0].k) == 3 and int(g4[0].k) == 4, "capstone button: Ecosystem, Forest cards discarded count in the display's combo, later ones too %s %s" % [g3, g4])
	ec.capsOn = []
	check(not Mat.score(shown_w, ec, {}).combos.station.any(func(x): return x.name == "Old Growth Forest" and int(x.k) > 2), "capstone button: Ecosystem, only while it's on")
	for i in 30:
		if Badges.offer(ec, "The Observatory").has("wormhole"):
			check(false, "badges: Wormhole offered to Ecosystem")
	var old_press := SaveUpgrade.upgrade({"mode": "draft", "saveVersion": 14, "draft": {"press": {"id": "Fruit Cake", "left": 2, "of": "Glass", "opts": []}}})
	check(not old_press.draft.has("press"), "save: a button's choice that's gone is dropped")
	var mt: Dictionary = press.call("Maglev Train")
	mt.items = mt.items + [t1.name]
	mt.hand = Hand.deal(mt)
	mt.hand.deck.append(t1.name)
	mt.hand.hand = mt.hand.hand.slice(0, 5)
	check(DraftPay.activate(mt, "Maglev Train") and mt.hand.hand.has(t1.name), "capstone button: Maglev Train, tier 1 cards drawn")
	var me: Dictionary = press.call("Metropolis")
	var me_slots: int = Mat.layout([], 0, Mat.mods(me)).kinds.count("full")
	check(DraftPay.activate(me, "Metropolis") and Mat.layout([], 0, Mat.mods(me)).kinds.count("full") == me_slots + 1, "capstone button: Metropolis, 1 extra slot")
	var ss: Dictionary = press.call("Space Station")
	ss.elements = {"earth": 2.0, "reactive": 1.0}
	check(not DraftPay.activate(ss, "Space Station") and not DraftPay.activate(ss, "Space Station", {"earth": 2}) and not DraftPay.activate(ss, "Space Station", {"metal": 3}) and ss.elements.size() == 2, "capstone button: Space Station, 3 elements it can pay, no fewer")
	check(DraftPay.activate(ss, "Space Station", {"earth": 2, "reactive": 1}) and ss.elements.is_empty() and DraftCaps.press_cards(ss).size() == 3 and DraftCaps.press_cards(ss).all(func(n): return Data.t("ITEM_TIER")[n] == "CREATION" and Catalog.mat_card(n).points <= 29), "capstone button: Space Station, 3 tier III cards to choose")
	var vis: String = DraftCaps.press_cards(ss)[0]
	check(DraftCaps.press_pick(ss, vis) and ss.mat == [vis] and not ss.items.has(vis) and Mat.on_mat(ss).any(func(c): return c.name == vis), "capstone button: Space Station, played at once, never the deck's")
	# Step 4: late-game cards once seen in Classic or Hard, whatever the capstone; element draws at random, no tier 1.
	var late_c: Array = Data.t("UNLOCKED_BY").keys().filter(func(n): return Data.t("UNLOCKED_BY")[n] == "Coral Reef")
	var lt: Dictionary = cp.call("Robot")
	check(not late_c.is_empty() and Catalog.item_open(lt, late_c[0]), "draft: a late-game card in the pool without its capstone")
	lt.unseen = ["Coral Reef"]
	check(not Catalog.item_open(lt, late_c[0]) and not DraftPacks.pool(lt, DraftPacks.PLAIN).has(late_c[0]), "draft: never seen in Classic or Hard: left out")
	var dr: Dictionary = cp.call("")
	dr.hand = Hand.deal(dr)
	dr.hand.deck.append(t1.name)
	check(Hand.suit_cards(dr.hand, "metal", dr).all(func(n): return not Mat.is_tier1(Mat.card(dr, n))), "draft: an element never draws a tier 1 card")


## The gold capstones (BALANCE.md "Blueprints"): each one's goal, its stronger ability, the x2 once.
func _gold_tests(cp: Callable) -> void:
	var row := func(n): return Catalog.mat_card(n)
	var shown := func(cap: String, on := true, gone := 0) -> Dictionary:  # its set on the display, all but `gone` cards
		var c: Dictionary = cp.call(cap)
		var need: Array = DraftCaps.goal(cap).slice(gone)
		c.items = [cap] + need
		c.draft.phase = "check"
		c.merge({"mat": need.duplicate(), "matPlays": [], "elements": {}, "capsOn": [cap] if on else [], "hand": {"hand": [], "deck": [], "discards": [], "tosses": 1}}, true)
		return c
	var total := func(s: Dictionary) -> float: return Mat.score(Mat.on_mat(s), s, {}).total
	for cap in Data.t("DRAFT_CAPS"):
		var g: Dictionary = shown.call(cap, false)
		check(DraftCaps.goal(cap).size() >= 4 and Mat.pack(Mat.on_mat(g), 3, Mat.mods(g)).overflow.is_empty(), "gold: %s, its whole recipe fits a display" % cap)
		check(not DraftCaps.is_gold(shown.call(cap, true, 1)) and DraftCaps.is_gold(g), "gold: %s, only with the whole recipe" % cap)
		check(Data.t("DRAFT_CAPS")[cap].has("gold") and DraftCaps.ability(cap, DraftCaps.gold_kind(cap), true) != DraftCaps.ability(cap, DraftCaps.gold_kind(cap)), "gold: %s, its text" % cap)
		var plain_total: float = total.call(g)
		check(not DraftCaps.doubles(g) and Mat.look(g, cap) == 0, "gold: %s, no x2 with the button off" % cap)
		g.capsOn = [cap]
		var sc := Mat.score(Mat.on_mat(g), g, {})
		check(sc.goldX == 2 and sc.total == Util.js_round((sc.base + sc.colBonus) * sc.mult * sc.orderMult * 2) and sc.total >= 2 * plain_total, "gold: %s, x2 with its button on" % cap)
		check(DraftCaps.turn_gold(g) and not DraftCaps.turn_gold(g) and total.call(g) == sc.total, "gold: %s, turning it at the count leaves the score" % cap)
		DraftCaps.after(g)
		check(not Mat.score(Mat.on_mat(g), g, {}).has("goldX"), "gold: %s, the x2 once a run" % cap)
		g.mat = []
		check(DraftCaps.is_gold(g) and Mat.look(g, cap) == Draft.GOLD and Mat.level(g, cap) == 0 and not DraftCaps.in_goal(g, DraftCaps.goal(cap)[0]), "gold: %s, for the rest of the run, its recipe unmarked" % cap)
	var cake: Dictionary = shown.call("Fruit Cake")
	cake.mat = cake.mat.filter(func(n): return n != "Sugar" and n != "Furnace")
	check(DraftCaps.is_gold(cake), "gold: Fruit Cake, its Sugar and Furnace always there")
	var late: Dictionary = shown.call("Robot", false)
	DraftCaps.after(late)
	late.capsOn = ["Robot"]
	check(DraftCaps.doubles(late), "gold: turned with the button off, the x2 still to come")
	var beats := MatCount.all_beats(late, {})
	var pts: float = beats.reduce(func(a, b): return a + b.points, 0.0)
	var mult: float = beats.reduce(func(a, b): return a + b.mult, 1.0)
	var lsc := Mat.score(Mat.on_mat(late), late, {})
	check(is_equal_approx(pts * mult * lsc.orderMult, lsc.total), "gold: the count's beats reach the x2 score")
	# Each stronger ability, gold and not.
	var pair := func(cap: String, more := {}) -> Array:
		return [false, true].map(func(gold):
			var c: Dictionary = shown.call(cap, true, 1)
			c.merge(more.duplicate(true), true)
			if gold:
				c.draft.gold = 1
			return c)
	var mults := func(p: Array) -> Array: return p.map(func(c): return DraftCaps.mult(c, Mat.on_mat(c)))
	var reef: Array = mults.call(pair.call("Coral Reef"))
	check(reef[0] > 0 and reef[1] == 2 * reef[0], "gold: Coral Reef, +2 a Water card %s" % [reef])
	var need: Array = DraftCaps.goal("Robot").slice(1)
	check(mults.call(pair.call("Robot", {"ups": {need[0]: 1, need[1]: 2}})) == [3, 6], "gold: Robot, +2 a silver card, +4 a gold one")
	check(pair.call("Homestead").map(func(c): return DraftCaps.grows_by(c)) == [1, 2], "gold: Homestead, +2 a card")
	var pile: Array = pair.call("Ecosystem", {"hand": {"hand": [], "deck": [], "discards": ["Glass", "Wire"], "tosses": 0}}).map(func(c): return DraftCaps.points(c))
	check(pile[1] == row.call("Glass").points + row.call("Wire").points and pile[0] == ceili(pile[1] / 2.0), "gold: Ecosystem, the discard pile's whole points %s" % [pile])
	check(pair.call("Fruit Cake").map(func(c): return DraftCaps.recipe_x(c)) == [3, 4], "gold: Fruit Cake, x4")
	var slots: Array = pair.call("Metropolis").map(func(c): return Mat.layout([], 3, Mat.mods(c)).kinds.count("full"))
	check(slots == [9, 10], "gold: Metropolis, 2 more slots %s" % [slots])
	var lot: Dictionary = pair.call("Metropolis")[1]
	lot.draft.badges = ["corner_lot"]
	check(Mat.layout([], 3, Mat.mods(lot)).kinds.count("full") == 11, "gold: Metropolis with Corner Lot, 3 more slots")
	var t1s: Array = Data.t("ITEM_TIER").keys().filter(func(n): return row.call(n) != null and Mat.is_tier1(row.call(n)))
	var drawn: Array = pair.call("Maglev Train", {"capsOn": [], "elements": DraftPay.cap_price("Maglev Train"), "hand": {"hand": [], "deck": t1s.slice(0, 7), "discards": [], "tosses": 1}}).map(func(c):
		DraftPay.activate(c, "Maglev Train")
		return c.hand.hand.size())
	check(drawn == [3, 5], "gold: Maglev Train, 5 cards drawn %s" % [drawn])
	var levels := []
	for c in pair.call("Space Station", {"capsOn": [], "mat": [], "elements": {"earth": 3.0}}):
		DraftPay.activate(c, "Space Station", {"earth": 3})
		var v: String = DraftCaps.press_cards(c)[0]
		DraftCaps.press_pick(c, v)
		levels.append(Mat.level(c, v))
		check(Mat.on_mat(c)[0].points == row.call(v).points * (1 + levels[-1]), "gold: Space Station, its card's points")
		DraftCaps.after(c)
		levels.append(Mat.level(c, v))
	check(levels == [0, 0, 1, 0], "gold: Space Station, its card silver, this challenge only %s" % [levels])


## Every turn's challenge, from the run's seed (MECHANICS.md "F14").
func _challenge_tests() -> void:
	var at := func(seed: int, k: int, i: int, more := {}) -> Dictionary:
		var s := {"mode": "draft", "visits": Draft.round_of(9), "items": ["Glass"], "lastTopStation": "The City", "draft": {"n": 9, "seed": seed, "stop": k, "rounds": [{"s": 1}] + range(i).map(func(_x): return {})}}
		return DraftChallenges.between(s.merged(more, true))
	var seen := {}
	var early := {}
	var late := {}
	var twice := 0
	for seed in 60:
		var stations := DraftChallenges._stations(seed)
		check(stations.size() == 7 and stations.slice(0, 3).all(func(id): return DraftChallenges.GENTLE.has(id)) and stations.slice(3).all(func(id): return DraftChallenges.MIXED.has(id))
			and range(7).all(func(i): return stations.find(stations[i]) == i), "challenges: 7 stations, gentle ones first, none twice")
		for id in stations:
			seen[id] = seen.get(id, 0) + 1
		for k in 7:
			var leg := range(3).map(func(i): return at.call(seed, k, i).id)
			twice += int(leg[0] == leg[1] or leg[1] == leg[2] or leg[0] == leg[2] or leg.has(stations[k]))
			for id in leg:
				seen[id] = seen.get(id, 0) + 1
			var kind := func(id): return Orders.KINDS[id][0] if Orders.KINDS[id][0] == "request" else Orders.KINDS[id][1]
			early[kind.call(leg[0])] = early.get(kind.call(leg[0]), 0) + 1
			late[kind.call(leg[2])] = late.get(kind.call(leg[2]), 0) + 1
	check(twice == 0, "challenges: none twice in a stretch, nor the station's own")
	check(early.request > late.request and late.hard > 2 * early.get("hard", 0) and late.hard > late.request, "challenges: requests right after a station, hard ones before the next: %s, %s" % [early, late])
	var counts: Array = seen.values()
	check(seen.size() == 21 and counts.max() < 4 * counts.min(), "challenges: every type, about as often: %s" % seen)
	check(at.call(5, 2, 1).hash() == at.call(5, 2, 1, {"items": ["Wire", "Steel"], "matPlays": [], "elements": {"earth": 3.0}}).hash(), "challenges: never the player's cards")
	check(range(12).all(func(i): return Orders.KINDS.has(at.call(5, 6, i).id)), "challenges: a long stretch still has one a turn")
	var o: Dictionary = at.call(5, 2, 1)
	var s := {"mode": "draft", "visits": Draft.round_of(9), "items": ["Glass"], "draft": {"n": 9, "seed": 5, "stop": 2, "rounds": [{"s": 1}, {}]}}
	check(range(10).all(func(_i): return Orders.draw(s, int(s.visits), o).id != o.id), "challenges: a Reroll is another")


## Ghost Race (MECHANICS.md "F12", "F14"): a finished run is a ghost; racing it is the same run, on its challenges, against its displays.
## Merge Mode (DraftMerge): what it never offers, merging, scoring, undo, and the ordinary mode left alone.
func _merge_tests() -> void:
	var keep_auto := Progress.autosave
	Progress.autosave = false
	var off: Dictionary = Data.t("DRAFT_MERGE").off
	for i in 30:
		Game.start_draft({}, true)
		check(Game.state.draft.opts.size() == 3 and not Game.state.draft.opts.any(off.caps.has), "merge: no silver and gold capstone to choose")
	var s := Game.state
	s.draft.opts[0] = "Coral Reef"
	Draft.begin(s, "Coral Reef")
	for i in DraftPacks.START:
		DraftPacks.open_start_pack(s)
	check(DraftMerge.on(s) and s.get("ups", {}).is_empty(), "merge: its own mode, plain cards")
	check(not Badges.open_to(s).any(func(b): return off.badges.has(b.id)) and not DraftGalactic.usable(s, "lucky_star"), "merge: no silver and gold badges, no Lucky Star")
	check(not Draft.can_take(s, s.items[1]) and DraftPacks.roll_shine(s, Data.t("ITEM_TIER").keys()).is_empty(), "merge: no card twice, none comes silver")
	s.items = ["Coral Reef", "Sand", "Limestone", "Wire", "Battery", "Clock", "Water", "Magnet"]
	s.draft.phase = "shop"
	check(DraftShop.craftable(s, true).is_empty(), "merge: nothing to upgrade")
	s.draft.phase = "check"
	s.merge({"mat": [], "matPlays": [], "elements": {}, "capsOn": [], "order": null, "demoStage": 3, "hand": {"hand": ["Sand", "Limestone", "Wire", "Battery", "Clock"], "deck": ["Water", "Magnet"], "discards": [], "tosses": 1, "pulls": 1}}, true)
	s.draft.badges = ["family_recipe"]
	s.draft.erase("rival")
	var total := func() -> float: return Mat.score(Mat.on_mat(s), s, {}).total
	var names := func() -> Array: return DraftMerge.options(s).map(func(r): return r.name)
	check(Hand.play(s.hand, s, ["Sand", "Limestone"]) == "" and names.call() == ["Glass"], "merge: Glass from its 2 parts")
	check(total.call() == Mat.card(s, "Sand").points + Mat.card(s, "Limestone").points, "merge: nothing for an item that isn't there")
	var before: float = total.call()
	var deck: Array = s.items.duplicate()
	check(not DraftMerge.merge(s, "Clock") and DraftMerge.merge(s, "Glass"), "merge: only what the display has the parts of")
	check(s.mat == ["Glass"] and s.items == deck and s.matPlays.size() == 1, "merge: the parts gone from the display, the deck and the plays as they were")
	check(total.call() == Catalog.mat_card("Glass").points * int(Data.t("DRAFT_MERGE").x) * 3, "merge: x3, and a complete recipe to Family Recipe (+2)")
	check(DraftMerge.can_undo(s) and DraftMerge.undo(s) and s.mat == ["Sand", "Limestone"] and total.call() == before, "merge: undone")
	DraftMerge.merge(s, "Glass")
	check(Hand.play(s.hand, s, ["Wire", "Battery"]) == "" and not DraftMerge.can_undo(s) and not DraftMerge.undo(s), "merge: no undo once another play is made")
	var two: Array = names.call()
	two.sort()
	check(two == ["Clock", "Light Bulb", "Solar Panel"], "merge: a merged item is a part too, three to choose from")
	check(DraftMerge.merge(s, "Clock") and s.mat == ["Clock"] and DraftMerge.made(s) == ["Clock"] and names.call().is_empty(), "merge: into a bigger one")
	check(DraftMerge.used(s).size() == 5 and not Hand.fits(s, ["Clock"]) and Hand.fits(s, ["Water"]), "merge: the deck's own Clock can't join it")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(s))
	check(Mat.score(Mat.on_mat(saved), saved, {}).total == total.call() and DraftMerge.undo(saved) and saved.mat.size() == 3, "merge: the same after a relaunch")
	# A full display: not over while something can be merged, or taken back.
	s.draft.merges = []
	s.merge({"demoStage": 0, "mat": ["Sand", "Limestone", "Tree", "Tools", "Bridge"], "matPlays": [[]], "hand": {"hand": ["Farm"], "deck": [], "discards": [], "tosses": 0, "pulls": 0}}, true)
	while Hand.fits(s, ["Farm"]):
		s.mat.append(["Canoe", "Deer", "Building"].filter(func(n): return not s.mat.has(n))[0])
	check(not Hand.mat_full(s.hand, s), "merge: a full display with parts to merge isn't the end")
	s.mat = s.mat.filter(func(n): return not n in ["Sand", "Tools"])
	check(DraftMerge.options(s).is_empty() == Hand.mat_full(s.hand, s) or Hand.fits(s, ["Farm"]), "merge: then it is")
	Hand.deal(s)
	check(s.draft.merges.is_empty() and s.mat.is_empty(), "merge: every challenge starts with none")
	s.merge({"ended": true}, true)
	check(not DraftRace.can_keep(s), "merge: never a ghost")
	Game.start_draft()
	s = Game.state
	s.items = ["Coral Reef", "Sand", "Limestone"]
	s.draft.cap = "Coral Reef"
	s.merge({"mat": ["Sand", "Limestone"], "matPlays": [], "hand": {"hand": [], "deck": [], "discards": []}}, true)
	check(not DraftMerge.on(s) and DraftMerge.options(s).is_empty() and Mat.score(Mat.on_mat(s), s, {}).recipes.size() == 1, "merge: the ordinary mode as it was")
	Progress.autosave = keep_auto


func _race_tests() -> void:
	var keep_auto := Progress.autosave
	Progress.autosave = false
	Game.start_draft()
	var s := Game.state
	s.draft.opts = ["Coral Reef", "Robot", "Homestead"]
	Draft.begin(s, "Coral Reef")
	for i in DraftPacks.START:
		Game.draft_do(DraftPacks.open_start_pack)
	check(not DraftRace.on(s) and DraftStations.rival(s, int(s.visits)) != null, "ghost: a run as any, its opening station")
	Draft.welcome(s)
	DraftPay.gather(s, "The Ocean")
	Game.start_draft_check()
	var first = Orders.current(s)
	Game.finish_draft_check()
	check(s.draft.rounds.size() == 1 and s.draft.rounds[0].s == 1 and s.draft.rounds[0].o.id == first.id, "ghost: its first round kept, a station's, its challenge with it")
	Draft.advance(s)
	Game.start_draft_check()
	var second = Orders.current(s)
	check(second != null, "draft: a challenge every turn")
	Game.finish_draft_check()
	check(not s.draft.rounds[1].has("s") and s.draft.rounds[1].o.id == second.id and not DraftRace.can_keep(s), "ghost: the next one, not a station's; no ghost of an unfinished run")
	s.draft.merge({"stop": DraftPath.STATIONS - 1, "leg": {"from": 0.0, "to": 0.0}, "phase": "map"}, true)
	Draft.advance(s)
	check(s.ended and s.draft.won and DraftRace.can_keep(s) and not DraftRace.can_keep(s.merged({"dev": true})) and s.draft.rounds[-1].a == DraftPath.STATIONS, "ghost: at the finish, the run can be one")
	Progress.record_history()
	var g: Dictionary = GhostCodes.clean(JSON.parse_string(JSON.stringify(Progress.history[0].ghost)))
	check(Progress.all_ghosts().has(Progress.history[0].ghost) and g.stations == [1] and g.rounds.size() == 2 and g.seed == int(s.draft.seed) and g.cap == "Coral Reef", "ghost: in History and the ghosts to race; the same once sent and fetched")
	Progress.history.pop_front()
	# Racing it: the same challenges, its displays, a station lost to it gives no more than a lost one.
	Game.start_draft(g)
	var r := Game.state
	r.draft.opts = ["Robot"]
	Draft.begin(r, "Robot")
	for i in DraftPacks.START:
		Game.draft_do(DraftPacks.open_start_pack)
	var foe = DraftStations.rival(r, int(r.visits))
	check(DraftRace.on(r) and foe.nick == g.nick and foe.order.id == first.id and foe.has("ghost"), "race: the ghost's display at the opening station, on its challenge")
	Draft.welcome(r)
	DraftPay.gather(r, "The Ocean")
	Game.start_draft_check()
	g.rounds[0].q = 1e9
	r.draft.rival.score = 1e9
	Game.finish_draft_check()
	check(not Draft.phase(r) in ["badges", "cards"] and int(r.draft.n) == 2, "race: a station lost to the ghost gives no badge or cards (the user, 2026-12-21)")
	r.draft.merge({"phase": "ready", "opts": []}, true)
	r.draft.erase("unmapped")
	Game.start_draft_check()
	check(Orders.current(r).id == second.id and str(Orders.current(r).p) == str(second.p) and DraftRace.foe(r).score == g.rounds[1].q, "race: the next turn the ghost's challenge and display")
	check(Orders.draw(r, int(r.visits), Orders.current(r)) == null, "race: no Reroll, both have the same")
	var long := {"nick": "Brave Otter", "cap": "Coral Reef", "seed": 5, "v": DraftRace.FORMAT, "deck": ["Glass"], "stations": [1, 4], "rounds": range(6).map(func(i): return {"m": ["Glass", "Bogus"], "q": 10.0 * (i + 1), "b": [], "a": i / 3.0})}
	check(DraftRace.round_at(long, 0, -1) == 1 and DraftRace.round_at(long, 0, 1) == 3 and DraftRace.round_at(long, 0, 2) == 0 and DraftRace.round_at(long, 1, -1) == 4 and DraftRace.round_at(long, 1, 1) == 6 and DraftRace.round_at(long, 1, 2) == 0 and DraftRace.round_at(long, 2, -1) == 0,
		"race: the ghost's round at each place of the board")
	Game.start_draft(long)
	r = Game.state
	r.draft.merge({"n": 5, "stop": 1, "rounds": [{"s": 1}, {}, {}, {"s": 1}], "phase": "stations"}, true)
	Draft.set_round(r)
	DraftStations.offer_stations(r)
	check(r.draft.opts.size() == 3 and r.draft.rivals.is_empty() and DraftStations.choose_station(r, r.draft.opts[1]) and DraftRace.foe(r).cards == ["Glass"] and DraftStations.rival(r, int(r.visits)).score == 50.0,
		"race: the station still chosen; a stretch the ghost hadn't: its display of the same round, real cards only")
	var at_end := func(k: int, mine: float, done: bool) -> Dictionary:
		var short := long.merged({"rounds": [{"m": [], "q": 50.0, "b": [], "a": 1.0}, {"m": [], "q": 60.0, "b": [], "a": 7.0}], "stations": [1]}, true)
		Game.start_draft(short)
		var e := Game.state
		e.draft.rounds = range(k).map(func(i): return {"q": 0.0})
		e.checkLog = [{"v": Draft.round_of(1), "q": mine}]
		e.draft.merge({"n": k + 1, "phase": "map", "stop": DraftPath.STATIONS - 1 if done else 0, "leg": {"from": 0.0, "to": 0.0 if done else 9999.0}}, true)
		Draft.advance(e)
		return e
	check(DraftRace.ghost_at(long, 4) == 1.0 and DraftRace.ghost_quarks(long, 2) == 30.0, "race: the ghost's bar and Quarks by round")
	var lost: Dictionary = at_end.call(2, 0, false)
	check(lost.ended and not lost.draft.won and lost.draft.race.result == "lost" and not DraftRace.can_keep(lost), "race: the ghost finished first: lost, no ghost")
	var won: Dictionary = at_end.call(1, 0, true)
	check(won.ended and won.draft.won and won.draft.race.result == "won" and won.draft.rounds[0].a == DraftPath.STATIONS and DraftRace.can_keep(won), "race: finished first: won, a ghost too")
	check(at_end.call(2, 110, true).draft.race.result == "tie" and at_end.call(2, 111, true).draft.race.result == "won" and at_end.call(2, 109, true).draft.race.result == "lost", "race: the same round: more Quarks wins, the same a tie")
	# A ghost from outside: only listed nicknames, real cards and badges get in.
	var raw := {"nick": "Brave Otter", "cap": "Coral Reef", "seed": 5.0, "v": 2.0, "stations": [1.0], "deck": ["Glass", "<b>hi</b>"], "rounds": [{"m": ["Glass", "Bogus", 3], "q": 50.0, "b": ["nope"], "u": {"Glass": 9, "X": 1}, "k": {"Glass": "x"}}]}
	var c := GhostCodes.clean(raw)
	check(c.nick == "Brave Otter" and c.seed == 5 and c.deck == ["Glass"] and c.rounds[0].m == ["Glass"] and c.rounds[0].b.is_empty() and c.rounds[0].u == {"Glass": Draft.GOLD} and not c.rounds[0].has("k") and c.quarks == 50.0,
		"race: a loaded ghost is cleaned")
	check([{"nick": "Rude Word"}, {"cap": "Glass"}, {"rounds": []}, {"v": 1}, {"stations": [2]}, {"stations": [9]}].all(func(bad): return GhostCodes.clean(raw.merged(bad, true)).is_empty()) and GhostCodes.clean("x").is_empty(),
		"race: not a ghost, or an older one: refused")
	# Marks and challenges kept, unknown ones dropped; Mirrors as their card.
	var gk := GhostCodes.clean(raw.merged({"rounds": [{"m": ["Glass"], "q": 5.0, "k": {"Glass": "meteorite", "Glass2": "x"}, "o": {"id": "drought", "p": "metal"}},
		{"m": [], "q": 1.0, "o": {"id": "drought", "p": "<b>"}}, {"m": [], "q": 1.0, "o": {"id": "trendShift", "p": "The City"}}]}, true))
	check(gk.rounds[0].k == {"Glass": "meteorite"} and gk.rounds[0].o == {"id": "drought", "p": "metal"} and not gk.rounds[1].has("o") and gk.rounds[2].o.p == "The City",
		"race: a loaded ghost keeps its marks and challenges, unknown ones dropped")
	Game.start_draft()
	var mr: Dictionary = Game.state
	mr.mirrors = {"Mirror": "Glass"}
	mr.items = ["Glass", "Mirror"]
	mr.mat = ["Mirror"]
	mr.ups = {"Mirror": 1}
	DraftRace.record(mr, 10.0)
	check(mr.draft.rounds[-1].m == ["Glass"] and mr.draft.rounds[-1].u == {"Glass": 1} and DraftRace.to_ghost(mr).deck == ["Glass", "Glass"], "race: a Mirror recorded as the card it copies")
	GhostCodes._built = null
	check(GhostCodes.built_in().all(func(b): return b.builtin and b.nick != ""), "race: the built-in ghosts load, cleaned")
	Progress.autosave = keep_auto


## Duel Mode's rules, and robot against robot.
func _duel_tests() -> void:
	var g := Duel.fresh()
	var ages: Array = [g.river + g.deck] + g.decks
	check(range(3).all(func(k): return ages[k].all(func(n): return Catalog.mat_card(n).tier == Duel.TIERS[k])) and Duel.fresh().river != g.river, "duel: an age a tier, each shuffled")
	var all: Array = ages[0] + ages[1] + ages[2]
	var twos_n: int = ages[1].size()
	check(g.river.size() == 5 and all.size() == Data.t("MAT_CARDS").filter(func(c): return not Mat.is_capstone(c)).size() and all.all(func(n): return all.count(n) == 1), "duel: every item but the capstones once")
	check(g.offer.size() == 3 and not Duel.can_finish(g.sides[0]), "duel: 3 capstones to choose from")
	Duel.choose(g, "Robot")
	check(g.offer.is_empty() and g.sides[0].cap == "Robot" and g.sides[1].cap in Data.t("DUEL").caps and g.sides[1].cap != "Robot", "duel: chosen, the robot has another")
	g.sides[1].cap = ""
	var L := Mat.layout([], Duel.STAGE, Mat.mods(g.sides[0]))
	check(L.kinds.size() == 8 and L.kinds.all(func(k): return k == "full"), "duel: 8 full slots")
	g.river = ["Sand", "Limestone", "Wire", "Battery", ""]
	g.deck = ["Rocket", "Car", "Clock"]
	check(Duel.take(g, 0) and g.sides[0].mat == ["Sand"] and Duel.card(g, 0) == "Clock" and g.turn == Duel.ROBOT, "duel: taken, the deck fills the gap, the other's turn")
	check(not Duel.take(g, 4), "duel: nothing in a gap")
	Duel.pass_turn(g)
	check(Duel.opens(g.sides[0], "Limestone") and not Duel.opens(g.sides[0], "Wire"), "duel: what makes something to merge")
	Duel.take(g, 1)
	g.turn = Duel.YOU
	check(Duel.robot_step(g) == {"merge": "Glass"}, "duel: the robot merges what adds points")
	check(Duel.merge(g, "Glass") and Duel.score(g.sides[0]).total == Catalog.mat_card("Glass").points * int(Data.t("DRAFT_MERGE").x), "duel: x3 as in Merge Mode")
	check(g.turn == Duel.ROBOT and g.deck == ["Rocket"] and not g.river.has("Sand"), "duel: a merge is the whole turn, its parts gone")
	Duel.pass_turn(g)
	check(Duel.can_act(g) and not g.over, "duel: one pass isn't the end")
	Duel.pass_turn(g)
	check(g.over and not Duel.take(g, 2) and g.stars == [1, 0] and not Duel.done(g), "duel: two passes in a row end the age, the higher score wins its star")
	g.sides[0].mat = ["Light Bulb", "Rocket"]
	g.sides[0].mana = {"wild": 1, "reactive": 1}
	Duel.next_age(g)
	check(g.age == 2 and g.turn == Duel.ROBOT and not g.over and g.sides.all(func(x): return x.mat.is_empty()) and g.stars == [1, 0] and g.sides[0].cap == "Robot", "duel: the next age, the displays cleared, the other starts")
	check((g.river + g.deck).size() == twos_n and Catalog.mat_card(g.river[0]).tier == Duel.TIERS[1] and g.decks.size() == 1, "duel: tier 2 from its first card")
	check(g.sides[0].mana == {"wild": 1, "reactive": 3, "metal": 1} and g.sides[1].mana == {"wild": 0}, "duel: every element is carried over, the display's added")
	Duel.pass_turn(g)
	Duel.pass_turn(g)
	check(g.over and g.stars == [1, 0] and not Duel.done(g) and g.last == -1, "duel: a tie is nobody's age")
	Duel.next_age(g)
	g.sides[1].mat = ["Clock"]
	g.stars = [2, 0]
	Duel.pass_turn(g)
	Duel.pass_turn(g)
	check(Duel.done(g) and g.stars == [2, 2] and Duel.champion(g) == Duel.ROBOT, "duel: the last age gives 2, and settles as many stars each")
	g.stars[0] = 3
	check(Duel.champion(g) == Duel.YOU, "duel: the most stars win")
	# Crafting: an item of an earlier age, for carried elements.
	g = Duel.fresh()
	Duel.choose(g, "Robot")
	g.sides[0].mana = {"wild": 1, "metal": 2, "earth": 1}
	check(not Duel.can_craft(g, "Clay"), "duel: no crafting in the first age")
	Duel.next_age(g)
	g.turn = Duel.YOU
	check(Duel.price("Clay") == ["any"] and Duel.pay(g.sides[0], "Clay") == ["metal"] and not Duel.can_craft(g, "Light Bulb"), "duel: tier 1 for 1 of any, a wild one last; none of its own age")
	check(Duel.craft(g, "Clay") and g.sides[0].had == ["Clay"] and g.sides[0].mat.is_empty() and g.sides[0].mana == {"wild": 1, "metal": 1, "earth": 1} and g.turn == Duel.ROBOT, "duel: crafted into the inventory alone, the whole turn")
	Duel.next_age(g)
	check(Duel.price("Light Bulb") == ["reactive", "any"] and Duel.pay(g.sides[0], "Light Bulb").has("wild") and Duel.pay(g.sides[1], "Light Bulb").is_empty(), "duel: tier 2 for its own and any other")
	g.turn = Duel.YOU
	check(not Duel.can_craft(g, "Clay") and Duel.can_craft(g, "Light Bulb"), "duel: not what's there already")
	# The goals.
	var me: Dictionary = g.sides[0]
	var want := Duel.wants(me)
	var late := {"age": 2, "sides": [me, me]}
	var gone := Duel.missed(late, 0)
	check(gone.all(func(n): return Catalog.mat_card(n).tier == Duel.TIERS[0] and not me.had.has(n)) and want.has(gone[0]) and Duel.missed({"age": 1, "sides": [me, me]}, 0).is_empty(), "duel: the missed items are the earlier ages', what the goals want first")
	check(want["Computer"] == [1, "Robot"] and want["Microchip"][0] == 2 and not want.has("Clay"), "duel: what a capstone still wants, down to its parts' parts")
	me.pin = "Museum"
	check(Duel.wants(me)["Museum"] == [1, "Museum"], "duel: a pinned item too")
	me.had = Duel.parts("Robot") + ["Sand", "Limestone", "Wire", "Battery"]
	var rows := Duel.choices(me)
	check(rows[0].name == "Robot" and Duel.merge(g, "Robot") and me.capped and g.stars[0] == 1 and me.mat.is_empty() and g.turn == Duel.ROBOT, "duel: the capstone finished, a star, no place taken")
	check(not Duel.can_finish(me) and Duel.wants(me).values().all(func(v): return v[1] == "Museum"), "duel: once")
	me.pin = "Clock"
	g.turn = Duel.YOU
	me.had += ["Glass"]
	check(Duel.choices(me)[0].name == "Clock" and Duel.merge(g, "Clock") and me.pin == "", "duel: what a goal wants is listed first; made, the pin goes")
	check(Data.t("DUEL").caps.all(func(n): return Duel.parts(n).size() >= 4), "duel: its capstones are there")
	# Breaking down: a wild element, spent on what's missing; the others aren't.
	g = Duel.fresh()
	g.river = ["Sand", "Light Bulb", "Pretzel", "Car", "Wire"]
	g.deck = ["Clay", "Water"]
	check(not Duel.can_take(g.sides[0], "Light Bulb") and Duel.break_down(g, 0) and g.sides[0].mana.wild == 1 and g.river[0] == "Water" and g.turn == Duel.ROBOT, "duel: broken down, a wild element, the whole turn")
	g.turn = Duel.YOU
	check(Duel.can_take(g.sides[0], "Light Bulb") and not Duel.can_take(g.sides[0], "Pretzel"), "duel: a wild element stands in for one")
	check(Duel.take(g, 1) and g.sides[0].mana.wild == 0 and Duel.missing(g.sides[0], "Pretzel") == ["reactive"], "duel: and is spent, one of two there now")
	g.turn = Duel.YOU
	g.sides[0].mana.reactive = 1
	check(Duel.take(g, 2) and g.sides[0].mana == {"wild": 0, "reactive": 1}, "duel: carried elements aren't spent")
	g.turn = Duel.YOU
	g.sides[0].mat = Data.t("MAT_CARDS").filter(func(c): return c.tier == "CREATION").map(func(c): return c.name).filter(func(n): return not g.river.has(n)).slice(0, 8)
	check(not Duel.can_break(g) and not Duel.break_down(g, 0), "duel: a full display can't go on gathering")
	# The inventory: what was played or made is a part for any later item, stays there, and can't be made again.
	g = Duel.fresh()
	g.river = ["Sand", "Limestone", "Clay", "Bone", "Yeast"]
	g.deck = ["Car", "Wire", "Battery"]
	Duel.take(g, 0)
	g.turn = Duel.YOU
	Duel.take(g, 1)
	g.turn = Duel.YOU
	Duel.merge(g, "Glass")
	check(g.sides[0].had == ["Sand", "Limestone", "Glass"] and g.sides[1].had == [], "duel: played or made, it's in the inventory, each player's own")
	Duel.pass_turn(g)
	Duel.pass_turn(g)
	Duel.next_age(g)
	g.turn = Duel.YOU
	check(g.sides[0].had.size() == 3 and DraftMerge.options(g.sides[0]).is_empty(), "duel: kept for the next age, what's there isn't made again")
	g.sides[0].had += ["Wire", "Battery"]
	check(Duel.merge(g, "Clock") and g.sides[0].mat == ["Clock"] and g.sides[0].had.has("Wire") and g.sides[0].had.has("Clock"), "duel: made of inventory cards alone, they stay there")
	g.turn = Duel.YOU
	g.sides[0].mat = ["Bone", "Wire"]
	check(Duel.merge(g, "Solar Panel") and g.sides[0].mat == ["Bone", "Solar Panel"], "duel: a part on the display leaves it, the rest come from the inventory")
	var base: Dictionary = Duel.fresh().sides[0]
	var need := func(n: String) -> Array: return Catalog.mat_card(n).pips
	var twos: Array = Data.t("MAT_CARDS").filter(func(c): return c.tier == "CREATION" and c.pips.size() == 2).map(func(c): return c.name)
	check(twos.all(func(n): return Duel.missing(base, n) == need.call(n) and not Duel.can_take(base, n)), "duel: nothing with elements onto an empty display")
	check(Data.t("MAT_CARDS").all(func(c): return c.tier != "MATERIAL" or Duel.can_take(base, c.name)), "duel: tier 1 needs none")
	var one: String = need.call("Light Bulb")[0]
	var twice: Array = twos.filter(func(n): return need.call(n) == [one, one])
	base.mat = ["Light Bulb"]
	check(twice.all(func(n): return Duel.missing(base, n) == [one]) and not twice.is_empty(), "duel: two of an element need two on the display")
	# An item merged, merged on, then made again: it still scores as merged.
	var s: Dictionary = Duel.fresh().sides[1]
	s.draft.merges = [{"item": "Glass", "parts": ["Sand"], "was": [], "plays": 0}, {"item": "Clock", "parts": ["Glass"], "was": [], "plays": 0}, {"item": "Glass", "parts": ["Limestone"], "was": [], "plays": 0}]
	check(DraftMerge.made(s) == ["Clock", "Glass"], "merge: made twice, the second counts")
	for n in 4:
		g = Duel.fresh()
		Duel.choose(g, g.offer[0])
		while true:
			var steps := 0
			while not g.over and steps < 400:
				steps += 1
				var step := Duel.robot_step(g)
				if step.has("merge"):
					check(Duel.merge(g, step.merge), "duel: the robot's merge is allowed")
				elif step.has("take"):
					check(Duel.take(g, step.take), "duel: the robot's card is allowed")
				elif step.has("craft"):
					check(Duel.craft(g, step.craft), "duel: the robot's craft is allowed")
				elif step.has("break"):
					check(Duel.break_down(g, step.break), "duel: the robot's break is allowed")
				else:
					Duel.pass_turn(g)
			check(g.over and g.sides.all(func(x): return Mat.fits(Mat.on_mat(x), Duel.STAGE, Mat.mods(x)) and x.mat.size() >= 4), "duel: an age ends, both displays filled, nothing over")
			if Duel.done(g):
				break
			Duel.next_age(g)
		check(int(g.age) == 3 and int(g.stars[0]) + int(g.stars[1]) >= 3, "duel: all 3 ages played")
