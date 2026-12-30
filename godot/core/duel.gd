## Duel Mode (MECHANICS.md "F19"): two players, a display each, and a river of 5 shared cards between them. Three ages, all
## played: age 1's deck is every tier 1 item, 2's every tier 2, 3's every tier 3; a new one clears the displays and what's
## left of the river. A turn is one thing: take a card of the river onto the own display, merge parts there as in Merge
## Mode (DraftMerge), craft an item of an earlier age, break a river card down into a wild element, or finish the capstone.
## Every card a player has taken, merged or crafted stays in their inventory (side.had) for the whole duel: never played
## from it, but a part for any later merge, as often as they like; what's in it can't be made again.
## A card needs its elements (missing()): the display's and those carried over from earlier ages count and aren't spent;
## a wild one stands in for any and is spent. Crafting spends carried ones (pay()) and gives only a part, no points: having
## taken the card in its own age is better.
## Each player has a capstone to finish, for a star: all its parts in the inventory. The player may pin one other item, only
## to be shown its parts.
## A player who can't play onto their display passes; two passes in a row end the age, the higher score wins its stars
## (DUEL's "stars"). The most stars win the duel; as many each: who won the last age.
## A game: {turn: who's on, passes: in a row, over: the age is, age: from 1, last: who won the last one (-1: nobody),
## stars: [YOU's, ROBOT's], offer: [the capstones to choose from; none once chosen], river: [5 names, "": none left],
## deck: [names, the next one last], decks: [the later ages'], sides: [YOU's, ROBOT's]}.
## A side is a small Merge Mode run of its own, so the Display Mat's rules (Mat, DraftMerge) read it as any run; its mana:
## {suit: carried over from earlier ages, wild: n}; cap, capped: its capstone, finished; pin: the other item, "" for none.
class_name Duel

const TIERS := ["MATERIAL", "COMPONENT", "CREATION"]
const RIVER := 5
const STAGE := 3  # Mat.stage()'s: all 8 slots full size
const YOU := 0
const ROBOT := 1


static func fresh() -> Dictionary:
	var decks := TIERS.map(func(tier): return Hand._shuffled(Data.t("MAT_CARDS").filter(func(c): return c.tier == tier).map(func(c): return c.name)))
	var g := {"turn": YOU, "passes": 0, "over": false, "stars": [0, 0], "age": 1, "last": -1, "sides": [_side({"wild": 0}), _side({"wild": 0})],
		"offer": Hand._shuffled(Data.t("DUEL").caps).slice(0, int(Data.t("DUEL").offer)), "decks": decks}
	_deal(g)
	return g


## The next age's deck, its first 5 cards in the river.
static func _deal(g: Dictionary) -> void:
	g.deck = g.decks.pop_front()
	g.river = range(RIVER).map(func(_i): return g.deck.pop_back())


## The player's capstone; the robot gets another.
static func choose(g: Dictionary, cap: String) -> void:
	g.sides[YOU].cap = cap
	g.sides[ROBOT].cap = Hand._shuffled(Data.t("DUEL").caps.filter(func(n): return n != cap))[0]
	g.offer = []


## The players start in turns.
static func next_age(g: Dictionary) -> void:
	g.age = int(g.age) + 1
	g.merge({"turn": YOU if g.age % 2 == 1 else ROBOT, "passes": 0, "over": false, "sides": g.sides.map(_cleared)}, true)
	_deal(g)


static func _cleared(s: Dictionary) -> Dictionary:
	return _side(mana(s), s.had).merged({"cap": s.cap, "capped": s.capped, "pin": s.pin}, true)


static func done(g: Dictionary) -> bool:
	return g.over and int(g.age) >= TIERS.size()


## Who has more stars; as many each: who won the last age (-1: nobody).
static func champion(g: Dictionary) -> int:
	return int(g.last) if g.stars[YOU] == g.stars[ROBOT] else YOU if g.stars[YOU] > g.stars[ROBOT] else ROBOT


static func _side(elements: Dictionary, had := []) -> Dictionary:
	return {"mode": "draft", "visits": 0, "demoStage": STAGE, "items": [], "mat": [], "matPlays": [], "hand": {},
		"draft": {"n": 0, "cap": "", "merges": []}, "mana": elements, "had": had, "cap": "", "capped": false, "pin": ""}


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
	_unpin(on(g))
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


## Merges the player on's parts into this item, or finishes their capstone: their whole turn.
static func merge(g: Dictionary, name: String) -> bool:
	var side := on(g)
	if g.over:
		return false
	if name == side.cap:
		if not can_finish(side):
			return false
		side.capped = true
		g.stars[int(g.turn)] += int(Data.t("DUEL").cap_star)
	elif DraftMerge.merge(side, name):
		side.had = _add(side.had, name)
		_unpin(side)
	else:
		return false
	_next(g)
	return true


## A capstone takes no place on the display, and its parts stay where they are.
static func can_finish(side: Dictionary) -> bool:
	return side.cap != "" and not side.capped and parts(side.cap).all(func(n): return side.had.has(n))


static func parts(name: String) -> Array:
	return Mat.direct_items(Catalog.mat_card(name))


static func _unpin(side: Dictionary) -> void:
	if side.had.has(side.pin):
		side.pin = ""


## The items still to get for the capstone and the pinned item, down to the last part: {item: [how deep, for which]}.
static func wants(side: Dictionary) -> Dictionary:
	var out := {}
	for goal in ["" if side.capped else side.cap, side.pin]:
		var row := [goal] if goal != "" else []
		var deep := 1
		while not row.is_empty():
			var next := []
			for n in row:
				for p in parts(n):
					if not side.had.has(p) and not out.has(p):
						out[p] = [deep, goal]
						next.append(p)
			row = next
			deep += 1
	if side.pin != "" and not out.has(side.pin):
		out[side.pin] = [1, side.pin]
	return out


## What a side can merge, for the player to choose from (DraftMerge.choices()): the capstone first, then what the goals
## want (goal: which), the nearest to them first (the capstone before the pin), then the most points.
static func choices(side: Dictionary) -> Array:
	var want := wants(side)
	var all := DraftMerge.choices(side, {})
	for r in all:
		if want.has(r.name):
			r.goal = want[r.name][1]
	var near := func(r): return 2 * want[r.name][0] + int(r.goal != side.cap) if r.has("goal") else 99
	all = Util.stable_sort(all, func(a, b): return near.call(a) - near.call(b))
	return ([{"name": side.cap, "items": parts(side.cap), "fits": true, "goal": side.cap}] if can_finish(side) else []) + all


## An item of an earlier age, not in the inventory.
static func craftable(g: Dictionary, name: String) -> bool:
	return TIERS.find(Catalog.mat_card(name).tier) in range(int(g.age) - 1) and not on(g).had.has(name)


## Every item of the earlier ages this side doesn't have: what its goals want first (the nearest to them), then the most points.
static func missed(g: Dictionary, who: int) -> Array:
	var side: Dictionary = g.sides[who]
	var want := wants(side)
	var cards: Array = Data.t("MAT_CARDS").filter(func(c): return TIERS.find(c.tier) in range(int(g.age) - 1) and not side.had.has(c.name))
	cards = Util.stable_sort(cards, func(a, b): return int(b.points - a.points))
	return Util.stable_sort(cards.map(func(c): return c.name), func(a, b): return want.get(a, [99])[0] - want.get(b, [99])[0])


## What crafting it costs: the elements printed on it, then any others (ANY), up to its tier's number.
static func price(name: String) -> Array:
	var card: Dictionary = Catalog.mat_card(name)
	var out: Array = card.pips.duplicate()
	while out.size() < int(Data.t("DUEL").craft[card.tier]):
		out.append(DraftPay.ANY)
	return out


## The carried elements that pay for it: a printed one its own, any other the one there are most of; a wild one only where
## there's no other. []: it can't be paid.
static func pay(side: Dictionary, name: String) -> Array:
	var left: Dictionary = side.mana.duplicate()
	var out := []
	for su in price(name):
		var from: String = su
		if su == DraftPay.ANY:
			var held: Array = left.keys().filter(func(k): return k != "wild")
			held.sort_custom(func(a, b): return left[a] > left[b])
			from = held[0] if not held.is_empty() else "wild"
		if int(left.get(from, 0)) < 1:
			from = "wild"
		if int(left.get(from, 0)) < 1:
			return []
		left[from] = int(left[from]) - 1
		out.append(from)
	return out


## As breaking down: not with a full display.
static func can_craft(g: Dictionary, name: String) -> bool:
	return craftable(g, name) and can_break(g) and not pay(on(g), name).is_empty()


## An item of an earlier age into the inventory, for elements: the player on's whole turn.
static func craft(g: Dictionary, name: String) -> bool:
	if not can_craft(g, name):
		return false
	var side := on(g)
	for su in pay(side, name):
		side.mana[su] = int(side.mana[su]) - 1
	side.had = _add(side.had, name)
	_unpin(side)
	_next(g)
	return true


static func pass_turn(g: Dictionary) -> void:
	g.passes = int(g.passes) + 1
	g.turn = 1 - int(g.turn)
	if g.passes >= 2:
		g.over = true
		g.last = winner(g)
		if g.last >= 0:
			g.stars[g.last] += int(Data.t("DUEL").stars[int(g.age) - 1])


## Whose display scores more (-1: a tie, nobody's age).
static func winner(g: Dictionary) -> int:
	var a := roundi(score(g.sides[YOU]).total)
	var b := roundi(score(g.sides[ROBOT]).total)
	return -1 if a == b else YOU if a > b else ROBOT


## Is there anything the player on can do?
static func can_act(g: Dictionary) -> bool:
	return can_break(g) or can_finish(on(g)) or DraftMerge.options(on(g)).any(func(r): return r.fits)


const BASE := 40.0  # what an element it doesn't have is worth to the robot
const WILD := 10.0  # what spending a wild one costs it
const GOAL := 60.0  # a part of its capstone; a part of a part: half, and so on


## The robot's next step: {merge: item}, {take: which}, {craft: item}, {break: which} or {} (pass). It finishes its
## capstone, merges what adds points, a new element or a part of it, else takes the card worth the most to it, or crafts a
## part worth more. A card one wild element short that adds over twice as much is worth
## breaking down the card it wants least. It never looks at the other display.
static func robot_step(g: Dictionary) -> Dictionary:
	var side := on(g)
	if can_finish(side):
		return {"merge": side.cap}
	var merges := _worths(side)
	if not merges.is_empty() and merges[0].worth > 0:
		return {"merge": merges[0].name}
	var cards := range(RIVER).filter(func(i): return has_room(side, card(g, i))).map(func(i): return {"i": i, "worth": _worth(side, card(g, i)), "short": missing(side, card(g, i)).size() - int(side.mana.wild)})
	cards.sort_custom(func(a, b): return a.worth > b.worth)
	var can := cards.filter(func(c): return c.short <= 0)
	var crafts := wants(side).keys().filter(func(n): return can_craft(g, n)).map(func(n): return {"name": n, "worth": _want(side, n)})
	crafts.sort_custom(func(a, b): return a.worth > b.worth)
	if not crafts.is_empty() and (can.is_empty() or crafts[0].worth > can[0].worth):
		return {"craft": crafts[0].name}
	var soon := cards.filter(func(c): return c.short == 1)
	if cards.is_empty() or not can.is_empty() and (soon.is_empty() or soon[0].worth <= 2 * can[0].worth):
		return {} if can.is_empty() else {"take": can[0].i}
	return {"break": cards[-1].i if cards.size() > 1 else range(RIVER).filter(func(i): return card(g, i) != "")[0]}


## What a river card adds for the robot: points, what could be merged then, a share of the recipes it's a part of.
static func _worth(side: Dictionary, name: String) -> float:
	var t := _with(side, name)
	var then := _worths(t)
	return score(t).total - score(side).total + (maxf(0, then[0].worth) if not then.is_empty() else 0.0) + _hope(side, name) + _want(side, name) - WILD * missing(side, name).size()


## What a side can merge now, each with its worth to the robot, the best first.
static func _worths(side: Dictionary) -> Array:
	var out := DraftMerge.choices(side, {}).filter(func(r): return r.fits).map(func(r):
		return r.merged({"worth": r.gain + BASE * missing(side, r.name).size() + _want(side, r.name)}))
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


static func _want(side: Dictionary, name: String) -> float:
	var want := wants(side)
	return GOAL / pow(2, want[name][0] - 1) if want.has(name) else 0.0
