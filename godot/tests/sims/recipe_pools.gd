## The cards every pack can hold and 640 real openings, for recipe_hunt.py (writes build/recipe_pools.json).
extends Node
func _ready() -> void:
	Progress.autosave = false
	seed(1)
	Game.start_draft()
	var s: Dictionary = Game.state
	s.unseen = []
	var out := {"pools": {}, "starts": [], "cap": []}
	var caps: Array = Data.t("CAPSTONES")
	for i in 640:
		Game.start_draft()
		s = Game.state
		s.unseen = []
		var cap: String = caps[i % 8]
		s.draft.opts[0] = cap
		Draft.begin(s, cap)
		while Draft.phase(s) == "packs":
			DraftPacks.open_start_pack(s)
		out.starts.append(s.items.filter(func(n): return n != cap))
		out.cap.append(Catalog.entry(cap).station)
	s.items = []
	for t in [1, 2, 3]:
		for st in Data.t("STATION_BY_NAME"):
			out.pools["station|%s|%d" % [st, t]] = DraftPacks.pack_pool(s, {"kind": "station", "name": st}, t)
		for su in Data.t("ELEMENT_SUIT_LABEL"):
			out.pools["suit|%s|%d" % [su, t]] = DraftPacks.pack_pool(s, {"kind": "suit", "name": su}, t)
	out.cards = {}
	for c in Data.t("MAT_CARDS"):
		if not Mat.is_capstone(c):
			out.cards[c.name] = {"tier": c.tier, "pts": c.points, "parts": Mat.direct_items(c), "stations": c.stations, "pips": c.pips}
	out.locked = Data.t("UNLOCKED_BY")
	FileAccess.open("res://build/recipe_pools.json", FileAccess.WRITE).store_string(JSON.stringify(out))
	print("DONE")
	get_tree().quit(0)
