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
	var owned := Mat.caps_owned(s)
	return owned[0] if not owned.is_empty() else ""


static func is_cap(s: Dictionary, name: String) -> bool:
	return cap(s) == name


## Its station's cards: those showing its icon.
static func of(c: Dictionary, station: String) -> bool:
	return c.stations.has(station)


## Coral Reef: +1 a card made with Water. Ecosystem: +1 a Forest card discarded this challenge.
static func mult(s: Dictionary, cards: Array) -> int:
	match cap(s):
		"Coral Reef": return cards.filter(func(c): return Mat.direct_items(c).has("Water")).size()
		"Ecosystem": return tossed_forest(s)
	return 0


static func tossed_forest(s: Dictionary) -> int:
	var h = s.get("hand")
	return (h.get("tossed", []) as Array).filter(func(n): return Catalog.mat_card(n) != null and of(Catalog.mat_card(n), "Old Growth Forest")).size() if h is Dictionary else 0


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


## A challenge passed: Homestead's growth (+1 for good to each Greenhouse card played) and
## Metropolis' rent (an element for each building played, a random colour of its icons).
## Returns the elements, [{face, sym}] for RollPopup.
static func after(s: Dictionary) -> Array:
	var played: Array = Util.get_or(s, "mat", []).filter(func(n): return s.items.has(n))  # never a visitor (Space Station's)
	match cap(s):
		"Homestead":
			s.grow = Util.get_or(s, "grow", {})
			for n in played:
				if of(Catalog.mat_card(n), "Greenhouse"):
					s.grow[n] = int(s.grow.get(n, 0)) + GROW
		"Metropolis":
			var got := []
			for n in played:
				var pips: Array = Mat.card(s, n).pips
				if Data.t("DRAFT_BUILDINGS").has(n) and not pips.is_empty():
					got.append(Draft.give_element(s, Rng.pick(pips)))
			return got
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
		"Coral Reef", "Ecosystem":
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
