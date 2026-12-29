## What's kept across runs: prefs (pins, Stars, collections found, totals),
## trophies, run history, saved layouts; and saving it all, with the run
## (Game.state). Rules of a run live in game.gd.
extends Node

## Kept across runs; not part of the rules lock.
const DEFAULT_PREFS := {"pinnedItems": [], "capstonesEverCrafted": [], "playDays": [], "stars": 0,
	"minigamesEnabled": false,
	"lowMotion": false, "vibration": true,
	"autoTrackOnPin": false, "pinAsked": false}  # pinAsked: "Don't ask again" ticked on the first-pin window
var _pending := false  # a save_all() waiting for the frame's end
var _pending_run = null  # the run it saves (null: prefs only)
var prefs: Dictionary = DEFAULT_PREFS.duplicate(true)


# ---- pins (prefs)

## Tips hidden for good with their ✕.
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



# ---- saving the run and what's kept across runs

const SAVE_PATH := "user://save.json"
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
## Ghosts fetched by their code, newest first (MECHANICS.md "F12"): as DraftRace.to_ghost() makes them.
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


## The saved run (if any), prefs, trophies and history.
func load_all() -> void:
	flush()
	prefs.merge(_read(PREFS_PATH, {}), true)
	trophies = _read(TROPHY_PATH, {})
	history = _read(HISTORY_PATH, [])
	dev_history = _read(DEV_HISTORY_PATH, [])
	ghosts = _read(GHOSTS_PATH, []).filter(func(g): return int(g.get("v", 1)) >= DraftRace.FORMAT)  # older ones can't be raced (2026-12-20)
	var saved = _read(SAVE_PATH, null)
	Game.state = Game.fresh_state()
	if saved is Dictionary:
		Game.state.merge(SaveUpgrade.upgrade(saved), true)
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
		out.saveVersion = SaveUpgrade.VERSION
		_write(SAVE_PATH, out)
		_pending_run = null
	if not Game.ctx.get("demo"):  # Quick Rules' pins and switches are its own (the real ones come back at its end)
		_write(PREFS_PATH, prefs)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_PREDELETE]:
		flush()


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


const MODES_AFTER := 2  # challenges played in one Classic game (turn 6; the user, 2026-12-20: was a whole game)

## Two challenges played in a Classic game, the one going or one in History: New
## Game then offers the modes (ModePick), and the player is told once (ModesOpen).
## Older entries have no mode: Classic. Remembered once true (prefs):
## History keeps only the last HISTORY_MAX runs.
func modes_open() -> bool:
	if prefs.get("modesOpen") == true:
		return true
	var played := func(run: Dictionary, checks: String) -> bool:
		return run.get("mode", "classic") in ["classic", null] and not run.get("dev") and Util.get_or(run, checks, []).size() >= MODES_AFTER
	prefs.modesOpen = played.call(Game.state, "checkLog") or history.any(played.bind("checks"))
	prefs.modesNews = prefs.modesOpen
	return prefs.modesOpen


## The player knows of the modes: not said again.
func modes_seen() -> void:
	if prefs.get("modesNews"):
		prefs.modesNews = false
		save_all()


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


## The ghosts to race: those fetched, then the finished runs' own (History keeps them).
func all_ghosts() -> Array:
	return ghosts + history.filter(func(h): return h.has("ghost")).map(func(h): return h.ghost)


## Both history lists written (a run just got its share code).
func save_history() -> void:
	if autosave:
		_write(HISTORY_PATH, history)
		_write(DEV_HISTORY_PATH, dev_history)


## A ghost fetched by its code (GhostCodes.download), on top; the same code again replaces it.
func add_ghost(g: Dictionary) -> void:
	ghosts = ghosts.filter(func(x): return x.get("code") != g.code)
	ghosts.push_front(g)
	save_ghosts()


## The finished run, for the History screen and exports.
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
		if DraftMerge.on(Game.state):
			list[0].merge = true
		list[0].seed = Game.state.draft.get("seed")
		if DraftRace.can_keep(Game.state):
			list[0].ghost = DraftRace.to_ghost(Game.state)
	if dev:
		list[0].dev = true
	list.resize(mini(list.size(), int(Data.t("HISTORY_MAX"))))
	if autosave:
		_write(DEV_HISTORY_PATH if dev else HISTORY_PATH, list)



# ---- collections, Stars and clues; saved layouts (prefs)

func _found() -> Array:
	if prefs.get("everUnlockedMatCollections") == null:
		prefs.everUnlockedMatCollections = []
	return prefs.everUnlockedMatCollections


func is_found(id: String) -> bool:
	return _found().has(id)


## The collections complete on the mat that haven't been discovered yet
## (CollectionFound shows them).
func undiscovered_on_mat() -> Array:
	return Mat.completed_in(Mat.on_mat(Game.state)).filter(func(c): return not is_found(c.id))


## "Add to Collections": discovered for good, one Star.
func discover_collection(id: String) -> void:
	if _found().has(id):
		return
	_found().append(id)
	if prefs.get("collectionClues") is Dictionary:
		prefs.collectionClues.erase(id)
	grant_stars(int(Data.t("STARS_DISCOVERY")))
	Game._changed()


## One more item of a random hidden collection,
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
