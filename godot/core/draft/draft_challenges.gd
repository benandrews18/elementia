## Draft & Craft's challenges (MECHANICS.md "F14", the user 2026-12-20): every challenge has one,
## all 21 types from one pool. They come from the run's seed and the place on the board alone, never
## the player's cards, so whoever races a run's ghost works around the same ones.
## A place is [k, i]: at station k (i = -1), or the i-th challenge after it (from 0).
class_name DraftChallenges

const GENTLE := ["stationWeek", "fullRecipe", "suitSet", "commonThread", "rainbow", "grandTour", "lowBranches"]  # stations 0 to 2
const MIXED := ["drought", "closedStation", "dayOld", "keepOffGrass", "shortTable", "thinStock", "trendShift", "doubleDrought",
	"spreadOut", "flood", "shortCircuit", "cropRotation", "caveIn", "eclipse"]  # stations 3 on, in any order (the user)
const GENTLE_TO := 2
const TURNS := 6  # places worked out after a station; a longer stretch goes round its last 3, the hardest
const STEP := 0.25  # how much harder (0: a request, 1: a hard one) each turn after a station is, ...
const FURTHER := 0.1  # ... each station along the board, ...
const BOTH := 0.05  # ... and each turn more per station: the late stretches are 1 or 2 turns long


## Where the challenge faced is.
static func place(s: Dictionary) -> Array:
	var k := int(s.draft.get("stop", 0))
	if DraftStations.rival(s, int(s.visits)) != null:
		return [k + int(int(s.draft.n) > 1), -1]
	var i := 0
	var rounds: Array = s.draft.get("rounds", [])
	while i < rounds.size() and not rounds[-1 - i].has("s"):
		i += 1
	return [k, i]


## The challenge at station k of the board, as Orders.draw() gives one.
static func station(s: Dictionary, k: int) -> Dictionary:
	return _made(s, k, -1, _stations(_seed(s))[k])


## The one for the turn faced, between two stations. again: one instead of it (Reroll); none in a
## race: both sides have the same.
static func between(s: Dictionary, again: Variant = null) -> Variant:
	if again != null and DraftRace.on(s):
		return null
	var at := place(s)
	var i: int = at[1] if at[1] < TURNS else TURNS - 3 + at[1] % 3
	var ids := _turns(_seed(s), at[0], i)
	if again != null:
		ids.append(Rng.pick((GENTLE + MIXED).filter(func(id): return id != again.id and not (id == "trendShift" and again.id == "spreadOut"))))  # Trend Shift can turn into Spread Out (_made())
	return _made(s, at[0], at[1], ids[-1])


static func _seed(s: Dictionary) -> int:
	return int(s.draft.get("seed", 0))


## A place's own numbers: plain arithmetic on the seed, the same on every device.
static func _rng(seed: int, k: int, i: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed * 7919 + (k * 100 + i + 2) * 104729
	return r


static func _shuffled(from: Array, r: RandomNumberGenerator) -> Array:
	var a := from.duplicate()
	for i in range(a.size() - 1, 0, -1):
		var j := r.randi() % (i + 1)
		var x = a[i]
		a[i] = a[j]
		a[j] = x
	return a


## The stations' challenges, 0 to the last: none twice.
static func _stations(seed: int) -> Array:
	var r := _rng(seed, 90, 0)
	return _shuffled(GENTLE, r).slice(0, GENTLE_TO + 1) + _shuffled(MIXED, r).slice(0, DraftPath.STATIONS - 1 - GENTLE_TO)


## The challenges after station k, up to its i-th. Requests come most right after a station, hard ones
## before the next; the least seen so far first, none twice in a stretch nor at the stations at its ends.
static func _turns(seed: int, k: int, i: int) -> Array:
	var at := _stations(seed)
	var seen := {}
	for id in at:
		seen[id] = 1
	var out := []
	for kk in k + 1:
		out = []
		for j in (TURNS if kk < k else i + 1):
			var h := clampf(j * (STEP + kk * BOTH) + kk * FURTHER, 0, 1)
			var odds := {"request": (1 - h) * (1 - h), "easy": 2 * h * (1 - h), "hard": h * h}
			var ids: Array = (GENTLE + MIXED).filter(func(id): return not out.has(id) and not at.slice(kk, kk + 2).has(id))
			var weights := ids.map(func(id): return (odds[_tier(id)] + 0.001) / Orders.tier_ids(_tier(id)).size() / pow(6, seen.get(id, 0)))
			var id: String = ids[_rng(seed, kk, j).rand_weighted(PackedFloat32Array(weights))]
			out.append(id)
			if j < 3:  # past it few runs get
				seen[id] = seen.get(id, 0) + 1
	return out


static func _tier(id: String) -> String:
	var kind: Array = Orders.KINDS[id]
	return "request" if kind[0] == "request" else kind[1]


## {id, p, round}: a race's as its ghost had it there (GhostCodes.clean() checked it), else this id with the
## place's own numbers. Eclipse's colour and Trend Shift's station are the player's own.
static func _made(s: Dictionary, k: int, i: int, id: String) -> Dictionary:
	var r := _rng(_seed(s), k + 200, i)
	var kept = DraftRace.kept_order(s, k, i)
	var p = null
	if kept != null:
		id = kept.id
		p = kept.get("p")
	var stations: Array = Data.t("STATION_BY_NAME").keys()
	var suits := _shuffled(Data.t("ELEMENT_SUIT_LABEL").keys(), r)
	if id == "trendShift":
		p = s.get("lastTopStation")
		if not stations.has(p):  # no station led the last display
			id = "spreadOut"
			p = null
	elif kept == null:
		match id:
			"stationWeek", "closedStation": p = stations[r.randi() % stations.size()]
			"suitSet", "drought": p = suits[0]
			"doubleDrought":
				var two: Array = Data.t("ELEMENT_SUIT_LABEL").keys().filter(func(su): return su in suits.slice(0, 2))  # in the order Orders.params() has them
				p = "|".join(two)
			_: p = Orders.home(id) if Orders.is_rule({"id": id}) else null
	var o := {"id": id, "p": p, "round": int(s.visits)}
	if id == "eclipse":
		o.of = DraftStations.main_suit(s)
	elif id == "keepOffGrass":
		o.of = Orders.half_pair(_seed(s) * 31 + k * 7 + i)
	return o
