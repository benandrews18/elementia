## What's kept across runs (state.js prefs, trophies.js, history.js,
## mat-layouts.js): prefs (pins, Stars, collections found, totals),
## trophies, run history, saved layouts; and saving it all, with the run
## (Game.state). Rules of a run live in game.gd.
extends Node

## Kept across runs (the HTML game's prefs); not part of parity.
const DEFAULT_PREFS := {"pinnedItems": [], "capstonesEverCrafted": [], "playDays": [], "stars": 0,
	"minigamesEnabled": false,
	"lowMotion": false, "vibration": true,
	"autoTrackOnPin": false, "pinAsked": false}  # pinAsked: "Don't ask again" ticked on the first-pin window
var _pending := false  # a save_all() waiting for the frame's end
var _pending_run = null  # the run it saves (null: prefs only)
var prefs: Dictionary = DEFAULT_PREFS.duplicate(true)


# ---- pins (prefs)

## Tips hidden for good with their ✕ (tipHidden() / hideTipForever()).
func tip_hidden(id: String) -> bool:
	return Util.get_or(prefs, "hiddenTips", []).has(id)


func hide_tip(id: String) -> void:
	if not tip_hidden(id):
		prefs.hiddenTips = Util.get_or(prefs, "hiddenTips", []) + [id]
	save_all()


func is_pinned(name: String) -> bool:
	return prefs.pinnedItems.has(name)


func toggle_pin(name: String) -> void:
	if prefs.pinnedItems.has(name):
		prefs.pinnedItems.erase(name)
	else:
		prefs.pinnedItems.append(name)


func record_play_day() -> void:
	if Game.state.get("dev"):
		return
	var d := Time.get_date_string_from_system()
	if prefs.playDays.is_empty() or prefs.playDays[-1] != d:
		prefs.playDays.append(d)
		if prefs.playDays.size() > 60:
			prefs.playDays = prefs.playDays.slice(-60)


func grant_stars(n: int) -> void:
	if n == 0 or Game.state.get("dev"):
		return
	prefs.stars += n
	Game.state.starsEarned = Util.get_or(Game.state, "starsEarned", 0) + n



# ---- saving (Game.state.js) and what's kept across runs (trophies.js, history.js)

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 13  # bump with a step in upgrade() when a save needs changing to load
const PREFS_PATH := "user://prefs.json"
const TROPHY_PATH := "user://trophies.json"
const HISTORY_PATH := "user://history.json"
const DEV_HISTORY_PATH := "user://history_dev.json"  # runs changed with the Dev Panel (dev.gd)
const GHOSTS_PATH := "user://ghosts.json"

## Off in tests, so they never touch the player's files.
var autosave := true
## id -> {at, last, n}: first day earned, latest day, times earned.
var trophies: Dictionary = {}
## Finished runs, newest first (HISTORY_MAX kept).
var history: Array = []
## Dev runs (state.dev), kept apart so testing never mixes into History.
var dev_history: Array = []
## Finished Ghost Races, newest first, all kept to send (MECHANICS.md "F12"): DraftRace.ghost().
var ghosts: Array = []


## The file's JSON, or default when it's missing, unreadable or the wrong
## kind (default null: any object).
static func _read(path: String, default: Variant) -> Variant:
	if not FileAccess.file_exists(path):
		return default
	var v = JSON.parse_string(FileAccess.get_file_as_string(path))
	var want := TYPE_DICTIONARY if default == null else typeof(default)
	return v if typeof(v) == want else default


## Writes a temporary file, then swaps it in: an app killed mid-write leaves
## the last good save, never an empty one.
static func _write(path: String, value: Variant) -> void:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("Can't save %s: %s" % [path, error_string(FileAccess.get_open_error())])
		return
	var ok := f.store_string(JSON.stringify(value))
	f.flush()
	ok = ok and f.get_error() == OK
	f.close()
	if not ok:  # e.g. a full phone: the last good save stays
		push_error("Can't write %s" % tmp)
		DirAccess.remove_absolute(tmp)
		return
	var err := DirAccess.rename_absolute(tmp, path)
	if err != OK:
		push_error("Can't save %s: %s" % [path, error_string(err)])


## loadAll(): the saved run (if any), prefs, trophies and history.
func load_all() -> void:
	flush()
	prefs.merge(_read(PREFS_PATH, {}), true)
	trophies = _read(TROPHY_PATH, {})
	history = _read(HISTORY_PATH, [])
	dev_history = _read(DEV_HISTORY_PATH, [])
	ghosts = _read(GHOSTS_PATH, [])
	var saved = _read(SAVE_PATH, null)
	Game.state = Game.fresh_state()
	if saved is Dictionary:
		Game.state.merge(upgrade(saved), true)
	Game.resume()


## Saves at the end of this frame, once however often it's asked (a write
## is 6-9 ms: never in the middle of a tap's redraw). The run to save is the
## one current now (the Combo Lab swaps Game.state for its throwaway run).
func save_all() -> void:
	if not autosave:
		return
	if Game.state.get("mode") and not Game.ctx.get("comboLab") and not Game.ctx.get("demo"):  # Combo Lab's and Quick Rules' throwaway runs are never saved
		_pending_run = Game.state
	if not _pending:
		_pending = true
		flush.call_deferred()


## Writes a pending save now (before reading the files, and when the app
## is closed or sent to the background).
func flush() -> void:
	if not _pending:
		return
	_pending = false
	if _pending_run != null:
		var out: Dictionary = _pending_run.duplicate()  # shallow: the stamp stays off the live run
		out.saveVersion = SAVE_VERSION
		_write(SAVE_PATH, out)
		_pending_run = null
	if not Game.ctx.get("demo"):  # Quick Rules' pins and switches are its own (the real ones come back at its end)
		_write(PREFS_PATH, prefs)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_PREDELETE]:
		flush()


## A saved run brought up to SAVE_VERSION, one step per version (saves from
## before versions are 0). Older shapes the screens read directly still
## fall back where they're read (e.g. mapSeen from the visits).
static func upgrade(s: Dictionary) -> Dictionary:
	var v := int(s.get("saveVersion", 0))
	if v > SAVE_VERSION:
		push_warning("A save from a newer version (%d): loading what this one knows" % v)
	if v < 2 and s.get("mode") == "draft" and s.get("draft") is Dictionary:
		_draft_v2(s)
	if v < 3 and s.get("mode") == "draft" and s.get("draft") is Dictionary:
		_draft_v3(s)
	if v < 4 and s.get("mode") == "draft":
		_draft_v4(s)
	if v < 5 and s.get("mode") == "draft" and s.get("draft") is Dictionary:
		_draft_v5(s)
	if v < 7 and s.get("mode") == "draft" and s.get("draft") is Dictionary:
		_draft_v7(s)
	if v < 8 and s.get("mode") == "draft" and s.get("draft") is Dictionary:
		_draft_v8(s)
	if v < 9 and s.get("mode") == "draft" and s.get("draft") is Dictionary:
		_draft_v9(s)
	if v < 10 and s.get("mode") == "draft" and s.get("draft") is Dictionary:
		_draft_v10(s)
	if v < 11 and s.get("mode") == "draft" and s.get("draft") is Dictionary:
		_draft_v11(s)
	if v < 12 and s.get("mode") == "draft" and s.get("draft") is Dictionary:
		_draft_v12(s)
	if v < 13 and s.get("mode") == "draft" and s.get("draft") is Dictionary:
		_draft_v13(s)
	s.erase("saveVersion")
	return s


## Draft & Craft's second version (MECHANICS.md "F2", 2026-12-04): no shops.
## A run in a shop, or choosing a pack's card there, goes on to the next
## challenge; one choosing its starting station chooses a capstone now;
## capstones bought there count as built; a station chosen outside a
## station challenge (an older run) is dropped.
static func _draft_v2(s: Dictionary) -> void:
	var d: Dictionary = s.draft
	var shop = d.get("shop")
	d.erase("shop")
	d.caps = Util.get_or(d, "caps", [])
	var phase: String = d.get("phase", "")
	if phase == "start":
		d.opts = Hand._shuffled(Data.t("CAPSTONES")).slice(0, 3)
	elif phase == "shop" or phase == "cards" and shop is Dictionary and not shop.is_empty() 			or phase == "stations" and int(d.get("n", 1)) % 3 != 0:
		d.phase = "ready"
		d.opts = []


## Draft & Craft with 24 challenges, stations by the run's Quarks (2026-12-11):
## an older run (12 challenges, then the Grand Exhibition) goes on at the same
## point of the longer one, its mat the same size.
static func _draft_v3(s: Dictionary) -> void:
	var d: Dictionary = s.draft
	var n := int(d.get("n", 1))
	var to := 24 if n > 12 else 2 * n - 1
	var was := Draft.round_of(n)
	for at in [[s, "visits"], [s, "checkRound"], [s.get("order"), "round"], [s.get("lastCheck"), "v"], [d.get("rival"), "round"]]:
		if at[0] is Dictionary and int(Util.get_or(at[0], at[1], 0)) == was:
			at[0][at[1]] = Draft.round_of(to)
	d.n = to
	d.stop = mini(2 * ((n - 1) / 3), DraftPath.STATIONS - 1)
	if n > 1:
		DraftPath.next_leg(s)


## Draft & Craft's elements are suits (2026-12-12): the ones held, added up by suit.
static func _draft_v4(s: Dictionary) -> void:
	var by := {}
	var had: Dictionary = Util.get_or(s, "elements", {})
	for sym in had:
		var su: String = Data.t("ELEMENT_SUIT").get(sym, "")
		if su != "":
			by[su] = by.get(su, 0) + had[sym]
	s.elements = by


## Draft & Craft's reward nodes (2026-12-12): those behind the run already count as passed, unpaid.
static func _draft_v5(s: Dictionary) -> void:
	s.draft.nodes = DraftPath.new_nodes()
	var at := DraftPath.board_at(s)
	for i in s.draft.nodes.size():
		if DraftPath.node_at(i) <= at:
			s.draft.nodes[i].got = true


## Draft & Craft's capstones lost their one-time bonuses (2026-12-12): none
## waits any more; a run choosing Fruit Cake's badge goes on.
static func _draft_v7(s: Dictionary) -> void:
	for k in ["coral", "gift", "removes", "metro", "scout"]:
		s.draft.erase(k)
	if Util.get_or(s.draft, "from", {}).get("kind") == "gift":
		s.draft.erase("from")
		s.draft.opts = []
		Draft.now_ready(s)


## Draft & Craft's tier 1 cards have no suit again (2026-12-12): the score to
## beat of a station on offer, or faced and not beaten yet, counted without it.
static func _draft_v8(s: Dictionary) -> void:
	s.draft.tier = int(s.draft.get("tier", 1))
	var due: Array = Util.get_or(s.draft, "rivals", {}).values()
	if s.draft.get("phase") in ["ready", "check"] and DraftStations.rival(s, int(Util.get_or(s, "visits", 0))) != null:
		due.append(s.draft.rival)
	for r in due:
		r.score = floorf(DraftStations.rival_score(s, r.cards.map(func(n): return Catalog.mat_card(n)), r.get("order")).total)


## Draft & Craft's packs come before the map (2026-12-13): a run choosing its
## next station, its packs still to come, gets them now; the map again after.
static func _draft_v9(s: Dictionary) -> void:
	if s.draft.get("phase") == "stations":
		s.draft.unmapped = true
		DraftPacks.offer_packs(s)


## Draft & Craft ends at the board's finish, not at challenge 24 (2026-12-13): a
## run at its Grand Exhibition stays there, one past the finish goes to it.
static func _draft_v10(s: Dictionary) -> void:
	if int(s.draft.get("n", 1)) >= 24 and s.draft.get("phase") in ["ready", "check"] or s.draft.get("phase") == "ready" and DraftPath.finish_due(s):
		s.draft.grand = true


## Draft & Craft's tighter run (MECHANICS.md "F9", 2026-12-14): no late reveal of a mat it has played on;
## the board's packs are single cards and upgrades (an open one stays as it is).
static func _draft_v11(s: Dictionary) -> void:
	s.matExpandSeen = Mat.stage(s)
	var packs: Array = s.draft.get("nodes", []).filter(func(d): return d.k == "pack")
	for i in packs.size():
		packs[i].k = "card" if i % 2 else "up"
		packs[i].erase("tier")
	for o in [s.get("order"), s.draft.get("rival", {}).get("order")] + s.draft.get("rivals", {}).values().map(func(r): return r.get("order")):
		if o == null:
			continue
		o.id = {"highVoltage": "shortCircuit", "ovenTimer": "dayOld"}.get(o.id, o.id)  # its station's new rule
		if o.id == "eclipse":
			o.of = DraftStations.main_suit(s)


## Capstones aren't built any more (2026-12-10): one still waiting for it is owned, as a new one is.
static func _draft_v12(s: Dictionary) -> void:
	s.items = Util.get_or(s, "items", []) + Util.get_or(s.draft, "caps", [])
	s.draft.erase("caps")


## Black Hole and Crystal are gone (the user, 2026-12-16): out of a galactic pack on offer.
static func _draft_v13(s: Dictionary) -> void:
	var gone := ["black_hole", "crystal"]
	if s.draft.get("phase") == "galactic":
		s.draft.opts = s.draft.get("opts", []).filter(func(id): return not gone.has(id))
	if gone.has(s.draft.get("cosmic", {}).get("id")):
		s.draft.erase("cosmic")


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


## Awards every trophy this completed run qualifies for that wasn't already
## earned today, once a run (its end screen is back at every launch); returns
## them (with "again": n on a repeat). The run counts
## toward the across-run totals once (Game.state.lifetimeCounted).
func award_trophies() -> Array:
	if Game.state.get("dev") or Game.state.get("mode") in ["zen", "draft", "mission"] or (not Game.state.get("runComplete") and not Game.state.get("craftedEverything")):
		return []
	if not Game.state.get("lifetimeCounted"):
		if not prefs.get("lifetime") is Dictionary:
			prefs.lifetime = {"runs": 0, "items": 0, "capCount": 0, "caps": []}
		var L: Dictionary = prefs.lifetime
		L.runs += 1
		L.items += Game.state.items.size()
		for c in Trophies.run_caps(Game.state):
			L.capCount += 1
			if not L.caps.has(c):
				L.caps.append(c)
		Game.state.lifetimeCounted = true
	var day := Trophies.local_day(0)
	var won := []
	var stars := 0
	var had: Array = Util.get_or(Game.state, "trophiesWon", [])
	for t in Trophies.all():
		var g = trophies.get(t.id)
		if had.has(t.id) or (g != null and Util.get_or(g, "last", g.at) == day) or not t.test.call(Game.state, prefs):
			continue
		var w: Dictionary = t.duplicate()
		if g != null:
			g.n = Util.get_or(g, "n", 1) + 1
			g.last = day
			stars += int(Data.t("STARS_TROPHY_AGAIN"))
			w.again = g.n
		else:
			trophies[t.id] = {"at": day, "last": day, "n": 1}
			stars += int(Data.t("STARS_TROPHY"))
		won.append(w)
		had.append(t.id)
	Game.state.trophiesWon = had
	if autosave:
		_write(TROPHY_PATH, trophies)
	grant_stars(stars)
	Game._changed()
	return won


## A normal game played to its end (its final check in History): New Game
## then offers the modes (ModePick). Older entries have no mode: Classic.
## Remembered once true: History keeps only the last HISTORY_MAX runs, and
## 50 runs of other modes pushed the finished one out (no mode pick again).
func finished_classic() -> bool:
	if prefs.get("modesOpen") == true:
		return true
	prefs.modesOpen = history.any(func(e): return e.get("mode", "classic") in ["classic", null] 		and Util.get_or(e, "checks", []).any(func(c): return c.get("final") == true))
	return prefs.modesOpen


## The capstones made in a normal game (Classic or Hard, the one going too):
## the cards they unlock are known, so the Combo Lab, Zen Mode and Missions
## may show them.
func seen_capstones() -> Array:
	var out: Array = prefs.get("capstonesEverCrafted", []).duplicate()
	for h in history:
		if h.get("mode", "classic") in ["classic", "hard", null]:
			out += h.get("capstones", [])
	return out


## The missions that show: those whose cards have all been seen in Classic.
func missions() -> Array:
	var seen := seen_capstones()
	return Data.t("MISSIONS").filter(func(m): return Missions.needs_seen(m).all(func(c): return seen.has(c)))


## The ones that can be played: those done, and the next two.
func open_missions() -> Array:
	var todo := missions().filter(func(m): return mission_stars(m.id) == 0).slice(0, 2)
	return missions().filter(func(m): return todo.has(m) or mission_stars(m.id) > 0)


func mission_stars(id: String) -> int:
	return int(Util.get_or(prefs, "missions", {}).get(id, 0))


func mission_done(id: String, stars: int) -> void:
	var best: Dictionary = Util.get_or(prefs, "missions", {})
	best[id] = maxi(stars, mission_stars(id))
	prefs.missions = best


## The ghosts list written (Ghost Race, MECHANICS.md "F12").
func save_ghosts() -> void:
	if autosave:
		_write(GHOSTS_PATH, ghosts)


## A ghost fetched by its code (GhostCodes.download), on top; the same code again replaces it.
func add_ghost(g: Dictionary) -> void:
	ghosts = ghosts.filter(func(x): return x.get("code") != g.code)
	ghosts.push_front(g)
	save_ghosts()


## A Ghost Race just finished: kept as a ghost, once (a dev run's never).
func keep_ghost() -> void:
	var s := Game.state
	if not DraftRace.on(s) or not s.draft.race.get("done") or s.draft.race.get("kept") or s.get("dev"):  # only a run that reached the finish
		return
	s.draft.race.kept = true
	ghosts.push_front(DraftRace.to_ghost(s))
	if autosave:
		_write(GHOSTS_PATH, ghosts)


## recordHistory(): the finished run, for the History screen and exports.
func record_history() -> void:
	if int(Game.state.get("visits", 0)) <= 0 or Game.state.get("mode") == "mission":  # also no run at all (first launch); a mission keeps its stars
		return
	var pts: Dictionary = Data.t("ITEM_POINTS")
	var item_score := 0.0
	for n in Game.state.items:
		item_score += pts.get(n, 0)
	var dev: bool = Game.state.get("dev") == true
	var list := dev_history if dev else history
	list.push_front({"mode": Game.state.get("mode"), "date": Time.get_datetime_string_from_system(true) + "Z",
		"visits": Draft.beaten(Game.state) if Draft.on(Game.state) else Game.state.visits, "score": Util.js_round(Util.get_or(Game.state, "bestMatScore", 0)), "itemScore": item_score,
		"checks": Util.get_or(Game.state, "checkLog", []).duplicate(true), "capstones": Trophies.run_caps(Game.state),
		"visitLog": Util.get_or(Game.state, "visitLog", []).duplicate(true),
		"bingoCard": Game.state.bingoCard.duplicate() if Game.state.get("bingoCard") != null else null,
		"bingoLinesCompleted": Util.get_or(Game.state, "bingoLinesCompleted", []).duplicate()})
	if Draft.on(Game.state):  # its choices and the deck at the end, for a shared run code
		list[0].draft = Util.get_or(Game.state.draft, "log", []).duplicate(true)
		list[0].deck = Game.state.items.duplicate()
	if dev:
		list[0].dev = true
	list.resize(mini(list.size(), int(Data.t("HISTORY_MAX"))))
	if autosave:
		_write(DEV_HISTORY_PATH if dev else HISTORY_PATH, list)



# ---- collections, Stars and clues; saved layouts (mat-layouts.js; prefs)

func _found() -> Array:
	if prefs.get("everUnlockedMatCollections") == null:
		prefs.everUnlockedMatCollections = []
	return prefs.everUnlockedMatCollections


## A collection complete on the mat that hasn't been discovered yet (the
## screen shows "New collection!"), or null.
func undiscovered_on_mat() -> Variant:
	for c in Mat.completed_in(Mat.on_mat(Game.state)):
		if not _found().has(c.id):
			return c
	return null


## "Add to Collections": discovered for good, one Star.
func discover_collection(id: String) -> void:
	if _found().has(id):
		return
	_found().append(id)
	if prefs.get("collectionClues") is Dictionary:
		prefs.collectionClues.erase(id)
	grant_stars(int(Data.t("STARS_DISCOVERY")))
	Game._changed()


## drawCollectionClue(): one more item of a random hidden collection,
## preferring ones without a clue yet; its last item discovers it.
func _draw_clue() -> Variant:
	if not prefs.get("collectionClues") is Dictionary:
		prefs.collectionClues = {}
	var clues: Dictionary = prefs.collectionClues
	var hidden := Mat.collections().filter(func(c): return not _found().has(c.id))
	if hidden.is_empty():
		return null
	var fresh := hidden.filter(func(c): return not clues.has(c.id))
	var c: Dictionary = Rng.pick(fresh if not fresh.is_empty() else hidden)
	var known: Array = clues.get(c.id, [])
	var item = Market.shuffle(c.items.filter(func(n): return not known.has(n)))[0]
	clues[c.id] = known + [item]
	var discovered: bool = clues[c.id].size() >= c.items.size()
	if discovered:
		_found().append(c.id)
		clues.erase(c.id)
	return {"c": c, "item": item, "known": c.items if discovered else clues[c.id], "discovered": discovered}


## buyClues(n): CLUE_COST Stars each, as many as Stars allow. Returns the clues.
func buy_clues(n: int) -> Array:
	n = mini(n, int(Util.get_or(prefs, "stars", 0)) / int(Data.t("CLUE_COST")))
	var got := []
	for i in n:
		var clue = _draw_clue()
		if clue == null:
			break
		got.append(clue)
	prefs.stars -= got.size() * int(Data.t("CLUE_COST"))
	Game._changed()
	return got


func save_layout(name: String) -> void:
	if name.strip_edges() == "":
		return
	if prefs.get("savedMatLayouts") == null:
		prefs.savedMatLayouts = []
	prefs.savedMatLayouts.append({"name": name.strip_edges(), "items": Game.state.mat.duplicate()})
	Game._changed()


func load_layout(i: int) -> void:
	var L: Array = Util.get_or(prefs, "savedMatLayouts", [])
	if i >= 0 and i < L.size():
		Game.place_mat_cards(L[i].items)


func delete_layout(i: int) -> void:
	var L: Array = Util.get_or(prefs, "savedMatLayouts", [])
	if i >= 0 and i < L.size():
		L.remove_at(i)
		Game._changed()
