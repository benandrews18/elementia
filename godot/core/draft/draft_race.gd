## Draft & Craft's Ghost Race (MECHANICS.md "F12"): a run whose every round has a challenge from
## one shared list (the same for whoever races it), no station displays (a station node's round
## is played as usual, then 1 of 3 stations is visited, win or lose), no round cap, and an end at
## the board's finish. Each round is recorded: the finished run is a ghost others can race.
## s.draft.race: {seed, nick, rounds: [{m, u, k, q, b, o, a}], stations: [the rounds played at a station node],
##   ghost: the one raced (to_ghost()'s form) or none, done: the finish reached, result: "won", "lost" or "tie"}
## A round's o: its shared challenge ({id, p} or null: none), raced as it was even after the game's lists change;
## a: where the board stood after it.
class_name DraftRace

const REQUESTS := ["stationWeek", "collector", "fullRecipe", "suitSet", "commonThread", "rainbow", "grandTour"]
const RESTRICTIONS := ["drought", "closedStation", "shortTable", "thinStock", "doubleDrought", "spreadOut"]  # never trendShift: it reads the player's own last mat
const NONE_TO := 2  # rounds 1-2: none; 3-6 requests; 7-10 the easy ones; 11+ the hard ones (the user, 2026-12-18; one shared pool 2026-12-19)
const REQUESTS_TO := 6
const RESTRICTIONS_TO := 10


static func on(s: Dictionary) -> bool:
	return Draft.on(s) and s.draft.get("race") is Dictionary


## A new race: its seed (the shared challenges; a ghost's own, racing one) and a nickname.
static func begin(s: Dictionary, ghost := {}, nick := "") -> void:
	var w: Array = Data.t("GHOST_NICK_WORDS")
	s.draft.race = {"seed": int(Rng.next() * 2147483647), "nick": "%s %s" % [Rng.pick(w[0]), Rng.pick(w[1])] if nick == "" else nick, "rounds": [], "stations": []}
	if not ghost.is_empty():
		s.draft.race.seed = int(ghost.seed)
		s.draft.race.ghost = ghost.duplicate(true)


static func ghost_of(s: Dictionary) -> Dictionary:
	return s.draft.race.get("ghost", {}) if on(s) else {}


## The ghost's round n as a rival display for the showdown, or null: its mat (only real cards:
## a ghost from elsewhere could hold anything), its score as it was, its nickname, capstone, badges,
## card levels and marks. The colours are its capstone's station's.
static func foe(s: Dictionary, n: int) -> Variant:
	var g := ghost_of(s)
	if g.is_empty() or n < 1 or n > g.rounds.size():
		return null
	var r: Dictionary = g.rounds[n - 1]
	var cap: String = str(g.get("cap", ""))
	var st: String = Catalog.entry(cap).station if Data.t("ITEM_TIER").has(cap) else "The Ocean"
	return {"station": st, "cards": r.get("m", []).filter(func(c): return c is String and Data.t("ITEM_TIER").has(c) and Catalog.mat_card(c) != null),
		"score": float(r.get("q", 0)), "round": -1, "nick": str(g.nick), "ghost": r.merged({"cap": cap})}


## The ghost's Quarks after its first k rounds.
static func ghost_quarks(g: Dictionary, k: int) -> float:
	return 0.0 if g.is_empty() else g.rounds.slice(0, k).reduce(func(a, r): return a + float(r.get("q", 0)), 0.0)


## Where the ghost's bar stood after its first k rounds (DraftPath.board_at()'s units). A ghost
## without it (made before 2026-12-18 (4)): its share of its own total Quarks.
static func ghost_at(g: Dictionary, k: int) -> float:
	if g.is_empty() or k <= 0:
		return 0.0
	var r: Dictionary = g.rounds[mini(k, g.rounds.size()) - 1]
	if r.has("a"):
		return float(r.a)
	return (DraftPath.QUICK_STATIONS if g.get("quick") == true else DraftPath.STATIONS) * ghost_quarks(g, k) / maxf(1.0, ghost_quarks(g, g.rounds.size()))


## The ghost's display scored as the showdown counts it: its own badges, capstone, card levels
## and marks, this round's challenge. The total is the one it had (a rules change since, or
## something only its run knew, like Fertilizer's growth, can move the beats, never the result).
## shortcut: the beats are rebuilt, not recorded; record them in record() if they ever look wrong.
static func ghost_score(s: Dictionary, cards: Array, f: Dictionary) -> Dictionary:
	var r: Dictionary = f.ghost
	var t := {"mode": "draft", "visits": s.visits, "items": r.get("m", []) + [r.cap], "ups": r.get("u", {}), "marks": r.get("k", {}),
		"order": Orders.current(s), "capsOn": [], "draft": {"cap": r.cap, "n": Util.get_or(s.get("draft", {}), "n", 1), "badges": r.get("b", [])}}
	var sc := Mat.score(cards, t, {})
	sc.total = float(f.score)
	return sc


## The score on the board (Draft.advance()): a station node reached marks the next round as
## its. The round's place on the board is kept for its ghost.
static func advance(s: Dictionary) -> void:
	var k: int = s.draft.race.rounds.size()
	if DraftPath.station_due(s):
		s.draft.race.stations.append(int(s.draft.n))
	if k > 0:
		s.draft.race.rounds[k - 1].a = DraftPath.board_at(s)


## The ghost raced has finished: its rounds all raced.
## ahead: a round counted, not recorded yet.
static func ghost_done(s: Dictionary, ahead := 0) -> bool:
	var g := ghost_of(s)
	return not g.is_empty() and s.draft.race.rounds.size() + ahead >= g.rounds.size()


## The race ends at its count (Draft.end_run()): first to the finish wins (same round: more
## Quarks, the same: a tie); the ghost finished and the player not: lost.
static func end(s: Dictionary) -> void:
	var k: int = s.draft.race.rounds.size()
	var done := DraftPath.full(s)
	var g := ghost_of(s)
	var gn: int = g.rounds.size() if not g.is_empty() else 0
	s.draft.race.done = done
	var mine := Draft.quarks(s)
	var theirs := ghost_quarks(g, k)
	finish(s, "won" if done and (g.is_empty() or k < gn or mine > theirs) else "tie" if done and k == gn and mine == theirs else "lost")
	if k > 0:
		s.draft.race.rounds[k - 1].a = float(DraftPath.stations(s)) if done else DraftPath.board_at(s)


## The challenge ids round n draws from.
static func pool(n: int) -> Array:
	if n <= NONE_TO:
		return []
	if n <= REQUESTS_TO:
		return REQUESTS
	return Orders.tier_ids("easy" if n <= RESTRICTIONS_TO else "hard").filter(func(id): return id != "trendShift")  # never trendShift: it reads the player's own last mat


## Round n's challenge id from the seed alone (never the player's cards), never the one before's.
static func _id(seed: int, n: int) -> String:
	var ids := pool(n)
	if ids.is_empty():
		return ""
	var i := _rng(seed, n).randi() % ids.size()
	if n > 1 and ids[i] == _id(seed, n - 1):  # the round before's real one (it looks back the same way)
		i = (i + 1) % ids.size()
	return ids[i]


## Round n's own numbers: plain arithmetic on the seed, the same on every device and version.
static func _rng(seed: int, n: int, salt := 0) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed * 7919 + n * 104729 + salt * 15485863
	return r


## Round n's challenge, as Orders.draw() gives one, or null: the same for both racers. A station
## rule's p is its station; Eclipse's suit is the player's own main one, as a station's always was.
static func order(s: Dictionary, n: int) -> Variant:
	var o = shared(s, n)
	if o != null and o.id == "eclipse":
		o.of = DraftStations.main_suit(s)
	if o != null and o.id == "keepOffGrass":  # the same pair for both racers
		o.of = Orders.half_pair(int(s.draft.race.seed) * 31 + n)
	return o


## Round n's challenge as both race it: the ghost's own, kept in its round (GhostCodes.clean() checked
## it), else from the seed. {id, p, round} or null.
static func shared(s: Dictionary, n: int) -> Variant:
	var g := ghost_of(s)
	if not g.is_empty() and n <= g.rounds.size() and g.rounds[n - 1].has("o"):
		var kept = g.rounds[n - 1].o
		return null if kept == null else {"id": kept.id, "p": kept.get("p"), "round": Draft.round_of(n)}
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
	return o


## Round n is played at a station node.
static func at_station(s: Dictionary, n: int) -> bool:
	return on(s) and s.draft.race.stations.has(n)


## The round counted: what the ghost will show of it (the mat in order, its cards' levels and marks,
## the score, the badges held).
static func record(s: Dictionary, total: float) -> void:
	if not on(s):
		return
	var mat := []
	var ups := {}
	var marks := {}
	for n in Util.get_or(s, "mat", []):
		var real := real_name(s, n)
		if mat.has(real):  # a Mirror beside its own card: one of them (a mat holds each card once)
			continue
		mat.append(real)
		if int(Util.get_or(s, "ups", {}).get(n, 0)) > 0:
			ups[real] = int(s.ups[n])
		if Util.get_or(s, "marks", {}).has(n):
			marks[real] = s.marks[n]
	var o = shared(s, int(s.draft.n))
	var e := {"m": mat, "q": total, "b": Util.get_or(s.draft, "badges", []).duplicate(), "o": null if o == null else {"id": o.id, "p": o.p}}
	if not ups.is_empty():
		e.u = ups
	if not marks.is_empty():
		e.k = marks.duplicate(true)
	s.draft.race.rounds.append(e)


## A card as anyone else's game knows it: a Mirror (a galactic pack's copy, "Mirror 2") as the card it copies.
static func real_name(s: Dictionary, n: String) -> String:
	return str(Util.get_or(s, "mirrors", {}).get(n, n))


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


## The race is over, no Grand Exhibition (the user, 2026-12-18): "won", "lost" or "tie".
static func finish(s: Dictionary, result := "won") -> void:
	s.ended = true
	s.draft.won = result != "lost"
	s.draft.race.result = result


## The finished run as a ghost to keep: {nick, date, cap, rounds, quarks, seed, race rounds, deck, ups}.
static func to_ghost(s: Dictionary) -> Dictionary:
	return {"nick": s.draft.race.nick, "date": Time.get_datetime_string_from_system(true) + "Z", "cap": s.draft.get("cap", ""),
		"n": s.draft.race.rounds.size(), "quarks": Draft.quarks(s), "seed": int(s.draft.race.seed),
		"rounds": s.draft.race.rounds.duplicate(true), "stations": s.draft.race.stations.duplicate(), "quick": Draft.quick(s),
		"deck": s.items.map(func(n): return real_name(s, n)), "ups": Util.get_or(s, "ups", {}).duplicate()}
