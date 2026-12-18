## Draft & Craft's Ghost Race (MECHANICS.md "F12"): a run whose every round has a challenge from
## one shared list (the same for whoever races it), no station displays (a station node's round
## is played as usual, then 1 of 3 stations is visited, win or lose), no round cap, and an end at
## the board's finish. Each round is recorded: the finished run is a ghost others can race.
## s.draft.race: {seed, nick, rounds: [{m, u, k, q, b}], stations: [the rounds played at a station node]}
class_name DraftRace

const REQUESTS := ["stationWeek", "collector", "fullRecipe", "suitSet", "commonThread", "rainbow", "grandTour"]
const RESTRICTIONS := ["drought", "closedStation", "shortTable", "thinStock", "doubleDrought", "spreadOut"]  # never trendShift: it reads the player's own last mat
const NONE_TO := 2  # rounds 1-2: none; 3-6 requests; 7-10 restrictions; 11+ restrictions and station rules (the user, 2026-12-18)
const REQUESTS_TO := 6
const RESTRICTIONS_TO := 10


static func on(s: Dictionary) -> bool:
	return Draft.on(s) and s.draft.get("race") is Dictionary


## A new race: its seed (the shared challenges) and a nickname.
static func begin(s: Dictionary) -> void:
	var w: Array = Data.t("GHOST_NICK_WORDS")
	s.draft.race = {"seed": int(Rng.next() * 2147483647), "nick": "%s %s" % [Rng.pick(w[0]), Rng.pick(w[1])], "rounds": [], "stations": []}


## The challenge ids round n draws from.
static func pool(n: int) -> Array:
	if n <= NONE_TO:
		return []
	if n <= REQUESTS_TO:
		return REQUESTS
	if n <= RESTRICTIONS_TO:
		return RESTRICTIONS
	return RESTRICTIONS + Data.t("STATION_CHALLENGES").values().map(func(c): return c.rule)


## Round n's challenge id from the seed alone (never the player's cards), not the one before's.
static func _id(seed: int, n: int) -> String:
	var ids := pool(n)
	if ids.is_empty():
		return ""
	var i := _rng(seed, n).randi() % ids.size()
	if n > 1 and ids[i] == _pick(seed, n - 1):
		i = (i + 1) % ids.size()
	return ids[i]


## As _id() without looking back: what the round before drew first.
static func _pick(seed: int, n: int) -> String:
	var ids := pool(n)
	if ids.is_empty():
		return ""
	return ids[_rng(seed, n).randi() % ids.size()]


## Round n's own numbers: plain arithmetic on the seed, the same on every device and version.
static func _rng(seed: int, n: int, salt := 0) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed * 7919 + n * 104729 + salt * 15485863
	return r


## Round n's challenge, as Orders.draw() gives one, or null: the same for both racers. A station
## rule's p is its station; Eclipse's suit is the player's own main one, as a station's always was.
static func order(s: Dictionary, n: int) -> Variant:
	var seed := int(s.draft.race.seed)
	var id := _id(seed, n)
	if id == "":
		return null
	var r := _rng(seed, n, 1)
	var stations: Array = Data.t("STATION_BY_NAME").keys()
	var suits: Array = Data.t("ELEMENT_SUIT_LABEL").keys()
	var p = null
	match id:
		"stationWeek", "closedStation": p = stations[r.randi() % stations.size()]
		"suitSet", "drought": p = suits[r.randi() % suits.size()]
		"doubleDrought":
			var a := r.randi() % suits.size()
			var b := (a + 1 + r.randi() % (suits.size() - 1)) % suits.size()
			p = suits[mini(a, b)] + "|" + suits[maxi(a, b)]
	var o := {"id": id, "p": p, "round": Draft.round_of(n)}
	for st in Data.t("STATION_CHALLENGES"):
		if Data.t("STATION_CHALLENGES")[st].rule == id:
			o.p = st
	if id == "eclipse":
		o.of = DraftStations.main_suit(s)
	return o


## Round n is played at a station node.
static func at_station(s: Dictionary, n: int) -> bool:
	return on(s) and s.draft.race.stations.has(n)


## The round counted: what the ghost will show of it (the mat in order, its cards' levels and marks,
## the score, the badges held).
static func record(s: Dictionary, total: float) -> void:
	if not on(s):
		return
	var mat: Array = Util.get_or(s, "mat", []).duplicate()
	var e := {"m": mat, "q": total, "b": Util.get_or(s.draft, "badges", []).duplicate()}
	var ups := {}
	var marks := {}
	for n in mat:
		if int(Util.get_or(s, "ups", {}).get(n, 0)) > 0:
			ups[n] = int(s.ups[n])
		if Util.get_or(s, "marks", {}).has(n):
			marks[n] = s.marks[n]
	if not ups.is_empty():
		e.u = ups
	if not marks.is_empty():
		e.k = marks.duplicate(true)
	s.draft.race.rounds.append(e)


## A station node's round counted (Draft.finish()): its elements as any round's, the stop passed,
## then 1 of 3 stations to visit on the mat, win or lose (the user, 2026-12-18). Returns what badges gave.
static func station_done(s: Dictionary, tier: int) -> Array:
	var n := int(s.draft.n)
	var got := []
	s.draft.erase("gather")
	if tier > 0:
		got = Draft._badges_after(s)
		s.draft.gather = {"n": Draft.dice(tier), "opts": Draft.pick_some(Data.t("STATION_BY_NAME").keys(), 3)}
		if tier >= 4:
			s.emptyElements = int(Util.get_or(s, "emptyElements", 0)) + 1
	s.draft.stop = int(s.draft.get("stop", 0)) + 1
	s.draft.n = n + 1
	Draft.set_round(s)
	DraftPath.next_leg(s)
	s.draft.unmapped = true
	s.draft.tier = tier
	s.draft.opts = Draft.pick_some(Data.t("STATION_BY_NAME").keys(), DraftStations.OFFERED)
	s.draft.phase = "stations"
	return got


## The station picked: 1 of its 3 badges, then 1 of 3 of its cards (no display was played: all drawn
## as its pack's), then cards to sell to it, as a station beaten in solo.
static func visit(s: Dictionary, station: String) -> void:
	s.draft.rival = {"station": station, "cards": [], "score": 0, "round": -1}  # never a round's rival
	s.draft.buyer = station
	s.draft.opts = Badges.offer(s, station)
	s.draft.phase = "badges"
	if s.draft.opts.is_empty():
		DraftStations.offer_display_cards(s)


## The board's finish reached: the race is over, no Grand Exhibition (the user, 2026-12-18).
static func finish(s: Dictionary) -> void:
	s.ended = true
	s.draft.won = true


## The finished run as a ghost to keep: {nick, date, cap, rounds, quarks, seed, race rounds, deck, ups}.
static func ghost(s: Dictionary) -> Dictionary:
	return {"nick": s.draft.race.nick, "date": Time.get_datetime_string_from_system(true) + "Z", "cap": s.draft.get("cap", ""),
		"n": s.draft.race.rounds.size(), "quarks": Draft.quarks(s), "seed": int(s.draft.race.seed),
		"rounds": s.draft.race.rounds.duplicate(true), "stations": s.draft.race.stations.duplicate(),
		"deck": s.items.duplicate(), "ups": Util.get_or(s, "ups", {}).duplicate()}
