## Draft & Craft: stations to choose from as big round icons, each with its 3
## element suits round its top, a little over the rim (the user, 2026-12-12). One tap pops it, the others
## go, then `picked`. Where a challenge's elements are gathered (RollPopup),
## and the next station on the board (DraftBoard).
class_name StationPick
extends Control

signal picked(station: String)

const GAP := 10.0
const MOST := 118.0  # an icon's width, on a phone
const SUIT := 0.34  # a suit's size, of the icon's
const ARC := 0.59  # how far from the icon's middle the suits stand (its rim: 0.5)

var _popped := false


## w: the room it has across; ink: the names' colour.
static func make(stations: Array, w: float, ink: Color) -> StationPick:
	var p := StationPick.new()
	var d := minf(MOST * Tok.up(1.35), (w - 2 * GAP) / 3)  # a lone one the same size
	var suit := d * SUIT
	var top := d * (ARC + SUIT / 2 - 0.5)  # how far the middle suit stands over the rim
	var lines := 1
	for st in stations:  # Old Growth Forest takes two
		if Tok.font(900).get_string_size(Draft.short(st), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x > d + GAP:
			lines = 2
	p.size = Vector2(w, top + d + 4 + 18 * lines)
	p.mouse_filter = MOUSE_FILTER_IGNORE
	for i in stations.size():
		var st: String = stations[i]
		var c := Control.new()
		c.size = Vector2(d, p.size.y)
		c.position.x = (w - stations.size() * (d + GAP) + GAP) / 2 + i * (d + GAP)
		var b := disc(st, d)
		b.name = "Disc"
		b.position = Vector2(0, top)
		c.add_child(b)
		var suits := Draft.station_suits(st)
		var step := 2 * asin((SUIT + 0.02) / 2 / ARC)  # side by side along the arc
		for j in suits.size():
			var ic := Tok.icon("suitdisc:" + suits[j], suit)
			ic.position = b.size / 2 + Vector2.UP.rotated((j - (suits.size() - 1) / 2.0) * step) * d * ARC - ic.size / 2
			b.add_child(ic)
		var l := Tok.label(Draft.short(st), 14, ink, 900)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_constant_override("line_spacing", -3)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(-GAP / 2, top + d + 2)
		l.size = Vector2(d + GAP, 18 * lines + 2)
		c.add_child(l)
		Juice._ignore_mouse(c)
		c.mouse_filter = MOUSE_FILTER_STOP
		c.set_meta("cmp", "station:" + st)
		c.gui_input.connect(func(ev): if Tap.tap(ev): p._pop(c, st))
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


func _pop(c: Control, station: String) -> void:
	if _popped:
		return
	_popped = true
	Juice.buzz()
	if not Juice.on():
		picked.emit(station)
		return
	Sfx.play("pop_out")
	for o: Control in get_children():
		if o != c:
			o.create_tween().tween_property(o, "modulate:a", 0.0, 0.12)
	var b: Control = c.get_node("Disc")
	var tw := create_tween()
	tw.tween_property(b, "scale", Vector2.ONE * 1.25, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(Juice.firework.bind(get_parent(), position + c.position + b.position + b.size / 2))
	tw.tween_property(b, "scale", Vector2.ONE * 1.6, 0.1)
	tw.parallel().tween_property(c, "modulate:a", 0.0, 0.1)
	tw.tween_callback(func(): picked.emit(station))
