## Draft & Craft's Galactic Pack: a rare offer beside the packs whose
## cards change the deck itself (a card upgraded, given a colour, doubled, turned
## into another, ...). What each one does: GALACTIC in data/game_data.json.
class_name DraftGalactic

const GALACTIC := {"kind": "galactic", "name": "Galactic Pack"}
## One galactic pack on offer in each stretch of the board, once only, after a random
## challenge inside it (the user, 2026-12-16): between stations 1-2, 2-4, 4-6, 6-8
## (s.draft.stop 1, 2-3, 4-5, 6-7; none before station 1, none other).
const WINDOWS := [[1, 1], [2, 3], [4, 5], [6, 7]]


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
			var left: Array = Data.t("BADGES").filter(func(b): return not b.get("gone")).map(func(b): return b.id).filter(func(b): return not Badges.has(s, b) and b != "carbon_copy" and not (b == "overload" and DraftCaps.is_cap(s, "Ecosystem")))  # Carbon Copy needs its pick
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
		"collapse":  # 1 held badge to count twice, the rest go (DraftStations.choose_badge)
			s.draft.opts = Badges.held(s).duplicate()
			s.draft.twin = "collapse"
			s.draft.freeBadge = true
			s.draft.phase = "badges"
			return true
		"space_dock":  # one more badge, one card fewer in each first hand
			s.draft.dock = int(s.draft.get("dock", 0)) + 1
	DraftPacks.after_cards(s)
	return true


## The deck cards the effect being used can change.
static func cosmic_cards(s: Dictionary) -> Array:
	var c = s.draft.get("cosmic")
	if c == null:
		return []
	var to := home(c.id)
	return s.items.filter(func(n): return not Mat.is_capstone(Catalog.mat_card(n)) \
		and (to == "" or not Mat.card(s, n).stations.has(to)) \
		and (c.id != "lucky_star" or Mat.level(s, n) < Draft.GOLD) \
		and (c.id != "nebula" or Catalog.mat_card(n).tier != "CREATION" and not _nova(s, n).is_empty()) and (c.id != "supernova" or not _nova(s, n).is_empty()) and (c.id != "big_bang" or not _parts(s, n).is_empty()))


const PLANETS := {"mercury": "metal", "venus": "organic", "earth": "earth", "jupiter": "reactive"}


## The station whose icon this effect adds to its cards, none lost (the user, 2026-12-25); "": another effect.
static func home(id: String) -> String:
	return Data.t("GALACTIC_BY_ID").get(id, {}).get("home", "")


## A card changed by the effect being used; the pack's done when no more are left.
static func cosmic_card(s: Dictionary, name: String) -> bool:
	if Draft.phase(s) != "galactic" or not cosmic_cards(s).has(name):
		return false
	var id: String = s.draft.cosmic.id
	Draft.note(s, id, name)
	match id:
		"nebula", "supernova":  # Nebula: the next item tier, as Supernova (the user, 2026-12-18; was silver/gold)
			var to: String = Rng.pick(_nova(s, name))
			var at: int = s.items.find(name)
			Draft.drop_card(s, name)
			s.items.insert(at, to)
		"big_bang":  # all its parts not held, in its place (the user, 2026-12-17: was 2 at random)
			var at: int = s.items.find(name)
			var parts: Array = _parts(s, name)
			Draft.drop_card(s, name)
			for p in parts:
				s.items.insert(at, p)
		"mirror":  # a copy of it next to it in the deck, as a Mirror (Catalog.mat_card)
			s.mirrors = Util.get_or(s, "mirrors", {})
			var m := "Mirror"
			while s.items.has(m) or s.mirrors.has(m):
				m = "Mirror %d" % (int(m.get_slice(" ", 1)) + 1 if m.contains(" ") else 2)
			s.mirrors[m] = s.mirrors.get(name, name)
			for k in ["ups", "cardBonus", "gains", "marks", "grow", "homes"]:
				if Util.get_or(s, k, {}).has(name):
					s[k][m] = s[k][name].duplicate() if s[k][name] is Array else s[k][name]
			s.items.insert(s.items.find(name) + 1, m)
		"lucky_star":  # the card chosen (the user, 2026-12-20; was a random one)
			s.ups = Util.get_or(s, "ups", {})
			s.ups[name] = Draft.GOLD
		"pulsar":
			s.cardBonus = Util.get_or(s, "cardBonus", {})
			s.cardBonus[name] = int(s.cardBonus.get(name, 0)) + 10
		"meteorite" when Util.get_or(s, "marks", {}).get(name) == "meteorite":  # again on the same card: +25 more (the user, 2026-12-18)
			s.cardBonus = Util.get_or(s, "cardBonus", {})
			s.cardBonus[name] = int(s.cardBonus.get(name, 0)) + Mat.METEORITE
		"quasar", "prism", "meteorite", "echo", "gravity", "asteroid_mine":
			s.marks = Util.get_or(s, "marks", {})
			s.marks[name] = id
		_ when home(id) != "":
			s.homes = Util.get_or(s, "homes", {})
			s.homes[name] = s.homes.get(name, []) + [home(id)]
		_:  # a planet: its colour's icon
			s.gains = Util.get_or(s, "gains", {})
			s.gains[name] = s.gains.get(name, []) + [PLANETS[id]]
	s.draft.cosmic.left -= 1
	if s.draft.cosmic.left <= 0 or cosmic_cards(s).is_empty():
		cosmic_done(s)
	return true


## Picking stopped (all done, or fewer taken): on.
static func cosmic_done(s: Dictionary) -> void:
	if Draft.phase(s) == "galactic" and s.draft.has("cosmic"):
		s.draft.erase("cosmic")
		DraftPacks.after_cards(s)


## Effects the card itself shows (a new card, its face, its icons): no icon for them (the user, 2026-12-18).
const SEEN := ["supernova", "big_bang", "mirror", "nebula", "lucky_star", "prism"]


## The galactic effects a card carries, oldest first (its icon in the hand and the viewer:
## the user, 2026-12-17): from the run's log; a Mirror is one. Not those that replaced it.
static func effects(s: Dictionary, name: String) -> Array:
	var out := []
	if not Draft.on(s):
		return out
	for e in s.draft.get("log", []):
		if e.get("got") == name and Data.t("GALACTIC_BY_ID").has(e.k) and not e.k in SEEN and not PLANETS.has(e.k) and home(e.k) == "" and not out.has(e.k):
			out.append(e.k)
	if Util.get_or(s, "mirrors", {}).has(name):
		out.append("mirror")
	return out


## Big Bang's: the card's own parts that are cards and not in the deck.
static func _parts(s: Dictionary, name: String) -> Array:
	return Mat.direct_items(Catalog.mat_card(name)).filter(func(p): return Catalog.mat_card(p) != null and not s.items.has(p))


## Can this effect do anything now? (offered only then)
static func usable(s: Dictionary, id: String) -> bool:
	if id == "collapse":
		return Badges.held(s).any(Badges.doubles)
	if id in ["big_bang", "mirror", "nebula"] or home(id) != "":
		s.draft.cosmic = {"id": id}
		var ok := not cosmic_cards(s).is_empty()
		s.draft.erase("cosmic")
		return ok
	return true


## Supernova's: cards of its station one tier up (the same tier at the top), not owned.
static func _nova(s: Dictionary, name: String) -> Array:
	var c: Dictionary = Catalog.mat_card(name)
	var up: String = {"MATERIAL": "COMPONENT", "COMPONENT": "CREATION"}.get(c.tier, "CREATION")
	var of := DraftPacks.pool(s, [up]).filter(func(n): return n != name and Catalog.mat_card(n).stations.any(func(st): return c.stations.has(st)))
	var now := of.filter(func(n): return DraftPacks.open_at(n, Draft.stage(s)))
	return of if now.is_empty() else now
