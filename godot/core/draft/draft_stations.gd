## Draft & Craft's stations: the 3 offered at a stop of the board, the challenge
## and the display (StationDisplay) of the one faced, and its badges and cards
## once it's beaten.
## s.draft: {opts, rivals: {station: display}, rival: the one faced, buyer: the one just faced, while its shop is open}
class_name DraftStations

const OFFERED := 3  # stations to choose from, all as hard as each other: from all their cards, small ones too, they fill the mat and come nearest the goal (2026-12-14; was the better two thirds)
const MOST := 0.5  # a station's display scores at most this far from the 2nd breakpoint to the 3rd (the user, 2026-12-18: 2 to 2.5; was up to the 2nd)
const OPENING := 50.0  # the opening station's display: at most this (the user, 2026-12-16; was 120, 30 before)


## The challenge at the station coming: one, whichever station is picked (the user, 2026-12-20; was one for each).
static func order(s: Dictionary) -> Dictionary:
	return DraftChallenges.station(s, 0 if int(s.draft.n) == 1 else int(s.draft.stop) + 1)


## The colour most of the deck's cards have, the one with more points on a tie.
static func main_suit(s: Dictionary) -> String:
	var n := {}
	for c in s.items.map(func(i): return Mat.card(s, i)).filter(func(c): return c != null and not Mat.is_capstone(c)):
		for su in Data.t("ELEMENT_SUIT_LABEL").keys().filter(func(x): return c.pips.has(x)):
			n[su] = n.get(su, 0.0) + 1 + c.points / 10000.0
	return "metal" if n.is_empty() else n.keys().reduce(func(a, b): return b if n[b] > n[a] else a)


## The station rule in force ("" if none).
static func rule(s: Dictionary) -> String:
	var o = Orders.current(s)
	return o.id if Orders.is_rule(o) else ""


## A display's score, with the station's request on it, by Draft & Craft's rules with the station's own
## capstone's passive on (the user, 2026-12-18; was Classic's, none): no badges, no upgrades. Its own rule
## never holds it back: under Flood or Cave-In it would be a quarter of the score to beat meant.
static func rival_score(s: Dictionary, cards: Array, order, st := "") -> Dictionary:
	var cap: String = Catalog.station(st).capstone[1] if Data.t("STATION_BY_NAME").has(st) else ""
	var t := {"mode": "draft", "visits": s.visits, "items": [], "order": null if Orders.is_rule(order) else order,
		"draft": {"cap": cap, "n": Util.get_or(s.get("draft", {}), "n", 1), "badges": []}}
	if DraftMerge.on(s):  # as the player's: nothing for an item that isn't there
		t.draft.merges = []
	return Mat.score(cards, t, {})


## Collapse's or Carbon Copy's pick (s.draft.twin): a held badge that counts once more; "": none.
## Collapse's: the others go. Then back to the shop (s.draft.then "display", an older save's: its free card first).
static func _twin(s: Dictionary, id: String) -> bool:
	if Draft.phase(s) != "badges" or id != "" and (not s.draft.opts.has(id) or not Badges.doubles(id)):
		return false
	var twin: String = s.draft.twin
	Draft.note(s, twin, id, s.draft.opts)
	if id != "" and twin == "collapse":
		s.draft.badges = [id]
		s.draft.twice = Util.get_or(s.draft, "twice", []).filter(func(b): return b == id) + [id]
	elif id != "":
		s.draft.carbon = id
	var then: String = s.draft.get("then", "")
	for k in ["twin", "then", "freeBadge"]:
		s.draft.erase(k)
	if then == "display":
		offer_display_cards(s)
	else:
		DraftPacks.after_cards(s)
	return true


## The badge bought for its DraftPay.price() (the user, 2026-12-14), in `out`'s place with Badges.MOST held; "": none.
## A Comet's (s.draft.freeBadge) is free. Then back to the shop.
static func choose_badge(s: Dictionary, id: String, out := "") -> bool:
	if s.draft.has("twin"):
		return _twin(s, id)
	var free: bool = s.draft.get("freeBadge", false)
	if Draft.phase(s) != "badges" or id != "" and (not s.draft.opts.has(id) or not free and not DraftPay.short_suits(s, id).is_empty()
			or Badges.full(s) and not Badges.has(s, out)):
		return false
	Draft.note(s, "badge", id, s.draft.opts, {"out": out} if id != "" and out != "" else {})
	if id != "":
		if not free:
			DraftPay.spend(s, DraftPay.price(id))
		Badges.add(s, id, out)
	if id == "carbon_copy" and Badges.held(s).any(Badges.doubles):  # which badge it copies, next (_twin)
		s.draft.opts = Badges.held(s).filter(func(b): return b != id)
		s.draft.twin = "carbon"
		s.draft.freeBadge = true
		return true
	s.draft.erase("freeBadge")
	DraftPacks.after_cards(s)
	return true


## Free, before its shop: 1 of 3 of the cards the beaten station played (the user, 2026-12-13; from 2026-12-10
## its pack's); never its capstone (one a run, the user 2026-12-14).
static func offer_display_cards(s: Dictionary) -> void:
	var foe: Dictionary = s.draft.rival
	var offer := beaten_cards(s)
	var pack := {"kind": "station", "name": foe.station}  # cards of it if too few are left to take
	var most := DraftPacks.choice_size(s)
	s.draft.opts = Draft.pick_some(offer, most)
	if s.draft.opts.size() < most:
		s.draft.opts += DraftPacks.draw_cards(s, pack, Draft.stage(s), most + s.draft.opts.size()).filter(func(c): return not s.draft.opts.has(c)).slice(0, most - s.draft.opts.size())
	s.draft.from = pack.merged({"won": true})  # a reroll: others it played
	s.draft.shine = DraftPacks.roll_shine(s, s.draft.opts)
	s.draft.phase = "cards"
	if s.draft.opts.is_empty():
		DraftPacks.after_cards(s)


## The cards a beaten station's display played that can be taken at this stage; never a
## capstone (the user, 2026-12-18: capstones are never a card choice).
static func beaten_cards(s: Dictionary) -> Array:
	var at := Draft.stage(s)
	return s.draft.rival.cards.filter(func(c): return (_can_win(s, c, at)
		and (at != 2 or Data.t("ITEM_TIER")[c] != "CREATION" or Rng.next() < DraftPacks.ODDS[1][2])))


static func _can_win(s: Dictionary, c: String, at: int) -> bool:
	return Data.t("ITEM_TIER")[c] != "CAPSTONE" and Draft.can_take(s, c) and (at == 1 or not Mat.is_tier1(Catalog.mat_card(c))) and DraftPacks.open_at(c, at)


## What beating a station on offer could give (the window before it's chosen):
## {badges, cards}: its display's cards first, then, when those can fall short of
## a full choice, its others (offer_display_cards() fills up with them); most
## points first. No cards in a race: they'd be the ghost's display, the same at
## every station.
static func gives(s: Dictionary, station: String) -> Dictionary:
	var at := Draft.stage_at(int(s.draft.n))  # Draft.stage() once this challenge is played
	var cards: Array = s.draft.rivals.get(station, {}).get("cards", []).filter(func(c): return _can_win(s, c, at))
	var more := []
	if s.draft.rivals.has(station) and cards.filter(func(c): return at != 2 or Data.t("ITEM_TIER")[c] != "CREATION").size() < DraftPacks.choice_size(s):  # stage 2's tier 3 cards come only by chance
		more = DraftPacks.pack_pool(s, {"kind": "station", "name": station}, at, true).filter(func(c): return Draft.can_take(s, c) and not cards.has(c))
	for of in [cards, more]:
		of.sort_custom(func(a, b): return Catalog.mat_card(a).points > Catalog.mat_card(b).points)
	return {"badges": Badges.can_give(s, station), "cards": cards + more}


## The next stop reached: 1 of 3 stations to face, one challenge for them all (s.draft.order).
static func offer_stations(s: Dictionary, ahead := {}) -> void:
	s.draft.phase = "stations"
	s.draft.order = order(s)  # the deck as it is now: a card came since
	s.draft.rivals = {}
	if DraftRace.on(s):  # the ghost's display is faced at any of them
		s.draft.opts = _three(s)
		return
	if ahead.is_empty():
		ahead = displays(s)
	for st in ahead:
		s.draft.rivals[st] = ahead[st].best()
	s.draft.opts = ahead.keys()
	s.draft.opts.sort_custom(func(a, b): return s.draft.rivals[a].score < s.draft.rivals[b].score)


## Any 3 stations, never the one closed.
static func _three(s: Dictionary) -> Array:
	var o := order(s)
	return Draft.pick_some(Data.t("STATION_BY_NAME").keys().filter(func(st): return o.id != "closedStation" or st != o.p), OFFERED)


## The next stations offered and their displays, {station: StationDisplay}: worked
## out on the spot by Draft.advance(), or ahead of it by the screen, a step() at a time.
static func displays(s: Dictionary) -> Dictionary:
	var out := {}
	for st in _three(s):
		out[st] = StationDisplay.new(s, st, station_most(s))
	return out


## The station faced in that round's challenge: {station, cards, score, round}, or null.
static func rival(s: Dictionary, round: int) -> Variant:
	var r = s.draft.get("rival") if Draft.on(s) else null
	return r if r != null and int(r.round) == round else null


## The score a station's display stays under: halfway from the challenge's 2nd mark to its 3rd.
static func station_most(s: Dictionary) -> float:
	var t := Draft.breakpoints(int(s.draft.n))
	return lerpf(t[1], t[2], MOST)


## The score a station's display reaches if it can: the challenge's 2nd mark (the user, 2026-12-18: 2 to 2.5).
static func station_least(s: Dictionary) -> float:
	return Draft.breakpoints(int(s.draft.n))[1]


## The station to face next; then its challenge.
static func choose_station(s: Dictionary, station: String) -> bool:
	if Draft.phase(s) != "stations" or not s.draft.opts.has(station):
		return false
	Draft.note(s, "station", station, s.draft.opts.map(func(st): return "%s %d" % [st, s.draft.rivals[st].score] if s.draft.rivals.has(st) else st))
	face(s, station, s.draft.rivals.get(station, {}))
	s.draft.rivals = {}
	s.draft.erase("order")
	s.draft.phase = "ready"
	return true


## The display to beat in the challenge coming: the station's, or in a race the ghost's at the same station of the board.
static func face(s: Dictionary, station: String, display: Dictionary) -> void:
	s.draft.rival = display.merged({"station": station, "round": int(s.visits), "order": order(s)}, true)
	if DraftRace.on(s):
		s.draft.rival.merge(DraftRace.foe(s))
