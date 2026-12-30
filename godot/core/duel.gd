## Duel Mode (MECHANICS.md "F19"): two players, a display each, and a river of 5 shared cards between them, filled from
## one deck: every item once, tier 1 first, then 2, then 3. A turn is one thing: take a card of the river onto the own
## display, merge parts there as in Merge Mode (DraftMerge), or break a river card down into a wild element. Every card a
## player has taken or made stays in their inventory (side.had) for the whole duel: never played from it, but a part for
## any later merge, as often as they like; what's in it can't be made again.
## A card needs its elements (missing()): the display's and those carried over from earlier rounds count and aren't spent;
## a wild one stands in for any and is spent. No capstones, no challenges, no growing.
## A player who can't play onto their display passes; two passes in a row end the round, the higher score wins it. The next
## one clears the displays, but the river, the deck and each player's elements go on. The first to win WINS rounds wins the
## duel; it's over too once the deck has run out.
## A game: {turn: who's on, passes: in a row, over: the round is, river: [5 names, "": none left], deck: [names, the next
## one last], sides: [YOU's, ROBOT's], wins: [YOU's, ROBOT's], round: from 1}.
## A side is a small Merge Mode run of its own, so the Display Mat's rules (Mat, DraftMerge) read it as any run; its mana:
## {suit: carried over from earlier rounds, wild: n}.
class_name Duel

const TIERS := ["MATERIAL", "COMPONENT", "CREATION"]
const RIVER := 5
const STAGE := 3  # Mat.stage()'s: all 8 slots full size
const WINS := 2
const YOU := 0
const ROBOT := 1


static func fresh() -> Dictionary:
	var deck := []
	for tier in TIERS:
		deck += Hand._shuffled(Data.t("MAT_CARDS").filter(func(c): return c.tier == tier).map(func(c): return c.name))
	deck.reverse()
	return {"turn": YOU, "passes": 0, "over": false, "wins": [0, 0], "round": 1, "sides": [_side({"wild": 0}), _side({"wild": 0})],
		"river": range(RIVER).map(func(_i): return deck.pop_back()), "deck": deck}


## The players start in turns.
static func next_round(g: Dictionary) -> void:
	g.round = int(g.round) + 1
	g.merge({"turn": YOU if g.round % 2 == 1 else ROBOT, "passes": 0, "over": false, "sides": g.sides.map(func(s): return _side(mana(s), s.had))}, true)


static func done(g: Dictionary) -> bool:
	return g.over and (g.deck.is_empty() or g.wins.any(func(n): return n >= WINS))


## Who won more rounds (-1: as many each).
static func champion(g: Dictionary) -> int:
	return -1 if g.wins[YOU] == g.wins[ROBOT] else YOU if g.wins[YOU] > g.wins[ROBOT] else ROBOT


static func _side(elements: Dictionary, had := []) -> Dictionary:
	return {"mode": "draft", "visits": 0, "demoStage": STAGE, "items": [], "mat": [], "matPlays": [], "hand": {},
		"draft": {"n": 0, "cap": "", "merges": []}, "mana": elements, "had": had}


## All the elements a side has: carried over and on its display.
static func mana(side: Dictionary) -> Dictionary:
	var out: Dictionary = side.mana.duplicate()
	for c in Mat.on_mat(side):
		for su in c.pips:
			out[su] = int(out.get(su, 0)) + 1
	return out


static func on(g: Dictionary) -> Dictionary:
	return g.sides[int(g.turn)]


static func score(side: Dictionary) -> Dictionary:
	return Mat.score(Mat.on_mat(side), side, {})


## The river's i-th card ("": the deck is used up).
static func card(g: Dictionary, i: int) -> String:
	return g.river[i]


## The side with this card on its display, a copy.
static func _with(side: Dictionary, name: String) -> Dictionary:
	return side.merged({"mat": side.mat + [name], "matPlays": side.matPlays + [[name]], "had": _add(side.had, name)}, true)


static func _add(had: Array, name: String) -> Array:
	return had if had.has(name) else had + [name]


## The elements on this card that the side doesn't have, one for each short; a wild one may stand in.
static func missing(side: Dictionary, name: String) -> Array:
	var has := mana(side)
	var out := []
	for su in Catalog.mat_card(name).pips:
		has[su] = int(has.get(su, 0)) - 1
		if has[su] < 0:
			out.append(su)
	return out


## Is there a place for it on the display, its elements aside?
static func has_room(side: Dictionary, name: String) -> bool:
	return name != "" and not side.mat.has(name) and Mat.fits(Mat.on_mat(_with(side, name)), STAGE, Mat.mods(side))


static func can_take(side: Dictionary, name: String) -> bool:
	return has_room(side, name) and missing(side, name).size() <= int(side.mana.wild)


## Would taking it make something new to merge?
static func opens(side: Dictionary, name: String) -> bool:
	var t := _with(side, name)
	var had := DraftMerge.options(side).map(func(r): return r.name)
	return DraftMerge.options(t).any(func(r): return r.fits and not had.has(r.name))


static func take(g: Dictionary, i: int) -> bool:
	var name := card(g, i)
	var side := on(g)
	if g.over or not can_take(side, name):
		return false
	var wild := int(side.mana.wild) - missing(side, name).size()
	g.sides[int(g.turn)] = _with(side, name).merged({"mana": side.mana.merged({"wild": wild}, true)}, true)
	_leaves(g, i)
	return true


## Only while the display still has room for a river card: a full one can't go on gathering.
static func can_break(g: Dictionary) -> bool:
	return not g.over and g.river.any(func(n): return has_room(on(g), n))


## The river's i-th card is gone, a wild element for the player on: their whole turn.
static func break_down(g: Dictionary, i: int) -> bool:
	if card(g, i) == "" or not can_break(g):
		return false
	var side := on(g)
	side.mana.wild = int(side.mana.wild) + 1
	_leaves(g, i)
	return true


static func _leaves(g: Dictionary, i: int) -> void:
	g.river[i] = "" if g.deck.is_empty() else g.deck.pop_back()
	_next(g)


static func _next(g: Dictionary) -> void:
	g.passes = 0
	g.turn = 1 - int(g.turn)


## Merges the player on's parts into this item: their whole turn.
static func merge(g: Dictionary, name: String) -> bool:
	var side := on(g)
	if g.over or not DraftMerge.merge(side, name):
		return false
	side.had = _add(side.had, name)
	_next(g)
	return true


static func pass_turn(g: Dictionary) -> void:
	g.passes = int(g.passes) + 1
	g.turn = 1 - int(g.turn)
	if g.passes >= 2:
		g.over = true
		var best := winner(g)
		if best >= 0:
			g.wins[best] += 1


## Whose display scores more (-1: a tie, nobody's round).
static func winner(g: Dictionary) -> int:
	var a := roundi(score(g.sides[YOU]).total)
	var b := roundi(score(g.sides[ROBOT]).total)
	return -1 if a == b else YOU if a > b else ROBOT


## Is there anything the player on can do?
static func can_act(g: Dictionary) -> bool:
	return can_break(g) or DraftMerge.options(on(g)).any(func(r): return r.fits)


const BASE := 40.0  # what an element it doesn't have is worth to the robot
const WILD := 10.0  # what spending a wild one costs it


## The robot's next step: {merge: item}, {take: which}, {break: which} or {} (pass). It merges what adds points or a new
## element, else takes the card worth the most to it. A card one wild element short that adds over twice as much is worth
## breaking down the card it wants least. It never looks at the other display.
static func robot_step(g: Dictionary) -> Dictionary:
	var side := on(g)
	var merges := _worths(side)
	if not merges.is_empty() and merges[0].worth > 0:
		return {"merge": merges[0].name}
	var cards := range(RIVER).filter(func(i): return has_room(side, card(g, i))).map(func(i): return {"i": i, "worth": _worth(side, card(g, i)), "short": missing(side, card(g, i)).size() - int(side.mana.wild)})
	cards.sort_custom(func(a, b): return a.worth > b.worth)
	var can := cards.filter(func(c): return c.short <= 0)
	var soon := cards.filter(func(c): return c.short == 1)
	if cards.is_empty() or not can.is_empty() and (soon.is_empty() or soon[0].worth <= 2 * can[0].worth):
		return {} if can.is_empty() else {"take": can[0].i}
	return {"break": cards[-1].i if cards.size() > 1 else range(RIVER).filter(func(i): return card(g, i) != "")[0]}


## What a river card adds for the robot: points, what could be merged then, a share of the recipes it's a part of.
static func _worth(side: Dictionary, name: String) -> float:
	var t := _with(side, name)
	var then := _worths(t)
	return score(t).total - score(side).total + (maxf(0, then[0].worth) if not then.is_empty() else 0.0) + _hope(side, name) - WILD * missing(side, name).size()


## What a side can merge now, each with its worth to the robot, the best first.
static func _worths(side: Dictionary) -> Array:
	var out := DraftMerge.choices(side, {}).filter(func(r): return r.fits).map(func(r):
		return r.merged({"worth": r.gain + BASE * missing(side, r.name).size()}))
	out.sort_custom(func(a, b): return a.worth > b.worth)
	return out


## The points of the recipes this card and the inventory's have parts of, by how much of each would be there.
static func _hope(side: Dictionary, name: String) -> float:
	var out := 0.0
	for c in Data.t("MAT_CARDS"):
		var parts := Mat.direct_items(c)
		var there := parts.filter(func(n): return side.had.has(n)).size()
		if there > 0 and parts.has(name) and not Mat.is_capstone(c) and not side.had.has(c.name):
			out += c.points * (there + 1.0) / parts.size()
	return out
