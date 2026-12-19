## Item and station lookups over the exported tables (model.js,
## crafting.js). Pure functions of the data; `s` is the run state where a
## rule needs it.
class_name Catalog

static var _first_entry: Dictionary  # item name -> its first ENTRIES row (JS ENTRIES.find)


static func entry(name: String) -> Variant:
	if _first_entry.is_empty():
		for e in Data.t("ENTRIES"):
			if not _first_entry.has(e.name):
				_first_entry[e.name] = e
	var o = mirror_of(name)
	return _first_entry.get(name if o == null else o)


static func station(name: String) -> Dictionary:
	return Data.t("STATION_BY_NAME")[name]


static func mat_card(name: String) -> Variant:
	var c = Data.t("MAT_CARD_BY_NAME").get(name)
	if c == null and is_flood(name):
		return {"name": name, "points": 0, "tier": "FLOOD", "emoji": FLOOD, "station": "", "stations": [], "pips": [], "components": [], "flood": true}
	if c == null:
		var o = mirror_of(name)
		if o != null:
			c = Data.t("MAT_CARD_BY_NAME")[o].merged({"name": name, "emoji": MIRROR, "mirror": o}, true)
	return c


## A galactic pack's Mirror (the user, 2026-12-16): a run-only card under its own name ("Mirror", "Mirror 2", ...)
## that is the card it copied in all but its name and picture (Game.state.mirrors: name -> that card).
const MIRROR := "🪞"


static func mirror_of(name: String) -> Variant:
	var m = Game.state.get("mirrors") if Game.state is Dictionary else null
	return m.get(name) if m is Dictionary else null


## The Flood rule's cards (the user, 2026-12-19): "Flood", "Flood 2", ... in the hand and deck for that challenge
## only. The wave and nothing else: 0 points, no station, no suit, no recipe; never played, only discarded.
const FLOOD := "🌊"


static func is_flood(name: String) -> bool:
	return name == "Flood" or name.begins_with("Flood ") and name.trim_prefix("Flood ").is_valid_int()


## A card's name as shown: every Mirror says "Mirror", every Flood card "Flood".
static func shown(name: String) -> String:
	return "Mirror" if mirror_of(name) != null else "Flood" if is_flood(name) else name


## sortedDice(): a station's dice by atomic number.
static func sorted_dice(st: Dictionary) -> Array:
	var an: Dictionary = Data.t("ATOMIC_NUMBER")
	return Util.stable_sort(st.dice, func(a, b): return an.get(a, 999) - an.get(b, 999))


## needsOf(): elements needed (summed) and unique item ingredients.
static func needs_of(reqs: Array) -> Dictionary:
	var els := {}
	var items := []
	for r in reqs:
		if r.kind == "element":
			els[r.name] = els.get(r.name, 0) + 1
		elif not items.any(func(i): return i.name == r.name):
			items.append(r)
	return {"els": els, "items": items}


static func owns(s: Dictionary, name: String) -> bool:
	return s.items.has(name)


static func count(s: Dictionary, sym: String) -> float:
	return s.elements.get(sym, 0)


static func can_craft(s: Dictionary, e: Dictionary) -> bool:
	var n := needs_of(e.reqs)
	for sym in n.els:
		if count(s, sym) < n.els[sym]:
			return false
	return n.items.all(func(it): return owns(s, it.name))


## stillNeededClosure(): the unowned items in name's recipe tree (an owned
## one ends its branch), excluding name.
static func still_needed(s: Dictionary, name: String) -> Array:
	var needed := []
	var seen := {}
	var visit := func(items: Array, self_ref: Callable) -> void:
		for it in items:
			if owns(s, it.name):
				continue
			if not needed.has(it.name):
				needed.append(it.name)
			if seen.has(it.name):
				continue
			seen[it.name] = true
			var e = entry(it.name)
			if e != null:
				self_ref.call(needs_of(e.reqs).items, self_ref)
	var root = entry(name)
	if root != null:
		visit.call(needs_of(root.reqs).items, visit)
	return needed


## itemOpen(): not locked behind another item (UNLOCKED_BY), or that's owned.
static func item_open(s: Dictionary, name: String) -> bool:
	var by = Data.t("UNLOCKED_BY").get(name)
	if by != null and s.get("mode") == "draft":  # whatever the capstone, once seen in Classic or Hard (the user, 2026-12-14)
		return not hidden(s, name)
	return by == null or (owns(s, by) and not hidden(s, name))


## Zen Mode leaves out the end-game cards never seen in Classic (the user,
## 2026-12-03): s.unseen, their capstones.
static func hidden(s: Dictionary, name: String) -> bool:
	return Util.get_or(s, "unseen", []).has(Data.t("UNLOCKED_BY").get(name))


## componentClosure(): every item in name's recipe tree, excluding name.
static func component_closure(name: String) -> Array:
	var seen := {}
	var walk := func(n: String, self_ref: Callable) -> void:
		if seen.has(n):
			return
		seen[n] = true
		var e = entry(n)
		if e != null:
			for i in needs_of(e.reqs).items:
				self_ref.call(i.name, self_ref)
	var root = entry(name)
	if root == null:
		return []
	for i in needs_of(root.reqs).items:
		walk.call(i.name, walk)
	return seen.keys()


static func is_map_connected(a: Variant, b: Variant) -> bool:
	if a == null:
		return b != null and b != ""
	var adj: Dictionary = Data.t("MAP_ADJ")
	return a != "" and b != null and b != "" and adj.has(a) and adj[a].has(b)


## The stations a run has found (step 28, the user 2026-11-26): every one
## visited and their neighbours; all of them with the Helicopter (it flies
## anywhere). `left`: only the neighbours of these count (null: all visited).
static func found_stations(s: Dictionary, left: Variant = null) -> Dictionary:
	var out := {}
	if flies(s) or s.get("mode") == "mission":  # a mission is planned on the whole map
		for st in Data.t("MAP_NODE_POS").keys():
			out[st] = true
		return out
	var adj: Dictionary = Data.t("MAP_ADJ")
	var visited: Array = Util.get_or(s, "visitedStations", {}).keys()
	if s.get("lastStation") != null and not visited.has(s.lastStation):
		visited.append(s.lastStation)
	for st in visited:
		out[st] = true
		if left == null or (left as Array).has(st):
			for n in adj.get(st, []):
				out[n] = true
	return out


## Can travel anywhere: a Helicopter, or Zen Mode (the user, 2026-12-03).
static func flies(s: Dictionary) -> bool:
	return s.get("mode") == "zen" or Util.get_or(s, "items", []).has("Helicopter")  # (no run yet: no items)


## isMatCheckVisit() / isSunsetVisit(): never in Zen Mode or a mission (no
## challenges), nor again on the last turn once its final score is in (Overtime starts).
static func is_mat_check_visit(s: Dictionary) -> bool:
	var v := int(s.visits)
	if s.get("runComplete") and v == int(Data.t("RUN_COMPLETE_VISIT")):
		return false
	return not s.get("mode") in ["zen", "mission"] and v >= int(Data.t("MAT_CHECK_EVERY")) and v % int(Data.t("MAT_CHECK_EVERY")) == 0


static func is_sunset_visit(s: Dictionary) -> bool:
	var v := int(s.visits)
	return not s.get("mode") in ["zen", "mission"] and v > 0 and v % int(Data.t("MAT_CHECK_EVERY")) == 0
