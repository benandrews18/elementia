## The fewest turns each mission takes (its 3-star number), by searching every
## route with sensible crafting: a person may beat it, rarely.
##   Godot_console.exe --headless --path godot res://tests/sims/missions_sim.tscn [-- --only id]
## For a score mission: the best mat after each turn too.
extends Node

const BEAM := 700
var _mats := {}


func _ready() -> void:
	Progress.autosave = false
	var args := OS.get_cmdline_user_args()
	var only := args[args.find("--only") + 1] if args.has("--only") else ""
	for m in Data.t("MISSIONS"):
		if only == "" or m.id == only:
			var r := solve(m)
			print("%-10s turns %s  fewest %d  %s" % [m.id, m.turns.map(func(t): return int(t)), r.turns, " > ".join(r.route)])
	get_tree().quit(0)


## {turns (0: not within the limit), route}
func solve(m: Dictionary) -> Dictionary:
	Game.start_mission(m.id)
	var level := [[Game.state, [m.start]]]
	for turn in range(1, Missions.limit(m) + 1):
		var found := {}
		for node in level:
			Game.state = node[0]
			Game.ctx.current = node[1][-1]
			Game.do_roll()
			_craft_all(m)
			var key := str([node[1][-1], Game.state.items, Game.state.elements])
			var worth := 0.0
			if m.has("score"):
				for n in Game.state.items:
					worth += Data.t("ITEM_POINTS").get(n, 0)
			else:
				var left := {}
				for n in m.craft.filter(func(n): return not Catalog.owns(Game.state, n)):
					for x in [n] + Catalog.still_needed(Game.state, n):
						left[x] = true
				worth = -left.size()
			found[key] = [worth, node[0], node[1]]
		var all := found.values()
		all.sort_custom(func(a, b): return a[0] > b[0])
		if m.has("score"):  # the mats of the routes with the most points
			all = all.slice(0, 40)
			for x in all:
				x[0] = _best_mat(x[1])
			all.sort_custom(func(a, b): return a[0] > b[0])
		if m.has("score"):
			print("  turn %d: best mat %d" % [turn, int(all[0][0])])
		if all[0][0] >= (float(m.score) if m.has("score") else 0.0):
			return {"turns": turn, "route": all[0][2]}
		level = []
		for x in all.slice(0, BEAM if m.has("craft") else 40):
			for to in Data.t("MAP_ADJ")[x[2][-1]]:
				Game.state = x[1].duplicate(true)
				Game.state.lastStation = x[2][-1]
				Game.go_station(to, false)
				level.append([Game.state, x[2] + [to]])
	return {"turns": 0, "route": level[0][1]}


## Crafts what the goal still needs here (a score: anything), converting
## spare elements for what's short.
func _craft_all(m: Dictionary) -> void:
	var again := true
	while again and not Game.state.ended:
		again = false
		var want := {}
		for n in m.get("craft", []):
			if not Catalog.owns(Game.state, n):
				for x in [n] + Catalog.still_needed(Game.state, n):
					want[x] = true
		var here := StationScreen.shop_entries(Game.ctx.current).filter(func(e): return not Catalog.owns(Game.state, e.name) and (want.has(e.name) or m.has("score")))
		here.sort_custom(func(a, b): return a.points > b.points)
		for e in here:
			if _make(e, want):
				again = true
				break


func _make(e: Dictionary, want: Dictionary) -> bool:
	var need := Catalog.needs_of(e.reqs)
	if not need.items.all(func(i): return Catalog.owns(Game.state, i.name)):
		return false
	var keep: Dictionary = Game.state.elements.duplicate()
	var reserve := {}
	for n in want:
		var els: Dictionary = Catalog.needs_of(Catalog.entry(n).reqs).els
		for sym in els:
			reserve[sym] = reserve.get(sym, 0) + els[sym]
	for k in 4:
		if Catalog.can_craft(Game.state, e) and Game.suit_cost_payable(e.name) and Game.craft(e.name, Game.suggest_suit_picks(e.name)):
			return true
		var short := ""
		for sym in need.els:
			if Catalog.count(Game.state, sym) < need.els[sym]:
				short = sym
		if short == "":
			for su in Game.suit_cost_need(e.name):
				if Game.suit_surplus(su, need.els) < Game.suit_cost_need(e.name)[su]:
					short = Data.t("SUIT_CORE_ELEMENTS")[su][0]
		var spare: Array = Game.state.elements.keys().filter(func(sym): return sym != short and Catalog.count(Game.state, sym) >= 3 + need.els.get(sym, 0))
		if short == "" or spare.is_empty():
			break
		spare.sort_custom(func(a, b): return Catalog.count(Game.state, a) - reserve.get(a, 0) > Catalog.count(Game.state, b) - reserve.get(b, 0))
		Game.convert_elements(spare[0], short)
	Game.state.elements = keep
	return false


## The best mat these items make: each start card, then the best card added
## each time, then swaps.
func _best_mat(s: Dictionary) -> float:
	var items: Array = s.items.filter(func(n): return Catalog.mat_card(n) != null and not Mat.is_capstone(Catalog.mat_card(n)))
	items.sort()
	var key := str(items, Mat.caps_owned(s))
	if _mats.has(key):
		return _mats[key]
	var t := {"items": s.items, "demoStage": s.demoStage, "visits": 1}
	var total := func(names: Array) -> float:
		t.mat = names
		var cards := Mat.on_mat(t)
		return Mat.score(cards, t, {}).total if Mat.fits(cards, int(s.demoStage)) else -1.0
	var best := 0.0
	for first in items:
		var mat := [first]
		var now: float = total.call(mat)
		while true:
			var pick := []
			for n in items.filter(func(x): return not mat.has(x)):
				for tryit in [mat + [n]] + range(mat.size()).map(func(i): return mat.slice(0, i) + mat.slice(i + 1) + [n]):
					var v: float = total.call(tryit)
					if v > now:
						now = v
						pick = tryit
			if pick.is_empty():
				break
			mat = pick
		best = maxf(best, now)
	_mats[key] = best
	return best
