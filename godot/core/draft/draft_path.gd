## Draft & Craft's board: how far the run's Quarks have come (the stations are its
## stops), when a station or the finish is due, and the rewards on the way
## between them (nodes: elements, "?" and single cards). Drawn by DraftBoard.
## s.draft: {leg: {from, to}, stop, nodes, queue, prize, unmapped, won}
class_name DraftPath

## The stops on the board: the start (the opening station), STATIONS - 1 more, the finish.
const STATIONS := 8
const QUICK_STATIONS := 7  # Quick Draft: 6 stations, then the finish (the user, 2026-12-20)


## The board's stops for this run (STATIONS, or a Quick Draft's).
static func stations(s: Dictionary) -> int:
	return QUICK_STATIONS if Draft.quick(s) else STATIONS

## A station beaten (or the opening one): the next stop, at its fixed Quark total
## (DRAFT_STOPS, from 3 play-tested runs: the user, 2026-12-20; was form-based legs).
## The last stop is the finish. s.draft.leg: {from: the stop before (0 at the start), to}.
static func next_leg(s: Dictionary) -> void:
	var stops: Array = Data.t("DRAFT_QUICK_STOPS" if Draft.quick(s) else "DRAFT_STOPS")
	var k := clampi(int(s.draft.get("stop", 0)), 0, stations(s) - 1)
	s.draft.leg = {"from": 0.0 if k == 0 else float(stops[k - 1]), "to": float(stops[k])}


## The next challenge is a station's: the total has reached the next stop. Stations chain:
## a total past two stops gives two in a row (the user, 2026-12-20; was never two in a row).
static func station_due(s: Dictionary) -> bool:
	if Draft.grand(s) or int(s.draft.get("stop", 0)) >= stations(s) - 1 or not s.draft.has("leg") or Draft.quarks(s) < float(s.draft.leg.to):
		return false
	return not unmapped(s)  # the board hasn't its score yet


## A solo run's board (no ghost): its bar is the run's total itself (free_at), held at
## reach() (the user, 2026-12-20: one continuous fill, faded only past a station it stops at).
static func solo_board(s: Dictionary) -> bool:
	return Draft.on(s) and s.draft.has("leg") and DraftRace.ghost_of(s).is_empty()


## How far the solid bar may go: the next station not yet beaten (one just beaten whose score
## isn't on the board yet still holds it), or the finish.
static func reach(s: Dictionary) -> float:
	if s.draft.get("won"):
		return float(stations(s))
	return minf(int(s.draft.get("stop", 0)) - int(stop_unmapped(s)) + 1, stations(s))


## Where q Quarks would be on the board with no stop to wait at: the banked score's
## faded bar ahead of the marker (the user, 2026-12-20).
static func free_at(s: Dictionary, q: float) -> float:
	var stops: Array = Data.t("DRAFT_QUICK_STOPS" if Draft.quick(s) else "DRAFT_STOPS")
	for k in stops.size():
		var from := 0.0 if k == 0 else float(stops[k - 1])
		if q < float(stops[k]):
			return k + maxf(0.0, q - from) / maxf(1.0, float(stops[k]) - from)
	return float(stops.size())


## Challenge n was (or is) a station's: its display faced, or a race's round at a station node.
static func station_at(s: Dictionary, n: int) -> bool:
	return DraftStations.rival(s, Draft.round_of(n)) != null or DraftRace.at_station(s, n)


## The score not on the board yet reaches the next stop: a station comes next.
static func station_coming(s: Dictionary) -> bool:
	return unmapped(s) and station_due(s.merged({"draft": s.draft.merged({"unmapped": false}, true)}, true))


## The total has reached the board's finish: the bar is full, the run ends at once (the user, 2026-12-19).
## more: a score not in the total yet (the count, before Game.finish_draft_check()).
static func full(s: Dictionary, more := 0.0) -> bool:
	return int(s.draft.get("stop", 0)) >= stations(s) - 1 and s.draft.has("leg") and Draft.quarks(s) + more >= float(s.draft.leg.to)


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
		return stations(s)
	var stop := int(s.draft.get("stop", 0))
	if not s.draft.has("leg"):
		return stop
	var leg: Dictionary = s.draft.leg
	var late: float = s.checkLog[-1].q if unmapped(s) else 0.0
	var part: float = maxf(0, Draft.quarks(s) - late - leg.from) / maxf(1, leg.to - leg.from)  # a race station can come short of its stop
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
const HIGHER := 0.5  # a card found on the board's second half: tier 2+ this often, else tier 1


## Two between every two stops, in order along the board. Each is {k, ...}:
## "elements" (suit, n), "unknown" (n), "card" (one card, _open_prize(); "up" nodes became cards,
## the user 2026-12-19); got: passed, and paid.
static func new_nodes(s := {}) -> Array:
	var others := Hand._shuffled(["unknown", "unknown", "unknown", "card", "card", "card", "card", "card"])
	var more := stations(s) - 4  # a half's others: a Quick Draft's board has 2 nodes fewer
	var out := []
	for half in 2:
		var kinds: Array = ["elements", "elements", "elements", "card"] + others.slice(more * half, more * half + more)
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
	var p := {"node": i, "cards": [], "from": {}, "shine": {}}
	# A plain card, never shiny of its own: silver or gold only when the deck has it (Draft.add_card()).
	# First half of the board tier 1; second half tier 1 or tier 2+ (the user, 2026-12-19). An old "up" node is a card too.
	var groups: Array = [["MATERIAL"]] if 2 * i < s.draft.nodes.size() else [["MATERIAL"], ["COMPONENT", "CREATION"]]
	if groups.size() > 1 and Rng.next() < HIGHER:
		groups.reverse()
	for tiers in groups:
		var all: Array = DraftPacks.pool(s, tiers, "", true).filter(func(n): return Draft.can_take(s, n) and DraftPacks.open_at(n, Draft.stage(s)))
		var of: Array = all.filter(func(n): return not s.items.has(n) or Rng.next() < DraftPacks.OWNED_ODDS)
		if of.is_empty():
			of = all
		if not of.is_empty():
			p.cards = [Rng.pick(of)]
			p.from = {"kind": "station", "name": Catalog.mat_card(p.cards[0]).stations[0]}  # its colours if it's skipped
			break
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
