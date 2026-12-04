## Draft & Craft (MECHANICS.md "F", the user 2026-12-03): 12 challenges, no
## map. The run's own part is s.draft:
##   {phase, n, opts, shop, tier, rivals, rival}
## phase: "start" (choose a starting station), "packs" (2 to open), "ready" (the next challenge waits), "check"
## (it's being played), "pick" (choose 1 of 3 packs), "cards" (1 of its 3
## cards), "stations" (choose 1 of 3), "shop" (visiting one). n: the challenge faced, 1 to 12
## (every 3rd a station's display to beat), then the Grand Exhibition.
## s.ups: the cards upgraded by taking them again (Mat.level).
## s.visits holds round_of(n), past any classic round, so the challenge and
## breakpoint code (Orders) works on it unchanged.
class_name Draft

const BASE := 300
const LAST := 12
const FINAL := 13  # the Grand Exhibition (the user, 2026-12-04)
const PACK := 3  # cards in a pack
const LEAST := 2 * PACK  # cards a deck keeps: none sold below it
const GOLD := 2  # the last upgrade (Mat.level)


static func on(s: Dictionary) -> bool:
	return s.get("mode") == "draft" and s.get("draft") is Dictionary


static func phase(s: Dictionary) -> String:
	return s.draft.phase if on(s) else ""


static func round_of(n: int) -> int:
	return BASE + n * int(Data.t("MAT_CHECK_EVERY"))


## The challenge a round stands for (0: a round of another mode).
static func number(round: int) -> int:
	return 0 if round <= BASE else mini(FINAL, (round - BASE) / int(Data.t("MAT_CHECK_EVERY")))


## A station's display is what it takes to beat (the user, 2026-12-04).
static func station(n: int) -> bool:
	return n % 3 == 0 and n <= LAST


## Its rule: "" (none), "request", "restriction" (the last two stations') or "grand".
static func kind(n: int) -> String:
	if n == FINAL:
		return "grand"
	return "request" if n % 3 == 2 else "restriction" if station(n) and n >= 9 else ""


## Challenges beaten so far (History: "3 / 12").
static func beaten(s: Dictionary) -> int:
	return LAST if s.draft.get("won") else int(s.draft.n) - 1


static func tiers(round: int) -> Dictionary:
	var r: Array = Data.t("DRAFT_TIERS")[number(round) - 1]
	if number(round) == FINAL:  # the medals
		return {"one": r[0], "two": r[1], "three": r[2], "four": r[2]}
	if station(number(round)):  # one breakpoint, the top one: the station's score
		var ri = rival(Game.state, round)
		var goal: float = ri.score if ri != null else r[0]
		return {"one": goal, "two": goal, "three": goal, "four": goal}
	return {"one": r[0], "two": r[1], "three": r[2], "four": r[3]}


static func start(s: Dictionary) -> void:
	s.draft = {"phase": "start", "n": 1, "opts": Data.t("STATION_BY_NAME").keys(), "shop": {}}
	_round(s)


## The starting station chosen (the user, 2026-12-04): its two packs to open.
static func begin(s: Dictionary, station: String) -> bool:
	if phase(s) != "start" or not s.draft.opts.has(station):
		return false
	s.draft.opts = _start_packs(s, station)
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
	s.demoStage = mini(3, (int(s.draft.n) - 1) / 3)  # the mat grows with each group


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


## What a pack of this tier (1-4) can hold.
static func pack_pool(s: Dictionary, pack: Dictionary, tier: int, owned := false) -> Array:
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
	s.draft.opts = _draw(s, s.draft.opts.filter(func(p): return p.name == name)[0], int(s.draft.tier), 3)
	s.draft.phase = "cards"
	return true


## owned: cards the deck has can come too (taken again, they're upgraded), but never only gold ones.
static func _draw(s: Dictionary, pack: Dictionary, tier: int, n: int, owned := true) -> Array:
	var left := pack_pool(s, pack, tier, owned)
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
	if s.draft.opts.is_empty():
		s.draft.phase = "ready"
	s.items.append_array(got)
	return got


## A card not in the deck, or one there still to upgrade (the user, 2026-12-04).
static func can_take(s: Dictionary, name: String) -> bool:
	return not s.items.has(name) or Data.t("ITEM_TIER")[name] != "CAPSTONE" and Mat.level(s, name) < GOLD


## The level it has once taken.
static func next_level(s: Dictionary, name: String) -> int:
	return mini(GOLD, Mat.level(s, name) + 1) if s.items.has(name) else 0


static func _add(s: Dictionary, name: String) -> void:
	if not s.items.has(name):
		s.items.append(name)
		return
	s.ups = Util.get_or(s, "ups", {})
	s.ups[name] = next_level(s, name)


static func choose_card(s: Dictionary, name: String) -> bool:
	if phase(s) != "cards" or not s.draft.opts.has(name) or not can_take(s, name):
		return false
	_add(s, name)
	_after_cards(s)
	return true


# ---- after a challenge

## The challenge scored `tier` (0-4): the run ends, or its elements come and
## the next phase starts. Returns the elements, [{face, sym}] for RollPopup.
static func finish(s: Dictionary, tier: int) -> Array:
	var n := int(s.draft.n)
	s.draft.opts = []
	if tier == 0 or n == FINAL:
		s.ended = true
		s.draft.won = n == FINAL
		return []
	var foe = rival(s, round_of(n))
	if foe != null:  # a station beaten gives nothing but its shop (the user, 2026-12-04)
		s.draft.n = n + 1
		_round(s)
		_open_shop(s, foe.station, foe.cards)
		return []
	var got := []
	for i in mini(tier, 3):  # only what the breakpoint earned (the user, 2026-12-03)
		var sym: String = Rng.pick(Data.t("CORE_ELEMENT_SYMS"))
		s.elements[sym] = Catalog.count(s, sym) + 1
		got.append({"face": 1 + int(floor(Rng.next() * 6)), "sym": sym})
	if tier >= 4:
		s.emptyElements = int(Util.get_or(s, "emptyElements", 0)) + 1
	s.draft.n = n + 1
	_round(s)
	s.draft.tier = tier
	_offer_packs(s)
	return got


static func _offer_packs(s: Dictionary) -> void:
	s.draft.opts = packs(s, int(s.draft.tier))
	s.draft.phase = "pick"
	if s.draft.opts.is_empty():
		_after_cards(s)


## The card chosen: on, or before a station challenge the station to face.
static func _after_cards(s: Dictionary) -> void:
	s.draft.opts = []
	s.draft.phase = "ready"
	if s.draft.shop.has("station"):  # one of its packs': back to it
		s.draft.phase = "shop"
	elif station(int(s.draft.n)):
		s.draft.phase = "stations"
		s.draft.opts = _take(Data.t("STATION_BY_NAME").keys(), 3)
		s.draft.rivals = {}
		for i in 3:
			s.draft.rivals[s.draft.opts[i]] = _display(s, s.draft.opts[i], HARD[i])
		s.draft.opts.sort_custom(func(a, b): return s.draft.rivals[a].score < s.draft.rivals[b].score)


# ---- rival stations (the user, 2026-12-03: a first test of station leaders)

## What an easy, a medium and a hard station's display scores, of the challenge's figure.
const HARD := [0.7, 1.0, 1.4]
const LEVELS := ["Easy", "Medium", "Hard"]


## How hard that station is, of the ones to choose from: 0 to 2.
static func hardness(s: Dictionary, station: String) -> int:
	var all: Dictionary = s.draft.rivals
	return all.values().filter(func(r): return r.score < all[station].score).size()


## The station faced in that round's challenge: {station, cards, score, round}, or null.
static func rival(s: Dictionary, round: int) -> Variant:
	var r = s.draft.get("rival") if on(s) else null
	return r if r != null and int(r.round) == round else null


## A station's own display: its cards, scored as the player's are; of some
## random ones, the nearest to what this challenge asks.
static func _display(s: Dictionary, station: String, hard := 1.0) -> Dictionary:
	var want: float = Data.t("DRAFT_TIERS")[int(s.draft.n) - 1][0] * hard
	var all := pool(s, PLAIN, "", true).filter(func(n): return Catalog.mat_card(n).stations.has(station))  # its shop sells them once beaten
	if hard != 1.0:  # a hard one's from the better two thirds of its cards, an easy one's from the other end
		all.sort_custom(func(a, b): return Catalog.mat_card(a).points < Catalog.mat_card(b).points)
		all = all.slice(all.size() / 3) if hard > 1.0 else all.slice(0, all.size() * 5 / 6)
	var best := {}
	var size := 3 + int(s.draft.n) / 3  # cards: one fewer after a score too high, one more after one too low
	for i in 20:
		if not best.is_empty() and absf(best.score - want) < want * 0.2:  # near enough (every try is felt on a phone)
			break
		var cards := []
		for n in _take(all, size):
			var c: Dictionary = Catalog.mat_card(n)
			if not cards.has(c) and Mat.fits(cards + [c], Mat.stage(s)):
				cards.append(c)
		if cards.size() < 3:  # too big to fit: more to pick from
			size = mini(size + 1, 13)
			continue
		var sc: float = Mat.score(cards, {"visits": s.visits}, {}).total
		size = clampi(size + (1 if sc < want else -1), 3, 13)
		if best.is_empty() or absf(sc - want) < absf(best.score - want):
			best = {"cards": cards.map(func(c): return c.name), "score": floorf(sc)}  # as the points pill shows it
	return best


## The station to face next, and to visit once it's beaten.
static func choose_station(s: Dictionary, station: String) -> bool:
	if phase(s) != "stations" or not s.draft.opts.has(station):
		return false
	if not station(int(s.draft.n)):  # a run saved when stations came after the challenge
		_open_shop(s, station)
		return true
	s.draft.rival = s.draft.rivals[station].merged({"station": station, "round": int(s.visits)})
	s.draft.rivals = {}
	s.draft.opts = []
	s.draft.phase = "ready"
	return true


# ---- a station visit

## The two packs' tiers at each of the 4 visits (the user, 2026-12-04): one's,
## then the other's: usually, or else, and that one's chance.
const PACK_TIERS := [[1, 1, 2, 0.2], [2, 1, 3, 0.35], [2, 2, 3, 0.65], [3, 2, 3, 0.65]]


## It sells the display's cards (the user, 2026-12-04), and more of its own
## up to 3 tier 1 and 3 tier 2 or 3; always its capstone.
static func _open_shop(s: Dictionary, station: String, display := []) -> void:
	var cap: String = Catalog.station(station).capstone[1]
	var odds: Array = PACK_TIERS[clampi((int(s.draft.n) - 1) / 3, 1, 4) - 1]
	var suits := Hand._shuffled(Data.t("DRAFT_PACK_SUITS")[station])
	s.draft.shop = {"station": station, "sold": [], "packs": {suits[0]: odds[0], suits[1]: odds[2] if Rng.next() < odds[3] else odds[1]},
		"cards": _stock(s, station, display, ["MATERIAL"]) + _stock(s, station, display, ["COMPONENT", "CREATION"]) + ([] if s.items.has(cap) else [cap])}
	s.draft.opts = []
	s.draft.phase = "shop"


static func _stock(s: Dictionary, station: String, display: Array, tiers_in: Array) -> Array:
	var out := display.filter(func(n): return tiers_in.has(Data.t("ITEM_TIER")[n]) and can_take(s, n))
	return out + _take(pool(s, tiers_in, station).filter(func(n): return not out.has(n)), maxi(0, 3 - out.size()))


## For sale in the shop you're in, and not bought yet.
static func stocked(s: Dictionary, name: String) -> bool:
	return phase(s) == "shop" and s.draft.shop.cards.has(name) and not Util.get_or(s.draft.shop, "sold", []).has(name) and can_take(s, name)


## Owned, with no upgrade of it for sale here (any mode).
static func got(s: Dictionary, name: String) -> bool:
	return s.items.has(name) and not stocked(s, name)


## The visit's roll, before it can be left (the user, 2026-12-04): 3 of the
## station's elements, [{face, sym}] for RollPopup ([]: rolled already).
static func roll(s: Dictionary) -> Array:
	if phase(s) != "shop" or s.draft.shop.get("rolled"):
		return []
	s.draft.shop.rolled = true
	var dice := Catalog.sorted_dice(Catalog.station(s.draft.shop.station))
	var out := []
	for i in 3:
		var face := int(floor(Rng.next() * 6))
		s.elements[dice[face]] = Catalog.count(s, dice[face]) + 1
		out.append({"face": face + 1, "sym": dice[face]})
	return out


static func leave(s: Dictionary) -> void:
	if phase(s) == "shop" and s.draft.shop.get("rolled"):
		s.draft.shop = {}
		s.draft.phase = "ready"


## What something costs here: {need: {suit: n}, either}. either: any one of
## the suits pays it (tier 1 cards, in the station's 2 colours).
## name a suit: its pack, one for each of those colours (the user, 2026-12-04).
static func price(s: Dictionary, name: String) -> Dictionary:
	if is_pack(name):
		return {"need": {name: 3}, "either": false}
	if Data.t("ITEM_TIER").get(name) == "MATERIAL":
		var need := {}
		for su in Data.t("DRAFT_PACK_SUITS")[s.draft.shop.station]:
			need[su] = 1
		return {"need": need, "either": true}
	var usual := {}
	for su in Data.t("ITEM_SUIT_COST_TABLE").get(name, []):
		usual[su] = usual.get(su, 0) + 1
	return {"need": usual, "either": false}


static func is_pack(name: String) -> bool:
	return Data.t("ELEMENT_SUIT_LABEL").has(name)


static func pack_tier(s: Dictionary, su: String) -> int:
	var p = s.draft.shop.get("packs")
	return int(p[su]) if p is Dictionary else 2  # a run saved before they had tiers


## A pack of that colour still for sale, with a card in it to add.
static func pack_left(s: Dictionary, su: String) -> bool:
	return Data.t("DRAFT_PACK_SUITS")[s.draft.shop.station].has(su) and not Util.get_or(s.draft.shop, "sold", []).has(su) \
		and not pack_pool(s, {"kind": "suit", "name": su}, 4).is_empty()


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
	var here: bool = phase(s) == "shop" and pack_left(s, name) if is_pack(name) else stocked(s, name)
	return here and missing(s, name).is_empty() and _covers(price(s, name), have)


## Buys a card (or a pack: its suit) with these elements, {sym: n}, exactly its
## price. Returns the cards got ([]: nothing changed); a pack's are the choice
## now, 1 of 3 (the user, 2026-12-04).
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
	s.draft.shop.sold = Util.get_or(s.draft.shop, "sold", []) + [name]
	if is_pack(name):
		s.draft.opts = _draw(s, {"kind": "suit", "name": name}, pack_tier(s, name), PACK)
		s.draft.phase = "cards"
		return s.draft.opts
	_add(s, name)
	return [name]


# ---- selling (the user, 2026-12-04): only at a station's shop

static func can_sell(s: Dictionary, name: String) -> bool:
	return phase(s) == "shop" and s.items.has(name) and PLAIN.has(Data.t("ITEM_TIER")[name]) \
		and s.items.filter(func(n): return PLAIN.has(Data.t("ITEM_TIER")[n])).size() > LEAST


## Sells a card: a tier 1 one for nothing, a tier 2 one for a random element, a
## tier 3 one for a random element of the colour picked, one of its own.
## Returns [the element] or [], null when it can't be.
static func sell(s: Dictionary, name: String, suit := "") -> Variant:
	if not can_sell(s, name):
		return null
	var tier: String = Data.t("ITEM_TIER")[name]
	if tier == "CREATION" and not Catalog.mat_card(name).pips.has(suit):
		return null
	s.items.erase(name)
	Util.get_or(s, "ups", {}).erase(name)
	if tier == "MATERIAL":
		return []
	var sym: String = Rng.pick(Data.t("SUIT_CORE_ELEMENTS")[suit] if tier == "CREATION" else Data.t("CORE_ELEMENT_SYMS"))
	s.elements[sym] = Catalog.count(s, sym) + 1
	return [sym]
