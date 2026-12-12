## Card playing at a Display Mat check (PLAN.md step 14, "the check
## reworked", the user 2026-11-23). The mat clears when the hand is dealt.
## The deck is every owned mat card: the cards crafted since the last check
## first (the fresh side deck), then the rest, each part shuffled. A hand of
## 7. A play is any number of picked hand cards, packed onto the mat
## automatically (Mat.pack; where a card sits never changes the score), as
## many plays as fit; "a card laid is a card played": nothing comes off the
## mat until the check ends, so a full mat ends it. Every card played or
## discarded is replaced 1 for 1 from the deck. HAND_DISCARDS discards of
## any number of cards, out for the rest of the check. Element
## draws grow the hand (up to HAND_MAX): 1 element draws a card with its
## suit's pip, 1 Unknown Element token any card. Each play's names go on
## s.matPlays: Mat.score counts what a play made by itself once more.
## `h` is {deck, hand, discards, fresh, tosses}; `s` the run state.
class_name Hand

static func start() -> int:
	return int(Data.t("HAND_START"))


static func most() -> int:  # the most a hand holds
	return int(Data.t("HAND_MAX"))


## A fresh check: the mat clears; the fresh side deck on top, the rest
## under it, each shuffled (Rng, so tests can feed it); deal 7.
static func deal(s: Dictionary) -> Dictionary:
	s.mat = []
	s.matPlays = []
	var ok := func(n): return Catalog.mat_card(n) != null and not Mat.is_capstone(Catalog.mat_card(n)) and s.items.has(n)  # capstones: beside the mat
	var fresh: Array = []
	for v in Util.get_or(s, "visitLog", []).slice(maxi(0, int(s.visits) - int(Data.t("MAT_CHECK_EVERY"))), int(s.visits)):
		for n in v.items:
			if ok.call(n) and not fresh.has(n):
				fresh.append(n)
	var rest: Array = s.items.filter(func(n): return ok.call(n) and not fresh.has(n))
	var h := {"deck": _shuffled(fresh) + _shuffled(rest), "hand": [], "discards": [], "fresh": fresh,
		"tosses": int(Data.t("HAND_DISCARDS")) + (2 if Badges.has(s, "low_tide") else 0)}
	var kept: String = Util.get_or(s.get("draft", {}), "kept", "")  # Hibernation's card, kept from the last challenge
	if h.deck.has(kept):
		h.deck.erase(kept)
		h.hand.append(kept)
		s.draft.erase("kept")
	draw(h, start() + (2 if Badges.has(s, "high_tide") else 0) - h.hand.size())  # never past the most (draw())
	if Badges.has(s, "savings_bank"):  # the elements held as it starts
		h.bank = s.get("elements", {}).values().reduce(func(a, n): return a + int(n), 0)
	if Badges.has(s, "shooting_star") and not (h.hand + h.deck).is_empty():  # its x3 card, this challenge
		h.star = Rng.pick(h.hand + h.deck)
	return h


static func _shuffled(a: Array) -> Array:
	var d := a.duplicate()
	for i in range(d.size() - 1, 0, -1):  # Fisher-Yates
		var j := int(floor(Rng.next() * (i + 1)))
		var t = d[i]
		d[i] = d[j]
		d[j] = t
	return d


## Up to n from the deck's top, never past the hand's most. Returns how many.
static func draw(h: Dictionary, n: int) -> int:
	var k := mini(n, mini(most() - h.hand.size(), h.deck.size()))
	for i in k:
		h.hand.append(h.deck.pop_front())
	return k


## How many fresh cards are still in the deck.
static func fresh_left(h: Dictionary) -> int:
	return h.deck.filter(func(n): return h.fresh.has(n)).size()


const OVEN_TIMER := 2  # The Bakery's rule: plays in a challenge


## The mat with `names` added, or why they don't fit. converting: elements Convert could make count too.
static func _after(s: Dictionary, names: Array, converting := false) -> Variant:
	if Draft.rule(s) == "ovenTimer" and Util.get_or(s, "matPlays", []).size() >= OVEN_TIMER:
		return "Oven Timer: only %d plays this challenge." % OVEN_TIMER
	var cost := Draft.cant_play(s, names)  # Draft & Craft: paid in elements (the user, 2026-12-10)
	if cost != "" and not (converting and Draft.could_pay(s, Draft.play_price(names))):
		return cost
	var mat: Array = s.mat + names
	if Mat.fits(Mat.on_mat(s.merged({"mat": mat}, true)), Mat.stage(s), Mat.mods(s)):  # the whole state: upgrades, the picked capstones
		return mat
	return "There's no room for %s on the mat." % ("that" if names.size() == 1 else "all of those")


## Plays the picked hand cards onto the mat, then refills the hand 1 for 1.
## Returns "" or why not (nothing changes).
static func play(h: Dictionary, s: Dictionary, names: Array) -> String:
	if names.is_empty() or not names.all(func(n): return h.hand.has(n)):
		return "That card isn't in your hand."
	var mat = _after(s, names)
	if mat is String:
		return mat
	s.mat = mat
	if Draft.on(s):
		Draft.pay_play(s, names)
	s.matPlays = Util.get_or(s, "matPlays", []) + [names.duplicate()]
	for n in names:
		h.hand.erase(n)
	draw(h, names.size())
	return ""


## Do these cards fit on the mat now?
static func fits(s: Dictionary, names: Array) -> bool:
	return _after(s, names) is Array


## The mat's score (Mat.score()) once `names` are played, or null if they
## don't fit (the play preview's combos).
static func score_after(s: Dictionary, ctx: Dictionary, names: Array) -> Variant:
	var mat = _after(s, names)
	if mat is String:
		return null
	var after := s.duplicate()
	after.mat = mat
	after.matPlays = Util.get_or(s, "matPlays", []) + [names]
	return Mat.score(Mat.on_mat(after), after, ctx)


## What playing `names` would add to the mat's score, or null if they don't
## fit (the Play button's preview). `base`: the mat's score now, if known.
static func gain(s: Dictionary, ctx: Dictionary, names: Array, base := NAN) -> Variant:
	var sc = score_after(s, ctx, names)
	if sc == null:
		return null
	if is_nan(base):
		base = Mat.score(Mat.on_mat(s), s, ctx).total
	return sc.total - base


## Is the check over? Nothing in the hand or the deck fits on the mat (or,
## in Draft & Craft, can be paid for, even by converting).
static func mat_full(h: Dictionary, s: Dictionary) -> bool:
	return not (h.hand + h.deck).any(func(n): return _after(s, [n], true) is Array)


## Discards any number of hand cards at once, for one discard; with
## Wormhole they go under the deck, not out.
static func discard(h: Dictionary, names: Array, s := {}) -> String:
	if names.is_empty() or not names.all(func(n): return h.hand.has(n)):
		return "That card isn't in your hand."
	if h.tosses <= 0:
		return "No discards left this check."
	var under := Badges.has(s, "wormhole")
	for n in names:
		h.hand.erase(n)
		if under:
			h.deck.append(n)
		else:
			h.discards.append(n)
	if not Badges.held(s).is_empty():  # Treasure Chest counts every card discarded
		h.thrown = int(h.get("thrown", 0)) + names.size()
	h.tosses -= 1
	draw(h, names.size())
	return ""


## How many element draws could be made now (the Draw button's badge): 1
## element draws one card with its suit's pip, or any tier 1 card; each deck
## card counted once (a card of several suits, Planet, is still one card:
## review 4), as many as the elements held can be matched to; plus the
## Unknown Elements on what's left; never more than the hand's room.
static func draws_left(h: Dictionary, s: Dictionary) -> int:
	var held := {}  # suit -> elements of it held
	for sym in Util.get_or(s, "elements", {}):
		var su: String = Data.t("ELEMENT_SUIT").get(sym, "")
		held[su] = held.get(su, 0) + int(s.elements[sym])
	var opts := []  # per deck card: the suits that can draw it
	for n in h.deck:
		var c = Mat.card(s, n)
		opts.append([] if c == null else held.keys() if Mat.is_tier1(c) else c.pips.filter(func(su): return held.has(su)))
	var by := {}  # suit -> the cards it's matched to
	var matched := 0
	for i in opts.size():
		if _match(i, opts, held, by, {}):
			matched += 1
	var n := matched + mini(int(Util.get_or(s, "emptyElements", 0)), h.deck.size() - matched)
	return mini(n, most() - h.hand.size())


## draws_left's matching: card i to a suit with an element to spare, or to a
## suit whose card can move to another (an augmenting path; a few dozen
## cards and 4 suits: instant).
static func _match(i: int, opts: Array, held: Dictionary, by: Dictionary, seen: Dictionary) -> bool:
	for su in opts[i]:
		if seen.has(su):
			continue
		seen[su] = true
		var on: Array = by.get(su, [])
		if on.size() < held[su]:
			on.append(i)
			by[su] = on
			return true
		for k in on.size():
			if _match(on[k], opts, held, by, seen):
				on[k] = i
				return true
	return false


## A card with this element's suit pip from the deck, for 1 of it: `card`
## (the player's pick), or the deck's first.
static func suit_draw(h: Dictionary, s: Dictionary, sym: String, card := "") -> String:
	var suit: String = Data.t("ELEMENT_SUIT").get(sym, "")
	if Catalog.count(s, sym) < 1:
		return "You have no %s." % sym
	if h.hand.size() >= most():
		return "Your hand is full."
	if card != "" and not suit_cards(h, sym, s).has(card):
		return "That card isn't in the deck."
	if card == "":
		card = suit_card(h, sym, s)
	if card == "":
		return "No %s or tier 1 cards left in the deck." % Data.t("ELEMENT_SUIT_LABEL").get(suit, suit)
	s.elements[sym] = Catalog.count(s, sym) - 1
	if s.elements[sym] <= 0:
		s.elements.erase(sym)
	h.deck.erase(card)
	h.hand.append(card)
	if Badges.has(s, "full_charge"):
		h.drawn = h.get("drawn", []) + [card]
	return ""


## The deck's first card with this element's suit pip, else its first tier 1
## card ("" if neither).
static func suit_card(h: Dictionary, sym: String, s := {}) -> String:
	var suit: String = Data.t("ELEMENT_SUIT").get(sym, "")
	for n in h.deck:
		var c = Mat.card(s, n)  # gained icons count
		if c != null and c.pips.has(suit):
			return n
	for n in h.deck:
		var c = Catalog.mat_card(n)
		if c != null and Mat.is_tier1(c):
			return n
	return ""


## Every deck card this element can draw (the draw's picker): its suit's, and
## every tier 1 card whatever its suit (the user, 2026-11-28).
static func suit_cards(h: Dictionary, sym: String, s := {}) -> Array:
	var suit: String = Data.t("ELEMENT_SUIT").get(sym, "")
	return h.deck.filter(func(n): return Mat.card(s, n) != null and (Mat.card(s, n).pips.has(suit) or Mat.is_tier1(Mat.card(s, n))))


## The badges used once a challenge (h.used), and Telescope's look.
const ONCE := ["message_bottle", "dig_deeper", "wishing_star", "second_helping"]
const LOOK := 3  # Telescope's cards
const DIG := 5  # Dig Deeper's


## The cards a badge shows, to take one (Telescope's only to see).
static func badge_cards(h: Dictionary, id: String) -> Array:
	match id:
		"message_bottle": return h.discards
		"dig_deeper": return h.deck.slice(0, DIG)
		"wishing_star": return h.deck
		"telescope": return h.deck.slice(0, LOOK)
	return []


## Can that badge be used now? "" or why not.
static func badge_why(h: Dictionary, s: Dictionary, id: String) -> String:
	if not Badges.has(s, id) or not ONCE.has(id):
		return "You don't have that badge."
	if h.get("used", []).has(id):
		return "Once a challenge."
	if id == "second_helping":
		return "The deck is empty." if h.deck.is_empty() or h.hand.is_empty() else ""
	if h.hand.size() >= most():
		return "Your hand is full."
	return "Nothing to take." if badge_cards(h, id).is_empty() else ""


## Uses a once-a-challenge badge: `card` taken into the hand (Message in a
## Bottle from the discards, Dig Deeper from the next 5, Wishing Star any);
## Second Helping swaps the whole hand. Returns "" or why not.
static func use_badge(h: Dictionary, s: Dictionary, id: String, card := "") -> String:
	var why := badge_why(h, s, id)
	if why != "":
		return why
	if id == "second_helping":  # the hand under the deck, as many new ones
		var n: int = h.hand.size()
		h.deck.append_array(h.hand)
		h.hand = []
		draw(h, n)
	else:
		if not badge_cards(h, id).has(card):
			return "That card can't be taken."
		(h.discards if id == "message_bottle" else h.deck).erase(card)
		h.hand.append(card)
	h.used = h.get("used", []) + [id]
	return ""


## Hibernation: the best card left in the hand waits for the next challenge's.
static func hibernate(h: Dictionary, s: Dictionary) -> void:
	if not Badges.has(s, "hibernation") or h.hand.is_empty():
		return
	var best: Array = h.hand.duplicate()
	best.sort_custom(func(a, b): return Mat.card(s, a).points > Mat.card(s, b).points)
	s.draft.kept = best[0]


## Any card from the deck, for 1 Unknown Element token.
static func pick_draw(h: Dictionary, s: Dictionary, name: String) -> String:
	if int(Util.get_or(s, "emptyElements", 0)) < 1:
		return "You have no Unknown Elements."
	if not h.deck.has(name):
		return "That card isn't in the deck."
	if h.hand.size() >= most():
		return "Your hand is full."
	s.emptyElements = int(s.emptyElements) - 1
	h.deck.erase(name)
	h.hand.append(name)
	if Badges.has(s, "full_charge"):
		h.drawn = h.get("drawn", []) + [name]
	return ""
