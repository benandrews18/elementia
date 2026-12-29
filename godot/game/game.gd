## The run: `state` (a Dictionary saved as JSON; its keys are listed in
## fresh_state()), the globals outside it that rules read (`ctx`), and the
## player actions. What's kept across runs is in progress.gd.
## Screens call actions and redraw on state_changed; animations play from the result afterwards.
## The rules lock (tests/parity.gd) replays recorded steps by action name:
## see the note there before renaming an action.
extends Node

signal state_changed
signal crafted(name: String)  # after the redraw: the screen plays the craft (App)
var last_tax := {}  # the suit cost the last craft() paid (its elements): the craft animation shows them

var state: Dictionary = {}
var ctx: Dictionary = fresh_ctx()

func load_snapshot(s: Dictionary) -> void:
	state = s.get("state", s).duplicate(true)
	if s.has("ctx"):
		ctx = s.ctx.duplicate(true)
	state_changed.emit()


## After loading a save: back at the station you were visiting
## (PLAN.md decisions 2026-11-21).
func resume() -> void:
	var at = Progress.prefs.get("atStation")
	if at and int(state.get("visits", 0)) > 0 and not state.get("ended") and Data.t("STATION_BY_NAME").has(at):
		ctx.current = at
		ctx.screen = "station"
	if state.get("checkFor") != null and not state.get("ended"):  # a challenge on the way there (App._travel()): its hand if it was dealt, else from the start
		ctx.selectedMapStation = state.checkFor
		if state.get("hand") != null:
			ctx.travelPromptFor = state.checkFor


func snapshot() -> Dictionary:
	return {"state": state, "ctx": ctx}


## The tracked item (ctx.tracked): the pill by the 🔍 button, the badges and
## rings on what it still needs. Not saved; a new run starts with its capstone tracked.
func set_tracked(name: Variant) -> void:
	ctx.tracked = name
	state_changed.emit()


## A 📌 tap anywhere: pins the item (and tracks it only with Game Rules'
## "Auto-track on pin": the user, 2026-11-26), or unpins it (and stops
## tracking it, if it was).
func toggle_pin(name: String) -> void:
	Progress.toggle_pin(name)
	if Progress.is_pinned(name):
		if Progress.prefs.get("autoTrackOnPin") == true:
			ctx.tracked = name
	elif ctx.get("tracked") == name:
		ctx.tracked = null
	_changed()


## 🔍 Track (the To-Do List's rows, the pins tray, the first-pin window):
## tracks the item and pins it (a quest on the list).
func track(name: String) -> void:
	if not Progress.is_pinned(name):
		Progress.toggle_pin(name)
	ctx.tracked = name
	_changed()


## The tracked item still needs this one (and it isn't the tracked item
## itself): its pin slot shows a ring.
func feeds_tracked(name: String) -> bool:
	var t = ctx.get("tracked")
	return t != null and t != name and Catalog.entry(t) != null and Catalog.still_needed(state, t).has(name)


func _changed() -> void:
	var m := Missions.of(state)
	if not m.is_empty() and not state.ended and Missions.reached(m, state):
		state.ended = true
		state.missionStars = Missions.stars(m, int(state.visits))
		Progress.mission_done(m.id, state.missionStars)
	Progress.save_all()
	state_changed.emit()


## The globals outside the state at the start of a run (on the map, nothing
## picked).
static func fresh_ctx() -> Dictionary:
	return {"current": null, "screen": "map", "travelPromptFor": null, "selectedMapStation": null, "lockInCommitted": false}


## A new run's state: every key it starts with, and below, the ones set later.
## Keys are camelCase (the rules lock's recordings and older saves use these
## names: don't rename). "bingo" is the Market's old name (a 5x5 BINGO card once).
func fresh_state() -> Dictionary:
	return {
		"elements": {},  # element -> how many held
		"items": [],  # items owned (crafted or bought)
		"visitLog": [],  # station visited each turn, in order
		"visits": 0,  # turns taken (Classic ends at RUN_COMPLETE_VISIT); Draft & Craft: Draft.round_of(n)
		"lastStation": null,  # where the player is
		"priorStation": null,  # where they were before
		"rolledHere": false,  # this visit's dice rolled
		"pendingRoll": null,  # dice owed to the roll about to play
		"lastRoll": null,  # the last roll's dice
		"noRepeat": true,  # no travelling back to the station just left
		"ended": false,  # the run is over
		"mode": "classic",  # "classic", "hard", "zen", "mission" or "draft"
		"visitedStations": {},  # station -> visited at least once
		"collapseCraftedItems": true,  # the station's crafted items folded away
		"convertRevealed": false,  # Convert shown (once any element is held)
		"marketVisited": false,  # the Market opened once
		"finalCheckPending": false,  # the last turn's final challenge not played yet
		"checkLog": [],  # every challenge played: {v: round, q: Quarks, ...}
		"capRun": {},  # the capstone in use and what it's doing this challenge (DraftCaps.box(); not Draft & Craft)
		"ecoStreak": 0,  # challenges in a row with Ecosystem on the mat (Classic)
		"starsEarned": 0,  # Stars this run
		"marketUnseen": false,  # the Market has news (a dot on its button)
		"mat": [],  # the Display Mat's cards
		"bingoLayout": "rows",  # the Market's layout
		"bingoCard": null,  # the Market's rows (Market.draw())
		"bingoLinesCompleted": [],  # Market rows finished (each pays once)
		"pendingBingoClears": [],  # finished rows waiting for their animation
		"emptyElements": 0,  # Unknown Elements ("?") held
		"matChecked": false,  # this round's challenge locked in
		"matBonusDice": 0,  # bonus dice won by the last challenge
		"quickSavedMat": null,  # the mat kept between challenges
		"bingoCenterChosen": false,  # the Market drawn around the chosen capstone
		"finalGameOver": false,  # the final challenge was lost (Hard)
		"craftedEverything": false,  # every item crafted: the run's end
		"runComplete": false,  # RUN_COMPLETE_VISIT reached (freeplay after it)
		"reachedHardLimit": false,  # MAX_VISITS reached: freeplay over
		"bestMatScore": 0,  # the best challenge score this run
	}
	# Set later (absent from older saves; read with get() or Util.get_or()):
	#   saveVersion (SaveUpgrade.upgrade()), dev (changed in the Dev Panel), hand (the challenge's hand:
	#   Hand), checkRound / lastCheck / lastCheckedMat (the challenge being played and the last
	#   one), usedOrders (challenges drawn), order (the one in force), matPlays (cards played
	#   this challenge), tripDice (bonus dice for this trip), capstone / capsOn (the run's
	#   capstone, those whose button is on this challenge), deckPick (the cards of the last deck:
	#   Hand.deck_of()), wholeDeck (the Challenge Test: no DECK_MAX), marketSquaresPaid, mapSeen (map nodes
	#   revealed), demoStage (a mat size of its own: Quick Rules, Draft & Craft), mission /
	#   missionStars (Missions), lifetimeCounted (added to the across-run totals), feats and
	#   trophy counters: matFeats, trophiesWon, heliTrips, qSpent, itemUses, allStationsPaid,
	#   lastTopStation. Draft & Craft: draft (its own part, listed in core/draft/draft.gd),
	#   ups, cardBonus, gains, homes, marks, mirrors (Mat.card()).


# ---- travel between stations

## Arriving at a station. The screen then starts the visit's roll
## (state.pendingRoll = TAKE).
## notify false: the caller saves and redraws once, after its own changes.
func go_station(name: String, notify := true) -> void:
	ctx.lockInCommitted = false
	state.erase("checkFor")
	if state.ended:
		return
	if int(state.visits) == 0 and Data.t("STATION_BY_NAME").has(name):
		var cap: String = Catalog.station(name).capstone[1]
		if not Progress.is_pinned(cap):
			Progress.toggle_pin(cap)
	if state.get("lastStation") and not Catalog.is_map_connected(state.lastStation, name):
		state.heliTrips = Util.get_or(state, "heliTrips", 0) + 1
	ctx.current = name
	ctx.screen = "station"
	Progress.prefs.atStation = name  # resume() brings you back here
	state.visits += 1
	state.rolledHere = false
	Progress.record_play_day()
	state.pendingRoll = null
	state.lastRoll = null
	if state.get("visitLog") == null:
		state.visitLog = []
	state.visitLog.append({"station": name, "items": [], "elements": {}})
	state.visitedStations[name] = true
	if not state.get("allStationsPaid") and Data.t("DATA").stations.all(func(st): return state.visitedStations.has(st.name)):
		state.allStationsPaid = true
		state.emptyElements = Util.get_or(state, "emptyElements", 0) + 1
	if notify:
		_changed()


func go_map() -> void:
	if ctx.current:
		state.priorStation = state.get("lastStation")
		state.lastStation = ctx.current
	ctx.screen = "map"
	ctx.current = null
	Progress.prefs.atStation = null
	state.lastRoll = null
	ctx.selectedMapStation = null
	if state.get("mode") == "zen":  # no last turn
		pass
	elif state.get("mode") == "mission":
		state.ended = state.ended or int(state.visits) >= Missions.limit(Missions.of(state))
	elif int(state.visits) >= int(Data.t("MAX_VISITS")) and not state.ended:
		state.ended = true
		state.reachedHardLimit = true
	elif int(state.visits) >= int(Data.t("RUN_COMPLETE_VISIT")) and not state.get("runComplete") and not state.ended:
		_start_final_check()
	_changed()


# ---- dice

## The visit's roll. Returns [{face, sym}] for the animation.
func do_roll(roll_count: Variant = null) -> Array:
	if state.rolledHere:
		return []
	var dice := Catalog.sorted_dice(Catalog.station(ctx.current))
	var base: int = Data.t("TAKE") if roll_count == null else int(roll_count)
	var bonus: float = state.tripDice if state.get("tripDice") != null else Util.get_or(state, "matBonusDice", 0)
	var n := int(base + bonus) if state.get("matChecked") else maxi(int(Data.t("MAT_PRE_CHECK_DICE")), base)
	if state.get("mode") == "zen":
		n = int(Data.t("ZEN_DICE"))
	var dev_dice := int(Util.get_or(Dev.opts(), "devDice", 0))  # the Dev Panel's guaranteed dice
	if dev_dice > n:
		Dev.touch()
		n = dev_dice
	if Dev.opts().get("devDiceUnknown") == true:  # "6 + ?": an Unknown Element every roll too
		Dev.touch()
		state.emptyElements = int(Util.get_or(state, "emptyElements", 0)) + 1
	var out := []
	var fixed: RandomNumberGenerator = Missions.dice(state) if state.get("mode") == "mission" else null
	for i in n:
		var sym: String = dice[int(floor(Rng.next() * 6))] if fixed == null else dice[fixed.randi_range(0, 5)]
		state.elements[sym] = Catalog.count(state, sym) + 1
		out.append({"face": dice.find(sym) + 1, "sym": sym})
	state.rolledHere = true
	state.lastRoll = out
	if state.get("visitLog"):
		var turn: Dictionary = state.visitLog[-1]
		if turn.get("elements") == null:
			turn.elements = {}
		for r in out:
			turn.elements[r.sym] = turn.elements.get(r.sym, 0) + 1
	_changed()
	return out


# ---- crafting

## Crafting from a screen: an item with a suit cost needs its picks (the
## suit-spend balloon, {sym: n}); see craft_paying().
func craft(name: String, picks: Dictionary = {}) -> bool:
	last_tax = {} if suit_cost_need(name).is_empty() else picks.duplicate()
	return craft_raw(name) if suit_cost_need(name).is_empty() else craft_paying(name, picks)


## The bare craft rule: never checks suit costs (the callers do). Only
## craft() and craft_paying() call it; the rules lock replays its recorded
## craft steps through it.
func craft_raw(name: String) -> bool:
	var e = Catalog.entry(name)
	if e == null or Catalog.owns(state, name) or not Catalog.can_craft(state, e):
		return false
	var n := Catalog.needs_of(e.reqs)
	for sym in n.els:
		var is_cat: bool = e.reqs.any(func(r): return r.name == sym and r.kind == "element" and r.catalyst)
		if not is_cat:
			state.elements[sym] = Catalog.count(state, sym) - n.els[sym]
	for k in state.elements.keys():
		if state.elements[k] <= 0:
			state.elements.erase(k)
	state.items.append(name)
	if state.get("mode") == "hard":
		_wear(n.items.map(func(it): return it.name), name)
	if e.tier == "CAPSTONE" and DraftCaps.classic(state):
		if DraftCaps.cap(state) == name:  # the first: in use at once
			_use_capstone(name)
	elif e.tier == "CAPSTONE" and state.get("capsOn") != null and state.capsOn.size() < int(Data.t("MAT_CAPSTONE_SLOTS")):  # room: on the mat at once
		state.capsOn.append(name)
	if e.tier == "CAPSTONE" and state.get("mode") in ["classic", "hard"] and not Progress.prefs.capstonesEverCrafted.has(name):
		Progress.prefs.capstonesEverCrafted.append(name)
	if Progress.is_pinned(name):
		Progress.toggle_pin(name)
	if ctx.get("tracked") == name:  # crafting the tracked item stops tracking it
		ctx.tracked = null
	Market.check_lines(state)
	_check_crafted_everything()
	if state.get("visitLog"):
		state.visitLog[-1].items.append(name)
	_changed()
	crafted.emit(name)
	return true


## Hard Mode (MECHANICS.md, the user 2026-11-28): each item used as a part
## wears; on its HARD_MODE_USES-th use it breaks, gone (owned, on the mat)
## until crafted again, fresh. ctx.broken lists what broke, for the screens.
func _wear(parts: Array, made: String) -> void:
	var uses: Dictionary = Util.get_or(state, "itemUses", {})
	uses.erase(made)  # crafted (again): fresh
	var most := int(Data.t("HARD_MODE_USES"))
	var broke := []
	for p in parts:
		uses[p] = int(uses.get(p, 0)) + 1
		if uses[p] >= most:
			uses.erase(p)
			state.items.erase(p)
			state.mat.erase(p)
			broke.append(p)
	state.itemUses = uses
	ctx.broken = broke


## Hard Mode's My Recipes (the Items screen; the user, 2026-12-03): everything
## made so far this run, the broken ones first. Those can be made again
## anywhere but in a challenge, never a spare.
func recipes() -> Array:
	var out := []
	if state.get("mode") != "hard" or state.get("ended") or check_hand() != null:
		return out
	for v in Util.get_or(state, "visitLog", []):
		for n in v.items:
			if not out.has(n):
				out.append(n)
	return Util.stable_sort(out, func(a, b): return int(Catalog.owns(state, a)) - int(Catalog.owns(state, b)))


## Hard Mode: how many uses an item has left (-1: not Hard Mode, or not owned).
func uses_left(name: String) -> int:
	if state.get("mode") != "hard" or not Catalog.owns(state, name):
		return -1
	return int(Data.t("HARD_MODE_USES")) - int(Util.get_or(state, "itemUses", {}).get(name, 0))


## The run's end follows on screen once the
## Market animations are done.
func _check_crafted_everything() -> void:
	if state.ended or state.get("craftedEverything"):
		return
	# Every item, the end-game ones capstones unlock included (the user, 2026-11-28:
	# overtime ended before those were made).
	if Data.t("CORE_ITEM_NAMES").all(func(n): return Catalog.owns(state, n) or Catalog.hidden(state, n)):
		state.craftedEverything = true


# ---- Market

## The run's Market card gets its centre. Only the rules lock calls it
## (tests/parity.gd replays recorded runs): a new game does it in start_run().
func set_bingo_center(name: String) -> void:
	Market.set_center(state, name)
	_changed()


# ---- the Display Mat challenge (lock-in)

func mat_score() -> Dictionary:
	return Mat.score(Mat.on_mat(state), state, ctx)


## The Quark Meter's score and breakpoints: between checks, exactly the last
## check's (Orders.frozen()); else the mat now against the coming check's.
func meter() -> Array:
	var lc = Orders.frozen(state)
	if lc != null:
		return [float(lc.total), Orders.tiers(int(lc.v))]
	return [mat_score().total, Orders.tiers(Orders.check_round(state))]


## Every trip that isn't a board check: the mat sets this trip's dice.
## No save here: the trip's go_station() right after saves once.
func quiet_check() -> void:
	if not state.get("matChecked"):
		return
	# The last check's dice, every trip until the next (the user, 2026-11-28: the
	# mat re-scored against each turn's breakpoints gave more, at random-seeming turns).
	state.tripDice = int(Util.get_or(state, "matBonusDice", 0))


## A board check's shutter: draw its challenge once.
func start_check_order() -> void:
	state.checkRound = state.visits
	var o = state.get("order")
	if o != null and int(o.round) == int(state.visits):
		return
	Orders.set_order(state, Orders.draw(state, int(state.visits), o))
	_changed()


func _start_final_check() -> void:
	state.finalCheckPending = true
	start_check_order()


## The hand while a check is being played (its shutter opened this
## session, the final check, or the Combo Lab's Challenge Test), else null.
## state.hand is saved, so a check resumes as it was; it waits for its check
## to open again. Dealt by deal_hand() (the Challenge Test deals its own).
func check_hand() -> Variant:
	return state.get("hand") if _in_check() else null


func _in_check() -> bool:
	if ctx.get("challengeTest"):
		return true
	if ctx.get("comboLab"):
		return false
	if Draft.on(state):
		return Draft.phase(state) == "check" and not state.ended
	return ctx.get("travelPromptFor") != null or state.get("finalCheckPending") == true  # null in some saves: bool() would fail


## Deals the check's hand if it has none yet (App.open_panel: the check's
## mat opening). Not in start_check_order(): the rules lock's recorded
## steps for that have no hand. ask: not yet if the player has a deck to choose first (CheckFlow.ask_deck()).
func deal_hand(ask := false) -> void:
	if ask and Hand.must_choose(state):
		return
	if _in_check() and state.get("hand") == null:
		state.hand = Hand.deal(state)
		Progress.save_all()  # at once: closing the app must not redeal


## Would locking in now end the run? (The screen asks first.)
func lock_in_ends_run() -> bool:
	# The run's breakpoint gates are off while testing (the user, 2026-11-24): a miss just earns no bonus dice.
	var gated: bool = state.get("runComplete") or (Data.t("BREAKPOINT_GAME_OVER") == true and int(state.visits) >= int(Data.t("BREAKPOINT_GATE_VISIT")) and Catalog.is_sunset_visit(state))
	var ends: bool = gated and Orders.reward_for(mat_score().total, Orders.check_round(state)) == 0
	if ends and Dev.opts().get("devNoGameOver") == true:  # the Dev Panel's switch: the run goes on
		Dev.touch()
		return false
	return ends


## What a reward tier (0-4) gives: bonus dice, at
## most 3, and at the top tier an Unknown Element.
static func reward_of(tier: int) -> Dictionary:
	return {"dice": mini(tier, 3), "unknown": tier >= 4}


## Scores the mat and travels to ctx.selectedMapStation, or ends the run on a
## missed gate (the player already confirmed: see lock_in_ends_run()).
## Returns the reward tier (0-4).
func confirm_lock_in() -> int:
	if ctx.lockInCommitted:
		return 0
	var total: float = mat_score().total
	state.bestMatScore = maxf(Util.get_or(state, "bestMatScore", 0), total)
	var reward := Orders.reward_for(total, Orders.check_round(state))
	ctx.lockInCommitted = true
	if reward == 0 and lock_in_ends_run():
		state.finalGameOver = true
		state.ended = true
		state.erase("hand")
		ctx.travelPromptFor = null
		_changed()
		return 0
	_finish_lock_in(reward)
	return reward


func _finish_lock_in(reward: int) -> void:
	var cards := Mat.on_mat(state)
	var o = state.get("order")
	var order = o if o != null and int(o.round) == int(state.visits) else null
	var entry := {"v": state.visits, "q": mat_score().total}
	var names: Array = state.mat.duplicate()  # the cards played: a capstone crafted later leaves it frozen
	names.sort()
	# What the meter and the challenge's multiplier show until the next check (Orders.frozen()).
	state.lastCheck = {"v": int(state.get("checkRound", state.visits)), "total": entry.q, "mult": Orders.mult_for(cards, state), "mat": names}
	entry.m = names  # the cards scored, for shared runs (the user, 2026-11-29)
	if order != null:
		entry.o = order.id
		entry.ok = Orders.met(order, cards, entry.q, state)  # the Grand Exhibition is judged on the score (it was 0: always "missed")
	if state.get("checkLog") == null:
		state.checkLog = []
	state.checkLog.append(entry)
	_note_check_end(cards)
	_note_mat_feats()
	state.erase("hand")  # after the score is read: Ecosystem's discard pile is part of it
	DraftCaps.after(state)
	var delta: int = reward_of(reward).dice
	state.matChecked = true
	state.matBonusDice = delta
	state.tripDice = delta
	if reward_of(reward).unknown:
		state.emptyElements = Util.get_or(state, "emptyElements", 0) + 1
	var dest = ctx.selectedMapStation
	ctx.travelPromptFor = null
	go_station(dest)


## What a scored challenge leaves for the next, in every mode: Trend Shift's
## station (the biggest station combo, the first on a tie), the cards it
## scored, and Ecosystem's count: checks in a row; in Draft & Craft every
## challenge it was activated in, skipped ones between or not (the user, 2026-12-12).
func _note_check_end(cards: Array) -> void:
	var top = null
	var st: Dictionary = Mat.groups(cards).st
	for k in st:
		if st[k] >= 3 and (top == null or st[k] > st[top]):
			top = k
	state.lastTopStation = top
	state.lastCheckedMat = state.mat.duplicate()
	if Mat.has(cards, "Ecosystem"):
		state.ecoStreak = int(Util.get_or(state, "ecoStreak", 0)) + 1
	elif not Draft.on(state):
		state.ecoStreak = 0


## The Display Mat trophies' feats this run.
func _note_mat_feats() -> void:
	var cards := Mat.on_mat(state)
	var sc := mat_score()
	var feats: Array = Util.get_or(state, "matFeats", []).duplicate()
	var add := func(f): if not feats.has(f): feats.append(f)
	var full: bool = Mat.stage(state) == Data.t("MAT_GROW_ROUNDS").size() and not Mat.has_empty_slot(cards, Mat.stage(state), Mat.mods(state))
	if full: add.call("full")
	if sc.mult >= 5: add.call("combo5")
	if cards.any(func(c): return Mat.is_complete(c, cards)): add.call("recipe")
	if Data.t("ELEMENT_SUIT_LABEL").keys().all(func(su): return cards.any(func(c): return c.pips.has(su))): add.call("suits4")
	if full and Mat.has(cards, "Metropolis"): add.call("metro10")
	if Mat.has(cards, "Maglev Train") and cards.filter(Mat.is_tier1).size() >= 9: add.call("freight9")
	if sc.layered or DraftCaps.classic(state) and Mat.has(cards, "Fruit Cake") and feats.has("suits4"): add.call("layered")
	state.matFeats = feats


## The final score after turn 24's shopping, then Run Complete.
func confirm_final_lock_in() -> float:
	if ctx.lockInCommitted:
		return 0
	var total: float = mat_score().total
	state.bestMatScore = maxf(Util.get_or(state, "bestMatScore", 0), total)
	if state.get("checkLog") == null:
		state.checkLog = []
	var names: Array = state.mat.duplicate()
	names.sort()
	state.checkLog.append({"v": state.visits, "q": Util.js_round(total), "final": true, "m": names})
	_note_mat_feats()
	state.erase("hand")
	DraftCaps.after(state)
	state.finalCheckPending = false
	ctx.lockInCommitted = false
	state.runComplete = true
	Progress.grant_stars(int(Data.t("STARS_RUN")))
	_changed()
	return total


# ---- Draft & Craft (core/draft/ has the rules)

## ghost: one to race; merging: Merge Mode (DraftMerge).
func start_draft(ghost := {}, merging := false) -> void:
	state = fresh_state()
	state.mode = "draft"
	if not OS.has_feature("editor"):  # the late-game cards whose capstone was never made (Zen's rule); the editor: all seen
		var seen := Progress.seen_capstones()
		state.unseen = Data.t("CAPSTONES").filter(func(n): return not seen.has(n))
	Progress.prefs.pinnedItems = []
	Progress.prefs.atStation = null  # the last run's: resume() would go there
	ctx = fresh_ctx()
	Draft.start(state, merging)
	if not ghost.is_empty():
		DraftRace.begin(state, ghost)
	Progress.record_play_day()
	_changed()


func start_draft_check() -> void:
	state.draft.phase = "check"
	state.capsOn = []  # activated again each challenge (DraftPay.activate)
	state.draft.erase("press")
	start_check_order()
	_changed()


## The challenge's score counted: its rewards, or the run's end. Returns the
## elements it gives.
func finish_draft_check() -> Array:
	if Draft.phase(state) != "check":
		return []
	var total: float = mat_score().total
	var tier := Orders.reward_for(total, int(state.visits))
	var names: Array = state.mat.duplicate()
	names.sort()
	state.bestMatScore = maxf(Util.get_or(state, "bestMatScore", 0), total)
	state.lastCheck = {"v": int(state.visits), "total": total, "mult": Orders.mult_for(Mat.on_mat(state), state), "mat": names}
	state.checkLog.append({"v": state.visits, "q": total, "m": names})
	var foe = DraftStations.rival(state, int(state.visits))
	Draft.note(state, "check", "", [], {"q": total, "t": tier, "m": names, "goal": foe.score if foe != null else null,
		"elements": state.elements.duplicate(), "ups": Util.get_or(state, "ups", {}).duplicate()})
	_note_check_end(Mat.on_mat(state))
	if state.get("hand") is Dictionary:
		Hand.hibernate(state.hand, state)
	state.erase("hand")
	DraftRace.record(state, total)
	DraftCaps.after(state)
	var got := Draft.finish(state, tier)
	_changed()
	return got


## Any other step of it (a Draft function on this run), then saved.
func draft_do(step: Callable, args := []) -> Variant:
	var out = step.callv([state] + args)
	_changed()
	return out


# ---- Missions (core/missions.gd)

func start_mission(id: String) -> void:
	var m := Missions.by_id(id)
	state = fresh_state()
	state.mode = "mission"
	state.mission = id
	state.items = m.items.duplicate()
	state.elements = m.get("elements", {}).duplicate()
	if m.has("mat"):
		state.demoStage = int(m.mat)
	state.mapSeen = Data.t("MAP_NODE_POS").keys()  # nothing to reveal on it
	ctx = fresh_ctx()
	go_station(m.start, false)
	Progress.prefs.pinnedItems = m.get("craft", []).duplicate()  # the goals are the To-Do List
	ctx.tracked = m.craft[0] if m.has("craft") else null
	_changed()


# ---- starting a run

## A new run at the chosen capstone's station: the Market card is drawn
## around it, it's pinned, and that station's dice are the starting gift.
func start_run(capstone: String, mode := "classic") -> void:
	state = fresh_state()
	state.mode = mode
	if mode == "zen":
		var seen := Progress.seen_capstones()
		state.unseen = Data.t("CAPSTONES").filter(func(n): return not seen.has(n))
	Progress.prefs.pinnedItems = []
	ctx = fresh_ctx()
	Market.set_center(state, capstone)
	if not Progress.is_pinned(capstone):
		Progress.toggle_pin(capstone)
	var st: String = Data.t("CORE_ITEM_STATION")[capstone]
	var dice := Catalog.sorted_dice(Catalog.station(st))
	for d in dice:
		state.elements[d] = Catalog.count(state, d) + 1
	go_station(st, false)
	ctx.tracked = null  # the player picks a goal before Start (the user, 2026-11-26)
	for d in dice:  # the gift is part of what was collected on visit 1
		state.visitLog[-1].elements[d] = state.visitLog[-1].elements.get(d, 0) + 1
	_changed()


## The opening (the user, 2026-11-26): after start_run, wait on the map
## (only the starting station shown) until Start; begin() goes in. Visit 1
## has started already: leaving to the map and coming back is free.
func start_on_map() -> void:
	go_map()
	ctx.awaitingStart = true
	_changed()


func begin() -> void:
	ctx.awaitingStart = false
	ctx.screen = "station"
	ctx.current = state.lastStation
	ctx.selectedMapStation = null
	_changed()


# ---- player actions the rules lock has no recordings for
# (tested in tests/rules_test.gd)

## Convert: 3 of one element for 1 of another.
func convert_elements(from: String, to: String) -> bool:
	var rate: int = Data.t("CONVERT_RATE")
	if from == to or Catalog.count(state, from) < rate:
		return false
	state.elements[from] = Catalog.count(state, from) - rate
	if state.elements[from] <= 0:
		state.elements.erase(from)
	state.elements[to] = Catalog.count(state, to) + 1
	state.converts = Util.get_or(state, "converts", 0) + 1
	_changed()
	return true


## Spend a "?" on one of this station's elements (or the last station's,
## on the map).
func spend_unknown(sym: String) -> bool:
	var at = ctx.current if ctx.current else state.get("lastStation")
	if not at or Util.get_or(state, "emptyElements", 0) <= 0 or not Catalog.station(at).dice.has(sym):
		return false
	state.emptyElements -= 1
	state.qSpent = Util.get_or(state, "qSpent", 0) + 1
	state.elements[sym] = Catalog.count(state, sym) + 1
	_changed()
	return true


## Elements of `suit` free after what the recipe itself needs.
func suit_surplus(suit: String, reserved: Dictionary) -> float:
	var n := 0.0
	for el in Data.t("SUIT_CORE_ELEMENTS").get(suit, []):
		n += maxf(0, Catalog.count(state, el) - reserved.get(el, 0))
	return n


## {suit: n} for an item's suit cost.
func suit_cost_need(name: String) -> Dictionary:
	var need := {}
	for su in Data.t("ITEM_SUIT_COST_TABLE").get(name, []):
		need[su] = need.get(su, 0) + 1
	return need


## Any element of this suit in stock? (a suit circle faded when not)
func suit_held(su: String) -> bool:
	return Data.t("SUIT_CORE_ELEMENTS")[su].any(func(sym): return Catalog.count(state, sym) > 0)


func suit_cost_payable(name: String) -> bool:
	var need := suit_cost_need(name)
	var reserved: Dictionary = Catalog.needs_of(Catalog.entry(name).reqs).els
	return need.keys().all(func(su): return suit_surplus(su, reserved) >= need[su])


## Suit-cost picks for name, from each suit's elements with the most to
## spare beyond the recipe (as the simulator pays). {} if none needed or it
## can't be paid. For tests and the simulator: players choose (SuitSpend).
func suggest_suit_picks(name: String) -> Dictionary:
	var e = Catalog.entry(name)
	if e == null or not suit_cost_payable(name):
		return {}
	var reserved: Dictionary = Catalog.needs_of(e.reqs).els
	var picks := {}
	var need := suit_cost_need(name)
	for su in need:
		for i in need[su]:
			var best = null
			for el in Data.t("SUIT_CORE_ELEMENTS").get(su, []):
				var spare: float = Catalog.count(state, el) - reserved.get(el, 0) - picks.get(el, 0)
				if spare > 0 and (best == null or spare > Catalog.count(state, best) - reserved.get(best, 0) - picks.get(best, 0)):
					best = el
			if best == null:
				return {}
			picks[best] = picks.get(best, 0) + 1
	return picks


## Crafting an item with a suit cost: picks {sym: n} are the elements paid
## (the suit-spend balloon). They must cover each suit exactly, from that
## suit's elements, without touching what the recipe needs.
func craft_paying(name: String, picks: Dictionary) -> bool:
	var e = Catalog.entry(name)
	if e == null or Catalog.owns(state, name) or not Catalog.can_craft(state, e):
		return false
	var need := suit_cost_need(name)
	var reserved: Dictionary = Catalog.needs_of(e.reqs).els
	var paid := {}
	var core: Dictionary = Data.t("SUIT_CORE_ELEMENTS")
	for sym in picks:
		var n := int(picks[sym])
		var suit = null
		for su in need:
			if core.get(su, []).has(sym):
				suit = su
		if n <= 0 or suit == null or n > Catalog.count(state, sym) - reserved.get(sym, 0):
			return false
		paid[suit] = paid.get(suit, 0) + n
	if need.keys().any(func(su): return paid.get(su, 0) != need[su]) or paid.size() != need.size():
		return false
	for sym in picks:
		state.elements[sym] = Catalog.count(state, sym) - picks[sym]
		if state.elements[sym] <= 0:
			state.elements.erase(sym)
	return craft_raw(name)


## A finished Market row (or BINGO line) pays a "?" once its animation has
## played. Returns how many were paid.
func collect_market_rewards() -> int:
	var lines: Array = Util.get_or(state, "pendingBingoClears", [])
	state.emptyElements = Util.get_or(state, "emptyElements", 0) + lines.size()
	state.pendingBingoClears = []
	_changed()
	return lines.size()


## What to craft next for the pinned items. Only items
## whose components are all owned (advice that can be acted on), ranked by:
## craftable now, pinned items it feeds, unowned items using it directly,
## fewest missing elements, points, then by name. null when nothing's left.
## {name, entry, roots, can_now, missing, homes}
func todo_hint() -> Variant:
	var roots: Array = Progress.prefs.pinnedItems.filter(func(n): return Catalog.entry(n) != null and not Catalog.owns(state, n))
	var feeds := {}  # item -> the pinned items it feeds
	var parents := {}  # item -> the unowned items using it directly
	for root in roots:
		for name in [root] + Catalog.still_needed(state, root):
			if not feeds.has(name):
				feeds[name] = []
			if not feeds[name].has(root):
				feeds[name].append(root)
			var e = Catalog.entry(name)
			if e != null:
				for it in Catalog.needs_of(e.reqs).items:
					if Catalog.owns(state, it.name):
						continue
					if not parents.has(it.name):
						parents[it.name] = []
					if not parents[it.name].has(name):
						parents[it.name].append(name)
	var pts: Dictionary = Data.t("ITEM_POINTS")
	var home: Dictionary = Data.t("CORE_ITEM_STATION")
	var best = null
	var best_key := []
	for name in feeds:
		var entry = null
		for e in Data.t("ENTRIES"):
			if e.name == name and e.station == home.get(name):
				entry = e
				break
		if entry == null:
			entry = Catalog.entry(name)
		if entry == null or not Catalog.needs_of(entry.reqs).items.all(func(it): return Catalog.owns(state, it.name)) 				or not Catalog.item_open(state, name):
			continue
		var els: Dictionary = Catalog.needs_of(entry.reqs).els
		var missing: Array = els.keys().filter(func(sym): return Catalog.count(state, sym) < els[sym])
		var can_now: bool = Catalog.can_craft(state, entry) and suit_cost_payable(name)
		var key := [1 if can_now else 0, feeds[name].size(), parents.get(name, []).size(), -missing.size(), pts.get(name, 0)]
		var better := best == null
		if not better:
			var diff := 0.0
			for i in key.size():
				if key[i] != best_key[i]:
					diff = key[i] - best_key[i]
					break
			better = diff > 0 or (diff == 0 and best.name.naturalnocasecmp_to(name) > 0)  # ties: alphabetical
		if better:
			best = {"name": name, "entry": entry, "roots": feeds[name], "can_now": can_now, "missing": missing}
			best_key = key
	if best != null:
		best.homes = Data.t("ENTRIES").filter(func(e): return e.name == best.name).map(func(e): return e.station)
	return best


## Swap the challenge in force for another, for one "?".
func reroll_order() -> bool:
	var o = Orders.current(state)
	if o == null or o.id == "grand" or DraftStations.rival(state, int(o.round)) != null or ctx.lockInCommitted or Util.get_or(state, "emptyElements", 0) <= 0:
		return false
	var next = Orders.draw(state, int(o.round), o)
	if next == null:
		return false
	state.emptyElements -= 1
	state.qSpent = Util.get_or(state, "qSpent", 0) + 1
	Orders.set_order(state, next)
	_changed()
	return true


# ---- arranging the Display Mat

## Puts an owned card on the mat or takes it off. Returns "" or why not.
func toggle_mat_card(name: String) -> String:
	var st := Mat.stage(state)
	if state.mat.has(name):
		var rest: Array = state.mat.filter(func(n): return n != name).map(func(n): return Mat.card(state, n)).filter(func(c): return c != null)
		if not Mat.fits(rest, st):
			return "Make room first: without %s the rest won't fit." % name
		state.mat.erase(name)
		_changed()
		return ""
	var card = Mat.card(state, name)
	if card == null or not Catalog.owns(state, name):
		return "Not owned."
	if Mat.is_capstone(card):
		return toggle_capstone(name)
	if not Mat.fits(Mat.on_mat(state) + [card], st):
		return "The display mat is full."
	state.mat.append(name)
	_changed()
	return ""


## Picks the owned capstone to use, one at a time; not once a challenge's first card is played or its
## button pressed. In the Combo Lab its button is on too, and a second tap takes it off. A mission: on
## the mat or off, with the most on the one picked first makes way. "" or why not.
func toggle_capstone(name: String) -> String:
	if Draft.on(state):
		return "Activate a capstone with its elements during a challenge."
	if check_hand() != null and not (state.mat.is_empty() and (Mat.caps_on(state).is_empty() or not DraftCaps.classic(state))):
		return "Your capstone is set for this challenge."
	if DraftCaps.classic(state):
		var off: bool = Mat.caps_on(state).has(name)
		_use_capstone(name)
		if ctx.get("comboLab") and check_hand() == null:
			state.capsOn = [] if off else [name]
		_changed()
		return ""
	var on := Mat.caps_on(state).duplicate()
	if on.has(name):
		on.erase(name)
	else:
		on.append(name)
		on = on.slice(-int(Data.t("MAT_CAPSTONE_SLOTS")))
	state.capsOn = on
	_changed()
	return ""


func _use_capstone(name: String) -> void:
	var was := DraftCaps.discards(state)
	state.capRun = Util.get_or(state, "capRun", {})
	state.capRun.cap = name
	if state.mode == "zen":  # no challenges to press its button in: always on
		state.capsOn = [name]
	if state.get("hand") is Dictionary:  # a hand dealt already: Ecosystem's discard comes or goes
		state.hand.tosses = maxi(0, int(state.hand.tosses) + DraftCaps.discards(state) - was)


## As many of these (owned) cards as fit, in order.
func place_mat_cards(names: Array) -> void:
	var kept := []
	var st := Mat.stage(state)
	for n in names:
		if Catalog.mat_card(n) != null and not Mat.is_capstone(Catalog.mat_card(n)) and Catalog.owns(state, n) \
				and Mat.fits(Mat.on_mat({"mat": kept + [n], "items": state.items}), st):
			kept.append(n)
	state.mat = kept
	_changed()


func clear_mat() -> void:
	state.mat = []
	_changed()


