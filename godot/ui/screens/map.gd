## The map (renderMap(), game-mode.css): the map art filling the screen
## between the Quark bar and the hub; a node per station (navy disc in a
## brass rim: green ring where you are, gold where you've picked, grey where
## you can't go); gold roads from where you are; and, for the picked
## station, the wooden card at the top (its elements, items, capstone).
## The layout is ui/screens/map.tscn: the art, and the 8 stations (MapNode)
## anchored to their spots on it, which can be dragged in the editor (the
## paths follow them). This script only shows the run's state on it.
class_name MapScreen
extends Control

const SCENE := "res://ui/screens/map.tscn"
const AREA_W := 402.0  # the map area's width on the 390px phone (it overhangs 6px each side)

static var _grey: ShaderMaterial


static func make() -> MapScreen:
	return Tok.make(SCENE)


## The map's art in the shape nearer this size (the user's, 2026-12-12): a
## phone's 9:16 or a tablet's 3:4. Both have the stations' spots alike.
static func art(at: Vector2) -> Texture2D:
	return load("res://assets/backdrops/map_%s.webp" % ("tablet" if at.x / at.y > 0.65 else "phone"))


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	$Base.color = Tok.CARD
	for n in _nodes():
		n.tapped.connect(_on_node)
	$Area/Paths.draw.connect(_draw_paths)
	$Area/Paths.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED  # the dashes (_dashed)
	gui_input.connect(_on_map_tap)
	Game.state_changed.connect(_redraw)
	resized.connect(_redraw)
	_fresh = fresh_stations()
	if Game.ctx.get("awaitingStart"):  # the opening shows only where you start: its neighbours are found on leaving it
		Game.state.mapSeen = Catalog.found_stations(Game.state, []).keys()
	elif _fresh.is_empty() or not Juice.on() or Game.ctx.get("qr") != null:  # Quick Rules plays its own reveals
		Game.state.mapSeen = Catalog.found_stations(Game.state).keys()  # each reveal plays once (the user, 2026-11-26)
	else:
		for st in _fresh:
			_pending[st] = true  # hidden until the reveal plays
	_redraw()
	set_process(not _pending.is_empty())


## The reveal waits until the map is really in view: no panel, tray or
## window over it (the user, 2026-11-27); only then are its stations seen.
func _process(_d: float) -> void:
	var app := App.current
	if not is_visible_in_tree() or (app and (app.panel != "" or app.window_open())):
		return
	set_process(false)
	Game.state.mapSeen = Catalog.found_stations(Game.state).keys()
	Progress.save_all()
	_reveal(_fresh)


## The map discovered as you go (step 28, the user 2026-11-26): only the
## stations found show (Catalog.found_stations: worked out from the visits,
## nothing saved). Back from a station, what leaving it found is new: its
## paths grow out of it and each station bounces in as its path arrives.
var _fresh: Array = []  # found since the map was last seen: its reveal
var _pending := {}  # station -> true until it bounces in
var _grow := {}  # station -> 0..1: the path from here growing toward it


## Found now and never shown on the map before (state.mapSeen); a save from
## before mapSeen counts what was found without the station just left.
static func fresh_stations() -> Array:
	var s := Game.state
	var here = s.get("lastStation")
	if here == null or Game.ctx.get("awaitingStart"):
		return []
	var before = s.get("mapSeen")
	if before == null:
		before = Catalog.found_stations(s, Util.get_or(s, "visitedStations", {}).keys().filter(func(v): return v != here)).keys()
	return Catalog.found_stations(s).keys().filter(func(st): return not before.has(st))


func _reveal(fresh: Array) -> void:
	if _pending.is_empty():
		return
	var adj: Array = Data.t("MAP_ADJ").get(Game.state.lastStation, [])
	var badges: Control = $Area/Badges
	badges.modulate.a = 0.0
	var i := 0
	var last := 0.0
	for st in fresh:
		var n: MapNode = _node(st)
		var start := 0.3 + i * 0.14
		var tw: Tween = n.create_tween()
		tw.tween_interval(start)
		if adj.has(st):  # its path grows out of here first
			_grow[st] = 0.0
			tw.tween_method(func(v: float):
				_grow[st] = v
				$Area/Paths.queue_redraw(), 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_callback(func():
			_pending.erase(st)
			_grow.erase(st)
			$Area/Paths.queue_redraw())
		var k: float = $Area.size.x / AREA_W
		tw.tween_property(n, "scale", Vector2(k, k), 0.4).from(Vector2.ZERO).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		last = maxf(last, start + 0.45 + 0.4)
		i += 1
	var bt: Tween = badges.create_tween()
	bt.tween_interval(last)
	bt.tween_property(badges, "modulate:a", 1.0, 0.25)


## Quick Rules: a station bounces onto the map.
func bounce_in(st: String) -> void:
	var n := _node(st)
	if n == null or not Juice.on():
		return
	var k: float = $Area.size.x / AREA_W
	n.pivot_offset = n.size / 2
	n.create_tween().tween_property(n, "scale", Vector2(k, k), 0.5).from(Vector2.ZERO).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _node(st: String) -> MapNode:
	for n in _nodes():
		if n.station == st:
			return n
	return null


func _nodes() -> Array:
	return $Area.get_children().filter(func(c): return c is MapNode)


var stale := false  # a redraw skipped while covered (App.screen_covered())


func _redraw() -> void:
	if is_queued_for_deletion():
		return
	if App.current and App.current.screen_covered():  # under the Display Mat: redrawn when it closes
		stale = true
		return
	stale = false
	for c in $Dynamic.get_children():
		c.queue_free()
	var s := Game.state
	var ctx := Game.ctx
	var checked: bool = s.get("matChecked", false)
	var top := (QuarkTopBar.H + 4) if checked else 0.0
	# The map runs from under the Quark bar (when it's showing) to the hub.
	$Base.offset_top = top
	$Art.offset_top = top
	$Area.offset_top = top + 1
	$Art.texture = art($Art.size)
	var app := _app()
	# A station is 19.5% of the map's width (.map-node): the scene's size is for
	# the phone's 402px, so a wider screen (a tablet) scales them up.
	var k: float = $Area.size.x / AREA_W
	var found := Catalog.found_stations(s)
	var qr = ctx.get("qr")  # Quick Rules: only what its steps have shown so far
	for n in _nodes():
		n.pivot_offset = n.size / 2
		n.scale = Vector2.ZERO if _pending.has(n.station) else Vector2(k, k)
		var here: bool = n.station == s.get("lastStation")
		var reach: bool = not here and not s.get("ended") and (s.get("lastStation") == null or app == null or app.can_travel_to(n.station))
		n.show_state(here, n.station == ctx.get("selectedMapStation"), reach)
		n.visible = here or (not ctx.get("awaitingStart") and found.has(n.station))  # the opening: only where you start
		if qr != null:
			n.visible = qr.stations.has(n.station)
	$Area/Paths.visible = not ctx.get("awaitingStart") and (qr == null or qr.get("paths", false))
	$Area/Paths.queue_redraw()
	_badges(k)
	if qr != null:
		if qr.card != "":
			$Dynamic.add_child(station_card(qr.card, size.x, false, false, true))
		if qr.get("clock"):
			_clock(top)
		if ctx.get("selectedMapStation"):
			$Dynamic.add_child(station_card(ctx.selectedMapStation, size.x))
		return
	if checked:
		var qt := QuarkTopBar.make()
		qt.size = Vector2(size.x, QuarkTopBar.H)
		$Dynamic.add_child(qt)
	if s.get("lastStation") != null and s.get("mode") != "zen":  # the turn clock, top-left (not on the first pick)
		_clock(top)
	StationScreen.corner_buttons($Dynamic, true)  # Settings from every screen (the user, 2026-11-26)
	if ctx.get("selectedMapStation"):  # over the Quark bar, as in the HTML game
		$Dynamic.add_child(station_card(ctx.selectedMapStation, size.x))


func _clock(top: float) -> void:
	var m := Missions.of(Game.state)
	if not m.is_empty():
		_mission_turn(m, top)
		return
	var clock := TurnClock.make(int(Game.state.get("visits", 0)))
	clock.position = Vector2(8, top + 4)
	clock.mouse_filter = MOUSE_FILTER_STOP
	clock.set_meta("cmp", "clock")
	clock.gui_input.connect(func(ev): if Tap.tap(ev) and App.current: ClockInfo.show_on(App.current))
	$Dynamic.add_child(clock)


## A mission: "Turn 3 / 8" in place of the clock; a tap says its goal.
func _mission_turn(m: Dictionary, top: float) -> void:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", Tok.box(Tok.WOOD_DARK, 16, 2, Tok.GOLD, 6, 3, Color(0, 0, 0, 0.4)))
	p.position = Vector2(10, top + 10)
	p.size = Vector2(112, 44)
	p.set_meta("cmp", "clock")
	var l := Tok.label("Turn %d / %d" % [int(Game.state.visits), Missions.limit(m)], 17, Color.WHITE, 900)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size = p.size
	p.add_child(l)
	$Dynamic.add_child(p)
	_on_badge(p, Missions.goal(m) + "!")


## The tracked item's marks, over the station circles (the user: the HTML had
## them behind, half hidden; renderMap()): its
## own station gets a gold badge with its icon (top-left), stations selling
## anything it still needs a small 🔍 (top-right). None on the first pick.
## A tap on either says what it means in a small bubble (the user, 2026-11-23).
func _badges(k: float) -> void:
	var holder: Control = $Area/Badges
	for c in holder.get_children():
		c.queue_free()
	var t = Game.ctx.get("tracked")
	var e = Catalog.entry(t) if t else null
	if e == null or Game.state.get("lastStation") == null or Game.ctx.get("awaitingStart"):
		return
	var comps := {}
	for n in Catalog.still_needed(Game.state, t):
		for x in Data.t("ENTRIES"):
			if x.name == n:
				comps[x.station] = true
	var off: float = $Area.size.x * 0.066  # margin-left/top:-6.6% (of the map's width)
	for n: MapNode in _nodes():
		if not n.visible:  # not found yet (step 28)
			continue
		var c := n.position + n.size / 2
		if n.station == e.station:
			var b := Panel.new()
			b.add_theme_stylebox_override("panel", Tok.box(Tok.CARD, 18, 2.5, Tok.GOLD, 4, 1))
			b.size = Vector2(36, 36) * k
			b.position = c + Vector2(-off, -off) - b.size / 2
			var ic := Tok.icon(e.emoji, 21 * k)
			ic.position = (b.size - ic.size) / 2
			b.add_child(ic)
			holder.add_child(b)
			_on_badge(b, "You are {🔍} tracking {%s}!" % e.emoji)
		if comps.has(n.station):
			var g := TextureRect.new()
			g.texture = load("res://assets/ui/btn_search.webp")
			g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			g.size = Vector2(28, 28) * k
			g.position = c + Vector2(off, -off) - g.size / 2
			g.set_meta("cmp", "map:find:" + n.station)
			holder.add_child(g)
			_on_badge(g, "Components for {%s} are here!" % e.emoji)


func _on_badge(b: Control, says: String) -> void:
	b.mouse_filter = MOUSE_FILTER_STOP  # the tap is the badge's, not the station's under it
	for c in b.get_children():
		c.mouse_filter = MOUSE_FILTER_IGNORE
	b.gui_input.connect(func(ev): if Tap.tap(ev): _say(b, says))


var _bubble: Control  # the badge's words showing (one at a time)


## A small dark bubble just above at, saying text ({emoji}: its image),
## kept on screen; gone after a few seconds.
func _say(at: Control, text: String) -> void:
	if is_instance_valid(_bubble):
		_bubble.queue_free()
	var box := PanelContainer.new()
	var sb := Tok.box(Tok.WOOD_DARK, 14, 2, Tok.GOLD, 6, 4, Color(0, 0, 0, 0.4))
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	box.add_theme_stylebox_override("panel", sb)
	var t := RichTextLabel.new()
	t.bbcode_enabled = true
	t.fit_content = true
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	t.scroll_active = false
	t.add_theme_color_override("default_color", Color.WHITE)
	t.add_theme_font_size_override("normal_font_size", 14)
	t.text = ParchDialog.emojify(text, 18)
	t.mouse_filter = MOUSE_FILTER_IGNORE
	box.mouse_filter = MOUSE_FILTER_IGNORE
	box.add_child(t)
	add_child(box)
	box.size = box.get_combined_minimum_size()
	var r := at.get_global_rect()
	var p := Vector2(r.get_center().x - box.size.x / 2, r.position.y - box.size.y - 6) - global_position
	box.position = Vector2(clampf(p.x, 8, size.x - box.size.x - 8), p.y if p.y >= 8 else r.end.y - global_position.y + 6)  # no room above: under it
	_bubble = box
	Juice.pop_in(box)
	box.create_tween().tween_callback(box.queue_free).set_delay(2.5)  # dies with the box (a timer's lambda would call into a freed one)


## The roads between the stations (MAP_EDGES; the user, 2026-12-12): they
## wind round the art's buildings, trees and river, and those going the same
## way share one road that splits at a junction. Spots are fractions of the
## map; both pictures have their scenery at the same ones.
const JUNCTIONS := {"upper": Vector2(0.50, 0.305), "lower": Vector2(0.50, 0.525)}
## The junctions an edge goes through (none listed: straight there).
const VIA := {
	"The Ocean>The Observatory": ["lower", "upper"],
	"The Bakery>The City": ["upper"],
	"The Bakery>The Power Plant": ["upper"],
	"Greenhouse>The Bakery": ["upper"],
	"Greenhouse>The City": ["upper"],
	"The City>The Power Plant": ["upper"],
	"Greenhouse>Deep Mine": ["lower"],
	"Old Growth Forest>Greenhouse": ["lower"],
	"Old Growth Forest>The Power Plant": ["lower"],
	"Old Growth Forest>Deep Mine": ["lower"],
	"The Power Plant>Deep Mine": ["lower"],
}
## Each road's bends.
const ROADS := {
	"The Ocean>Old Growth Forest": [Vector2(0.37, 0.800), Vector2(0.28, 0.720)],
	"The Ocean>Deep Mine": [Vector2(0.64, 0.800), Vector2(0.73, 0.720)],
	"The Bakery>The Observatory": [Vector2(0.36, 0.175), Vector2(0.43, 0.130)],
	"The Observatory>The City": [Vector2(0.57, 0.130), Vector2(0.64, 0.175)],
	"Greenhouse>The Power Plant": [Vector2(0.38, 0.420), Vector2(0.50, 0.405), Vector2(0.62, 0.420)],
	"The Observatory>upper": [Vector2(0.47, 0.155), Vector2(0.47, 0.235)],
	"upper>lower": [Vector2(0.54, 0.360), Vector2(0.54, 0.420), Vector2(0.51, 0.475)],
	"lower>The Ocean": [Vector2(0.46, 0.610), Vector2(0.44, 0.690), Vector2(0.48, 0.770)],
	"The Bakery>upper": [Vector2(0.36, 0.220), Vector2(0.43, 0.270)],
	"The City>upper": [Vector2(0.64, 0.220), Vector2(0.57, 0.270)],
	"Greenhouse>upper": [Vector2(0.36, 0.380), Vector2(0.43, 0.340)],
	"The Power Plant>upper": [Vector2(0.64, 0.380), Vector2(0.57, 0.340)],
	"Greenhouse>lower": [Vector2(0.35, 0.450), Vector2(0.42, 0.495)],
	"The Power Plant>lower": [Vector2(0.65, 0.450), Vector2(0.58, 0.495)],
	"Old Growth Forest>lower": [Vector2(0.36, 0.610), Vector2(0.43, 0.555)],
	"Deep Mine>lower": [Vector2(0.64, 0.610), Vector2(0.57, 0.555)],
}
const SAND := Color("#f3dfa2")
const SAND_EDGE := Color("#a9873f")
const ROAD_FAINT := Color("#e6ee9c")  # solid, not see-through: it'd show double where roads cross


## Slim worn tracks, and over them the ones out of where you are: sand roads
## with gold dashes. A road several edges share is drawn once.
func _draw_paths() -> void:
	var here = Game.state.get("lastStation")
	if here == null:
		return
	var c: Control = $Area/Paths
	var k: float = c.size.x / AREA_W
	var at := {}
	for j in JUNCTIONS:
		at[j] = JUNCTIONS[j] * c.size
	for n in _nodes():
		if n.visible:  # found stations only (step 28)
			at[n.station] = n.position + n.size / 2
	var faint := {}  # "from>to" -> its points
	var gold := {}
	for e in Data.t("MAP_EDGES"):
		if not at.has(e[0]) or not at.has(e[1]):
			continue
		var growing = e[1] if e[0] == here and _grow.has(e[1]) else e[0] if e[1] == here and _grow.has(e[0]) else null
		if growing == null and (_pending.has(e[0]) or _pending.has(e[1])):
			continue
		var stops: Array = [e[0]] + VIA.get("%s>%s" % [e[0], e[1]], []) + [e[1]]
		var mine: bool = e[0] == here or e[1] == here
		if e[1] == here:  # always out of here, so shared roads match
			stops.reverse()
		var roads := {}
		for i in stops.size() - 1:
			roads["%s>%s" % [stops[i], stops[i + 1]]] = _road(stops[i], stops[i + 1], at, c.size)
		if growing != null:  # step 28: out of here toward a station just found
			roads = _part(roads, _grow[growing])
		var into := gold if mine else faint
		for r in roads:
			if not into.has(r) or into[r].size() < roads[r].size():
				into[r] = roads[r]
	for r in faint:
		c.draw_polyline(faint[r], ROAD_FAINT, 3.2 * k, true)
	for look in [[SAND_EDGE, 11.0, 9.0], [SAND, 9.0, 8.0]]:
		for r in gold:
			c.draw_polyline(gold[r], look[0], look[1] * k, true)
		for j in JUNCTIONS:
			if gold.keys().any(func(r): return gold[r][-1] == at[j]):
				c.draw_circle(at[j], look[2] * k, look[0], true, -1, true)
	for r in gold:
		_dashed(c, gold[r], Color(0, 0, 0, 0.55), 7.2, k)
	for r in gold:
		_dashed(c, gold[r], Color("#ffb81f"), 5.2, k)


## A road from a to b: a smooth curve through its bends (listed either way round).
static func _road(a: String, b: String, at: Dictionary, area: Vector2) -> PackedVector2Array:
	var bends: Array = ROADS.get("%s>%s" % [a, b], [])
	if bends.is_empty():
		bends = ROADS.get("%s>%s" % [b, a], []).duplicate()
		bends.reverse()
	var p: Array = [at[a]] + bends.map(func(v): return v * area) + [at[b]]
	var out := PackedVector2Array()
	for i in p.size() - 1:
		for j in 10:
			out.append(p[i].cubic_interpolate(p[i + 1], p[maxi(i - 1, 0)], p[mini(i + 2, p.size() - 1)], j / 10.0))
	out.append(p[-1])
	return out


## The first t (0..1) of the way along these roads.
static func _part(roads: Dictionary, t: float) -> Dictionary:
	var left := 0.0
	for pts in roads.values():
		for i in range(1, pts.size()):
			left += pts[i - 1].distance_to(pts[i])
	left *= t
	var out := {}
	for r in roads:
		var pts: PackedVector2Array = roads[r]
		var some := PackedVector2Array([pts[0]])
		for i in range(1, pts.size()):
			if left <= 0.5:
				break
			var d := pts[i - 1].distance_to(pts[i])
			some.append(pts[i] if left >= d else pts[i - 1].lerp(pts[i], left / d))
			left -= d
		if some.size() > 1:
			out[r] = some
	return out


## Round-capped dashes along a road: one strip, its dash texture repeating
## (Paths repeats textures). The dashes drawn one by one were ~1,400 draw
## calls, the map's lag on phones (play testers, 2026-11-28).
static func _dashed(c: Control, pts: PackedVector2Array, color: Color, w: float, k: float) -> void:
	var verts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var n := 0.0
	for i in pts.size():
		var d := pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]
		var side := d.orthogonal().normalized() * (w / 2 + 1) * k  # 1px clear round the dash for its soft edge
		if i > 0:
			n += pts[i].distance_to(pts[i - 1])
			var v := i * 2
			idx.append_array([v - 2, v, v - 1, v - 1, v, v + 1])
		verts.append_array([pts[i] + side, pts[i] - side])
		uvs.append_array([Vector2(n / (DASH_PERIOD * k), 0), Vector2(n / (DASH_PERIOD * k), 1)])
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), idx, verts, PackedColorArray([color]), uvs, PackedInt32Array(), PackedFloat32Array(), _dash_tex(w).get_rid())


const DASH_PERIOD := 9.5
const DASH_LEN := 5.0
static var _dash_texs := {}  # width -> one dash and its gap, white


static func _dash_tex(w: float) -> Texture2D:
	if _dash_texs.has(w):
		return _dash_texs[w]
	const H := 32
	var tw := maxi(8, roundi(H * DASH_PERIOD / (w + 2)))
	var img := Image.create(tw, H, false, Image.FORMAT_RGBA8)
	for py in H:
		for px in tw:
			var ux := (px + 0.5) / tw * DASH_PERIOD
			var uy := (py + 0.5) / H * (w + 2) - (w + 2) / 2
			var dist := INF
			for off in [-DASH_PERIOD, 0.0, DASH_PERIOD]:  # the next dash's cap wraps round
				var x: float = ux + off
				dist = minf(dist, Vector2(x - clampf(x, 0, DASH_LEN), uy).length())
			img.set_pixel(px, py, Color(1, 1, 1, clampf(w / 2 - dist + 0.5, 0, 1)))
	_dash_texs[w] = ImageTexture.create_from_image(img)
	return _dash_texs[w]


## The picked station's card at the top (mapCardHTML()). Also the opening's
## capstone confirm (boxed: all corners round, no capstone line).
static func station_card(name: String, w: float, boxed := false, flat_top := false, elements_only := false) -> Control:
	var st := Catalog.station(name)
	var card := Control.new()
	card.set_meta("cmp", "map:card")
	var y := 14.0
	var k := Tok.up(2.0)  # a tablet's title and tracked item twice as big, its items on one line (the user, 2026-12-04)
	var em := Tok.icon(st.emoji, 31 * k)
	em.position = Vector2(19, y + 0.8)
	card.add_child(em)
	var h2 := Tok.label(name, 19 * k, Tok.IVORY, 800)
	h2.position = Vector2(30 + 31 * k, y + 1 + 4 * (k - 1))
	card.add_child(h2)
	var tname = Game.ctx.get("tracked")
	var tracked = Catalog.entry(tname) if tname else null
	if tracked != null:  # .mc-tracked-wrap: the 🔍 circle and a gold pill naming it, in the corner (the card covers the gear: the user, 2026-11-26)
		var tag := _tracked_tag(tracked, w, y)
		card.add_child(tag)
		if k > 1:
			h2.add_theme_font_size_override("font_size", Tok.fit_px(name, Tok.font(800), roundi(19 * k), tag.position.x - 10 - h2.position.x))
	var job := {}  # the tracked item and what it still needs: gold rings below
	if tracked != null:
		job[tname] = true
		for n in Catalog.still_needed(Game.state, tname):
			job[n] = true
	y += 32.6 * k + 11
	var dice := Catalog.sorted_dice(st)
	var cw := (w - 38 - 4 * 5) / 6
	for i in dice.size():
		var chip := StationScreen.element_chip(dice[i], cw, k > 1)
		chip.position = Vector2(19 + i * (cw + 4), y)
		chip.set_meta("sym", dice[i])  # the opening flies these to the Inventory
		_opens(chip, "", dice[i])
		card.add_child(chip)
	y += (cw if k > 1 else cw + 13.8) + 11
	if elements_only:  # Quick Rules: the card down to its elements
		card.size = Vector2(w, y + 3)
		card.draw.connect(func():
			var sb := Tok.box(Color("#4a2b13"), 16, 3, Tok.WOOD_EDGE, 10, 6, Color(0, 0, 0, 0.45))
			sb.border_width_top = 0
			sb.corner_radius_top_left = 0
			sb.corner_radius_top_right = 0
			card.draw_style_box(sb, Rect2(Vector2.ZERO, card.size)))
		return card
	# Every item sold here, icon only, a thin dark edge round each picture (owned: a tick; no
	# square behind it, the user 2026-11-26);
	# bigger than before (36 px), rows of 5, each row centred (the user, 2026-11-26).
	var items := StationScreen.shop_entries(name).filter(func(e): return e.tier != "CAPSTONE")
	var PER := maxi(1, items.size()) if k > 1 else 5
	const GAP := 8.0
	var slot := minf(36.0 * Tok.up(1.4), (w - 38 - GAP * (PER - 1)) / PER)  # 50 was too large (the user)
	var rows := ceili(items.size() / float(PER))
	for i in items.size():
		var e: Dictionary = items[i]
		var owned := Catalog.owns(Game.state, e.name)
		var box := Panel.new()
		box.add_theme_stylebox_override("panel", Tok.box(Color.TRANSPARENT, 7))
		if job.has(e.name):  # .station-item-icon.job-highlight
			box.add_theme_stylebox_override("panel", Tok.box(Color.TRANSPARENT, 7, 3, Tok.GOLD, 10, 0, Color(0.886, 0.698, 0.353, 0.55)))
		var in_row := mini(PER, items.size() - i / PER * PER)
		var x0 := (w - (in_row * slot + (in_row - 1) * GAP)) / 2
		box.position = Vector2(x0 + i % PER * (slot + GAP), y + 9 + i / PER * (slot + GAP))
		box.size = Vector2(slot, slot)
		_opens(box, e.name)
		var ic := Tok.icon(e.emoji, slot - 6)
		ic.position = Vector2(3, 3)
		ic.material = Tok.outline(slot - 6)
		box.add_child(ic)
		if owned:
			var t := Tok.tick(Color.WHITE, 16, Tok.OK, Color("#3b210d"))
			t.position = Vector2(slot - 10, -6)
			box.add_child(t)
		card.add_child(box)
	y += rows * (slot + GAP) - GAP + 18 + 11
	if boxed:
		y -= 11
	# The capstone, under a dashed rule.
	var rule := Control.new()  # the dashed rule (a child: drawn over the card's wood)
	rule.visible = not boxed
	rule.position = Vector2(19, y)
	rule.size = Vector2(w - 38, 1)
	rule.mouse_filter = MOUSE_FILTER_IGNORE
	rule.draw.connect(func(): rule.draw_dashed_line(Vector2.ZERO, Vector2(rule.size.x, 0), Tok.LINE, 1, 4))
	card.add_child(rule)
	var cap: Array = st.capstone
	var done := Catalog.owns(Game.state, cap[1])
	var cem := Tok.icon(cap[0], 28.5)
	cem.visible = not boxed
	cem.position = Vector2(19, y + 10 + 1.4)
	card.add_child(cem)
	_opens(cem, cap[1])
	var cn := Tok.label(cap[1], 20, Tok.OK if done else Tok.IVORY, 700)
	_opens(cn, cap[1])
	cn.visible = not boxed
	cn.position = Vector2(19 + 28.5 + 12, y + 10 + 2)
	card.add_child(cn)
	y += 0.0 if boxed else 41.3 + 14
	card.size = Vector2(w, y)
	card.draw.connect(func():
		var sb := Tok.box(Color("#4a2b13"), 16, 3, Tok.WOOD_EDGE, 10, 6, Color(0, 0, 0, 0.45))
		if not boxed or flat_top:  # at the screen's top edge
			sb.border_width_top = 0
			sb.corner_radius_top_left = 0
			sb.corner_radius_top_right = 0
		card.draw_style_box(sb, Rect2(Vector2.ZERO, card.size)))
	return card


## A tap on c opens an item's card (or an element's).
## The tracked item's gold pill (28px: its icon, its name at one size, cut
## short past max_w), tucked under a 🔍 circle on its left. Also the map's
## bottom-left pill (App._floats).
static func tracked_pill(e: Dictionary, max_w: float) -> Panel:
	var k := Tok.up(2.0)
	var name_l := Tok.label(e.name, 12.5 * k, Tok.INK, 800)
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var full := name_l.get_theme_font("font").get_string_size(e.name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_l.get_theme_font_size("font_size")).x
	var room := max_w - (16 + 15 + 6 + 10) * k
	if k > 1 and full > room:  # smaller, not cut short
		name_l.add_theme_font_size_override("font_size", Tok.fit_px(e.name, Tok.font(800), 25, room - 1))
	var nw := minf(full, room)
	var pill := Panel.new()
	pill.add_theme_stylebox_override("panel", Tok.box(Tok.GOLD_SOFT, 14 * k, 3, Tok.GOLD))
	pill.size = Vector2((16 + 15 + 6 + 10) * k + nw, 28 * k)
	var ic := Tok.icon(e.emoji, 15 * k)
	ic.name = "Icon"
	ic.position = Vector2(16, (28 - 15) / 2.0) * k
	pill.add_child(ic)
	name_l.size = Vector2(nw, 28 * k)
	name_l.position = Vector2((16 + 15 + 6) * k, 0)
	name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pill.add_child(name_l)
	return pill


## The tracked item on the station card's top row: the 🔍 button's circle
## overlapping a gold pill with its icon and name (at most half the card).
static func _tracked_tag(e: Dictionary, w: float, y: float) -> Control:
	var tag := Control.new()
	tag.mouse_filter = MOUSE_FILTER_IGNORE
	var k := Tok.up(2.0)
	var pill := tracked_pill(e, w / 2 - (34 - 12 + 6) * k)
	pill.position = Vector2(34 - 12, 3) * k
	tag.add_child(pill)
	var glass := TextureRect.new()
	glass.texture = load("res://assets/ui/btn_search.webp")
	glass.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glass.size = Vector2(34, 34) * k
	tag.add_child(glass)
	tag.size = Vector2(pill.position.x + pill.size.x, 34 * k)
	tag.position = Vector2(w - 19 - tag.size.x, y)
	return tag


static func _opens(c: Control, item: String, element := "") -> void:
	c.mouse_filter = MOUSE_FILTER_STOP
	c.gui_input.connect(func(ev): if Tap.tap(ev) and App.current:
		if element != "":
			App.current.show_element_card(element)
		else:
			App.current.show_card(item))


func _on_node(name: String) -> void:
	Game.ctx.selectedMapStation = name
	Game.state_changed.emit()


## A tap on the map itself (not a station, not the card) puts the picked
## station's card away.
func _on_map_tap(ev: InputEvent) -> void:
	if not Tap.tap(ev):
		return
	Juice.dust(self, get_global_transform().affine_inverse() * ev.global_position)  # off a station: a dust poof
	if App.current and App.current.panel == "pins":  # the pins tray goes too (the user, 2026-11-23)
		App.current.close_panel()
	if Game.ctx.get("selectedMapStation"):
		Game.ctx.selectedMapStation = null
		Game.state_changed.emit()


func _app() -> App:
	var p := get_parent()
	return p if p is App else null


## Greyscale and darker (.map-node.unreachable: grayscale(1) brightness(.55)).
static func _greyed() -> ShaderMaterial:
	if _grey == null:
		_grey = ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = "shader_type canvas_item;\nvoid fragment(){ vec4 c = texture(TEXTURE, UV); float g = dot(c.rgb, vec3(0.299, 0.587, 0.114)) * 0.55; COLOR = vec4(vec3(g), c.a); }"
		_grey.shader = sh
	return _grey
