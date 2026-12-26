## The Station Shop on the Display Mat's page (DraftShop, phase "shop"): sell cards, badges, packs, one
## under the other. A tap on the first two opens their own screens (MatChoice); a pack tapped is
## picked, and the hub's middle button opens it, or goes on with none picked.
class_name MatShop

const GAP := 12.0
const PACK_GAP := 20.0  # room for a price and the next one's tier
const BAND := 30.0
const SOLD := 0.45  # how faint a section with nothing left is


static func fill(page: Control, choice: MatChoice) -> void:
	var s := Game.state
	var mat := choice.mat
	var w := page.size.x
	var room := page.size.y - 3 * (BAND + 10) - 16
	var y := 8.0
	# Sell: the pictures of what could go, the cards of fewest points first.
	var can := DraftShop.can_sell(s)
	var sell_h := room * 0.13
	var sell := _section(page, "Sell Items", y, sell_h, func():
		if not can:
			mat.show_toast("You already sold here." if s.draft.shop.sold else "Your deck keeps at least %d cards." % DraftPay.LEAST)
			return
		mat.choice = ""
		Game.draft_do(DraftShop.open_sale))
	sell.set_meta("cmp", "shop:sell")
	sell.modulate.a = 1.0 if can else SOLD
	var cards: Array = MatChoice.deck_cards().map(func(c): return c.name).filter(func(n): return DraftPay.sellable(s, n))
	var px := minf(sell_h, 44 * Tok.up(1.35))
	cards = cards.slice(0, int((w - 2 * GAP) / (px + 6)))
	for i in cards.size():
		var ic := Tok.icon(Catalog.mat_card(cards[i]).emoji, px)
		ic.position = Vector2((w - cards.size() * (px + 6) + 6) / 2 + i * (px + 6), BAND + 6 + (sell_h - px) / 2)
		sell.add_child(ic)
	Juice._ignore_mouse(sell)
	sell.mouse_filter = Control.MOUSE_FILTER_STOP
	y += BAND + 10 + sell_h + 4
	# Badges: a tap opens the choice, the one tapped picked.
	var badge_h := room * 0.45
	var held := "%d/%d" % [Badges.held(s).size(), Badges.room(s)]
	var ids: Array = s.draft.shop.badges
	var badges := _section(page, "Badges  " + held, y, badge_h, func(): _open_badges(mat, ""))
	badges.set_meta("cmp", "shop:badges")
	badges.modulate.a = 1.0 if not ids.is_empty() else SOLD
	var bw := (w - 4 * GAP) / 3
	for i in ids.size():
		var tile := MatChoice.badge_tile(ids[i], Vector2(bw, badge_h))
		tile.position = Vector2(_x(i, ids.size(), bw, w), BAND + 6)
		Juice._ignore_mouse(tile)
		tile.mouse_filter = Control.MOUSE_FILTER_STOP
		tile.set_meta("cmp", "shop:badge:" + ids[i])
		tile.gui_input.connect(func(ev): if Tap.tap(ev): _open_badges(mat, ids[i]))
		badges.add_child(tile)
	y += BAND + 10 + badge_h + 4
	# Packs.
	var pack_h := page.size.y - y - BAND - 16
	var packs := _section(page, "Packs", y, pack_h, func(): pass)
	packs.set_meta("cmp", "shop:packs")
	var opts: Array = s.draft.opts
	packs.modulate.a = 1.0 if not opts.is_empty() else SOLD
	var many := maxi(opts.size(), DraftPacks.OFFER[Draft.stage(s) - 1])  # as many as at first: they don't grow as they're bought
	var pw := minf((pack_h - 26) / mat.card_ratio, (w - 28 - (many - 1) * PACK_GAP) / many)
	for i in opts.size():
		var tile := MatChoice.priced_pack(opts[i], Vector2(pw, pw * mat.card_ratio))
		tile.position = Vector2(_x(i, opts.size(), pw, w, PACK_GAP), BAND + 14)
		tile.set_meta("cmp", "choice:" + opts[i].name)
		tile.gui_input.connect(func(ev): if Tap.tap(ev):
			mat.choice = "" if mat.choice == opts[i].name else opts[i].name
			mat._redraw()
			if App.current:
				App.current.sync_hub())
		if mat.choice == opts[i].name:
			tile.add_child(MatChoice.ring(tile.size))
			tile.move_child(tile.get_child(-1), 0)
		packs.add_child(tile)
	if choice.shop_new:  # the shop opens, or comes back from one of its screens
		choice.shop_new = false
		for i in 3:
			Juice.pop([sell, badges, packs][i], i * 0.06, 0.85)


## Where the i-th of n goes, centred.
static func _x(i: int, n: int, each: float, w: float, gap := GAP) -> float:
	return (w - n * each - (n - 1) * gap) / 2 + i * (each + gap)


static func _open_badges(mat: DisplayMatScreen, id: String) -> void:
	if mat.playing:
		return
	mat.choice = id
	if not Game.draft_do(DraftShop.open_badges):
		mat.choice = ""
		return
	if App.current:
		App.current.sync_hub()


## A section: its name in the wooden band, room for h under it; a tap anywhere on it.
static func _section(page: Control, title: String, y: float, h: float, tapped: Callable) -> Control:
	var c := Control.new()
	c.position = Vector2(0, y)
	c.size = Vector2(page.size.x, BAND + 6 + h)
	c.add_child(band(title, page.size.x - 2 * GAP, BAND))
	c.get_child(0).position = Vector2(GAP, 0)
	c.gui_input.connect(func(ev): if Tap.tap(ev): tapped.call())
	page.add_child(c)
	return c


## The wooden band a part of the page is named on.
static func band(title: String, w: float, h: float, label_h := 0.0) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", Tok.box(Color("#5a3d1e"), 10, 3, Tok.GOLD, 4, 2, Color(0, 0, 0, 0.35)))
	p.size = Vector2(w, h)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Tok.label(title, 19 if label_h > 0 else 17, Color.WHITE, 900)
	l.add_theme_color_override("font_shadow_color", Color.BLACK)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size = Vector2(w, label_h if label_h > 0 else h)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	return p
