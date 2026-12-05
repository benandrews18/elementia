## Draft & Craft's breakpoints (DRAFT_TIERS): whole runs played by the
## simulator's card player, its elements kept for the shops.
##   Godot_console.exe --headless --path godot res://tests/draft_sim.tscn -- --runs 100
## Prints, per challenge, the scores every run would reach (no run ends:
## 10th, 20th, 50th, 75th and 92nd percentile: the breakpoints to copy), then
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
		while not s.ended:
			for c in Draft.caps(s).duplicate():  # built as soon as it's paid for
				if Draft.can_build(s, c):
					Draft.build(s, c, _picks(Draft.build_price(c)))
					_settle(args)  # its bonus may come first (Fruit Cake's badges, Maglev's skip)
			if s.ended:
				break
			var i := int(s.draft.n) - 1  # Maglev's skip moves it on
			Game.start_draft_check()
			_play_hand(false)
			var total: float = Game.mat_score().total
			scores[i].append(total)
			var tier := Orders.reward_for(total, int(s.visits))
			ok = ok and tier > 0
			alive[i] += int(ok)
			s.erase("hand")
			Draft.finish(s, maxi(1, tier))
			_settle(args)
	for i in Draft.FINAL:
		scores[i].sort()
		print("%2d  [%s]  now %s  still in: %d%%" % [i + 1, ", ".join([0.1, 0.2, 0.5, 0.75, 0.92].map(func(p): return str(int(scores[i][int(p * (runs - 1))])))),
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


## Every choice made until the next challenge waits.
func _settle(args: PackedStringArray) -> void:
	while not s.ended and Draft.phase(s) != "ready":
		match Draft.phase(s):
			"pick": Draft.choose_pack(s, s.draft.opts[0].name)
			"badges":  # a scoring one if there is one
				var sc: Array = s.draft.opts.filter(func(b): return Data.t("BADGE_BY_ID")[b].kind == "score")
				Draft.choose_badge(s, (sc if not sc.is_empty() else s.draft.opts)[0])
			"galactic":  # the first effect; its cards: the best ones (Black Hole: the worst)
				Draft.choose_galactic(s, s.draft.opts[0])
				while s.draft.has("cosmic") and not Draft.cosmic_cards(s).is_empty():
					var cs: Array = Draft.cosmic_cards(s)
					cs.sort_custom(func(a, b): return Mat.card(s, a).points > Mat.card(s, b).points)
					Draft.cosmic_card(s, cs[-1] if s.draft.cosmic.id == "black_hole" else cs[0])
				Draft.cosmic_done(s)
			"cards":  # the most points it can pay for, else skip
				var best: Array = s.draft.opts.filter(func(c): return Draft.can_take(s, c) and Draft.can_pay(s, Draft.price(s, c)))
				best.sort_custom(func(a, b): return Catalog.mat_card(a).points > Catalog.mat_card(b).points)
				if best.is_empty():
					Draft.skip(s)
				else:
					Draft.choose_card(s, best[0], _picks(Draft.price(s, best[0])))
			"stations": Draft.choose_station(s, s.draft.opts[int(_arg(args, "--hard", "1"))])
