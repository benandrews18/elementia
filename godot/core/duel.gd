## Merge Duel (MECHANICS.md "F19"): two players, a display each, and a river of 5 shared cards between them. On their turn
## a player takes one card of the river onto their display, and the deck fills the gap. The deck goes by tier: all of
## tier 1 first, then 2, then 3, each shuffled. Parts are merged as in Merge
## Mode (DraftMerge), any number of times a turn. No capstones, no challenges, no growing. A player who can do nothing
## passes; two passes in a row end the game, the higher score wins.
## A game: {turn: who's on, passes: in a row, over, river: [5 names, "": none left], deck: [names, the last on top], sides: [YOU's, ROBOT's]}.
## A side is a small Merge Mode run of its own, so the Display Mat's rules (Mat, DraftMerge) read it as any run.
class_name Duel

const RIVER := 5
const STAGE := 3  # Mat.stage()'s: all 8 slots full size
const YOU := 0
const ROBOT := 1


static func fresh() -> Dictionary:
	var deck := []
	for tier in ["CREATION", "COMPONENT", "MATERIAL"]:  # drawn from the end
		deck += Hand._shuffled(Data.t("MAT_CARDS").filter(func(c): return c.tier == tier).map(func(c): return c.name))
	return {"turn": YOU, "passes": 0, "over": false, "sides": [_side(), _side()],
		"river": range(RIVER).map(func(_i): return deck.pop_back()), "deck": deck}


static func _side() -> Dictionary:
	return {"mode": "draft", "visits": 0, "demoStage": STAGE, "items": [], "mat": [], "matPlays": [], "hand": {},
		"draft": {"n": 0, "cap": "", "merges": []}}


static func on(g: Dictionary) -> Dictionary:
	return g.sides[int(g.turn)]


static func score(side: Dictionary) -> Dictionary:
	return Mat.score(Mat.on_mat(side), side, {})


## The river's i-th card ("": the deck is used up).
static func card(g: Dictionary, i: int) -> String:
	return g.river[i]


## The side with this card on its display, a copy.
static func _with(side: Dictionary, name: String) -> Dictionary:
	return side.merged({"mat": side.mat + [name], "matPlays": side.matPlays + [[name]]}, true)


static func can_take(side: Dictionary, name: String) -> bool:
	return name != "" and not side.mat.has(name) and Mat.fits(Mat.on_mat(_with(side, name)), STAGE, Mat.mods(side))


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
	g.river[i] = "" if g.deck.is_empty() else g.deck.pop_back()
	g.passes = 0
	g.turn = 1 - int(g.turn)
	return true


static func pass_turn(g: Dictionary) -> void:
	g.passes = int(g.passes) + 1
	g.over = g.passes >= 2
	g.turn = 1 - int(g.turn)


## Is there anything the player on can do?
static func can_act(g: Dictionary) -> bool:
	return DraftMerge.waits(on(g)) or range(RIVER).any(func(i): return can_take(on(g), card(g, i)))


## The robot's next step: {merge: item}, {take: which} or {} (pass). It merges what adds points, else takes the card worth
## the most now, with what it could merge then and a share of the recipes it's a part of. It never looks at the other display.
static func robot_step(g: Dictionary) -> Dictionary:
	var side := on(g)
	for r in DraftMerge.choices(side, {}):
		if r.fits and r.gain > 0:
			return {"merge": r.name}
	var best := {}
	var most := -INF
	for i in RIVER:
		var name := card(g, i)
		if not can_take(side, name):
			continue
		var t := _with(side, name)
		var merges := DraftMerge.choices(t, {}).filter(func(r): return r.fits).map(func(r): return float(r.gain))
		var worth: float = score(t).total + maxf(0, merges.max() if not merges.is_empty() else 0.0) + _hope(side, name)
		if worth > most:
			most = worth
			best = {"take": i}
	return best


## The points of the recipes this card and the display's have parts of, by how much of each would be there.
static func _hope(side: Dictionary, name: String) -> float:
	var out := 0.0
	for c in Data.t("MAT_CARDS"):
		var parts := Mat.direct_items(c)
		var there := parts.filter(func(n): return side.mat.has(n)).size()
		if there > 0 and parts.has(name) and not Mat.is_capstone(c) and not side.mat.has(c.name):
			out += c.points * (there + 1.0) / parts.size()
	return out
