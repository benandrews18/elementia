## Quick Draft played the way the user plays it (habits read from their shared runs in playtests/,
## 2026-12-20): Tier IV and galactic packs always taken, cards and packs that suit the deck, the
## weakest 2-3 cards sold after each station, the hardest station of the 3 more than half the time,
## the capstone's button whenever it can be paid.
##   Godot_console.exe --headless --path godot --quit-after 400000 res://tests/sims/you_sim.tscn -- --runs 40 --seed 1
##     [--cap Robot] [--stops 1000,3500,...] [--grow 1,2,3] [--full]
## One JSON line a run: {cap, q: each score, st: [challenge, to beat, scored], at: the challenge each stop was passed}.
extends "res://tests/sims/draft_sim.gd"

const STATION_ODDS := [0.2, 0.25, 0.55]  # easiest to hardest: 19 choices in 4 runs
const KEEP := 12  # their decks end at 13 to 16 cards


func _ready() -> void:
	Progress.autosave = false
	Progress.prefs.devMode = false
	var args := OS.get_cmdline_user_args()
	var quick := not args.has("--full")
	seed(int(_arg(args, "--seed", "1")))
	skill = "good"
	P.whole_play = true
	for k in [["--stops", "DRAFT_QUICK_STOPS" if quick else "DRAFT_STOPS"], ["--grow", "DRAFT_QUICK_GROW_AT" if quick else "DRAFT_GROW_AT"]]:
		var v := _arg(args, k[0], "")
		if v != "":
			Data.t(k[1]).assign(Array(v.split(",")).map(func(x): return int(x)))
	var caps: Array = Data.t("CAPSTONES")
	var cap := _arg(args, "--cap", "")
	for r in int(_arg(args, "--runs", "40")):
		Game.start_draft(false, {}, "", quick)
		s = Game.state
		var mine: String = cap if cap != "" else caps[r % caps.size()]
		s.draft.opts[0] = mine
		Draft.begin(s, mine)
		while Draft.phase(s) == "packs":
			DraftPacks.open_start_pack(s)
		Draft.welcome(s)
		var out := {"cap": mine, "q": [], "st": [], "at": []}
		while not s.ended and int(s.draft.n) <= 45:
			_settle()
			if s.ended:  # past the finish at a station: the board ends it
				break
			var n := int(s.draft.n)
			var stop := int(s.draft.get("stop", 0))
			Game.start_draft_check()
			Game.deal_hand()
			for i in 2:  # the button before the cards or, if it needs some down or discarded, after
				_press()
				_play_hand(false)
			var total: float = Game.mat_score().total
			var foe = DraftStations.rival(s, int(s.visits))
			if foe != null:
				out.st.append([n, int(foe.score), int(total)])
			out.q.append(int(total))
			Game.finish_draft_check()
			if int(s.draft.get("stop", 0)) > stop:
				out.at.append(n)
		out.won = s.draft.get("won", false)
		out.deck = s.items.size()
		print("RUN ", JSON.stringify(out))
	print("you_sim: DONE")
	get_tree().quit(0)


func _press() -> void:
	for c in Mat.caps_owned(s):
		if DraftPay.activate(s, c):
			for i in 4:
				var opts: Array = DraftCaps.press_cards(s)
				if opts.is_empty():
					break
				opts.sort_custom(func(a, b): return Mat.card(s, a).points > Mat.card(s, b).points)
				DraftCaps.press_pick(s, opts[0])
			DraftCaps.press_done(s)


## How well a pack suits the deck.
func _suits_deck(p: Dictionary) -> float:
	if p.kind == "top":
		return 1e6
	if p.kind == "galactic":
		return 1e5
	return s.items.filter(func(n):
		var c: Dictionary = Mat.card(s, n)
		return c.pips.has(p.name) or c.stations.has(p.name)).size() * (1.0 if p.kind == "suit" else 1.5)


func _settle() -> void:
	for guard in 60:
		if s.ended:
			return
		if not DraftPay.gathering(s).is_empty():
			DraftPay.gather(s, DraftPay.gathering(s).opts[0])
			continue
		if not DraftPath.prize(s).is_empty():  # the board's finds: every card
			DraftPath.take_prize(s)
			continue
		match Draft.phase(s):
			"pick":
				var ps: Array = s.draft.opts.duplicate()
				ps.sort_custom(func(a, b): return _suits_deck(a) > _suits_deck(b))
				DraftPacks.choose_pack(s, ps[0].name)
			"sell":
				var out := []
				var deck: Array = s.items.filter(func(n): return DraftPay.sellable(s, n))
				deck.sort_custom(func(a, b): return _worth(a) < _worth(b))
				for n in deck.slice(0, mini(DraftPay.most_sold(s), maxi(0, deck.size() - KEEP))):
					if DraftPay.sale_fits(out + [n]):
						out.append(n)
				DraftPay.sell(s, out)
				if Draft.phase(s) == "sell":
					DraftPay.sell(s, [])
			"stations":
				var r := randf()
				DraftStations.choose_station(s, s.draft.opts[0 if r < STATION_ODDS[0] else 1 if r < STATION_ODDS[0] + STATION_ODDS[1] else -1])
			"ready":
				return
			_:
				_one()


## One of draft_sim's own choices (badge, galactic effect, card, the board).
func _one() -> void:
	match Draft.phase(s):
		"map": Draft.advance(s)
		"badges":
			var sc: Array = s.draft.opts.filter(func(b): return Data.t("BADGE_BY_ID")[b].kind == "score")
			for b in sc + s.draft.opts:
				if DraftStations.choose_badge(s, b, str(Badges.held(s)[0]) if Badges.full(s) else ""):
					return
			DraftStations.choose_badge(s, "")
		"galactic":
			DraftGalactic.choose_galactic(s, s.draft.opts[0])
			while s.draft.has("cosmic") and not DraftGalactic.cosmic_cards(s).is_empty():
				var cs: Array = DraftGalactic.cosmic_cards(s)
				cs.sort_custom(func(a, b): return _worth(a) > _worth(b))
				DraftGalactic.cosmic_card(s, cs[-1] if s.draft.cosmic.id == "black_hole" else cs[0])
			DraftGalactic.cosmic_done(s)
		"cards":
			var best: Array = s.draft.opts.filter(func(c): return DraftPay.can_buy(s, c))
			best.sort_custom(func(a, b): return _worth(a) > _worth(b))
			if best.is_empty():
				DraftPacks.skip(s)
			else:
				DraftPacks.choose_card(s, best[0])
