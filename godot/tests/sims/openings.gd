## Opening decks compared in the real engine: as they are, tier 1 only, tier 1 with a few 10-point tier 2 cards
## of the capstone's station. A typical first display (the best found from 8 random cards of the deck, no capstone
## button) and the tier 3 items the deck has all the parts of. By hand: -- 0 and -- 1.
extends Node

const RUNS := 20  # a capstone
const HAND := 8


func _ready() -> void:
	Progress.autosave = false
	seed(3)
	Game.start_draft()
	var part := int(OS.get_cmdline_user_args()[0])  # 0 or 1: half the capstones, two at a time
	for cap: String in Data.t("CAPSTONES").slice(part * 4, part * 4 + 4):
		var got := {}
		for i in RUNS:
			Game.start_draft()
			var s: Dictionary = Game.state
			s.unseen = []
			s.draft.opts[0] = cap
			Draft.begin(s, cap)
			while Draft.phase(s) == "packs":
				DraftPacks.open_start_pack(s)
			var home: String = Catalog.entry(cap).station
			var deck: Array = s.items.filter(func(n): return n != cap)
			var ones: Array = deck.filter(func(n): return Data.t("ITEM_TIER")[n] == "MATERIAL")
			var fill: Array = Hand._shuffled(_ones(s, home).filter(func(n): return not ones.has(n)))
			var twos: Array = Hand._shuffled(DraftPacks.pool(s, ["COMPONENT"], home, true).filter(func(n): return Catalog.mat_card(n).points <= DraftPacks.FIRST_MOST))
			var kinds := {"now": deck, "tier1": (ones + fill).slice(0, 12)}
			for k in [1, 2]:
				kinds["+%d" % k] = (twos.slice(0, k) + ones + fill).slice(0, 12)
			for k in kinds:
				if not got.has(k):
					got[k] = {"score": [], "t3": 0, "twos": 0}
				var own: Array = kinds[k]
				s.items = [cap] + own
				got[k].score.append(_best(s, Hand._shuffled(own).slice(0, HAND)))
				got[k].twos += own.filter(func(n): return Data.t("ITEM_TIER")[n] == "COMPONENT").size()
				if Data.t("MAT_CARDS").any(func(c): return c.tier == "CREATION" and Mat.direct_items(c).size() >= 2 and Mat.direct_items(c).all(func(p): return own.has(p))):
					got[k].t3 += 1
		var line := cap
		for k in got:
			var sc: Array = got[k].score
			sc.sort()
			line += " | %s: median %d, 150+ %d%%, 350+ %d%%, t3 %d%%, tier2 %.1f" % [k, sc[RUNS / 2], _over(sc, 150), _over(sc, 350), 100 * got[k].t3 / RUNS, got[k].twos / float(RUNS)]
		print(line)
	get_tree().quit(0)


func _over(sc: Array, n: float) -> int:
	return 100 * sc.filter(func(x): return x >= n).size() / RUNS


func _ones(s: Dictionary, home: String) -> Array:
	var out := DraftPacks.pack_pool(s, {"kind": "station", "name": home}, 1, true)
	for su in Data.t("DRAFT_PACK_SUITS")[home]:
		out.append_array(DraftPacks.pack_pool(s, {"kind": "suit", "name": su}, 1, true))
	var one := []
	for n in out:
		if Data.t("ITEM_TIER")[n] == "MATERIAL" and not one.has(n):
			one.append(n)
	return one


func _best(s: Dictionary, hand: Array) -> float:
	var most := 0.0
	for t in 5:
		var cards := []
		var now := 0.0
		for n in Hand._shuffled(hand):
			var c = Mat.card(s, n)
			if Mat.fits(cards + [c], Mat.stage(s)):
				var v: float = Mat.score(cards + [c], s, {}).total
				if v >= now:
					cards.append(c)
					now = v
		most = maxf(most, now)
	return most
