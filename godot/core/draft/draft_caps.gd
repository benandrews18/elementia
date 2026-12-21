## Draft & Craft's capstone (MECHANICS.md "F10"): one a run, the one chosen at
## the start. Its effect is always on (this file; texts: DRAFT_CAPS in the data);
## its button pays its colours for its own points and icons that challenge
## (DraftPay.activate). Classic's capstone effects stay Classic's: a station's
## display is scored on a bare state, so it plays them as before.
class_name DraftCaps

const PANTRY := ["Water", "Sugar", "Furnace"]  # Fruit Cake: always in a recipe


## The run's capstone ("" outside Draft & Craft).
static func cap(s: Dictionary) -> String:
	if not Draft.on(s):
		return ""
	if s.draft.has("cap"):  # set at the start (scoring asks per card: no scan of the deck)
		return s.draft.cap
	var owned := Mat.caps_owned(s)  # an older run: its first
	return owned[0] if not owned.is_empty() else ""


## A capstone's ability, kind "always" or "button": [its name, what it does] ([] without one).
static func ability(name: String, kind: String) -> Array:
	var t: String = Data.t("DRAFT_CAPS").get(name, {}).get(kind, "")
	var at := t.find(": ")
	return [] if t == "" else [t.left(at), t.substr(at + 2)]


static func is_cap(s: Dictionary, name: String) -> bool:
	return cap(s) == name


## Its station's cards: those showing its icon.
static func of(c: Dictionary, station: String) -> bool:
	return c.stations.has(station)


## Coral Reef: +1 a card made with Water. Ecosystem: +1 a tier 1 card in the discard pile (the user, 2026-12-20; was a Forest card discarded).
## Robot's button pressed: +1 a silver card, +2 a gold one (played after too).
static func mult(s: Dictionary, cards: Array) -> int:
	match cap(s):
		"Coral Reef": return cards.filter(func(c): return Mat.direct_items(c).has("Water")).size()
		"Ecosystem": return pile_tier1(s)
		"Space Station": return cards.filter(func(c): return c.pips.has("metal")).size()  # Magnetic: +1 a Metal card (the user, 2026-12-20)
		"Robot":
			if Mat.caps_on(s).has("Robot"):
				return cards.reduce(func(a, c): return a + Mat.level(s, c.name), 0)
	return 0


static func pile_tier1(s: Dictionary) -> int:
	var h = s.get("hand")
	return (h.get("discards", []) as Array).filter(func(n): return Catalog.mat_card(n) != null and Mat.is_tier1(Catalog.mat_card(n))).size() if h is Dictionary else 0


## Maglev Train: tier 1 cards +2 each.
static func points(s: Dictionary, c: Dictionary) -> float:
	return 2.0 if is_cap(s, "Maglev Train") and Mat.is_tier1(c) else 0.0


## Fruit Cake: Water, Sugar and Furnace count as there for any recipe.
static func pantry(s: Dictionary) -> Array:
	return PANTRY if is_cap(s, "Fruit Cake") else []


## Robot: a Power Plant card joins the deck silver at least.
static func join_level(s: Dictionary, name: String, lv: int) -> int:
	if is_cap(s, "Robot") and not s.items.has(name) and Catalog.mat_card(name) != null and of(Catalog.mat_card(name), "The Power Plant"):
		return maxi(lv, 1)
	return lv


## Metropolis' rent, right after the count, won or lost (the user, 2026-12-20; was 1 random
## element of each, with the rewards): each building displayed pays every element on its card.
## Once a challenge. Returns [[card name, [suits]]] for the mat to show.
static func rent(s: Dictionary) -> Array:
	if not Draft.on(s) or cap(s) != "Metropolis" or int(s.draft.get("rent", -1)) == int(s.draft.n):
		return []
	s.draft.rent = int(s.draft.n)
	var out := []
	for n in Util.get_or(s, "mat", []).filter(func(n): return s.items.has(n)):  # never a visitor (Space Station's)
		var pips: Array = Mat.card(s, n).pips
		if Data.t("DRAFT_BUILDINGS").has(n) and not pips.is_empty():
			for su in pips:
				Draft.give_element(s, su)
			out.append([n, pips])
	return out


## Homestead's Love and Care, right after the count, won or lost (the user, 2026-12-20; was
## Greenhouse cards only, with the rewards): every card displayed +1 for good. Once a
## challenge. Returns the cards grown, for the mat to show.
static func grow(s: Dictionary) -> Array:
	if not Draft.on(s) or cap(s) != "Homestead" or int(s.draft.get("grown", -1)) == int(s.draft.n):
		return []
	s.draft.grown = int(s.draft.n)
	s.grow = Util.get_or(s, "grow", {})
	var out: Array = _unique(Util.get_or(s, "mat", []).filter(func(n): return s.items.has(n)))  # never a visitor (Space Station's)
	for n in out:
		s.grow[n] = int(s.grow.get(n, 0)) + GROW
	return out


## A challenge passed: nothing now (Homestead's growth and Metropolis' rent come at the count).
static func after(_s: Dictionary) -> Array:
	return []

const GROW := 1  # Homestead's "Love and Care"


## Space Station: after the first hand, Metal cards come first (the deck's ones, gained icons too).
static func magnet(s: Dictionary, h: Dictionary) -> void:
	if is_cap(s, "Space Station"):
		h.metal = h.deck.filter(func(n): return Mat.card(s, n).pips.has("metal"))


## The icon at the mat's top left: what it gives now. {name, label, on}.
static func sig(s: Dictionary, cards: Array, complete: Array) -> Dictionary:
	var nm := cap(s)
	var label := ""
	var on := true
	match nm:
		"Coral Reef", "Ecosystem", "Space Station":
			var n := mult(s, cards)
			label = "+%d" % n
			on = n > 0
		"Maglev Train":
			var n := cards.filter(Mat.is_tier1).size()
			label = "+%d" % (2 * n)
			on = n > 0
		"Fruit Cake":
			on = cards.any(func(c): return complete.has(c.name) and Mat.direct_items(c).any(func(i): return PANTRY.has(i)))
		"Metropolis":
			var n := cards.filter(func(c): return Data.t("DRAFT_BUILDINGS").has(c.name)).size()
			label = "+%d" % n
			on = n > 0
		"Homestead":
			on = cards.any(func(c): return of(c, "Greenhouse"))
	return {"name": nm, "label": label, "on": on}


# The button (MECHANICS.md "F10" step 3): paid by DraftPay.activate, once a challenge.
const PICKS := {"Homestead": 1, "Ecosystem": 3, "Fruit Cake": 1, "Space Station": 1}  # its cards chosen in CardPick ("press")
const HARVEST := 5  # Homestead's button: +5 for good
const EXPRESS := 3  # Maglev Train's: tier 1 cards drawn
const SHOPPING := 2  # Fruit Cake's: ingredients taken from the card chosen


## Would its button do anything now? (Not pressed otherwise: the elements stay.)
static func can_press(s: Dictionary, name: String) -> bool:
	var h = s.get("hand")
	if not h is Dictionary:
		return false
	var room: bool = h.hand.size() < Hand.most()
	match name:
		"Maglev Train": return room and h.deck.any(_tier1)
		"Homestead": return not _crops(s).is_empty()
		"Ecosystem": return room and not h.discards.is_empty()
		"Fruit Cake": return room and not _fetchable(s, h).is_empty()
		"Space Station": return not visitors(s).is_empty()
	return true


static func press(s: Dictionary, name: String) -> void:
	var h: Dictionary = s.hand
	match name:
		"Coral Reef":  # the hand back into the deck, then 10 drawn
			h.deck = Hand._shuffled(h.deck + h.hand)
			h.hand = []
			Hand.draw(h, Hand.most())
		"Maglev Train":
			for i in EXPRESS:
				var t1: Array = h.deck.filter(_tier1)
				if t1.is_empty() or h.hand.size() >= Hand.most():
					break
				h.deck.erase(t1[0])
				h.hand.append(t1[0])
	if PICKS.has(name):
		s.draft.press = {"id": name, "left": PICKS[name]}
		if name == "Space Station":
			s.draft.press.opts = visitors(s)


## The cards its button lets the player choose from now.
static func press_cards(s: Dictionary) -> Array:
	var p: Dictionary = s.draft.get("press", {})
	var h: Dictionary = s.get("hand", {})
	match p.get("id", ""):
		"Homestead": return _crops(s)
		"Ecosystem": return _unique(h.discards) if h.hand.size() < Hand.most() else []
		"Fruit Cake": return (p.opts.filter(func(n): return _takeable(s, h, n)) if h.hand.size() < Hand.most() else []) if p.has("of") else _fetchable(s, h)
		"Space Station": return p.opts.filter(func(n): return _fits(s, n))
	return []


## One of them chosen: Homestead's +5 for good, Ecosystem's back in the hand, Fruit Cake's
## ingredients fetched from the deck, Space Station's played at once (in s.mat, never s.items).
static func press_pick(s: Dictionary, name: String) -> bool:
	if not press_cards(s).has(name):
		return false
	var h: Dictionary = s.hand
	match s.draft.press.id:
		"Homestead":
			s.grow = Util.get_or(s, "grow", {})
			s.grow[name] = int(s.grow.get(name, 0)) + HARVEST
		"Ecosystem":
			h.discards.erase(name)
			h.hand.append(name)
		"Fruit Cake":
			if not s.draft.press.has("of"):  # the card chosen: its ingredients next, 2 of them (the user, 2026-12-18)
				s.draft.press = {"id": "Fruit Cake", "left": SHOPPING, "of": name, "opts": _ingredients(s, h, name)}
				return true
			for pile in [h.deck, h.discards]:  # the deck's own, from where it is; one not in the deck: only for this challenge
				if pile.has(name):
					pile.erase(name)
					break
			h.hand.append(name)
		"Space Station":
			s.mat.append(name)
	s.draft.press.left -= 1
	if s.draft.press.left <= 0 or press_cards(s).is_empty():
		s.draft.erase("press")
	return true


## Paid and nothing taken yet: its window stays till one is (the user, 2026-12-14).
static func must_pick(s: Dictionary) -> bool:
	var p: Dictionary = Util.get_or(s, "draft", {}).get("press", {})
	return not p.is_empty() and int(p.left) >= int(PICKS.get(p.id, 0)) and not press_cards(s).is_empty()


static func press_done(s: Dictionary) -> void:
	s.draft.erase("press")


## The run's own cards on the mat (Homestead's to grow).
## Homestead's button picks from: the deck's cards on the display or in the hand (the user, 2026-12-16).
static func _crops(s: Dictionary) -> Array:
	var h = s.get("hand")
	return _unique(own_on_mat(s) + (h.hand if h is Dictionary else []))


static func own_on_mat(s: Dictionary) -> Array:
	return _unique(Util.get_or(s, "mat", []).filter(func(n): return s.items.has(n)))


## Space Station's 3: tier III cards (the user, 2026-12-20; was any), not the deck's, that fit on the mat now.
## Played this challenge only, never kept.
static func visitors(s: Dictionary) -> Array:
	var on: Array = Util.get_or(s, "mat", [])
	var all: Array = Data.t("ITEM_TIER").keys().filter(func(n): return Data.t("ITEM_TIER")[n] == "CREATION" and DraftPacks.rare_ok(n) and Catalog.mat_card(n) != null and not s.items.has(n) and not on.has(n))
	var out := []
	for n in Hand._shuffled(all):
		if out.size() == 3:
			break
		if _fits(s, n):
			out.append(n)
	return out


static func _fits(s: Dictionary, name: String) -> bool:
	return Mat.fits(Mat.on_mat(s) + [Catalog.mat_card(name)], Mat.stage(s), Mat.mods(s))


## Fruit Cake's: hand cards with an ingredient to take.
static func _fetchable(s: Dictionary, h: Dictionary) -> Array:
	return _unique(h.hand.filter(func(n): return not _ingredients(s, h, n).is_empty()))


## A card's ingredients Fruit Cake's button can put in the hand: any (in the deck or not; one not in it
## is played this challenge only: the next hand is dealt from the deck), not in the hand or on the mat already.
static func _ingredients(s: Dictionary, h: Dictionary, name: String) -> Array:
	var c = Catalog.mat_card(name)
	return [] if c == null else _unique(Mat.direct_items(c).filter(func(i): return _takeable(s, h, i)))


static func _takeable(s: Dictionary, h: Dictionary, n: String) -> bool:
	var c = Catalog.mat_card(n)
	return c != null and not Mat.is_capstone(c) and not h.hand.has(n) and not Util.get_or(s, "mat", []).has(n)


static func _tier1(n: String) -> bool:
	return Catalog.mat_card(n) != null and Mat.is_tier1(Catalog.mat_card(n))


static func _unique(a: Array) -> Array:
	var out := []
	for x in a:
		if not out.has(x):
			out.append(x)
	return out
