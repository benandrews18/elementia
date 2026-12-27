## A play landing on the Display Mat: the cards fly in and land with weight, the
## board reacts, "+X" flies from them into the Quark Meter, which counts up as it
## arrives. How strong: `power`, 0 to 3 (MatHand.power). Every number is in Juice
## ("Play"), tuned on tools/play_feel.html. It holds up nothing: the next redraw
## or play ends it at once (finish()), everything where it belongs. Low motion:
## only the score counting up, and the combo banner.
class_name PlayShow
extends Control

const FALL := 420.0  # px from the landing where the other cards hop least
const SETTLE := 0.2  # a landed card's bounce
const LINE := 0.25  # a banner of several lines stays this much longer for each
const COLORS := ["#ffd75e", "#fff3c0", "#3fd47a", "#ff9a3c"]

static var _rng := RandomNumberGenerator.new()  # its own: the dice use the global one (Rng)

var mat: DisplayMatScreen
var _banner: Control
var _landed: Control  # the cards down but not settled, over the capstone button that overlaps the board; it jolts with the page
var _moved: Array = []  # what moves in place: put back at the end


## After the play's redraw: `from` the cards' rects in the hand (global), `was` the score before it,
## `tg` the combos it makes by itself (Mat.together), for the banner.
static func start(on: DisplayMatScreen, played: Array, from: Dictionary, was: float, power: int, tg: Dictionary) -> void:
	if App.current == null:
		return
	var show := PlayShow.new()
	show.mat = on
	show.mouse_filter = MOUSE_FILTER_IGNORE
	show.set_meta("flying", true)  # not a window (App.window_open)
	App.current.add_child(show)
	on.play_show = show
	on.tree_exiting.connect(show.queue_free, CONNECT_ONE_SHOT)
	show._run(played.filter(func(n): return on.mat_nodes.get(n) is ItemCard and from.has(n)), from, was, power, tg)


## Over, now: the cards in their places, the score counted.
func finish() -> void:
	for c in _moved:
		if is_instance_valid(c):
			for prop in ["offset_transform_scale", "offset_transform_position"]:
				Juice._tween(c, prop).kill()
			c.offset_transform_scale = Vector2.ONE
			c.offset_transform_position = Vector2.ZERO
			if c is ItemCard:
				c.modulate.a = 1.0
	if is_instance_valid(_banner):
		_banner.queue_free()
	if is_instance_valid(mat):
		mat.play_show = null
		if is_instance_valid(mat._qm):
			mat._qm.settle()
	queue_free()


func _run(names: Array, from: Dictionary, was: float, power: int, tg: Dictionary) -> void:
	var j := Juice.cfg
	var qm := mat._qm
	var gain := roundi(qm.score() - was)
	var lines: int = tg.combos.size() + tg.complete.size() + tg.cols.size()
	var read := 0.0 if lines == 0 else j.play_banner + (lines - 1) * LINE
	if not Juice.on() or names.is_empty():
		qm.count_from(was, 0.0, j.play_count)
		if lines > 0:
			_say(tg)
		_after(maxf(read, j.play_count), finish)
		return
	var step: float = minf(j.play_stagger, 2 * j.play_stagger / maxf(1, names.size() - 1))  # many cards: no longer than 3
	var land := (names.size() - 1) * step + j.play_fly
	var hub := Vector2.ZERO  # the middle of where they land
	_landed = Control.new()
	_landed.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_landed)
	for i in names.size():
		var to: ItemCard = mat.mat_nodes[names[i]]
		var dest := App.current.local_rect(to.get_global_rect())
		hub += dest.get_center() / names.size()
		_fly(names[i], App.current.local_rect(from[names[i]]), dest, to, i * step, power)
	_after(land + SETTLE, func():  # all at once: onto the board
		_landed.queue_free()
		for n in names:
			if is_instance_valid(mat.mat_nodes.get(n)):
				mat.mat_nodes[n].modulate.a = 1.0)
	_after(land, func():
		Juice.buzz(power == 3)
		if power >= 2:
			Sfx.play("stamp")
		if lines > 0:
			_say(tg)
		_sparks(hub, j.play_sparks[power]))
	_jolt(j.play_jolt[power], land)
	if j.play_ripple[power] > 0:
		_ripple(names, hub, j.play_ripple[power], land)
	if gain == 0:
		qm.count_from(was, land, 0.0)
		_after(maxf(land + 0.3, land + read), finish)
		return
	var hit := land + j.play_hold + j.play_to_meter
	_plus(gain, hub, land, power)
	qm.count_from(was, hit, j.play_count)
	_after(hit, func():
		Sfx.play("total" if power == 3 else "note")
		MatCount.bounce(qm.total_label(), 1 + (j.play_land[power] - 1) * 1.5))
	_after(maxf(hit + j.play_count + 0.1, land + read), finish)


func _after(secs: float, then: Callable) -> void:
	var tw := create_tween()  # goes with the show
	tw.tween_interval(maxf(secs, 0.001))
	tw.tween_callback(then)


## What moves in place moves by its offset: drawn only, taps and layout stay.
func _move(c: Control, prop: String) -> Tween:
	if not _moved.has(c):
		_moved.append(c)
	c.offset_transform_enabled = true
	return Juice._tween(c, prop)


## One card: up from the hand, grown over the board, then slammed into its slot.
func _fly(n: String, a: Rect2, b: Rect2, to: ItemCard, delay: float, power: int) -> void:
	var j := Juice.cfg
	var card := ItemCard.make(n, {"size": true, "hand": true})  # as in the hand all the way: its slot's shape (a small card's is flat) only once it's there
	card.size = a.size
	card.pivot_offset = a.size / 2
	card.position = a.position
	var end := sqrt(b.get_area() / a.get_area())  # as big as its slot, whatever the shape
	var there := b.get_center() - a.size / 2
	Juice._ignore_mouse(card)
	add_child(card)
	to.modulate.a = 0.0  # shows once they have all settled (_run)
	_moved.append(to)
	var up: float = j.play_fly * 0.6
	var tw := card.create_tween().set_trans(Tween.TRANS_QUAD)
	tw.tween_interval(maxf(delay, 0.001))
	tw.tween_property(card, "position", there.lerp(card.position, 0.25) - Vector2(0, 14), up).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(card, "scale", Vector2.ONE * end * j.play_lift[power], up).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "position", there, j.play_fly - up).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(card, "scale", Vector2.ONE * end, j.play_fly - up).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		card.queue_free()
		var down := ItemCard.make(n, to.opts)  # as on the board
		down.size = b.size
		down.position = b.position
		down.pivot_offset = b.size / 2
		Juice._ignore_mouse(down)
		_landed.add_child(down)
		down.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).tween_property(down, "scale", Vector2.ONE, SETTLE).from(Vector2.ONE * (1 + (j.play_land[power] - 1) / 2)))  # evenly: a card never bends (the user, 2026-12-26)


## The board knocked down and springing back.
func _jolt(px: float, land: float) -> void:
	if px <= 0 or not is_instance_valid(mat.page):
		return
	var t := Juice.cfg.play_jolt_time
	for c in [mat.page, _landed]:
		var tw := _move(c, "offset_transform_position").set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_interval(land)
		for s in [[1.0, 0.15], [-0.5, 0.3], [0.2, 0.27], [0.0, 0.28]]:
			tw.tween_property(c, "offset_transform_position", Vector2(0, px * s[0]), t * s[1])


## The other cards hop, the nearest first, as a ring spreads from the landing.
func _ripple(names: Array, hub: Vector2, px: float, land: float) -> void:
	var speed := Juice.cfg.play_speed
	for n in mat.mat_nodes:
		var c = mat.mat_nodes[n]
		if names.has(n) or not c is ItemCard:
			continue
		var far := App.current.local_rect(c.get_global_rect()).get_center().distance_to(hub)
		var h := px * maxf(0.35, 1 - far / FALL)
		var tw := _move(c, "offset_transform_position").set_trans(Tween.TRANS_QUAD)
		tw.tween_interval(land + far / speed)
		tw.tween_property(c, "offset_transform_position", Vector2(0, -h), 0.128).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "offset_transform_position", Vector2(0, h * 0.15), 0.112).set_ease(Tween.EASE_IN)
		tw.tween_property(c, "offset_transform_position", Vector2.ZERO, 0.08).set_ease(Tween.EASE_OUT)
	var ring := Control.new()
	ring.draw.connect(func(): ring.draw_arc(ring.size / 2, 28, 0, TAU, 64, Color("#fff3c0"), 5))
	ring.size = Vector2(60, 60)
	ring.pivot_offset = ring.size / 2
	ring.position = hub - ring.size / 2
	ring.mouse_filter = MOUSE_FILTER_IGNORE
	ring.scale = Vector2.ONE * 0.3
	ring.modulate.a = 0.0
	add_child(ring)
	var out := 180 / speed + 0.12
	var rt := ring.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	rt.tween_interval(land)
	rt.tween_property(ring, "scale", Vector2.ONE * 6, out)
	rt.parallel().tween_property(ring, "modulate:a", 0.0, out).from(0.9)


func _sparks(at: Vector2, count: int) -> void:
	for i in count:
		var p := Panel.new()
		p.add_theme_stylebox_override("panel", Tok.box(Color(COLORS[i % COLORS.size()]), 8, 2, Color("#7a3d0a")))
		p.size = Vector2(17, 17)
		p.pivot_offset = p.size / 2
		p.position = at - p.size / 2
		p.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(p)
		var t := _rng.randf_range(0.42, 0.6)
		var tw := p.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(p, "position", p.position + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(50, 170), t)
		tw.tween_property(p, "scale", Vector2.ONE * 0.35, t).from(Vector2.ONE * 1.2)
		tw.tween_property(p, "modulate:a", 0.0, t).set_ease(Tween.EASE_IN)


## "+X" pops out of the landing, waits, and flies into the meter's total.
func _plus(gain: int, at: Vector2, land: float, power: int) -> void:
	var j := Juice.cfg
	var px: int = j.play_text[power]
	var l := Tok.label(("+" if gain > 0 else "-") + Util.thousands(absi(gain)), px, Color.WHITE, 900)
	l.add_theme_color_override("font_outline_color", (Tok.OK if gain > 0 else Tok.BAD).darkened(0.35))
	l.add_theme_constant_override("outline_size", 6 + px / 8)
	l.mouse_filter = MOUSE_FILTER_IGNORE
	l.z_index = 1  # over the sparks
	add_child(l)
	l.size = l.get_minimum_size()
	l.pivot_offset = l.size / 2
	l.position = at - l.size / 2
	l.position.x = clampf(l.position.x, 6, maxf(6, App.current.size.x - l.size.x - 6))
	l.scale = Vector2.ZERO
	var goal := App.current.local_rect(mat._qm.total_label().get_global_rect()).get_center() - l.size / 2
	var tw := l.create_tween().set_trans(Tween.TRANS_QUAD)
	tw.tween_interval(land)
	tw.tween_property(l, "scale", Vector2.ONE * 1.2, j.play_hold * 0.6).from(Vector2.ONE * 0.2).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "scale", Vector2.ONE, j.play_hold * 0.4).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "position", goal, j.play_to_meter).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(l, "scale", Vector2.ONE * minf(1, 16.0 / px), j.play_to_meter).set_ease(Tween.EASE_IN)
	tw.tween_callback(l.queue_free)


func _say(tg: Dictionary) -> void:
	_banner = mat.hand._together_banner(tg)
