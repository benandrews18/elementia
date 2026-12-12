## Draft & Craft (MECHANICS.md "F", the user 2026-12-03): 24 challenges (12
## until 2026-12-11), the last the Grand Exhibition. The first is against the
## starting capstone's station; after it a station comes only when the run's
## total Quarks reach the next stop (station_due(); the board: DraftBoard). The run's own part is s.draft:
##   {phase, n, opts, caps, badges, from, shine, tier, rivals, rival}
## phase: "start" (choose 1 of 3 capstones), "packs" (2 to open), "ready" (the next challenge waits), "check"
## (it's being played), "badges" (a station beaten: 1 of 3 of its badges), "pick" (choose 1 of 3 packs), "cards" (1 of 3 cards,
## paid, or skip), "stations" (choose 1 of 3). n: the challenge faced, 1 to
## FINAL. stop: the stations beaten on the board (the opening one is its start).
## Second version (MECHANICS.md "F2", the user 2026-12-04): no shops; caps
## holds the capstones not built yet; from: what the cards on offer came
## from (a pack, or a beaten station); shine: an offered card's own upgrade.
## s.ups: the cards upgraded by taking them again (Mat.level).
## s.visits holds round_of(n), past any classic round, so the challenge and
## breakpoint code (Orders) works on it unchanged.
class_name Draft

const BASE := 300
const FINAL := 24  # the Grand Exhibition (the user, 2026-12-04)
const LAST := FINAL - 1
const LATE := 13  # the run's second half: station rules, capstones on displays and in packs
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
	return 0 if round <= BASE else mini(FINAL, (round - BASE) / int(Data.t("MAT_CHECK_EVERY")))


## A mat challenge's rule: "" (none), "request" or "grand" (a station's: rival().order).
static func kind(n: int) -> String:
	return "grand" if n == FINAL else "request" if n % 3 == 0 else ""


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
		sum += float(c.q) / Data.t("DRAFT_TIERS")[maxi(1, number(int(c.v))) - 1][1]
	return clampf(sum / last.size(), 0.1, 10.0)


## A station beaten: the next stop is set from the Quarks so far. Its distance
## is the next two challenges' breakpoints, more for a player who scores well
## above them and less for one below (the square root: scoring well still gets
## there sooner). Tuned on tests/draft_sim: 2 mat challenges in 60%, 3 in 22%, 1 in 9%.
## s.draft.leg: {from: the total before that station's score, to}.
static func _next_leg(s: Dictionary) -> void:
	var t: Array = Data.t("DRAFT_TIERS")
	var n := int(s.draft.n)  # the next challenge
	var total := quarks(s)
	var past: Array = Util.get_or(s, "checkLog", [])
	s.draft.leg = {"from": total - (float(past[-1].q) if not past.is_empty() else 0.0),
		"to": total + LEG * (t[mini(n, LAST) - 1][1] + t[mini(n + 1, LAST) - 1][1]) * sqrt(form(s))}


## The next challenge is a station's: the total has reached the next stop. Never
## two in a row, and after a single mat challenge only if it reached its top breakpoint.
static func station_due(s: Dictionary) -> bool:
	var n := int(s.draft.n)
	if n >= FINAL or int(s.draft.get("stop", 0)) >= STATIONS - 1 or not s.draft.has("leg") or quarks(s) < float(s.draft.leg.to):
		return false
	if rival(s, round_of(n - 1)) != null:
		return false
	return rival(s, round_of(n - 2)) == null or int(s.draft.get("tier", 0)) >= 4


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
	var part: float = (quarks(s) - leg.from) / maxf(1, leg.to - leg.from)
	return stop + (1.0 if part >= 1 and (station_due(s) or rival(s, int(s.visits)) != null)
		else part if part < 0.8 else 0.87 - 0.07 * exp(-3 * (part - 0.8)))  # slower and slower: a score always moves it


## A station's challenge (the user, 2026-12-04): a request that suits its
## cards in the first half, its rule in the second (STATION_CHALLENGES). The display
## faces it too.
static func station_order(s: Dictionary, station: String) -> Dictionary:
	var ch: Dictionary = Data.t("STATION_CHALLENGES")[station]
	if int(s.draft.n) >= LATE:
		return {"id": ch.rule, "p": station, "round": int(s.visits)}
	return {"id": ch.request[0], "p": ch.request[1], "round": int(s.visits)}


## The station rule in force ("" if none).
static func rule(s: Dictionary) -> String:
	var o = Orders.current(s)
	return o.id if Orders.is_rule(o) else ""


## A display's score, with the station's challenge on it.
static func rival_score(s: Dictionary, cards: Array, order) -> Dictionary:
	return Mat.score(cards, {"visits": s.visits, "order": order}, {})


## Challenges beaten so far (History: "3 / 24").
static func beaten(s: Dictionary) -> int:
	return FINAL if s.draft.get("won") else int(s.draft.n) - 1


static func tiers(round: int) -> Dictionary:
	var r: Array = Data.t("DRAFT_TIERS")[number(round) - 1]
	if number(round) == FINAL:  # the medals
		return {"one": r[0], "two": r[1], "three": r[2], "four": r[2]}
	var ri = rival(Game.state, round)
	if ri != null:  # one breakpoint, the top one: the station's score
		var goal: float = ri.score
		return {"one": goal, "two": goal, "three": goal, "four": goal}
	return {"one": r[0], "two": r[1], "three": r[2], "four": r[3]}


static func start(s: Dictionary) -> void:
	s.draft = {"phase": "start", "n": 1, "opts": _take(Data.t("CAPSTONES"), 3), "caps": [], "stop": 0}
	s.capsOn = []  # none beside the mat till activated in a challenge (activate())
	_round(s)


## The starting capstone chosen: owned, beside the mat as in Classic, its
## bonus now (the user, 2026-12-10; it was built later, 2026-12-04); its
## station's two packs to open.
static func begin(s: Dictionary, cap: String) -> bool:
	if phase(s) != "start" or not s.draft.opts.has(cap):
		return false
	note(s, "capstone", cap, s.draft.opts)
	s.draft.caps = []
	s.draft.opts = _start_packs(s, Catalog.entry(cap).station)
	s.items.append(cap)
	_built(s, cap)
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


static func _round(s: Dictionary) -> void:
	s.visits = round_of(int(s.draft.n))
	s.demoStage = mini(3, (int(s.draft.n) - 1) / 6)  # the mat grows three times, every 6 challenges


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

## Chances of a tier 1, 2 and 3 card, by the breakpoint reached.
const ODDS := [[0.6, 0.4, 0.0], [0.5, 0.4, 0.1], [0.35, 0.4, 0.25], [0.15, 0.45, 0.4]]
const FIRST_MOST := 10  # points: the most a tier I pack's tier 2 cards have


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


## What a pack of this tier (1-4) can hold.
static func pack_pool(s: Dictionary, pack: Dictionary, tier: int, owned := false) -> Array:
	if pack.kind == "top":  # Tier IV: the top quarter of tier 3 cards by points, those opened later too
		return top_cards().filter(func(n): return owned or not s.items.has(n))
	if pack.kind == "galactic":
		return []
	return pool(s, PLAIN, "", owned).filter(func(n): return shows(n, pack) \
		and (tier > 1 or Data.t("ITEM_TIER")[n] == "MATERIAL" or Data.t("ITEM_TIER")[n] == "COMPONENT" and Catalog.mat_card(n).points <= (ITEM_MOST if pack.kind == "item" else FIRST_MOST)))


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
	s.draft.opts = pack.cards if pack.has("cards") else _draw(s, pack, int(s.draft.tier), choice_size(s))  # Star Chart: drawn when offered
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


## The opening's gift, once: an element of each kind found at the starting
## station. [{face, sym}] for RollPopup; none if it's been given.
static func welcome(s: Dictionary) -> Array:
	var st = s.draft.get("welcome")
	if st == null:
		return []
	s.draft.erase("welcome")
	var got := []
	for sym in Catalog.sorted_dice(Catalog.station(st)):
		s.elements[sym] = Catalog.count(s, sym) + 1
		got.append({"face": got.size() % 6 + 1, "sym": sym})
	return got


## A card not in the deck, or one there still to upgrade (the user,
## 2026-12-04); a capstone not had yet, built or not.
static func can_take(s: Dictionary, name: String) -> bool:
	if Data.t("ITEM_TIER")[name] == "CAPSTONE":
		return not s.items.has(name) and not caps(s).has(name)
	return not s.items.has(name) or Mat.level(s, name) < GOLD


## The level it has once taken: one up if the deck has it, plus the offer's own shine.
static func next_level(s: Dictionary, name: String) -> int:
	var shine := int(Util.get_or(s.draft, "shine", {}).get(name, 0)) if on(s) else 0
	return mini(GOLD, (Mat.level(s, name) + 1 if s.items.has(name) else 0) + shine)


static func _add(s: Dictionary, name: String) -> void:
	if Data.t("ITEM_TIER")[name] == "CAPSTONE":  # owned at once, beside the mat (the user, 2026-12-10)
		s.items.append(name)
		_built(s, name)
		return
	var lv := next_level(s, name)
	if not s.items.has(name):
		s.items.append(name)
	if lv > 0:
		s.ups = Util.get_or(s, "ups", {})
		s.ups[name] = lv


## The capstones drafted, not built yet.
static func caps(s: Dictionary) -> Array:
	return Util.get_or(s.draft, "caps", []) if on(s) else []


## Takes a card on offer, paid with these elements, {sym: n}: exactly its
## price (a tier 1 card or a capstone: nothing).
static func choose_card(s: Dictionary, name: String, picks := {}) -> bool:
	if phase(s) != "cards" or not s.draft.opts.has(name) or not can_take(s, name) or not _pay(s, price(s, name), picks):
		return false
	var more := {"lv": next_level(s, name)} if next_level(s, name) > 0 else {}
	if not picks.is_empty():
		more.paid = picks.duplicate()
	note(s, "card", name, s.draft.opts, more)
	_add(s, name)
	s.draft.opts.erase(name)
	if int(s.draft.get("coral", 0)) > 0 and s.draft.opts.any(func(c): return can_take(s, c)):  # Coral Reef's: a second card
		s.draft.erase("coral")
		return true
	_after_cards(s)
	return true


## Skip and Gather's elements (the user, 2026-12-10): 2 after the first two
## challenges, 3 from the 6th on.
static func gather_count(s: Dictionary) -> int:
	return 2 if int(s.draft.n) - 1 < 6 else 3


## What Skip and Gather gives, one suit per element (the user, 2026-12-10):
## the pack's colour, or the station's colours in turn. Each is a random
## element of its suit, rolled when it's taken.
static func gather_suits(s: Dictionary) -> Array:
	var from: Dictionary = Util.get_or(s.draft, "from", {})
	var suits: Array = [from.name] if from.get("kind") == "suit" else Data.t("DRAFT_PACK_SUITS").get(from.get("name", ""), Data.t("ELEMENT_SUIT_LABEL").keys())
	var out := []
	for i in gather_count(s):
		out.append(suits[i % suits.size()])
	return out


## Nothing taken: Skip and Gather, a random element of each of
## gather_suits(). Returns them, [{face, sym}] for RollPopup.
static func skip(s: Dictionary) -> Array:
	if phase(s) == "galactic":  # free, so nothing for skipping it
		note(s, "skip", "", s.draft.opts)
		s.draft.erase("cosmic")
		_after_cards(s)
		return []
	if phase(s) != "cards":
		return []
	var got := []
	var of_suit: Dictionary = Data.t("ELEMENT_SUIT")
	for su in gather_suits(s):
		var sym: String = Rng.pick(of_suit.keys().filter(func(e): return of_suit[e] == su))
		s.elements[sym] = Catalog.count(s, sym) + 1
		got.append({"face": 1 + int(floor(Rng.next() * 6)), "sym": sym})
	note(s, "skip", ",".join(got.map(func(g): return g.sym)), s.draft.opts)
	_after_cards(s)
	return got


## The challenge scored `tier` (0-4): the run ends, or its elements come and
## the next phase starts. Returns the elements, [{face, sym}] for RollPopup.
static func finish(s: Dictionary, tier: int) -> Array:
	var n := int(s.draft.n)
	s.draft.opts = []
	if tier == 0 or n == FINAL:
		s.ended = true
		s.draft.won = n == FINAL
		return []
	var got := _badges_after(s)
	var foe = rival(s, round_of(n))
	for i in dice(tier, foe != null):  # Classic's dice: 3, and 1 per breakpoint up to 3 (the user, 2026-12-10)
		var sym: String = Rng.pick(Data.t("CORE_ELEMENT_SYMS"))
		s.elements[sym] = Catalog.count(s, sym) + 1
		got.append({"face": 1 + int(floor(Rng.next() * 6)), "sym": sym})
	if foe != null and n > 1:  # the opening one is the board's start
		s.draft.stop = int(s.draft.get("stop", 0)) + 1
	if foe != null:  # a station beaten: 1 of 3 of its badges, then 1 of 3 of its display's cards (the user, 2026-12-04)
		s.draft.n = n + 1
		_round(s)
		_next_leg(s)
		s.draft.opts = Badges.offer(s, foe.station)
		s.draft.phase = "badges"
		if s.draft.opts.is_empty():
			_display_cards(s)
		return got
	if tier >= 4:
		s.emptyElements = int(Util.get_or(s, "emptyElements", 0)) + 1
	s.draft.n = n + 1
	_round(s)
	if not s.draft.has("leg"):  # a run from before the board, saved in its first challenge: no opening station to set it
		_next_leg(s)
	s.draft.tier = tier
	_offer_packs(s)
	return got


## A challenge's elements, as Classic's dice (the user, 2026-12-10): TAKE,
## and 1 per breakpoint up to 3: 4 at the first, 5 at the second. A station
## beaten (one breakpoint): 4.
static func dice(tier: int, station_won := false) -> int:
	return int(Data.t("TAKE")) + (1 if station_won else Game.reward_of(tier).dice)


## The badge taken (MECHANICS.md "F2"): held for the rest of the run.
static func choose_badge(s: Dictionary, id: String) -> bool:
	if phase(s) != "badges" or not s.draft.opts.has(id):
		return false
	note(s, "badge", id, s.draft.opts)
	s.draft.badges = Util.get_or(s.draft, "badges", []) + [id]
	if Util.get_or(s.draft, "from", {}).get("kind") == "gift":  # Fruit Cake's: on as before
		s.draft.erase("from")
		s.draft.opts = []
		_now_ready(s)
	else:
		_display_cards(s)
	return true


## A beaten station's pack: tier I in the first 6 challenges, II in the next 6, III after.
static func station_tier(s: Dictionary) -> int:
	return clampi(1 + (int(s.draft.n) - 2) / 6, 1, 3)


## 1 of 3 cards of a pack of the beaten station's (the user, 2026-12-10; its
## display's cards before); from LATE its capstone always among them.
static func _display_cards(s: Dictionary) -> void:
	var foe: Dictionary = s.draft.rival
	var offer: Array = foe.cards.filter(func(c): return can_take(s, c))
	var cap: Array = offer.filter(func(c): return Data.t("ITEM_TIER")[c] == "CAPSTONE") if int(s.draft.n) - 1 >= LATE else []
	var pack := {"kind": "station", "name": foe.station}  # its own pack, of the run's stage (the user, 2026-12-10)
	s.draft.opts = cap + _draw(s, pack, station_tier(s), choice_size(s) - cap.size())
	if s.draft.get("metro"):  # Metropolis's: any card of its display, once
		s.draft.erase("metro")
		s.draft.opts = offer
	s.draft.from = pack
	s.draft.shine = _shine(s, s.draft.opts.filter(func(c): return not cap.has(c)))
	s.draft.phase = "cards"
	if s.draft.opts.is_empty():
		_after_cards(s)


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
	var sym: String = Rng.pick(Data.t("CORE_ELEMENT_SYMS").filter(func(e): return Data.t("ELEMENT_SUIT").get(e) == "metal"))
	s.elements[sym] = Catalog.count(s, sym) + 1
	return [{"face": 1 + int(floor(Rng.next() * 6)), "sym": sym}]


# ---- Tier IV and galactic packs (MECHANICS.md "F2")

const TOP := {"kind": "top", "name": "Tier IV"}
const GALACTIC := {"kind": "galactic", "name": "Galactic Pack"}
const TOP_ODDS := [[7, 0.05], [13, 0.45], [19, 1.0]]  # [from the challenge just played, the chance], once a run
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
			s.items.erase(name)
			Util.get_or(s, "ups", {}).erase(name)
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
	return pool(s, [up]).filter(func(n): return n != name and Catalog.mat_card(n).stations.any(func(st): return c.stations.has(st)))


static func _offer_packs(s: Dictionary) -> void:
	s.draft.opts = packs(s, int(s.draft.tier))
	_special_packs(s, s.draft.opts)
	if Badges.has(s, "star_chart"):  # what's inside, seen before choosing
		for p in s.draft.opts.filter(func(p): return p.kind != "galactic"):
			p.cards = _draw(s, p, int(s.draft.tier), choice_size(s))
	s.draft.phase = "pick"
	if s.draft.opts.is_empty():
		_after_cards(s)


## The card chosen: on, or before a station challenge the station to face.
static func _after_cards(s: Dictionary) -> void:
	s.draft.opts = []
	s.draft.erase("from")
	s.draft.erase("shine")
	if not station_due(s):
		_now_ready(s)
		return
	s.draft.phase = "stations"
	var hard: Array = HARD4 if s.draft.get("scout") else HARD  # Space Station's: 4 to choose from, once
	s.draft.erase("scout")
	s.draft.opts = _take(Data.t("STATION_BY_NAME").keys(), hard.size())
	s.draft.rivals = {}
	for i in hard.size():
		s.draft.rivals[s.draft.opts[i]] = _display(s, s.draft.opts[i], hard[i], station_most(s))
	s.draft.opts.sort_custom(func(a, b): return s.draft.rivals[a].score < s.draft.rivals[b].score)


## On to the next challenge, unless a capstone's bonus comes first: Fruit
## Cake's badges to choose from (MECHANICS.md "F2").
static func _now_ready(s: Dictionary) -> void:
	s.draft.phase = "ready"
	var gift: Array = s.draft.get("gift", [])
	if not gift.is_empty():
		s.draft.erase("gift")
		s.draft.opts = gift
		s.draft.from = {"kind": "gift"}
		s.draft.phase = "badges"
		return


# ---- rival stations (the user, 2026-12-03: a first test of station leaders)

## What an easy, a medium and a hard station's display scores, of the challenge's figure.
const HARD := [1.4, 1.4, 1.4]  # every one the hard setting (the user, 2026-12-10; was easy 0.7, medium 1.0, hard 1.4)
const HARD4 := [1.4, 1.4, 1.4, 1.4]  # Space Station's 4


## The station faced in that round's challenge: {station, cards, score, round}, or null.
static func rival(s: Dictionary, round: int) -> Variant:
	var r = s.draft.get("rival") if on(s) else null
	return r if r != null and int(r.round) == round else null


## A station's own display (the user, 2026-12-10: much harder): a full
## board of its cards, the best of a few; the board's first one tier 1 card short.
## most: a score it stays under (the opening's), by fewer cards.
static func _display(s: Dictionary, station: String, hard := 1.0, most := INF) -> Dictionary:
	var order := station_order(s, station)
	var mods := Mat.mods({"visits": s.visits, "order": order})
	var all := pool(s, PLAIN, "", true).filter(func(n): return Catalog.mat_card(n).stations.has(station))  # its cards are the reward once beaten
	if hard > 1.0:  # a hard one's from the better two thirds of its cards
		all.sort_custom(func(a, b): return Catalog.mat_card(a).points < Catalog.mat_card(b).points)
		all = all.slice(all.size() / 3)
	var cap: String = Catalog.station(station).capstone[1]
	var with_cap: Array = [Catalog.mat_card(cap)] if int(s.draft.n) >= LATE else []  # played to make the most of it (the user, 2026-12-10)
	var best := {}
	for i in TRIES:
		var cards := with_cap.duplicate()
		for n in Hand._shuffled(all):
			var c: Dictionary = Catalog.mat_card(n)
			if not cards.has(c) and Mat.fits(cards + [c], Mat.stage(s), mods) \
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


const MOST := 0.3  # a station's display scores at most this far from the first breakpoint to the second


static func station_most(s: Dictionary) -> float:
	var t: Array = Data.t("DRAFT_TIERS")[int(s.draft.n) - 1]
	return lerpf(t[0], t[1], MOST)


const TRIES := 4  # full boards tried, the best kept
const OPENING := 30.0  # the opening station's display: at most this, for a deck of 6 cards


## The station to face next, and to visit once it's beaten.
static func choose_station(s: Dictionary, station: String) -> bool:
	if phase(s) != "stations" or not s.draft.opts.has(station):
		return false
	note(s, "station", station, s.draft.opts.map(func(st): return "%s %d" % [st, s.draft.rivals[st].score]))
	s.draft.rival = s.draft.rivals[station].merged({"station": station, "round": int(s.visits)})
	s.draft.rivals = {}
	s.draft.opts = []
	_now_ready(s)
	return true


# ---- paying (the user, 2026-12-04): elements, one per suit icon on the card

## What a card on offer costs: nothing (the user, 2026-12-10: cards are
## free to take, paid when played: play_price()). {need, either} for SuitSpend.
static func price(_s: Dictionary, _name: String) -> Dictionary:
	return {"need": {}, "either": false}


## Playing these cards onto the mat (the user, 2026-12-10): an element of
## each colour icon printed on each tier 2 and 3 card (tier 1: free; icons
## gained or marked don't add to it). {suit: n}.
static func play_price(names: Array) -> Dictionary:
	var need := {}
	for n in names:
		var c = Catalog.mat_card(n)
		if c != null and not Mat.is_tier1(c) and not Mat.is_capstone(c):
			for su in c.pips:
				need[su] = need.get(su, 0) + 1
	return need


## The suits a card's play costs more of than are held (the hand fades
## those icons, the user 2026-12-10).
static func short_suits(s: Dictionary, name) -> Array:
	return lacks(s, play_price(name if name is Array else [name])) if on(s) else []  # a card, or the picks together


## The suits of a price ({suit: n}) that aren't all held.
static func lacks(s: Dictionary, need: Dictionary) -> Array:
	var have := _held(s)
	return need.keys().filter(func(su): return have.get(su, 0) < need[su])


## Why these can't be paid for ("" if they can).
static func cant_play(s: Dictionary, names: Array) -> String:
	if not on(s):
		return ""
	var need := play_price(names)
	var short := lacks(s, need)
	if short.is_empty():
		return ""
	return "Not enough elements: %s %s." % ["that card needs" if names.size() == 1 else "those cards need", " and ".join(short.map(func(su): return "%d %s" % [need[su], su.capitalize()]))]


## Pays for a play.
static func pay_play(s: Dictionary, names: Array) -> void:
	_spend(s, play_price(names))


## Spends a price that's covered: the most-held element of each colour first.
static func _spend(s: Dictionary, need: Dictionary) -> void:
	for su in need:
		for i in need[su]:
			var syms: Array = s.elements.keys().filter(func(sym): return Data.t("ELEMENT_SUIT").get(sym, "") == su and int(s.elements[sym]) > 0)
			syms.sort_custom(func(a, b): return int(s.elements[a]) > int(s.elements[b]))
			s.elements[syms[0]] = int(s.elements[syms[0]]) - 1
			if s.elements[syms[0]] <= 0:
				s.elements.erase(syms[0])


## Building a capstone: its usual suit cost (the user, 2026-12-04).
static func build_price(name: String) -> Dictionary:
	var need := {}
	for su in Data.t("ITEM_SUIT_COST_TABLE").get(name, []):
		need[su] = need.get(su, 0) + 1
	return {"need": need, "either": false}


static func _held(s: Dictionary) -> Dictionary:
	var have := {}
	for sym in s.elements:
		var su: String = Data.t("ELEMENT_SUIT").get(sym, "")
		have[su] = have.get(su, 0) + int(s.elements[sym])
	return have


static func _covers(p: Dictionary, have: Dictionary) -> bool:
	var ok := func(su): return have.get(su, 0) >= p.need[su]
	return p.need.keys().any(ok) if p.either else p.need.keys().all(ok)


static func can_pay(s: Dictionary, p: Dictionary) -> bool:
	return _covers(p, _held(s))


## Pays exactly this price with these elements ({sym: n}); false, nothing spent, if they don't.
static func _pay(s: Dictionary, p: Dictionary, picks: Dictionary) -> bool:
	var paid := {}
	for sym in picks:
		if int(picks[sym]) <= 0 or int(picks[sym]) > Catalog.count(s, sym):
			return false
		var su: String = Data.t("ELEMENT_SUIT").get(sym, "")
		paid[su] = paid.get(su, 0) + int(picks[sym])
	if not _covers(p, paid) or paid.keys().any(func(su): return paid[su] != p.need.get(su, 0)) or (p.either and paid.size() != 1):
		return false
	for sym in picks:
		s.elements[sym] = Catalog.count(s, sym) - int(picks[sym])
		if s.elements[sym] <= 0:
			s.elements.erase(sym)
	return true


## A station's name without its "The" (the user, 2026-12-10): "Ocean".
static func short(station: String) -> String:
	return station.trim_prefix("The ")


## An owned capstone's power for this challenge (the user, 2026-12-10): played
## from off the board onto the mat's capstone side by paying its colours, up
## to MAT_CAPSTONE_SLOTS; they come off when the next challenge starts.
static func can_activate(s: Dictionary, name: String) -> bool:
	var on: Array = Util.get_or(s, "capsOn", [])
	return phase(s) == "check" and Mat.caps_owned(s).has(name) and not on.has(name) \
		and on.size() < int(Data.t("MAT_CAPSTONE_SLOTS")) and can_pay(s, build_price(name))


## picks: the elements it's paid with ({sym: n}); none, the most-held ones.
static func activate(s: Dictionary, name: String, picks := {}) -> bool:
	if not can_activate(s, name) or not picks.is_empty() and not _pay(s, build_price(name), picks):
		return false
	if picks.is_empty():
		_spend(s, build_price(name).need)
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
	return caps(s).has(name) and (phase(s) != "check" or s.mat.is_empty()) and can_pay(s, build_price(name))


## Builds it (the user, 2026-12-04): from then on its power, points and icons count.
static func build(s: Dictionary, name: String, picks: Dictionary) -> bool:
	if not can_build(s, name) or not _pay(s, build_price(name), picks):
		return false
	note(s, "build", name)
	s.draft.caps.erase(name)
	s.items.append(name)
	_built(s, name)
	if phase(s) == "ready":
		_now_ready(s)
	return true


const FREIGHT := 3

## A capstone's one-time bonus when built (the user, 2026-12-04; MECHANICS.md "F2").
static func _built(s: Dictionary, name: String) -> void:
	match name:
		"Coral Reef": s.draft.coral = 1  # 2 cards from the next choice
		"Robot":  # the 2 best cards upgraded
			var best: Array = s.items.filter(func(n): return not Mat.is_capstone(Catalog.mat_card(n)) and Mat.level(s, n) < GOLD)
			best.sort_custom(func(a, b): return Mat.card(s, a).points > Mat.card(s, b).points)
			s.ups = Util.get_or(s, "ups", {})
			for n in best.slice(0, 2):
				s.ups[n] = Mat.level(s, n) + 1
		"Homestead":  # 4 elements: one of each colour
			for su in Data.t("ELEMENT_SUIT_LABEL"):
				var sym: String = Rng.pick(Data.t("SUIT_CORE_ELEMENTS")[su])
				s.elements[sym] = Catalog.count(s, sym) + 1
		"Maglev Train":  # Freight (the user, 2026-12-05): the deck's tier 1 cards +3 points for the run
			s.cardBonus = Util.get_or(s, "cardBonus", {})
			for n in s.items.filter(func(n): return Catalog.mat_card(n) != null and Mat.is_tier1(Catalog.mat_card(n))):
				s.cardBonus[n] = int(s.cardBonus.get(n, 0)) + FREIGHT
		"Ecosystem": s.draft.removes = 2  # up to 2 cards out of the deck (remove_card)
		"Fruit Cake": s.draft.gift = Draft._take(Data.t("BADGES").map(func(b): return b.id).filter(func(b): return not Badges.has(s, b)), 3)
		"Metropolis": s.draft.metro = true  # the next station's whole display to choose from
		"Space Station": s.draft.scout = true  # 4 stations next time


## Ecosystem's (and later Black Hole's): a card out of the deck for good.
static func remove_card(s: Dictionary, name: String) -> bool:
	if int(s.draft.get("removes", 0)) <= 0 or not s.items.has(name) or Mat.is_capstone(Catalog.mat_card(name)) or phase(s) == "check":
		return false
	note(s, "remove", name)
	s.items.erase(name)
	Util.get_or(s, "ups", {}).erase(name)
	s.draft.removes = int(s.draft.removes) - 1
	if s.draft.removes <= 0:
		s.draft.erase("removes")
	return true
