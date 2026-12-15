## Draft & Craft's Galactic Pack: a rare offer beside the packs whose
## cards change the deck itself (a card upgraded, given a colour, doubled, turned
## into another, ...). What each one does: GALACTIC in data/game_data.json.
class_name DraftGalactic

const GALACTIC := {"kind": "galactic", "name": "Galactic Pack"}
const GALACTIC_FROM := 3
const GALACTIC_ODDS := 0.10


## A galactic pack's effect chosen: done at once, or its cards to pick next (cosmic_card).
static func choose_galactic(s: Dictionary, id: String) -> bool:
	if Draft.phase(s) != "galactic" or not s.draft.opts.has(id):
		return false
	var g: Dictionary = Data.t("GALACTIC_BY_ID")[id]
	Draft.note(s, "galactic", id, s.draft.opts)
	if int(g.cards) > 0:
		if s.draft.get("cosmic", {}).get("id") != id:
			s.draft.cosmic = {"id": id, "left": int(g.cards)}
		return true
	match id:
		"comet":
			var left: Array = Data.t("BADGES").map(func(b): return b.id).filter(func(b): return not Badges.has(s, b))
			if Badges.full(s) and not left.is_empty():  # with 4: take it in one's place, or not (choose_badge)
				s.draft.opts = [Rng.pick(left)]
				s.draft.freeBadge = true
				s.draft.phase = "badges"
				return true
			if not left.is_empty():
				Badges.add(s, Rng.pick(left))
		"solar_flare":  # each element held once more, 5 at most
			var more := 0
			for sym in s.elements.keys():
				var k := mini(int(s.elements[sym]), 5 - more)
				s.elements[sym] = Catalog.count(s, sym) + k
				more += k
		"lucky_star":
			var cards: Array = s.items.filter(func(n): return not Mat.is_capstone(Catalog.mat_card(n)) and Mat.level(s, n) < Draft.GOLD)
			if not cards.is_empty() and Rng.next() < 0.25:
				s.ups = Util.get_or(s, "ups", {})
				s.ups[Rng.pick(cards)] = Draft.GOLD
	DraftPacks.after_cards(s)
	return true


## The deck cards the effect being used can change.
static func cosmic_cards(s: Dictionary) -> Array:
	var c = s.draft.get("cosmic")
	if c == null:
		return []
	return s.items.filter(func(n): return not Mat.is_capstone(Catalog.mat_card(n)) \
		and (c.id != "nebula" or Mat.level(s, n) < Draft.GOLD) and (c.id != "supernova" or not _nova(s, n).is_empty()))


const PLANETS := {"mercury": "metal", "venus": "organic", "earth": "earth", "jupiter": "reactive"}


## A card changed by the effect being used; the pack's done when no more are left.
static func cosmic_card(s: Dictionary, name: String) -> bool:
	if Draft.phase(s) != "galactic" or not cosmic_cards(s).has(name):
		return false
	var id: String = s.draft.cosmic.id
	Draft.note(s, id, name)
	match id:
		"black_hole":
			Draft.drop_card(s, name)
		"nebula":
			s.ups = Util.get_or(s, "ups", {})
			s.ups[name] = Mat.level(s, name) + 1
		"supernova":
			var to: String = Rng.pick(_nova(s, name))
			var at: int = s.items.find(name)
			Draft.drop_card(s, name)
			s.items.insert(at, to)
		"pulsar":
			s.cardBonus = Util.get_or(s, "cardBonus", {})
			s.cardBonus[name] = int(s.cardBonus.get(name, 0)) + 10
		"quasar", "prism", "crystal", "meteorite":
			s.marks = Util.get_or(s, "marks", {})
			s.marks[name] = id
		_:  # a planet: its colour's icon
			s.gains = Util.get_or(s, "gains", {})
			s.gains[name] = s.gains.get(name, []) + [PLANETS[id]]
	s.draft.cosmic.left -= 1
	if s.draft.cosmic.left <= 0:
		cosmic_done(s)
	return true


## Picking stopped (all done, or fewer taken): on.
static func cosmic_done(s: Dictionary) -> void:
	if Draft.phase(s) == "galactic" and s.draft.has("cosmic"):
		s.draft.erase("cosmic")
		DraftPacks.after_cards(s)


## Supernova's: cards of its station one tier up (the same tier at the top), not owned.
static func _nova(s: Dictionary, name: String) -> Array:
	var c: Dictionary = Catalog.mat_card(name)
	var up: String = {"MATERIAL": "COMPONENT", "COMPONENT": "CREATION"}.get(c.tier, "CREATION")
	var of := DraftPacks.pool(s, [up]).filter(func(n): return n != name and Catalog.mat_card(n).stations.any(func(st): return c.stations.has(st)))
	var now := of.filter(func(n): return DraftPacks.open_at(n, Draft.stage(s)))
	return of if now.is_empty() else now
