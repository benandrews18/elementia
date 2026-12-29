## Card playing at a Display Mat check (PLAN.md step 14, "the check
## reworked", the user 2026-11-23). The mat clears when the hand is dealt.
## The deck is every owned mat card (Classic: at most DECK_MAX, the player's choice): the cards crafted since the last check
## first (the fresh side deck), then the rest, each part shuffled. A hand of
## HAND_START. A play is any number of picked hand cards, packed onto the mat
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
## under it, each shuffled (Rng, so tests can feed it); deal HAND_START.
static func deal(s: Dictionary) -> Dictionary:
	DraftCaps.begin(s)
	s.mat = []
	s.matPlays = []
	if DraftMerge.on(s):
		s.draft.merges = []
	var pool := deck_of(s)
	if limited(s):
		s.deckPick = pool.duplicate()
	var fresh := fresh_cards(s).filter(func(n): return pool.has(n))
	var rest: Array = pool.filter(func(n): return not fresh.has(n))
	var h := {"deck": _shuffled(fresh) + _shuffled(rest), "hand": [], "discards": [], "fresh": fresh,
		"tosses": discards(s), "pulls": int(Data.t("DRAFT_DRAWS")) + Badges.count(s, "steady_hands") + DraftCaps.draws(s)}  # Steady Hands: +1 each (the user, 2026-12-20)
	if Badges.has(s, "wishing_star") and not h.deck.is_empty():  # the highest card in the first hand (the user, 2026-12-14)
		var best: String = h.deck.reduce(func(a, n): return n if Mat.card(s, n).points > Mat.card(s, a).points else a)
		h.deck.erase(best)
		h.deck.push_front(best)
	var flood: bool = DraftStations.rule(s) == "flood"
	if flood:  # Flood: its cards in the first hand ("Flood", "Flood 2"), ...
		for i in range(FLOOD_HAND, 0, -1):
			h.deck.push_front("Flood" if i == 1 else "Flood %d" % i)
	var kept = Util.get_or(s.get("draft", {}), "kept", [])  # Message in a Bottle's and Hibernation's, from the last challenge
	for n in kept if kept is Array else [kept]:  # an older save: one name
		if h.deck.has(n):
			h.deck.erase(n)
			h.hand.append(n)
	if s.has("draft"):
		s.draft.erase("kept")
	draw(h, start() + 2 * Badges.count(s, "high_tide") - int(Util.get_or(s.get("draft", {}), "dock", 0)) - h.hand.size())  # Space Dock: 1 fewer each  # never past the most (draw())
	if flood:  # ... and shuffled into the rest of the deck
		for i in FLOOD_DECK:
			h.deck.insert(int(floor(Rng.next() * (h.deck.size() + 1))), "Flood %d" % (FLOOD_HAND + 1 + i))
	if Badges.has(s, "savings_bank"):  # the elements held as it starts
		h.bank = s.get("elements", {}).values().reduce(func(a, n): return a + int(n), 0)
	if Badges.has(s, "shooting_star") and not (h.hand + h.deck).is_empty():  # its x3 card, this challenge
		h.star = Rng.pick(h.hand + h.deck)
	return h


## The owned cards that can be in a deck: never a capstone (beside the mat).
static func cards_owned(s: Dictionary) -> Array:
	return s.items.filter(func(n): return Catalog.mat_card(n) != null and not Mat.is_capstone(Catalog.mat_card(n)))


## Those made since the last challenge.
static func fresh_cards(s: Dictionary) -> Array:
	var owned := cards_owned(s)
	var out: Array = []
	for v in Util.get_or(s, "visitLog", []).slice(maxi(0, int(s.visits) - int(Data.t("MAT_CHECK_EVERY"))), int(s.visits)):
		for n in v.items:
			if owned.has(n) and not out.has(n):
				out.append(n)
	return out


## Classic, Hard and Zen: a deck holds DECK_MAX cards; the Challenge Test, every one.
static func limited(s: Dictionary) -> bool:
	return DraftCaps.classic(s) and not s.get("wholeDeck", false)


## More cards than a deck holds: the player chooses (DeckPick).
static func must_choose(s: Dictionary) -> bool:
	return limited(s) and cards_owned(s).size() > int(Data.t("DECK_MAX"))


## The deck of the next challenge: every card, or with too many the last deck's (s.deckPick),
## its free places going to the cards of the most points.
static func deck_of(s: Dictionary) -> Array:
	var owned := cards_owned(s)
	if not must_choose(s):
		return owned
	var most := int(Data.t("DECK_MAX"))
	var last: Array = Util.get_or(s, "deckPick", [])
	var out: Array = owned.filter(func(n): return last.has(n)).slice(0, most)
	var more: Array = owned.filter(func(n): return not out.has(n))
	more = Util.stable_sort(more, func(a, b): return int(Mat.card(s, b).points - Mat.card(s, a).points))
	return out + more.slice(0, most - out.size())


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


## The mat with `names` added, or why they don't fit.
static func _after(s: Dictionary, names: Array) -> Variant:
	if names.any(Catalog.is_flood):
		return "Flood cards can't be played: discard them."
	if DraftMerge.on(s) and names.any(s.mat.has):  # merged there already
		return "It's already on the mat."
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
	s.matPlays = Util.get_or(s, "matPlays", []) + [names.duplicate()]
	for n in names:
		h.hand.erase(n)
		if Util.get_or(s, "marks", {}).get(n, "") == "asteroid_mine":  # a galactic pack's: its elements back
			for su in Mat.card(s, n).pips:
				Draft.give_element(s, su)
	var lost := _shuffled(h.hand).slice(0, SHORT_CIRCUIT) if DraftStations.rule(s) == "shortCircuit" else []  # of the cards held, never a new one unseen
	_toss(h, lost, s)
	draw(h, names.size() + lost.size())
	return ""


const SHORT_CIRCUIT := 2  # The Power Plant's rule: cards each play discards
const FLOOD_HAND := 2  # The Ocean's rule: Flood cards in the first hand
const FLOOD_DECK := 3  # and shuffled into the deck


static func _toss(h: Dictionary, names: Array, s: Dictionary) -> void:
	var under := Badges.has(s, "wormhole")
	for n in names:
		h.hand.erase(n)
		if under:
			h.deck.append(n)
		else:
			h.discards.append(n)
	if Badges.has(s, "mulch"):
		mulch(s, names)
	h.thrown = int(h.get("thrown", 0)) + names.size()  # Treasure Chest counts every card discarded
	h.tossed = h.get("tossed", []) + names  # Message in a Bottle looks at them


## Mulch: the deck's cards discarded are Forest cards too, for good (s.homes).
static func mulch(s: Dictionary, names: Array) -> void:
	const FOREST := "Old Growth Forest"
	s.homes = Util.get_or(s, "homes", {})
	for n in names:
		if s.items.has(n) and Mat.card(s, n) != null and not Mat.card(s, n).stations.has(FOREST):
			s.homes[n] = s.homes.get(n, []) + [FOREST]


## Discards a challenge: Draft & Craft 1, +1 for each Low Tide (the user, 2026-12-20; was 3, +2), +1 with Ecosystem; none with Overload.
static func discards(s: Dictionary) -> int:
	if Badges.has(s, "overload"):
		return 0
	if Draft.on(s):
		return int(Data.t("DRAFT_DISCARDS")) + Badges.count(s, "low_tide") + DraftCaps.discards(s)
	return int(Data.t("HAND_DISCARDS")) + 2 * Badges.count(s, "low_tide") + DraftCaps.discards(s)


## Element draws left this challenge: Draft & Craft one (the user, 2026-12-20); elsewhere no limit (-1).
static func pulls(h: Dictionary, s: Dictionary) -> int:
	return int(h.get("pulls", 1)) if Draft.on(s) else -1


static func _pulled(h: Dictionary, s: Dictionary) -> void:
	if Draft.on(s):
		h.pulls = pulls(h, s) - 1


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


## Is the check over? Nothing in the hand or the deck fits on the mat (Merge Mode: nor can anything be merged).
static func mat_full(h: Dictionary, s: Dictionary) -> bool:
	return not DraftMerge.waits(s) and not (h.hand + h.deck).any(func(n): return _after(s, [n]) is Array)


## Discards any number of hand cards at once, for one discard; with
## Wormhole they go under the deck, not out; with Dig Deeper 1 more is drawn.
static func discard(h: Dictionary, names: Array, s := {}) -> String:
	if names.is_empty() or not names.all(func(n): return h.hand.has(n)):
		return "That card isn't in your hand."
	if h.tosses <= 0:
		return "No discards left this challenge."
	_toss(h, names, s)
	h.tosses -= 1
	draw(h, names.size() + 2 * Badges.count(s, "dig_deeper"))  # 2 each (the user, 2026-12-20; was 1)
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
		opts.append([] if c == null else held.keys() if Mat.is_tier1(c) and not Draft.on(s) else c.pips.filter(func(su): return held.has(su)))
	var by := {}  # suit -> the cards it's matched to
	var matched := 0
	for i in opts.size():
		if _match(i, opts, held, by, {}):
			matched += 1
	var n := matched + mini(int(Util.get_or(s, "emptyElements", 0)), h.deck.size() - matched)
	if pulls(h, s) >= 0:
		n = mini(n, pulls(h, s))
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
	if pulls(h, s) == 0:
		return "You've drawn this challenge."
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
	_pulled(h, s)
	return ""


## The deck's first card with this element's suit pip, else its first tier 1
## card ("" if neither). Draft & Craft: one of its suit's at random (the user, 2026-12-14); none
## left, a tier 1 card at random (the user, 2026-12-18).
static func suit_card(h: Dictionary, sym: String, s := {}) -> String:
	if Draft.on(s):
		var some := suit_cards(h, sym, s)
		if some.is_empty():
			some = h.deck.filter(func(n): return Mat.card(s, n) != null and Mat.is_tier1(Mat.card(s, n)))
		return "" if some.is_empty() else Rng.pick(some)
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
	var t1 := not Draft.on(s)  # Draft & Craft: tier 1 cards only by "?" or a capstone's button
	return h.deck.filter(func(n): return Mat.card(s, n) != null and (Mat.card(s, n).pips.has(suit) or t1 and Mat.is_tier1(Mat.card(s, n))))


## The cards drawn first next challenge (the user, 2026-12-16): Message in a
## Bottle's, the best left in the hand; Hibernation's, the best in the discard pile.
static func hibernate(h: Dictionary, s: Dictionary) -> void:
	var kept := []
	for pair in [["message_bottle", h.hand], ["hibernation", h.discards]]:
		var from: Array = pair[1].filter(func(n): return n is String and not kept.has(n) and Mat.card(s, n) != null)
		if Badges.has(s, pair[0]) and not from.is_empty():
			from.sort_custom(func(a, b): return Mat.card(s, a).points > Mat.card(s, b).points)
			kept.append(from[0])
	if not kept.is_empty():
		s.draft.kept = kept


## Any card from the deck, for 1 Unknown Element token.
static func pick_draw(h: Dictionary, s: Dictionary, name: String) -> String:
	if pulls(h, s) == 0:
		return "You've drawn this challenge."
	if int(Util.get_or(s, "emptyElements", 0)) < 1:
		return "You have no Unknown Elements."
	if not h.deck.has(name):
		return "That card isn't in the deck."
	if h.hand.size() >= most():
		return "Your hand is full."
	s.emptyElements = int(s.emptyElements) - 1
	h.deck.erase(name)
	h.hand.append(name)
	_pulled(h, s)
	return ""
