## Draft & Craft's board: how far the run's Quarks have come (the stations are its
## stops), when a station or the finish is due, and the rewards on the way
## between them (nodes: elements, "?" and single cards). Drawn by DraftBoard.
## s.draft: {leg: {from, to}, stop, nodes, queue, prize, unmapped, won}
class_name DraftPath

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
		sum += float(c.q) / Draft.breakpoints(Draft.number(int(c.v)))[1]
	return clampf(sum / last.size(), 0.1, 10.0)


## A station beaten: the next stop is set from the Quarks so far. Its distance
## is the next two challenges' breakpoints, more for a player who scores well
## above them and less for one below (the square root: scoring well still gets
## there sooner). Tuned on tests/draft_sim: 2 mat challenges in 60%, 3 in 22%, 1 in 9%.
## s.draft.leg: {from: the total before that station's score, to}.
static func next_leg(s: Dictionary) -> void:
	var n := int(s.draft.n)  # the next challenge
	var total := Draft.quarks(s)
	var past: Array = Util.get_or(s, "checkLog", [])
	s.draft.leg = {"from": total - (float(past[-1].q) if not past.is_empty() else 0.0),
		"to": total + LEG * (Draft.breakpoints(n)[1] + Draft.breakpoints(n + 1)[1]) * sqrt(form(s))}


## The next challenge is a station's: the total has reached the next stop. Never
## two in a row, and after a single mat challenge only if it reached its top breakpoint.
static func station_due(s: Dictionary) -> bool:
	var n := int(s.draft.n)
	if Draft.grand(s) or int(s.draft.get("stop", 0)) >= STATIONS - 1 or not s.draft.has("leg") or Draft.quarks(s) < float(s.draft.leg.to):
		return false
	if unmapped(s) or station_at(s, n - 1):  # the board hasn't its score yet
		return false
	return not station_at(s, n - 2) or int(s.draft.get("tier", 0)) >= 4


## Challenge n was (or is) a station's: its display faced, or a race's round at a station node.
static func station_at(s: Dictionary, n: int) -> bool:
	return DraftStations.rival(s, Draft.round_of(n)) != null or DraftRace.at_station(s, n)


## The score not on the board yet reaches the next stop: a station comes next.
static func station_coming(s: Dictionary) -> bool:
	return unmapped(s) and station_due(s.merged({"draft": s.draft.merged({"unmapped": false}, true)}, true))


## The total has reached the board's finish: the bar is full, the run ends at once (the user, 2026-12-19).
## more: a score not in the total yet (the count, before Game.finish_draft_check()).
static func full(s: Dictionary, more := 0.0) -> bool:
	return int(s.draft.get("stop", 0)) >= STATIONS - 1 and s.draft.has("leg") and Draft.quarks(s) + more >= float(s.draft.leg.to)


## The same, its last score on the board (an older save's, past its count).
static func finish_due(s: Dictionary) -> bool:
	return full(s) and not unmapped(s)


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
	var part: float = (Draft.quarks(s) - late - leg.from) / maxf(1, leg.to - leg.from)
	return stop + (1.0 if part >= 1 and (station_due(s) or finish_due(s) or station_at(s, int(s.draft.n)))
		else part if part < 0.8 else 0.87 - 0.07 * exp(-3 * (part - 0.8)))  # slower and slower: a score always moves it


## A challenge's passed and its score isn't on the board yet: that comes after
## all its rewards (and the selling), just before the next challenge (the user, 2026-12-13).
static func unmapped(s: Dictionary) -> bool:
	return s.draft.get("unmapped", false) == true


## Then it was a station's: its stop, too, isn't on the board yet.
static func stop_unmapped(s: Dictionary) -> bool:
	return unmapped(s) and station_at(s, int(s.draft.n) - 1)


# ---- the board's reward nodes (MECHANICS.md "F4", the user 2026-12-12)

const NODE_AT := [1 / 3.0, 2 / 3.0]  # of a leg: evenly spread (the user, 2026-12-13)
const GOLD_CARD := 0.5  # a single card: a gold tier 1 or 2 one this often, else a Tier IV one


## Two between every two stops, in order along the board. Each is {k, ...}:
## "elements" (suit, n), "unknown" (n), "card" (a new one), "up" (one of the deck's, a level up; both the user,
## 2026-12-14: no more packs here); got: passed, and paid.
static func new_nodes() -> Array:
	var others := Hand._shuffled(["unknown", "unknown", "unknown", "up", "up", "up", "card", "card"])
	var out := []
	for half in 2:
		var kinds: Array = ["elements", "elements", "elements", "card"] + others.slice(4 * half, 4 * half + 4)
		for k in Hand._shuffled(kinds):
			match k:
				"elements": out.append({"k": k, "suit": Draft.any_suit(), "n": 2 + half})
				"unknown": out.append({"k": k, "n": 1})
				_: out.append({"k": k})
	return out


## Where a node is along the board, as board_at().
static func node_at(i: int) -> float:
	return i / 2 + NODE_AT[i % 2]


## The nodes the run has passed and not had: elements and "?" are paid now,
## cards wait in s.draft.queue, the first of them open (prize()).
static func pay_nodes(s: Dictionary) -> void:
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
					Draft.give_element(s, d.suit)
				Draft.note(s, "node", "%d %s" % [d.n, d.suit], [], {"at": i})
			"unknown":
				s.emptyElements = int(Util.get_or(s, "emptyElements", 0)) + int(d.n)
				Draft.note(s, "node", "%d ?" % d.n, [], {"at": i})
			_: s.draft.queue = s.draft.get("queue", []) + [i]
	_open_prize(s)


## The first waiting node's cards, drawn only now: what an earlier one gave counts.
static func _open_prize(s: Dictionary) -> void:
	if s.draft.has("prize") or s.draft.get("queue", []).is_empty():
		return
	var i := int(s.draft.queue.pop_front())
	var d: Dictionary = s.draft.nodes[i]
	var p := {"node": i, "cards": [], "from": {}, "shine": {}}
	var own: Array = s.items.filter(func(n): return DraftPacks.PLAIN.has(Data.t("ITEM_TIER")[n]) and Draft.can_take(s, n)) if d.k == "up" else []
	if not own.is_empty():  # taken again, it's upgraded (Draft.add_card())
		p.cards = [Rng.pick(own)]
		p.from = {"kind": "station", "name": Catalog.mat_card(p.cards[0]).stations[0]}
	else:
		var gold := DraftPacks.pool(s, ["MATERIAL", "COMPONENT"], "", true).filter(func(n): return Draft.can_take(s, n) and DraftPacks.open_at(n, Draft.stage(s)))
		var top := DraftPacks.top_cards().filter(func(n): return Draft.can_take(s, n) and DraftPacks.open_at(n, Draft.stage(s)))
		var is_gold := top.is_empty() or Rng.next() < GOLD_CARD and not gold.is_empty()
		var of := gold if is_gold else top
		if not of.is_empty():
			p.cards = [Rng.pick(of)]
			p.from = {"kind": "station", "name": Catalog.mat_card(p.cards[0]).stations[0]}  # its colours if it's skipped
			if is_gold:
				p.shine = {p.cards[0]: Draft.GOLD}
	s.draft.prize = p


## The node's cards to take now, {node, cards, from, shine}, or {}. Comes before any other choice.
static func prize(s: Dictionary) -> Dictionary:
	return s.draft.get("prize", {}) if Draft.on(s) else {}


## The prize's cards, a gift: all of them into the deck (the user, 2026-12-13).
## None it can take (all gold already): elements instead (DraftPay.gather_suits()),
## returned as [{face, sym}] for RollPopup. The next one waiting opens.
static func take_prize(s: Dictionary) -> Array:
	var p := prize(s)
	if p.is_empty():
		return []
	var names: Array = p.cards.filter(func(n): return Draft.can_take(s, n))
	for n in names:
		Draft.add_card(s, n, p)
	var got := DraftPay.gather_suits(s, p.from).map(func(su): return Draft.give_element(s, su)) if names.is_empty() else []
	Draft.note(s, "node", ",".join(names if got.is_empty() else got.map(func(g): return g.sym)), p.cards, {"at": int(p.node)})
	s.draft.erase("prize")
	_open_prize(s)
	return got
