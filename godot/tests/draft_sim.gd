## Draft & Craft's breakpoints (DRAFT_TIERS): whole runs played by the
## simulator's card player, its elements kept for the shops.
##   Godot_console.exe --headless --path godot res://tests/draft_sim.tscn -- --runs 100
## Prints, per challenge, the scores every run would reach (no run ends:
## 20th, 50th, 75th and 92nd percentile: the four breakpoints to copy), then
## how many runs the breakpoints in the data now would let through.
extends "res://tests/sim.gd"


func _ready() -> void:
	Progress.autosave = false
	Progress.prefs.devMode = false
	var args := OS.get_cmdline_user_args()
	seed(int(_arg(args, "--seed", "1")))
	var runs := int(_arg(args, "--runs", "100"))
	var scores := range(Draft.FINAL).map(func(_i): return [])
	var alive := range(Draft.FINAL).map(func(_i): return 0)
	for r in runs:
		Game.start_draft()
		s = Game.state
		Draft.begin(s, Rng.pick(s.draft.opts))
		while Draft.phase(s) == "packs":
			Draft.open_start_pack(s)
		var ok := true
		for i in Draft.FINAL:
			for c in Draft.caps(s).duplicate():  # built as soon as it's paid for
				if Draft.can_build(s, c):
					Draft.build(s, c, _picks(Draft.build_price(c)))
			Game.start_draft_check()
			_play_hand(false)
			var total: float = Game.mat_score().total
			scores[i].append(total)
			var tier := Orders.reward_for(total, int(s.visits))
			ok = ok and tier > 0
			alive[i] += int(ok)
			s.erase("hand")
			Draft.finish(s, maxi(1, tier))
			while not s.ended and Draft.phase(s) != "ready":
				match Draft.phase(s):
					"pick": Draft.choose_pack(s, s.draft.opts.filter(func(p): return p.kind != "galactic")[0].name)  # shortcut: galactic packs not played yet
					"cards":  # the most points it can pay for, else skip
						var best: Array = s.draft.opts.filter(func(c): return Draft.can_take(s, c) and Draft.can_pay(s, Draft.price(s, c)))
						best.sort_custom(func(a, b): return Catalog.mat_card(a).points > Catalog.mat_card(b).points)
						if best.is_empty():
							Draft.skip(s)
						else:
							Draft.choose_card(s, best[0], _picks(Draft.price(s, best[0])))
					"stations": Draft.choose_station(s, s.draft.opts[int(_arg(args, "--hard", "1"))])
	for i in Draft.FINAL:
		scores[i].sort()
		print("%2d  [%s]  now %s  still in: %d%%" % [i + 1, ", ".join([0.2, 0.5, 0.75, 0.92].map(func(p): return str(int(scores[i][int(p * (runs - 1))])))),
			Data.t("DRAFT_TIERS")[i].map(func(x): return int(x)), 100 * alive[i] / runs])
	get_tree().quit(0)


func _draw_syms(h: Dictionary, final: bool) -> Array:
	return super(h, final) if int(s.draft.n) == Draft.FINAL else []


## Elements that pay this price exactly ({sym: n}), the first of each suit first.
func _picks(p: Dictionary) -> Dictionary:
	var picks := {}
	for su in p.need:
		var left := int(p.need[su])
		for sym in Data.t("SUIT_CORE_ELEMENTS")[su]:
			var k := mini(left, int(Catalog.count(s, sym)))
			if k > 0:
				picks[sym] = k
				left -= k
	return picks
