## The game's design tokens, fonts, and small
## drawing helpers shared by every component. Colours: ui/theme/tokens.tres.
class_name Tok

## The colours come from ui/theme/tokens.tres (edit them in the Godot
## editor's Inspector); the names stay as they were.
static var T: Tokens = load("res://ui/theme/tokens.tres")
static var INK: Color = T.ink
static var INK2: Color = T.ink2
static var MUTE: Color = T.mute
static var LINE: Color = T.line
static var LINE2: Color = T.line2
static var BG: Color = T.bg
static var CARD: Color = T.card
static var BG_SOFT: Color = T.bg_soft
static var SUNKEN: Color = T.sunken
static var OK: Color = T.ok
static var BAD: Color = T.bad
static var GOLD: Color = T.gold
static var GOLD_SOFT: Color = T.gold_soft
static var PARCHMENT: Color = T.parchment  # .mm-card face
static var PARCH_WINDOW: Color = T.parch_window  # the parchment windows' paper, for boxes drawn in code (the user, 2026-12-19)
static var CARD_INK: Color = T.card_ink
static var WALNUT: Color = T.walnut  # the station header's, as in station.tscn (the user, 2026-12-24)
static var WALNUT_INK: Color = T.walnut_ink
static var PARCH_INK: Color = T.parch_ink
static var PARCH_TEXT: Color = T.parch_text
static var PARCH_NOTE: Color = T.parch_note
static var GLOW: Color = T.glow
static var READY: Color = T.ready
static var HAVE_FILL: Color = T.have_fill
static var CREAM: Color = T.cream
static var ELEMENT_INK: Color = T.element_ink
static var STAR_GOLD: Color = T.star_gold
static var STAR_DEEP: Color = T.star_deep
static var GOLD_BRIGHT: Color = T.gold_bright
static var BRONZE: Color = T.bronze
static var NEED_INK: Color = T.need_ink
static var IVORY: Color = T.ivory
static var WOOD_DARK: Color = T.wood_dark
static var WOOD_EDGE: Color = T.wood_edge
static var ROW_FACE: Color = T.row_face
static var ROW_LINE: Color = T.row_line
static var PIN_FACE: Color = T.pin_face
static var PIN_LINE: Color = T.pin_line

static var _fonts := {}
static var _outlines := {}
static var _tints := {}  # colour -> its tint material
static var _scenes := {}  # path -> PackedScene, held: a scene nobody holds is re-read from disk by every load() (~3 ms)


## The game's font: Nunito (chosen 2026-11-15; assets/fonts, OFL), one
## variable file drawn at any weight. Bundled, so text looks the same on every
## device and on the web, where Godot can't use the phone's own fonts.
## Wider than any phone: an iPad in portrait is 0.65 or more, an iPhone in
## Safari up to 0.6 (the user, 2026-12-04: the screens' tablet layouts).
## shortcut: the shape alone, an iPhone SE in Safari (0.68) gets them too; its screen has that shape
static func wide() -> bool:
	var v: Vector2 = App.current.size if App.current else (Engine.get_main_loop() as SceneTree).root.get_visible_rect().size
	return v.x / v.y > 0.63


## A tablet's size for something k times as big there.
static func up(k: float) -> float:
	return k if wide() else 1.0


## A new instance of the scene at path (kept loaded after its first use).
static func make(path: String) -> Node:
	warm(path)
	return _scenes[path].instantiate()


## Loads the scene at path ahead of its first use.
static func warm(path: String) -> void:
	if not _scenes.has(path):
		_scenes[path] = load(path)


## Hard Mode's "2/3": an item's uses left, a dark pill centred on centre
## (the bench, Inventory and full card; never the hand or the mat). The
## last use left reads red.
static func uses_tag(left: int, px: float) -> Control:
	# Hard Mode: the uses left in a Noto shield, px across (the user, 2026-11-28), on the
	# picture's top-right corner like a collection's star (corner()); the last one a clear
	# red with a white edge (the user, 2026-11-29).
	var shield := icon("🛡️", px)
	var l := label(str(left), maxf(9.0, px * 0.5), Color("#2b3a42") if left > 1 else Color("#e8140c"), 900)
	if left <= 1:
		l.add_theme_color_override("font_outline_color", Color.WHITE)
		l.add_theme_constant_override("outline_size", maxi(3, roundi(px * 0.12)))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size = Vector2(px, px * 0.86)  # the shield's body, above its point
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shield.add_child(l)
	shield.set_meta("cmp", "uses")
	return shield


## A badge's place on a picture's top-right corner (the collection star's): pic's own coordinates.
static func corner(pic_w: float, badge: Control) -> Vector2:
	return Vector2(pic_w - badge.size.x * 0.6, -badge.size.x * 0.3)


## A bigger invisible tap area round a small button (review 9: fingers
## miss 20px targets): taps on it pass up to c's own gui_input. Call once
## c has its size.
static func grow_hit(c: Control, pad: float) -> void:
	var hit := Control.new()
	hit.name = "Hit"
	hit.position = -Vector2(pad, pad)
	hit.size = c.size + Vector2(pad, pad) * 2
	hit.mouse_filter = Control.MOUSE_FILTER_PASS
	c.add_child(hit)


static func font(weight := 400, spacing := 0) -> Font:
	var key := "%d/%d" % [weight, spacing]
	var path := "res://ui/theme/fonts/nunito_%d.tres" % weight  # shared with the scenes
	if not _fonts.has(key) and spacing == 0 and ResourceLoader.exists(path):
		_fonts[key] = load(path)
	if not _fonts.has(key):
		var f := FontVariation.new()
		f.base_font = load("res://assets/fonts/Nunito-VariableFont_wght.ttf")
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		f.spacing_glyph = spacing  # CSS letter-spacing, whole pixels
		_fonts[key] = f
	return _fonts[key]


static func suit_color(suit: String) -> Color:
	return Color(Data.t("SUIT_COLOR").get(suit, "#8a94a6"))


static func station_color(station: String) -> Color:
	return Color(Data.t("DATA").suits[Catalog.station(station).suit].color)


## A rounded box style (CSS background + border + border-radius + box-shadow).
static func box(bg: Color, radius: float, border := 0.0, border_color := Color.BLACK,
		shadow_size := 0, shadow_y := 0.0, shadow_color := Color(0, 0, 0, 0.35)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(int(radius))
	s.set_border_width_all(int(round(border)))
	s.border_color = border_color
	s.shadow_size = shadow_size
	s.shadow_offset = Vector2(0, shadow_y)
	s.shadow_color = shadow_color
	s.anti_aliasing = true
	return s


## The smallest text anywhere (step 20d, the user 2026-11-26: 11 px on the
## phone; tests/shots/text_floor.gd checks every screen).
const MIN_TEXT := 11


## Shown shrunk (scale s: a side card, the roll's chips): every text under
## n at least MIN_TEXT on screen, its font grown to make up for the scale.
static func floor_text(n: Node, s: float) -> void:
	for l in n.find_children("*", "Label", true, false):
		if l.get_theme_font_size("font_size") * s < MIN_TEXT - 0.25:
			l.add_theme_font_size_override("font_size", ceili(MIN_TEXT / s))


## A label in the game's font (never under MIN_TEXT).
static func label(text: String, size: float, color: Color, weight := 400) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(weight))
	l.add_theme_font_size_override("font_size", maxi(MIN_TEXT, int(round(size))))
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## A name label centred on a tile w wide at y: as wide as its text (at
## least the tile), so a long name spills evenly past both edges. Its own
## width is set: a label sized before it's in the tree widens to the theme's
## default font size and centres off the tile.
static func centre_name(n: Label, w: float, y: float, h: float) -> void:
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.clip_text = true  # its minimum width 0, so the size below holds
	var tw := n.get_theme_font("font").get_string_size(n.text, HORIZONTAL_ALIGNMENT_LEFT, -1, n.get_theme_font_size("font_size")).x + 2
	var lw := maxf(w, tw)
	n.position = Vector2((w - lw) / 2, y)
	n.size = Vector2(lw, h)


## The largest font size up to px at which text fits on one line in w (a
## card's name never wraps: the user, 2026-11-23). Never below MIN_TEXT.
static func fit_px(text: String, f: Font, px: int, w: float) -> int:
	var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	return px if tw <= w or tw <= 0 else maxi(MIN_TEXT, floori(px * w / tw))


## An icon by its key (an item's emoji, __NAME__, suit:x), sized to fit.
static func icon(key: String, px: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Data.icon(key)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(px, px)
	t.size = Vector2(px, px)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _is_item(key):  # every item's picture: a tight dark edge (the user, 2026-11-27); a caller's own material replaces it
		t.material = outline(px)
	return t


static var _items := {}  # item picture keys (ITEM_EMOJI's values, with and without FE0F)


static func _is_item(key: String) -> bool:
	if _items.is_empty():
		for v in Data.t("ITEM_EMOJI").values():
			_items[v] = true
			_items[v.replace(char(0xfe0f), "")] = true
	return _items.has(key)


## The --icon-outline look: a dark edge around the shape of an icon drawn
## icon_px wide. CSS stacks eight 0.45-0.6px drop-shadows, each thickening
## the last, so the edge it draws is about 1.5px.
static func outline(icon_px: float) -> ShaderMaterial:
	if not _outlines.has(icon_px):
		var m := ShaderMaterial.new()
		m.shader = load("res://ui/theme/icon_outline.gdshader")
		m.set_shader_parameter("width", 1.5 / icon_px)
		_outlines[icon_px] = m
	return _outlines[icon_px]


static var _glow: ShaderMaterial


## A thick green outline: something about to be earned (the Quark Meter's dice).
static func glow(icon_px: float) -> ShaderMaterial:
	if _glow == null:
		_glow = outline(icon_px).duplicate()
		_glow.set_shader_parameter("width", 2.5 / icon_px)
		_glow.set_shader_parameter("tint", Color("#3fff8a"))
	return _glow


## A five-point star, drawn (Nunito has no ★, and the web has no fallback font).
static func star(color: Color, px: float) -> Control:
	var c := Control.new()
	c.size = Vector2(px, px)
	c.custom_minimum_size = c.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var pts := PackedVector2Array()
		for i in 10:
			var r := px * (0.5 if i % 2 == 0 else 0.2)
			var a := -PI / 2 + i * PI / 5
			pts.append(Vector2(px / 2, px / 2 + px * 0.04) + Vector2(cos(a), sin(a)) * r)
		c.draw_colored_polygon(pts, color))
	return c


## A circular arrow (↺, or ↻ when clockwise), drawn: Nunito has neither.
static func loop_arrow(color: Color, px: float, clockwise := false) -> Control:
	var c := Control.new()
	c.size = Vector2(px, px)
	c.custom_minimum_size = c.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var mid := Vector2(px, px) / 2
		var r := px * 0.34
		var w := px * 0.13
		# The arc leaves a gap at the top; the arrowhead sits on one end of it.
		var a0 := -PI / 2 + 0.55
		var a1 := -PI / 2 + TAU - 0.15
		if clockwise:
			c.draw_set_transform(Vector2(px, 0), 0, Vector2(-1, 1))
		c.draw_arc(mid, r, a0, a1, 24, color, w, true)
		var tip := mid + Vector2(cos(a0), sin(a0)) * r
		var dir := Vector2(-sin(a0), cos(a0))  # along the arc, away from the gap
		var out := Vector2(cos(a0), sin(a0))
		c.draw_colored_polygon(PackedVector2Array([tip - dir * w * 2.2, tip + out * w * 1.8 + dir * w * 0.6, tip - out * w * 1.8 + dir * w * 0.6]), color))
	return c


## Draws an icon all white, keeping its shape (the suit glyphs on coloured badges).
static func white() -> ShaderMaterial:
	return tinted(Color.WHITE)


## An icon painted one colour (e.g. a suit glyph in its suit's colour).
static func tinted(color: Color) -> ShaderMaterial:
	if not _tints.has(color):
		var m := ShaderMaterial.new()
		m.shader = load("res://ui/theme/tint.gdshader")
		m.set_shader_parameter("tint", color)
		_tints[color] = m
	return _tints[color]


## A tick (✓), drawn: Nunito has none. In a coloured circle when bg is set.
## ⧉ (two overlapping squares: copy), drawn (not in Nunito).
static func copy_glyph(color: Color, px: float) -> Control:
	var c := Control.new()
	c.size = Vector2(px, px)
	c.custom_minimum_size = c.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var s := px * 0.62
		var w := maxf(1.2, px / 11.0)
		c.draw_rect(Rect2(Vector2(px - s, 0) + Vector2(w, w) / 2, Vector2(s, s) - Vector2(w, w)), color, false, w)
		c.draw_rect(Rect2(Vector2(0, px - s) + Vector2(w, w) / 2, Vector2(s, s) - Vector2(w, w)), color, false, w))
	return c


static func tick(color: Color, px: float, bg := Color.TRANSPARENT, ring := Color.TRANSPARENT) -> Control:
	var c := Control.new()
	c.size = Vector2(px, px)
	c.custom_minimum_size = c.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		if ring.a > 0:
			c.draw_circle(Vector2(px, px) / 2, px / 2 + 2, ring)
		if bg.a > 0:
			c.draw_circle(Vector2(px, px) / 2, px / 2, bg)
		var k := px / 14.0
		c.draw_polyline(PackedVector2Array([Vector2(3.5, 7.2) * k, Vector2(6, 9.8) * k, Vector2(10.5, 4.5) * k]), color, maxf(1.5, 1.8 * k), true))
	return c


## Greyscale (CSS filter:grayscale(1)): the unpinned pin.
static func grey() -> ShaderMaterial:
	if not _fonts.has("__grey"):
		var m := ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = "shader_type canvas_item;\nvoid fragment(){ vec4 c = texture(TEXTURE, UV); COLOR = vec4(vec3(dot(c.rgb, vec3(0.299, 0.587, 0.114))), c.a); }"
		m.shader = sh
		_fonts["__grey"] = m
	return _fonts["__grey"]
