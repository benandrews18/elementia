## Draft & Craft: stations to choose from as big round icons, each with its 3
## element suits on its border, round the top (the user, 2026-12-13). One tap pops it: it
## squashes, swells and bursts, `picked` on the burst; the others go. It
## frees itself. The next station on the board (DraftBoard); where a challenge's
## elements are gathered (RollPopup), something to do there instead, on a
## rounded square: DraftPay.action() (the user, 2026-12-13).
class_name StationPick
extends Control

signal picked(station: String)

var ask := Callable()  # (station, go): a tap asks first, go.call() pops it (the next station; the user, 2026-12-14)

const GAP := 10.0
const MOST := 118.0  # an icon's width, on a phone
const LONE := 1.5  # a lone one is this much bigger (the user, 2026-12-13)
const SUIT := 0.255  # a suit's size, of the icon's
const ARC := 0.46  # how far from the icon's middle the suits stand: on its border (the user, 2026-12-13)

var burst_at := Vector2.ZERO  # where it popped, in its parent
var _popped := false
var each := false  # a beaten station's activities: each tapped in turn, the others stay (the user, 2026-12-16)
var picked_i := -1  # the one that popped, of `stations`
var _acts := false  # activities: the others go at once (the user, 2026-12-16)


## w: the room it has across; ink: the names' colour; actions: each station's [name, icon], shown in its place.
static func make(stations: Array, w: float, ink: Color, actions: Array = []) -> StationPick:
	var p := StationPick.new()
	var d := minf(MOST * Tok.up(1.35), (w - 2 * GAP) / 3) * (LONE if stations.size() == 1 else 1.0)
	var suit := d * SUIT
	var top := d * (ARC + SUIT / 2 - 0.5)  # how far the middle suit stands over the rim
	var lines := 1
	var names := actions.map(func(a): return a[0]) if actions else stations.map(Draft.short)
	var px := 13 if actions else 14  # longer names, kept apart
	for n in names:  # Old Growth Forest takes two
		if Tok.font(900).get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > d + GAP:
			lines = 2
	p.size = Vector2(w, top + d + 4 + 18 * lines)
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p._acts = not actions.is_empty()
	for i in stations.size():
		var st: String = stations[i]
		var c := Control.new()
		c.size = Vector2(d, p.size.y)
		c.position.x = (w - stations.size() * (d + GAP) + GAP) / 2 + i * (d + GAP)
		var b := tile(st, actions[i][1], d) if actions else disc(st, d)
		b.name = "Disc"
		b.position = Vector2(0, top)
		c.add_child(b)
		var suits: Array = Data.t("ELEMENT_SUIT_LABEL").keys() if actions and actions[i][1] == "act:quark" else DraftPay.station_suits(st)  # the opening's gift: 1 of each
		var step := 2 * asin((SUIT + 0.02) / 2 / ARC)  # side by side along the arc
		for j in suits.size():
			var ic := Tok.icon("suitdisc:" + suits[j], suit)
			ic.set_meta("suit", true)
			ic.position = b.size / 2 + Vector2.UP.rotated((j - (suits.size() - 1) / 2.0) * step) * d * ARC - ic.size / 2
			b.add_child(ic)
		var l := Tok.label(names[i], px, ink, 900)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_constant_override("line_spacing", -3)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(-GAP / 2, top + d + 2)
		l.size = Vector2(d + GAP, 18 * lines + 2)
		c.add_child(l)
		Juice._ignore_mouse(c)
		c.mouse_filter = MOUSE_FILTER_STOP
		c.set_meta("cmp", "station:" + st)
		c.set_meta("i", i)
		c.gui_input.connect(func(ev): if Tap.tap(ev):
			if p.ask.is_valid() and not p._popped:
				p.ask.call(st, p._pop.bind(c, st))
			else:
				p._pop(c, st))
		p.add_child(c)
	return p


## A station's round icon, as it stands on the board.
static func disc(station: String, d: float) -> Control:
	var s := Control.new()
	s.size = Vector2(d, d)
	s.pivot_offset = s.size / 2
	var back := Panel.new()
	back.position = Vector2.ONE * d * 0.07
	back.size = Vector2.ONE * d * 0.86
	back.add_theme_stylebox_override("panel", Tok.box(Tok.station_color(station).darkened(0.25), d / 2, 0, Color.BLACK, 6, 3, Color(0, 0, 0, 0.5)))
	s.add_child(back)
	var ic := Tok.icon(Catalog.station(station).emoji, d * 0.54)
	ic.position = (s.size - ic.size) / 2
	s.add_child(ic)
	var rim := TextureRect.new()
	rim.texture = DraftBoard.RIM
	rim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rim.size = s.size
	s.add_child(rim)
	return s


## An action's picture on a rounded square in its station's colour.
static func tile(station: String, icon: String, d: float) -> Control:
	var s := Control.new()
	s.size = Vector2(d, d)
	s.pivot_offset = s.size / 2
	var back := Panel.new()
	back.position = Vector2.ONE * d * 0.04
	back.size = Vector2.ONE * d * 0.92
	var color := Tok.station_color(station)
	back.add_theme_stylebox_override("panel", Tok.box(color.lightened(0.55), d * 0.2, d * 0.045, color.darkened(0.25), 6, 3, Color(0, 0, 0, 0.5)))
	s.add_child(back)
	var ic := Tok.icon(icon, d * 0.7)
	ic.position = (s.size - ic.size) / 2 + Vector2(0, d * 0.05)  # clear of the suits
	s.add_child(ic)
	return s


func _pop(c: Control, station: String) -> void:
	if _popped or c.has_meta("popped"):
		return
	_popped = not each
	c.set_meta("popped", true)
	Juice.buzz()
	var b: Control = c.get_node("Disc")
	var i: int = c.get_meta("i")
	var at := position + c.position + b.position + b.size / 2
	var emit := func():  # this one's, set as it's told: a quick second tap mustn't take its place (a soft lock, 2026-12-18)
		picked_i = i
		burst_at = at
		picked.emit(station)
	var gone: Node = c if each else self
	if not Juice.on():
		emit.call()
		gone.queue_free()
		return
	for o: Control in [c] if each else get_children():
		o.mouse_filter = MOUSE_FILTER_IGNORE
		if o != c and _acts:
			o.modulate.a = 0.0
		elif o != c:
			o.create_tween().tween_property(o, "modulate:a", 0.0, 0.12)
	var tw := create_tween()
	tw.tween_property(b, "scale", Vector2(1.16, 0.82), 0.07).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(b, "scale", Vector2.ONE * 1.28, 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): burst_at = at)
	tw.tween_callback(_burst.bind(b))
	tw.tween_callback(emit)
	tw.tween_property(b, "scale", Vector2.ONE * 1.55, 0.12)
	tw.parallel().tween_property(c, "modulate:a", 0.0, 0.12)
	tw.tween_callback(gone.queue_free)


## A white flash, a gold ring running outwards, sparks, and its suits thrown
## off: under whatever comes next (the dice), so behind it.
func _burst(b: Control) -> void:
	Sfx.play("pop_out")
	var on := get_parent()
	var d := b.size.x
	for k in [[Tok.box(Color(1, 1, 1, 0.9), d / 2), 1.1, 1.45, 0.16], [Tok.box(Color.TRANSPARENT, d / 2, d * 0.06, Tok.GOLD_BRIGHT), 0.9, 1.75, 0.36]]:
		var p := Panel.new()
		p.add_theme_stylebox_override("panel", k[0])
		p.size = b.size
		p.pivot_offset = p.size / 2
		p.position = burst_at - p.size / 2
		p.scale = Vector2.ONE * k[1]
		_thrown(on, p, k[3]).tween_property(p, "scale", Vector2.ONE * k[2], k[3])
	for ic: Control in b.get_children().filter(func(x): return x.has_meta("suit")):
		var from := burst_at + (ic.position + ic.size / 2 - b.size / 2) * b.scale - ic.size / 2
		b.remove_child(ic)
		ic.position = from
		_thrown(on, ic, 0.36).tween_property(ic, "position", from + (from + ic.size / 2 - burst_at).normalized() * d * 0.4, 0.36)
	Juice.firework(on, burst_at)


## Added to `on`, fading out over t, then gone; its tween, for how it moves meanwhile.
static func _thrown(on: Node, p: Control, t: float) -> Tween:
	p.mouse_filter = MOUSE_FILTER_IGNORE
	on.add_child(p)
	var tw := p.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "modulate:a", 0.0, t).set_ease(Tween.EASE_IN)
	tw.finished.connect(p.queue_free)
	return tw
