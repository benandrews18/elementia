## Draft & Craft's buying between challenges: what's on offer stays until the player goes on, so
## several packs and badges can be bought. After a station it's the Station Shop (phase "shop"):
## sell cards, craft a new item it has the parts of (phase "craft") or upgrade one it owns the same way (phase "upgrade"), buy items off its parts shelf, its badges, packs, each opened from there; after another challenge only packs (phase "pick").
## s.draft.shop: {station: "" after an ordinary challenge, packs, badges, shelf: item names ("" once bought), fresh: its first tier 2 ones, sold: cards were sold in it, bought: a pack was}
class_name DraftShop

const SHELF := 3  # items of each tier on the parts shelf


## What's on offer after a challenge ("") or at a station, beaten or not; a beaten one's free card comes before it (DraftStations.offer_display_cards).
static func stock(s: Dictionary, station := "") -> void:
	s.draft.shop = {"station": station, "packs": DraftPacks.offered(s), "badges": Badges.offer(s, station) if station != "" else [], "sold": false}
	if station != "":
		s.draft.buyer = station
		s.draft.shop.shelf = _shelf(s, station)
		if Draft.stage(s) == 3 and not s.draft.get("restocked"):
			s.draft.restocked = true
			s.draft.shop.fresh = true


## The parts shelf (the user, 2026-12-28): random tier 1 items of the station, from the late stage
## on tier 2 ones too; owned ones to upgrade, never gold ones.
static func _shelf(s: Dictionary, station: String) -> Array:
	var out := []
	for tier in ["MATERIAL", "COMPONENT"] if Draft.stage(s) == 3 else ["MATERIAL"]:
		out += Draft.pick_some(DraftPacks.pool(s, [tier], station, true).filter(func(n): return Draft.can_take(s, n)), SHELF)
	return out


## Buys an item off the shelf into the deck (one there already: upgraded). mix: as DraftPacks.choose_pack()'s.
static func buy_part(s: Dictionary, name: String, mix := {}) -> bool:
	if Draft.phase(s) != "shop" or name == "" or not s.draft.shop.get("shelf", []).has(name) or not Draft.can_take(s, name):
		return false
	var need := DraftPay.chosen(s, DraftPay.part_price(name), mix)
	if need.is_empty():
		return false
	DraftPay.spend(s, need)
	Draft.note(s, "part", name, s.draft.shop.shelf.filter(func(n): return n != ""), {"lv": Draft.next_level(s, name)} if Draft.next_level(s, name) > 0 else {})
	Draft.add_card(s, name)
	s.draft.shop.shelf = s.draft.shop.shelf.map(func(n): return "" if n == name else n)
	return true


static func on(s: Dictionary) -> bool:
	return Draft.on(s) and s.draft.has("shop")


## To what's on offer: at first, and after each purchase or none. With only packs and none
## of them left to pay for, on at once, but never before the first was bought.
static func back(s: Dictionary) -> void:
	var shop: Dictionary = s.draft.shop
	shop.badges = shop.badges.filter(func(b): return not Badges.has(s, b))  # a Comet can bring one of them
	shop.shelf = shop.get("shelf", []).map(func(n): return n if n != "" and Draft.can_take(s, n) else "")  # gold by now, from a pack
	if Badges.has(s, "star_chart"):  # what's inside, seen before choosing
		for p in shop.packs.filter(func(p): return p.kind != "galactic" and not p.has("cards")):
			p.cards = DraftPacks.draw_cards(s, p, DraftPacks.tier_of(s, p), DraftPacks.choice_size(s))
	s.draft.opts = shop.packs.duplicate()
	s.draft.phase = "pick" if shop.station == "" else "shop"
	if shop.station == "" and (shop.packs.is_empty() or shop.get("bought") and not shop.packs.any(func(p): return DraftPay.can_open(s, p))):
		leave(s)


## Done buying: on to the map.
static func leave(s: Dictionary) -> bool:
	if not Draft.phase(s) in ["pick", "shop"]:
		return false
	var left: Array = s.draft.opts.map(func(p): return p.name) + (s.draft.shop.badges + s.draft.shop.get("shelf", []).filter(func(n): return n != "") if on(s) else [])
	Draft.note(s, "leave", "", left)
	s.draft.erase("shop")
	s.draft.erase("buyer")
	s.draft.opts = []
	Draft.now_ready(s)
	return true


## The shop's badges, to buy one (DraftStations.choose_badge; "": back).
static func open_badges(s: Dictionary) -> bool:
	if Draft.phase(s) != "shop" or s.draft.shop.badges.is_empty():
		return false
	s.draft.opts = s.draft.shop.badges.duplicate()
	s.draft.phase = "badges"
	return true


## What the deck has every part of (2 at least, as for a recipe's points), most points first, never held
## back by tier (the user, 2026-12-28): new items, or the owned ones to upgrade.
static func craftable(s: Dictionary, owned := false) -> Array:
	var out: Array = Data.t("MAT_CARDS").filter(func(c):
		var parts := Mat.direct_items(c)
		return s.items.has(c.name) == owned and parts.size() >= Mat.RECIPE_PARTS and parts.all(func(p): return s.items.has(p)) and Draft.can_take(s, c.name) and Catalog.item_open(s, c.name))
	return Util.stable_sort(out, func(a, b): return b.points - a.points).map(func(c): return c.name)


static func open_craft(s: Dictionary) -> bool:
	return Draft.phase(s) == "shop" and _open(s, "craft")


static func open_upgrade(s: Dictionary) -> bool:
	return Draft.phase(s) == "shop" and _open(s, "upgrade")


static func _open(s: Dictionary, to: String) -> bool:
	if craftable(s, to == "upgrade").is_empty():
		return false
	s.draft.opts = []
	s.draft.phase = to
	return true


## Crafting or upgrading: the list on show ([] in any other phase).
static func made_here(s: Dictionary) -> Array:
	return craftable(s, Draft.phase(s) == "upgrade") if Draft.phase(s) in ["craft", "upgrade"] else []


## The elements on its card pay for it (a tier 1 item, with none: any 1), the parts stay in the deck; back to
## the shop once there's nothing more in that list. mix: as DraftPacks.choose_pack()'s.
static func craft(s: Dictionary, name: String, mix := {}) -> bool:
	if not made_here(s).has(name):
		return false
	var need := DraftPay.chosen(s, DraftPay.part_price(name), mix)
	if need.is_empty():
		return false
	DraftPay.spend(s, need)
	Draft.note(s, "craft", name, [], {"lv": Draft.next_level(s, name)} if Draft.next_level(s, name) > 0 else {})
	Draft.add_card(s, name)
	if made_here(s).is_empty():
		back(s)
	return true


## Cards can be sold: once a shop, and only those over the deck's least.
static func can_sell(s: Dictionary) -> bool:
	return Draft.phase(s) == "shop" and _sale_left(s)


static func _sale_left(s: Dictionary) -> bool:
	return not s.draft.shop.sold and DraftPay.most_sold(s) > 0


## From one of the tabs (sell, craft, upgrade) to another.
static func can_turn(s: Dictionary, to: String) -> bool:
	if not Draft.phase(s) in ["sell", "craft", "upgrade"] or to == Draft.phase(s):
		return false
	return _sale_left(s) if to == "sell" else not craftable(s, to == "upgrade").is_empty()


static func turn(s: Dictionary, to: String) -> bool:
	if not can_turn(s, to):
		return false
	s.draft.phase = to
	return true


## The deck, to sell from (DraftPay.sell; no cards: back).
static func open_sale(s: Dictionary) -> bool:
	if not can_sell(s):
		return false
	s.draft.opts = []
	s.draft.phase = "sell"
	return true
