## Merge Duel (MECHANICS.md "F19"): two players, a display each, and a river of 5 shared cards between them. A turn is one
## thing: take a card of the river onto the own display, or merge parts there as in Merge Mode (DraftMerge). A taken
## card's gap is filled from its tier's deck: 2 slots are tier 1, 2 are tier 2, 1 is tier 3 (SLOTS). A card needs its
## elements on the display already (missing()); they aren't spent. Merged parts go back into their decks, or tier 1 would
## run out before the displays are full. No capstones, no challenges, no growing.
## A player who can do nothing (a full display) passes; two passes in a row end the round, the higher score wins it. The
## next one starts with everything cleared away. The first to win WINS rounds wins the duel.
## A game: {turn: who's on, passes: in a row, over: the round is, river: [5 names, "": none left], decks: [a tier's names,
## the last on top], sides: [YOU's, ROBOT's], wins: [YOU's, ROBOT's], round: from 1}.
## A side is a small Merge Mode run of its own, so the Display Mat's rules (Mat, DraftMerge) read it as any run.
class_name Duel

const TIERS := ["MATERIAL", "COMPONENT", "CREATION"]
const SLOTS := [0, 0, 1, 1, 2]  # each river slot's tier
const RIVER := 5
const STAGE := 3  # Mat.stage()'s: all 8 slots full size
const WINS := 2
const YOU := 0
const ROBOT := 1


static func fresh() -> Dictionary:
	return _deal(YOU).merged({"wins": [0, 0], "round": 1})


## The players start in turns.
static func next_round(g: Dictionary) -> void:
	g.round = int(g.round) + 1
	g.merge(_deal(YOU if g.round % 2 == 1 else ROBOT), true)


static func done(g: Dictionary) -> bool:
	return g.wins.any(func(n): return n >= WINS)


static func _deal(first: int) -> Dictionary:
	var decks := TIERS.map(func(tier): return Hand._shuffled(Data.t("MAT_CARDS").filter(func(c): return c.tier == tier).map(func(c): return c.name)))
	return {"turn": first, "passes": 0, "over": false, "sides": [_side(), _side()],
		"river": SLOTS.map(func(t): return decks[t].pop_back()), "decks": decks}


static func _side() -> Dictionary:
	return {"mode": "draft", "visits": 0, "demoStage": STAGE, "items": [], "mat": [], "matPlays": [], "hand": {},
		"draft": {"n": 0, "cap": "", "merges": []}}


static func on(g: Dictionary) -> Dictionary:
	return g.sides[int(g.turn)]


static func score(side: Dictionary) -> Dictionary:
	return Mat.score(Mat.on_mat(side), side, {})


## The river's i-th card ("": its deck is used up).
static func card(g: Dictionary, i: int) -> String:
	return g.river[i]


## The side with this card on its display, a copy.
static func _with(side: Dictionary, name: String) -> Dictionary:
	return side.merged({"mat": side.mat + [name], "matPlays": side.matPlays + [[name]]}, true)


## The elements on this card that the display's cards don't have, one for each short.
static func missing(side: Dictionary, name: String) -> Array:
	var left: Array = Catalog.mat_card(name).pips.duplicate()
	for c in Mat.on_mat(side):
		for su in c.pips:
			left.erase(su)
	return left


static func can_take(side: Dictionary, name: String) -> bool:
	return name != "" and not side.mat.has(name) and missing(side, name).is_empty() and Mat.fits(Mat.on_mat(_with(side, name)), STAGE, Mat.mods(side))


## What taking it would do: {gain: to the score, merges: it makes something new to merge}.
static func preview(side: Dictionary, name: String) -> Dictionary:
	var t := _with(side, name)
	var had := DraftMerge.options(side).map(func(r): return r.name)
	return {"gain": roundi(score(t).total - score(side).total), "merges": DraftMerge.options(t).any(func(r): return r.fits and not had.has(r.name))}


static func take(g: Dictionary, i: int) -> bool:
	var name := card(g, i)
	if g.over or not can_take(on(g), name):
		return false
	g.sides[int(g.turn)] = _with(on(g), name)
	var deck: Array = g.decks[SLOTS[i]]
	g.river[i] = "" if deck.is_empty() else deck.pop_back()
	g.passes = 0
	g.turn = 1 - int(g.turn)
	return true


## Merges the player on's parts into this item: their whole turn. The parts go back into their decks, but one that was
## itself merged: its own card is still out there.
static func merge(g: Dictionary, name: String) -> bool:
	var side := on(g)
	var made := DraftMerge.made(side)
	if g.over or not DraftMerge.merge(side, name):
		return false
	for p in side.draft.merges[-1].parts:
		if not made.has(p):
			var deck: Array = g.decks[TIERS.find(Catalog.mat_card(p).tier)]
			deck.insert(int(Rng.next() * (deck.size() + 1)), p)
	for i in RIVER:
		if g.river[i] == "" and not g.decks[SLOTS[i]].is_empty():
			g.river[i] = g.decks[SLOTS[i]].pop_back()
	g.passes = 0
	g.turn = 1 - int(g.turn)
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
	return DraftMerge.options(on(g)).any(func(r): return r.fits) or range(RIVER).any(func(i): return can_take(on(g), card(g, i)))


const BASE := 40.0  # what an element new to its display is worth to the robot


## The robot's next step: {merge: item}, {take: which} or {} (pass). It merges what adds points or a new element, else takes
## the card worth the most: its points now, what could be merged then, and a share of the recipes it's a part of. It never
## looks at the other display.
static func robot_step(g: Dictionary) -> Dictionary:
	var side := on(g)
	var merges := _worths(side)
	if not merges.is_empty() and merges[0].worth > 0:
		return {"merge": merges[0].name}
	var best := {}
	var most := -INF
	for i in RIVER:
		var name := card(g, i)
		if not can_take(side, name):
			continue
		var t := _with(side, name)
		var then := _worths(t)
		var worth: float = score(t).total + (maxf(0, then[0].worth) if not then.is_empty() else 0.0) + _hope(side, name)
		if worth > most:
			most = worth
			best = {"take": i}
	return best


## What a side can merge now, each with its worth to the robot, the best first.
static func _worths(side: Dictionary) -> Array:
	var out := DraftMerge.choices(side, {}).filter(func(r): return r.fits).map(func(r):
		return r.merged({"worth": r.gain + BASE * missing(side, r.name).size()}))
	out.sort_custom(func(a, b): return a.worth > b.worth)
	return out


## The points of the recipes this card and the display's have parts of, by how much of each would be there.
static func _hope(side: Dictionary, name: String) -> float:
	var out := 0.0
	for c in Data.t("MAT_CARDS"):
		var parts := Mat.direct_items(c)
		var there := parts.filter(func(n): return side.mat.has(n)).size()
		if there > 0 and parts.has(name) and not Mat.is_capstone(c) and not side.mat.has(c.name):
			out += c.points * (there + 1.0) / parts.size()
	return out
