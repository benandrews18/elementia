## Draft & Craft's own screen (MECHANICS.md "F"), in place of the map: the
## starting station, its first two packs; after them only what's behind the Display Mat, which has
## the challenges and the choices (packs, cards, stations), one straight after
## the other (the user, 2026-12-04). A station visited is StationScreen, with a
## shorter header. The hub's middle button does each step (App._draft_home()).
class_name DraftScreen
extends Control

const PAD := 14.0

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
	if Draft.phase(Game.state) == "start":
		_stations()
		StationScreen.corner_buttons(self, true, false)
		return
	if Draft.phase(Game.state) == "packs":
		_packs()
	StationScreen.corner_buttons(self, true)


func _text(t: String, px: float, y: float, color := Color.WHITE, weight := 900) -> Label:
	var l := Tok.label(t, px, color, weight)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(PAD + 46, y)
	l.size = Vector2(size.x - 2 * (PAD + 46), px * 1.4)
	add_child(l)
	return l


static func _pic(tex: Texture2D, px: float, at: Vector2) -> TextureRect:
	var p := TextureRect.new()
	p.texture = tex
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p.size = Vector2(px, px)
	p.position = at
	p.mouse_filter = MOUSE_FILTER_IGNORE
	return p


var choice := ""  # the starting station picked


## The starting station (the user, 2026-12-04): all 8, as big as they go, the
## colours of its packs over each.
func _stations() -> void:
	const TOP := 66.0
	const DISC := 30.0
	var t := _text("Choose Your First Station!", 21, 18, Color("#ffe08a"))
	t.position.x = PAD
	t.size.x = size.x - 2 * PAD - 52  # clear of the gear
	var names: Array = Data.t("STATION_BY_NAME").keys()
	var cell := Vector2((size.x - 2 * PAD) / 2, (size.y - HubBar.H - 34 - TOP) / 4)  # 34: the hub's middle button stands over its bar
	for i in names.size():
		var n: String = names[i]
		var p := Panel.new()
		p.add_theme_stylebox_override("panel", Tok.box(Tok.station_color(n).darkened(0.25), 14, 4, Color("#4fe583") if n == choice else Tok.GOLD, 5, 3))
		p.size = cell - Vector2(10, DISC / 2 + 10)
		p.position = Vector2(PAD + (i % 2) * cell.x + 5, TOP + (i / 2) * cell.y + DISC / 2)
		p.set_meta("cmp", "start:" + n)
		p.gui_input.connect(func(ev): if Tap.tap(ev):
			choice = n
			_redraw()
			if App.current:
				App.current.sync_hub())
		add_child(p)
		var px := minf(p.size.x - 20, p.size.y - DISC / 2 - 28)
		p.add_child(_pic(Data.icon(Catalog.station(n).emoji), px, Vector2((p.size.x - px) / 2, DISC / 2 + 2)))
		var l := Tok.label(n, 15, Color.WHITE, 900)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(4, p.size.y - 27)
		l.size = Vector2(p.size.x - 8, 20)
		p.add_child(l)
		for k in 2:
			p.add_child(_pic(Data.icon("suitdisc:" + Data.t("DRAFT_PACK_SUITS")[n][k]), DISC, Vector2(p.size.x / 2 + (-DISC - 3 if k == 0 else 3.0), -DISC / 2)))


## The picked station's two packs (the hub's Go).
func begin() -> void:
	if choice != "":
		Juice.buzz()
		Game.draft_do(Draft.begin, [choice])


## The first two packs, on the mat as every later choice of packs is.
func _packs() -> void:
	var left: Array = Game.state.draft.opts
	var sz := Vector2(130, 182)
	var page := Panel.new()
	var wood := Tok.box(Color("#cda874"), 14, 4, Color("#ffe08a"), 12, 0, Color("#ffd35a", 0.6))
	page.add_theme_stylebox_override("panel", wood)
	page.size = Vector2(size.x - 8, sz.y + 36)
	page.position = Vector2(4, (size.y - HubBar.H - page.size.y) / 2)
	add_child(page)
	var t := _text("Open Your Tier I Packs!", 26, page.position.y - 50, Color("#ffe08a"))
	t.position.x = 0
	t.size.x = size.x
	for i in left.size():
		var p := DisplayMatScreen.choice_tile(left[i], sz, 1)
		p.size = sz
		p.position = Vector2((page.size.x - left.size() * sz.x - (left.size() - 1) * 24) / 2 + i * (sz.x + 24), 18)
		Juice._ignore_mouse(p)
		p.mouse_filter = MOUSE_FILTER_STOP
		p.set_meta("cmp", "draft:pack")
		p.gui_input.connect(func(ev): if Tap.tap(ev) and App.current: App.current.draft_pack(i))
		page.add_child(p)


const PACK := Vector2(98, 106)  # a pack for sale
const BUY := 26.0  # its price's height; Add's, on the mat
const OVER := 14.0  # how far that stands over the card's top edge


## "Card Packs" in the shop's header: one of each of the station's colours, as
## on the mat, the price under it (the user, 2026-12-04). A tap pays. Returns
## their foot.
static func pack_sale(on: Control, w: float, y: float) -> float:
	for line in [["CARD PACKS", 18, 900, Color.WHITE], ["Choose 1 of 3 Cards", 14, 800, Color("#d6e6f0")]]:
		var l := Tok.label(line[0], line[1], line[3], line[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(0, y)
		l.size = Vector2(w, line[1] * 1.3)
		on.add_child(l)
		y += line[1] * 1.3
	y += 14  # its tier stands over the pack
	var suits: Array = Data.t("DRAFT_PACK_SUITS")[Game.state.draft.shop.station]
	for i in 2:
		var su: String = suits[i]
		var p := DisplayMatScreen.choice_tile({"kind": "suit", "name": su}, PACK, Draft.pack_tier(Game.state, su))
		p.size = PACK
		p.position = Vector2(w / 2 + (-PACK.x - 15 if i == 0 else 15.0), y)
		Juice._ignore_mouse(p)
		on.add_child(p)
		if not Draft.pack_left(Game.state, su):
			p.modulate = Color(0.5, 0.5, 0.5)
			var t := Tok.tick(Color.WHITE, 34, Tok.OK)
			t.position = p.position + PACK / 2 - Vector2(17, 17)
			on.add_child(t)
			p.set_meta("cmp", "buy:" + su)
			continue
		var can := Draft.can_buy(Game.state, su)
		var b := Panel.new()
		b.add_theme_stylebox_override("panel", Tok.box(Tok.OK if can else Color("#59636e"), 10, 2, Color("#f4e3b8") if can else Color("#3a424a"), 3, 2))
		b.size = Vector2(54, BUY)
		b.position = Vector2((PACK.x - 54) / 2, PACK.y + 6)
		b.mouse_filter = MOUSE_FILTER_IGNORE
		var n := Tok.label("3", 15, Color.WHITE, 900)
		n.position = Vector2(10, 2)
		b.add_child(n)
		b.add_child(_pic(Data.icon("suitdisc:" + su), 19, Vector2(24, 3.5)))
		p.add_child(b)
		var hit := Control.new()  # the pack and its price
		hit.position = p.position
		hit.size = PACK + Vector2(0, 6 + BUY)
		hit.mouse_filter = MOUSE_FILTER_PASS
		hit.set_meta("cmp", "buy:" + su)
		hit.gui_input.connect(func(ev): if Tap.tap(ev): buy(su, hit.get_global_rect()))
		on.add_child(hit)
	return y + PACK.y + 6 + BUY


## Pays for a card (or a pack: its suit) from a window at that button (global).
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
		if Draft.is_pack(n):
			Juice.buzz()
			app.open_panel("drawer")  # 1 of its 3 cards
		else:
			app.draft_got(n)
	app.add_child(b)
