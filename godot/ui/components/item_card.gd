## An item card: parchment
## face, station badges from the top-left corner across, suit pips down the
## right, points badge bottom-left (the user, 2026-12-11), icon, name. The
## parent sets its size (the grid cell).
##   ItemCard.make("Water", {"mini": true})
## opts: mini (tier 1 small card), in_grid (false = on the mat: a mini card
## drops its name), wide (capstone art 1.5x), complete (points doubled),
## tag (the name its parts are measured under in comparisons; default the
## item), no_stations (no station badges: the station shop), on (already on the mat: dimmed), lit_suits / lit_stations (names in a live
## combo: their badges get a solid gold ring), combo (the card is in a live
## combo: a solid gold border, the rest black; no glow: the user,
## 2026-11-26), star (a ⭐ in the top right: a known collection it's part of
## can be finished from the hand), size (a hand card, and one offered for the
## deck: the size badge bottom right), level (its upgrade,
## Mat.level: a silver or gold face, more points; default the run's), up (an
## "Upgrade" tag on its top edge), k (its badges and name this many times as
## big: a tablet's), hand (a card in the hand: its name over its picture, so a
## covered row still shows it, its stations bigger: the user, 2026-12-13).
class_name ItemCard
extends Control

## Names on two lines on every small card (station, Inventory, mat; not
## the full card): the user, 2026-11-23 and 2026-11-26.
const WRAP_NAMES := ["Aluminum Alloy", "Stainless Steel", "Natural Gas"]
## Wide art that draws small in a square box: this many times as wide on
## the small cards and the full card (the user, 2026-11-26).
const BIG_ART := {"Metropolis": 2.0}
const ROUND := preload("res://assets/ui/btn_round.webp")  # the star's rim (🔍's)

const LEVELS := [Color("#f2e6cc"), Color("#c3cedb"), Color("#ffc93c")]  # the face: plain, silver, gold (Draft & Craft's upgrades)
const MAT_TIER1 := 1.25  # opts.k of a tier 1 card on the mat: its circles (points, suits, stations) over a mini card's (the user, 2026-12-12)
const HAND_STATION := 30.0  # a hand card's station icons (the user, 2026-12-13: 15% over 26)
const HAND_TOP := 31.0  # its name starts under them
const HAND_PIPS := 24.0  # its name short of the second suit
const HAND_SIDE := 18.0  # a two-suit card's name: this much off each side, centred and clear of the second suit (the user, 2026-12-18)
const SHOP_ICON := 42.0  # a station shop card's item image, every tier (opts.shop)
const SHOP_NAME := 13  # its name
const SHOP_CIRCLE := 26.0  # its points circle and suit pips

## The layout is ui/components/item_card.tscn: the face and points badge
## (full size and mini), the badge's number, the station row's gap. The
## icon, name, pips and badges come from the item.
const SCENE := "res://ui/components/item_card.tscn"

@export var face: StyleBox
@export var face_mini: StyleBox
@export var badge: StyleBox
@export var badge_mini: StyleBox

var item: String
var opts: Dictionary
var _pips: Array[Control] = []
@onready var _stations: HBoxContainer = $Stations


## Its suit pips or station badges for a combo (kind "suit" / "station"),
## to bounce with it in the count.
func icons_for(kind: String, what: String) -> Array:
	var key := "su" if kind == "suit" else "st"
	return (_pips if kind == "suit" else _stations.get_children()).filter(func(n): return n.get_meta(key, "") == what)


static func make(name: String, o := {}) -> ItemCard:
	var c: ItemCard = Tok.make(SCENE)
	c.item = name
	c.opts = o if o.has("wrap") or not WRAP_NAMES.has(name) else o.merged({"wrap": true})
	c.set_meta("cmp", name)
	return c


var _mini := false
var _grid_mini := false  # a mini one that shows its name
var _shop := false  # a station shop card: one icon, name and circle size on every tier (the user, 2026-11-23)
var _big := 1.0  # its badges' size


func _ready() -> void:
	var card: Dictionary = Mat.card(Game.state, item, opts.get("level", -1))  # its points at that level, its marks
	if opts.has("tag"):
		set_meta("cmp", opts.tag)
	_mini = opts.get("mini", false)
	_grid_mini = _mini and opts.get("in_grid", true)
	_shop = opts.get("shop", false)
	_big = opts.get("k", 1.0)
	var level: int = opts.get("level", Mat.level(Game.state, item))
	_show_face(level if opts.has("level") else Mat.look(Game.state, item))
	_show_picture(card)
	_show_points(card)
	_show_pips(card)
	_show_stations(card)
	if opts.get("size"):  # the bottom-right corner circle, the pips' size
		var sb := SizeBadge.make(item, _pip_px(), 1.5)
		sb.name = "Size"
		add_child(sb)
	if opts.get("up"):
		var up := up_tag(level)
		up.position = Vector2((size.x - 62) / 2, -11)
		up.set_meta("cmp", "up:" + item)
		add_child(up)
	if opts.get("on"):
		modulate = Color(0.6, 0.6, 0.6)
	resized.connect(_place)
	_place()


func _border() -> int:
	return 3 if _mini else 4


## Face: parchment, black border, rounded, soft shadow.
func _show_face(level: int) -> void:
	var fs: StyleBox = face_mini if _mini else face
	if opts.get("combo"):
		fs = fs.duplicate()
		fs.border_color = Tok.GOLD
	if level > 0:
		fs = fs.duplicate()
		fs.bg_color = LEVELS[level]
		if shine and Juice.on():
			_shine()
	$Face.add_theme_stylebox_override("panel", fs)


static var shine := true  # off for the screen tests (a sweep caught mid-way)


## Silver and gold: now and then a light passes across the face (the user,
## 2026-12-18). A tween, not a running shader: the game redraws only on a change.
## Every card on one beat, so the screen redraws for one sweep every SHINE_EVERY s.
const SHINE_EVERY := 7.0
func _shine() -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://ui/theme/shine.gdshader")
	$Face.material = m
	_next_sweep(m)


## At the next beat (a few frames' drift never adds up: always from the clock).
func _next_sweep(m: ShaderMaterial) -> void:
	var wait := SHINE_EVERY - fmod(Time.get_ticks_msec() / 1000.0, SHINE_EVERY)
	create_tween().tween_callback(func(): _sweep(m)).set_delay(wait if wait > 0.2 else wait + SHINE_EVERY)


func _sweep(m: ShaderMaterial) -> void:
	if not is_visible_in_tree():  # hidden: no redraw for it
		_next_sweep(m)
		return
	var t := create_tween()
	t.tween_method(func(v: float):
		m.set_shader_parameter("size", $Face.size)
		m.set_shader_parameter("pos", v), -0.2, 1.2, 0.8)
	t.tween_callback(func(): _next_sweep(m))


## Icon over name, centred (a grid mini card starts from the top).
func _show_picture(card: Dictionary) -> void:
	var col: VBoxContainer = $Col
	# CSS padding: 5px 3px 3px (mini 2px; 3px on top in a grid).
	var side := 2 if _mini else 3
	col.offset_left = _border() + side
	col.offset_right = -(_border() + side)
	col.offset_top = _border() + (3 if _grid_mini else 2 if _mini else 5)
	if opts.get("wide") and not _shop:
		col.offset_top -= 19  # capstone art rides up into the free top centre (margin-top:-19px)
	col.offset_bottom = -(_border() + side)
	if not _mini and not _shop and not opts.get("wide") and not opts.get("no_name", false) and size.y < 140:  # a small card (the Inventory's): its name over the points, not behind them
		col.offset_bottom -= 22
	if opts.get("hand"):  # under its corner icons
		col.offset_top = HAND_TOP
	col.alignment = BoxContainer.ALIGNMENT_BEGIN if opts.get("hand") or _grid_mini and not _shop and not opts.get("no_name", false) else BoxContainer.ALIGNMENT_CENTER
	var icon_px := (17.0 if opts.get("wrap") else 26.0) if _grid_mini else 32.0 if _mini else 66.0 if opts.get("wide") else 44.0
	if _shop:
		icon_px = SHOP_ICON * (0.75 if opts.get("wrap") else 1.0)
	if not _shop and not opts.get("wide") and size.x > 0:  # the Inventory's and the mat's cards: the picture fills the card, short of its badges (the user, 2026-11-27)
		icon_px = maxf(icon_px, 0.9 * minf(size.x * 0.74, size.y * (0.69 if opts.get("no_name", false) else 0.56 if not _mini else 0.56)))  # 0.9: dialled back a touch (the user, 2026-11-27)
	if opts.get("wrap") and not _mini and not _shop and not opts.get("no_name", false):  # two lines of name, clear of the badges
		icon_px *= 0.8
	icon_px = opts.get("icon_px", icon_px)  # a caller's own size (the craft's poke-up cards)
	var name_box: Control = null
	if (not _mini or _grid_mini) and not opts.get("no_name", false):  # no_name: the Display Mat's cards (the user, 2026-11-27)
		# shortcut: wraps by the size set before _ready (fine while parents size cards first), re-measure on resize when a container sizes them
		var inner := size.x - 2 * (_border() + side)
		var two: bool = opts.get("hand", false) and card.pips.size() > 1
		name_box = _name_box(Catalog.shown(item), _grid_mini, inner - (2 * HAND_SIDE if two else 0.0))
		var centred := false
		if two:
			var nl: Label = name_box.get_child(0)
			var px: int = nl.get_theme_font_size("font_size")
			centred = Array(nl.text.split("\n")).all(func(t): return Tok.font(800).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= inner - 2 * HAND_SIDE + 2)
		if two and not centred:  # too long to fit centred at the smallest text: today's place, clear of the second suit
			name_box.free()
			name_box = _name_box(Catalog.shown(item), _grid_mini, inner - HAND_PIPS)
		if opts.get("hand"):
			name_box.size_flags_horizontal = SIZE_FILL
			if two:  # clear of the second suit; centred on the card when it fits (the user, 2026-12-18)
				name_box.get_child(0).offset_left += HAND_SIDE if centred else 0.0
				name_box.get_child(0).offset_right -= HAND_SIDE if centred else HAND_PIPS
		if _grid_mini and name_box.has_meta("two"):  # room for both lines
			icon_px *= 0.7
	var ic := art(card.emoji, icon_px, BIG_ART.get(item, 1.0))
	ic.size_flags_horizontal = SIZE_SHRINK_CENTER
	ic.set_meta("cmp", opts.get("tag", item) + ":icon")
	if name_box and opts.get("hand"):
		col.add_child(name_box)
	elif not _mini and not opts.get("wide") and not _shop:
		col.add_child(_gap(5.6))  # .mm-icon margin-top:3px, + 2.6px of line box above the inline image
	if opts.get("wide") and not _shop:
		col.add_child(_gap(5))  # ~5px of air above the 66px art
	col.add_child(ic)
	if name_box and not opts.get("hand"):
		col.add_child(name_box)
	if opts.get("star"):  # on the picture's top-right corner
		var star := card_star(minf(16.0 if _mini else 24.0, icon_px * 0.6))
		star.name = "Star"
		star.position = Vector2(icon_px - star.size.x * 0.6, icon_px * 0.35 if opts.get("hand") else -star.size.x * 0.3)  # in the hand: under the name
		ic.add_child(star)
	elif not _shop and opts.get("goal", DraftCaps.in_goal(Game.state, item)):  # the star's place
		var gm := goal_mark(minf(18.0 if _mini else 26.0, icon_px * 0.6))
		gm.position = Vector2(icon_px - gm.size.x * 0.6, icon_px * 0.35 if opts.get("hand") else -gm.size.x * 0.3)
		ic.add_child(gm)
	if opts.get("hand"):  # a galactic effect's icon in the picture's middle, only shown (the user, 2026-12-17)
		var fb := FxBadge.make(item, icon_px * 0.45)
		if fb:
			fb.position = (ic.size - fb.size) / 2
			ic.add_child(fb)
	if opts.has("uses"):  # Hard Mode: the uses left, at the star's height, centred (the user, 2026-12-03)
		var ut := Tok.uses_tag(int(opts.uses), 22.0 if _mini else 26.0)  # the check fan's star size, whatever the picture
		ut.position = Vector2((icon_px - ut.size.x) / 2, Tok.corner(icon_px, ut).y)
		ic.add_child(ut)


## Points badge, bottom-left (placed in _place()).
func _show_points(card: Dictionary) -> void:
	var pts: int = 0 if opts.get("zero") else int(card.points) * (2 if opts.get("complete") else 1)
	var bsz := (SHOP_CIRCLE if _shop else 22.0 if _mini else 28.0) * _big
	var num: Label = $Badge/Num
	num.text = str(pts)
	if _mini or _shop:
		num.add_theme_font_size_override("font_size", 13 if _shop else 11)
	if _big != 1.0:
		num.add_theme_font_size_override("font_size", roundi(num.get_theme_font_size("font_size") * _big))
	var b_panel: Panel = $Badge
	var bs: StyleBox = badge_mini if _mini else badge
	if _big != 1.0:
		bs = bs.duplicate()
		bs.set_corner_radius_all(ceili(bsz / 2))
	b_panel.add_theme_stylebox_override("panel", bs)
	# min-width 28px (mini 22), padding 0 4px, border 2px.
	var text_w := num.get_theme_font("font").get_string_size(num.text, HORIZONTAL_ALIGNMENT_LEFT, -1, num.get_theme_font_size("font_size")).x
	b_panel.size = Vector2(maxf(bsz, ceilf(text_w) + 12), bsz)
	if opts.get("complete"):
		# Whole recipe on the mat: a 2px gold ring and glow round the badge (.mm-card.complete .mm-pts).
		var glow := Panel.new()
		glow.name = "Glow"
		glow.add_theme_stylebox_override("panel", Tok.box(Tok.GOLD, bsz / 2 + 2, 0, Color.BLACK, 3, 0, Color(Tok.GOLD, 0.85)))
		glow.mouse_filter = MOUSE_FILTER_IGNORE
		glow.size = b_panel.size + Vector2(4, 4)
		add_child(glow)
		move_child(glow, b_panel.get_index())  # behind the badge
	b_panel.set_meta("cmp", opts.get("tag", item) + ":pts")


## Suit pips: a column down the top-right corner (placed in _place()).
func _show_pips(card: Dictionary) -> void:
	var psz := _pip_px()
	var suits: Array = DraftPay.cap_suits(Game.state, item) if Draft.on(Game.state) and Mat.is_capstone(card) else card.pips  # Space Station's: any
	for i in suits.size():
		var su: String = suits[i]
		var pip := Panel.new()
		var lit_su: bool = opts.get("lit_suits", []).has(su)
		pip.add_theme_stylebox_override("panel", Tok.box(Color.TRANSPARENT, psz / 2 + 2, 2.5, Tok.GOLD) if lit_su else StyleBoxEmpty.new())
		pip.size = Vector2(psz, psz)
		pip.mouse_filter = MOUSE_FILTER_IGNORE
		var g := MatChoice.price_disc(su, psz)  # the user's suit discs (2026-11-27); lit: a gold ring round it
		pip.add_child(g)
		if opts.get("fade_suits") and not Game.suit_held(su) or opts.get("dim_suits", []).has(su):  # a shop card: a suit you hold none of (the user, 2026-11-24); a hand card: one you can't pay (Draft & Craft, 2026-12-10)
			pip.modulate.a = 0.35
		pip.set_meta("cmp", "%s:pip%d" % [opts.get("tag", item), i])
		pip.set_meta("su", su)
		$Pips.add_child(pip)
		_pips.append(pip)


## Station badges: a row from the top-left corner (placed in _place()).
func _show_stations(card: Dictionary) -> void:
	var ssz: float = opts.get("station_px", (18.0 if _mini else HAND_STATION if opts.get("hand") else 26.0) * _big)  # station_px: a caller's own size (the _shop's tier 1 cards)
	for st in card.stations:
		var b := station_badge(st, ssz, opts.get("lit_stations", []).has(st))
		var k := "%s:st%d" % [opts.get("tag", item), _stations.get_child_count()]
		b.set_meta("cmp", k)
		b.set_meta("st", st)
		b.get_child(0).set_meta("cmp", k + "icon")
		_stations.add_child(b)
	_stations.set_meta("cmp", opts.get("tag", item) + ":stations")
	_stations.visible = not opts.get("no_stations", false)


## "Upgrade", for a card's top edge.
static func up_tag(level: int) -> Label:
	var up := Tok.label("Upgrade", 12, Tok.CARD_INK, 900)
	up.add_theme_stylebox_override("normal", Tok.box(LEVELS[level], 9, 2, Color("#5c4a20")))
	up.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	up.size = Vector2(62, 18)
	return up


## A station's icon on its colour, px wide; lit: a gold ring (a live combo).
static func station_badge(st: String, px: float, lit := false) -> Panel:
	var b := Panel.new()
	b.add_theme_stylebox_override("panel", Tok.box(Tok.station_color(st), px / 2, 2.5 if lit else 1.5, Tok.GOLD if lit else Color.BLACK))
	b.custom_minimum_size = Vector2(px, px)
	b.size = b.custom_minimum_size
	b.mouse_filter = MOUSE_FILTER_IGNORE
	var gpx := roundf(px * 0.66)
	var g := Tok.icon(Catalog.station(st).emoji, gpx)
	g.material = Tok.outline(gpx)
	g.position = (b.size - g.size) / 2
	b.add_child(g)
	return b


## The name: 10.5px bold, line-height 1.1, padding 1px 2px; a
## grid mini card shows one line with 14px sides. Godot gives a line the
## font's full height, so a holder sized to the CSS line boxes keeps the
## card's layout the same and the text is centred in it.
func _name_box(text: String, one_line: bool, width: float) -> Control:
	var shop: bool = opts.get("shop", false)
	var k: float = opts.get("k", 1.0)
	var SIZE: int = roundi((SHOP_NAME if shop else 11) * k)  # Godot font sizes are whole pixels (CSS 10.5)
	var line: float = (float(SHOP_NAME) if shop else 10.5) * 1.1 * k
	var side := 14.0 if one_line and not shop else 2.0
	var left := 18.0 if one_line else side  # clear of the points beside it
	var right := -2.0 if one_line else side
	var f := Tok.font(800)
	var lines := 1
	if opts.get("wrap") and text.contains(" "):  # two lines, split at the first space (the shop's wrapped names)
		text = text.substr(0, text.find(" ")) + "\n" + text.substr(text.find(" ") + 1)
		lines = 2
	if lines == 1 and width > 0 and text.contains(" ") and f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, Tok.MIN_TEXT).x > width - left - right - 1:
		var cut := _middle_space(text)  # under the smallest text on one line: two lines (Stainless Steel)
		text = text.substr(0, cut) + "\n" + text.substr(cut + 1)
		lines = 2
	var longest := ""
	for part in text.split("\n"):
		longest = part if part.length() > longest.length() else longest
	var px := Tok.fit_px(longest, f, SIZE, width - left - right - 1) if width > 0 else SIZE  # one line always (the user, 2026-11-23), but for wrapped names
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(0, (line - 2) * lines + 2 + (1 if one_line else 2))
	if lines > 1 and one_line:
		holder.custom_minimum_size.y = 25
		holder.set_meta("two", true)
	elif lines > 1 and opts.get("hand"):  # the picture is under it: all of its second line clear
		holder.custom_minimum_size.y = f.get_height(px) * 2 - 1
	holder.mouse_filter = MOUSE_FILTER_IGNORE
	holder.set_meta("cmp", opts.get("tag", item) + ":name")
	var nm := Tok.label(text, px, Tok.CARD_INK, 800)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if lines > 1:
		nm.add_theme_constant_override("line_spacing", -3)
	nm.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	nm.offset_left = left
	nm.offset_right = -right
	nm.offset_top = 1
	nm.offset_bottom = 0 if one_line else -1
	holder.add_child(nm)
	return holder


## "Lit" (part of a live combo): a 3.5px gold ring and a 10px glow, behind
## the badge.
## The collection ⭐ (a found collection the hand can finish; the user,
## 2026-11-26): a gold star in 🔍's round rim, on the item picture's top
## right. Only a mark: a tap on it is the card's (the user, 2026-12-13).
static func card_star(px: float) -> Control:
	var b := round_star(px)
	b.set_meta("cmp", "card:star")
	b.mouse_filter = MOUSE_FILTER_IGNORE
	return b


## On a card of the set that turns the run's capstone gold (DraftCaps.goal): the capstone's picture in the star's rim.
static func goal_mark(px: float) -> Control:
	var b := round_rim(px)
	var ic := Tok.icon(Data.t("ITEM_EMOJI")[DraftCaps.cap(Game.state)], px * 0.62)
	ic.position = (b.size - Vector2.ONE * px * 0.62) / 2
	ic.mouse_filter = MOUSE_FILTER_IGNORE
	b.add_child(ic)
	b.set_meta("cmp", "card:goal")
	b.mouse_filter = MOUSE_FILTER_IGNORE
	return b


## The star in the round rim alone: the Collections buttons too.
static func round_star(px: float) -> TextureRect:
	var b := round_rim(px)
	var st := Tok.star(Tok.STAR_GOLD, px * 0.56)
	st.position = (b.size - st.size) / 2
	b.add_child(st)
	return b


## The rim alone (🔍's): the standard round button.
static func round_rim(px: float) -> TextureRect:
	var b := TextureRect.new()
	b.texture = ROUND
	b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	b.size = Vector2(px, px)
	b.mouse_filter = MOUSE_FILTER_STOP  # its tap isn't the card's
	return b


## An item's picture px wide (k times that for BIG_ART), its box only as
## tall as the art when scaled up, so the name stays under it.
static func art(emoji: String, px: float, k := 1.0) -> TextureRect:
	var ic := Tok.icon(emoji, px * k)
	if k != 1.0 and ic.texture:
		var h := minf(px * k, px * k * ic.texture.get_height() / ic.texture.get_width())
		ic.custom_minimum_size.y = h
		ic.size.y = h
	return ic


## The space nearest the middle of text (where a name splits in two).
static func _middle_space(text: String) -> int:
	var best := -1
	for i in text.length():
		if text[i] == " " and (best < 0 or absi(i - text.length() / 2) < absi(best - text.length() / 2)):
			best = i
	return best


static func _gap(px: float) -> Control:
	var g := Control.new()
	g.custom_minimum_size = Vector2(0, px)
	g.mouse_filter = MOUSE_FILTER_IGNORE
	return g


## The badges that hang off the edges follow the card's size.
func _place() -> void:
	var mini: bool = opts.get("mini", false)
	var psz := _pip_px()
	var border := 3 if mini else 4
	# A tall stack (Cruise Ship, Planet: 4 suits) shrinks just enough to stay on the card.
	var foot: float = psz if opts.get("size", false) else 30.0 if opts.get("no_stations", false) else 0.0  # bottom right: the size badge, the shop's pin
	var room: float = size.y - 2 * (border - 3) - foot
	var k := minf(1.0, (room + 2) / maxf(1.0, _pips.size() * (psz + 2)))
	for i in _pips.size():
		_pips[i].scale = Vector2(k, k)
		_pips[i].position = Vector2(size.x - border + 3 - psz * k, border - 3 + i * (psz * k + 2))
	_stations.size = _stations.get_combined_minimum_size()
	_stations.position = Vector2.ONE * (border - 3)
	_stations.scale = Vector2.ONE * minf(1.0, (size.x - 2 * (border - 3) - psz - 2) / maxf(1.0, _stations.size.x))  # clear of the suits
	var sb := get_node_or_null("Size") as Control
	if sb:
		sb.position = size - Vector2.ONE * (border - 3 + psz)
	$Badge.position = Vector2(border - 3, size.y - border + 3 - $Badge.size.y)
	var glow := get_node_or_null("Glow") as Control
	if glow:
		glow.position = $Badge.position - Vector2(2, 2)


func _pip_px() -> float:
	return (SHOP_CIRCLE if opts.get("shop", false) else 18.0 if opts.get("mini", false) else 27.0) * opts.get("k", 1.0)
