## A card at a challenge, in the hand and on the Display Mat: (in the hand) its name, a band in its station's
## colour and its picture. The band has two lines: (in the hand) its tier, its points and stations; then its elements. Every icon is the same ringed circle, one or many, and a
## line never wraps: too many lap. All of it scales with the card's width, so the hand's cards are
## alike, and the mat's.
##   BandCard.of("Clock", {"hand": true})
## opts: hand (its tier in the corner, a galactic effect on its picture), tucked (this much of its foot is under another card), mini (a tier 1 card on the mat, flat: one line),
## and ItemCard's level, combo, complete, zero, lit_suits, lit_stations; plain: the printed card, nothing of the run's (Merge Duel); x: what complete multiplies its points by (2).
## Its face is drawn, not built of nodes: ten or more show at once on a phone.
class_name BandCard
extends ItemCard

const BASE_W := 61.0  # the width every measure is for (u: the card's scale)
const ICON := 19.5
const LINE := 20.5
const NAME_MAX := 13  # the largest name text
const PLATE := [Color("#fffdf6"), Color("#f3e6c8")]  # the name's
const TAB := [Color("#ffe07a"), Color("#f7ab1c")]  # the points'

var picked := false:  # green edge and a tick
	set(on):
		picked = on
		if is_node_ready():
			_tick.visible = on
			queue_redraw()

var _card: Dictionary
var _face: Color
var _pic: TextureRect
var _tick: Control
var _fx: FxBadge
var _u := 1.0
var _b := 2  # the edge
var _name_h := 0.0
var _top := 0.0  # where the name ends,
var _foot := 0.0  # the band,
var _end := 0.0  # and the picture
var _name := []  # [lines, font size, how much narrower]
var _tab_w := 0.0
var _tier_w := 0.0


static func of(name: String, o := {}) -> BandCard:
	var c := BandCard.new()
	c.item = name
	c.opts = o
	c.size = Vector2(BASE_W, BASE_W * 1.8)
	c.set_meta("cmp", name)
	for part in [["Badge", Panel.new()], ["Pips", Control.new()], ["Stations", Control.new()]]:
		part[1].name = part[0]
		part[1].mouse_filter = MOUSE_FILTER_IGNORE
		c.add_child(part[1])
	return c


func _ready() -> void:
	_stations = $Stations
	var plain: bool = opts.get("plain", false)
	_card = Catalog.mat_card(item) if plain else Mat.card(Game.state, item, opts.get("level", -1))
	var level: int = 0 if plain else opts.get("level", Mat.look(Game.state, item))
	_face = LEVELS[level]
	if level > 0 and shine and Juice.on():
		_shine()
	_pic = Tok.icon(_card.emoji, 40)
	_pic.set_meta("cmp", item + ":icon")
	add_child(_pic)
	move_child(_pic, 0)
	if opts.get("hand") and not plain:
		_fx = FxBadge.make(item, 24)
		if _fx:
			add_child(_fx)
	var num := Tok.label(str(0 if opts.get("zero") else int(_card.points) * (int(opts.get("x", 2)) if opts.get("complete") else 1)), 13, Color("#1d1408"), 900)
	num.name = "Num"
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	num.clip_text = true
	$Badge.add_child(num)
	$Badge.set_meta("cmp", item + ":pts")
	for i in _card.stations.size():
		var st: String = _card.stations[i]
		_stations.add_child(_icon("st", st, opts.get("lit_stations", []).has(st), "%s:st%d" % [item, i]))
	_stations.set_meta("cmp", item + ":stations")
	for i in _card.pips.size():
		var su: String = _card.pips[i]
		var pip := _icon("su", su, opts.get("lit_suits", []).has(su), "%s:pip%d" % [item, i])
		$Pips.add_child(pip)
		_pips.append(pip)
	_tick = Tok.tick(Color.WHITE, 20, Tok.OK, Tok.CARD)
	_tick.mouse_filter = MOUSE_FILTER_IGNORE
	_tick.visible = picked
	add_child(_tick)
	resized.connect(_place)
	_place()


func _shiny() -> CanvasItem:
	return self


func _flat() -> bool:
	return opts.get("mini", false)


## Where everything goes, by the card's size.
func _place() -> void:
	var hand: bool = opts.get("hand", false)
	_u = minf(size.x, size.y / (0.75 if _flat() else 1.5)) / BASE_W  # a squarer card (a tablet's mat): room left for its picture
	_b = ceili(1.7 * minf(_u, 1.5)) if hand else 3
	var line := LINE * _u
	var px := ICON * _u
	var inner := size.x - 2 * _b
	_end = size.y - maxf(_b, opts.get("tucked", 0.0))
	_name_h = 0.0
	if hand and not _flat():
		var most := clampi(roundi(11 * _u), Tok.MIN_TEXT, NAME_MAX)
		_name = _fit_name(Catalog.shown(item), inner - 2, most, 0.7 if opts.get("tucked", 0.0) > 0 else 0.88)  # a tucked card has little room: one line
		_name_h = (most if _name[0].size() == 1 else _name[1] * 2) + 5 * minf(_u, 1.3)
	_top = _b + _name_h
	_foot = _top + line * (1 if _flat() else 2)
	var end := size.y - _b  # a tucked card's picture too is full size, its foot behind the card in front (the user, 2026-12-28)
	var pic := maxf(8, minf(inner - 3, end - _foot - 4 * minf(_u, 1.2)))
	var wide: float = BIG_ART.get(item, 1.0)
	_pic.custom_minimum_size = Vector2.ZERO
	_pic.size = Vector2(minf(pic * wide, inner - 3), pic)
	_pic.position = Vector2((size.x - _pic.size.x) / 2, (_foot + end - pic) / 2)
	if _pic.material:
		_pic.material = Tok.outline(roundf(pic))
	if _fx:
		_fx.scale = Vector2.ONE * pic * 0.45 / _fx.size.x
		_fx.position = _pic.position + (_pic.size - _fx.size * _fx.scale) / 2
	# The band's first line: tier, points, stations; its second: elements.
	var num: Label = $Badge/Num
	var num_px := maxi(Tok.MIN_TEXT, roundi(12.5 * _u))
	num.add_theme_font_size_override("font_size", num_px)
	_tab_w = ceilf(Tok.font(900).get_string_size(num.text, HORIZONTAL_ALIGNMENT_LEFT, -1, num_px).x) + 3.5 * _u
	_tier_w = 9.9 * _u if hand and _tiers() > 0 else 0.0
	$Badge.position = Vector2(_b + _tier_w, _top)
	$Badge.size = Vector2(_tab_w, line)
	var glow: StyleBox = Tok.box(Color.TRANSPARENT, 5 * _u, 2, Color.WHITE, 4, 0, Tok.GLOW) if opts.get("complete") else StyleBoxEmpty.new()  # its whole recipe is out: points doubled
	$Badge.add_theme_stylebox_override("panel", glow)
	num.size = Vector2(_tab_w, ceilf(Tok.font(900).get_height(num_px)) + 4)
	num.position = Vector2(-0.2 * _u, (line - num.size.y) / 2)
	var first: Array = _stations.get_children()
	_stations.position = Vector2(_b + _tier_w + _tab_w + 0.6 * _u, _top + (line - px) / 2)
	var second: Array = _pips
	$Pips.position = Vector2(_b + 0.6 * _u, _top + line + (line - px) / 2)
	var room := inner - _tier_w - _tab_w - 0.6 * _u
	if _flat():  # its one line holds them all (a planet gives a tier 1 card an element)
		var n := first.size() + second.size()
		var step := minf(px + 0.6, (room - px) / maxf(1, n - 1))
		$Pips.position = _stations.position + Vector2(first.size() * step, 0)
		room = step * (n - 1) + px
		_line_up(second, px, room - first.size() * step)
		_line_up(first, px, room - second.size() * step)
	else:
		_line_up(first, px, room)
		_line_up(second, px, inner - 0.6 * _u)
	_tick.position = Vector2(size.x - 17, _end - 22)  # beside the picture, clear of the icons
	queue_redraw()


## Icons px wide on one line; more than fit in room lap.
func _line_up(icons: Array, px: float, room: float) -> void:
	var step := minf(px + 0.6, (room - px) / maxf(1, icons.size() - 1))
	for i in icons.size():
		icons[i].size = Vector2(px, px)
		icons[i].position = Vector2(i * step, 0)
		icons[i].queue_redraw()


## 1 square: tier I, 2: more; none for a Flood card.
func _tiers() -> int:
	return {"FLOOD": 0, "MATERIAL": 1}.get(_card.tier, 2)


# ---- drawing

func _draw() -> void:
	var w := size.x
	var rad := 8.0 * minf(_u, 1.3)
	var home := (Tok.station_color(_card.station) if _card.station != "" else Tok.MUTE).darkened(0.16)
	var line := LINE * _u
	draw_style_box(_style("shadow", rad), Rect2(Vector2.ZERO, size))
	_slab(Rect2(1, 1, w - 2, size.y - 2), _face, _face, [rad - 1, rad - 1, rad - 1, rad - 1])
	draw_texture_rect(_light(), Rect2(_b, _foot, w - 2 * _b, _end - _foot), false, Color(1, 1, 1, 0.6))
	var dusk := _face.darkened(0.35)
	_slab(Rect2(1, _end - 8, w - 2, 8), Color(dusk, 0), Color(dusk, 0.28), [0, 0, rad - 1, rad - 1])
	draw_texture_rect(_pic.texture, _fitted(_pic), false, Color(0, 0, 0, 0.22))  # the picture's shadow
	_slab(Rect2(1, _foot, w - 2, 4), Color(0, 0, 0, 0.3), Color(0, 0, 0, 0))
	var head := _top if _name_h > 0 else 1.0  # the band's top: the card's own, with no name over it
	var corner := 0.0 if _name_h > 0 else rad - 1
	_slab(Rect2(1, head, w - 2, _foot - head), home.lightened(0.14), home.darkened(0.06), [corner, corner, 0, 0])
	if not _flat():
		_slab(Rect2(1, _top + line, w - 2, line), Color(0, 0, 0, 0.3), Color(0, 0, 0, 0.2))
	if _name_h > 0:
		_draw_name(home, rad)
	var row := _top + line - head
	_slab(Rect2(_b + _tier_w if _tier_w > 0 else 1.0, head, _tab_w if _tier_w > 0 else _b + _tab_w - 1, row), TAB[0], TAB[1], [0.0 if _tier_w > 0 else corner, 0, 5 * _u, 0])
	if _tier_w > 0:
		var n := _tiers()
		var q := 6.6 * _u
		_slab(Rect2(1, head, _b + _tier_w - 1, row), Color("#111c27"), Color("#111c27"), [corner, 0, 0, 0])
		for i in n:
			draw_rect(Rect2(_b + (_tier_w - q) / 2 - 0.3, _top + (line - n * q - (n - 1) * _u) / 2 + i * (q + _u), q, q), Color("#ffc93c"))
	draw_style_box(_style("glint", rad - _b), Rect2(_b, _b, w - 2 * _b, size.y - 2 * _b))
	draw_style_box(_style("pick" if picked else "combo" if opts.get("combo") else "edge", rad, _b), Rect2(Vector2.ZERO, size))


func _draw_name(home: Color, rad: float) -> void:
	_slab(Rect2(1, 1, size.x - 2, _top - 1), PLATE[0], PLATE[1], [rad - 1, rad - 1, 0, 0])
	draw_rect(Rect2(1, _top - 1.2, size.x - 2, 1.2), home)
	var f := Tok.font(800)
	var px: int = _name[1]
	var n: int = _name[0].size()
	var step: float = _name_h / n - (1.0 if n > 1 else 0.0)
	for i in n:
		var tw: float = f.get_string_size(_name[0][i], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * _name[2]
		var mid: float = _b + (_name_h - step * n) / 2 + (i + 0.5) * step
		draw_set_transform(Vector2((size.x - tw) / 2, mid + (f.get_ascent(px) - f.get_descent(px)) / 2), 0, Vector2(_name[2], 1))
		draw_string(f, Vector2.ZERO, _name[0][i], HORIZONTAL_ALIGNMENT_LEFT, -1, px, Tok.CARD_INK)
	draw_set_transform(Vector2.ZERO)


## A box that shades from top to bottom, its corners round (top left, top right, bottom right, bottom left).
func _slab(r: Rect2, from: Color, to: Color, corners := [0, 0, 0, 0]) -> void:
	if r.size.x <= 0 or r.size.y <= 0:
		return
	var pts := PackedVector2Array()
	var at := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i in 4:
		var c: float = minf(corners[i], minf(r.size.x, r.size.y) / 2)
		if c < 0.5:
			pts.append(at[i])
			continue
		var mid: Vector2 = at[i] + Vector2(c if i in [0, 3] else -c, c if i < 2 else -c)
		for k in 6:
			pts.append(mid + Vector2.from_angle(PI + (i + k / 5.0) * PI / 2) * c)
	var cols := PackedColorArray()
	for p in pts:
		cols.append(from.lerp(to, (p.y - r.position.y) / r.size.y))
	draw_polygon(pts, cols)


static var _styles := {}


## The card's edges and the icons' rings, shared by every card their size.
static func _style(kind: String, rad: float, edge := 0) -> StyleBoxFlat:
	var key := "%s|%d|%d" % [kind, int(rad), edge]
	if _styles.has(key):
		return _styles[key]
	var s: StyleBoxFlat
	match kind:
		"shadow":
			s = Tok.box(Color.BLACK, rad, 0, Color.BLACK, 4, 2.5, Color(0, 0, 0, 0.45))
		"glint":
			s = Tok.box(Color.TRANSPARENT, rad, 1, Color(1, 1, 1, 0.28))
		"ring", "ring_lit":
			s = Tok.box(Color("#fff8e6") if kind == "ring" else Tok.GOLD_BRIGHT, rad, 0, Color.BLACK, 1, 0.8, Color(0, 0, 0, 0.45))
			s.corner_detail = 16
		_:
			s = Tok.box(Color.TRANSPARENT, rad, edge, {"pick": Tok.OK, "combo": Tok.GOLD}.get(kind, Color.BLACK))
	if s.bg_color.a == 0:
		s.draw_center = false
	_styles[key] = s
	return s


static var _glow_tex: GradientTexture2D


## The soft light behind the picture.
static func _light() -> Texture2D:
	if _glow_tex == null:
		_glow_tex = GradientTexture2D.new()
		_glow_tex.gradient = Gradient.new()
		_glow_tex.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
		_glow_tex.fill = GradientTexture2D.FILL_RADIAL
		_glow_tex.fill_from = Vector2(0.5, 0.5)
		_glow_tex.fill_to = Vector2(1, 0.5)
	return _glow_tex


## Where the shadow of a picture kept in shape falls.
func _fitted(t: TextureRect) -> Rect2:
	var art := t.texture.get_size()
	var sz: Vector2 = art * minf(t.size.x / art.x, t.size.y / art.y)
	return Rect2(t.position + (t.size - sz) / 2 + Vector2(1, 2), sz)


## A station's or a suit's circle; lit (a live combo): its ring gold. kind: the meta it's found by (icons_for).
func _icon(kind: String, what: String, lit: bool, cmp: String) -> Control:
	var c := Control.new()
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.set_meta(kind, what)
	c.set_meta("cmp", cmp)
	var art: Texture2D = Data.icon("suitdisc:" + what if kind == "su" else Catalog.station(what).emoji)
	c.draw.connect(func():
		var px := c.size.x
		var rim := maxf(1.6 if lit else 0.8, px * (0.12 if lit else 0.055))
		var inner := Rect2(Vector2.ONE * rim, Vector2.ONE * (px - 2 * rim))
		c.draw_style_box(_style("ring_lit" if lit else "ring", ceilf(px / 2)), Rect2(0, 0, px, px))
		if kind == "st":
			c.draw_circle(c.size / 2, inner.size.x / 2, Tok.station_color(what), true, -1, true)
			inner = inner.grow(-inner.size.x * 0.1)
		c.draw_texture_rect(art, inner, false))
	return c


## A name in w: a touch narrower before it takes a second line.
static func _fit_name(nm: String, w: float, most: int, narrow := 0.88) -> Array:
	var f := Tok.font(800)
	var px := Tok.fit_px(nm, f, most, w)
	var k := w / f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if k > narrow or not nm.contains(" "):
		return [[nm], px, minf(1.0, k)]
	var cut := _middle_space(nm)
	return [[nm.substr(0, cut), nm.substr(cut + 1)], mini(most, 12), 1.0]
