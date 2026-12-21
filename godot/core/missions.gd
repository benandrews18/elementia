## Missions (MECHANICS.md "Missions"; the user, 2026-12-03): start partway
## through a run, reach the goal within its turns. The missions are MISSIONS
## in game_data.json: {id, name, start (station), items, elements, craft
## (the items to make) or score (on a mat of size `mat`), turns: the most for
## 3 stars, for 2, and the limit}. tests/sims/missions_sim.gd finds their fewest turns.
class_name Missions


static func by_id(id: String) -> Dictionary:
	for m in Data.t("MISSIONS"):
		if m.id == id:
			return m
	return {}


## The mission this run is, {} when it isn't one.
static func of(s: Dictionary) -> Dictionary:
	return by_id(str(s.get("mission", ""))) if s.get("mode") == "mission" else {}


static func limit(m: Dictionary) -> int:
	return int(m.turns[2])


static func stars(m: Dictionary, turns: int) -> int:
	return 3 if turns <= int(m.turns[0]) else 2 if turns <= int(m.turns[1]) else 1


static func reached(m: Dictionary, s: Dictionary) -> bool:
	if m.has("score"):
		return Mat.score(Mat.on_mat(s), s, {}).total >= float(m.score)
	return m.craft.all(func(n): return Catalog.owns(s, n))


## What to do; icons: with {emoji} tokens (ParchDialog.emojify).
static func goal(m: Dictionary, icons := true) -> String:
	if m.has("score"):
		return "Score %d on your Display Mat" % int(m.score)
	return "Craft " + " and ".join(m.craft.map(func(n): return "{%s} %s" % [Data.t("ITEM_EMOJI")[n], n] if icons else n))


## The dice of this turn at this station: the same on every try.
static func dice(s: Dictionary) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s|%d|%s" % [s.mission, int(s.visits), s.visitLog[-1].station])
	return r


## The end-game cards it uses: the capstones that open them.
static func needs_seen(m: Dictionary) -> Array:
	var by: Dictionary = Data.t("UNLOCKED_BY")
	return (m.items + m.get("craft", [])).filter(func(n): return by.has(n)).map(func(n): return by[n])
