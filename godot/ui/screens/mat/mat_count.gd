## The Lock-In count: the meter builds up one scoring beat at a time, the cards
## and chips bouncing. Draft & Craft's rival stations count here too.
class_name MatCount
extends Node

@onready var mat: DisplayMatScreen = get_parent()
var _rival_top: Control  # its header, over the meter
var _beat: Control  # its "Score to Beat", till the player's turn
var quiet := false  # the showdown's station: no sounds while the player's count plays
var showdown := false  # counted beside the player's (Showdown): no "Score to Beat" after
var clock: Object  # the showdown's: both counts beat on its `tick` together (the user, 2026-12-17)
var quiet_until := 0  # the showdown's station: silent for the beats the player's also has, then heard


## A station's display to beat (the user, 2026-12-04): its header covers the
## meter, but for the points; its cards wait to come in (play_lock_in()).
func _rival_head() -> void:
	var foot := mat.top + QuarkMeter.H + 3
	_rival_top = Control.new()
	_rival_top.size = Vector2(mat.size.x, foot)
	_rival_top.set_meta("cmp", "rival:head")
	var from := StationScreen.make()
	for part in ["Head", "Icon", "Title", "ShopLine"]:
		var n: Control = from.get_node("Scroll/Page/" + part)
		n.get_parent().remove_child(n)
		n.owner = null
		_rival_top.add_child(n)
	from.free()
	var st := Catalog.station(mat.rival.station)
	_rival_top.get_node("Head").offset_bottom = foot
	_rival_top.get_node("ShopLine").position.y = foot - 1.5
	var ic: TextureRect = _rival_top.get_node("Icon")
	ic.texture = Data.icon(st.emoji)
	ic.set_deferred("size", Vector2(36, 36))
	ic.position = Vector2(8, (foot - 36) / 2)
	var t: Label = _rival_top.get_node("Title")
	t.position = Vector2(52, 0)
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mat.tally = QuarkMeter.new()
	mat.tally.bare = true
	mat.tally.position = mat._qm.position
	mat.tally.size = mat._qm.size
	_rival_top.add_child(mat.tally)
	mat.tally.show_score(mat.rival.score, Orders.tiers(Orders.check_round(Game.state)))  # as wide as its points get
	var room := mat.tally.position.x + mat.tally.total_label().position.x - 8 - t.position.x
	mat.tally.show_score(0, Orders.tiers(Orders.check_round(Game.state)))
	StationScreen.title(t, st.name, t.position.x + room + StationScreen.GEAR_ROOM + 6)
	t.set_deferred("size", Vector2(room, foot - 3))
	mat.body.add_child(_rival_top)
	for c in mat.mat_nodes.values() + mat.chip_nodes.values():
		c.modulate.a = 0.0


## Its cards fly in from the right, one after another, into their slots.
func _rival_in() -> void:
	var i := 0
	for c: Control in mat.mat_nodes.values():
		c.modulate.a = 1.0
		if Juice.on():
			var to := c.position.x
			c.position.x += mat.size.x
			c.create_tween().tween_property(c, "position:x", to, 0.4).set_delay(i * 0.09).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		i += 1
	await get_tree().create_timer(0.5 + i * 0.09 if Juice.on() else 0.0, false).timeout
	if not is_instance_valid(mat):
		return
	for c: Control in mat.chip_nodes.values():
		c.modulate.a = 1.0
		bounce(c)


func _loud(i: int) -> bool:
	return not quiet and i >= quiet_until


## The station's count done: its combo icons give way to "Score to Beat: X",
## held a moment so the player sees what the count was for (the user, 2026-12-16).
func _to_beat(total: float) -> void:
	var row: Array = mat.chip_row.filter(func(c): return is_instance_valid(c))
	if row.is_empty():
		return
	var y: float = row.map(func(c): return c.position.y).min()
	var l := Tok.label("Score to Beat: " + Util.thousands(int(total)), 17, Tok.INK, 900)
	l.set_meta("cmp", "rival:beat")
	l.size = Vector2(mat.size.x, 40)
	l.position = Vector2(0, y)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.pivot_offset = l.size / 2
	mat.body.add_child(l)
	for c: Control in row:
		c.modulate.a = 0.0
	bounce(l, 1.25)
	Sfx.play("total")
	_beat = l
	await get_tree().create_timer(1.4 if Juice.on() else 0.0, false).timeout


## Swept off to the left, the header up off the meter: the player's turn.
func rival_out(done: Callable) -> void:
	var over := func():
		if is_instance_valid(_beat):
			_beat.queue_free()
		mat.rival = {}
		mat.playing = false
		mat._redraw()
		done.call()
	if not Juice.on():
		over.call()
		return
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	var i := 0
	for c: Control in mat.mat_nodes.values():
		tw.tween_property(c, "position:x", c.position.x - mat.size.x * 1.2, 0.4).set_delay(i * 0.04)
		i += 1
	for c: Control in mat.chip_nodes.values():
		tw.tween_property(c, "modulate:a", 0.0, 0.3)
	if is_instance_valid(_beat):
		tw.tween_property(_beat, "modulate:a", 0.0, 0.3)
	tw.tween_property(_rival_top, "position:y", -_rival_top.size.y - 10, 0.4).set_delay(0.3)
	tw.chain().tween_callback(over)


## The Lock-In count: the meter drops to 0 and builds
## back up one scoring beat at a time (score_beats()), bouncing the cards and
## chips each beat is for; then it snaps to the real total, the Quarks
## bounce, and on_done runs. Collections locked in for the first time are
## discovered on the way (one Star each).
## shortcut: a first-time collection bounces the "!" chip instead of
## revealing its own chip, fine until the collections row gets its reveal.
func play_lock_in(on_done: Callable) -> void:
	mat.playing = true
	var cards := mat.shown()
	var sc := mat.score(cards)
	var beats := all_beats(Game.state, Game.ctx) if mat.rival.is_empty() else score_beats(cards, sc)
	var tiers := Orders.tiers(Orders.check_round(Game.state))
	var qm := mat._qm
	if not mat.rival.is_empty():
		qm = mat.tally
		if not showdown:  # the showdown's display came in whole
			await _rival_in()
		if not is_instance_valid(mat):
			return
	var hurry: Hurry = null if showdown else Hurry.on(self)  # the showdown has its own, over both counts
	qm.show_score(0, tiers)
	var pts := 0.0
	var mult := 1.0
	var n_pts := 0  # the count's notes climb (Sfx.STEPS)
	var n_mult := 0
	for i in beats.size():
		if clock != null and i > 0:
			await clock.tick
		else:
			await get_tree().create_timer(0.22 if i > 0 else 0.0, false).timeout
		if not is_instance_valid(mat):
			return
		var b: Dictionary = beats[i]
		var kind: String = String(b.get("chip", "")).get_slice(":", 0)
		var what: String = String(b.get("chip", "")).get_slice(":", 1)
		for k in b.cards.size():
			var n: String = b.cards[k]
			var node = mat.mat_nodes.get(n, mat.chip_nodes.get("cap:" + n))
			# The card a beat is for: a full bounce. One there for a combo or
			# a recipe: a smaller one, its matching icon bouncing big (the user, 2026-12-10).
			var itself: bool = n == what if kind == "component" else kind == "collection" or (kind == "" and k == 0)
			bounce(node, 1.3 if itself else 1.12)
			if node is ItemCard and kind in ["suit", "station"]:
				for ic in node.icons_for(kind, what):
					bounce(ic, 1.7)
		if b.has("held"):
			var ring = mat.buttons.suit_ring(b.held)
			bounce(ring, 1.6)
			_beat_pop(ring, b)
		elif b.has("badge"):
			var badge = mat.badge_chips.get(b.badge)
			bounce(badge)
			if b.points + b.mult > 0:
				_beat_pop(badge, b)
			for c in b.chips:
				bounce(mat.chip_nodes.get(c))
		elif not b.cards.is_empty():
			_beat_pop(mat.mat_nodes.get(b.cards[0], mat.chip_nodes.get("cap:" + b.cards[0])), b)
		if b.has("chip"):
			bounce(mat.chip_nodes.get(b.chip, mat.chip_nodes.get("new") if b.chip == "collection" else null))
		if b.points != 0:
			if _loud(i):
				Sfx.play("note", n_pts)
			n_pts += 1
		if b.mult != 0:
			if _loud(i):
				Sfx.play("mult", n_mult)
			n_mult += 1
		pts += b.points
		mult += b.mult
		qm.show_score(pts * mult, tiers)
		bounce(qm.total_label())
	await get_tree().create_timer(0.38 + 0.15, false).timeout
	qm.show_score(sc.total, tiers)
	if _loud(beats.size()):
		Sfx.play("total")
	bounce(qm.total_label())
	bounce(mat.chip_nodes.get("order"))
	await get_tree().create_timer(0.38 + 0.3, false).timeout
	if not mat.rival.is_empty() and not showdown:
		await _to_beat(sc.total)
		if not is_instance_valid(mat):
			return
	for col in sc.cols if mat.rival.is_empty() else []:
		if not Util.get_or(Progress.prefs, "everUnlockedMatCollections", []).has(col.id):
			Progress.discover_collection(col.id)
	if hurry != null:
		hurry.queue_free()
	on_done.call()


## The player's own mat: its beats without the badges, then one for each badge
## that changes the score, what it adds to those before it, with the combos it
## makes or grows and the recipes it completes (the user, 2026-12-12).
static func all_beats(s: Dictionary, ctx: Dictionary) -> Array:
	var ids := Badges.scoring(s)
	var others := Badges.held(s).filter(func(id): return not ids.has(id))
	var score := func(k: int) -> Dictionary:  # with the first k of them
		var t := s if ids.is_empty() else s.merged({"draft": s.draft.merged({"badges": others + ids.slice(0, k)}, true)}, true)
		return {"cards": Mat.on_mat(t), "sc": Mat.score(Mat.on_mat(t), t, ctx)}
	var was: Dictionary = score.call(0)
	var beats := score_beats(was.cards, was.sc)
	was = was.sc
	for i in ids.size():
		var sc: Dictionary = score.call(i + 1).sc
		var points: float = sc.base + sc.colBonus - was.base - was.colBonus
		if points != 0 or sc.mult != was.mult or sc.layered != was.layered:  # Layers: doubles the Quarks
			var chips := []
			for kind in sc.combos:
				for g in sc.combos[kind]:
					if not was.combos[kind].has(g):
						chips.append(kind + ":" + g.name)
			var cards: Array = sc.completeNames.filter(func(n): return not was.completeNames.has(n))
			if points != 0:  # its points join the points before the multiplier's beats (the user, 2026-12-16)
				_add_points(beats, {"cards": cards, "points": points, "mult": 0, "badge": ids[i], "chips": []})
			if sc.mult != was.mult or (points == 0 and sc.layered != was.layered):
				beats.append({"cards": [] if points != 0 else cards, "points": 0, "mult": sc.mult - was.mult, "badge": ids[i], "chips": chips})
		was = sc
	if was.has("goldX"):  # the capstone's set complete: everything again, on its icon
		beats.append({"cards": [DraftCaps.cap(s)], "points": 0, "mult": was.mult * (was.goldX - 1), "say": "×%d" % was.goldX})
	return beats


## Every card's points; every complete recipe again
## (the card and its ingredients); each completed collection's bonus; each
## station / suit / component combo's multiplier; then whatever the
## capstone signatures add, as one points beat and one multiplier beat.
static func score_beats(cards: Array, sc: Dictionary) -> Array:
	var beats := []
	for c in cards:
		beats.append({"cards": [c.name], "points": c.points, "mult": 0})
	for c in cards:
		if sc.completeNames.has(c.name):  # Secret Recipe's too
			var need := Mat.direct_items(c)
			var x: int = sc.mergeX if sc.get("merged", []).has(c.name) else int(sc.get("recipeX", 2))
			beats.append({"cards": [c.name] + cards.filter(func(m): return need.has(m.name)).map(func(m): return m.name), "points": c.points * (x - 1), "mult": 0})
	for r in sc.get("recipes", []):  # complete, its item not there: the parts bounce
		beats.append({"cards": r.items, "points": r.points * (int(sc.get("recipeX", 2)) - 1), "mult": 0})
	for col in sc.cols:
		beats.append({"cards": cards.filter(func(c): return col.items.has(c.name)).map(func(c): return c.name), "points": col.bonus, "mult": 0, "chip": "collection"})
	for kind in ["station", "suit", "component"]:
		for g in sc.combos[kind]:
			var members: Array = cards.filter(func(c): return (c.stations.has(g.name) if kind == "station"
				else c.pips.has(g.name) if kind == "suit" else c.name == g.name or Mat.direct_items(c).has(g.name)))
			beats.append({"cards": members.map(func(c): return c.name), "points": 0, "mult": g.bonus, "chip": kind + ":" + g.name})
	for su in sc.get("held", {}):  # the elements held (the user, 2026-12-20): they bounce on the strip, no chip of their own
		beats.append({"cards": [], "points": 0, "mult": sc.held[su], "held": su})
	# Made inside one play: counted again (Mat.together).
	var tg: Dictionary = sc.get("together", {"combos": [], "complete": [], "cols": []})
	for g in tg.combos:
		var members: Array = cards.filter(func(c): return (c.stations.has(g.name) if g.kind == "station"
			else c.pips.has(g.name) if g.kind == "suit" else c.name == g.name or Mat.direct_items(c).has(g.name)))
		beats.append({"cards": members.map(func(c): return c.name), "points": 0, "mult": g.bonus, "chip": g.kind + ":" + g.name})
	for c in cards:
		if tg.complete.has(c.name) and sc.completeNames.has(c.name):
			beats.append({"cards": [c.name] + Mat.direct_items(c).filter(func(n): return Mat.has(cards, n)), "points": c.points, "mult": 0})
	for col in tg.cols:
		beats.append({"cards": cards.filter(func(c): return col.items.has(c.name)).map(func(c): return c.name), "points": col.bonus, "mult": 0, "chip": "collection"})
	if sc.has("capPoints"):  # Ecosystem's discard pile: its ability at the mat's corner bounces
		_add_points(beats, {"cards": [DraftCaps.cap(Game.state)], "points": sc.capPoints, "mult": 0})
	var sig := func(names: Array) -> Array: return cards.filter(func(c): return names.has(c.name)).map(func(c): return c.name)
	var pts := 0.0
	var mult := 0.0
	for b in beats:
		pts += b.points
		mult += b.mult
	if sc.base + sc.colBonus - pts != 0:
		_add_points(beats, {"cards": sig.call(["Robot", "Homestead", "Maglev Train"]), "points": sc.base + sc.colBonus - pts, "mult": 0})
	if sc.mult - 1 - mult != 0:
		beats.append({"cards": sig.call(["Coral Reef", "Ecosystem", "Space Station"]), "points": 0, "mult": sc.mult - 1 - mult})
	return beats


## A points beat, counted before the first multiplier beat (points are summed, then multiplied).
static func _add_points(beats: Array, b: Dictionary) -> void:
	var at := beats.size()
	for i in beats.size():
		if beats[i].mult != 0:
			at = i
			break
	beats.insert(at, b)


## A punch with weight (the user, 2026-11-26: Balatro-like, not a glide):
## snaps to 1.3x in 70 ms, then springs back past 1 and settles (elastic).
## A new punch on the same node replaces the one running.
static func bounce(c, k := 1.3) -> void:
	if not is_instance_valid(c) or Juice.calm():
		return
	c.pivot_offset = c.size / 2
	var tw: Tween = Juice._tween(c, "scale")
	tw.tween_property(c, "scale", Vector2(k, k), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "scale", Vector2.ONE, 0.36).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## A Lock-In beat's "+points" or "+×mult" pops out over its first card,
## overshooting, then drifts up and fades.
func _beat_pop(on: Control, b: Dictionary) -> void:
	if not is_instance_valid(on) or not Juice.on() or App.current == null:
		return
	var pts: bool = b.points != 0
	var l := Tok.label(b.say if b.has("say") else ("+%s" % MatChips._num(b.points)) if pts else ("+×%s" % MatChips._num(b.mult)), 20, Color.WHITE if pts else Tok.STAR_GOLD, 900)
	l.add_theme_color_override("font_outline_color", Tok.OK.darkened(0.35) if pts else Color("#4a2f8a"))
	l.add_theme_constant_override("outline_size", 6)
	l.size = l.get_minimum_size()
	var r := App.current.local_rect(on.get_global_rect())
	l.position = Vector2(r.get_center().x - l.size.x / 2, r.position.y - l.size.y * 0.4)
	l.pivot_offset = l.size / 2
	l.scale = Vector2(0.3, 0.3)
	App.current.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.12)
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 26, 0.36).set_delay(0.28)
	tw.tween_property(l, "modulate:a", 0.0, 0.36).set_delay(0.28)
	tw.chain().tween_callback(l.queue_free)
