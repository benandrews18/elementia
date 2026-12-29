## Draft & Craft's ghosts (MECHANICS.md "F12", "F14"). Every run is recorded (s.draft.rounds): finished, it's a
## ghost others can race. A Ghost Race is the same run as solo, on the ghost's own challenges (its seed's,
## DraftChallenges), with the ghost's display to compare with every round, a station's too; it ends at the
## finish, the player's or the ghost's.
## s.draft.rounds: [{m, u, k, q, b, o, a, s}] (record()); s.draft.race: {ghost, result: "won", "lost" or "tie"}
class_name DraftRace

const FORMAT := 2  # a ghost's v: 2 since its rounds are a whole run's, station 0 first (2026-12-20); older ones can't be raced


static func on(s: Dictionary) -> bool:
	return Draft.on(s) and s.draft.get("race") is Dictionary


## A new race against this ghost: its seed's challenges.
static func begin(s: Dictionary, ghost: Dictionary) -> void:
	s.draft.seed = int(ghost.seed)
	s.draft.race = {"ghost": ghost.duplicate(true)}


static func ghost_of(s: Dictionary) -> Dictionary:
	return s.draft.race.get("ghost", {}) if on(s) else {}


## The ghost's round at a place of the board (DraftChallenges.place()), from 1; 0: it had none there.
static func round_at(g: Dictionary, k: int, i: int) -> int:
	var at: Array = g.get("stations", [])
	if k >= at.size():
		return 0
	var n: int = int(at[k]) + 1 + i
	return n if n < (int(at[k + 1]) if k + 1 < at.size() else g.rounds.size() + 1) else 0


## The challenge the ghost had at that place, or null.
static func kept_order(s: Dictionary, k: int, i: int) -> Variant:
	var g := ghost_of(s)
	var n := round_at(g, k, i)
	return g.rounds[n - 1].get("o") if n > 0 else null


## The ghost's display to compare with now: at the same place of the board, on the same challenge; if it
## had left that stretch by then, its display of the same round. Only real cards (a ghost from elsewhere
## could hold anything), its score as it was. The colours are its capstone's station's.
static func foe(s: Dictionary) -> Variant:
	var g := ghost_of(s)
	if g.is_empty():
		return null
	var at := DraftChallenges.place(s)
	var n := round_at(g, at[0], at[1])
	if n == 0:
		n = mini(int(s.draft.n), g.rounds.size())
	var r: Dictionary = g.rounds[n - 1]
	var cap: String = str(g.get("cap", ""))
	return {"station": Catalog.entry(cap).station if Data.t("ITEM_TIER").has(cap) else "The Ocean",
		"cards": r.get("m", []).filter(func(c): return c is String and Data.t("ITEM_TIER").has(c) and Catalog.mat_card(c) != null),
		"score": float(r.get("q", 0)), "round": -1, "nick": str(g.nick), "ghost": r.merged({"cap": cap})}


## The ghost's Quarks after its first k rounds.
static func ghost_quarks(g: Dictionary, k: int) -> float:
	return 0.0 if g.is_empty() else g.rounds.slice(0, k).reduce(func(a, r): return a + float(r.get("q", 0)), 0.0)


## Where the ghost's bar stood after its first k rounds (DraftPath.board_at()'s units).
static func ghost_at(g: Dictionary, k: int) -> float:
	return 0.0 if g.is_empty() or k <= 0 else float(g.rounds[mini(k, g.rounds.size()) - 1].get("a", 0))


## The ghost's display scored as the showdown counts it: its own badges, capstone, card levels
## and marks, its round's challenge. The total is the one it had (a rules change since, or
## something only its run knew, like Fertilizer's growth, can move the beats, never the result).
## shortcut: the beats are rebuilt, not recorded; record them in record() if they ever look wrong.
static func ghost_score(s: Dictionary, cards: Array, f: Dictionary) -> Dictionary:
	var r: Dictionary = f.ghost
	var o = r.get("o")
	var t := {"mode": "draft", "visits": s.visits, "items": r.get("m", []) + [r.cap], "ups": r.get("u", {}), "marks": r.get("k", {}),
		"order": o.merged({"round": int(s.visits)}) if o is Dictionary else null, "capsOn": [], "draft": {"cap": r.cap, "n": Util.get_or(s.get("draft", {}), "n", 1), "badges": r.get("b", [])}}
	var sc := Mat.score(cards, t, {})
	sc.total = float(f.score)
	return sc


## The last round's place on the board, for its ghost's bar (Draft.advance(), Draft.end_run()).
static func mark(s: Dictionary) -> void:
	if not s.draft.get("rounds", []).is_empty():
		s.draft.rounds[-1].a = DraftPath.board_at(s)


## The ghost raced has finished: its rounds all raced.
## ahead: a round counted, not recorded yet.
static func ghost_done(s: Dictionary, ahead := 0) -> bool:
	var g := ghost_of(s)
	return not g.is_empty() and s.draft.rounds.size() + ahead >= g.rounds.size()


## The race ends at its count (Draft.end_run()): first to the finish wins (same round: more
## Quarks, the same: a tie); the ghost finished and the player not: lost.
static func end(s: Dictionary) -> void:
	var k: int = s.draft.rounds.size()
	var g := ghost_of(s)
	var done := DraftPath.full(s)
	var mine := Draft.quarks(s)
	var theirs := ghost_quarks(g, k)
	var result := "won" if done and (k < g.rounds.size() or mine > theirs) else "tie" if done and mine == theirs else "lost"
	s.ended = true
	s.draft.won = result != "lost"
	s.draft.race.result = result


## The challenge counted: what the run's ghost will show of it (the mat in order, its cards' levels and marks,
## the score, the badges held, its challenge; s: a station's).
static func record(s: Dictionary, total: float) -> void:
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
	var o = Orders.current(s)
	var e := {"m": mat, "q": total, "b": Util.get_or(s.draft, "badges", []).duplicate(), "o": null if o == null else {"id": o.id, "p": o.p}}
	if DraftStations.rival(s, int(s.visits)) != null:
		e.s = 1
	if not ups.is_empty():
		e.u = ups
	if not marks.is_empty():
		e.k = marks.duplicate(true)
	s.draft.rounds.append(e)


## A card as anyone else's game knows it: a Mirror (a galactic pack's copy, "Mirror 2") as the card it copies.
static func real_name(s: Dictionary, n: String) -> String:
	return str(Util.get_or(s, "mirrors", {}).get(n, n))


## A run that reached the finish, every round of it recorded, can be a ghost. Merge Mode's never: raced, its merges would be missing.
static func can_keep(s: Dictionary) -> bool:
	return Draft.on(s) and not DraftMerge.on(s) and s.get("ended") == true and DraftPath.full(s) and not s.get("dev") and s.draft.get("rounds", []).size() == s.checkLog.size()


## The finished run as a ghost to keep: {nick, date, cap, rounds, quarks, seed, stations, deck, ups, v}. The
## nickname: one at random, until it's picked as it's shared (GhostCode).
static func to_ghost(s: Dictionary) -> Dictionary:
	var w: Array = Data.t("GHOST_NICK_WORDS")
	var rounds: Array = s.draft.rounds
	return {"nick": "%s %s" % [w[0].pick_random(), w[1].pick_random()], "date": Time.get_datetime_string_from_system(true) + "Z", "cap": s.draft.get("cap", ""),
		"n": rounds.size(), "quarks": Draft.quarks(s), "seed": int(s.draft.seed), "v": FORMAT,
		"rounds": rounds.duplicate(true), "stations": range(rounds.size()).filter(func(i): return rounds[i].has("s")).map(func(i): return i + 1),
		"deck": s.items.map(func(n): return real_name(s, n)), "ups": Util.get_or(s, "ups", {}).duplicate()}
