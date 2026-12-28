## Ghost Race's codes (MECHANICS.md "F12"): a ghost sent to the ghost service (ghost_server/, a
## Cloudflare Worker) for a 6-letter code, and fetched back by one. Whatever comes back is
## checked here (clean()): only real cards, badges and listed nicknames ever reach the game.
class_name GhostCodes

const URL := "https://elementia-ghosts.ben-andrews-18.workers.dev/ghost"
const RUN_URL := "https://elementia-ghosts.ben-andrews-18.workers.dev/run"  # History's runs (tools/run_code.py CODE reads one)
const ALPHABET := "ABCDEFGHJKMNPQRSTUVWXYZ23456789"  # the service's own: no I, L, O, 0, 1
const LENGTH := 6
const MAX_ROUNDS := 200
const BUILT_IN := "res://data/ghosts.json"  # the user's own ghosts, shipped (tools/add_ghost.py CODE)

static var _built: Variant = null


## The ghosts that come with the game, cleaned like any loaded one, marked "builtin".
static func built_in() -> Array:
	if _built == null:
		var raw = JSON.parse_string(FileAccess.get_file_as_string(BUILT_IN))
		_built = (raw if raw is Array else []).map(clean).filter(func(g): return not g.is_empty()).map(func(g): return g.merged({"builtin": true}))
	return _built


## Sends g; done(code) with "" if it failed. The request lives on `owner`.
static func upload(owner: Node, g: Dictionary, done: Callable) -> void:
	_call(owner, URL, HTTPClient.METHOD_POST, JSON.stringify(g), func(ok: bool, body: Variant):
		done.call(str(body.get("code", "")) if ok and body is Dictionary else ""))


## Sends History's runs (RunCode) for a 6-letter code; done(code) with "" if it failed.
static func upload_run(owner: Node, run: String, done: Callable) -> void:
	_call(owner, RUN_URL, HTTPClient.METHOD_POST, JSON.stringify({"run": run}), func(ok: bool, body: Variant):
		done.call(str(body.get("code", "")) if ok and body is Dictionary else ""))


## Fetches the ghost for a code; done(ghost) with {} if there's none or it can't be reached
## (then `reached` is false).
static func download(owner: Node, code: String, done: Callable) -> void:
	_call(owner, URL + "/" + code.to_upper(), HTTPClient.METHOD_GET, "", func(ok: bool, body: Variant, reached: bool):
		var g := clean(body) if ok else {}
		if not g.is_empty():
			g.code = code.to_upper()
		done.call(g, reached))


static func _call(owner: Node, url: String, method: int, body: String, done: Callable) -> void:
	var req := HTTPRequest.new()
	req.timeout = 15.0
	owner.add_child(req)
	req.request_completed.connect(func(result: int, status: int, _h, raw: PackedByteArray):
		req.queue_free()
		var reached := result == HTTPRequest.RESULT_SUCCESS
		var data = JSON.parse_string(raw.get_string_from_utf8()) if reached else null
		var ok := reached and status == 200 and data != null
		if done.get_argument_count() >= 3:
			done.call(ok, data, reached)
		else:
			done.call(ok, data))
	if req.request(url, ["Content-Type: application/json"], method, body) != OK:
		req.queue_free()
		if done.get_argument_count() >= 3:
			done.call(false, null, false)
		else:
			done.call(false, null)


## A round's challenge from outside, or null if it isn't one the game has: {id, p}.
static func _order(o: Variant) -> Variant:
	if not o is Dictionary:
		return null
	var id := str(o.get("id", ""))
	var p = o.get("p")
	var stations: Array = Data.t("STATION_BY_NAME").keys()
	var suits: Array = Data.t("ELEMENT_SUIT_LABEL").keys()
	var rules: Dictionary = {}
	for st in Data.t("STATION_CHALLENGES"):
		rules[Data.t("STATION_CHALLENGES")[st].rule] = st
	var ok := false
	if id in ["stationWeek", "closedStation"]:
		ok = stations.has(p)
	elif id in ["suitSet", "drought"]:
		ok = suits.has(p)
	elif id == "doubleDrought":
		ok = p is String and Array(p.split("|")).size() == 2 and Array(p.split("|")).all(func(x): return suits.has(x))
	elif id == "trendShift":  # the station its last display was led by
		ok = stations.has(p)
	elif rules.has(id):
		ok = p == rules[id]
	else:
		ok = id in DraftChallenges.GENTLE + DraftChallenges.MIXED + ["collector"] and p == null  # an older ghost's
	return {"id": id, "p": p} if ok else null


## A ghost from outside, made safe, or {} if it isn't one: a listed nickname, a real capstone,
## and in its rounds only real cards (levels 0-2), badges, galactic marks and challenges (its scores are kept).
static func clean(v: Variant) -> Dictionary:
	if not v is Dictionary:
		return {}
	var words: Array = Data.t("GHOST_NICK_WORDS")
	var nick := str(v.get("nick", "")).split(" ")
	var tiers: Dictionary = Data.t("ITEM_TIER")
	var cap := str(v.get("cap", ""))
	if nick.size() != 2 or not words[0].has(nick[0]) or not words[1].has(nick[1]) or tiers.get(cap) != "CAPSTONE":
		return {}
	var rounds = v.get("rounds")
	if not rounds is Array or rounds.is_empty() or rounds.size() > MAX_ROUNDS or not (v.get("seed") is float or v.get("seed") is int) or not (v.get("v") is float or v.get("v") is int) or int(v.v) < DraftRace.FORMAT:
		return {}
	var card := func(c): return c is String and tiers.has(c)
	var out_rounds := []
	for r in rounds:
		if not r is Dictionary:
			return {}
		var e := {"m": Array(r.get("m", [])).filter(card) if r.get("m") is Array else [], "q": float(r.get("q", 0)) if (r.get("q") is float or r.get("q") is int) else 0.0,
			"b": Array(r.get("b", [])).filter(func(b): return b is String and Data.t("BADGE_BY_ID").has(b)) if r.get("b") is Array else []}
		var u := {}
		if r.get("u") is Dictionary:
			for n in r.u:
				if card.call(n) and (r.u[n] is float or r.u[n] is int):
					u[n] = clampi(int(r.u[n]), 0, Draft.GOLD)
		if not u.is_empty():
			e.u = u
		if r.get("k") is Dictionary:  # its galactic marks: real cards, real effects
			var k := {}
			for n in r.k:
				if card.call(n) and Data.t("GALACTIC_BY_ID").has(str(r.k[n])):
					k[n] = str(r.k[n])
			if not k.is_empty():
				e.k = k
		if r.has("o"):  # its challenge: one the game knows, or none
			var o = _order(r.o)
			if o != null or r.o == null:
				e.o = o
		if r.get("a") is float or r.get("a") is int:
			e.a = clampf(float(r.a), 0, DraftPath.STATIONS)
		out_rounds.append(e)
	var stations := []  # its stations' rounds, in order, the first its opening
	for n in v.get("stations") if v.get("stations") is Array else []:
		if (n is float or n is int) and int(n) > (stations[-1] if stations else 0) and int(n) <= out_rounds.size():
			stations.append(int(n))
	if stations.is_empty() or stations[0] != 1:
		return {}
	return {"nick": " ".join(nick), "cap": cap, "seed": int(v.seed), "rounds": out_rounds, "n": out_rounds.size(),
		"quarks": out_rounds.reduce(func(a, r): return a + r.q, 0.0), "stations": stations, "v": DraftRace.FORMAT,
		"deck": Array(v.get("deck", [])).filter(card) if v.get("deck") is Array else [], "date": str(v.get("date", "")).left(30)}
