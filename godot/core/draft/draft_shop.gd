## Draft & Craft's buying between challenges: what's on offer stays until the player goes on, so
## several packs and badges can be bought. After a station it's the Station Shop (phase "shop"):
## sell cards, its badges, packs, each opened from there; after another challenge only packs (phase "pick").
## s.draft.shop: {station: "" after an ordinary challenge, packs, badges, sold: cards were sold in it, bought: a pack was}
class_name DraftShop


## What's on offer after a challenge ("") or at a station, beaten or not; a beaten one's free card comes before it (DraftStations.offer_display_cards).
static func stock(s: Dictionary, station := "") -> void:
	s.draft.shop = {"station": station, "packs": DraftPacks.offered(s), "badges": Badges.offer(s, station) if station != "" else [], "sold": false}
	if station != "":
		s.draft.buyer = station


static func on(s: Dictionary) -> bool:
	return Draft.on(s) and s.draft.has("shop")


## To what's on offer: at first, and after each purchase or none. With only packs and none
## of them left to pay for, on at once, but never before the first was bought.
static func back(s: Dictionary) -> void:
	var shop: Dictionary = s.draft.shop
	shop.badges = shop.badges.filter(func(b): return not Badges.has(s, b))  # a Comet can bring one of them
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
	var left: Array = s.draft.opts.map(func(p): return p.name) + (s.draft.shop.badges if on(s) else [])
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


## Cards can be sold: once a shop, and only those over the deck's least.
static func can_sell(s: Dictionary) -> bool:
	return Draft.phase(s) == "shop" and not s.draft.shop.sold and DraftPay.most_sold(s) > 0


## The deck, to sell from (DraftPay.sell; no cards: back).
static func open_sale(s: Dictionary) -> bool:
	if not can_sell(s):
		return false
	s.draft.opts = []
	s.draft.phase = "sell"
	return true
