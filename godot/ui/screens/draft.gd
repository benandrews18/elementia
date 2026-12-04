## Draft & Craft's own screen (MECHANICS.md "F"), in place of the map and the
## stations: the two packs, then the 12 challenges in their 4 groups; the 3
## stations to choose from; the station visited and what it sells. The
## challenges and the choice of 3 cards are on the Display Mat. The hub's
## middle button does each step (App._draft_home()).
class_name DraftScreen
extends Control

const PAD := 14.0
const GAP := 10.0

var stale := false  # a redraw skipped under an open panel (App._sync)


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	Game.state_changed.connect(_redraw)
	resized.connect(_redraw)
	_redraw()


func _redraw() -> void:
	if is_queued_for_deletion() or not Draft.on(Game.state):
		return
	if App.current and App.current.screen_covered():
		stale = true
		return
	stale = false
	for c in get_children():
		c.queue_free()
	var bg := ColorRect.new()
	bg.color = Tok.BG
	bg.size = size
	add_child(bg)
	match Draft.phase(Game.state):
		"packs": _packs()
		"stations": _stations()
		"shop": _shop()
		_: _ladder()
	StationScreen.corner_buttons(self, true)
	if Draft.phase(Game.state) in ["stations", "shop"]:  # what to buy for (the user, 2026-12-03)
		var b := Panel.new()
		b.add_theme_stylebox_override("panel", Tok.box(Color("#241c3a"), 14, 2, Tok.GOLD))
		b.position = Vector2(App.EDGE, size.y - HubBar.H - 14 - 58)
		b.size = Vector2(58, 58)
		b.set_meta("cmp", "draft:collections")
		var star := Tok.star(Tok.GOLD, 36)
		star.position = Vector2(11, 10)
		b.add_child(star)
		b.gui_input.connect(func(ev): if Tap.tap(ev) and App.current: CollectionsWindow.show_on(App.current))
		add_child(b)


func _text(t: String, px: float, y: float, color := Color.WHITE, weight := 900) -> Label:
	var l := Tok.label(t, px, color, weight)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(PAD + 46, y)
	l.size = Vector2(size.x - 2 * (PAD + 46), px * 1.4)
	add_child(l)
	return l


func _pic(tex: Texture2D, px: float, at: Vector2) -> TextureRect:
	var p := TextureRect.new()
	p.texture = tex
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p.size = Vector2(px, px)
	p.position = at
	p.mouse_filter = MOUSE_FILTER_IGNORE
	return p


## A card pack: the deck's picture on a purple wrapper.
func _pack(r: Rect2) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", Tok.box(Color("#6a3fb5"), 14, 4, Tok.GOLD, 6, 3))
	p.position = r.position
	p.size = r.size
	var px := minf(r.size.x, r.size.y) * 0.7
	p.add_child(_pic(load("res://assets/ui/cards_deck.png"), px, (r.size - Vector2(px, px)) / 2))
	return p


func _packs() -> void:
	_text("Draft & Craft", 26, 40)
	_text("Open your packs to start your deck", 15, 80, Tok.INK2, 700)
	var left := int(Game.state.draft.packs)
	var w := 130.0
	for i in left:
		var p := _pack(Rect2(Vector2((size.x - left * w - (left - 1) * 24) / 2 + i * (w + 24), size.y * 0.5 - 130), Vector2(w, 190)))
		p.set_meta("cmp", "draft:pack")
		p.gui_input.connect(func(ev): if Tap.tap(ev) and App.current: App.current.draft_pack())
		add_child(p)


## The 12 challenges, a row per group: the score to reach, the rule, what it
## gives; done ones ticked, the next one gold.
func _ladder() -> void:
	var n := int(Game.state.draft.n)
	_text("Draft & Craft", 26, 40)
	_text("%d cards in your deck" % Game.state.items.size(), 15, 80, Tok.INK2, 700)
	var cw := (size.x - 2 * PAD - 2 * GAP) / 3
	var ch := minf(118, (size.y - 125 - HubBar.H - 100 - 3 * GAP) / 4)
	for i in Draft.LAST:
		var k := i + 1
		var p := Panel.new()
		p.add_theme_stylebox_override("panel", Tok.box(Tok.CARD, 12, 3.0 if k == n else 1.5, Tok.GOLD if k == n else Tok.LINE))
		p.position = Vector2(PAD + i % 3 * (cw + GAP), 125 + i / 3 * (ch + GAP))
		p.size = Vector2(cw, ch)
		p.set_meta("cmp", "draft:n%d" % k)
		p.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(p)
		var kind := Draft.kind(k)
		var y := (ch - 78) / 2
		for row in [[str(k), 13, Tok.INK2, 800], [Util.thousands(int(Draft.tiers(Draft.round_of(k)).one)), 22, Tok.GOLD if k == n else Tok.INK, 900],
				[kind.capitalize() if kind != "" else "No rule", 12, {"request": Color("#7be0a0"), "restriction": Color("#ff9a8a")}.get(kind, Tok.INK2), 800]]:
			var l := Tok.label(row[0], row[1], row[2], row[3])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.position = Vector2(0, y)
			l.size = Vector2(cw, row[1] * 1.4)
			p.add_child(l)
			y += row[1] * 1.4 + 4
		if kind != "":  # its reward: a card, or a station
			p.add_child(_pic(load("res://assets/ui/" + ("card.png" if kind == "request" else "icon_map.webp")), 22, Vector2(cw - 27, 5)))
		if k < n:
			p.modulate = Color(0.65, 0.65, 0.65)
			var t := Tok.tick(Color.WHITE, 20, Tok.OK)
			t.position = Vector2(6, 6)
			p.add_child(t)


func _art(on: Control, station: String, r: Rect2) -> void:
	var a := TextureRect.new()
	a.texture = load("res://assets/" + Data.t("STATION_BG")[station])
	a.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	a.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	a.position = r.position
	a.size = r.size
	a.mouse_filter = MOUSE_FILTER_IGNORE
	on.add_child(a)
	var dark := ColorRect.new()
	dark.color = Color(0, 0, 0, 0.45)
	dark.position = r.position
	dark.size = r.size
	dark.mouse_filter = MOUSE_FILTER_IGNORE
	on.add_child(dark)


func _stations() -> void:
	_text("Choose a station", 26, 40)
	_text("It sells its own cards and packs", 15, 80, Tok.INK2, 700)
	var h := minf(150, (size.y - 125 - HubBar.H - 100 - 2 * GAP) / 3)
	var w := size.x - 2 * PAD
	for i in Game.state.draft.opts.size():
		var name: String = Game.state.draft.opts[i]
		var st := Catalog.station(name)
		var p := Panel.new()
		p.clip_contents = true
		p.position = Vector2(PAD, 125 + i * (h + GAP))
		p.size = Vector2(w, h)
		p.set_meta("cmp", "draft:" + name)
		add_child(p)
		_art(p, name, Rect2(Vector2.ZERO, p.size))
		var edge := Panel.new()
		edge.add_theme_stylebox_override("panel", Tok.box(Color.TRANSPARENT, 0, 3, Tok.GOLD))
		edge.size = p.size
		edge.mouse_filter = MOUSE_FILTER_IGNORE
		p.add_child(edge)
		var ic := Tok.icon(st.emoji, 60)
		ic.position = Vector2(20, (h - 60) / 2)
		p.add_child(ic)
		var l := Tok.label(name, 21, Color.WHITE, 900)
		l.position = Vector2(96, h / 2 - 32)
		p.add_child(l)
		var cap := Tok.icon(Data.t("ITEM_EMOJI")[st.capstone[1]], 30)
		cap.position = Vector2(96, h / 2 + 2)
		p.add_child(cap)
		var cl := Tok.label(st.capstone[1], 14, Color.WHITE, 700)
		cl.position = Vector2(132, h / 2 + 7)
		p.add_child(cl)
		p.gui_input.connect(func(ev): if Tap.tap(ev): Game.draft_do(Draft.visit, [name]))


## The Classic station's header: its own nodes, the line and "ITEM SHOP" moved
## up to where its elements are. Returns its foot.
func _header(station: String) -> float:
	var from := StationScreen.make()
	var foot := 100.0
	for part in ["Head", "Icon", "Title", "ShopLine", "ShopLabel"]:
		var n: Control = from.get_node("Scroll/Page/" + part)
		n.get_parent().remove_child(n)
		n.owner = null
		add_child(n)
		match part:
			"Head": n.offset_bottom = foot
			"Icon": n.texture = Data.icon(Catalog.station(station).emoji)
			"Title": StationScreen.title(n, station, size.x)
			"ShopLine": n.position.y = 66.0
			"ShopLabel": n.position.y = 71.0
	from.free()
	return foot


## What the visited station sells: 3 tier 1 cards, 3 of tier 2 or 3, its
## capstone and the packs; a price button under each.
func _shop() -> void:
	var shop: Dictionary = Game.state.draft.shop
	_art(self, shop.station, Rect2(Vector2.ZERO, size))
	var plain: Array = shop.cards.filter(func(n): return Data.t("ITEM_TIER")[n] != "CAPSTONE")
	var t1: Array = plain.filter(func(n): return Data.t("ITEM_TIER")[n] == "MATERIAL")
	var rows := [t1, plain.filter(func(n): return not t1.has(n)), shop.cards.filter(func(n): return not plain.has(n)) + [""]]
	const BUY := 34.0
	var top := _header(shop.station) + 10
	var row_h := (size.y - top - HubBar.H - 92 - 2 * GAP) / 3
	var h := minf(minf(row_h - BUY - 6, 150), (size.x - 2 * 8 - 2 * 24) / 3 * 1.4)  # 3 cards fit a narrow phone
	for r in 3:
		var w := h / 1.4
		var wide := func(n): return w * 1.5 if n != "" and r == 2 else w
		var total := -24.0
		for n in rows[r]:
			total += wide.call(n) + 24
		var x: float = (size.x - total) / 2
		for n in rows[r]:
			var at := Rect2(x, top + r * (row_h + GAP), wide.call(n), h)
			_sale(n, at, BUY)
			x += at.size.x + 24


func _sale(n: String, r: Rect2, buy_h: float) -> void:
	var s := Game.state
	var sold: bool = s.items.has(n) if n != "" else int(s.draft.shop.packs) <= 0
	var c: Control
	if n == "":
		c = _pack(r)
		var left := Tok.label("%d cards  ×%d" % [Draft.SHOP_PACK, int(s.draft.shop.packs)], 12, Color.WHITE, 900)
		left.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		left.position = Vector2(0, r.size.y - 24)
		left.size = Vector2(r.size.x, 18)
		c.add_child(left)
	else:
		c = ItemCard.make(n, {"size": true, "wide": Data.t("ITEM_TIER")[n] == "CAPSTONE"})
		c.size = r.size
		c.position = r.position
		Juice._ignore_mouse(c)
		c.mouse_filter = MOUSE_FILTER_STOP
		c.gui_input.connect(func(ev): if Tap.tap(ev) and App.current: App.current.show_card(n))
	c.modulate = Color(0.5, 0.5, 0.5) if sold else Color.WHITE
	add_child(c)
	if sold:
		var t := Tok.tick(Color.WHITE, 34, Tok.OK)
		t.position = r.get_center() - Vector2(17, 17)
		add_child(t)
		return
	var can := Draft.can_buy(s, n)
	var b := Panel.new()  # the price: "1 or" for either colour, then the suits
	b.add_theme_stylebox_override("panel", Tok.box(Tok.GOLD if can else Color("#59636e"), buy_h / 2, 2, Color("#3b2412")))
	b.set_meta("cmp", "buy:" + n)
	var p := Draft.price(s, n)
	var bits := []
	for su in p.need:
		if not bits.is_empty() and p.either:
			bits.append(Tok.label("/", 15, Tok.CARD_INK, 900))
		if p.either and int(p.need[su]) > 1 and bits.is_empty():
			bits.append(Tok.label(str(int(p.need[su])), 16, Tok.CARD_INK, 900))
		for k in 1 if p.either else int(p.need[su]):
			bits.append(Tok.icon("suitdisc:" + su, 22))
	var x := 12.0
	for bit in bits:
		if bit is Label:
			var lw := Tok.font(900).get_string_size(bit.text, HORIZONTAL_ALIGNMENT_LEFT, -1, bit.get_theme_font_size("font_size")).x
			bit.position = Vector2(x, (buy_h - Tok.font(900).get_height(bit.get_theme_font_size("font_size"))) / 2)
			x += lw + 3
		else:
			bit.position = Vector2(x, (buy_h - 22) / 2)
			x += 25
		b.add_child(bit)
	b.size = Vector2(x + 9, buy_h)
	b.position = Vector2(r.get_center().x - b.size.x / 2, r.end.y + 6)
	b.gui_input.connect(func(ev): if Tap.tap(ev): _buy(n, b))
	add_child(b)
	var miss := Draft.missing(s, n)
	var step := minf(27, r.size.y / maxi(1, miss.size()))
	for i in miss.size():  # a capstone: the parts the deck still needs, at its side
		add_child(_pic(Data.icon(Data.t("ITEM_EMOJI")[miss[i]]), step - 3, Vector2(r.position.x - 30, r.position.y + i * step)))


func _buy(n: String, at: Control) -> void:
	if not Draft.can_buy(Game.state, n) or App.current == null:
		return
	var app := App.current
	var b := SuitSpend.make()
	b.price = Draft.price(Game.state, n)
	b.anchor = app.local_rect(at.get_global_rect())
	b.size = app.size
	b.on_pay = func(picks):
		var got: Array = Game.draft_do(Draft.buy, [n, picks])
		if got.is_empty():
			return
		if n == "":
			UnlockReveal.show_on(app, "", got, "Card Pack!")
		else:
			app.draft_got(n)
	app.add_child(b)
