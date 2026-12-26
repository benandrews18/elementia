## Draft & Craft played the way the user plays it, from all their shared runs (playtests/, 2026-12-24;
## you_habits.json: tools/read_runs.py). A challenge: the capstone's button when it can be paid, the cards that don't
## fit the plan discarded, one card drawn with an element, then everything that scores together in one play.
## Between them: the card that makes the deck score most (their matching cards, silver and gold), the cards the deck
## doesn't use sold, badges and galactic effects as often as they take them, each of the 3 stations alike.
##   Godot_console.exe --headless --path godot --quit-after 400000 res://tests/sims/you_sim.tscn -- --runs 8 --seed 1
##     [--cap Robot] [--badge layers: held from the start, never swapped out] [--spend all] [--aim] [--stops 1000,3500,...] [--grow 1,2,3]
## One JSON line a run: {cap, q: each score, st: [challenge, to beat, scored], at: the challenge each stop was passed,
## press: button presses, deck, badges, el: elements left, cards: {played: [times, share of the score lost without it]}, offered: {card: times}, buys: tally,
## worth: {badge: [times, gain, times, gain]} to challenge 6 and after: how much more the same display scores with it
## (0.25: a quarter more), button: the same for an active Robot's, Fruit Cake's or Ecosystem's button,
## gold: [the first challenge begun with the capstone's whole set in the deck, turned gold, its x2] (0: never), goal: the set's cards the deck
## ended without}. Next to the real runs: read_runs.py <output>.
extends "res://tests/sims/draft_sim.gd"

const KEEP := 12  # their decks end at 10 to 20 cards
const PLATING := 0.05  # what each Metal paid is worth, as a share of the score: a card silver for good
const WEAK := 0.06  # a card adding less than this share of the play is discarded for a new one
const AFTER := ["Homestead", "Ecosystem"]  # buttons pressed once the cards are down: they need the display or the discards

var habits: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/sims/you_habits.json"))
var aim := false  # --aim: a player after the gold capstone: its set's cards, its station's packs and stops first, none of them sold
var forced := ""  # --badge
var pressed := 0
var shop := {}  # the shop open now: what was done in it
var tally := {}  # {packs, cards, badges, broke: the challenges after which no pack could be paid for, offers}
var frugal := true  # --spend all: packs even when the button can't be paid any more


func _ready() -> void:
	Progress.autosave = false
	Progress.prefs.devMode = false
	var args := OS.get_cmdline_user_args()
	seed(int(_arg(args, "--seed", "1")))
	skill = "good"
	forced = _arg(args, "--badge", "")
	aim = args.has("--aim")
	frugal = _arg(args, "--spend", "") != "all"
	for k in [["--stops", "DRAFT_STOPS"], ["--grow", "DRAFT_GROW_AT"]]:
		var v := _arg(args, k[0], "")
		if v != "":
			Data.t(k[1]).assign(Array(v.split(",")).map(func(x): return int(x)))
	var caps: Array = Data.t("CAPSTONES")
	var cap := _arg(args, "--cap", "")
	for r in int(_arg(args, "--runs", "40")):
		Game.start_draft()
		s = Game.state
		var mine: String = cap if cap != "" else caps[r % caps.size()]
		s.draft.opts[0] = mine
		Draft.begin(s, mine)
		while Draft.phase(s) == "packs":
			DraftPacks.open_start_pack(s)
		Draft.welcome(s)
		var first: Array = s.items.duplicate()
		if forced != "":
			Badges.add(s, forced)
		pressed = 0
		tally = {"packs": 0, "cards": 0, "badges": 0, "broke": [], "offers": 0}
		shop = {}
		var out := {"cap": mine, "q": [], "st": [], "at": [], "cards": {}, "worth": {}, "button": [], "gold": [0, 0, 0]}
		while not s.ended and int(s.draft.n) <= 45:
			_settle()
			if s.ended:  # past the finish at a station: the board ends it
				break
			var n := int(s.draft.n)
			var stop := int(s.draft.get("stop", 0))
			Game.start_draft_check()
			Game.deal_hand()
			if out.gold[0] == 0 and _whole_set():
				out.gold[0] = n
			_play_hand(false)
			_measure(out)
			var total: float = Game.mat_score().total
			var foe = DraftStations.rival(s, int(s.visits))
			if foe != null:
				out.st.append([n, int(foe.score), int(total)])
			out.q.append(int(total))
			DraftCaps.rent(s)  # Metropolis's, Homestead's and Space Station's, as the count does (DraftFlow._draft_lock_in)
			DraftCaps.grow(s)
			Game.finish_draft_check()
			if int(s.draft.get("stop", 0)) > stop:
				out.at.append(n)
		out.won = s.draft.get("won", false)
		out.goal = DraftCaps.goal(DraftCaps.cap(s)).filter(func(n): return not s.items.has(n))
		out.gold[1] = int(s.draft.get("gold", 0))
		out.gold[2] = int(s.draft.get("doubled", 0))
		out.deck = s.items.size()
		out.press = pressed
		out.buys = tally
		out.offered = {}  # each card on offer, or in the starting packs: how often
		for e in s.draft.log:
			for n in e.get("of", []) if e.k in ["card", "skip", "node"] else []:
				out.offered[n] = out.offered.get(n, 0) + 1
		for n in first:
			out.offered[n] = out.offered.get(n, 0) + 1
		out.badges = Badges.held(s)
		out.el = s.elements.values().reduce(func(a, n): return a + int(n), 0)
		print("RUN ", JSON.stringify(out))
	print("you_sim: DONE")
	get_tree().quit(0)


## The button, if it can be paid: before the cards, or `after` them.
func _press(after: bool) -> void:
	for c in Mat.caps_owned(s):
		if AFTER.has(c) != after or not DraftPay.activate(s, c, _mix() if c == "Space Station" else {}):
			continue
		pressed += 1
		for i in 4:
			var opts: Array = DraftCaps.press_cards(s)
			if opts.is_empty():
				break
			var on: Array = opts.filter(func(n): return s.mat.has(n))
			var of: Array = opts if on.is_empty() else on
			if s.draft.press.id == "Space Station":  # the drop that plays best with the hand
				var fit := {}
				for n in opts:
					fit[n] = _plan(s.merged({"mat": s.mat + [n]}, true), s.hand.hand)[1]
				of.sort_custom(func(a, b): return fit[a] > fit[b])
			else:
				of.sort_custom(func(a, b): return Mat.card(s, a).points > Mat.card(s, b).points)
			DraftCaps.press_pick(s, of[0])
		DraftCaps.press_done(s)


## The Core's elements: the mix the hand scores most with (a tie: the colour most held), a little more with Metal while a plain
## card can turn silver (the user's run of 2026-12-26: Metal in 6 of 10); else the 3 most held.
## shortcut: what Organic and Reactive bring later isn't weighed.
func _mix() -> Dictionary:
	var best := [{}, -1.0]
	var mixes: Array = Data.t("ELEMENT_SUIT_LABEL").keys().map(func(su): return {su: DraftCaps.CORE})
	for a in Data.t("ELEMENT_SUIT_LABEL"):
		for b in Data.t("ELEMENT_SUIT_LABEL"):
			if a != b:
				mixes.append({a: 2, b: 1})
		mixes.append(DraftPay.counted(Data.t("ELEMENT_SUIT_LABEL").keys().filter(func(su): return su != a)))
	var plain: bool = (s.hand.hand + DraftCaps.own_on_mat(s)).any(func(n): return Mat.level(s, n) == 0)
	for each: Dictionary in mixes:
		var su: String = each.keys()[0]
		if not DraftPay.lacks(s, each).is_empty():
			continue
		var st: Dictionary = s.merged({"capsOn": ["Space Station"], "draft": s.draft.merged({"core": each}, true)}, true)
		var v: float = _plan(st, s.hand.hand)[1] * (1 + PLATING * (each.get("metal", 0) if plain else 0)) + 0.01 * Catalog.count(s, su)
		if v > best[1]:
			best = [each, v]
	if best[1] >= 0:
		return best[0]
	var p := DraftPay.payment(s, {DraftPay.ANY: DraftCaps.CORE})
	var mix: Dictionary = p.use
	if p.unknown > 0:
		mix.metal = mix.get("metal", 0) + p.unknown
	return mix


## The best single play of these cards on `st`'s display, [cards, score]: cards added one by one, the best first,
## starting from nothing or from a station's or colour's cards (3 of a kind score only once all 3 are there).
func _plan(st: Dictionary, pool: Array) -> Array:
	var cards: Array = pool.filter(func(n): return Mat.card(st, n) != null)
	var by := {}
	for n in cards:
		var c: Dictionary = Mat.card(st, n)
		for k in c.stations + c.pips:
			if not by.get(k, []).has(n):  # a card with two icons of a colour: once
				by[k] = by.get(k, []) + [n]
	var seeds: Array = by.values().filter(func(g): return g.size() >= 3)
	seeds.sort_custom(func(a, b): return a.size() > b.size())
	var best := [[], float(Mat.score(Mat.on_mat(st), st, {}).total)]
	var seen := {}  # the same cards from another start: the rest would be the same too
	for g in [[]] + seeds.slice(0, 2):
		var cur: Array = g.duplicate()
		cur.sort_custom(func(a, b): return Mat.card(st, a).points > Mat.card(st, b).points)
		while not cur.is_empty() and not Hand.fits(st, cur):
			cur.pop_back()
		var total: float = Hand.score_after(st, {}, cur).total if not cur.is_empty() else best[1]
		if total > best[1]:
			best = [cur.duplicate(), total]
		var worse := 0
		for k in cards.size():
			var key := cur.duplicate()
			key.sort()
			if seen.has(key) or worse > 2:
				break
			seen[key] = true
			var pick := ""
			var top := -1.0
			for n in cards:
				var sc = null if cur.has(n) else Hand.score_after(st, {}, cur + [n])
				if sc != null and sc.total > top:
					pick = n
					top = sc.total
			if pick == "":
				break
			cur.append(pick)
			worse = 0 if top > total else worse + 1
			total = maxf(total, top)
			if top > best[1]:
				best = [cur.duplicate(), top]
	return best


## The deck holds everything that turns the capstone gold, and it isn't yet: worth going for.
func _whole_set() -> bool:
	return not s.draft.has("gold") and DraftCaps.goal(DraftCaps.cap(s)).all(func(n): return s.items.has(n))


func _play_hand(_final: bool) -> void:
	Game.deal_hand()
	var h: Dictionary = s.hand
	_press(false)
	for guard in 30:
		var plan := _plan(s, h.hand)
		var set_left: Array = DraftCaps.goal(DraftCaps.cap(s)).filter(func(n): return not s.mat.has(n)) if _whole_set() else []
		if not set_left.is_empty() and set_left.all(func(n): return h.hand.has(n)) and Hand.play(h, s, set_left) == "":
			continue
		if h.tosses > 0 and not h.deck.is_empty():  # what the play doesn't need, for new cards
			var out: Array = h.hand.filter(func(n):
				if set_left.has(n):
					return false
				if not plan[0].has(n):
					return true
				var less = Hand.score_after(s, {}, plan[0].filter(func(x): return x != n)) if plan[0].size() > 1 else null
				return less != null and plan[1] - less.total < WEAK * plan[1])
			if not out.is_empty() and Hand.discard(h, out, s) == "":
				continue
		if Hand.pulls(h, s) > 0 and h.hand.size() < Hand.most():  # an element for the card that helps most
			var best := ["", "", plan[1] * (1.0 + WEAK)]
			for sym in s.elements.keys():
				for n in Hand.suit_cards(h, sym, s) if Catalog.count(s, sym) >= 1 else []:
					var sc = Hand.score_after(s, {}, plan[0] + [n])
					if sc != null and sc.total > best[2]:
						best = [sym, n, sc.total]
			if best[0] != "" and Hand.suit_draw(h, s, best[0], best[1]) == "":
				continue
		if plan[0].is_empty() or Hand.play(h, s, plan[0]) != "":
			break
	_press(true)


## How often gathering there gives a colour the button still needs.
func _brings(station: String, short: Array) -> int:
	return DraftPay.station_suits(station).filter(func(su): return short.has(su)).size()


## What each card, badge and the button add to the display just made.
func _measure(out: Dictionary) -> void:
	var on := func(t: Dictionary) -> float: return Mat.score(Mat.on_mat(t), t, {}).total
	var total: float = on.call(s)
	if total <= 0:
		return
	for c in s.mat:
		var t := s.duplicate()
		t.mat = s.mat.filter(func(n): return n != c)
		t.matPlays = s.matPlays.map(func(p): return p.filter(func(n): return n != c))
		var k: Array = out.cards.get(c, [0, 0.0])
		out.cards[c] = [k[0] + 1, snappedf(k[1] + 1.0 - on.call(t) / total, 0.001)]
	var held: Array = Badges.held(s)
	var late := 0 if int(s.draft.n) <= 6 else 2
	for b in Data.t("BADGES").filter(func(x): return x.kind == "score").map(func(x): return x.id):
		var t := s.duplicate()
		t.draft = s.draft.duplicate()
		t.draft.badges = held.filter(func(x): return x != b) if held.has(b) else held + [b]
		var other: float = on.call(t)
		if minf(other, total) <= 0:
			continue
		var k: Array = out.worth.get(b, [0, 0.0, 0, 0.0])
		k[late] += 1
		k[late + 1] = snappedf(k[late + 1] + (total / other if held.has(b) else other / total) - 1.0, 0.001)
		out.worth[b] = k
	if not Mat.caps_on(s).is_empty() and ["Robot", "Fruit Cake", "Ecosystem"].has(DraftCaps.cap(s)):
		var t := s.duplicate()
		t.capsOn = []
		out.button.append(snappedf(total / maxf(1.0, on.call(t)) - 1.0, 0.001))


## What the deck scores with all its cards at hand, `add` taken (or a level up).
func _deck_score(add := "") -> float:
	var st := s.duplicate(true)
	st.mat = []
	st.matPlays = []
	st.capsOn = []
	st.order = null
	st.erase("hand")
	if add != "":
		Draft.add_card(st, add)
	return _plan(st, st.items.filter(func(n): return not DraftCaps.is_cap(st, n)))[1]


## One of `of`, as often as the user takes it when it's offered.
func _by_habit(kind: String, of: Array) -> String:
	var odds: Array = of.map(_rate.bind(kind))
	var r: float = randf() * odds.reduce(func(a, x): return a + x, 0.0)
	for i in of.size():
		r -= odds[i]
		if r <= 0:
			return of[i]
	return of[-1]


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
			var short: Array = DraftPay.lacks(s, DraftPay.cap_price(DraftCaps.cap(s)))
			var of: Array = DraftPay.gathering(s).opts.duplicate()
			of.shuffle()
			of.sort_custom(func(a, b): return _brings(a, short) > _brings(b, short))
			DraftPay.gather(s, of[0])
			continue
		if not DraftPath.prize(s).is_empty():  # the board's finds: every card
			DraftPath.take_prize(s)
			continue
		match Draft.phase(s):
			"pick", "shop":
				_shop()
			"sell":
				var out := []
				var st := s.duplicate(true)
				st.merge({"mat": [], "matPlays": [], "order": null, "capsOn": []}, true)
				st.erase("hand")
				var used: Array = _plan(st, s.items.filter(func(n): return DraftPay.sellable(s, n)))[0]
				var deck: Array = s.items.filter(func(n): return DraftPay.sellable(s, n) and not used.has(n) and not (aim and DraftCaps.in_goal(s, n)))
				deck.sort_custom(func(a, b): return _worth(a) < _worth(b))
				var most := mini(DraftPay.most_sold(s), maxi(0, s.items.size() - 1 - KEEP))
				for n in deck:
					if out.size() < most and DraftPay.sale_fits(out + [n]):
						out.append(n)
				DraftPay.sell(s, out)
				if Draft.phase(s) == "sell":  # none it wants to part with
					DraftPay.sell(s, [])
			"stations":
				var odds: Array = habits.station
				var r: float = randf() * (odds[0] + odds[1] + odds[2])
				var own: String = Catalog.entry(DraftCaps.cap(s)).station
				if aim and s.draft.opts.has(own) and not DraftCaps.is_gold(s):
					DraftStations.choose_station(s, own)
					continue
				DraftStations.choose_station(s, s.draft.opts[mini(0 if r < odds[0] else 1 if r < odds[0] + odds[1] else 2, s.draft.opts.size() - 1)])
			"ready":
				return
			_:
				_one()


## What's on offer: cards sold first, then badges, then the packs that suit the deck best, while they can be
## paid for and (frugal) the capstone's button still can.
func _shop() -> void:
	if shop.get("n") != s.draft.n:
		shop = {"n": s.draft.n, "badges": true}
		tally.offers += 1
		if not s.draft.opts.any(func(p): return DraftPay.can_open(s, p)):
			tally.broke.append(int(s.draft.n) - 1)
	if not shop.has("sale"):
		shop.sale = true
		if DraftShop.open_sale(s):
			return
	if shop.badges:
		shop.badges = false
		if DraftShop.open_badges(s):
			return
	var ps: Array = s.draft.opts.filter(func(p): return DraftPay.can_open(s, p) and (not frugal and not DraftCaps.is_cap(s, "Space Station") or _spare(DraftPay.pack_price(s, p))))
	ps.sort_custom(func(a, b): return _suits_deck(a) + _aimed(a) > _suits_deck(b) + _aimed(b))
	if ps.is_empty():
		DraftShop.leave(s)
	else:
		tally.packs += 1
		DraftPacks.choose_pack(s, ps[0].name)


## Paid, the button can still be too (or it couldn't be before).
func _spare(need: Dictionary) -> bool:
	var button: Dictionary = DraftPay.cap_price(DraftCaps.cap(s))
	var both := need.duplicate()
	for su in button:
		both[su] = both.get(su, 0) + button[su]
	return DraftPay.lacks(s, both).is_empty() or not DraftPay.lacks(s, button).is_empty() and not DraftCaps.is_cap(s, "Space Station")


## One of draft_sim's own choices (badge, galactic effect, card, the board).
func _one() -> void:
	match Draft.phase(s):
		"map": Draft.advance(s)
		"badges":
			var of: Array = s.draft.opts.duplicate()
			while not of.is_empty() and not (Badges.full(s) and randf() < habits.pass_full):
				var b := _by_habit("badge", of)
				of.erase(b)
				var held: Array = Badges.held(s).filter(func(x): return x != forced)
				held.sort_custom(func(x, y): return _rate(x) < _rate(y))
				if DraftStations.choose_badge(s, b, held[0] if Badges.full(s) else ""):
					tally.badges += 1
					shop.badges = true  # another, if it can be paid
					return
			DraftStations.choose_badge(s, "")
		"galactic":
			DraftGalactic.choose_galactic(s, _by_habit("galactic", s.draft.opts))
			while s.draft.has("cosmic") and not DraftGalactic.cosmic_cards(s).is_empty():
				var cs: Array = DraftGalactic.cosmic_cards(s)
				cs.sort_custom(func(a, b): return _worth(a) > _worth(b))
				DraftGalactic.cosmic_card(s, cs[-1] if s.draft.cosmic.id == "black_hole" else cs[0])
			DraftGalactic.cosmic_done(s)
		"cards":
			var best := ["", _deck_score()]
			var goal: Array = s.draft.opts.filter(func(c): return aim and DraftCaps.in_goal(s, c) and not s.items.has(c))
			if not goal.is_empty():
				tally.cards += 1
				DraftPacks.choose_card(s, goal[0])
				return
			for c in s.draft.opts.filter(func(c): return Draft.can_take(s, c)):
				var v := _deck_score(c) + 0.1 * _worth(c)
				if v > best[1]:
					best = [c, v]
			if best[0] == "":
				DraftPacks.skip(s)
			else:
				tally.cards += 1
				DraftPacks.choose_card(s, best[0])


func _rate(b: String, kind := "badge") -> float:
	var h: Array = habits[kind].get(b, [0, 1])
	return (h[0] + 0.5) / (h[1] + 1.0)


## Aiming: a pack that can hold a card of the set still missing comes first, the capstone's station's before all.
func _aimed(p: Dictionary) -> float:
	if not aim or DraftCaps.is_gold(s) or not p.kind in ["station", "suit"]:
		return 0.0
	var has: Array = DraftPacks.pack_pool(s, p, DraftPacks.tier_of(s, p)).filter(func(n): return DraftCaps.in_goal(s, n))
	return 0.0 if has.is_empty() else 1000.0 * has.size()
