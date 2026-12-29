## Draft & Craft's badges (MECHANICS.md "F2"): held for the rest of the run
## in s.draft.badges (ids of BADGES in the data). This file has the ones that
## change a challenge's score; Mat.score asks it. Nothing here without a
## badge, so Classic and the stations' displays (bare states) never move.
class_name Badges

const BOOST := 5  # a colour's badge: points a card
const LIVING := 8  # Botanical Beach's
const FIRST := 8  # Ripples', a card of the first play
## Badges marked "gone" in the data are never offered any more: a run that has one keeps it.
## shortcut: their rules stay in this file (COLOUR, Food Chain, Layers, Treasure Chest, Savings Bank, Spare Battery, Grand Opening) for those runs, delete them once none can be left.
const COLOUR := {"live_wire": "reactive", "green_thumb": "organic", "forest_floor": "earth"}


static func held(s: Dictionary) -> Array:
	var d = s.get("draft")
	return d.get("badges", []) if d is Dictionary else []


const ICE_CREAM := 6  # its multiplier at first, 1 less after each challenge; gone at 0 (the user, 2026-12-16)
const MOST := 4  # badges held at once (the user, 2026-12-14): a 5th replaces one


static func full(s: Dictionary) -> bool:
	return held(s).size() >= room(s)


## How many badges can be held: MOST, +1 each Space Dock.
static func room(s: Dictionary) -> int:
	return MOST + int(Util.get_or(s.get("draft", {}), "dock", 0))


## Takes a badge, in `out`'s place when it's full (an older run with more keeps them till then).
## Returns false if there's no room and `out` isn't held.
static func add(s: Dictionary, id: String, out := "") -> bool:
	if full(s) and not has(s, out):
		return false
	var bs: Array = held(s).duplicate()
	var at := bs.find(out)
	while Util.get_or(s.draft, "twice", []).has(out):  # Collapse's double goes with it
		s.draft.twice.erase(out)
	if at >= 0:
		bs[at] = id  # in the place of the one it replaces (the user, 2026-12-18)
	else:
		bs.append(id)
	s.draft.badges = bs
	if id == "ice_cream":  # it melts from here
		s.draft.melt = 0
	if id == "sprout":  # it grows from here (the user, 2026-12-14)
		s.draft.sprout = int(s.draft.get("stop", 0))
	return true


static func has(s: Dictionary, id: String) -> bool:
	return held(s).has(id)


## How many times a held badge counts: Collapse (s.draft.twice) and Carbon Copy (s.draft.carbon) add one.
static func count(s: Dictionary, id: String) -> int:
	if not has(s, id):
		return 0
	var d: Dictionary = s.draft
	return 1 + Util.get_or(d, "twice", []).count(id) + (1 if has(s, "carbon_copy") and d.get("carbon") == id else 0)


## Badges a second count makes stronger (Collapse, Carbon Copy pick only these; the user, 2026-12-16): those with a number.
const NO_DOUBLE := ["message_bottle", "small_school", "seed_tray", "prize_crop", "rough_diamond", "hibernation", "secret_recipe",
	"corner_lot", "building_permit", "telescope", "star_chart", "wishing_star", "wormhole", "carbon_copy", "synthesis", "fusion", "mulch"]


static func doubles(id: String) -> bool:
	return not NO_DOUBLE.has(id)


## The held ones that can change a challenge's score (Sprout too, a run badge).
static func scoring(s: Dictionary) -> Array:
	return held(s).filter(func(id): return id == "sprout" or Data.t("BADGE_BY_ID")[id].kind == "score")


## groups() with Small School: a station's group of 2 counts as 3.
static func groups(g: Dictionary, s: Dictionary) -> Dictionary:
	var bs := held(s)
	if bs.is_empty():
		return g
	var bigger := func(counts: Dictionary, only := "") -> Dictionary:
		var out := counts.duplicate()
		for k in out:
			if (only == "" or k == only) and out[k] >= 2:
				out[k] += 1
		return out
	var out := g.merged({"st": bigger.call(g.st)}, true) if bs.has("small_school") else g
	if bs.has("synthesis") or bs.has("fusion"):  # Organic also counts as Earth, Reactive as Metal (combos)
		var su: Dictionary = out.su.duplicate()
		if bs.has("synthesis") and su.has("organic"): su.earth = su.get("earth", 0) + su.organic
		if bs.has("fusion") and su.has("reactive"): su.metal = su.get("metal", 0) + su.reactive
		out = out.merged({"su": su}, true)
	return out


## The cards a badge picks out once, for every card's points (points()).
static func context(s: Dictionary, cards: Array) -> Dictionary:
	var bs := held(s)
	if bs.is_empty():
		return {}
	var plays: Array = Util.get_or(s, "matPlays", [])
	var h = s.get("hand")
	var deck: Array = s.items.filter(func(n): return Catalog.mat_card(n) != null and not Mat.is_capstone(Catalog.mat_card(n)))
	var first_t1 := ""
	for n in Util.get_or(s, "mat", []):  # the order played
		var c = Catalog.mat_card(n)
		if c != null and Mat.is_tier1(c):
			first_t1 = n
			break
	var n := {}
	for id in bs:
		n[id] = count(s, id)
	return {"bs": bs, "n": n, "first": plays[0] if not plays.is_empty() else [], "firstT1": first_t1,
		"second": plays[1] if plays.size() > 1 else [], "star": h.get("star", "") if h is Dictionary else "",
		"start": deck.slice(0, 6), "newest": deck.slice(maxi(0, deck.size() - 2)),
		"last": Util.get_or(s, "lastCheckedMat", []), "names": cards.map(func(c): return c.name), "cards": cards}


## A card's points with the badges that change them (`p`: as scored so far).
static func points(c: Dictionary, p: float, k: Dictionary) -> float:
	if k.is_empty() or Mat.is_capstone(c):
		return p
	var bs: Array = k.bs
	if bs.has("rough_diamond") and c.name == k.firstT1:
		p = 20.0
	var n: Dictionary = k.n  # a badge counted twice: twice the points, x2 twice over
	for id in COLOUR:
		if bs.has(id) and c.pips.has(COLOUR[id]):
			p += BOOST * n[id]
	if bs.has("full_charge"): p += 3 * n.full_charge
	if bs.has("botanical_beach") and Data.t("LIVING").has(c.name): p += LIVING * n.botanical_beach
	if bs.has("bedrock") and Mat.is_tier1(c): p += 3 * n.bedrock
	if bs.has("deep_roots") and k.start.has(c.name): p += 5 * n.deep_roots
	if bs.has("tree_rings") and k.last.has(c.name): p += 5 * n.tree_rings
	if bs.has("food_chain") and k.cards.any(func(o): return Mat.direct_items(o).has(c.name)): p += 5 * n.food_chain
	if bs.has("ripples") and k.first.has(c.name): p += FIRST * n.ripples
	if bs.has("second_helping") and k.second.has(c.name): p *= pow(2, n.second_helping)
	if bs.has("fresh_oven") and k.newest.has(c.name): p *= pow(2, n.fresh_oven)
	if bs.has("shooting_star") and c.name == k.star: p *= pow(3, n.shooting_star)
	return p


## Points the badges add to the mat as a whole.
static func flat(s: Dictionary) -> float:
	var bs := held(s)
	if bs.is_empty():
		return 0.0
	var h = s.get("hand")
	var plays: Array = Util.get_or(s, "matPlays", [])
	var out := 0.0
	if bs.has("treasure_chest") and h is Dictionary: out += count(s, "treasure_chest") * (2 * int(h.get("thrown", h.discards.size())))
	if bs.has("bakers_dozen"): out += count(s, "bakers_dozen") * (13 * plays.filter(func(p): return p.size() >= 4).size())
	if bs.has("savings_bank") and h is Dictionary: out += count(s, "savings_bank") * (2 * int(h.get("bank", 0)))
	return out


## The multiplier the badges add (`g`: the combos as scored, groups()).
static func mult(s: Dictionary, cards: Array, cols: int, g := {}) -> int:
	return shares(s, cards, cols, g).values().reduce(func(a, n): return a + n, 0)


## Each badge's share of it, {id: +n}: the number on its icon over the mat. None that add nothing.
static func shares(s: Dictionary, cards: Array, cols: int, g := {}) -> Dictionary:
	var bs := held(s)
	if bs.is_empty():
		return {}
	var h = s.get("hand")
	var plays: Array = Util.get_or(s, "matPlays", [])
	var pk := Mat.pack(cards, Mat.stage(s), Mat.mods(s))
	var full: bool = not pk.slot.any(func(x): return x.kind != "locked" and not x.has("card") and not x.has("stack"))
	var stations := {}
	for c in cards:
		for x in c.stations:
			stations[x] = true
	var out := {}
	if bs.has("ice_cream"): out.ice_cream = count(s, "ice_cream") * maxi(0, ICE_CREAM - int(s.draft.get("melt", 0)))
	if bs.has("sprout"): out.sprout = count(s, "sprout") * (int(s.draft.get("stop", 0)) - int(s.draft.get("sprout", 0)))  # +1 for each station beaten since, nothing at first (the user, 2026-12-16)
	if bs.has("chain_reaction"): out.chain_reaction = count(s, "chain_reaction") * (plays.size())  # no limit (the user, 2026-12-16)
	if bs.has("power_surge") and plays.any(func(p): return p.size() >= 5): out.power_surge = count(s, "power_surge") * (3)
	if bs.has("spare_battery") and h is Dictionary: out.spare_battery = count(s, "spare_battery") * 2 * int(h.tosses)  # +2 each (the user, 2026-12-20; was +1)
	if bs.has("under_pressure"): out.under_pressure = count(s, "under_pressure") * (pk.slot.filter(func(x): return x.kind == "full" and x.get("stack", []).size() >= pk.L.perSlot).size())
	if bs.has("quiet_forest") and s.items.size() <= 12: out.quiet_forest = count(s, "quiet_forest") * (3)
	if bs.has("sugar_rush") and full and plays.size() <= 2: out.sugar_rush = count(s, "sugar_rush") * (4)
	if bs.has("rush_hour") and full: out.rush_hour = count(s, "rush_hour") * (3)
	if bs.has("grand_opening"): out.grand_opening = count(s, "grand_opening") * 2 * Mat.completed_in(cards, true).size()
	if bs.has("constellation"): out.constellation = count(s, "constellation") * (stations.size())
	if bs.has("high_rise"): out.high_rise = count(s, "high_rise") * (cards.filter(func(c): return c.tier == "CREATION").size())
	if bs.has("booster") and not g.is_empty() and Mat.combo_tier(int(g.su.get("reactive", 0))) > 0: out.booster = count(s, "booster") * (1)
	if bs.has("cross_pollination") and not g.is_empty(): out.cross_pollination = count(s, "cross_pollination") * (g.cp.values().filter(func(n): return Mat.combo_tier(int(n)) > 0).size())
	if bs.has("layers") and Data.t("ELEMENT_SUIT_LABEL").keys().all(func(su): return cards.any(func(c): return c.pips.has(su))): out.layers = count(s, "layers") * (2)
	if bs.has("overload"): out.overload = 5 * count(s, "overload")
	if bs.has("city_hall"): out.city_hall = bs.size() * count(s, "city_hall")
	if bs.has("full_bloom"):  # icons of the colour there are fewest of
		out.full_bloom = 4 * count(s, "full_bloom") * int(Data.t("ELEMENT_SUIT_LABEL").keys().map(func(su): return cards.reduce(func(a, c): return a + c.pips.count(su), 0)).min())
	if bs.has("family_recipe"):
		var pantry: Array = DraftCaps.pantry(s)
		var merged := DraftMerge.made(s)
		out.family_recipe = 2 * count(s, "family_recipe") * cards.filter(func(c): return merged.has(c.name) or Mat.is_complete(c, cards, spare(s), pantry)).size() + 2 * count(s, "family_recipe") * Mat.recipes(cards, s).size()
	for id in out.keys():
		if out[id] == 0:
			out.erase(id)
	return out


## Secret Recipe: ingredients that may be missing from a complete recipe.
static func spare(s: Dictionary) -> int:
	return 1 if has(s, "secret_recipe") else 0


## Building Permit: the card that ignores the station's rule (the one it
## costs most), else "".
static func permit(s: Dictionary, cards: Array, rule: String) -> String:
	if rule == "" or not has(s, "building_permit"):
		return ""
	var best := ""
	var most := 0.0
	for c in cards:
		var loss: float = c.points - Mat._ruled_points(c, c.points, rule, s)
		if loss > most:
			most = loss
			best = c.name
	return best


## The badges a beaten station offers: 3 of those it can give.
static func offer(s: Dictionary, station: String) -> Array:
	return Draft.pick_some(can_give(s, station), 3)


## Every badge the run could still get. Never Wormhole or Overload to Ecosystem: no discard pile.
static func open_to(s: Dictionary) -> Array:
	var bs := held(s)
	var never := ["wormhole", "overload"] if DraftCaps.is_cap(s, "Ecosystem") else []
	return Data.t("BADGES").filter(func(b): return not b.get("gone") and DraftMerge.allows(s, "badges", b.id) and not bs.has(b.id) and not never.has(b.id))


## Those a station can give; Carbon Copy only with something to copy.
static func can_give(s: Dictionary, station: String) -> Array:
	return open_to(s).filter(func(b): return b.station == station and (b.id != "carbon_copy" or held(s).any(doubles))).map(func(b): return b.id)
