## A station's own display (the user, 2026-12-10: much harder): a full board of
## its cards, the best of a few tries; the board's first one a tier 1 card short.
## Worked out a try at a time (step()), so a screen can spread it over frames:
## three of them at once was a stutter as the board opened (review 2026-12-14).
class_name StationDisplay
extends RefCounted

const TRIES := 4  # full boards tried, the best kept; under a limit, up to 10 times as many till one is NEAR it
const NEAR := 0.75  # of the limit, the least it looks for when there's no floor (the opening's)

var _run: Dictionary
var _most: float  # a score it stays under, by fewer cards
var _least: float  # one it tries to reach (DraftStations.station_least(), or NEAR the limit)
var _order: Dictionary  # the station's challenge: its display faces it too
var _station: String
var _own: Array  # the station's cards: the reward once it's beaten
var _with_cap: Array  # in the late stage its capstone, played to make the most of it (the user, 2026-12-10)
var _scores := {}  # {card names: score}: the tries come to the same boards again and again
var _tried := 0
var _best := {}


func _init(s: Dictionary, station: String, most := INF) -> void:
	_run = s
	_most = most
	_least = minf(DraftStations.station_least(s), most) if most != DraftStations.OPENING else most * NEAR
	_order = DraftStations.station_order(s, station)
	_station = station
	_own = DraftPacks.pool(s, DraftPacks.PLAIN, "", true).filter(func(n): return Catalog.mat_card(n).stations.has(station) and DraftPacks.rare_ok(n))
	_with_cap = [Catalog.mat_card(Catalog.station(station).capstone[1])] if Draft.clock(s) >= Draft.LATE else []


## One more board tried; true once there's no more to try.
func step() -> bool:
	if _done():
		return true
	_tried += 1
	var cards := _try()
	var score := _score(cards)
	if _best.is_empty() or score > _best.score:
		_best = {"cards": cards.map(func(c): return c.name), "score": floorf(score), "order": _order}  # as the points pill shows it
	return _done()


## The display: {cards, score, order}.
func best() -> Dictionary:
	while not step():
		pass
	return _best


func _done() -> bool:
	if _most == INF:
		return _tried >= TRIES
	return _tried >= TRIES * 10 or _tried >= TRIES and _best.score >= _least


## Its cards in a random order, each one that fits (and stays under the limit).
func _try() -> Array:
	var cards := _with_cap.duplicate()
	var st := Mat.stage(_run)
	for n in Hand._shuffled(_own):
		var c: Dictionary = Catalog.mat_card(n)
		if not cards.has(c) and Mat.fits(cards + [c], st, {"caved": Mat.CAVE_IN} if _order.get("id") == "caveIn" else {}) and (_most == INF or _score(cards + [c]) <= _most):
			cards.append(c)
	if int(_run.draft.get("stop", 0)) == 0 and _most == INF:  # the board's first station: one tier 1 card short of full
		var ones := cards.filter(func(c): return Mat.is_tier1(c))
		if not ones.is_empty():
			cards.erase(ones[0])
	return cards


func _score(cards: Array) -> float:
	var key := cards.map(func(c): return c.name)
	key.sort()
	if not _scores.has(key):
		_scores[key] = DraftStations.rival_score(_run, cards, _order, _station).total
	return _scores[key]
