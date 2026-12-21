## Draft & Craft (MECHANICS.md "F" and "F2"): a run of challenges, each won with
## the deck and followed by a choice of cards for it, until the total Quarks reach
## the board's finish (20 to 24 challenges as it's tuned): the run ends at that count (no Grand
## Exhibition since 2026-12-19). The first challenge is the starting capstone's station's; after
## it a station comes when the total reaches the next stop on the board.
## This file is the run itself: its phases, its challenges and its deck. The rest of the rules:
##   DraftPath      the board: how far the run is, when a station is due, the rewards on the way
##   DraftStations  the stations: which are offered, their challenges and displays, what they give
##   StationDisplay a station's own display, worked out
##   DraftPacks     the card packs: what's in them, taking and rerolling a card
##   DraftGalactic  the Galactic Pack's effects on the deck
##   DraftPay       elements: gathering, paying, selling cards
## The run's own part of the state is s.draft (each file says which parts are its own):
##   phase: "start" (choose 1 of 3 capstones) -> "packs" (2 to open) -> "ready" (the next challenge
##     waits) -> "check" (it's being played) -> after a station "badges" (1 of 3 of its badges), else "pick"
##     (1 of 2 packs; a Galactic Pack: "galactic") -> "cards" (1 of 3 cards, or skip) -> after a station "sell"
##     (cards to it) -> "map" (the score goes into the board: advance()) -> "stations" if a stop's reached
##     (1 of 3 to face) -> "ready" again
##   n: the challenge faced, from 1; badges: those held; log: note(); grand: only in a save from before
##     2026-12-19 (its run was at the Grand Exhibition, since removed: see grand())
## Beside it: s.ups {card: its upgrades} (Mat.level), s.cardBonus, s.gains, s.marks (Mat.card); s.visits
## holds round_of(n), past any classic round, so the challenge and
## breakpoint code (Orders) works on it unchanged.
class_name Draft

const BASE := 300  # round_of(0)
const LAST := 23  # DRAFT_TIERS' last challenge: a longer run stays at its breakpoints (the row after it: an older save's Grand Exhibition medals)
const MIDDLE := 6  # the run's middle and late stages start at these challenges (the user, 2026-12-14):
const LATE := 13  # better cards on offer; from LATE capstones too, on displays and in packs
const GOLD := 2  # the last upgrade (Mat.level)
## Quick Draft (MECHANICS.md "F13"): a half-length run, s.draft.quick. Its clock runs twice as fast,
## its targets are scaled down for its smaller deck (DRAFT_QUICK_TARGETS, assumed, to retune). No run
## has a turn cap: it ends only at the finish (the user, 2026-12-20; was 24 challenges, Quick 12).


static func on(s: Dictionary) -> bool:
	return s.get("mode") == "draft" and s.get("draft") is Dictionary


## A Quick Draft run (MECHANICS.md "F13").
static func quick(s: Dictionary) -> bool:
	return on(s) and s.draft.get("quick", false) == true


## Where challenge n (-1: the one faced) stands on the full run's clock: a Quick Draft's turn n is the full run's 2n - 1.
static func clock(s: Dictionary, n := -1) -> int:
	n = int(s.draft.n) if n < 0 else n
	return 2 * n - 1 if quick(s) else n


static func phase(s: Dictionary) -> String:
	return s.draft.phase if on(s) else ""


## The run's choices, in order, for a shared run code (the user, 2026-12-05):
## {n: the challenge next, k: what kind, got, of: what was on offer, ...}.
static func note(s: Dictionary, k: String, got: String, of := [], more := {}) -> void:
	var e := {"n": int(s.draft.n), "k": k, "got": got}
	if not of.is_empty():
		e.of = of.duplicate()
	e.merge(more)
	if not s.draft.has("log"):
		s.draft.log = []
	s.draft.log.append(e)


## The round (s.visits) that stands for challenge n.
static func round_of(n: int) -> int:
	return BASE + n * int(Data.t("MAT_CHECK_EVERY"))


## The challenge a round stands for (0: a round of another mode).
static func number(round: int) -> int:
	return 0 if round <= BASE else (round - BASE) / int(Data.t("MAT_CHECK_EVERY"))


## A challenge's breakpoints (s: a Quick Draft's are on its clock, scaled down).
static func breakpoints(n: int, s := {}) -> Array:
	if quick(s):
		return Data.t("DRAFT_TIERS")[clampi(clock(s, n), 1, LAST) - 1].map(func(x): return x * float(Data.t("DRAFT_QUICK_TARGETS")))
	return Data.t("DRAFT_TIERS")[clampi(n, 1, LAST) - 1]


## Older saves only (before 2026-12-19): the challenge faced is the Grand Exhibition, which no
## longer exists. Kept so such a run ends properly on load; nothing sets it now.
static func grand(s: Dictionary) -> bool:
	return on(s) and s.draft.get("grand", false) == true


## A mat challenge's rule: "" (none) or "request" (a station's: DraftStations.rival().order).
static func kind(n: int) -> String:
	return "request" if n % 3 == 0 else ""


## The run's Quarks so far: every challenge's score.
static func quarks(s: Dictionary) -> float:
	return Util.get_or(s, "checkLog", []).reduce(func(a, c): return a + float(c.q), 0.0)


## The last score goes into the board (phase "map"): the nodes it passes are paid, then the
## run's end at the finish, the station to face if its stop's reached, else the next challenge.
## ahead: DraftStations.displays() worked out already.
static func advance(s: Dictionary, ahead := {}) -> void:
	if phase(s) != "map":
		return
	s.draft.erase("unmapped")
	s.draft.phase = "ready"
	DraftPath.pay_nodes(s)
	if DraftPath.finish_due(s) or DraftRace.ghost_done(s):  # an older save's: the end not taken at its count
		end_run(s)
	elif DraftRace.on(s):  # a race: a station node next (MECHANICS.md "F12")
		DraftRace.advance(s)
	elif DraftPath.station_due(s):
		DraftStations.offer_stations(s, ahead)


## The challenge just counted ends the run (the user, 2026-12-19: no Grand Exhibition, no rewards
## after it): the bar full (no turn cap: the user, 2026-12-20); a race, the ghost finished.
## An older save's Grand Exhibition too (grand()). counting: its score not in yet (the count, before Game.finish_draft_check()).
static func ends(s: Dictionary, counting := 0.0, ahead := 0) -> bool:
	return grand(s) or DraftPath.full(s, counting) or DraftRace.ghost_done(s, ahead)


## The run's over: won at the finish (a race: DraftRace.end()).
static func end_run(s: Dictionary) -> void:
	if DraftRace.on(s):
		DraftRace.end(s)
	else:
		s.ended = true
		s.draft.won = DraftPath.full(s) or grand(s)
	s.draft.erase("grand")


## Challenges beaten so far (History).
static func beaten(s: Dictionary) -> int:
	return int(s.draft.n) - int(s.draft.get("won") != true)


## The breakpoints of a round's challenge, as Orders.tiers() gives them.
static func tiers(round: int) -> Dictionary:
	var r: Array = breakpoints(number(round), Game.state)
	if grand(Game.state) and round == int(Game.state.visits):  # an older save's Grand Exhibition: the medals
		r = Orders.medals()
		return {"one": r[0], "two": r[1], "three": r[2], "four": r[2]}
	var ri = DraftStations.rival(Game.state, round)
	if ri != null:  # one breakpoint, the top one: the station's score
		var goal: float = ri.score
		return {"one": goal, "two": goal, "three": goal, "four": goal}
	return {"one": r[0], "two": r[1], "three": r[2], "four": r[3]}


## A new run: 1 of 3 capstones to choose first.
static func start(s: Dictionary, is_quick := false) -> void:
	s.draft = {"phase": "start", "n": 1, "opts": pick_some(Data.t("CAPSTONES"), 3), "stop": 0, "seed": int(Rng.next() * 2147483647)}  # seed: the stations' challenges
	if is_quick:
		s.draft.quick = true
	s.draft.nodes = DraftPath.new_nodes(s)
	s.capsOn = []  # none beside the mat till activated in a challenge (DraftPay.activate())
	set_round(s)


## The starting capstone chosen: owned, beside the mat as in Classic (the
## user, 2026-12-10); its station's two packs to open.
static func begin(s: Dictionary, cap: String) -> bool:
	if phase(s) != "start" or not s.draft.opts.has(cap):
		return false
	note(s, "capstone", cap, s.draft.opts)
	s.draft.opts = DraftPacks.start_packs(s, Catalog.entry(cap).station)
	s.items.append(cap)
	s.draft.cap = cap  # the run's one (DraftCaps.cap)
	s.draft.phase = "packs"
	return true


## One more element of this suit: the mode's elements are the suits
## themselves ({"metal": 3}), never Fe or Cu (the user, 2026-12-12). As
## RollPopup shows it.
static func give_element(s: Dictionary, suit: String) -> Dictionary:
	s.elements[suit] = Catalog.count(s, suit) + 1
	return {"face": 1 + int(floor(Rng.next() * 6)), "sym": suit}


## A random element's suit: as likely as Classic's 16 elements make it.
static func any_suit() -> String:
	return Data.t("ELEMENT_SUIT")[Rng.pick(Data.t("CORE_ELEMENT_SYMS"))]


## The challenge faced (s.draft.n) as the rest of the game knows it: its round, the mat's size.
static func set_round(s: Dictionary) -> void:
	s.visits = round_of(int(s.draft.n))
	var at: Array = Data.t("DRAFT_QUICK_GROW_AT" if quick(s) else "DRAFT_GROW_AT")  # the mat grows after these stations of the board (the user, 2026-12-20: 1, 2, 4; Quick 1, 2, 3: the full 8 slots a station earlier)
	s.demoStage = at.filter(func(k): return int(s.draft.get("stop", 0)) >= int(k)).size()


## n of these at random.
static func pick_some(from: Array, n: int) -> Array:
	return Hand._shuffled(from).slice(0, n)


## The run's stage at challenge n: 1 early, 2 middle, 3 late.
static func stage_at(n: int) -> int:
	return 3 if n >= LATE else 2 if n >= MIDDLE else 1


## The stage of what's on offer now: the challenge just played's. The packs' tier.
static func stage(s: Dictionary) -> int:
	return stage_at(clock(s, int(s.draft.n) - 1))


## The opening's elements: one tap gathers 1 of each suit (the user, 2026-12-18; was its
## station's 2 activities, 2 each). True if they wait (DraftPay.gathering()).
static func welcome(s: Dictionary) -> bool:
	var st = s.draft.get("welcome")
	if st == null:
		return false
	s.draft.erase("welcome")
	s.draft.gather = {"n": Data.t("ELEMENT_SUIT_LABEL").size(), "opts": [st], "gift": true}
	return true


## A card not in the deck, or one there still to upgrade (the user,
## 2026-12-04); never a capstone: one a run, chosen at the start (the user, 2026-12-14).
static func can_take(s: Dictionary, name: String) -> bool:
	if Data.t("ITEM_TIER")[name] == "CAPSTONE":
		return false
	return not s.items.has(name) or Mat.level(s, name) < GOLD


## The level it has once taken: one up if the deck has it, plus the offer's own shine.
## offer: what it's from, if not the choice on the mat (a DraftPath.prize()).
static func next_level(s: Dictionary, name: String, offer := {}) -> int:
	var shine := int(Util.get_or(s.draft if offer.is_empty() else offer, "shine", {}).get(name, 0)) if on(s) else 0
	return mini(GOLD, DraftCaps.join_level(s, name, (Mat.level(s, name) + 1 if s.items.has(name) else 0) + shine))  # Robot: Power Plant cards silver


## Into the deck, or a level up there; offer: as next_level()'s.
static func add_card(s: Dictionary, name: String, offer := {}) -> void:
	if Data.t("ITEM_TIER")[name] == "CAPSTONE":  # owned at once, beside the mat (the user, 2026-12-10)
		s.items.append(name)
		return
	var lv := next_level(s, name, offer)
	if not s.items.has(name):
		s.items.append(name)
	if lv > 0:
		s.ups = Util.get_or(s, "ups", {})
		s.ups[name] = lv


## Something to take before the choices on the mat: elements to gather, a
## node's cards, the next station or the score on the board.
static func waiting(s: Dictionary) -> bool:
	return on(s) and (s.draft.has("gather") or s.draft.has("prize") or phase(s) == "map" or phase(s) == "stations" and not DraftRace.on(s))  # a race's stations: on the mat


## The challenge scored `tier` (0-4): the run ends (the finish), a miss
## goes on to the board with nothing, or its elements wait in DraftPay.gathering() and the next
## phase starts. Returns what a badge gave, [{face, sym}] for RollPopup.
static func finish(s: Dictionary, tier: int) -> Array:
	var n := int(s.draft.n)
	s.draft.opts = []
	if ends(s):
		end_run(s)
		return []
	if DraftRace.at_station(s, n):
		return DraftRace.station_done(s, tier)
	if tier == 0:  # no challenge ends the run: no rewards at all, a station's stop passed all the same (the user, 2026-12-16)
		var lost = DraftStations.rival(s, round_of(n))
		if lost != null and n > 1:
			s.draft.stop = int(s.draft.get("stop", 0)) + 1
		s.draft.n = n + 1
		set_round(s)
		if lost != null or not s.draft.has("leg"):
			DraftPath.next_leg(s)
		s.draft.unmapped = true
		s.draft.tier = 0
		s.draft.erase("gather")
		if lost != null and n > 1:  # a station lost to: still 1 of its activities, and it still buys cards (the user, 2026-12-20)
			var own: Array = DraftPay.action(s, lost.station)
			s.draft.gather = {"n": dice(1, true) / 2, "opts": [lost.station], "acts": [Data.t("DRAFT_ACTIONS")[lost.station].find(own)]}
			s.draft.buyer = lost.station
		now_ready(s)
		return []
	var got := _badges_after(s)
	var foe = DraftStations.rival(s, round_of(n))
	s.draft.gather = {"n": dice(tier), "opts": pick_some(Data.t("STATION_BY_NAME").keys(), 3)}
	if foe != null:  # both its activities, each tapped in turn (the user, 2026-12-16)
		var acts := range(Data.t("DRAFT_ACTIONS")[foe.station].size())
		s.draft.gather = {"n": dice(tier, true) / acts.size(), "opts": [foe.station], "acts": acts}
	if foe != null and n > 1:  # the opening one is the board's start
		s.draft.stop = int(s.draft.get("stop", 0)) + 1
	if foe != null:  # a station beaten: 1 of 3 of its badges, then 1 of 3 of its display's cards (the user, 2026-12-04), then it buys cards
		s.draft.buyer = foe.station
		s.draft.n = n + 1
		set_round(s)
		DraftPath.next_leg(s)
		s.draft.unmapped = true  # its nodes too: advance()
		s.draft.opts = Badges.offer(s, foe.station)
		s.draft.phase = "badges"
		if s.draft.opts.is_empty():
			DraftStations.offer_display_cards(s)
		return got
	if tier >= 4:
		s.emptyElements = int(Util.get_or(s, "emptyElements", 0)) + 1
	s.draft.n = n + 1
	set_round(s)
	s.draft.unmapped = true  # advance(), after the packs (the user, 2026-12-13)
	if not s.draft.has("leg"):  # a run from before the board, saved in its first challenge: no opening station to set it
		DraftPath.next_leg(s)
	s.draft.tier = tier
	DraftPacks.offer_packs(s)
	return got


## A challenge's elements: 1 per breakpoint up to 3, a station beaten 3 (the user, 2026-12-14; 3 more before).
static func dice(tier: int, station_won := false) -> int:
	return 4 if station_won else Game.reward_of(tier).dice  # a station: 2 from each of its 2 activities (the user, 2026-12-16)


## A challenge passed: the run badges' doing. Fertilizer: the lowest-point
## card played +2 for good; Ore Cart: a Metal element (in the elements got).
static func _badges_after(s: Dictionary) -> Array:
	var played: Array = Util.get_or(s, "mat", []).filter(func(n): return s.items.has(n))  # never Space Station's visitor
	if Badges.has(s, "fertilizer") and not played.is_empty():
		var low: Array = played.duplicate()
		low.sort_custom(func(a, b): return Mat.card(s, a).points < Mat.card(s, b).points)
		s.cardBonus = Util.get_or(s, "cardBonus", {})
		s.cardBonus[low[0]] = int(s.cardBonus.get(low[0], 0)) + 2 * Badges.count(s, "fertilizer")
	var got := DraftCaps.after(s)  # Homestead's growth, Metropolis' rent
	if Badges.has(s, "ice_cream"):  # melts: gone at 0
		s.draft.melt = int(s.draft.get("melt", 0)) + 1
		if s.draft.melt >= Badges.ICE_CREAM:
			s.draft.badges.erase("ice_cream")
			while Util.get_or(s.draft, "twice", []).has("ice_cream"):  # a Collapse double goes with it
				s.draft.twice.erase("ice_cream")
	for i in Badges.count(s, "ore_cart"):
		got.append(give_element(s, "metal"))
	return got


## On to the next challenge; before it, cards to sell to a station just
## beaten, if any can be, and then the score on the board.
static func now_ready(s: Dictionary) -> void:
	s.draft.phase = "map" if DraftPath.unmapped(s) else "ready"
	if s.draft.has("buyer"):
		if DraftPay.most_sold(s) > 0:
			s.draft.phase = "sell"
		else:
			s.draft.erase("buyer")


## A card out of the deck for good, and all that was done to it.
static func drop_card(s: Dictionary, name: String) -> void:
	s.items.erase(name)
	for k in ["ups", "cardBonus", "gains", "marks", "grow"]:
		Util.get_or(s, k, {}).erase(name)


## A station's name without its "The" (the user, 2026-12-10): "Ocean".
static func short(station: String) -> String:
	return station.trim_prefix("The ")
