## Draft & Craft's breakpoints (DRAFT_TIERS): whole runs played by the
## simulator's card player, its elements kept for the shops.
##   Godot_console.exe --headless --path godot res://tests/sims/draft_sim.tscn -- --runs 100
## Prints, per challenge, the scores every run would reach (no run ends:
## 10th, 20th, 50th, 75th and 92nd percentile: the breakpoints to copy), then
## how many runs the breakpoints in the data now would let through.
extends "res://tests/sims/sim.gd"


## --skill weak, mid (default) or good: how it picks cards and packs. --free: the
## scores whatever the breakpoints (no run ends); else a run ends as in the game.
func _ready() -> void:
	Progress.autosave = false
	Progress.prefs.devMode = false
	var args := OS.get_cmdline_user_args()
	seed(int(_arg(args, "--seed", "1")))
	skill = _arg(args, "--skill", "mid")
	var free := args.has("--free")
	var runs := int(_arg(args, "--runs", "100"))
	var scores := range(MOST).map(func(_i): return [])
	var totals := range(MOST).map(func(_i): return [])
	var gaps := {}  # mat challenges between two stations: how often
	var by_stop := {}  # the stop: those gaps
	var foes := []  # the opening's: [its score, ours]
	var stations := []
	var lost := [0, 0]  # runs ended by a mat challenge, by a station
	for r in runs:
		Game.start_draft()
		s = Game.state
		Draft.begin(s, Rng.pick(s.draft.opts))
		while Draft.phase(s) == "packs":
			DraftPacks.open_start_pack(s)
		Draft.welcome(s)
		while not DraftPay.gathering(s).is_empty():  # the opening's gift
			DraftPay.gather(s, DraftPay.gathering(s).opts[0])
		var since := 0
		var raw := []
		while not s.ended:
			_settle()
			var i := int(s.draft.n) - 1
			Game.start_draft_check()
			_play_hand(false)
			for c in Mat.caps_owned(s):
				DraftPay.activate(s, c)
			var total: float = Game.mat_score().total
			scores[i].append(total)
			var foe = DraftStations.rival(s, int(s.visits))
			if foe != null and i > 0:
				gaps[since] = gaps.get(since, 0) + 1
				by_stop[int(s.draft.stop)] = by_stop.get(int(s.draft.stop), []) + [since]
			elif foe != null:
				foes.append([foe.score, total])
			since = 0 if foe != null else since + 1
			raw.append([total, foe.score if foe != null else 0])
			var tier := Orders.reward_for(total, int(s.visits))
			if tier == 0 and not free:
				lost[int(foe != null)] += 1
			s.checkLog.append({"v": s.visits, "q": total})
			totals[i].append(Draft.quarks(s))
			s.erase("hand")
			Draft.finish(s, maxi(1, tier) if free else tier)
			if not s.ended:
				_settle()
		stations.append(int(s.draft.stop) + 1)
		if args.has("--raw"):  # each run's scores, for tuning by hand: [score, the station's (0: a mat challenge)]
			print("RAW ", JSON.stringify(raw))
	var pct := func(a: Array) -> String:
		a.sort()
		return ", ".join([0.1, 0.2, 0.5, 0.75, 0.92].map(func(p): return str(int(a[int(p * (a.size() - 1))])))) if not a.is_empty() else "-"
	for i in scores.size():
		if scores[i].is_empty():
			break
		print("%2d  [%s]  total [%s]  now %s  played: %d%%" % [i + 1, pct.call(scores[i]), pct.call(totals[i]), Draft.breakpoints(i + 1).map(func(x): return int(x)), 100 * scores[i].size() / runs])
	print("opening beaten: %d%%, its score [%s], ours [%s]" % [100 * foes.filter(func(f): return f[1] >= f[0]).size() / runs, pct.call(foes.map(func(f): return f[0])), pct.call(foes.map(func(f): return f[1]))])
	print("mats between stations: ", gaps, "  by stop: ", by_stop.keys().map(func(k): return "%d: %.1f" % [k, by_stop[k].reduce(func(a, x): return a + x, 0.0) / by_stop[k].size()]))
	print("stations met [%s]  lost to mats %d, to stations %d" % [pct.call(stations), lost[0], lost[1]])
	get_tree().quit(0)


var skill := "mid"
const MOST := 60  # challenges in a run, at most


func _draw_syms(h: Dictionary, final: bool) -> Array:
	return super(h, final) if Draft.grand(s) else []


## A card's worth to the deck: its points, and the cards it makes sets with (good).
func _worth(n: String) -> float:
	var c: Dictionary = Mat.card(s, n)
	var kin := 0
	if skill == "good":
		for x in s.items:
			var m: Dictionary = Mat.card(s, x)
			if not Mat.is_capstone(m) and x != n and (m.stations.any(func(st): return c.stations.has(st)) or m.pips.any(func(p): return c.pips.has(p))):
				kin += 1
	return c.points * (1.0 + 0.15 * kin)


var looked := ""  # the challenge whose shop's badges were looked at


## Every choice made until the next challenge waits.
func _settle() -> void:
	if not DraftPay.gathering(s).is_empty():
		while not DraftPay.gathering(s).is_empty():  # a station's: each activity
			DraftPay.gather(s, DraftPay.gathering(s).opts[0])
	while not s.ended and (Draft.phase(s) != "ready" or not DraftPath.prize(s).is_empty()):
		if not DraftPath.prize(s).is_empty():  # the board's nodes: every card
			DraftPath.take_prize(s)
			continue
		match Draft.phase(s):
			"pick", "shop":  # its badges, then the packs that can be paid for, the first first
				var at: String = "%d" % int(s.draft.n)
				if at != looked and DraftShop.open_badges(s):
					looked = at
					continue
				var ps: Array = s.draft.opts.filter(func(p): return DraftPay.can_open(s, p))
				if ps.is_empty() or not DraftPacks.choose_pack(s, ps[0].name):
					DraftShop.leave(s)
			"badges":  # a scoring one if there is one
				var sc: Array = s.draft.opts.filter(func(b): return Data.t("BADGE_BY_ID")[b].kind == "score")
				if not DraftStations.choose_badge(s, (sc if not sc.is_empty() else s.draft.opts)[0]):  # too dear: none
					DraftStations.choose_badge(s, "")
			"galactic":  # the first effect; its cards: the best ones (Black Hole: the worst)
				DraftGalactic.choose_galactic(s, s.draft.opts[0])
				while s.draft.has("cosmic") and not DraftGalactic.cosmic_cards(s).is_empty():
					var cs: Array = DraftGalactic.cosmic_cards(s)
					cs.sort_custom(func(a, b): return Mat.card(s, a).points > Mat.card(s, b).points)
					DraftGalactic.cosmic_card(s, cs[-1] if s.draft.cosmic.id == "black_hole" else cs[0])
				DraftGalactic.cosmic_done(s)
			"cards":  # the best one (weak: any), or none
				var best: Array = s.draft.opts.filter(func(c): return Draft.can_take(s, c))
				best.sort_custom(func(a, b): return _worth(a) > _worth(b))
				if best.is_empty() or s.elements.values().reduce(func(a, x): return a + x, 0.0) < 4 and s.items.size() > 9 and Rng.next() < 0.5:
					DraftPacks.skip(s)
				else:
					DraftPacks.choose_card(s, Rng.pick(best) if skill == "weak" else best[0])
			"sell": DraftPay.sell(s, [])
			"map": Draft.advance(s)
			"stations": DraftStations.choose_station(s, s.draft.opts[0 if skill == "good" else 1])
