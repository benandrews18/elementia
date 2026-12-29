## The Display Mat: its shape as it grows, packing cards
## into slots, combos, collections and the score. `cards` are MAT_CARD rows.
class_name Mat

## Collections are out of the game for now (the user, 2026-12-28): none score, none are found, no button,
## window or trophy. True brings them all back (the tests of them do).
static var collections_on := false
static var _collections: Array  # MAT_COLLECTIONS: the raw list minus any with a missing card
static var _sets: Array  # collections()
static var _recipes := {}  # item -> its item parts, those with RECIPE_PARTS or more
const RECIPE_PARTS := 2  # parts on the mat, at least, for a recipe to pay without its item: else one Furnace makes four


## The cards that count: those played (s.mat) and the picked capstones
## (caps_on()), beside the mat in no slot (the user, 2026-11-26). An old
## save's capstone in s.mat is dropped.
static func on_mat(s: Dictionary) -> Array:
	var out: Array = s.mat.map(func(n): return card(s, n)).filter(func(c): return c != null and not is_capstone(c))
	return out + caps_on(s).map(func(n): return card(s, n))


## How far a card is upgraded (Draft & Craft, the user 2026-12-04): 1 silver, 2 gold.
static func level(s: Dictionary, name: String) -> int:
	var up := int(Util.get_or(s, "ups", {}).get(name, 0))
	return 1 if up == 0 and s.get("draft", {}).get("guests", []).has(name) else up  # a gold Space Station's Supply Drop


## The plating its face shows: its level, or the run's gold capstone (its points stay its own).
static func look(s: Dictionary, name: String) -> int:
	return Draft.GOLD if Draft.on(s) and s.draft.has("gold") and DraftCaps.cap(s) == name else level(s, name)


## Its MAT_CARD row as this run has it, the one place cards are read
## (Draft & Craft, the user 2026-12-04): points with any bonus (Fertilizer,
## Pulsar: s.cardBonus) and mark (s.marks), doubled (silver) or tripled
## (gold); any suit icons gained (s.gains) and
## stations (s.homes: Mulch's, the galactic station cards'). `lv`: at another level (a card
## on offer). Nothing of these in the state: the plain row.
static func card(s: Dictionary, name: String, lv := -1) -> Variant:
	var c = Catalog.mat_card(name)
	if c == null:
		return null
	if lv < 0:
		lv = level(s, name)
	if name == "Space Station" and not DraftCaps.core(s).is_empty():  # its icons: the elements paid
		return c.merged({"pips": DraftCaps.core_suits(s)}, true)
	var bonus := int(Util.get_or(s, "cardBonus", {}).get(name, 0))
	var mark: String = Util.get_or(s, "marks", {}).get(name, "")
	var gains: Array = Util.get_or(s, "gains", {}).get(name, [])
	var grow := int(Util.get_or(s, "grow", {}).get(name, 0))  # Homestead's: added last, never doubled by silver or gold
	var homes: Array = Util.get_or(s, "homes", {}).get(name, [])
	if lv == 0 and bonus == 0 and mark == "" and gains.is_empty() and grow == 0 and homes.is_empty():
		return c
	var pts: float = c.points + bonus + (METEORITE if mark == "meteorite" else 0)  # an old Crystal mark: nothing now
	# A planet converts all its icons to its colour, as many as it had (the user, 2026-12-16/17): the last one wins;
	# a card with none (tier 1) gets one (the user, 2026-12-18).
	var to: String = gains[-1] if not gains.is_empty() else ""
	var pips: Array = [] if mark == "meteorite" else Data.t("ELEMENT_SUIT_LABEL").keys() if mark == "prism" \
		else (c.pips.map(func(_p): return to) if not c.pips.is_empty() else [to]) if to != "" else c.pips
	var prize := 1 if lv > 0 and Badges.has(s, "prize_crop") else 0  # silver x3, gold x4
	return c.merged({"points": pts * (1 + lv + prize) + grow, "pips": pips, "mark": mark, "stations": c.stations + homes}, true)


const METEORITE := 25  # a Meteorite mark's points (a galactic pack)


## The owned capstones, in the order they were made.
static func caps_owned(s: Dictionary) -> Array:
	return Util.get_or(s, "items", []).filter(func(n): return Data.t("ITEM_TIER").get(n) == "CAPSTONE")


## The capstones on the mat, at most MAT_CAPSTONE_SLOTS (the user,
## 2026-12-03): those picked (s.capsOn); with none picked yet, the first ones made. Where
## capstones have abilities (DraftCaps.works()): the one whose button is on.
static func caps_on(s: Dictionary) -> Array:
	var owned := caps_owned(s)
	var picked = s.get("capsOn")
	if picked == null and DraftCaps.works(s):
		return []
	return owned.slice(0, int(Data.t("MAT_CAPSTONE_SLOTS"))) if picked == null else picked.filter(func(n): return owned.has(n))


static func has(cards: Array, name: String) -> bool:
	for c in cards:
		if c.name == name:
			return true
	return false


static func is_capstone(c: Dictionary) -> bool:
	return c.tier == "CAPSTONE"


## The cards in the player's deck; the capstone isn't counted (it's never drawn).
static func deck_size(s: Dictionary) -> int:
	return s.items.filter(func(n): return Catalog.mat_card(n) != null and not is_capstone(Catalog.mat_card(n))).size()


static func is_tier1(c: Dictionary) -> bool:
	return c.tier == "MATERIAL"


## 0..3, how far the mat has grown (MAT_GROW_ROUNDS).
static func stage(s: Dictionary) -> int:
	if s.has("demoStage"):  # Quick Rules' challenge and Draft & Craft: a size of their own
		return int(s.demoStage)
	var v := int(s.get("visits", 0))
	var n := 0
	for r in Data.t("MAT_GROW_ROUNDS"):
		if v > r or (v == r and s.get("checkRound") != null and int(s.checkRound) == r):
			n += 1
	return n


## What changes the mat's slots (layout()'s `mods`):
## {caved: slots a station rule blocks (Deep Mine's Cave-In), corner: the extra column's open slots
## (Corner Lot, Metropolis' button)}; {} otherwise.
const CAVE_IN := 2
static func mods(s: Dictionary) -> Dictionary:
	var out := {}
	if DraftStations.rule(s) == "caveIn":
		out.caved = CAVE_IN
	if Badges.has(s, "corner_lot"):
		out.corner = 1
	if DraftCaps.works(s):
		if DraftCaps.slots(s) > 0:  # its button: more slots there (with Corner Lot, one under the other)
			out.corner = int(out.get("corner", 0)) + DraftCaps.slots(s)  # the capstone's older effects aren't the player's here (DraftCaps)
		out.draft = true
		if DraftCaps.is_cap(s, "Maglev Train"):
			out.stack = 3
	return out


## `mods` (mods()): the last open slots blocked; an extra column, its top slot only; draft: no
## capstone's older effect, stack: tier 1 cards to a slot.
static func layout(cards: Array, st: int, mods := {}) -> Dictionary:
	var classic: bool = not mods.has("draft")
	var extra := 1 if classic and has(cards, "Metropolis") else 0
	var corner := int(mods.get("corner", 0))  # the extra slots, down the first extra column, then the next
	var rows := int(Data.t("MAT_SLOTS_ROWS"))
	var base := int(Data.t("MAT_SLOTS_COLS")) + extra
	var cols := base + ceili(corner / float(rows))
	var kinds := []
	for r in rows:
		for c in cols:
			if c >= base:
				kinds.append("full" if (c - base) * rows + r < corner else "locked")
			elif r == 0:
				kinds.append("locked" if st == 0 and c >= 3 + extra else "full")
			else:
				kinds.append("full" if st >= 3 else "top" if st == 2 else "locked")
	var caved := int(mods.get("caved", 0))
	var rocks := {}  # Cave-In's: slot -> the kind it was, shown as a rock card that size (the user, 2026-12-19)
	for i in range(kinds.size() - 1, -1, -1):
		if caved > 0 and kinds[i] != "locked":
			rocks[i] = kinds[i]
			kinds[i] = "locked"
			caved -= 1
	var per_slot: int = mods.get("stack", 3 if classic and has(cards, "Maglev Train") else int(Data.t("MAT_TIER1_PER_SLOT")))
	return {"cols": cols, "kinds": kinds, "perSlot": per_slot, "stage": st, "rocks": rocks}


## Bigger cards first into open slots, then tier 1 cards
## stacked; capstones take no slot (on_mat()). Returns {slot, overflow}.
static func pack(cards: Array, st: int, mods := {}) -> Dictionary:
	var L := layout(cards, st, mods)
	var slot: Array = L.kinds.map(func(k): return {"kind": k})
	var free := func(x) -> bool:
		return x.kind == "full" and not x.has("card") and not x.has("stack")
	var overflow := []
	for idx in cards.size():
		var c: Dictionary = cards[idx]
		if is_tier1(c) or is_capstone(c):
			continue
		var at := -1
		for i in slot.size():
			if free.call(slot[i]):
				at = i
				break
		if at < 0:
			overflow.append(c)
			continue
		slot[at].card = c
		slot[at].idx = idx
	for idx in cards.size():
		var c: Dictionary = cards[idx]
		if not is_tier1(c):
			continue
		var target = null
		for x in slot:
			if x.has("stack") and x.stack.size() < (1 if x.kind == "top" else L.perSlot):
				target = x
				break
		if target == null:
			for x in slot:
				if x.kind == "top" and not x.has("stack"):
					target = x
					break
		if target == null:
			for x in slot:
				if free.call(x):
					target = x
					break
		if target == null:
			overflow.append(c)
			continue
		if not target.has("stack"):
			target.stack = []
		target.stack.append({"card": c, "idx": idx})
	return {"L": L, "slot": slot, "overflow": overflow}


static func fits(cards: Array, st: int, mods := {}) -> bool:
	return pack(cards, st, mods).overflow.is_empty()


static func has_empty_slot(cards: Array, st: int, mods := {}) -> bool:
	return pack(cards, st, mods).slot.any(func(x): return x.kind != "locked" and not x.has("card") and not x.has("stack"))


static func direct_items(c: Dictionary) -> Array:
	var out := []
	for x in c.components:
		if x.kind == "item" and not out.has(x.name):
			out.append(x.name)
	return out


## Counts per station, suit pip and shared component.
static func groups(cards: Array) -> Dictionary:
	var st := {}
	var su := {}
	var cp := {}
	for c in cards:
		var n := 2 if c.get("mark") == "echo" else 1  # a galactic pack's Echo: counts as 2 cards
		for x in c.stations:
			st[x] = st.get(x, 0) + n
		for x in c.pips:
			su[x] = su.get(x, 0) + n
		var me: String = c.get("mirror", c.name)  # a Mirror is its card here
		cp[me] = cp.get(me, 0) + n
		for x in direct_items(c):
			cp[x] = cp.get(x, 0) + n
	return {"st": st, "su": su, "cp": cp}


## groups() under a station rule: Crop Rotation drops the colours'.
static func _ruled(g: Dictionary, rule: String) -> Dictionary:
	if rule == "cropRotation":
		return g.merged({"su": {}}, true)
	return g


## A card's points under a station rule (MECHANICS.md "F2").
static func _ruled_points(c: Dictionary, p: float, rule: String, s: Dictionary) -> float:
	match rule:
		"dayOld": return 0.0 if Util.get_or(s, "lastCheckedMat", []).has(c.name) else p
		"eclipse": return 0.0 if c.pips.has(s.order.get("of")) else p  # the deck's main colour when the station was offered
		"lowBranches": return p * (0.5 if is_tier1(c) else 1.0)  # tier 1 (the user, 2026-12-19; was tier 3)
		"keepOffGrass":  # its two suits (an older save's: Organic and Reactive)
			var two: PackedStringArray = str(s.order.get("of", "organic|reactive")).split("|")
			return p * (0.5 if c.pips.has(two[0]) or c.pips.has(two[1]) else 1.0)
	return p


## The cards among these that score 0 under the station's rule: their points show it.
static func zeroes(s: Dictionary, cards: Array) -> Array:
	var rule := DraftStations.rule(s)
	if not rule in ["dayOld", "eclipse"]:
		return []
	var permit := Badges.permit(s, cards, rule)
	return cards.filter(func(c): return c.name != permit and _ruled_points(c, 1.0, rule, s) == 0).map(func(c): return c.name)


static func combo_tier(k: int) -> int:
	var b := 0
	for t in Data.t("MAT_COMBO_TIERS"):
		if k >= t.k:
			b = int(t.b)
	return b


static func combo_bonus(counts: Dictionary) -> int:
	var n := 0
	for k in counts:
		n += combo_tier(int(counts[k]))
	return n


## The card's whole direct recipe is on the mat too.
## `spare`: ingredients that may be missing (Secret Recipe), one at least there.
## `pantry`: ingredients always there (Fruit Cake's, DraftCaps.pantry()).
static func is_complete(c: Dictionary, cards: Array, spare := 0, pantry := []) -> bool:
	var need := direct_items(c)
	var missing := need.filter(func(n): return not has(cards, n) and not pantry.has(n)).size()
	return not need.is_empty() and missing <= mini(spare, need.size() - 1)


## The recipes complete on the mat whose own item isn't there (the user, 2026-12-27): they pay the item's points
## all the same. [{name, points, items: its parts there}]. An item on the mat is is_complete()'s; a capstone's
## recipe and an item still locked pay nothing.
## Merge Mode: nothing (they're merged instead, DraftMerge).
static func recipes(cards: Array, s: Dictionary) -> Array:
	return [] if DraftMerge.on(s) else makeable(cards, s)


static func makeable(cards: Array, s: Dictionary) -> Array:
	if _recipes.is_empty():
		for c in Data.t("MAT_CARDS"):
			if not is_capstone(c) and direct_items(c).size() >= RECIPE_PARTS:
				_recipes[c.name] = direct_items(c)
	var spare := Badges.spare(s)
	var pantry: Array = DraftCaps.pantry(s)
	var there := {}
	var shown := {}  # a Mirror is its card's item too, never its part
	for c in cards:
		there[c.name] = true
		shown[c.get("mirror", c.name)] = true
	var out := []
	for n in _recipes:
		if shown.has(n):
			continue
		var parts: Array = _recipes[n].filter(func(i): return there.has(i))
		if parts.size() < RECIPE_PARTS or _recipes[n].filter(func(i): return not there.has(i) and not pantry.has(i)).size() > spare:
			continue
		if Data.t("UNLOCKED_BY").has(n) and not Catalog.item_open({"items": [], "mode": ""}.merged(s, true), n):
			continue
		out.append({"name": n, "points": card(s, n).points, "items": parts})
	return out


## Every recipe a score has complete, for the window of those a play made (CollectionFound): {id, name, items, bonus}.
static func recipes_in(cards: Array, sc: Dictionary) -> Array:
	var x := int(sc.get("recipeX", 2)) - 1
	var out := []
	for c in cards:
		if sc.completeNames.has(c.name):
			out.append({"id": "recipe:" + c.name, "name": c.get("mirror", c.name), "items": direct_items(c), "bonus": c.points * (x + (1 if sc.together.complete.has(c.name) else 0))})
	for r in sc.recipes:
		out.append({"id": "recipe:" + r.name, "name": r.name, "items": direct_items(Catalog.mat_card(r.name)), "bonus": r.points * x})
	return out


## The collections in the game: each station's whole set. all: the named ones too (Fruits, Bedrock...), out of
## the game since 2026-12-27 (recipes pay instead) but kept in the data: an old challenge uses them.
static func collections(all := false) -> Array:
	if not all:
		if not collections_on:
			return []
		if _sets.is_empty():
			_sets = collections(true).filter(func(c): return station_of(c) != "")
		return _sets
	if _collections.is_empty():
		for col in Data.t("MAT_COLLECTIONS_RAW"):
			if col.items.all(func(i): return Catalog.mat_card(i) != null):
				var pts := 0.0
				for i in col.items:
					pts += Catalog.mat_card(i).points
				var c: Dictionary = col.duplicate()
				c.bonus = maxf(5, Util.js_round(pts * 0.3))  # at least 5 (the user, 2026-12-03)
				_collections.append(c)
	return _collections


static func completed_in(cards: Array, all := false) -> Array:
	var names := {}  # looked up, not searched: every score goes through all the collections
	for c in cards:
		names[c.name] = true
	var out := []
	for col in collections(all):
		if names.has_all(col.items):
			out.append(col)
	return out


## The station whose whole set this collection is ("Bakery Complete"), or "".
static func station_of(col: Dictionary) -> String:
	if not String(col.name).ends_with(" Complete"):
		return ""
	var nm := String(col.name).trim_suffix(" Complete")
	for st in Data.t("STATION_BG"):
		if String(st).trim_prefix("The ") == nm:
			return st
	return ""


## What the check's plays made by themselves ("anything you make in one
## play counts twice", the user 2026-11-23): for each play in s.matPlays
## whose cards are all in `cards`, its combos, the items complete within it
## and the collections it completed. Derived from the names, never stored.
static func together(cards: Array, s: Dictionary) -> Dictionary:
	var out := {"combo": 0, "combos": [], "complete": [], "cols": []}
	var rule := DraftStations.rule(s)
	var gone := DraftMerge.used(s)
	for all_names in Util.get_or(s, "matPlays", []):
		var names: Array = all_names.filter(func(n): return not gone.has(n))
		var pc: Array = cards.filter(func(c): return names.has(c.name))
		if pc.size() != names.size() or pc.size() < 2:
			continue  # a play not on this mat (a saved layout), or one card alone
		var g := Badges.groups(_ruled(groups(pc), rule), s)
		out.combo += combo_bonus(g.st) + combo_bonus(g.su) + combo_bonus(g.cp)
		for kind in [["station", g.st], ["suit", g.su], ["component", g.cp]]:
			for x in all_groups(kind[1]):
				out.combos.append({"kind": kind[0], "name": x.name, "k": x.k, "bonus": x.bonus})
		for c in pc:
			if is_complete(c, pc, Badges.spare(s), DraftCaps.pantry(s)) and direct_items(c).any(func(i): return has(pc, i)) and not out.complete.has(c.name):  # one real ingredient at least in the play
				out.complete.append(c.name)
		out.cols += completed_in(pc)
	return out


## (points + recipe and collection bonuses) x combo multiplier, with the
## capstone signature rules (and Cruise Ship's, the one non-capstone) and the challenge in force; what a play made by
## itself counts once more (together()).
static func score(cards: Array, s: Dictionary, _ctx: Dictionary) -> Dictionary:
	var classic := not DraftCaps.works(s)  # the older effects; else the capstone's abilities (DraftCaps)
	var maglev := classic and has(cards, "Maglev Train")
	var robot := classic and has(cards, "Robot")
	var homestead := classic and has(cards, "Homestead")
	var pantry: Array = DraftCaps.pantry(s)
	var recipe := 3 if homestead else DraftCaps.recipe_x(s)
	var tg := together(cards, s)
	var rule := DraftStations.rule(s)
	var k := Badges.context(s, cards)
	var spare := Badges.spare(s)
	var permit := Badges.permit(s, cards, rule)
	var merged := DraftMerge.made(s)
	var merge_x: int = int(Data.t("DRAFT_MERGE").x) + recipe - 2  # Fruit Cake's button adds here too
	var base := Badges.flat(s)
	var each := []  # every card's points, for Tall Tree and Telescope
	for c in cards:
		var p: float = c.points + (2 if maglev and is_tier1(c) else 0) + (5 if robot else 0)
		if merged.has(c.name):
			p *= merge_x
		elif is_complete(c, cards, spare, pantry):
			p *= recipe + (1 if tg.complete.has(c.name) else 0)  # with its recipe in one play: x3
		var v := _ruled_points(c, Badges.points(c, p, k), "" if c.name == permit else rule, s)
		base += v
		if not is_capstone(c) and v > 0:  # a card a rule sets to 0 stays 0
			each.append(v)
	if Badges.has(s, "tall_tree") and not each.is_empty():  # before Telescope: the lowest scores as much as this
		var top: float = each.max()
		var grown := top * pow(2, Badges.count(s, "tall_tree"))
		base += grown - top
		each[each.find(top)] = grown
	if Badges.has(s, "telescope") and each.size() >= 2:  # the lowest card scores as much as the highest
		base += each.max() - each.min()
	var cap_points := DraftCaps.points(s)
	base += cap_points
	var g := Badges.groups(_ruled(groups(cards), rule), s)
	var regrown := DraftCaps.regrowth(s)
	if regrown > 0:
		g.st["Old Growth Forest"] = int(g.st.get("Old Growth Forest", 0)) + regrown
	var combo: int = combo_bonus(g.st) + combo_bonus(g.su) + combo_bonus(g.cp) + tg.combo
	var cols := completed_in(cards)
	var col_bonus := 0.0
	for col in cols + tg.cols:
		col_bonus += col.bonus
	var extra := recipes(cards, s)
	for r in extra:
		col_bonus += r.points * (recipe - 1)
	var stations_on := {}
	for c in cards:
		for x in c.stations:
			stations_on[x] = true
	var coral := stations_on.size() if classic and has(cards, "Coral Reef") else 0
	var eco := int(s.get("ecoStreak", 0)) + 1 if classic and has(cards, "Ecosystem") else 0
	# Cruise Ship's Grand Voyage (the user, 2026-11-26; a tier 3 card, not a capstone): +1 per capstone crafted this run.
	var voyage: int = (Badges.held(s).size() if Draft.on(s) else Data.t("CAPSTONES").filter(func(n): return Util.get_or(s, "items", []).has(n)).size()) if has(cards, "Cruise Ship") else 0  # Draft & Craft: +1 a badge (one capstone a run)
	# Space Station's Mission Control (the user, 2026-12-04; was Orbit): +1 per tier 3 card.
	var mission: int = cards.filter(func(c): return c.tier == "CREATION").size() if classic and has(cards, "Space Station") else 0
	var crops: int = groups(cards).su.size() if rule == "cropRotation" else 0  # Crop Rotation: +1 per colour
	crops += cards.filter(func(c): return c.get("mark") == "quasar").size()  # a galactic pack's Quasar: +1 each
	crops += gravity(s)
	var held := held_mult(s, g)
	var cap_mult := DraftCaps.mult(s, cards)
	var badges := Badges.shares(s, cards, cols.size(), g)
	var mult := 1 + combo + coral + eco + voyage + mission + crops + int(badges.values().reduce(func(a, x): return a + x, 0)) + cap_mult + int(held.values().reduce(func(a, x): return a + x, 0))
	var layered: bool = classic and has(cards, "Fruit Cake") and Data.t("ELEMENT_SUIT_LABEL").keys().all(
		func(su): return cards.any(func(c): return c.pips.has(su)))
	var pre := (base + col_bonus) * mult
	var order_mult := Orders.mult_for(cards, s)
	var gold_x := 2 if DraftCaps.doubles(s) else 1
	var complete := cards.filter(func(c): return merged.has(c.name) or is_complete(c, cards, spare, pantry)).map(func(c): return c.name)
	# What each capstone on the mat is doing right now (the combo-row chips); with abilities: the one in use, always.
	var sigs := []
	if not classic and DraftCaps.cap(s) != "":
		sigs.append(DraftCaps.sig(s, cards, complete))
	if not classic:  # the chips below are the older effects' and Cruise Ship's: only its here
		cards = cards.filter(func(c): return c.name == "Cruise Ship")
	if has(cards, "Coral Reef"): sigs.append({"name": "Coral Reef", "label": "+%d" % coral, "on": true})
	if robot: sigs.append({"name": "Robot", "label": "+%d" % (5 * cards.size()), "on": true})
	if homestead: sigs.append({"name": "Homestead", "label": "×3", "on": not complete.is_empty()})
	if maglev: sigs.append({"name": "Maglev Train", "label": "+%d" % (2 * cards.filter(is_tier1).size()), "on": cards.any(is_tier1)})
	if has(cards, "Ecosystem"): sigs.append({"name": "Ecosystem", "label": "+%d" % eco, "on": true})
	if has(cards, "Fruit Cake"): sigs.append({"name": "Fruit Cake", "label": "×2", "on": layered})
	if has(cards, "Metropolis"): sigs.append({"name": "Metropolis", "label": "+2", "on": true})
	if has(cards, "Cruise Ship"): sigs.append({"name": "Cruise Ship", "label": "+%d" % voyage, "on": voyage > 0})
	if has(cards, "Space Station"): sigs.append({"name": "Space Station", "label": "+%d" % mission, "on": mission > 0})
	var out := {"base": base, "colBonus": col_bonus, "mult": mult, "layered": layered, "orderMult": order_mult,
		"combos": {"station": all_groups(g.st), "suit": all_groups(g.su), "component": all_groups(g.cp)},
		"cols": cols, "recipes": extra, "completeNames": complete, "sigs": sigs, "together": tg, "held": held,
		"total": Util.js_round((pre * 2 if layered else pre) * order_mult * gold_x)}
	if gold_x > 1:
		out.goldX = gold_x
	if cap_mult > 0:
		out.capMult = cap_mult
	if cap_points > 0:
		out.capPoints = cap_points
	if not badges.is_empty():
		out.badges = badges  # {id: +n}, on their icons
	if not merged.is_empty():
		out.merged = merged
		out.mergeX = merge_x
	if recipe != 2:
		out.recipeX = recipe  # what the count shows a complete recipe adding (MatCount.score_beats)
	return out


## Draft & Craft's elements held (the user, 2026-12-20): every 3 of a colour, +1 multiplier for
## that colour's combo on the mat; a colour with no combo there adds nothing. {suit: +n}.
static func held_mult(s: Dictionary, g: Dictionary) -> Dictionary:
	var out := {}
	if not Draft.on(s):
		return out
	for su in g.su:
		var n: int = int(Util.get_or(s, "elements", {}).get(su, 0)) / int(Data.t("HELD_PER_MULT"))
		if combo_tier(int(g.su[su])) > 0 and n > 0:
			out[su] = n
	return out


## Gravity's (a galactic pack): +1 multiplier for each such card still in the hand.
static func gravity(s: Dictionary) -> int:
	var h = s.get("hand")
	if not h is Dictionary or not s.has("marks"):
		return 0
	var on: Array = Util.get_or(s, "mat", [])
	return h.get("hand", []).filter(func(n): return not on.has(n) and s.marks.get(n, "") == "gravity").size()


## Every group of 3+, biggest first, then by name.
static func all_groups(counts: Dictionary) -> Array:
	var out := []
	for k in counts:
		if combo_tier(int(counts[k])) > 0:
			out.append({"name": k, "k": int(counts[k]), "bonus": combo_tier(int(counts[k]))})
	out.sort_custom(func(a, b): return a.k > b.k or (a.k == b.k and a.name.nocasecmp_to(b.name) < 0))
	return out
