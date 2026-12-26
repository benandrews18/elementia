## How older saves load: a saved run brought up to today's shape, one step
## per save version. A rule or data change that would break an older save
## bumps VERSION and adds a step here (tested in tests/rules_test.gd).
class_name SaveUpgrade

const VERSION := 17  # bump with a step in upgrade() when a save needs changing to load


## A saved run brought up to VERSION, one step per version (saves from
## before versions are 0). Older shapes the screens read directly still
## fall back where they're read (e.g. mapSeen from the visits).
static func upgrade(s: Dictionary) -> Dictionary:
	var v := int(s.get("saveVersion", 0))
	if v > VERSION:
		push_warning("A save from a newer version (%d): loading what this one knows" % v)
	if v < 2 and s.get("mode") == "draft" and s.get("draft") is Dictionary:
		_draft_v2(s)
	if v < 3 and s.get("mode") == "draft" and s.get("draft") is Dictionary:
		_draft_v3(s)
	if v < 4 and s.get("mode") == "draft":
		_draft_v4(s)
	if v < 5 and s.get("mode") == "draft" and s.get("draft") is Dictionary:
		_draft_v5(s)
	if v < 7 and s.get("mode") == "draft" and s.get("draft") is Dictionary:
		_draft_v7(s)
	if v < 8 and s.get("mode") == "draft" and s.get("draft") is Dictionary:
		_draft_v8(s)
	if v < 9 and s.get("mode") == "draft" and s.get("draft") is Dictionary:
		_draft_v9(s)
	if v < 10 and s.get("mode") == "draft" and s.get("draft") is Dictionary:
		_draft_v10(s)
	if v < 11 and s.get("mode") == "draft" and s.get("draft") is Dictionary:
		_draft_v11(s)
	if v < 12 and s.get("mode") == "draft" and s.get("draft") is Dictionary:
		_draft_v12(s)
	if v < 13 and s.get("mode") == "draft" and s.get("draft") is Dictionary:
		_draft_v13(s)
	if v < 14 and s.get("mode") == "draft" and s.get("draft") is Dictionary:
		_draft_v14(s)
	if v < 15 and s.get("mode") == "draft" and s.get("draft") is Dictionary:
		_draft_v15(s)
	if v < 16 and s.get("mode") == "draft" and s.get("draft") is Dictionary:
		_draft_v16(s)
	if v < 17 and DraftCaps.classic(s):
		_classic_v17(s)
	s.erase("saveVersion")
	return s


## Draft & Craft's second version (MECHANICS.md "F2", 2026-12-04): no shops.
## A run in a shop, or choosing a pack's card there, goes on to the next
## challenge; one choosing its starting station chooses a capstone now;
## capstones bought there count as built; a station chosen outside a
## station challenge (an older run) is dropped.
static func _draft_v2(s: Dictionary) -> void:
	var d: Dictionary = s.draft
	var shop = d.get("shop")
	d.erase("shop")
	d.caps = Util.get_or(d, "caps", [])
	var phase: String = d.get("phase", "")
	if phase == "start":
		d.opts = Hand._shuffled(Data.t("CAPSTONES")).slice(0, 3)
	elif phase == "shop" or phase == "cards" and shop is Dictionary and not shop.is_empty() 			or phase == "stations" and int(d.get("n", 1)) % 3 != 0:
		d.phase = "ready"
		d.opts = []


## Draft & Craft with 24 challenges, stations by the run's Quarks (2026-12-11):
## an older run (12 challenges, then the Grand Exhibition) goes on at the same
## point of the longer one, its mat the same size.
static func _draft_v3(s: Dictionary) -> void:
	var d: Dictionary = s.draft
	var n := int(d.get("n", 1))
	var to := 24 if n > 12 else 2 * n - 1
	var was := Draft.round_of(n)
	for at in [[s, "visits"], [s, "checkRound"], [s.get("order"), "round"], [s.get("lastCheck"), "v"], [d.get("rival"), "round"]]:
		if at[0] is Dictionary and int(Util.get_or(at[0], at[1], 0)) == was:
			at[0][at[1]] = Draft.round_of(to)
	d.n = to
	d.stop = mini(2 * ((n - 1) / 3), DraftPath.STATIONS - 1)
	if n > 1:
		DraftPath.next_leg(s)


## Draft & Craft's elements are suits (2026-12-12): the ones held, added up by suit.
static func _draft_v4(s: Dictionary) -> void:
	var by := {}
	var had: Dictionary = Util.get_or(s, "elements", {})
	for sym in had:
		var su: String = Data.t("ELEMENT_SUIT").get(sym, "")
		if su != "":
			by[su] = by.get(su, 0) + had[sym]
	s.elements = by


## Draft & Craft's reward nodes (2026-12-12): those behind the run already count as passed, unpaid.
static func _draft_v5(s: Dictionary) -> void:
	s.draft.nodes = DraftPath.new_nodes()
	var at := DraftPath.board_at(s)
	for i in s.draft.nodes.size():
		if DraftPath.node_at(i) <= at:
			s.draft.nodes[i].got = true


## Draft & Craft's capstones lost their one-time bonuses (2026-12-12): none
## waits any more; a run choosing Fruit Cake's badge goes on.
static func _draft_v7(s: Dictionary) -> void:
	for k in ["coral", "gift", "removes", "metro", "scout"]:
		s.draft.erase(k)
	if Util.get_or(s.draft, "from", {}).get("kind") == "gift":
		s.draft.erase("from")
		s.draft.opts = []
		Draft.now_ready(s)


## Draft & Craft's tier 1 cards have no suit again (2026-12-12): the score to
## beat of a station on offer, or faced and not beaten yet, counted without it.
static func _draft_v8(s: Dictionary) -> void:
	s.draft.tier = int(s.draft.get("tier", 1))
	var due: Array = Util.get_or(s.draft, "rivals", {}).values()
	if s.draft.get("phase") in ["ready", "check"] and DraftStations.rival(s, int(Util.get_or(s, "visits", 0))) != null:
		due.append(s.draft.rival)
	for r in due:
		r.score = floorf(DraftStations.rival_score(s, r.cards.map(func(n): return Catalog.mat_card(n)), r.get("order")).total)


## Draft & Craft's packs come before the map (2026-12-13): a run choosing its
## next station, its packs still to come, gets them now; the map again after.
static func _draft_v9(s: Dictionary) -> void:
	if s.draft.get("phase") == "stations":
		s.draft.unmapped = true
		DraftPacks.offer_packs(s)


## Draft & Craft ends at the board's finish, not at challenge 24 (2026-12-13): a
## run at its Grand Exhibition stays there, one past the finish goes to it.
static func _draft_v10(s: Dictionary) -> void:
	if int(s.draft.get("n", 1)) >= 24 and s.draft.get("phase") in ["ready", "check"] or s.draft.get("phase") == "ready" and int(s.draft.get("stop", 0)) >= DraftPath.STATIONS - 1 and DraftPath.finish_due(s):
		s.draft.grand = true


## Draft & Craft's tighter run (MECHANICS.md "F9", 2026-12-14): no late reveal of a mat it has played on;
## the board's packs are single cards and upgrades (an open one stays as it is).
static func _draft_v11(s: Dictionary) -> void:
	s.matExpandSeen = Mat.stage(s)
	var packs: Array = s.draft.get("nodes", []).filter(func(d): return d.k == "pack")
	for i in packs.size():
		packs[i].k = "card" if i % 2 else "up"
		packs[i].erase("tier")
	for o in [s.get("order"), s.draft.get("rival", {}).get("order")] + s.draft.get("rivals", {}).values().map(func(r): return r.get("order")):
		if o == null:
			continue
		o.id = {"highVoltage": "shortCircuit", "ovenTimer": "dayOld"}.get(o.id, o.id)  # its station's new rule
		if o.id == "eclipse":
			o.of = DraftStations.main_suit(s)


## Capstones aren't built any more (2026-12-10): one still waiting for it is owned, as a new one is.
static func _draft_v12(s: Dictionary) -> void:
	s.items = Util.get_or(s, "items", []) + Util.get_or(s.draft, "caps", [])
	s.draft.erase("caps")


## Black Hole and Crystal are gone (the user, 2026-12-16): out of a galactic pack on offer.
static func _draft_v13(s: Dictionary) -> void:
	var gone := ["black_hole", "crystal"]
	if s.draft.get("phase") == "galactic":
		s.draft.opts = s.draft.get("opts", []).filter(func(id): return not gone.has(id))
	if gone.has(s.draft.get("cosmic", {}).get("id")):
		s.draft.erase("cosmic")


## One Draft & Craft (MECHANICS.md "F14", 2026-12-20): a full or Quick run goes on, on the one board;
## a race too, without its ghost (its rounds weren't this board's).
static func _draft_v14(s: Dictionary) -> void:
	var d: Dictionary = s.draft
	for k in ["quick", "race"]:
		d.erase(k)
	d.rounds = []
	d.stop = mini(int(d.get("stop", 0)), DraftPath.STATIONS - 1)
	d.nodes = d.get("nodes", []).slice(0, 2 * DraftPath.STATIONS)
	d.queue = d.get("queue", []).filter(func(i): return int(i) < d.nodes.size())
	if d.has("leg"):
		DraftPath.next_leg(s)
	if d.get("phase") == "stations":
		DraftStations.offer_stations(s)


## Ecosystem's and Fruit Cake's buttons choose no cards any more (the user, 2026-12-24): a choice
## still open goes; the button, paid for, counts as it does now.
static func _draft_v15(s: Dictionary) -> void:
	if s.draft.get("press", {}).get("id") in ["Ecosystem", "Fruit Cake"]:
		s.draft.erase("press")


## Packs, badges and selling are on offer together (the Station Shop, 2026-12-25): a run in the middle of
## the old choices, one after another, goes on in the shop. A badge choice still open: its badges are there.
static func _draft_v16(s: Dictionary) -> void:
	var d: Dictionary = s.draft
	var phase: String = d.get("phase", "")
	var station: String = d.get("buyer", "")
	if phase == "pick" and not d.has("shop"):
		d.shop = {"station": "", "packs": d.opts.duplicate(), "badges": [], "sold": false}
	elif station != "" and phase in ["badges", "cards", "sell"]:
		DraftShop.stock(s, station)
		d.shop.badges = d.opts.duplicate() if phase == "badges" and not d.has("twin") else []
		if phase == "badges" and not d.has("twin"):
			DraftStations.offer_display_cards(s)
		elif phase == "cards" and d.get("from") is Dictionary:
			d.from.won = true
		elif phase == "sell":
			DraftShop.back(s)


## One capstone at a time, with Draft & Craft's abilities (2026-12-26): the first of those on stays.
## In the middle of a challenge (and always in Zen) its button counts as pressed, as its effect was on.
static func _classic_v17(s: Dictionary) -> void:
	var on = s.get("capsOn")
	var owned := Mat.caps_owned(s)
	var first: Array = (owned if on == null else on.filter(func(n): return owned.has(n))).slice(0, 1)
	s.capRun = {} if first.is_empty() else {"cap": first[0]}
	s.capsOn = first if s.get("hand") is Dictionary or s.mode == "zen" else []
