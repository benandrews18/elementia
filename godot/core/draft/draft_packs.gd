## Draft & Craft's card packs: which 2 are offered after a challenge and what's
## in them, how strong their cards are at each stage of the run, the two that
## open it, and taking, passing or rerolling a card.
## s.draft: {opts: the packs or cards on offer, from: the pack they came from,
## shine: {card: levels up it comes with}, tier}
class_name DraftPacks

const PACK := 3  # cards in a pack
const OFFER := [2, 2, 3]  # packs on offer in the run's early, middle and late stage (Draft.stage)
const START := 4  # packs a run opens with: 12 cards, more than a hand (the user, 2026-12-18; was 2)
const ITEM_MOST := 12  # points: the most an item pack's tier 2 cards have (every station has an item then)


## The deck's first START packs, each with its cards: tier I, of two of the
## station's colours, the station itself and a tier 1 item found there that
## other cards need (that pack holds the item and cards made with it). Among
## them always one whole collection of the station's (DRAFT_START_SETS; the user, 2026-12-21).
static func start_packs(s: Dictionary, station: String) -> Array:
	var kinds: Array = Data.t("DRAFT_PACK_SUITS")[station].map(func(su): return {"kind": "suit", "name": su})
	kinds.append({"kind": "station", "name": station})
	var common := pool(s, ["MATERIAL"], station).filter(func(n): return pack_pool(s, {"kind": "item", "name": n}, 1).size() >= PACK)
	if not common.is_empty():
		kinds.append({"kind": "item", "name": Rng.pick(common)})
	var of: String = Rng.pick(Data.t("DRAFT_START_SETS")[station])
	var whole: Array = Mat.collections(true).filter(func(c): return c.id == of)[0].items
	var out := []
	var own: Array = s.items
	s.items = own.duplicate()
	var order: Array = Hand._shuffled(kinds) + Hand._shuffled(kinds)  # a kind can come twice: none of the same cards
	if Data.t("DRAFT_START_CARDS").has(station):  # its given card's pack always among them (a kind could otherwise be left out)
		order.push_front({"kind": "station", "name": station})
	for k in order:
		var p: Dictionary = k.duplicate()
		if out.size() == START or pack_pool(s, p, 1).size() < PACK or p.kind == "item" and s.items.has(p.name):
			continue
		p.cards = [p.name] if p.kind == "item" else []
		var given: String = Data.t("DRAFT_START_CARDS").get(p.name, "") if p.kind == "station" else ""
		if given != "" and not s.items.has(given):  # The City's: a Building for Metropolis' Rent from the start (the user, 2026-12-20)
			p.cards = [given]
		s.items.append_array(p.cards)
		var fits := pack_pool(s, p, 1)
		for n in whole:
			if p.cards.size() < PACK and fits.has(n) and not s.items.has(n):
				p.cards.append(n)
				s.items.append(n)
		var more: Array = draw_cards(s, p, 1, PACK - p.cards.size(), false) if p.cards.size() < PACK else []
		s.items.append_array(more)  # the second has none of the first's
		p.cards.append_array(more)
		out.append(p)
	s.items = own
	return out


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


const PLAIN := ["MATERIAL", "COMPONENT", "CREATION"]


## Chances of a tier 1, 2 and 3 card, by the pack's tier: the run's stage
## (the user, 2026-12-14; by the breakpoint reached before).
const ODDS := [[0.6, 0.4, 0.0], [0.3, 0.6, 0.1], [0.0, 0.0, 1.0], [0.0, 0.0, 1.0]]  # tier III: tier 3 only (the user, 2026-12-24)
const FIRST_MOST := 10  # points: the most a tier I pack's tier 2 cards have
const MIDDLE_MOST := 21  # points: the most a tier II pack's tier 3 cards have


## Can this pack have the card? The choice after a challenge (the user, 2026-12-03) is 1 of 2 packs,
## then 1 of the 3 cards in it. A pack is {kind, name}: every card in it shows its icon,
## a station's or an element suit's; a suit's also has the tier 1 cards (they
## show no suit) of the stations with that colour (the user, 2026-12-04).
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


## Can a card come at this stage? Early: tier 1, and tier 2 of few points; middle:
## all tier 2, and tier 3 of fewer points; late: all.
static func open_at(name: String, at: int) -> bool:
	var pts: float = Catalog.mat_card(name).points
	match Data.t("ITEM_TIER")[name]:
		"COMPONENT": return at > 1 or pts <= FIRST_MOST
		"CREATION": return at > 2 or at == 2 and pts <= MIDDLE_MOST
	return true


## What a pack of this tier (1-4) can hold. Tier III: every tier 3 card of its suit or station
## (20-29 points; Cruise Ship's only in Top Cards). Tier 4 (no pack's own): all of them.
static func pack_pool(s: Dictionary, pack: Dictionary, tier: int, owned := false) -> Array:
	if pack.kind == "top":
		return top_cards().filter(func(n): return owned or not s.items.has(n))
	if pack.kind == "galactic":
		return []
	if tier == 3:
		return _tier3_pool(s, pack).filter(func(n): return owned or not s.items.has(n))
	return pool(s, PLAIN, "", owned).filter(func(n): return shows(n, pack) \
		and (open_at(n, tier) or pack.kind == "item" and Data.t("ITEM_TIER")[n] == "COMPONENT" and Catalog.mat_card(n).points <= ITEM_MOST))


## A station short of tier 3 cards (Old Growth Forest has 1, Greenhouse 2): its tier 2 cards of
## the most points fill the pack up (the user, 2026-12-24), all of those that tie.
static func _tier3_pool(s: Dictionary, pack: Dictionary) -> Array:
	var out := pool(s, ["CREATION"], "", true).filter(func(n): return shows(n, pack) and not Data.t("DRAFT_RARE").has(n))
	var short := PACK - out.size()
	if pack.kind == "station" and short > 0:
		var more: Array = pool(s, ["COMPONENT"], "", true).filter(func(n): return shows(n, pack))
		var pts: Array = more.map(func(n): return Catalog.mat_card(n).points)
		pts.sort()
		if pts.size() >= short:
			out.append_array(more.filter(func(n): return Catalog.mat_card(n).points >= pts[-short]))
	return out


## The packs to choose from (OFFER; fewer, or none, once nearly every card is owned).
static func packs(s: Dictionary, tier: int, least := 3) -> Array:
	var left := {"station": Data.t("STATION_BY_NAME").keys(), "suit": Data.t("ELEMENT_SUIT_LABEL").keys()}
	for kind in left:
		left[kind] = Hand._shuffled(left[kind])
	var home: String = Catalog.entry(DraftCaps.cap(s)).station if DraftCaps.cap(s) != "" else ""
	if home != "":  # the capstone's station 3 times as likely (the user, 2026-12-14): drawn from the back, the first of its 3 places counts
		var lean: Array = Hand._shuffled(left.station + [home, home])
		left.station = []
		for st in lean:
			if not left.station.has(st):
				left.station.push_front(st)
	var draw := func(kind: String) -> Dictionary:  # the next with enough cards to hold (checking them all was felt on a phone)
		while not left[kind].is_empty():
			var p := {"kind": kind, "name": left[kind].pop_back()}
			if pack_pool(s, p, tier, tier == 3).filter(func(n): return Draft.can_take(s, n)).size() >= least:  # tier III: few cards, so those to upgrade count too
				return p
		return {}
	var out := []
	for i in OFFER[clampi(tier, 1, 3) - 1]:
		for kind in Hand._shuffled(left.keys()):
			var p: Dictionary = draw.call(kind)
			if not p.is_empty():
				out.append(p)
				break
	return out


## A pack's tier, 1 to 3: the run's stage, or its own (_payable's).
static func tier_of(s: Dictionary, pack: Dictionary) -> int:
	return int(pack.get("tier", Draft.stage(s)))


## None of the packs on offer can be paid for: a random tier I pack, 1 element of any colour, takes the
## last plain one's place (never Tier IV's or a galactic one's), so no offer is out of reach.
static func _payable(s: Dictionary, out: Array) -> void:
	if out.is_empty() or out.any(func(p): return DraftPay.can_open(s, p)):
		return
	var names: Array = out.map(func(p): return p.name)
	var small := packs(s, 1).filter(func(p): return not names.has(p.name))
	for i in range(out.size() - 1, -1, -1):
		if out[i].kind in ["suit", "station"]:
			out[i] = (out[i] if small.is_empty() else small[0]).merged({"tier": 1})  # all those drawn on offer already: this one, a tier I
			return
	if not small.is_empty():
		out.append(small[0].merged({"tier": 1}))


## One of the packs bought (DraftPay.pack_price) and opened: its 3 cards are the choice now, 1 of them free.
## mix: the elements chosen for a price of any colour, {suit: n} ("?" too); none given: DraftPay.payment()'s.
static func choose_pack(s: Dictionary, name: String, mix := {}) -> bool:
	if not Draft.phase(s) in ["pick", "shop"] or not s.draft.opts.any(func(p): return p.name == name):
		return false
	var pack: Dictionary = s.draft.opts.filter(func(p): return p.name == name)[0]
	if not DraftPay.can_open(s, pack):
		return false
	var need := DraftPay.pack_price(s, pack)
	if need.has(DraftPay.ANY) and not mix.is_empty():
		if mix.values().reduce(func(a, n): return a + n, 0) != need[DraftPay.ANY] or not DraftPay.lacks(s, mix).is_empty():
			return false
		need = mix
	Draft.note(s, "pack", name, s.draft.opts.map(func(p): return p.name))
	DraftPay.spend(s, need)
	if DraftShop.on(s):
		s.draft.shop.packs = s.draft.opts.filter(func(p): return p.name != name)
		s.draft.shop.bought = true
	if pack.kind == "galactic":  # 3 effects to choose from (choose_galactic; the user, 2026-12-16)
		s.draft.opts = Draft.pick_some(Data.t("GALACTIC").map(func(g): return g.id).filter(func(id): return DraftGalactic.usable(s, id)), 3)
		s.draft.from = pack
		s.draft.phase = "galactic"
		return true
	s.draft.opts = pack.cards if pack.get("cards", []).any(func(c): return Draft.can_take(s, c)) else draw_cards(s, pack, tier_of(s, pack), choice_size(s))  # Star Chart: drawn when offered; not if all of them are gold by now
	pack.erase("cards")
	s.draft.from = pack
	s.draft.shine = roll_shine(s, s.draft.opts)
	s.draft.phase = "cards"
	return true


## Cards to choose from: 3, or 4 with Seed Tray.
static func choice_size(s: Dictionary) -> int:
	return PACK + (1 if Badges.has(s, "seed_tray") else 0)


## Silver and gold cards in packs (the user, 2026-12-04; gold rare): from 3%
## silver and 0.5% gold at the first challenge to 10% and 2% at the last.
const SILVER := [0.03, 0.10]  # was 8% to 20% (the user, 2026-12-10: new cards more often)
const GOLDEN := [0.005, 0.02]
const OWNED_ODDS := 0.35  # a card the deck has stays in a pack's pool this often (the user, 2026-12-10)


## The upgrades these cards come with, {name: 1 silver, 2 gold}; Robot's more often (DraftCaps.shine_odds).
static func roll_shine(s: Dictionary, names: Array) -> Dictionary:
	var k := clampf((int(s.draft.n) - 2) / float(Draft.LAST - 1), 0, 1)  # n is the next challenge's: the one just played's odds
	var odds := DraftCaps.shine_odds(s, [lerpf(SILVER[0], SILVER[1], k), lerpf(GOLDEN[0], GOLDEN[1], k)])
	var out := {}
	for n in names:
		var r := Rng.next()
		if r < odds[1]:
			out[n] = Draft.GOLD
		elif r < odds[1] + odds[0]:
			out[n] = 1
	return out


## owned: cards the deck has can come too (taken again, they're upgraded), but never only gold ones.
## A card with its own lower chance (DRAFT_RARE: Cruise Ship, the user 2026-12-20) can be
## offered this time; any other card always.
static func rare_ok(n: String) -> bool:
	return not Data.t("DRAFT_RARE").has(n) or Rng.next() < float(Data.t("DRAFT_RARE")[n])


static func draw_cards(s: Dictionary, pack: Dictionary, tier: int, n: int, owned := true) -> Array:
	var all := pack_pool(s, pack, tier, owned).filter(rare_ok)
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
	if not out.any(func(c): return Draft.can_take(s, c)):
		var new := pack_pool(s, pack, tier)
		if new.is_empty():  # its tier all owned: a better one
			new = pack_pool(s, pack, 4)
		if not new.is_empty():
			out[-1] = Rng.pick(new)
	return out


## Opens one of the first packs: its cards go into the deck.
static func open_start_pack(s: Dictionary, i := 0) -> Array:
	if Draft.phase(s) != "packs":
		return []
	if s.draft.opts.is_empty():  # a run saved before they had names
		s.draft.opts = start_packs(s, Rng.pick(Data.t("STATION_BY_NAME").keys()))
	var got: Array = s.draft.opts.pop_at(i).cards
	s.items.append_array(got)
	if DraftCaps.is_cap(s, "Robot"):  # its starting cards too; anyone else's are plain
		s.ups = Util.get_or(s, "ups", {}).merged(roll_shine(s, got), true)
	if s.draft.opts.is_empty():  # then the opening's elements (Draft.welcome()), the deck, and its challenge, the first (the user, 2026-12-11/18)
		var cap: Array = s.items.filter(func(n): return Data.t("ITEM_TIER")[n] == "CAPSTONE")
		if not cap.is_empty():
			var st: String = Catalog.entry(cap[0]).station
			s.draft.welcome = st
			DraftStations.face(s, st, {} if DraftRace.on(s) else StationDisplay.new(s, st, DraftStations.OPENING).best())
		Draft.now_ready(s)
	return got


## Takes a card on offer: free, its pack was paid for, a beaten station's is the prize.
static func choose_card(s: Dictionary, name: String) -> bool:
	if Draft.phase(s) != "cards" or not s.draft.opts.has(name) or not Draft.can_take(s, name):
		return false
	Draft.note(s, "card", name, s.draft.opts, {"lv": Draft.next_level(s, name)} if Draft.next_level(s, name) > 0 else {})
	Draft.add_card(s, name)
	after_cards(s)
	return true


## No card or effect taken: nothing for it (the user, 2026-12-14).
static func skip(s: Dictionary) -> void:
	if not Draft.phase(s) in ["galactic", "cards"]:
		return
	Draft.note(s, "skip", "", s.draft.opts)
	s.draft.erase("cosmic")
	after_cards(s)


## What drawing the cards on offer anew takes (the user, 2026-12-14): one "?" element, {unknown: 1};
## {} without one, or done already this choice.
static func reroll_price(s: Dictionary) -> Dictionary:
	if Draft.phase(s) != "cards" or s.draft.get("rerolled") or int(Util.get_or(s, "emptyElements", 0)) < 1:
		return {}
	return {"unknown": 1}  # always one ? element (the user, 2026-12-18)


## Other cards in their place; a capstone on offer stays.
static func reroll(s: Dictionary) -> bool:
	if reroll_price(s).is_empty():
		return false
	s.emptyElements = int(s.emptyElements) - 1
	Draft.note(s, "reroll", "", s.draft.opts)
	var was: Array = s.draft.opts
	var kept := was.filter(func(c): return Data.t("ITEM_TIER")[c] == "CAPSTONE")
	var of: Array = DraftStations.beaten_cards(s).filter(func(c): return Data.t("ITEM_TIER")[c] != "CAPSTONE") if s.draft.from.get("won") else []
	of = Hand._shuffled(of) + draw_cards(s, s.draft.from, tier_of(s, s.draft.from), 2 * was.size())
	var new := []
	for c in of.filter(func(c): return not was.has(c)) + was:  # too few others: some of them again
		if not kept.has(c) and not new.has(c) and new.size() < was.size() - kept.size():
			new.append(c)
	s.draft.opts = kept + new
	s.draft.shine = roll_shine(s, new)
	s.draft.rerolled = true
	return true


# ---- Top Cards ("Tier IV") and galactic packs (MECHANICS.md "F2")

const TOP := {"kind": "top", "name": "Tier IV"}
const TOP_ODDS := [[Draft.LATE, 0.45], [10, 1.0]]  # [from the challenge just played, the chance], once a run


const TOP_LEAST := 25  # points: 25-29, and Cruise Ship (the user, 2026-12-24)

## The tier 3 cards with the most points.
static func top_cards() -> Array:
	return Data.t("ITEM_TIER").keys().filter(func(n): return Data.t("ITEM_TIER")[n] == "CREATION" and Catalog.mat_card(n) != null and Catalog.mat_card(n).points >= TOP_LEAST)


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
	var gal := false
	var stop := int(s.draft.get("stop", 0))
	var had: Array = Util.get_or(s.draft, "galWins", [])
	var mapped: Dictionary = s.merged({"draft": s.draft.merged({"unmapped": false}, true)}, true)
	var last := DraftPath.station_coming(s) or DraftPath.finish_due(mapped)  # the stretch's last challenge
	for w in DraftGalactic.WINDOWS.size():
		var win: Array = DraftGalactic.WINDOWS[w]
		if stop >= win[0] and stop <= win[1] and not had.has(w):  # its last chance: surely; before it: about even over the stretch
			gal = last or Rng.next() < 1.0 / (2 * (win[1] - stop + 1))
			if gal:
				s.draft.galWins = had + [w]
	if gal:
		if out.is_empty() or out.size() == 1 and out[0].kind == "top":  # never in Tier IV's place
			out.append(DraftGalactic.GALACTIC.duplicate())
		else:
			out[0] = DraftGalactic.GALACTIC.duplicate()


## The packs to buy from after this challenge.
static func offered(s: Dictionary) -> Array:
	var out := packs(s, Draft.stage(s))
	_special_packs(s, out)
	_payable(s, out)
	return out


## After a challenge: its packs on offer.
static func offer_packs(s: Dictionary) -> void:
	DraftShop.stock(s)
	DraftShop.back(s)


## The card chosen, or none: back to what else is on offer (DraftShop), or on.
static func after_cards(s: Dictionary) -> void:
	s.draft.opts = []
	s.draft.erase("from")
	s.draft.erase("shine")
	s.draft.erase("rerolled")
	if DraftShop.on(s):
		DraftShop.back(s)
	else:
		Draft.now_ready(s)
