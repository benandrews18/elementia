## Convert (convert.js, #convert): a tray over the station, above the hub
## (Home reads Close). Every element held, 8 to a row (a tap on one with 3+
## makes it FROM); the FROM stack, the arrow (3:1) and the TO box (a tap on
## either opens the picker); Unknown Elements held, top right (a tap opens
## the "?" picker: any element of this station). The arrow converts; the
## result flies to the Inventory button.
class_name ConvertTray
extends Control

## The layout is ui/windows/station/convert_tray.tscn (the tray, its title, the
## arrow's two looks, "3:1"); this lays out the elements held.
const SCENE := "res://ui/windows/station/convert_tray.tscn"
const TOP_PAD := 14.0

@export var arrow_on: StyleBox  # FROM and TO are set: tap to convert
@export var arrow_off: StyleBox

var from := ""
var to := ""
## Opened from a card's missing element (the user, 2026-11-23): that card's
## Crafting Bench rides on top of the tray, Craft and all, until it's made.
var bench_item := ""
const DIM := 0.55  # the screen behind the tray and its bench
var _bench: Control
var _to_box: Control
var _ready_now := false
## Draw (the user, 2026-12-15): this tray over a challenge's mat, opened by the
## hub's Draw; a tap on an element spends it on a card of its suit.
var mat: DisplayMatScreen


static func make() -> ConvertTray:
	return Tok.make(SCENE)


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	$Scrim.gui_input.connect(func(ev): if Tap.tap(ev) and App.current:
		if mat:
			toggle_draw(mat)
		else:
			App.current.close_panel())
	$Tray/Arrow.gui_input.connect(func(ev): if Tap.tap(ev) and _ready_now: do_convert())
	Game.state_changed.connect(_redraw)
	_redraw()


func _redraw() -> void:
	if mat:
		_draw_grid()
		return
	var tray: Control = $Tray
	var content: Control = $Tray/Content
	for c in content.get_children():
		c.queue_free()
	for c in $Tray/Arrow.get_children():
		c.queue_free()
	var w := size.x
	var held := held_now()
	var cell := (w - 32 - 7 * 6) / 8
	var rows := ceili(held.size() / 8.0)
	var big_k := Tok.up(2.0)  # a tablet's suits and counts (the user, 2026-12-04)
	var line := 16 * big_k  # a count's
	var grid_h := rows * (cell + line) + maxf(0, rows - 1) * 6
	var big := minf(110.0, (w - 32 - 72 - 40) / 2)
	var grid_y := TOP_PAD + 26 + 12  # under the title (the "?" counter sits on the corner)
	var h := grid_y + grid_h + 26 + big + 30 + 20
	tray.position = Vector2(0, size.y - HubBar.H - h)
	tray.size = Vector2(w, h + HubBar.H)
	_put_bench(tray.position.y, w)
	if not Draft.on(Game.state):  # there's no station to turn a "?" into an element of; it pays by itself there
		content.add_child(_unknown_badge(Vector2(w - 58, 0)))
	# The quick grid: a tap on an element with 3+ sets FROM.
	var y := grid_y
	for i in held.size():
		var sym: String = held[i]
		var ok := Catalog.count(Game.state, sym) >= int(Data.t("CONVERT_RATE"))
		var b := _cell(sym, cell, 1.0 if ok else 0.45)
		b.position = Vector2(16 + (i % 8) * (cell + 6), y + (i / 8) * (cell + line + 6))
		if ok:
			b.set_meta("cmp", "cv:" + sym)
			b.gui_input.connect(func(ev): if Tap.tap(ev):
				from = sym
				_redraw())
		content.add_child(b)
	y += grid_h + 26
	# FROM (with two cards stacked behind it), the arrow, TO.
	var fx := (w - (big * 2 + 72 + 40)) / 2
	var from_box := _big_box(from, big)
	if from != "":
		for k in [2, 1]:
			var ghost := _big_box(from, big)
			ghost.position = Vector2(fx - k * 8, y + k * 8)
			ghost.mouse_filter = MOUSE_FILTER_IGNORE
			content.add_child(ghost)
	from_box.position = Vector2(fx, y)
	from_box.gui_input.connect(func(ev): if Tap.tap(ev): _pick("from"))
	content.add_child(from_box)
	_ready_now = from != "" and to != "" and from != to and Catalog.count(Game.state, from) >= int(Data.t("CONVERT_RATE"))
	var arrow: Panel = $Tray/Arrow
	arrow.set_meta("cmp", "cv:go")
	arrow.add_theme_stylebox_override("panel", arrow_on if _ready_now else arrow_off)
	arrow.position = Vector2(fx + big + 20 + 10, y + big / 2 - 34)
	var ar := _arrow_glyph(Color.WHITE if _ready_now else Color(1, 1, 1, 0.35))
	ar.position = Vector2(14, 14)
	arrow.add_child(ar)
	$Tray/Rate.position = Vector2(arrow.position.x - 10, arrow.position.y + 60)
	var to_box := _big_box(to, big)
	to_box.position = Vector2(fx + big + 72 + 40 - 0, y)
	to_box.gui_input.connect(func(ev): if Tap.tap(ev): _pick("to"))
	content.add_child(to_box)
	_to_box = to_box


## Every element held, by atomic number.
static func held_now() -> Array:
	var held: Array = Game.state.elements.keys().filter(func(k): return Game.state.elements[k] > 0)
	var an: Dictionary = Data.t("ATOMIC_NUMBER")
	return Util.stable_sort(held, func(a, b): return an.get(a, 999) - an.get(b, 999))


## A grid square: the element and how many are held (a tablet's bigger).
func _cell(sym: String, cell: float, alpha := 1.0) -> Control:
	var b := box(sym, cell, "%d" % int(Game.state.elements[sym]), alpha)
	if Tok.up(2.0) > 1:
		b.get_child(-1).add_theme_font_size_override("font_size", 22)
		if not StationScreen.is_token(sym):
			b.get_node("Badge").position = Vector2(cell - 26, -4)  # off the corner, clear of the symbol
			b.get_node("Badge/Glyph").size = Vector2(30, 30)
			b.get_node("Sym").position.y = 6
	return b


## The Draw tray over this challenge's mat, or closes it (the hub's Draw).
static func toggle_draw(m: DisplayMatScreen) -> void:
	var app := App.current
	if is_instance_valid(m.draw_tray):
		m.draw_tray.queue_free()
		m.draw_tray = null
	elif app and not m.playing and Game.check_hand() != null:
		var t := make()
		t.mat = m
		m.draw_tray = t
		app.add_child(t)
		app.move_child(t, app._floats.get_index())  # under the hub: Draw closes it again
		m.tree_exiting.connect(t.queue_free)
		Juice.slide_in(t)
	if app:
		app._sync()


## Draw's tray: the elements held, then the Unknown Elements; Convert in the corner.
func _draw_grid() -> void:
	var hand = Game.check_hand()
	if hand == null or not is_instance_valid(mat):
		if is_instance_valid(mat) and mat.draw_tray == self:
			toggle_draw(mat)
		else:
			queue_free()
		return
	var tray: Control = $Tray
	var content: Control = $Tray/Content
	for c in content.get_children():
		c.queue_free()
	$Tray/Title.text = "Draw a Card"
	$Tray/Arrow.hide()
	$Tray/Rate.hide()
	var w := size.x
	var syms := held_now()
	var unknown := int(Util.get_or(Game.state, "emptyElements", 0))
	if unknown > 0:
		syms.append("?")
	var cell := (w - 32 - 7 * 6) / 8
	var line := 16 * Tok.up(2.0)
	var rows := maxi(1, ceili(syms.size() / 8.0))
	var grid_y := TOP_PAD + 26 + 12
	var h := grid_y + rows * (cell + line) + (rows - 1) * 6 + 20
	tray.position = Vector2(0, size.y - HubBar.H - h)
	tray.size = Vector2(w, h + HubBar.H)
	for i in syms.size():
		var sym: String = syms[i]
		var at := Vector2(16 + (i % 8) * (cell + 6), grid_y + (i / 8) * (cell + line + 6))
		var b: Control
		if sym == "?":
			b = LockInReward.unknown_square(cell)
			var q := Tok.label(str(unknown), 11, Color(1, 1, 1, 0.8), 800)
			q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			q.position = Vector2(0, cell + 3)
			q.size = Vector2(cell, 12)
			b.add_child(q)
		else:
			b = _cell(sym, cell)
		b.position = at
		b.mouse_filter = MOUSE_FILTER_STOP
		b.set_meta("cmp", "el:" + sym)
		b.gui_input.connect(func(ev): if Tap.tap(ev): _draw_tap(hand, sym))
		content.add_child(b)
	if syms.is_empty():
		var none := Tok.label("No loose elements — visit a station and roll.", 14, Color(1, 1, 1, 0.6), 400)
		none.position = Vector2(16, grid_y)
		content.add_child(none)
	var conv := StationScreen.convert_button(40)
	if conv:
		conv.position = Vector2(w - 40 - 12, 6)
		content.add_child(conv)


## An element's draw: the deck's cards of its suit to pick from (the user,
## 2026-11-26; Draft & Craft: a random one at once, 2026-12-14); "?": any deck
## card. The tray goes so the hand shows; why not: a message, nothing spent.
func _draw_tap(hand: Dictionary, sym: String) -> void:
	var why := ""
	if sym == "?":
		if hand.hand.size() >= Hand.most() or hand.deck.is_empty():
			why = "Your hand is full." if not hand.deck.is_empty() else "The deck is empty."
	elif Hand.suit_card(hand, sym, Game.state) == "" or hand.hand.size() >= Hand.most():
		why = Hand.suit_draw(hand, Game.state, sym)  # spends nothing
	if why != "":
		mat._show_toast(why)
		mat._toast.position.y = $Tray.global_position.y - mat.global_position.y - mat._toast.size.y - 6  # above the tray
		return
	var app := App.current
	toggle_draw(mat)
	if Draft.on(Game.state) and sym != "?":
		Hand.suit_draw(hand, Game.state, sym)
		Game._changed()
	else:
		CardPick.show_on(app, "" if sym == "?" else sym)


## An element box with a caption under it (the count, "×n"); faded = alpha.
static func box(sym: String, w: float, caption: String, alpha := 1.0) -> Control:
	var c := StationScreen.element_chip(sym, w)
	c.mouse_filter = MOUSE_FILTER_STOP
	var nm: Label = c.get_child(c.get_child_count() - 1)
	nm.text = caption
	nm.add_theme_font_size_override("font_size", 11)
	nm.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
	nm.add_theme_font_override("font", Tok.font(800))
	c.get_node("Num").visible = false  # no atomic numbers when converting (the user, 2026-11-21)
	c.modulate.a = alpha
	return c


## .convert-box: a big white square with the symbol and name, its border in
## the element's colour; "Pick element" on a dashed outline when empty.
func _big_box(sym: String, sz: float) -> Control:
	var b := Panel.new()
	b.size = Vector2(sz, sz)
	b.mouse_filter = MOUSE_FILTER_STOP
	if sym == "":
		b.add_theme_stylebox_override("panel", Tok.box(Color(1, 1, 1, 0.04), 14))
		b.add_child(DisplayMatScreen._dashed(Rect2(Vector2.ZERO, b.size), 14))
		var l := Tok.label("Pick\nelement", 15, Color(1, 1, 1, 0.45), 800)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.size = b.size
		b.add_child(l)
		return b
	var color := Color(Data.t("ELEMENT_COLOR").get(sym, "#8a94a6"))
	b.add_theme_stylebox_override("panel", Tok.box(Color.WHITE, 14, 8, color, 6, 3, Color(0, 0, 0, 0.35)))
	if StationScreen.is_token(sym):  # Draft & Craft: the suit itself
		var g := Tok.icon("suitdisc:" + sym, sz * StationScreen.TOKEN)
		g.position = Vector2.ONE * sz * (1 - StationScreen.TOKEN) / 2
		g.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(g)
		return b
	var s := Tok.label(sym, 28, Tok.ELEMENT_INK, 900)
	Tok.centre_name(s, sz, sz * 0.22, 34)
	b.add_child(s)
	var n := Tok.label(Data.t("ELEMENT_NAMES").get(sym, sym), 14, Tok.ELEMENT_INK, 800)
	Tok.centre_name(n, sz, sz * 0.22 + 36, 20)
	b.add_child(n)
	# Its atomic number (top-left) and suit badge (top-right), as on the
	# station's squares (the user: the chosen ones show them).
	var num := Tok.label(str(int(Data.t("ATOMIC_NUMBER").get(sym, 0))), 14, color, 800)
	num.position = Vector2(14, 10)
	b.add_child(num)
	var suit: String = Data.t("ELEMENT_SUIT").get(sym, "")
	if suit != "":
		var badge := Panel.new()
		badge.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		badge.size = Vector2(24, 24)
		badge.position = Vector2(sz - 24 - 10, 10)
		badge.add_child(Tok.icon("suitdisc:" + suit, 24))
		SuitSpend.on_tap(badge, suit)
		b.add_child(badge)
	return b


## "→", drawn (not in Nunito): a shaft and a head.
static func _arrow_glyph(color: Color) -> Control:
	var c := Control.new()
	c.size = Vector2(24, 24)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		c.draw_line(Vector2(3, 12), Vector2(19, 12), color, 3.5, true)
		c.draw_polyline(PackedVector2Array([Vector2(12, 4.5), Vector2(20, 12), Vector2(12, 19.5)]), color, 3.5, true))
	return c


## The "?" counter (the user, 2026-11-26): the square in a gold ring on the
## tray's top-right corner, how many are held in a bubble on the ring's top
## right (faded at 0).
func _unknown_badge(at: Vector2) -> Control:
	var n := int(Util.get_or(Game.state, "emptyElements", 0))
	var b := Panel.new()
	# Tucked into the tray's top-right corner, its edge on the tray's curve (the user, 2026-11-26)
	var sb := Tok.box(Tok.BG_SOFT, 0, 0, Tok.GOLD)
	sb.border_width_left = 2
	sb.border_width_bottom = 2
	sb.border_width_top = 3
	sb.corner_radius_top_right = 18
	sb.corner_radius_bottom_left = 16
	b.add_theme_stylebox_override("panel", sb)
	b.size = Vector2(58, 50)
	b.position = at
	b.set_meta("cmp", "cv:unknown")
	var sq := LockInReward.unknown_square(26)
	sq.position = Vector2(12, 13)
	sq.mouse_filter = MOUSE_FILTER_IGNORE
	sq.modulate.a = 1.0 if n > 0 else 0.6
	b.add_child(sq)
	b.add_child(StationScreen.count_bubble(n, Vector2(58 - 24, 4)))
	if n > 0:
		b.gui_input.connect(func(ev): if Tap.tap(ev):
			var app := App.current
			app.close_panel()
			UnknownPick.open(app))
	return b


## The picker window for FROM (what's held, 3+ only) or TO (every element).
func _pick(side: String) -> void:
	var p := ElementPicker.make()
	p.side = side
	p.other = to if side == "from" else from
	p.on_pick = func(sym):
		if side == "from":
			from = sym
		else:
			to = sym
		_redraw()
	p.size = App.current.size
	App.current.add_child(p)


## Converts; the TO box flies into the Inventory button, then both reset.
func do_convert() -> void:
	var to_box := _to_box
	var target := App.current.hub.button_global_center("inv")
	var fly := _big_box(to, to_box.size.x)
	fly.global_position = to_box.global_position
	fly.pivot_offset = fly.size / 2
	App.current.add_child(fly)
	var d := target - (to_box.global_position + to_box.size / 2)
	var tw := fly.create_tween()
	tw.tween_property(fly, "position", fly.position + d, 0.37).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(fly, "scale", Vector2(0.55, 0.55), 0.37)
	tw.tween_property(fly, "scale", Vector2(0.15, 0.15), 0.15)
	tw.parallel().tween_property(fly, "modulate:a", 0.0, 0.15)
	tw.tween_callback(fly.queue_free)
	tw.tween_callback(Sfx.play.bind("plink"))
	tw.tween_callback(App.current.hub.punch.bind("inv"))
	var f := from
	var t := to
	from = ""
	to = ""
	Game.convert_elements(f, t)


## The card's Crafting Bench just above the tray (as at the shop: Craft,
## the pin); gone once the card is crafted.
func _put_bench(tray_y: float, w: float) -> void:
	if is_instance_valid(_bench):
		_bench.queue_free()
	var e = Catalog.entry(bench_item) if bench_item != "" else null
	var dim := e != null and not Catalog.owns(Game.state, bench_item)  # with the bench on it: the screen behind dimmed (the user, 2026-11-28)
	var scrim: ColorRect = $Scrim
	if dim and scrim.color.a == 0.0 and Juice.on():
		scrim.create_tween().tween_property(scrim, "color:a", DIM, 0.25)
	else:
		scrim.color.a = DIM if dim else 0.0
	if not dim:
		return
	var bench := BenchPanel.new()
	var bw := minf(w - 16, 420.0)
	bench.add_child(ShopRow.make(e, bw - 36, func(n, at: Rect2): if App.current: App.current.craft_flow.craft_tap(n, at), func(n): App.pin(n)))
	bench.size = Vector2(bw, 30 + ShopRow.H + 18)
	bench.position = Vector2((w - bw) / 2, tray_y - bench.size.y + 2)  # sitting on the tray (the "?" is inside its corner now)
	add_child(bench)
	_bench = bench
