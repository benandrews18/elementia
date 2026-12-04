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


const BUY := 26.0  # the Craft button's height
const OVER := 14.0  # how far it stands over its card's top edge


## What the visited station sells: 3 tier 1 cards, 3 of tier 2 or 3, its
## capstone's full card (parts and all) and the packs; a Craft button on each
## card's top edge, between its points and its price.
func _shop() -> void:
	var shop: Dictionary = Game.state.draft.shop
	_art(self, shop.station, Rect2(Vector2.ZERO, size))
	var tier := func(n): return Data.t("ITEM_TIER")[n]
	var rows := [shop.cards.filter(func(n): return tier.call(n) == "MATERIAL"), shop.cards.filter(func(n): return tier.call(n) in ["COMPONENT", "CREATION"])]
	var top := _header(shop.station) + 8
	var room := size.y - top - HubBar.H - 80 - 3 * OVER - 2 * GAP
	var cap: CardPop = null
	var last := Vector2.ZERO  # the capstone's size
	for n in shop.cards.filter(func(x): return tier.call(x) == "CAPSTONE"):
		cap = CardPop.full_side(n, Vector2(size.x - 2 * 16, room * 0.43))
		last = cap.size * cap.scale
	var h := minf(minf((room - last.y) / 2, 165), (size.x - 2 * 8 - 2 * 16) / 3 * 1.4)  # 3 cards fit a narrow phone
	var w := h / 1.4
	var y := top + OVER
	for row in rows:
		var x: float = (size.x - row.size() * w - (row.size() - 1) * 16) / 2
		for n in row:
			var card := ItemCard.make(n, {"size": true})
			card.size = Vector2(w, h)
			Juice._ignore_mouse(card)
			_sale(n, card, Vector2(x, y), card.size)
			x += w + 16
		y += h + GAP + OVER
	if cap:
		Juice._ignore_mouse(cap)
		_sale(cap.entry.name, cap, Vector2((size.x - last.x) / 2, y), last)
	_pack_sale(Vector2(App.EDGE + 58 + 6, size.y - HubBar.H - 14 - 58))


## A card for sale, sz on screen, with its Craft button.
func _sale(n: String, c: Control, at: Vector2, sz: Vector2) -> void:
	var s := Game.state
	c.position = at
	c.mouse_filter = MOUSE_FILTER_STOP
	c.gui_input.connect(func(ev): if Tap.tap(ev) and App.current: App.current.show_card(n))
	add_child(c)
	if s.items.has(n):
		c.modulate = Color(0.5, 0.5, 0.5)
		var t := Tok.tick(Color.WHITE, 34, Tok.OK)
		t.position = at + sz / 2 - Vector2(17, 17)
		add_child(t)
		return
	# Craft, over the card's own suit icons: they are its price (the user, 2026-12-03).
	var can := Draft.can_buy(s, n)
	var b := Panel.new()
	b.add_theme_stylebox_override("panel", Tok.box(Tok.OK if can else Color("#59636e"), 10, 2, Color("#f4e3b8") if can else Color("#3a424a"), 3, 2))
	b.set_meta("cmp", "buy:" + n)
	var l := Tok.label("Craft", 13, Color.WHITE, 900)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_child(l)
	b.gui_input.connect(func(ev): if Tap.tap(ev): buy(n, b.get_global_rect()))
	add_child(b)
	var p := Draft.price(s, n)
	# The Crafting Bench's wood behind the button and the suits under it: over
	# the card, under both (the user, 2026-12-03).
	var suits: Control = c.get_node("Card/Costs" if c is CardPop else "Pips")
	var k := c.scale.x
	var icons := Vector2(26, 62) if p.either else Vector2(60 * k, suits.get_combined_minimum_size().y * k) if c is CardPop \
		else Vector2(c._pips[0].size.x, c._pips.size() * (c._pips[0].size.y + 2))
	var from := 60 * k if c is CardPop else 30.0  # clear of the points
	var to := sz.x - icons.x - 6
	b.size = Vector2(minf(62, to - from - 5), BUY)
	b.position = at + Vector2(to - b.size.x, -OVER)
	l.size = b.size
	for r in [Rect2(to, -4, icons.x + 10, icons.y + 14), Rect2(b.position - at - Vector2(4, 4), b.size + Vector2(8, 8))]:
		var wood := Frame9.new()
		wood.position = r.position / k
		wood.size = r.size
		wood.scale = Vector2.ONE / k
		wood.mouse_filter = MOUSE_FILTER_IGNORE
		suits.get_parent().add_child(wood)
		suits.get_parent().move_child(wood, suits.get_index())
	if p.either:  # no suits on the card itself: either colour pays, one "or" the other
		var su: Array = p.need.keys()
		var mid := at.x + sz.x - 13
		add_child(_pic(Data.icon("suitdisc:" + su[0]), 22, Vector2(mid - 11, at.y + 7)))
		_mark("or", Vector2(mid, at.y + 29), 12)
		add_child(_pic(Data.icon("suitdisc:" + su[1]), 22, Vector2(mid - 11, at.y + 43)))


## The packs, on the bottom row beside the Collections star: the hand's Deck
## button and, on wood, 3 of one colour or the other.
func _pack_sale(at: Vector2) -> void:
	var b := _pic(load("res://assets/icons/v2/card_deck.png"), 58, at)
	b.mouse_filter = MOUSE_FILTER_STOP
	b.set_meta("cmp", "buy:")
	b.modulate = Color.WHITE if Draft.can_buy(Game.state, "") else Color(0.55, 0.55, 0.55)
	b.add_child(HubBar._badge(str(int(Game.state.draft.shop.packs)), Vector2(40, -8)))
	b.gui_input.connect(func(ev): if Tap.tap(ev): buy("", b.get_global_rect()))
	add_child(b)
	if Game.state.draft.shop.packs <= 0:
		return
	var wood := Frame9.new()
	wood.position = at + Vector2(59, -5)
	wood.size = Vector2(44, 68)
	wood.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(wood)
	var p := Draft.price(Game.state, "")
	var su: Array = p.need.keys()
	for i in 2:
		var y := at.y + 2 + i * 34
		_mark(str(int(p.need[su[i]])), Vector2(at.x + 71, y - 1), 14)
		add_child(_pic(Data.icon("suitdisc:" + su[i]), 19, Vector2(at.x + 77, y)))
	_mark("or", at + Vector2(81, 20), 12)


## A white outlined word centred on at.x.
func _mark(t: String, at: Vector2, px: int) -> void:
	var l := Tok.label(t, px, Color.WHITE, 900)
	l.add_theme_color_override("font_outline_color", Color("#1b2430"))
	l.add_theme_constant_override("outline_size", 5)
	l.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(l)
	l.size = l.get_minimum_size()
	l.position = Vector2(at.x - l.size.x / 2, at.y)


## Pays for a card ("": a pack) from a window at that button (global).
static func buy(n: String, at: Rect2) -> void:
	if not Draft.can_buy(Game.state, n) or App.current == null:
		return
	var app := App.current
	var b := SuitSpend.make()
	b.price = Draft.price(Game.state, n)
	b.anchor = app.local_rect(at)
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
