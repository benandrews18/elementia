## Merge Mode (MECHANICS.md "F18"): Draft & Craft where the parts of a recipe on the display can be merged into its
## item, for this challenge only: the parts leave the display (s.mat), the item takes their place; the deck
## (s.items) never changes. A merged item scores x3 (DRAFT_MERGE's "x"); a recipe whose item isn't displayed pays nothing. No silver or
## gold cards: what gives them is off (DRAFT_MERGE's "off").
## s.draft.merges: this challenge's, oldest first: [{item, parts, was: the display before, plays: how many by then}]; absent: not this mode
## Duel Mode's players also have s.had, every card they've played or made: a part that isn't on the display comes from
## there and stays there, and an item in it can't be made again.
class_name DraftMerge


static func on(s: Dictionary) -> bool:
	return Draft.on(s) and s.draft.has("merges")


## Is this capstone, badge or galactic effect (kind: "caps", "badges", "galactic") in the run's mode?
static func allows(s: Dictionary, kind: String, id: String) -> bool:
	return not on(s) or not Data.t("DRAFT_MERGE").off[kind].has(id)


static func _merges(s: Dictionary) -> Array:
	return s.draft.merges if on(s) else []


## The parts merged away this challenge.
static func used(s: Dictionary) -> Array:
	return _merges(s).reduce(func(a, m): return a + m.parts, [])


## The merged items on the display (one merged again since into a bigger one isn't).
static func made(s: Dictionary) -> Array:
	var ms := _merges(s)
	return range(ms.size()).filter(func(i): return not ms.slice(i + 1).any(func(m): return m.parts.has(ms[i].item))).map(func(i): return ms[i].item)


## What the display's cards can be merged into: Mat.makeable()'s, each with fits: there's room for it.
static func options(s: Dictionary) -> Array:
	if not on(s) or not s.get("hand") is Dictionary:
		return []
	var had: Array = s.get("had", [])
	var cards := Mat.on_mat(s)
	cards += had.filter(func(n): return not s.mat.has(n)).map(func(n): return Mat.card(s, n))
	return Mat.makeable(cards, s).filter(func(r): return not had.has(r.name)).map(func(r): return r.merged({"fits": _fits(after(s, r.name, r.items))}))


## The same for the player to choose from, each with gain: what it would change in the score; the best first.
static func choices(s: Dictionary, ctx: Dictionary) -> Array:
	var now: float = Mat.score(Mat.on_mat(s), s, ctx).total
	var all := options(s).map(func(r):
		var t := after(s, r.name, r.items)
		return r.merged({"gain": roundi(Mat.score(Mat.on_mat(t), t, ctx).total - now)}))
	all.sort_custom(func(a, b): return a.gain > b.gain)
	return all


static func _fits(s: Dictionary) -> bool:
	return Mat.fits(Mat.on_mat(s), Mat.stage(s), Mat.mods(s))


## The run with these parts merged into the item, a copy (the preview's too).
static func after(s: Dictionary, name: String, parts: Array) -> Dictionary:
	var mat: Array = s.mat.duplicate()
	var there := parts.filter(func(n): return mat.has(n))
	if there.is_empty():
		mat.append(name)
	else:
		mat[mat.find(there[0])] = name
	mat = mat.filter(func(n): return not parts.has(n))
	var m := {"item": name, "parts": parts, "was": s.mat, "plays": Util.get_or(s, "matPlays", []).size()}
	return s.merged({"mat": mat, "draft": s.draft.merged({"merges": s.draft.merges + [m]}, true)}, true)


static func merge(s: Dictionary, name: String) -> bool:
	for r in options(s):
		if r.name == name and r.fits:
			var t := after(s, name, r.items)
			s.mat = t.mat
			s.draft.merges = t.draft.merges
			Draft.note(s, "merge", name, r.items)
			return true
	return false


## The last merge can be taken back until the next play.
static func can_undo(s: Dictionary) -> bool:
	return not _merges(s).is_empty() and s.get("hand") is Dictionary and int(s.draft.merges[-1].plays) == Util.get_or(s, "matPlays", []).size()


static func undo(s: Dictionary) -> bool:
	if not can_undo(s):
		return false
	var m: Dictionary = s.draft.merges.pop_back()
	s.mat = m.was
	Draft.note(s, "unmerge", m.item)
	return true


## Still something to do with a full display.
static func waits(s: Dictionary) -> bool:
	return can_undo(s) or options(s).any(func(r): return r.fits)
