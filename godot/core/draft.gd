## Draft & Craft (MECHANICS.md "F", the user 2026-12-03): challenges until the
## board's finish is reached, 20 to 24 as it's tuned (exactly 24 until the user,
## 2026-12-13), then the Grand Exhibition. The first is against the
## starting capstone's station; after it a station comes only when the run's
## total Quarks reach the next stop (station_due(); the board: DraftBoard). The run's own part is s.draft:
##   {phase, n, opts, caps, badges, from, shine, tier, rivals, rival, nodes, queue, prize, buyer, gather, unmapped, grand}
## phase: "start" (choose 1 of 3 capstones), "packs" (2 to open), "ready" (the next challenge waits), "check"
## (it's being played), "badges" (a station beaten: 1 of 3 of its badges), "pick" (choose 1 of 3 packs), "cards" (1 of 3 cards,
## or skip), "sell" (cards to the station just beaten, buyer), "map" (then the score goes into the board: advance()),
## "stations" (the next stop reached: choose 1 of 3, on the board). n: the challenge faced, from 1.
## grand: it's the Grand Exhibition. stop: the stations beaten on the board (the opening one is its start).
## Second version (MECHANICS.md "F2", the user 2026-12-04): no shops; caps
## holds the capstones not built yet; from: what the cards on offer came
## from (a pack, or a beaten station); shine: an offered card's own upgrade.
## s.ups: the cards upgraded by taking them again (Mat.level).
## s.visits holds round_of(n), past any classic round, so the challenge and
## breakpoint code (Orders) works on it unchanged.
class_name Draft

const BASE := 300
const LAST := 23  # DRAFT_TIERS' last challenge: a longer run stays at its breakpoints; the row after it is the Grand Exhibition's medals
const MIDDLE := 6  # the run's middle and late stages start at these challenges (the user, 2026-12-14):
const LATE := 13  # better cards on offer; from LATE capstones too, on displays and in packs
const PACK := 3  # cards in a pack
const GOLD := 2  # the last upgrade (Mat.level)


static func on(s: Dictionary) -> bool:
	return s.get("mode") == "draft" and s.get("draft") is Dictionary


static func phase(s: Dictionary) -> String:
	return s.draft.phase if on(s) else ""


## The run's choices, in order, for a shared run code (the user, 2026-12-05):
## {n: the challenge next, k: what kind, got, of: what was on offer, ...}.
static func note(s: Dictionary, k: String, got: String, of := [], more := {}) -> void:
	var e := {"n": int(s.draft.n), "k": k, "got": got}
	if not of.is_empty():
		e.of = of.duplicate()
	e.merge(more)
	if not s.draft.has("log"):
		s.draft.log = []
	s.draft.log.append(e)


static func round_of(n: int) -> int:
	return BASE + n * int(Data.t("MAT_CHECK_EVERY"))


## The challenge a round stands for (0: a round of another mode).
static func number(round: int) -> int:
	return 0 if round <= BASE else (round - BASE) / int(Data.t("MAT_CHECK_EVERY"))


## A challenge's breakpoints.
static func breakpoints(n: int) -> Array:
	return Data.t("DRAFT_TIERS")[clampi(n, 1, LAST) - 1]


## The challenge faced is the Grand Exhibition: the run's at the finish.
static func grand(s: Dictionary) -> bool:
	return on(s) and s.draft.get("grand", false) == true


## A mat challenge's rule: "" (none) or "request" (a station's: rival().order).
static func kind(n: int) -> String:
	return "request" if n % 3 == 0 else ""


# ---- the board (the user, 2026-12-11)

## The run's Quarks so far: every challenge's score.
static func quarks(s: Dictionary) -> float:
	return Util.get_or(s, "checkLog", []).reduce(func(a, c): return a + float(c.q), 0.0)


## The stops on the board: the start (the opening station), STATIONS - 1 more, the finish.
const STATIONS := 8
const LEG := 0.8  # of the next two challenges' second breakpoints: the Quarks to the next stop
const FORM := 3  # the last challenges that say how the player's doing


## How the last few scores compare with their challenges' second breakpoint (1: as it).
static func form(s: Dictionary) -> float:
	var last: Array = Util.get_or(s, "checkLog", []).slice(-FORM)
	if last.is_empty():
		return 1.0
	var sum := 0.0
	for c in last:
		sum += float(c.q) / breakpoints(number(int(c.v)))[1]
	return clampf(sum / last.size(), 0.1, 10.0)


## A station beaten: the next stop is set from the Quarks so far. Its distance
## is the next two challenges' breakpoints, more for a player who scores well
## above them and less for one below (the square root: scoring well still gets
## there sooner). Tuned on tests/draft_sim: 2 mat challenges in 60%, 3 in 22%, 1 in 9%.
## s.draft.leg: {from: the total before that station's score, to}.
static func _next_leg(s: Dictionary) -> void:
	var n := int(s.draft.n)  # the next challenge
	var total := quarks(s)
	var past: Array = Util.get_or(s, "checkLog", [])
	s.draft.leg = {"from": total - (float(past[-1].q) if not past.is_empty() else 0.0),
		"to": total + LEG * (breakpoints(n)[1] + breakpoints(n + 1)[1]) * sqrt(form(s))}


## The next challenge is a station's: the total has reached the next stop. Never
## two in a row, and after a single mat challenge only if it reached its top breakpoint.
static func station_due(s: Dictionary) -> bool:
	var n := int(s.draft.n)
	if grand(s) or int(s.draft.get("stop", 0)) >= STATIONS - 1 or not s.draft.has("leg") or quarks(s) < float(s.draft.leg.to):
		return false
	if unmapped(s) or rival(s, round_of(n - 1)) != null:  # the board hasn't its score yet
		return false
	return rival(s, round_of(n - 2)) == null or int(s.draft.get("tier", 0)) >= 4


## The total has reached the board's finish, its last score on the board: the Grand Exhibition is next (the user, 2026-12-13).
static func finish_due(s: Dictionary) -> bool:
	return int(s.draft.get("stop", 0)) >= STATIONS - 1 and s.draft.has("leg") and quarks(s) >= float(s.draft.leg.to) and not unmapped(s)


## The stations beaten, in order: the opening one, then one a stop ("": an older run's, not known).
static func beaten_stations(s: Dictionary) -> Array:
	var log_: Array = Util.get_or(s.draft, "log", [])
	if not s.draft.has("leg"):  # the opening one isn't beaten yet
		return []
	var first: Array = log_.filter(func(e): return e.k == "capstone")
	var out := ["" if first.is_empty() else Catalog.entry(first[0].got).station]
	var met: Array = log_.filter(func(e): return e.k == "station").map(func(e): return e.got)
	for i in int(s.draft.get("stop", 0)):
		out.append(met[i] if i < met.size() else "")
	return out


## Where the run is on the board: 0 the start, 1 the first station after it,
## ..., STATIONS the finish. Waits at (or just short of) a stop till its station's beaten.
static func board_at(s: Dictionary) -> float:
	if s.draft.get("won"):
		return STATIONS
	var stop := int(s.draft.get("stop", 0))
	if not s.draft.has("leg"):
		return stop
	var leg: Dictionary = s.draft.leg
	var late: float = s.checkLog[-1].q if unmapped(s) else 0.0
	var part: float = (quarks(s) - late - leg.from) / maxf(1, leg.to - leg.from)
	return stop + (1.0 if part >= 1 and (station_due(s) or finish_due(s) or rival(s, int(s.visits)) != null)
		else part if part < 0.8 else 0.87 - 0.07 * exp(-3 * (part - 0.8)))  # slower and slower: a score always moves it


## A challenge's passed and its score isn't on the board yet: that comes after
## all its rewards (and the selling), just before the next challenge (the user, 2026-12-13).
static func unmapped(s: Dictionary) -> bool:
	return s.draft.get("unmapped", false) == true


## Then it was a station's: its stop, too, isn't on the board yet.
static func stop_unmapped(s: Dictionary) -> bool:
	return unmapped(s) and rival(s, round_of(int(s.draft.n) - 1)) != null


## That score goes into the board: the nodes it passes are paid, then the
## station to face if its stop's reached, the Grand Exhibition at the finish, else the next challenge.
static func advance(s: Dictionary) -> void:
	if phase(s) != "map":
		return
	s.draft.erase("unmapped")
	s.draft.phase = "ready"
	_pay_nodes(s)
	if finish_due(s):
		s.draft.grand = true
	elif station_due(s):
		_offer_stations(s)


## A station's challenge (the user, 2026-12-04): a request that suits its
## cards in the first half, its rule in the second (STATION_CHALLENGES). The display
## faces it too.
static func station_order(s: Dictionary, station: String) -> Dictionary:
	var ch: Dictionary = Data.t("STATION_CHALLENGES")[station]
	if stage_at(int(s.draft.n)) > 1:  # its rule from the middle stage on (the user, 2026-12-14)
		var o := {"id": ch.rule, "p": station, "round": int(s.visits)}
		if ch.rule == "eclipse":
			o.of = main_suit(s)
		return o
	return {"id": ch.request[0], "p": ch.request[1], "round": int(s.visits)}


## The colour most of the deck's cards have, the one with more points on a tie.
static func main_suit(s: Dictionary) -> String:
	var n := {}
	for c in s.items.map(func(i): return Mat.card(s, i)).filter(func(c): return c != null and not Mat.is_capstone(c)):
		for su in Data.t("ELEMENT_SUIT_LABEL").keys().filter(func(x): return c.pips.has(x)):
			n[su] = n.get(su, 0.0) + 1 + c.points / 10000.0
	return "metal" if n.is_empty() else n.keys().reduce(func(a, b): return b if n[b] > n[a] else a)


## How much of the last mat's score this station's rule would have taken, 0 to 1 (_offer_stations()).
static func bite(s: Dictionary, station: String) -> float:
	var o := station_order(s, station)
	if o.id in ["dayOld", "shortCircuit"]:  # it can't be read off a mat
		return 1.0
	var t := s.merged({"order": o}, true)
	var cards: Array = Mat.on_mat(s)
	var was: float = Mat.score(cards, s.merged({"order": null}, true), {}).total
	cards.sort_custom(func(a, b): return a.points > b.points)
	while not cards.is_empty() and not Mat.fits(cards, Mat.stage(s), Mat.mods(t)):  # Cave-In: the least off
		cards.pop_back()
	return 1 - Mat.score(cards, t, {}).total / was if was > 0 else 0.0


## The station rule in force ("" if none).
static func rule(s: Dictionary) -> String:
	var o = Orders.current(s)
	return o.id if Orders.is_rule(o) else ""


## A display's score, with the station's request on it. Its own rule never holds it back: under Flood
## or Cave-In it would be a quarter of the score to beat meant.
static func rival_score(s: Dictionary, cards: Array, order) -> Dictionary:
	return Mat.score(cards, {"visits": s.visits, "order": null if Orders.is_rule(order) else order}, {})


## Challenges beaten so far (History).
static func beaten(s: Dictionary) -> int:
	return int(s.draft.n) - int(s.draft.get("won") != true)


static func tiers(round: int) -> Dictionary:
	var r: Array = breakpoints(number(round))
	if grand(Game.state) and round == int(Game.state.visits):  # the medals
		r = Orders.medals()
		return {"one": r[0], "two": r[1], "three": r[2], "four": r[2]}
	var ri = rival(Game.state, round)
	if ri != null:  # one breakpoint, the top one: the station's score
		var goal: float = ri.score
		return {"one": goal, "two": goal, "three": goal, "four": goal}
	return {"one": r[0], "two": r[1], "three": r[2], "four": r[3]}


static func start(s: Dictionary) -> void:
	s.draft = {"phase": "start", "n": 1, "opts": _take(Data.t("CAPSTONES"), 3), "caps": [], "stop": 0}
	s.draft.nodes = _nodes()
	s.capsOn = []  # none beside the mat till activated in a challenge (activate())
	_round(s)


## The starting capstone chosen: owned, beside the mat as in Classic (the
## user, 2026-12-10); its station's two packs to open.
static func begin(s: Dictionary, cap: String) -> bool:
	if phase(s) != "start" or not s.draft.opts.has(cap):
		return false
	note(s, "capstone", cap, s.draft.opts)
	s.draft.caps = []
	s.draft.opts = _start_packs(s, Catalog.entry(cap).station)
	s.items.append(cap)
	s.draft.phase = "packs"
	return true


const ITEM_MOST := 12  # points: the most an item pack's tier 2 cards have (every station has an item then)


## The deck's first two packs, each with its cards: tier I, of two of the
## station's colours, the station itself and a tier 1 item found there that
## other cards need (that pack holds the item and cards made with it).
static func _start_packs(s: Dictionary, station: String) -> Array:
	var kinds: Array = Data.t("DRAFT_PACK_SUITS")[station].map(func(su): return {"kind": "suit", "name": su})
	kinds.append({"kind": "station", "name": station})
	var common := pool(s, ["MATERIAL"], station).filter(func(n): return pack_pool(s, {"kind": "item", "name": n}, 1).size() >= PACK)
	if not common.is_empty():
		kinds.append({"kind": "item", "name": Rng.pick(common)})
	var out := []
	var own: Array = s.items
	s.items = own.duplicate()
	for p in Hand._shuffled(kinds):
		if out.size() == 2 or pack_pool(s, p, 1).size() < PACK or p.kind == "item" and s.items.has(p.name):
			continue
		p.cards = [p.name] if p.kind == "item" else []
		s.items.append_array(p.cards)
		var more := _draw(s, p, 1, PACK - p.cards.size(), false)
		s.items.append_array(more)  # the second has none of the first's
		p.cards.append_array(more)
		out.append(p)
	s.items = own
	return out


## One more element of this suit: the mode's elements are the suits
## themselves ({"metal": 3}), never Fe or Cu (the user, 2026-12-12). As
## RollPopup shows it.
static func _give(s: Dictionary, suit: String) -> Dictionary:
	s.elements[suit] = Catalog.count(s, suit) + 1
	return {"face": 1 + int(floor(Rng.next() * 6)), "sym": suit}


## A random element's suit: as likely as Classic's 16 elements make it.
static func _any_suit() -> String:
	return Data.t("ELEMENT_SUIT")[Rng.pick(Data.t("CORE_ELEMENT_SYMS"))]


static func _round(s: Dictionary) -> void:
	s.visits = round_of(int(s.draft.n))
	s.demoStage = mini(3, (int(s.draft.n) - 1) / 6)  # the mat grows three times, every 6 challenges


# ---- the board's reward nodes (MECHANICS.md "F4", the user 2026-12-12)

const NODE_AT := [1 / 3.0, 2 / 3.0]  # of a leg: evenly spread (the user, 2026-12-13)
const GOLD_CARD := 0.5  # a single card: a gold tier 1 or 2 one this often, else a Tier IV one


## Two between every two stops, in order along the board. Each is {k, ...}:
## "elements" (suit, n), "unknown" (n), "card" (a new one), "up" (one of the deck's, a level up; both the user,
## 2026-12-14: no more packs here); got: passed, and paid.
static func _nodes() -> Array:
	var others := Hand._shuffled(["unknown", "unknown", "unknown", "up", "up", "up", "card", "card"])
	var out := []
	for half in 2:
		var kinds: Array = ["elements", "elements", "elements", "card"] + others.slice(4 * half, 4 * half + 4)
		for k in Hand._shuffled(kinds):
			match k:
				"elements": out.append({"k": k, "suit": _any_suit(), "n": 2 + half})
				"unknown": out.append({"k": k, "n": 1})
				_: out.append({"k": k})
	return out


## Where a node is along the board, as board_at().
static func node_at(i: int) -> float:
	return i / 2 + NODE_AT[i % 2]


## The nodes the run has passed and not had: elements and "?" are paid now,
## cards wait in s.draft.queue, the first of them open (prize()).
static func _pay_nodes(s: Dictionary) -> void:
	var nodes: Array = s.draft.get("nodes", [])
	var at := board_at(s)
	for i in nodes.size():
		var d: Dictionary = nodes[i]
		if d.get("got") or node_at(i) > at:
			continue
		d.got = true
		match d.k:
			"elements":
				for j in int(d.n):
					_give(s, d.suit)
				note(s, "node", "%d %s" % [d.n, d.suit], [], {"at": i})
			"unknown":
				s.emptyElements = int(Util.get_or(s, "emptyElements", 0)) + int(d.n)
				note(s, "node", "%d ?" % d.n, [], {"at": i})
			_: s.draft.queue = s.draft.get("queue", []) + [i]
	_open_prize(s)


## The first waiting node's cards, drawn only now: what an earlier one gave counts.
static func _open_prize(s: Dictionary) -> void:
	if s.draft.has("prize") or s.draft.get("queue", []).is_empty():
		return
	var i := int(s.draft.queue.pop_front())
	var d: Dictionary = s.draft.nodes[i]
	var p := {"node": i, "cards": [], "from": {}, "shine": {}}
	var own: Array = s.items.filter(func(n): return PLAIN.has(Data.t("ITEM_TIER")[n]) and can_take(s, n)) if d.k == "up" else []
	if not own.is_empty():  # taken again, it's upgraded (_add())
		p.cards = [Rng.pick(own)]
		p.from = {"kind": "station", "name": Catalog.mat_card(p.cards[0]).stations[0]}
	else:
		var gold := pool(s, ["MATERIAL", "COMPONENT"], "", true).filter(func(n): return can_take(s, n) and open_at(n, stage(s)))
		var top := top_cards().filter(func(n): return can_take(s, n) and open_at(n, stage(s)))
		var is_gold := top.is_empty() or Rng.next() < GOLD_CARD and not gold.is_empty()
		var of := gold if is_gold else top
		if not of.is_empty():
			p.cards = [Rng.pick(of)]
			p.from = {"kind": "station", "name": Catalog.mat_card(p.cards[0]).stations[0]}  # its colours if it's skipped
			if is_gold:
				p.shine = {p.cards[0]: GOLD}
	s.draft.prize = p


## The node's cards to take now, {node, cards, from, shine}, or {}. Comes before any other choice.
static func prize(s: Dictionary) -> Dictionary:
	return s.draft.get("prize", {}) if on(s) else {}


## The prize's cards, a gift: all of them into the deck (the user, 2026-12-13).
## None it can take (all gold already): Skip and Gather's elements instead,
## returned as skip() does. The next one waiting opens.
static func take_prize(s: Dictionary) -> Array:
	var p := prize(s)
	if p.is_empty():
		return []
	var names: Array = p.cards.filter(func(n): return can_take(s, n))
	for n in names:
		_add(s, n, p)
	var got := gather_suits(s, p.from).map(func(su): return _give(s, su)) if names.is_empty() else []
	note(s, "node", ",".join(names if got.is_empty() else got.map(func(g): return g.sym)), p.cards, {"at": int(p.node)})
	s.draft.erase("prize")
	_open_prize(s)
	return got


# ---- cards

## Cards the deck doesn't have yet (or all: owned; a capstone's own items only
## with it), of these tiers, at this station ("": any).
static func pool(s: Dictionary, tiers_in: Array, station := "", owned := false) -> Array:
	var out := []
	for e in Data.t("ENTRIES"):
		if tiers_in.has(e.tier) and (station == "" or e.station == station) and not out.has(e.name) \
				and (owned or not s.items.has(e.name)) and Catalog.mat_card(e.name) != null and Catalog.item_open(s, e.name):
			out.append(e.name)
	return out


static func _take(from: Array, n: int) -> Array:
	return Hand._shuffled(from).slice(0, n)


const PLAIN := ["MATERIAL", "COMPONENT", "CREATION"]
const CAP_CHOICE := 0.15  # from LATE a capstone comes in a pack's card choice this often


# The choice after a challenge (the user, 2026-12-03): 1 of 3 packs, then 1 of
# the 3 cards in it. A pack is {kind, name}: every card in it shows its icon,
# a station's or an element suit's; a suit's also has the tier 1 cards (they
# show no suit) of the stations with that colour (the user, 2026-12-04).

## Chances of a tier 1, 2 and 3 card, by the pack's tier: the run's stage
## (the user, 2026-12-14; by the breakpoint reached before).
const ODDS := [[0.6, 0.4, 0.0], [0.3, 0.6, 0.1], [0.15, 0.45, 0.4], [0.15, 0.45, 0.4]]
const FIRST_MOST := 10  # points: the most a tier I pack's tier 2 cards have
const MIDDLE_MOST := 21  # points: the most a tier II pack's tier 3 cards have


static func shows(name: String, pack: Dictionary) -> bool:
	var card: Dictionary = Catalog.mat_card(name)
	match pack.kind:
		"station":
			return card.stations.has(pack.name)
		"suit":
			return card.pips.has(pack.name) or Data.t("ITEM_TIER")[name] == "MATERIAL" and card.stations.any(func(st): return Data.t("DRAFT_PACK_SUITS")[st].has(pack.name))
	return name == pack.name or Mat.direct_items(card).has(pack.name)  # an item's: a starting pack


## A deck card that shares the pack's own icon (the user, 2026-12-10): its
## station, its suit pip, or the item itself or one of its parts. Lights its
## row while the pack is picked; no indirect kin (a material by its stations).
static func matches(name: String, pack: Dictionary) -> bool:
	var card: Dictionary = Catalog.mat_card(name)
	match pack.kind:
		"station":
			return card.stations.has(pack.name)
		"suit":
			return card.pips.has(pack.name)
	return name == pack.name or Mat.direct_items(card).has(pack.name)


## The run's stage at challenge n: 1 early, 2 middle, 3 late.
static func stage_at(n: int) -> int:
	return 3 if n >= LATE else 2 if n >= MIDDLE else 1


## The stage of what's on offer now: the challenge just played's. The packs' tier.
static func stage(s: Dictionary) -> int:
	return stage_at(int(s.draft.n) - 1)


## Can a card come at this stage? Early: tier 1, and tier 2 of few points; middle:
## all tier 2, and tier 3 of fewer points; late: all.
static func open_at(name: String, at: int) -> bool:
	var pts: float = Catalog.mat_card(name).points
	match Data.t("ITEM_TIER")[name]:
		"COMPONENT": return at > 1 or pts <= FIRST_MOST
		"CREATION": return at > 2 or at == 2 and pts <= MIDDLE_MOST
	return true


## What a pack of this tier (1-4) can hold.
static func pack_pool(s: Dictionary, pack: Dictionary, tier: int, owned := false) -> Array:
	if pack.kind == "top":  # Tier IV: the top quarter of tier 3 cards by points, those opened later too
		return top_cards().filter(func(n): return owned or not s.items.has(n))
	if pack.kind == "galactic":
		return []
	return pool(s, PLAIN, "", owned).filter(func(n): return shows(n, pack) \
		and (open_at(n, tier) or pack.kind == "item" and Data.t("ITEM_TIER")[n] == "COMPONENT" and Catalog.mat_card(n).points <= ITEM_MOST))


## The 3 packs to choose from (fewer, or none, once nearly every card is owned).
static func packs(s: Dictionary, tier: int, least := 3) -> Array:
	var left := {"station": Data.t("STATION_BY_NAME").keys(), "suit": Data.t("ELEMENT_SUIT_LABEL").keys()}
	for kind in left:
		left[kind] = Hand._shuffled(left[kind])
	var draw := func(kind: String) -> Dictionary:  # the next with enough cards to hold (checking them all was felt on a phone)
		while not left[kind].is_empty():
			var p := {"kind": kind, "name": left[kind].pop_back()}
			if pack_pool(s, p, tier).size() >= least:
				return p
		return {}
	var out := []
	for i in 3:
		for kind in Hand._shuffled(left.keys()):
			var p: Dictionary = draw.call(kind)
			if not p.is_empty():
				out.append(p)
				break
	return out


## One of the packs opened: its 3 cards are the choice now.
static func choose_pack(s: Dictionary, name: String) -> bool:
	if phase(s) != "pick" or not s.draft.opts.any(func(p): return p.name == name):
		return false
	var pack: Dictionary = s.draft.opts.filter(func(p): return p.name == name)[0]
	note(s, "pack", name, s.draft.opts.map(func(p): return p.name))
	if pack.kind == "galactic":  # 2 effects to choose from (choose_galactic)
		s.draft.opts = _take(Data.t("GALACTIC").map(func(g): return g.id), 2)
		s.draft.from = pack
		s.draft.phase = "galactic"
		return true
	s.draft.opts = pack.cards if pack.has("cards") else _draw(s, pack, stage(s), choice_size(s))  # Star Chart: drawn when offered
	pack.erase("cards")
	var caps_left: Array = Data.t("CAPSTONES").filter(func(c): return can_take(s, c))
	if int(s.draft.n) - 1 >= LATE and not caps_left.is_empty() and Rng.next() < CAP_CHOICE:  # a capstone takes 2 of the places
		s.draft.opts = [Rng.pick(caps_left)] + s.draft.opts.slice(0, maxi(1, s.draft.opts.size() - 2))
	s.draft.from = pack
	s.draft.shine = _shine(s, s.draft.opts)
	s.draft.phase = "cards"
	return true


## Cards to choose from: 3, or 4 with Seed Tray.
static func choice_size(s: Dictionary) -> int:
	return PACK + (1 if Badges.has(s, "seed_tray") else 0)


## Silver and gold cards in packs (the user, 2026-12-04; gold rare): from 8%
## silver and 1% gold at the first challenge to 20% and 5% at the last.
const SILVER := [0.03, 0.10]  # 8% to 20% until the user, 2026-12-10: new cards more often
const GOLDEN := [0.005, 0.02]
const OWNED_ODDS := 0.35  # a card the deck has stays in a pack's pool this often (the user, 2026-12-10)


static func _shine(s: Dictionary, names: Array) -> Dictionary:
	var k := clampf((int(s.draft.n) - 2) / float(LAST - 1), 0, 1)  # n is the next challenge's: the one just played's odds
	var out := {}
	for n in names:
		var r := Rng.next()
		if r < lerpf(GOLDEN[0], GOLDEN[1], k):
			out[n] = GOLD
		elif r < lerpf(GOLDEN[0], GOLDEN[1], k) + lerpf(SILVER[0], SILVER[1], k):
			out[n] = 1
	return out


## owned: cards the deck has can come too (taken again, they're upgraded), but never only gold ones.
static func _draw(s: Dictionary, pack: Dictionary, tier: int, n: int, owned := true) -> Array:
	var all := pack_pool(s, pack, tier, owned)
	var left := all.filter(func(n): return not s.items.has(n) or Rng.next() < OWNED_ODDS)
	if left.size() < n:  # owned ones skipped: back in, so a pack stays full
		for c in all:
			if left.size() >= n:
				break
			if not left.has(c):
				left.append(c)
	var out := []
	for i in mini(n, left.size()):
		var r := Rng.next()
		var odds: Array = ODDS[tier - 1]
		var want: String = PLAIN[0 if r < odds[0] else 1 if r < odds[0] + odds[1] else 2]
		var of := left.filter(func(n): return Data.t("ITEM_TIER")[n] == want)
		if of.is_empty() and tier < 3:  # a tier 3 card only by its own chance
			of = left.filter(func(n): return Data.t("ITEM_TIER")[n] != "CREATION")
		var got: String = Rng.pick(left if of.is_empty() else of)
		left.erase(got)
		out.append(got)
	if not out.any(func(c): return can_take(s, c)):
		var new := pack_pool(s, pack, tier)
		if new.is_empty():  # its tier all owned: a better one
			new = pack_pool(s, pack, 4)
		if not new.is_empty():
			out[-1] = Rng.pick(new)
	return out


## Opens one of the first packs: its cards go into the deck.
static func open_start_pack(s: Dictionary, i := 0) -> Array:
	if phase(s) != "packs":
		return []
	if s.draft.opts.is_empty():  # a run saved before they had names
		s.draft.opts = _start_packs(s, Rng.pick(Data.t("STATION_BY_NAME").keys()))
	var got: Array = s.draft.opts.pop_at(i).cards
	s.items.append_array(got)
	if s.draft.opts.is_empty():  # then its station's elements (welcome()) and its challenge, the first (the user, 2026-12-11)
		var cap: Array = s.items.filter(func(n): return Data.t("ITEM_TIER")[n] == "CAPSTONE")
		if not cap.is_empty():
			var st: String = Catalog.entry(cap[0]).station
			s.draft.welcome = st
			s.draft.rival = _display(s, st, 1.0, OPENING).merged({"station": st, "round": int(s.visits)})
		_now_ready(s)
	return got


## The opening's gift, once: 6 elements, the starting station's 3 suit icons twice. [{face, sym}] for RollPopup; none if it's been given.
static func welcome(s: Dictionary) -> Array:
	var st = s.draft.get("welcome")
	if st == null:
		return []
	s.draft.erase("welcome")
	return (station_suits(st) + station_suits(st)).map(func(su): return _give(s, su))


## A card not in the deck, or one there still to upgrade (the user,
## 2026-12-04); a capstone not had yet, built or not.
static func can_take(s: Dictionary, name: String) -> bool:
	if Data.t("ITEM_TIER")[name] == "CAPSTONE":
		return not s.items.has(name) and not caps(s).has(name)
	return not s.items.has(name) or Mat.level(s, name) < GOLD


## The level it has once taken: one up if the deck has it, plus the offer's own shine.
## offer: what it's from, if not the choice on the mat (a prize()).
static func next_level(s: Dictionary, name: String, offer := {}) -> int:
	var shine := int(Util.get_or(s.draft if offer.is_empty() else offer, "shine", {}).get(name, 0)) if on(s) else 0
	return mini(GOLD, (Mat.level(s, name) + 1 if s.items.has(name) else 0) + shine)


static func _add(s: Dictionary, name: String, offer := {}) -> void:
	if Data.t("ITEM_TIER")[name] == "CAPSTONE":  # owned at once, beside the mat (the user, 2026-12-10)
		s.items.append(name)
		return
	var lv := next_level(s, name, offer)
	if not s.items.has(name):
		s.items.append(name)
	if lv > 0:
		s.ups = Util.get_or(s, "ups", {})
		s.ups[name] = lv


## The capstones drafted, not built yet.
static func caps(s: Dictionary) -> Array:
	return Util.get_or(s.draft, "caps", []) if on(s) else []


## Buys a card on offer for price() (the user, 2026-12-13, as before 2026-12-10); playing it is free.
static func choose_card(s: Dictionary, name: String) -> bool:
	if phase(s) != "cards" or not s.draft.opts.has(name) or not can_buy(s, name):
		return false
	_spend(s, price([name]))
	note(s, "card", name, s.draft.opts, {"lv": next_level(s, name)} if next_level(s, name) > 0 else {})
	_add(s, name)
	_after_cards(s)
	return true


## A find that's gold already gives elements instead (take_prize()): 2, then 3 from challenge 6 on.
static func gather_count(s: Dictionary) -> int:
	return 2 if int(s.draft.n) - 1 < 6 else 3


## Their suits: its colour, or its station's colours in turn.
static func gather_suits(s: Dictionary, from: Dictionary) -> Array:
	var suits: Array = [from.name] if from.get("kind") == "suit" else Data.t("DRAFT_PACK_SUITS").get(from.get("name", ""), Data.t("ELEMENT_SUIT_LABEL").keys())
	var out := []
	for i in gather_count(s):
		out.append(suits[i % suits.size()])
	return out


## No card or effect taken: nothing for it (the user, 2026-12-14).
static func skip(s: Dictionary) -> void:
	if not phase(s) in ["galactic", "cards"]:
		return
	note(s, "skip", "", s.draft.opts)
	s.draft.erase("cosmic")
	_after_cards(s)


## What drawing the cards on offer anew takes (the user, 2026-12-14), {suit: n}: 1, 2 or 3 elements by
## the run's stage, of the colour held most each time, never a "?"; {} without enough, or done already this choice.
static func reroll_price(s: Dictionary) -> Dictionary:
	if phase(s) != "cards" or s.draft.get("rerolled"):
		return {}
	var left := {}
	for su in Data.t("ELEMENT_SUIT_LABEL"):
		left[su] = int(Catalog.count(s, su))
	var need := {}
	for i in stage(s):
		var su: String = left.keys().reduce(func(a, b): return b if left[b] > left[a] else a)
		if left[su] == 0:
			return {}
		left[su] -= 1
		need[su] = need.get(su, 0) + 1
	return need


## Other cards in their place; a capstone on offer stays.
static func reroll(s: Dictionary) -> bool:
	var need := reroll_price(s)
	if need.is_empty():
		return false
	_spend(s, need)
	note(s, "reroll", "", s.draft.opts)
	var was: Array = s.draft.opts
	var kept := was.filter(func(c): return Data.t("ITEM_TIER")[c] == "CAPSTONE")
	var of: Array = _beaten_cards(s).filter(func(c): return Data.t("ITEM_TIER")[c] != "CAPSTONE") if s.draft.has("buyer") else []
	of = Hand._shuffled(of) + _draw(s, s.draft.from, stage(s), 2 * was.size())
	var new := []
	for c in of.filter(func(c): return not was.has(c)) + was:  # too few others: some of them again
		if not kept.has(c) and not new.has(c) and new.size() < was.size() - kept.size():
			new.append(c)
	s.draft.opts = kept + new
	s.draft.shine = _shine(s, new)
	s.draft.rerolled = true
	return true


## A station's 3 suit icons, its odds: an element gathered there is one of
## them at random, so a suit shown twice comes twice as often (the user, 2026-12-12).
static func station_suits(station: String) -> Array:
	return Data.t("DRAFT_STATION_SUITS").get(station, [])


## What gathering there is called and its picture, [name, icon] (the user, 2026-12-13):
## one of the station's two, in turn by the challenge, so the same when the app reopens.
static func action(s: Dictionary, station: String) -> Array:
	var all: Array = Data.t("DRAFT_ACTIONS")[station]
	return all[(int(s.draft.n) + Data.t("DRAFT_ACTIONS").keys().find(station)) % all.size()]


## The elements a challenge earned, waiting for the station to gather them
## from: {n, opts: 3 stations, or the one just beaten}, or {}. Comes before any other choice.
static func gathering(s: Dictionary) -> Dictionary:
	return s.draft.get("gather", {}) if on(s) else {}


## Gathers them from this station. Returns them, [{face, sym}] for RollPopup.
static func gather(s: Dictionary, station: String) -> Array:
	var g := gathering(s)
	if not g.get("opts", []).has(station):
		return []
	s.draft.erase("gather")
	var got := range(int(g.n)).map(func(_i): return _give(s, Rng.pick(station_suits(station))))
	note(s, "gather", station, g.opts, {"pay": ",".join(got.map(func(x): return x.sym))})
	return got


## Something to take before the choices on the mat: elements to gather, a
## node's cards, the next station or the score on the board.
static func waiting(s: Dictionary) -> bool:
	return on(s) and (s.draft.has("gather") or s.draft.has("prize") or phase(s) in ["stations", "map"])


## The challenge scored `tier` (0-4): the run ends, or its elements wait in
## gathering() and the next phase starts. Returns what a badge gave, [{face, sym}] for RollPopup.
static func finish(s: Dictionary, tier: int) -> Array:
	var n := int(s.draft.n)
	s.draft.opts = []
	if tier == 0 or grand(s):
		s.ended = true
		s.draft.won = grand(s)
		return []
	var got := _badges_after(s)
	var foe = rival(s, round_of(n))
	s.draft.gather = {"n": dice(tier, foe != null), "opts": [foe.station] if foe != null else _take(Data.t("STATION_BY_NAME").keys(), 3)}
	if foe != null and n > 1:  # the opening one is the board's start
		s.draft.stop = int(s.draft.get("stop", 0)) + 1
	if foe != null:  # a station beaten: 1 of 3 of its badges, then 1 of 3 of its display's cards (the user, 2026-12-04), then it buys cards
		s.draft.buyer = foe.station
		s.draft.n = n + 1
		_round(s)
		_next_leg(s)
		s.draft.unmapped = true  # its nodes too: advance()
		s.draft.opts = Badges.offer(s, foe.station)
		s.draft.phase = "badges"
		if s.draft.opts.is_empty():
			_display_cards(s)
		return got
	if tier >= 4:
		s.emptyElements = int(Util.get_or(s, "emptyElements", 0)) + 1
	s.draft.n = n + 1
	_round(s)
	s.draft.unmapped = true  # advance(), after the packs (the user, 2026-12-13)
	if not s.draft.has("leg"):  # a run from before the board, saved in its first challenge: no opening station to set it
		_next_leg(s)
	s.draft.tier = tier
	_offer_packs(s)
	return got


## A challenge's elements: 1 per breakpoint up to 3, a station beaten 3 (the user, 2026-12-14; 3 more before).
static func dice(tier: int, station_won := false) -> int:
	return 3 if station_won else Game.reward_of(tier).dice


## The badge bought for its price() (the user, 2026-12-14) and held for the rest of the run (MECHANICS.md "F2"); "": none.
static func choose_badge(s: Dictionary, id: String) -> bool:
	if phase(s) != "badges" or id != "" and (not s.draft.opts.has(id) or not short_suits(s, id).is_empty()):
		return false
	note(s, "badge", id, s.draft.opts)
	if id != "":
		_spend(s, price([id]))
		s.draft.badges = Util.get_or(s.draft, "badges", []) + [id]
	_display_cards(s)
	return true


## 1 of 3 of the cards the beaten station played (the user, 2026-12-13; from 2026-12-10
## its pack's); from LATE its capstone always among them, in 2 of the 3 places.
static func _display_cards(s: Dictionary) -> void:
	var foe: Dictionary = s.draft.rival
	var offer := _beaten_cards(s)
	var cap: Array = offer.filter(func(c): return Data.t("ITEM_TIER")[c] == "CAPSTONE").slice(0, 1) if int(s.draft.n) - 1 >= LATE else []
	var pack := {"kind": "station", "name": foe.station}  # cards of it if too few are left to take
	var most := choice_size(s) - cap.size()
	s.draft.opts = (cap + _take(offer.filter(func(c): return Data.t("ITEM_TIER")[c] != "CAPSTONE"), most)).slice(0, most)
	if s.draft.opts.size() < most:
		s.draft.opts += _draw(s, pack, stage(s), most + s.draft.opts.size()).filter(func(c): return not s.draft.opts.has(c)).slice(0, most - s.draft.opts.size())
	s.draft.from = pack
	s.draft.shine = _shine(s, s.draft.opts.filter(func(c): return not cap.has(c)))
	s.draft.phase = "cards"
	if s.draft.opts.is_empty():
		_after_cards(s)


## The cards a beaten station's display played that can be taken at this stage.
static func _beaten_cards(s: Dictionary) -> Array:
	var at := stage(s)
	return s.draft.rival.cards.filter(func(c): return can_take(s, c) and (Data.t("ITEM_TIER")[c] == "CAPSTONE" or open_at(c, at)
		and (at != 2 or Data.t("ITEM_TIER")[c] != "CREATION" or Rng.next() < ODDS[1][2])))


## A challenge passed: the run badges' doing. Fertilizer: the lowest-point
## card played +2 for good; Ore Cart: a Metal element (in the elements got).
static func _badges_after(s: Dictionary) -> Array:
	var played: Array = Util.get_or(s, "mat", [])
	if Badges.has(s, "fertilizer") and not played.is_empty():
		var low: Array = played.duplicate()
		low.sort_custom(func(a, b): return Mat.card(s, a).points < Mat.card(s, b).points)
		s.cardBonus = Util.get_or(s, "cardBonus", {})
		s.cardBonus[low[0]] = int(s.cardBonus.get(low[0], 0)) + 2
	for n in played:  # a galactic pack's Crystal: 1 in 4 it breaks
		if Util.get_or(s, "marks", {}).get(n) == "crystal" and Rng.next() < 0.25:
			s.items.erase(n)
			s.marks.erase(n)
	if not Badges.has(s, "ore_cart"):
		return []
	return [_give(s, "metal")]


# ---- Tier IV and galactic packs (MECHANICS.md "F2")

const TOP := {"kind": "top", "name": "Tier IV"}
const GALACTIC := {"kind": "galactic", "name": "Galactic Pack"}
const TOP_ODDS := [[LATE, 0.45], [19, 1.0]]  # [from the challenge just played, the chance], once a run
const GALACTIC_FROM := 3
const GALACTIC_ODDS := 0.10


## The tier 3 cards with the most points: the top quarter.
static func top_cards() -> Array:
	var all: Array = Data.t("ITEM_TIER").keys().filter(func(n): return Data.t("ITEM_TIER")[n] == "CREATION" and Catalog.mat_card(n) != null)
	all.sort_custom(func(a, b): return Catalog.mat_card(a).points > Catalog.mat_card(b).points)
	return all.slice(0, ceili(all.size() / 4.0))


## Now and then one of the packs on offer is Tier IV's or a galactic one.
static func _special_packs(s: Dictionary, out: Array) -> void:
	var done := int(s.draft.n) - 1  # the challenge just played
	var top := 0.0
	for r in TOP_ODDS:
		if done >= r[0]:
			top = r[1]
	if top > 0 and not s.draft.get("topSeen") and Rng.next() < top and not pack_pool(s, TOP, 4).is_empty():
		s.draft.topSeen = true
		if out.is_empty():
			out.append(TOP.duplicate())
		else:
			out[-1] = TOP.duplicate()
	if done >= GALACTIC_FROM and Rng.next() < GALACTIC_ODDS and not (out.size() == 1 and out[0].kind == "top"):  # never in Tier IV's place
		if out.is_empty():
			out.append(GALACTIC.duplicate())
		else:
			out[0] = GALACTIC.duplicate()


## A galactic pack's effect chosen: done at once, or its cards to pick next (cosmic_card).
static func choose_galactic(s: Dictionary, id: String) -> bool:
	if phase(s) != "galactic" or not s.draft.opts.has(id):
		return false
	var g: Dictionary = Data.t("GALACTIC_BY_ID")[id]
	note(s, "galactic", id, s.draft.opts)
	if int(g.cards) > 0:
		if s.draft.get("cosmic", {}).get("id") != id:
			s.draft.cosmic = {"id": id, "left": int(g.cards)}
		return true
	match id:
		"comet":
			var left: Array = Data.t("BADGES").map(func(b): return b.id).filter(func(b): return not Badges.has(s, b))
			if not left.is_empty():
				s.draft.badges = Util.get_or(s.draft, "badges", []) + [Rng.pick(left)]
		"solar_flare":  # each element held once more, 5 at most
			var more := 0
			for sym in s.elements.keys():
				var k := mini(int(s.elements[sym]), 5 - more)
				s.elements[sym] = Catalog.count(s, sym) + k
				more += k
		"lucky_star":
			var cards: Array = s.items.filter(func(n): return not Mat.is_capstone(Catalog.mat_card(n)) and Mat.level(s, n) < GOLD)
			if not cards.is_empty() and Rng.next() < 0.25:
				s.ups = Util.get_or(s, "ups", {})
				s.ups[Rng.pick(cards)] = GOLD
	_after_cards(s)
	return true


## The deck cards the effect being used can change.
static func cosmic_cards(s: Dictionary) -> Array:
	var c = s.draft.get("cosmic")
	if c == null:
		return []
	return s.items.filter(func(n): return not Mat.is_capstone(Catalog.mat_card(n)) \
		and (c.id != "nebula" or Mat.level(s, n) < GOLD) and (c.id != "supernova" or not _nova(s, n).is_empty()))


const PLANETS := {"mercury": "metal", "venus": "organic", "earth": "earth", "jupiter": "reactive"}


## A card changed by the effect being used; the pack's done when no more are left.
static func cosmic_card(s: Dictionary, name: String) -> bool:
	if phase(s) != "galactic" or not cosmic_cards(s).has(name):
		return false
	var id: String = s.draft.cosmic.id
	note(s, id, name)
	match id:
		"black_hole":
			_drop(s, name)
		"nebula":
			s.ups = Util.get_or(s, "ups", {})
			s.ups[name] = Mat.level(s, name) + 1
		"supernova":
			var to: String = Rng.pick(_nova(s, name))
			s.items[s.items.find(name)] = to
			Util.get_or(s, "ups", {}).erase(name)
		"pulsar":
			s.cardBonus = Util.get_or(s, "cardBonus", {})
			s.cardBonus[name] = int(s.cardBonus.get(name, 0)) + 10
		"quasar", "prism", "crystal", "meteorite":
			s.marks = Util.get_or(s, "marks", {})
			s.marks[name] = id
		_:  # a planet: its colour's icon
			s.gains = Util.get_or(s, "gains", {})
			s.gains[name] = s.gains.get(name, []) + [PLANETS[id]]
	s.draft.cosmic.left -= 1
	if s.draft.cosmic.left <= 0:
		cosmic_done(s)
	return true


## Picking stopped (all done, or fewer taken): on.
static func cosmic_done(s: Dictionary) -> void:
	if phase(s) == "galactic" and s.draft.has("cosmic"):
		s.draft.erase("cosmic")
		_after_cards(s)


## Supernova's: cards of its station one tier up (the same tier at the top), not owned.
static func _nova(s: Dictionary, name: String) -> Array:
	var c: Dictionary = Catalog.mat_card(name)
	var up: String = {"MATERIAL": "COMPONENT", "COMPONENT": "CREATION"}.get(c.tier, "CREATION")
	var of := pool(s, [up]).filter(func(n): return n != name and Catalog.mat_card(n).stations.any(func(st): return c.stations.has(st)))
	var now := of.filter(func(n): return open_at(n, stage(s)))
	return of if now.is_empty() else now


static func _offer_packs(s: Dictionary) -> void:
	s.draft.opts = packs(s, stage(s))
	_special_packs(s, s.draft.opts)
	if Badges.has(s, "star_chart"):  # what's inside, seen before choosing
		for p in s.draft.opts.filter(func(p): return p.kind != "galactic"):
			p.cards = _draw(s, p, stage(s), choice_size(s))
	s.draft.phase = "pick"
	if s.draft.opts.is_empty():
		_after_cards(s)


## The card chosen: on.
static func _after_cards(s: Dictionary) -> void:
	s.draft.opts = []
	s.draft.erase("from")
	s.draft.erase("shine")
	s.draft.erase("rerolled")
	_now_ready(s)


const BITING := 5  # the stations offered are of these many whose rules would have cost the last mat the most


## The next stop reached: 1 of 3 stations to face.
static func _offer_stations(s: Dictionary) -> void:
	s.draft.phase = "stations"
	var of: Array = Hand._shuffled(Data.t("STATION_BY_NAME").keys())
	if stage_at(int(s.draft.n)) > 1:
		var bites := {}
		for st in of:
			bites[st] = bite(s, st)
		of.sort_custom(func(a, b): return bites[a] > bites[b])
		of = of.slice(0, BITING)
	s.draft.opts = _take(of, HARD.size())
	s.draft.rivals = {}
	for i in HARD.size():
		s.draft.rivals[s.draft.opts[i]] = _display(s, s.draft.opts[i], HARD[i], station_most(s))
	s.draft.opts.sort_custom(func(a, b): return s.draft.rivals[a].score < s.draft.rivals[b].score)


## On to the next challenge; before it, cards to sell to a station just
## beaten, if any can be, and then the score on the board.
static func _now_ready(s: Dictionary) -> void:
	s.draft.phase = "map" if unmapped(s) else "ready"
	if s.draft.has("buyer"):
		if most_sold(s) > 0:
			s.draft.phase = "sell"
		else:
			s.draft.erase("buyer")


# ---- selling to a beaten station (the user, 2026-12-12)

const LEAST := 6  # cards a deck keeps


## A card out of the deck for good, and all that was done to it.
static func _drop(s: Dictionary, name: String) -> void:
	s.items.erase(name)
	for k in ["ups", "cardBonus", "gains", "marks"]:
		Util.get_or(s, k, {}).erase(name)


## How many cards can be sold: never a capstone, LEAST stay.
static func most_sold(s: Dictionary) -> int:
	return maxi(0, s.items.filter(func(n): return PLAIN.has(Data.t("ITEM_TIER")[n])).size() - LEAST)


## What these cards sell for: {suit: n}; "any": of a card with several suits
## (or the station's, for tier 1), each a random one of them.
static func sale(s: Dictionary, names: Array) -> Dictionary:
	var out := {}
	for n in names:
		if _pay_count(s, n) == 0:
			continue
		var of := _sale_suits(s, n)
		var k: String = of[0] if of.size() == 1 else "any"
		out[k] = out.get(k, 0) + _pay_count(s, n)
	return out


## A card pays 1 element, silver 2, gold 3; double to its own station. Tier 1:
## not doubled there, and nothing anywhere else (the user, 2026-12-12).
static func _pay_count(s: Dictionary, name: String) -> int:
	var own := sells_home(s, name)
	if Mat.is_tier1(Catalog.mat_card(name)):
		return 1 + Mat.level(s, name) if own else 0
	return (1 + Mat.level(s, name)) * (2 if own else 1)


## The station buying is one of the card's own.
static func sells_home(s: Dictionary, name: String) -> bool:
	return Catalog.mat_card(name).stations.has(s.draft.get("buyer", ""))


## The suits a card sells for: the ones printed on it; tier 1's, the station's.
static func _sale_suits(s: Dictionary, name: String) -> Array:
	if Mat.is_tier1(Catalog.mat_card(name)):
		return station_suits(s.draft.get("buyer", ""))
	var out := []
	for su in Catalog.mat_card(name).pips:
		if not out.has(su):
			out.append(su)
	return out


## Sells these, none too: then on to the next challenge. Returns the elements, as skip() does.
static func sell(s: Dictionary, names: Array) -> Array:
	if phase(s) != "sell" or names.size() > most_sold(s) \
			or names.any(func(n): return not s.items.has(n) or not PLAIN.has(Data.t("ITEM_TIER")[n]) or names.count(n) > 1):
		return []
	var got := []
	for n in names:
		var of := _sale_suits(s, n)
		for i in _pay_count(s, n):
			got.append(_give(s, Rng.pick(of)))
		_drop(s, n)
	if not names.is_empty():
		note(s, "sell", ",".join(names), [], {"pay": ",".join(got.map(func(g): return g.sym))})
	s.draft.erase("buyer")
	_now_ready(s)
	return got


# ---- rival stations (the user, 2026-12-03: a first test of station leaders)

## What an easy, a medium and a hard station's display scores, of the challenge's figure.
const HARD := [1.4, 1.4, 1.4]  # every one the hard setting (the user, 2026-12-10; was easy 0.7, medium 1.0, hard 1.4)


## The station faced in that round's challenge: {station, cards, score, round}, or null.
static func rival(s: Dictionary, round: int) -> Variant:
	var r = s.draft.get("rival") if on(s) else null
	return r if r != null and int(r.round) == round else null


## A station's own display (the user, 2026-12-10: much harder): a full
## board of its cards, the best of a few; the board's first one tier 1 card short.
## most: a score it stays under (the opening's), by fewer cards.
static func _display(s: Dictionary, station: String, hard := 1.0, most := INF) -> Dictionary:
	var order := station_order(s, station)
	var all := pool(s, PLAIN, "", true).filter(func(n): return Catalog.mat_card(n).stations.has(station))  # its cards are the reward once beaten
	if hard > 1.0:  # a hard one's from the better two thirds of its cards
		all.sort_custom(func(a, b): return Catalog.mat_card(a).points < Catalog.mat_card(b).points)
		all = all.slice(all.size() / 3)
	var cap: String = Catalog.station(station).capstone[1]
	var with_cap: Array = [Catalog.mat_card(cap)] if int(s.draft.n) >= LATE else []  # played to make the most of it (the user, 2026-12-10)
	var best := {}
	for i in TRIES if most == INF else TRIES * 10:
		if i >= TRIES and best.score >= most * NEAR:
			break
		var cards := with_cap.duplicate()
		for n in Hand._shuffled(all):
			var c: Dictionary = Catalog.mat_card(n)
			if not cards.has(c) and Mat.fits(cards + [c], Mat.stage(s)) \
					and (most == INF or rival_score(s, cards + [c], order).total <= most):
				cards.append(c)
		if int(s.draft.get("stop", 0)) == 0 and most == INF:  # the board's first station: one tier 1 card short of full
			var ones := cards.filter(func(c): return Mat.is_tier1(c))
			if not ones.is_empty():
				cards.erase(ones[0])
		var sc: float = rival_score(s, cards, order).total
		if best.is_empty() or sc > best.score:
			best = {"cards": cards.map(func(c): return c.name), "score": floorf(sc), "order": order}  # as the points pill shows it
	return best


const MOST := 1.0  # a station's display scores at most this far from the first breakpoint to the second: up to it (the user, 2026-12-13; was 0.3)


static func station_most(s: Dictionary) -> float:
	var t := breakpoints(int(s.draft.n))
	return lerpf(t[0], t[1], MOST)


const TRIES := 4  # full boards tried, the best kept; under a limit, up to 10 times as many till one is NEAR it
const NEAR := 0.75  # of the limit: a station's score is a challenge, never a gimme (the user, 2026-12-13)
const OPENING := 120.0  # the opening station's display: at most this, half way to the 2nd breakpoint: a deck is 6 cards then, and losing ends the run (was 30)


## The station to face next; then its challenge.
static func choose_station(s: Dictionary, station: String) -> bool:
	if phase(s) != "stations" or not s.draft.opts.has(station):
		return false
	note(s, "station", station, s.draft.opts.map(func(st): return "%s %d" % [st, s.draft.rivals[st].score]))
	s.draft.rival = s.draft.rivals[station].merged({"station": station, "round": int(s.visits), "read": true})  # its challenge read as it was chosen
	s.draft.rivals = {}
	s.draft.phase = "ready"
	return true


# ---- paying (the user, 2026-12-04): elements, one per suit icon on the card

## Buying these cards from a choice (the user, 2026-12-13; paid on playing them before): an element of
## each colour icon printed on each card, an upgrade too (tier 1 has none: free; a capstone is paid when
## activated); icons gained or marked don't add to it. A board node's cards are a reward: free. A badge: its
## own 2 (the user, 2026-12-14). {suit: n}.
static func price(names: Array) -> Dictionary:
	var need := {}
	for n in names:
		var c = Catalog.mat_card(n)
		for su in Data.t("BADGE_BY_ID")[n].cost if Data.t("BADGE_BY_ID").has(n) else c.pips if c != null and not Mat.is_capstone(c) else []:
			need[su] = need.get(su, 0) + 1
	return need


## The suits a card costs more of than are held (its icons fade where it's on offer).
static func short_suits(s: Dictionary, name: String) -> Array:
	return lacks(s, price([name]))


## A card on offer that can be taken and paid for.
static func can_buy(s: Dictionary, name: String) -> bool:
	return can_take(s, name) and short_suits(s, name).is_empty()


## Who pays a price ({suit: n}): your own elements first, then a "?" for each
## one missing (the user, 2026-12-12). {use: {suit: n}, unknown: n, short: the
## suits missing some if there aren't enough "?"}. The strip lights it, _spend() spends it.
static func payment(s: Dictionary, need: Dictionary) -> Dictionary:
	var use := {}
	var gap := {}
	for su in need:
		var n := mini(int(Catalog.count(s, su)), int(need[su]))
		if n > 0:
			use[su] = n
		if n < int(need[su]):
			gap[su] = int(need[su]) - n
	var unknown: int = gap.values().reduce(func(a, x): return a + x, 0)
	var enough := unknown <= int(Util.get_or(s, "emptyElements", 0))
	return {"use": use, "unknown": unknown, "short": [] if enough else gap.keys()}


## The suits of a price that can't be paid, "?" counted.
static func lacks(s: Dictionary, need: Dictionary) -> Array:
	return payment(s, need).short


## Spends a price that's covered.
static func _spend(s: Dictionary, need: Dictionary) -> void:
	var p := payment(s, need)
	for su in p.use:
		s.elements[su] = Catalog.count(s, su) - p.use[su]
		if s.elements[su] <= 0:
			s.elements.erase(su)
	if p.unknown > 0:
		s.emptyElements = int(s.emptyElements) - p.unknown


## What a capstone costs to build or activate, {suit: n}: its usual suit cost (the user, 2026-12-04).
static func build_price(name: String) -> Dictionary:
	var need := {}
	for su in Data.t("ITEM_SUIT_COST_TABLE").get(name, []):
		need[su] = need.get(su, 0) + 1
	return need


## A station's name without its "The" (the user, 2026-12-10): "Ocean".
static func short(station: String) -> String:
	return station.trim_prefix("The ")


## An owned capstone's power for this challenge (the user, 2026-12-10): played
## from off the board onto the mat's capstone side by paying its colours, up
## to MAT_CAPSTONE_SLOTS; they come off when the next challenge starts.
static func can_activate(s: Dictionary, name: String) -> bool:
	var on: Array = Util.get_or(s, "capsOn", [])
	return phase(s) == "check" and Mat.caps_owned(s).has(name) and not on.has(name) \
		and on.size() < int(Data.t("MAT_CAPSTONE_SLOTS")) and lacks(s, build_price(name)).is_empty()


static func activate(s: Dictionary, name: String) -> bool:
	if not can_activate(s, name):
		return false
	_spend(s, build_price(name))
	note(s, "activate", name)
	s.capsOn = Util.get_or(s, "capsOn", []) + [name]
	return true


## The capstone on the mat's Activate button (the user, 2026-12-11): the first
## owned that's not active yet; with no more to activate, the first active; "" with none.
static func button_cap(s: Dictionary) -> String:
	var active := Mat.caps_on(s)
	var left := Mat.caps_owned(s).filter(func(n): return not active.has(n))
	if not left.is_empty() and active.size() < int(Data.t("MAT_CAPSTONE_SLOTS")):
		return left[0]
	return "" if active.is_empty() else active[0]


## A drafted capstone can be built now: outside a challenge's plays, and paid for.
static func can_build(s: Dictionary, name: String) -> bool:
	return caps(s).has(name) and (phase(s) != "check" or s.mat.is_empty()) and lacks(s, build_price(name)).is_empty()


## Builds it (the user, 2026-12-04): from then on its power, points and icons count.
static func build(s: Dictionary, name: String) -> bool:
	if not can_build(s, name):
		return false
	_spend(s, build_price(name))
	note(s, "build", name)
	s.draft.caps.erase(name)
	s.items.append(name)
	return true
