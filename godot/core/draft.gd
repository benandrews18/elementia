## Draft & Craft (MECHANICS.md "F", the user 2026-12-03): 12 challenges, no
## map. The run's own part is s.draft:
##   {phase, n, packs, opts, shop}
## phase: "packs" (2 to open), "ready" (the next challenge waits), "check"
## (it's being played), "cards" (choose 1 of 3), "stations" (choose 1 of 3),
## "shop" (visiting one). n: the challenge faced, 1 to 12.
## s.visits holds round_of(n), past any classic round, so the challenge and
## breakpoint code (Orders) works on it unchanged.
class_name Draft

const BASE := 300
const LAST := 12
const PACK := 5  # cards in a starting pack
const SHOP_PACK := 3  # in a station's
const BASE_DICE := 3  # elements after every challenge, before the breakpoint's


static func on(s: Dictionary) -> bool:
	return s.get("mode") == "draft" and s.get("draft") is Dictionary


static func phase(s: Dictionary) -> String:
	return s.draft.phase if on(s) else ""


static func round_of(n: int) -> int:
	return BASE + n * int(Data.t("MAT_CHECK_EVERY"))


## The challenge a round stands for (0: a round of another mode).
static func number(round: int) -> int:
	return 0 if round <= BASE else mini(LAST, (round - BASE) / int(Data.t("MAT_CHECK_EVERY")))


## Its rule: "" (the first of a group), "request" or "restriction".
static func kind(n: int) -> String:
	return ["", "request", "restriction"][(n - 1) % 3]


## Challenges beaten so far (History: "3 / 12").
static func beaten(s: Dictionary) -> int:
	return LAST if s.draft.get("won") else int(s.draft.n) - 1


static func tiers(round: int) -> Dictionary:
	var r: Array = Data.t("DRAFT_TIERS")[number(round) - 1]
	return {"one": r[0], "two": r[1], "three": r[2], "four": r[3]}


static func start(s: Dictionary) -> void:
	s.draft = {"phase": "packs", "n": 1, "packs": 2, "opts": [], "shop": {}}
	_round(s)


static func _round(s: Dictionary) -> void:
	s.visits = round_of(int(s.draft.n))
	s.demoStage = (int(s.draft.n) - 1) / 3  # the mat grows with each group


# ---- cards

## Cards the deck doesn't have yet (a capstone's own items only with it), of
## these tiers, at this station ("": any).
static func pool(s: Dictionary, tiers_in: Array, station := "") -> Array:
	var out := []
	for e in Data.t("ENTRIES"):
		if tiers_in.has(e.tier) and (station == "" or e.station == station) and not out.has(e.name) \
				and not s.items.has(e.name) and Catalog.mat_card(e.name) != null and Catalog.item_open(s, e.name):
			out.append(e.name)
	return out


static func _take(from: Array, n: int) -> Array:
	return Hand._shuffled(from).slice(0, n)


const PLAIN := ["MATERIAL", "COMPONENT", "CREATION"]


## The choice of 3: one tier 2 or 3 at least; tier 3 a little rarer.
static func offer(s: Dictionary) -> Array:
	var out := []
	for i in 3:
		var high: Array = ["CREATION"] if Rng.next() < 0.4 else ["COMPONENT"]
		var want: Array = high if i == 0 else ["CREATION"] if Rng.next() < 0.25 else ["MATERIAL", "COMPONENT"]
		for tiers_in in [want, PLAIN]:  # that tier all owned: any card
			var left := pool(s, tiers_in).filter(func(n): return not out.has(n))
			if not left.is_empty():
				out.append(Rng.pick(left))
				break
	return Hand._shuffled(out)


## Opens a pack: its cards go into the deck.
static func open_pack(s: Dictionary, n: int) -> Array:
	var got := _take(pool(s, PLAIN), n)
	s.items.append_array(got)
	return got


static func open_start_pack(s: Dictionary) -> Array:
	if phase(s) != "packs":
		return []
	s.draft.packs = int(s.draft.packs) - 1
	if s.draft.packs <= 0:
		s.draft.phase = "ready"
	return open_pack(s, PACK)


static func choose_card(s: Dictionary, name: String) -> bool:
	if phase(s) != "cards" or not s.draft.opts.has(name):
		return false
	s.items.append(name)
	s.draft.opts = []
	s.draft.phase = "ready"
	return true


# ---- after a challenge

## The challenge scored `tier` (0-4): the run ends, or its elements come and
## the next phase starts. Returns the elements, [{face, sym}] for RollPopup.
static func finish(s: Dictionary, tier: int) -> Array:
	var n := int(s.draft.n)
	s.draft.opts = []
	if tier == 0 or n >= LAST:
		s.ended = true
		s.draft.won = tier > 0
		return []
	var got := []
	for i in BASE_DICE + mini(tier, 3):
		var sym: String = Rng.pick(Data.t("CORE_ELEMENT_SYMS"))
		s.elements[sym] = Catalog.count(s, sym) + 1
		got.append({"face": 1 + int(floor(Rng.next() * 6)), "sym": sym})
	if tier >= 4:
		s.emptyElements = int(Util.get_or(s, "emptyElements", 0)) + 1
	match kind(n):
		"request":
			s.draft.opts = offer(s)
			s.draft.phase = "cards"
		"restriction":
			s.draft.opts = _take(Data.t("STATION_BY_NAME").keys(), 3)
			s.draft.phase = "stations"
		_:
			s.draft.phase = "ready"
	if s.draft.phase == "cards" and s.draft.opts.is_empty():  # every card owned
		s.draft.phase = "ready"
	s.draft.n = n + 1
	_round(s)
	return got


# ---- a station visit

static func visit(s: Dictionary, station: String) -> bool:
	if phase(s) != "stations" or not s.draft.opts.has(station):
		return false
	var cap: String = Catalog.station(station).capstone[1]
	s.draft.shop = {"station": station, "packs": 2,
		"cards": _take(pool(s, ["MATERIAL"], station), 3) + _take(pool(s, ["COMPONENT", "CREATION"], station), 3) + ([] if s.items.has(cap) else [cap])}
	s.draft.opts = []
	s.draft.phase = "shop"
	return true


static func leave(s: Dictionary) -> void:
	if phase(s) == "shop":
		s.draft.shop = {}
		s.draft.phase = "ready"


## What something costs here: {need: {suit: n}, either}. either: any one of
## the suits pays it (tier 1 cards and packs, in the station's 2 colours).
## name "": a pack.
static func price(s: Dictionary, name: String) -> Dictionary:
	if name == "" or Data.t("ITEM_TIER").get(name) == "MATERIAL":
		var need := {}
		for su in Data.t("DRAFT_PACK_SUITS")[s.draft.shop.station]:
			need[su] = 3 if name == "" else 1
		return {"need": need, "either": true}
	var usual := {}
	for su in Data.t("ITEM_SUIT_COST_TABLE").get(name, []):
		usual[su] = usual.get(su, 0) + 1
	return {"need": usual, "either": false}


## A capstone's parts the deck still misses ([] for anything else).
static func missing(s: Dictionary, name: String) -> Array:
	if Data.t("ITEM_TIER").get(name) != "CAPSTONE":
		return []
	return Catalog.needs_of(Catalog.entry(name).reqs).items.map(func(i): return i.name).filter(func(n): return not s.items.has(n))


static func _covers(p: Dictionary, have: Dictionary) -> bool:
	var ok := func(su): return have.get(su, 0) >= p.need[su]
	return p.need.keys().any(ok) if p.either else p.need.keys().all(ok)


## Could it be bought now?
static func can_buy(s: Dictionary, name: String) -> bool:
	var have := {}
	for sym in s.elements:
		var su: String = Data.t("ELEMENT_SUIT").get(sym, "")
		have[su] = have.get(su, 0) + int(s.elements[sym])
	var stocked: bool = phase(s) == "shop" and (int(s.draft.shop.packs) > 0 if name == "" else s.draft.shop.cards.has(name) and not s.items.has(name))
	return stocked and missing(s, name).is_empty() and _covers(price(s, name), have)


## Buys a card (or a pack: "") with these elements, {sym: n}, exactly its
## price. Returns the cards got ([]: nothing changed).
static func buy(s: Dictionary, name: String, picks: Dictionary) -> Array:
	if not can_buy(s, name):
		return []
	var paid := {}
	for sym in picks:
		if int(picks[sym]) <= 0 or int(picks[sym]) > Catalog.count(s, sym):
			return []
		var su: String = Data.t("ELEMENT_SUIT").get(sym, "")
		paid[su] = paid.get(su, 0) + int(picks[sym])
	var p := price(s, name)
	if not _covers(p, paid) or paid.keys().any(func(su): return paid[su] != p.need.get(su, 0)) or (p.either and paid.size() != 1):
		return []
	for sym in picks:
		s.elements[sym] = Catalog.count(s, sym) - int(picks[sym])
		if s.elements[sym] <= 0:
			s.elements.erase(sym)
	if name == "":
		s.draft.shop.packs = int(s.draft.shop.packs) - 1
		return open_pack(s, SHOP_PACK)
	s.items.append(name)
	return [name]
