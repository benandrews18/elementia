## The capstone in use and its two abilities (MECHANICS.md "F10"). Draft & Craft: one a run, the one
## chosen at the start. Classic, Hard and Zen: one at a time, of those made (Game.toggle_capstone()).
## Its effect is always on (this file; texts: DRAFT_CAPS in the data, classic_... where Classic's differ);
## its button pays its colours for its own points and icons that challenge
## (DraftPay.activate). A state with no mode (a station's display) and a mission play the
## older effects in Mat.score (CAPSTONE_SIGNATURES).
class_name DraftCaps

const CORE := 3  # Space Station: any elements its button takes (DraftPay.cap_price)
const TIERS := ["MATERIAL", "COMPONENT", "CREATION"]
const PANTRY := ["Water", "Sugar", "Furnace"]  # Fruit Cake: always in a recipe


## Does this run play with the abilities?
static func works(s: Dictionary) -> bool:
	return Draft.on(s) or classic(s)


static func classic(s: Dictionary) -> bool:
	return s.get("mode") in ["classic", "hard", "zen"]


## Where a run keeps what its capstone is doing: core, press, rent, grown, growing.
static func box(s: Dictionary) -> Dictionary:
	return s.draft if Draft.on(s) else Util.get_or(s, "capRun", {}) if classic(s) else {}


## Classic: a challenge begins, its button not pressed yet.
static func begin(s: Dictionary) -> void:
	if not classic(s):
		return
	s.capsOn = []
	var chosen: String = box(s).get("cap", "")
	s.capRun = {} if chosen == "" else {"cap": chosen}


## Once a challenge: the one being played.
static func _n(s: Dictionary) -> int:
	return int(s.draft.n) if Draft.on(s) else int(s.visits)


## The capstone in use ("" for none).
static func cap(s: Dictionary) -> String:
	if classic(s):
		if box(s).get("cap", "") != "":
			return box(s).cap
	elif not Draft.on(s):
		return ""
	elif s.draft.has("cap"):  # set at the start (scoring asks per card: no scan of the deck)
		return s.draft.cap
	var owned := Mat.caps_owned(s)  # none picked, an older run: its first
	return owned[0] if not owned.is_empty() else ""


## A capstone's ability, kind "always" or "button": [its name, what it does] ([] without one); a gold one's.
static func ability(name: String, kind: String, golden := false) -> Array:
	var row: Dictionary = Data.t("DRAFT_CAPS").get(name, {})
	var t: String = row.get(kind + "_gold", row.get(kind, "")) if golden else row.get(kind, "")
	var at := t.find(": ")
	return [] if t == "" else [t.left(at), t.substr(at + 2)]


static func is_cap(s: Dictionary, name: String) -> bool:
	return cap(s) == name


## The ability as the run has it now: the stronger text once the run's capstone is gold.
static func ability_now(s: Dictionary, name: String, kind: String) -> Array:
	var row: Dictionary = Data.t("DRAFT_CAPS").get(name, {})
	if not Draft.on(s) and row.has("classic_" + kind):
		return ability(name, "classic_" + kind)
	return ability(name, kind, cap(s) == name and is_gold(s))


## Those of the two it has here (Classic's Robot: only its button).
static func kinds(s: Dictionary, name: String) -> Array:
	return ["always", "button"].filter(func(k): return not ability_now(s, name, k).is_empty())


# Gold (BALANCE.md "Blueprints"): the whole "<Station> Complete" set of the capstone's own station on the
# display turns it gold for the rest of the run, one of its abilities stronger.

static var _goals := {}  # capstone -> that set's cards

static func goal(name: String) -> Array:
	if not _goals.has(name):
		var of := Mat.collections(true).filter(func(c): return Mat.station_of(c) == Catalog.entry(name).station)
		_goals[name] = [] if of.is_empty() else of[0].items
	return _goals[name]


## The run still has its goal, and this card is part of it.
static func in_goal(s: Dictionary, card_name: String) -> bool:
	return cap(s) != "" and not is_gold(s) and goal(cap(s)).has(card_name)


## The ability gold makes stronger: "always" or "button".
static func gold_kind(name: String) -> String:
	return "always" if Data.t("DRAFT_CAPS").get(name, {}).has("always_gold") else "button"


static func goal_shown(s: Dictionary) -> bool:
	var on: Array = Util.get_or(s, "mat", [])
	return cap(s) != "" and not on.is_empty() and goal(cap(s)).all(func(n): return on.has(n))


## Its gold ability works from the moment the set is on the display.
static func is_gold(s: Dictionary) -> bool:
	return Draft.on(s) and (s.draft.has("gold") or goal_shown(s))


## At the count: gold from now on. True the time it turns.
static func turn_gold(s: Dictionary) -> bool:
	if not Draft.on(s) or s.draft.has("gold") or not goal_shown(s):
		return false
	s.draft.gold = int(s.draft.n)
	return true


## The first display with the whole set and the capstone active scores x2, once a run.
static func doubles(s: Dictionary) -> bool:
	return Draft.on(s) and goal_shown(s) and not s.draft.has("doubled") and Mat.caps_on(s).has(cap(s))


## Its station's cards: those showing its icon.
static func of(c: Dictionary, station: String) -> bool:
	return c.stations.has(station)


## Coral Reef: +1 a card made with Water.
## Robot's button pressed: +1 a silver card, +2 a gold one (played after too); Classic: +1 a Reactive card.
static func mult(s: Dictionary, cards: Array) -> int:  # mult_kind(): which ability it's from
	match cap(s):
		"Coral Reef": return cards.filter(func(c): return Mat.direct_items(c).has("Water")).size() * (2 if is_gold(s) else 1)
		"Space Station":  # the Core: 3 of a colour paid, +1 a card of it
			var paid := core(s)
			if classic(s) and int(paid.get("metal", 0)) in range(1, CORE):  # no silver there: +1 for every 3 or 2 Metal cards
				return _coloured(cards, "metal") / (CORE + 1 - int(paid.metal))
			for su in paid:
				if int(paid[su]) >= CORE:
					return _coloured(cards, su)
		"Robot":
			if Mat.caps_on(s).has("Robot"):
				if classic(s):
					return _coloured(cards, "reactive")
				return cards.reduce(func(a, c): return a + Mat.level(s, c.name), 0) * (2 if is_gold(s) else 1)
	return 0


static func _coloured(cards: Array, suit: String) -> int:
	return cards.filter(func(c): return c.pips.has(suit) and not Mat.is_capstone(c)).size()


## The ability ("always" or "button") mult() comes from.
static func mult_kind(name: String) -> String:
	return "button" if name == "Robot" else "always"


## Space Station's Core: the elements its button was paid with this challenge, {suit: n}; {} before.
## Each colour does its own thing, more the more of it was paid (texts: DRAFT_CORE in the data):
## Metal a card silver (press), Earth the discard pile (points), Organic growth (grow), Reactive elements back (rent).
static func core(s: Dictionary) -> Dictionary:
	return box(s).get("core", {}) if is_cap(s, "Space Station") and Mat.caps_on(s).has("Space Station") else {}


## Those elements one by one: its icons on the display.
static func core_suits(s: Dictionary) -> Array:
	var paid := core(s)
	var out := []
	for su in Data.t("ELEMENT_SUIT_LABEL"):
		for i in int(paid.get(su, 0)):
			out.append(su)
	return out


## What these elements do, a line for each colour.
static func core_lines(mix: Dictionary, s := {}) -> Array:
	var rows: Dictionary = Data.t("DRAFT_CORE")
	return Data.t("ELEMENT_SUIT_LABEL").keys().filter(func(su): return mix.has(su)).map(func(su):
		return rows["classic_" + su if classic(s) and rows.has("classic_" + su) else su][int(mix[su]) - 1])


## Points on top of the display's: the discard pile's cards at half (the sum rounded up): Ecosystem's
## all of them (gold: whole), the Core's up to the tier its Earth reaches.
static func points(s: Dictionary) -> int:
	var tiers := TIERS.size() if is_cap(s, "Ecosystem") else int(core(s).get("earth", 0))
	return 0 if tiers == 0 else ceili(_pile(s).filter(func(c): return TIERS.find(c.tier) < tiers).reduce(func(a, c): return a + c.points, 0.0) / (1.0 if is_cap(s, "Ecosystem") and is_gold(s) else 2.0))


## The discard pile's cards, as this run has them.
static func _pile(s: Dictionary) -> Array:
	var h = s.get("hand")
	return h.get("discards", []).map(func(n): return Mat.card(s, n)).filter(func(c): return c != null) if h is Dictionary else []


## Ecosystem's button pressed: the Old Growth Forest icons in the discard pile, counted in the
## display's Forest combo till the challenge ends (cards discarded later too).
static func regrowth(s: Dictionary) -> int:
	if not is_cap(s, "Ecosystem") or not Mat.caps_on(s).has("Ecosystem"):
		return 0
	return _pile_forest(s)


static func _pile_forest(s: Dictionary) -> int:
	return int(Mat.groups(_pile(s)).st.get("Old Growth Forest", 0))


## What a complete recipe scores: x2; Fruit Cake's button pressed: x3 this challenge, gold x4.
static func recipe_x(s: Dictionary) -> int:
	if not is_cap(s, "Fruit Cake") or not Mat.caps_on(s).has("Fruit Cake"):
		return 2
	return 4 if is_gold(s) else 3


## Metropolis' button pressed: the extra slots, 1 or gold 2.
static func slots(s: Dictionary) -> int:
	if not is_cap(s, "Metropolis") or not Mat.caps_on(s).has("Metropolis"):
		return 0
	return 2 if is_gold(s) else 1


const PLATED := 0.33  # Robot: any card of the run comes silver this often
const GILDED := 3.0  # and gold this many times as often


## The odds of a card coming silver and gold, [silver, gold]: `plain`, or Robot's.
static func shine_odds(s: Dictionary, plain: Array) -> Array:
	return [PLATED, plain[1] * GILDED] if is_cap(s, "Robot") else plain


## Discards a challenge its passive adds: Ecosystem's 1.
static func discards(s: Dictionary) -> int:
	return 1 if is_cap(s, "Ecosystem") else 0


## Element draws a challenge its passive adds: Coral Reef's 1.
static func draws(s: Dictionary) -> int:
	return 1 if is_cap(s, "Coral Reef") else 0


## Fruit Cake: Water, Sugar and Furnace count as there for any recipe.
static func pantry(s: Dictionary) -> Array:
	return PANTRY if is_cap(s, "Fruit Cake") else []


## Metropolis' rent, right after the count, won or lost (the user, 2026-12-20; was 1 random
## element of each, with the rewards): each building displayed pays every element on its card.
## Space Station's Reactive: 1 Reactive for every 3, 2 or 1 Reactive cards displayed (a visitor's too).
## Once a challenge. Returns [[card name, [elements]]] for the mat to show.
static func rent(s: Dictionary) -> Array:
	if not cap(s) in ["Metropolis", "Space Station"] or int(box(s).get("rent", -1)) == _n(s):
		return []
	box(s).rent = _n(s)
	var out := []
	var paid := int(core(s).get("reactive", 0))
	if paid > 0:
		var each := CORE + 1 - paid
		var on: Array = Util.get_or(s, "mat", []).filter(func(n): return Mat.card(s, n).pips.has("reactive"))
		for i in range(each - 1, on.size(), each):
			out.append([on[i], [_give(s, "reactive")]])
	if cap(s) != "Metropolis":
		return out
	for n in Util.get_or(s, "mat", []).filter(func(n): return s.items.has(n)):  # never a visitor (Space Station's)
		var pips: Array = Mat.card(s, n).pips
		if Data.t("DRAFT_BUILDINGS").has(n) and not pips.is_empty():
			out.append([n, pips.map(func(su): return _give(s, su))])
	return out


## An element of this colour (Classic: one of its 4 at random). Returns it.
static func _give(s: Dictionary, suit: String) -> String:
	var sym: String = suit if Draft.on(s) else Rng.pick(Data.t("SUIT_CORE_ELEMENTS")[suit])
	Draft.give_element(s, sym)
	return sym


## Homestead's Love and Care, right after the count, won or lost (the user, 2026-12-20; was
## Greenhouse cards only, with the rewards): every card displayed +1 for good. Once a
## challenge. Space Station's Organic: Organic cards, or with 2 paid all of them. Returns the cards grown, for the mat to show;
## their points come once the score is recorded (after()): this count never scores them.
static func grow(s: Dictionary) -> Array:
	var by := grows_by(s)
	if by == 0 or int(box(s).get("grown", -1)) == _n(s):
		return []
	box(s).grown = _n(s)
	var out := own_on_mat(s)  # never a visitor (Space Station's)
	if int(core(s).get("organic", 0)) == 1:
		out = out.filter(func(n): return Mat.card(s, n).pips.has("organic"))
	box(s).growing = {"by": by, "cards": out.duplicate()}
	return out


## The points each displayed card gains for good after this count.
static func grows_by(s: Dictionary) -> int:
	if is_cap(s, "Homestead"):
		return GROW * (2 if is_gold(s) else 1)
	var paid := int(core(s).get("organic", 0))
	return 2 if paid >= CORE else mini(1, paid)


## The challenge's score recorded: the growth shown at the count is the cards' now; gold and its x2 noted.
static func after(s: Dictionary) -> void:
	if doubles(s):
		s.draft.doubled = int(s.draft.n)
	turn_gold(s)
	var run := box(s)
	run.erase("guests")
	var growing: Dictionary = run.get("growing", {})
	run.erase("growing")
	if not growing.is_empty():
		s.grow = Util.get_or(s, "grow", {})
		for n in growing.cards:
			s.grow[n] = int(s.grow.get(n, 0)) + int(growing.by)


const GROW := 1  # Homestead's "Love and Care"


## The icon at the mat's top left: what it gives now. {name, label, on}.
static func sig(s: Dictionary, cards: Array, complete: Array) -> Dictionary:
	var nm := cap(s)
	var label := ""
	var on := true
	match nm:
		"Coral Reef", "Ecosystem", "Space Station":
			var n := points(s) if nm == "Ecosystem" else mult(s, cards)
			label = "+%d" % n
			on = n > 0 or not core(s).is_empty()
		"Maglev Train":
			on = cards.any(Mat.is_tier1)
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
const PICKS := {"Homestead": 1, "Space Station": 1, "Silver": 1}  # its cards chosen in CardPick ("press")
const HARVEST := 5  # Homestead's button: +5 for good
const EXPRESS := [3, 5]  # Maglev Train's: tier 1 cards drawn, gold


## Would its button do anything now? (Not pressed otherwise: the elements stay.)
static func can_press(s: Dictionary, name: String) -> bool:
	var h = s.get("hand")
	if not h is Dictionary:
		return false
	var room: bool = h.hand.size() < Hand.most()
	match name:
		"Maglev Train": return room and h.deck.any(_tier1)
		"Homestead": return not _crops(s).is_empty()
		"Ecosystem": return _pile_forest(s) > 0 or int(h.tosses) > 0  # a discard left: there may be some yet
	return true


static func press(s: Dictionary, name: String) -> void:
	var h: Dictionary = s.hand
	match name:
		"Coral Reef":  # the hand back into the deck, then 10 drawn
			h.deck = Hand._shuffled(h.deck + h.hand)
			h.hand = []
			Hand.draw(h, Hand.most())
		"Maglev Train":
			for i in EXPRESS[int(is_gold(s))]:
				var t1: Array = h.deck.filter(_tier1)
				if t1.is_empty() or h.hand.size() >= Hand.most():
					break
				h.deck.erase(t1[0])
				h.hand.append(t1[0])
		"Homestead":
			box(s).press = {"id": name, "left": PICKS[name]}
		"Space Station":  # a Supply Drop if one fits, then the Core's Metal: a card to turn silver
			var drop := {"id": name, "left": PICKS[name], "opts": visitors(s)}
			if is_gold(s):
				s.draft.guests = drop.opts.duplicate()  # silver this challenge (Mat.level)
			var next: Array = [] if drop.opts.is_empty() else [drop]
			if Draft.on(s) and not _plain(s).is_empty():
				next.append({"id": "Silver", "left": PICKS.Silver})
			if next.size() == 2:
				drop.then = next[1]
			if not next.is_empty():
				box(s).press = next[0]


## The cards its button lets the player choose from now.
static func press_cards(s: Dictionary) -> Array:
	var p: Dictionary = box(s).get("press", {})
	match p.get("id", ""):
		"Homestead": return _crops(s)
		"Space Station": return p.opts.filter(func(n): return _fits(s, n))
		"Silver": return _plain(s)
	return []


## One of them chosen: Homestead's +5 for good, Space Station's played at once (in s.mat, never s.items).
static func press_pick(s: Dictionary, name: String) -> bool:
	if not press_cards(s).has(name):
		return false
	var run := box(s)
	match run.press.id:
		"Homestead":
			s.grow = Util.get_or(s, "grow", {})
			s.grow[name] = int(s.grow.get(name, 0)) + HARVEST
		"Space Station":
			s.mat.append(name)
		"Silver":
			s.ups = Util.get_or(s, "ups", {})
			s.ups[name] = 1
	run.press.left -= 1
	if run.press.left <= 0 or press_cards(s).is_empty():
		var then = run.press.get("then")
		run.erase("press")
		if then != null:
			run.press = then
	return true


## Paid and nothing taken yet: its window stays till one is (the user, 2026-12-14).
static func must_pick(s: Dictionary) -> bool:
	var p: Dictionary = box(s).get("press", {})
	return not p.is_empty() and int(p.left) >= int(PICKS.get(p.id, 0)) and not press_cards(s).is_empty()


## Its window closed. A pick still owed (left for the title) stays: the display asks again.
static func press_done(s: Dictionary) -> void:
	if not must_pick(s):
		box(s).erase("press")


## Homestead's button picks from: the deck's cards on the display or in the hand (the user, 2026-12-16).
static func _crops(s: Dictionary) -> Array:
	var h = s.get("hand")
	return _unique(own_on_mat(s) + (h.hand if h is Dictionary else []))


## The Core's Metal picks from: plain cards on the display or in the hand, up to the tier it reaches.
static func _plain(s: Dictionary) -> Array:
	var most := int(core(s).get("metal", 0))
	return _crops(s).filter(func(n):
		var c = Mat.card(s, n)
		return c != null and s.items.has(n) and Mat.level(s, n) == 0 and TIERS.find(c.tier) in range(most))


## The run's own cards on the mat (what grows).
static func own_on_mat(s: Dictionary) -> Array:
	return _unique(Util.get_or(s, "mat", []).filter(func(n): return s.items.has(n)))


## Space Station's 3: tier 3 cards of 20-29 points (never Cruise Ship; the user, 2026-12-24), not the deck's, that fit on the mat now.
## Played this challenge only, never kept.
static func visitors(s: Dictionary) -> Array:
	var on: Array = Util.get_or(s, "mat", [])
	var all: Array = Data.t("ITEM_TIER").keys().filter(func(n): return Data.t("ITEM_TIER")[n] == "CREATION" and not Data.t("DRAFT_RARE").has(n) and Catalog.mat_card(n) != null and not s.items.has(n) and not on.has(n))
	var out := []
	for n in Hand._shuffled(all):
		if out.size() == 3:
			break
		if _fits(s, n):
			out.append(n)
	return out


static func _fits(s: Dictionary, name: String) -> bool:
	return Mat.fits(Mat.on_mat(s) + [Catalog.mat_card(name)], Mat.stage(s), Mat.mods(s))


static func _tier1(n: String) -> bool:
	return Catalog.mat_card(n) != null and Mat.is_tier1(Catalog.mat_card(n))


static func _unique(a: Array) -> Array:
	var out := []
	for x in a:
		if not out.has(x):
			out.append(x)
	return out
