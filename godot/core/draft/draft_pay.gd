## Draft & Craft's elements: what a challenge gathers, what a pack, a badge or a
## capstone's power costs and who pays it, and selling cards to a beaten station.
class_name DraftPay

## A find that's gold already gives elements instead (DraftPath.take_prize()): 2, then 3 from challenge 6 on.
static func gather_count(s: Dictionary) -> int:
	return 2 if int(s.draft.n) - 1 < 6 else 3


## Their suits: its colour, or its station's colours in turn.
static func gather_suits(s: Dictionary, from: Dictionary) -> Array:
	var suits: Array = [from.name] if from.get("kind") == "suit" else Data.t("DRAFT_PACK_SUITS").get(from.get("name", ""), Data.t("ELEMENT_SUIT_LABEL").keys())
	var out := []
	for i in gather_count(s):
		out.append(suits[i % suits.size()])
	return out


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
## from: {n, opts: 3 stations, or the one just beaten with acts: its activities
## still to tap, n each}, or {}. Comes before any other choice.
static func gathering(s: Dictionary) -> Dictionary:
	return s.draft.get("gather", {}) if Draft.on(s) else {}


## Each activity on offer, [station, [name, icon], act (-1: the station's turn's own)].
static func offer(s: Dictionary) -> Array:
	var g := gathering(s)
	if g.has("acts"):
		return g.acts.map(func(i): return [g.opts[0], Data.t("DRAFT_ACTIONS")[g.opts[0]][int(i)], int(i)])
	return g.get("opts", []).map(func(st): return [st, action(s, st), -1])


## Gathers them from this station (a beaten one's: this activity of it, the first left if -1). Returns them, [{face, sym}] for RollPopup.
static func gather(s: Dictionary, station: String, act := -1) -> Array:
	var g := gathering(s)
	if not g.get("opts", []).has(station):
		return []
	if g.has("acts"):
		g.acts = g.acts.map(func(i): return int(i))  # a save's are floats
		act = int(g.acts[0]) if act == -1 and not g.acts.is_empty() else act
		if not g.acts.has(act):
			return []
		g.acts.erase(act)
		if g.acts.is_empty():
			s.draft.erase("gather")
	else:
		s.draft.erase("gather")
	var suits: Array = Data.t("ELEMENT_SUIT_LABEL").keys() if g.get("gift") else range(int(g.n)).map(func(_i): return Rng.pick(station_suits(station)))  # the opening's: 1 of each
	var got := suits.map(func(su): return Draft.give_element(s, su))
	Draft.note(s, "gather", station, g.opts, {"pay": ",".join(got.map(func(x): return x.sym))})
	return got


# ---- selling to a beaten station (the user, 2026-12-12)

const LEAST := 6  # cards a deck keeps
const SELL_ROOM := 4  # a station takes a display this big: 4 tier 1 cards or 2 others (the user, 2026-12-18)


## The display room a card sold takes: tier 1 one square, the rest two.
static func sell_room(name: String) -> int:
	return 1 if Mat.is_tier1(Catalog.mat_card(name)) else 2


## These fit the station's display.
static func sale_fits(names: Array) -> bool:
	return names.reduce(func(a, n): return a + sell_room(n), 0) <= SELL_ROOM


## Never a capstone; a Mirror as the card it copies.
static func sellable(s: Dictionary, name: String) -> bool:
	return DraftPacks.PLAIN.has(Data.t("ITEM_TIER").get(Util.get_or(s, "mirrors", {}).get(name, name)))


## How many cards can be sold: never a capstone, LEAST stay.
static func most_sold(s: Dictionary) -> int:
	return maxi(0, s.items.filter(func(n): return sellable(s, n)).size() - LEAST)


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


## Sells these, none too: then back to the shop, where cards sell once. Returns the elements, [{face, sym}] for RollPopup.
static func sell(s: Dictionary, names: Array) -> Array:
	if Draft.phase(s) != "sell" or names.size() > most_sold(s) \
			or names.any(func(n): return not s.items.has(n) or not sellable(s, n) or names.count(n) > 1) or not sale_fits(names):
		return []
	var got := []
	for n in names:
		var of := _sale_suits(s, n)
		for i in _pay_count(s, n):
			got.append(Draft.give_element(s, Rng.pick(of)))
		Draft.drop_card(s, n)
	if not names.is_empty():
		Draft.note(s, "sell", ",".join(names), [], {"pay": ",".join(got.map(func(g): return g.sym))})
		s.draft.shop.sold = true
	DraftShop.back(s)
	return got


# ---- paying: packs, badges and a capstone's button have set prices; cards are free

const ANY := "any"  # a price's "suit" that every element pays


## Suits as a price, {suit: n}.
static func counted(suits: Array) -> Dictionary:
	var need := {}
	for su in suits:
		need[su] = need.get(su, 0) + 1
	return need


## A badge's own 2 elements, {suit: n}; anything else on offer (a card): nothing.
static func price(name: String) -> Dictionary:
	return counted(Data.t("BADGE_BY_ID").get(name, {}).get("cost", []))


## A pack's set price, {suit: n}, by its tier. I: 1 element, any. II: 1 of its colour (a station's: its main
## one). III: 2 of its colour (a station's: 1 of each of its two). Tier IV and galactic: 1 of each.
static func pack_price(s: Dictionary, pack: Dictionary) -> Dictionary:
	if not pack.kind in ["suit", "station"]:
		return counted(Data.t("ELEMENT_SUIT_LABEL").keys())
	match DraftPacks.tier_of(s, pack):
		1: return {ANY: 1}
		2: return {pack.name if pack.kind == "suit" else station_suits(pack.name)[0]: 1}
	return {pack.name: 2} if pack.kind == "suit" else counted(Data.t("DRAFT_PACK_SUITS")[pack.name])


## An item's, on the parts shelf or crafted: tier 1 any 1 element, the others the suits printed on them.
static func part_price(name: String) -> Dictionary:
	var card: Dictionary = Catalog.mat_card(name)
	return {ANY: 1} if Mat.is_tier1(card) else counted(card.pips)


## What pays a price: itself, or the mix chosen for one of any colour ({suit: n}, "?" too); {}: it can't be paid so.
static func chosen(s: Dictionary, need: Dictionary, mix: Dictionary) -> Dictionary:
	var pay := need
	if need.has(ANY) and not mix.is_empty():
		if mix.values().reduce(func(a, n): return a + n, 0) != need[ANY]:
			return {}
		pay = mix
	return pay if lacks(s, pay).is_empty() else {}


static func can_open(s: Dictionary, pack: Dictionary) -> bool:
	return lacks(s, pack_price(s, pack)).is_empty()


## The suits a badge on offer costs more of than are held (its price fades there); a card's: none.
static func short_suits(s: Dictionary, name: String) -> Array:
	return lacks(s, price(name))


## Who pays a price ({suit: n}): your own elements first, then a "?" for each
## one missing (the user, 2026-12-12). {use: {suit: n}, unknown: n, short: the
## suits missing some if there aren't enough "?"}. The strip lights it, spend() spends it.
## ANY is paid last, with the colour most is left of once the capstone's button is set aside.
## Classic holds elements, not colours: those of a colour together, "?" pays for none.
static func payment(s: Dictionary, need: Dictionary) -> Dictionary:
	var use := {}
	var gap := {}
	for su in need.keys().filter(func(k): return k != ANY):
		var n := mini(held(s, su), int(need[su]))
		if n > 0:
			use[su] = n
		if n < int(need[su]):
			gap[su] = int(need[su]) - n
	for i in int(need.get(ANY, 0)):
		var spare := func(su: String) -> int: return held(s, su) - int(use.get(su, 0))
		var some: Array = Data.t("ELEMENT_SUIT_LABEL").keys().filter(func(su): return spare.call(su) > 0)
		if some.is_empty():
			gap[ANY] = gap.get(ANY, 0) + 1
			continue
		var button := cap_price(DraftCaps.cap(s)) if Draft.on(s) else {}
		var most: String = some.reduce(func(a, b): return b if spare.call(b) - int(button.get(b, 0)) > spare.call(a) - int(button.get(a, 0)) else a)
		use[most] = use.get(most, 0) + 1
	var unknown: int = gap.values().reduce(func(a, x): return a + x, 0)
	var enough := unknown <= (int(Util.get_or(s, "emptyElements", 0)) if Draft.on(s) else 0)
	return {"use": use, "unknown": unknown, "short": [] if enough else gap.keys()}


## How many elements of this colour are held.
static func held(s: Dictionary, suit: String) -> int:
	if Draft.on(s):
		return int(Catalog.count(s, suit))
	return Data.t("SUIT_CORE_ELEMENTS")[suit].reduce(func(a, sym): return a + int(Catalog.count(s, sym)), 0)


## Classic: elements that pay this price of colours, those most held first ([] if it can't be paid).
static func suggest(s: Dictionary, need: Dictionary) -> Array:
	if need.has(ANY) or not lacks(s, need).is_empty():
		return []
	var out := []
	for su in need:
		for i in int(need[su]):
			var spare := func(sym: String) -> int: return int(Catalog.count(s, sym)) - out.count(sym)
			out.append(Data.t("SUIT_CORE_ELEMENTS")[su].reduce(func(a, b): return b if spare.call(b) > spare.call(a) else a))
	return out


## The suits of a price that can't be paid, "?" counted.
static func lacks(s: Dictionary, need: Dictionary) -> Array:
	return payment(s, need).short


## Spends a price that's covered.
static func spend(s: Dictionary, need: Dictionary) -> void:
	var p := payment(s, need)
	for su in p.use:
		s.elements[su] = Catalog.count(s, su) - p.use[su]
		if s.elements[su] <= 0:
			s.elements.erase(su)
	if p.unknown > 0:
		s.emptyElements = int(s.emptyElements) - p.unknown


## What a capstone costs to activate, {suit: n}: its usual suit cost (the user, 2026-12-04); Space Station any 3.
static func cap_price(name: String) -> Dictionary:
	if name == "Space Station":
		return {ANY: DraftCaps.CORE}
	var need := {}
	for su in Data.t("ITEM_SUIT_COST_TABLE").get(name, []):
		need[su] = need.get(su, 0) + 1
	return need


## That price as discs to show: ANY for one of any colour; once paid, the Core's own.
static func cap_suits(s: Dictionary, name: String) -> Array:
	if not cap_price(name).has(ANY):
		return Data.t("ITEM_SUIT_COST_TABLE").get(name, [])
	var paid: Array = DraftCaps.core_suits(s)
	return [ANY, ANY, ANY] if paid.is_empty() else paid


## An owned capstone's power for this challenge (the user, 2026-12-10): played
## from off the board onto the mat's capstone side by paying its colours, up
## to MAT_CAPSTONE_SLOTS; they come off when the next challenge starts.
static func can_activate(s: Dictionary, name: String) -> bool:
	var on: Array = Util.get_or(s, "capsOn", [])
	var playing: bool = Draft.phase(s) == "check" if Draft.on(s) else DraftCaps.cap(s) == name and s.get("hand") is Dictionary
	return playing and Mat.caps_owned(s).has(name) and not on.has(name) \
		and on.size() < int(Data.t("MAT_CAPSTONE_SLOTS")) and lacks(s, cap_price(name)).is_empty() and DraftCaps.can_press(s, name)


## Paid: its points and icons count this challenge, and its button's action (DraftCaps.press).
## mix: the elements chosen for a price of any (Space Station's Core), {suit: n}; Classic: the
## elements paid, {element: n}, for any capstone (none given: suggest()).
static func activate(s: Dictionary, name: String, mix := {}) -> bool:
	if not can_activate(s, name):
		return false
	if not Draft.on(s):
		return _activate_classic(s, name, mix)
	var need := cap_price(name)
	if need.has(ANY):
		if mix.values().reduce(func(a, n): return a + n, 0) != need[ANY] or not lacks(s, mix).is_empty():
			return false
		need = mix
		s.draft.core = mix.duplicate()
	var paid := payment(s, need)
	spend(s, need)
	if Badges.has(s, "recharge"):  # of those paid, a "?" too
		var back: Array = []
		for su in paid.use:
			for i in int(paid.use[su]):
				back.append(su)
		for i in int(paid.unknown):
			back.append("?")
		for su in Draft.pick_some(back, Badges.count(s, "recharge")):
			if su == "?":
				s.emptyElements = int(s.emptyElements) + 1
			else:
				Draft.give_element(s, su)
	Draft.note(s, "activate", name, [], {"mix": mix} if not mix.is_empty() else {})
	s.capsOn = Util.get_or(s, "capsOn", []) + [name]
	DraftCaps.press(s, name)
	return true


static func _activate_classic(s: Dictionary, name: String, mix: Dictionary) -> bool:
	var need := cap_price(name)
	var paid := mix if not mix.is_empty() else counted(suggest(s, need))
	var suits := {}
	for sym in paid:
		if int(paid[sym]) > int(Catalog.count(s, sym)) or not Data.t("ELEMENT_SUIT").has(sym):
			return false
		var su: String = Data.t("ELEMENT_SUIT")[sym]
		suits[su] = suits.get(su, 0) + int(paid[sym])
	if need.has(ANY):
		if suits.values().reduce(func(a, n): return a + n, 0) != int(need[ANY]):
			return false
		DraftCaps.box(s).core = suits
	elif suits != need:
		return false
	for sym in paid:
		s.elements[sym] = Catalog.count(s, sym) - paid[sym]
		if s.elements[sym] <= 0:
			s.elements.erase(sym)
	s.capsOn = [name]
	DraftCaps.press(s, name)
	return true


## The capstone on the mat's Activate button (the user, 2026-12-11): the first
## owned that's not active yet; with no more to activate, the first active; "" with none.
static func button_cap(s: Dictionary) -> String:
	if not Draft.on(s):
		return DraftCaps.cap(s)
	var active := Mat.caps_on(s)
	var left := Mat.caps_owned(s).filter(func(n): return not active.has(n))
	if not left.is_empty() and active.size() < int(Data.t("MAT_CAPSTONE_SLOTS")):
		return left[0]
	return "" if active.is_empty() else active[0]
