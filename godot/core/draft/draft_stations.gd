## Draft & Craft's stations: the 3 offered at a stop of the board, the challenge
## and the display (StationDisplay) of the one faced, and its badges and cards
## once it's beaten.
## s.draft: {opts, rivals: {station: display}, rival: the one faced, buyer: the one just beaten}
class_name DraftStations

const OFFERED := 3  # stations to choose from, all as hard as each other: from all their cards, small ones too, they fill the mat and come nearest the goal (2026-12-14; was the better two thirds)
const BITING := 5  # the stations offered are of these many whose rules would have cost the last mat the most
const MOST := 1.0  # a station's display scores at most this far from the first breakpoint to the second: up to it (the user, 2026-12-13; was 0.3)
const OPENING := 120.0  # the opening station's display: at most this, half way to the 2nd breakpoint: a deck is 6 cards then, and losing ends the run (was 30)


## A station's challenge (the user, 2026-12-04): a request that suits its
## cards in the first half, its rule in the second (STATION_CHALLENGES). The display
## faces it too.
static func station_order(s: Dictionary, station: String) -> Dictionary:
	var ch: Dictionary = Data.t("STATION_CHALLENGES")[station]
	if Draft.stage_at(int(s.draft.n)) > 1:  # its rule from the middle stage on (the user, 2026-12-14)
		var o := {"id": ch.rule, "p": station, "round": int(s.visits)}
		if ch.rule == "eclipse":
			o.of = main_suit(s)
		return o
	return {"id": ch.request[0], "p": ch.request[1], "round": int(s.visits)}


## The colour most of the deck's cards have, the one with more points on a tie.
static func main_suit(s: Dictionary) -> String:
	var n := {}
	for c in s.items.map(func(i): return Mat.card(s, i)).filter(func(c): return c != null and not Mat.is_capstone(c)):
		for su in Data.t("ELEMENT_SUIT_LABEL").keys().filter(func(x): return c.pips.has(x)):
			n[su] = n.get(su, 0.0) + 1 + c.points / 10000.0
	return "metal" if n.is_empty() else n.keys().reduce(func(a, b): return b if n[b] > n[a] else a)


## How much of the last mat's score this station's rule would have taken, 0 to 1 (offer_stations()).
static func bite(s: Dictionary, station: String) -> float:
	var o := station_order(s, station)
	if o.id in ["dayOld", "shortCircuit"]:  # it can't be read off a mat
		return 1.0
	var t := s.merged({"order": o}, true)
	var cards: Array = Mat.on_mat(s)
	var was: float = Mat.score(cards, s.merged({"order": null}, true), {}).total
	cards.sort_custom(func(a, b): return a.points > b.points)
	while not cards.is_empty() and not Mat.fits(cards, Mat.stage(s), Mat.mods(t)):  # Cave-In: the least off
		cards.pop_back()
	return 1 - Mat.score(cards, t, {}).total / was if was > 0 else 0.0


## The station rule in force ("" if none).
static func rule(s: Dictionary) -> String:
	var o = Orders.current(s)
	return o.id if Orders.is_rule(o) else ""


## A display's score, with the station's request on it. Its own rule never holds it back: under Flood
## or Cave-In it would be a quarter of the score to beat meant.
static func rival_score(s: Dictionary, cards: Array, order) -> Dictionary:
	return Mat.score(cards, {"visits": s.visits, "order": null if Orders.is_rule(order) else order}, {})


## The badge bought for its DraftPay.price() (the user, 2026-12-14), in `out`'s place with Badges.MOST held; "": none.
## A Comet's (s.draft.freeBadge) is free, and the cards on offer next are the pack's, not a station's.
static func choose_badge(s: Dictionary, id: String, out := "") -> bool:
	var free: bool = s.draft.get("freeBadge", false)
	if Draft.phase(s) != "badges" or id != "" and (not s.draft.opts.has(id) or not free and not DraftPay.short_suits(s, id).is_empty()
			or Badges.full(s) and not Badges.has(s, out)):
		return false
	Draft.note(s, "badge", id, s.draft.opts, {"out": out} if id != "" and out != "" else {})
	if id != "":
		if not free:
			DraftPay.spend(s, DraftPay.price([id]))
		Badges.add(s, id, out)
	if free:
		s.draft.erase("freeBadge")
		DraftPacks.after_cards(s)
	else:
		offer_display_cards(s)
	return true


## 1 of 3 of the cards the beaten station played (the user, 2026-12-13; from 2026-12-10
## its pack's); from Draft.LATE its capstone always among them, in 2 of the 3 places.
static func offer_display_cards(s: Dictionary) -> void:
	var foe: Dictionary = s.draft.rival
	var offer := beaten_cards(s)
	var cap: Array = offer.filter(func(c): return Data.t("ITEM_TIER")[c] == "CAPSTONE").slice(0, 1) if int(s.draft.n) - 1 >= Draft.LATE else []
	var pack := {"kind": "station", "name": foe.station}  # cards of it if too few are left to take
	var most := DraftPacks.choice_size(s) - cap.size()
	s.draft.opts = (cap + Draft.pick_some(offer.filter(func(c): return Data.t("ITEM_TIER")[c] != "CAPSTONE"), most)).slice(0, most)
	if s.draft.opts.size() < most:
		s.draft.opts += DraftPacks.draw_cards(s, pack, Draft.stage(s), most + s.draft.opts.size()).filter(func(c): return not s.draft.opts.has(c)).slice(0, most - s.draft.opts.size())
	s.draft.from = pack
	s.draft.shine = DraftPacks.roll_shine(s, s.draft.opts.filter(func(c): return not cap.has(c)))
	s.draft.phase = "cards"
	if s.draft.opts.is_empty():
		DraftPacks.after_cards(s)


## The cards a beaten station's display played that can be taken at this stage.
static func beaten_cards(s: Dictionary) -> Array:
	var at := Draft.stage(s)
	return s.draft.rival.cards.filter(func(c): return Draft.can_take(s, c) and (at == 1 or not Mat.is_tier1(Catalog.mat_card(c))) and (Data.t("ITEM_TIER")[c] == "CAPSTONE" or DraftPacks.open_at(c, at)
		and (at != 2 or Data.t("ITEM_TIER")[c] != "CREATION" or Rng.next() < DraftPacks.ODDS[1][2])))


## The next stop reached: 1 of 3 stations to face.
static func offer_stations(s: Dictionary, ahead := {}) -> void:
	if ahead.is_empty():
		ahead = displays(s)
	s.draft.phase = "stations"
	s.draft.rivals = {}
	for st in ahead:
		s.draft.rivals[st] = ahead[st].best()
		s.draft.rivals[st].order = station_order(s, st)  # the deck as it is now: a card came since
	s.draft.opts = ahead.keys()
	s.draft.opts.sort_custom(func(a, b): return s.draft.rivals[a].score < s.draft.rivals[b].score)


## The next stations offered and their displays, {station: StationDisplay}: worked
## out on the spot by Draft.advance(), or ahead of it by the screen, a step() at a time.
static func displays(s: Dictionary) -> Dictionary:
	var of: Array = Hand._shuffled(Data.t("STATION_BY_NAME").keys())
	if Draft.stage_at(int(s.draft.n)) > 1:
		var bites := {}
		for st in of:
			bites[st] = bite(s, st)
		of.sort_custom(func(a, b): return bites[a] > bites[b])
		of = of.slice(0, BITING)
		var biting := of.filter(func(st): return bites[st] > 0)  # one that costs nothing only when too few do
		if biting.size() >= OFFERED:
			of = biting
	var out := {}
	for st in Draft.pick_some(of, OFFERED):
		out[st] = StationDisplay.new(s, st, station_most(s))
	return out


## The station faced in that round's challenge: {station, cards, score, round}, or null.
static func rival(s: Dictionary, round: int) -> Variant:
	var r = s.draft.get("rival") if Draft.on(s) else null
	return r if r != null and int(r.round) == round else null


## The score a station's display stays under.
static func station_most(s: Dictionary) -> float:
	var t := Draft.breakpoints(int(s.draft.n))
	return lerpf(t[0], t[1], MOST)


## The station to face next; then its challenge.
static func choose_station(s: Dictionary, station: String) -> bool:
	if Draft.phase(s) != "stations" or not s.draft.opts.has(station):
		return false
	Draft.note(s, "station", station, s.draft.opts.map(func(st): return "%s %d" % [st, s.draft.rivals[st].score]))
	s.draft.rival = s.draft.rivals[station].merged({"station": station, "round": int(s.visits), "read": true})  # its challenge read as it was chosen
	s.draft.rivals = {}
	s.draft.phase = "ready"
	return true
