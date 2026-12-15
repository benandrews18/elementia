## Draft & Craft's badges (MECHANICS.md "F2"): held for the rest of the run
## in s.draft.badges (ids of BADGES in the data). This file has the ones that
## change a challenge's score; Mat.score asks it. Nothing here without a
## badge, so Classic and the stations' displays (bare states) never move.
class_name Badges

const BOOST := 5  # a colour's badge: +5 a card (Live Wire, Green Thumb, Metal Detector, Forest Floor)
const COLOUR := {"live_wire": "reactive", "green_thumb": "organic", "metal_detector": "metal", "forest_floor": "earth"}


static func held(s: Dictionary) -> Array:
	var d = s.get("draft")
	return d.get("badges", []) if d is Dictionary else []


const MOST := 4  # badges held at once (the user, 2026-12-14): a 5th replaces one


static func full(s: Dictionary) -> bool:
	return held(s).size() >= MOST


## Takes a badge, in `out`'s place when it's full (an older run with more keeps them till then).
## Returns false if there's no room and `out` isn't held.
static func add(s: Dictionary, id: String, out := "") -> bool:
	if full(s) and not has(s, out):
		return false
	var bs: Array = held(s).duplicate()
	bs.erase(out)
	s.draft.badges = bs + [id]
	if id == "sprout":  # it grows from here (the user, 2026-12-14)
		s.draft.sprout = int(s.draft.get("stop", 0))
	return true


static func has(s: Dictionary, id: String) -> bool:
	return held(s).has(id)


## The held ones that can change a challenge's score (Sprout too, a run badge).
static func scoring(s: Dictionary) -> Array:
	return held(s).filter(func(id): return id == "sprout" or Data.t("BADGE_BY_ID")[id].kind == "score")


## groups() with the badges that make combos bigger: Small School (a
## station's), Booster (Reactive's), Cross-Pollination (a shared part's);
## a group of 2 counts as 3.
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
	return {"st": bigger.call(g.st) if bs.has("small_school") else g.st,
		"su": bigger.call(g.su, "reactive") if bs.has("booster") else g.su,
		"cp": bigger.call(g.cp) if bs.has("cross_pollination") else g.cp}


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
	return {"bs": bs, "first": plays[0] if not plays.is_empty() else [], "firstT1": first_t1,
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
	for id in COLOUR:
		if bs.has(id) and c.pips.has(COLOUR[id]):
			p += BOOST
	if bs.has("full_charge"): p += 3
	if bs.has("bedrock") and Mat.is_tier1(c): p += 3
	if bs.has("deep_roots") and k.start.has(c.name): p += 8
	if bs.has("tree_rings") and k.last.has(c.name): p += 4
	if bs.has("food_chain") and k.cards.any(func(o): return Mat.direct_items(o).has(c.name)): p += 5
	if bs.has("ripples") and k.first.has(c.name): p *= 2
	if bs.has("second_helping") and k.second.has(c.name): p *= 2
	if bs.has("fresh_oven") and k.newest.has(c.name): p *= 2
	if bs.has("shooting_star") and c.name == k.star: p *= 3
	return p


## Points the badges add to the mat as a whole.
static func flat(s: Dictionary) -> float:
	var bs := held(s)
	if bs.is_empty():
		return 0.0
	var h = s.get("hand")
	var plays: Array = Util.get_or(s, "matPlays", [])
	var out := 0.0
	if bs.has("treasure_chest") and h is Dictionary: out += 2 * int(h.get("thrown", h.discards.size()))
	if bs.has("bakers_dozen"): out += 13 * plays.filter(func(p): return p.size() >= 4).size()
	if bs.has("savings_bank") and h is Dictionary: out += 2 * int(h.get("bank", 0))
	if bs.has("message_bottle") and h is Dictionary:  # the best card discarded, still scoring
		var mat: Array = Util.get_or(s, "mat", [])
		var best := 0.0
		for n in h.get("tossed", []):
			if not mat.has(n) and Mat.card(s, n) != null:
				best = maxf(best, Mat.card(s, n).points)
		out += best
	return out


## The multiplier the badges add.
static func mult(s: Dictionary, cards: Array, cols: int) -> int:
	var bs := held(s)
	if bs.is_empty():
		return 0
	var h = s.get("hand")
	var plays: Array = Util.get_or(s, "matPlays", [])
	var pk := Mat.pack(cards, Mat.stage(s), Mat.mods(s))
	var full: bool = not pk.slot.any(func(x): return x.kind != "locked" and not x.has("card") and not x.has("stack"))
	var stations := {}
	for c in cards:
		for x in c.stations:
			stations[x] = true
	var out := 0
	if bs.has("sprout"): out += 1 + int(s.draft.get("stop", 0)) - int(s.draft.get("sprout", 0))  # +1 more for each station beaten since
	if bs.has("chain_reaction"): out += clampi(plays.size() - 1, 0, 3)
	if bs.has("power_surge") and plays.any(func(p): return p.size() >= 5): out += 3
	if bs.has("spare_battery") and h is Dictionary: out += int(h.tosses)
	if bs.has("under_pressure") and pk.slot.filter(func(x): return x.kind == "full" and x.get("stack", []).size() >= pk.L.perSlot).size() >= 3: out += 3
	if bs.has("quiet_forest") and s.items.size() <= 14: out += 3
	if bs.has("sugar_rush") and full and plays.size() <= 2: out += 4
	if bs.has("rush_hour") and full: out += 3
	if bs.has("grand_opening"): out += 2 * cols
	if bs.has("constellation"): out += stations.size()
	if bs.has("high_rise"): out += cards.filter(func(c): return c.tier == "CREATION").size()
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


## The badges a beaten station offers: 3 of its own not held yet.
static func offer(s: Dictionary, station: String) -> Array:
	var bs := held(s)
	return Draft.pick_some(Data.t("BADGES").filter(func(b): return b.station == station and not bs.has(b.id)).map(func(b): return b.id), 3)
