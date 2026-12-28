## The Station Shop on the Display Mat's page (DraftShop, phase "shop"): badges, packs, the parts
## shelf, selling and crafting, one under the other (the user, 2026-12-28). Selling, crafting and badges open their own screens (MatChoice); an item or
## a pack tapped is picked, and the hub's middle button buys it. Continue, in the hub, goes on (MatChoice.leave_shop).
class_name MatShop

const GAP := 12.0
const PACK_GAP := 20.0  # room for a price and the next one's tier
const BAND := 30.0
const SELL_H := 46.0
const BADGE_H := 0.29  # of the page
const SOLD := 0.45  # how faint a section with nothing left is


static func fill(page: Control, choice: MatChoice) -> void:
	var s := Game.state
	var mat := choice.mat
	var w := page.size.x
	var y := 8.0
	var can := DraftShop.can_sell(s)
	var sell: GlossButton = Tok.make("res://ui/pieces/gloss_button.tscn")
	sell.text = "Sell"
	sell.font_size = 24
	sell.position = Vector2(GAP, page.size.y - SELL_H - 14)
	sell.size = Vector2((w - 3 * GAP) / 2, SELL_H)
	page.add_child(sell)
	sell.gui_input.connect(func(ev): if Tap.tap(ev) and not mat.playing:
		if not can:
			mat.show_toast(no_sale())
			return
		mat.choice = ""
		Game.draft_do(DraftShop.open_sale)
		if App.current:
			App.current.sync_hub())
	sell.set_meta("cmp", "shop:sell")
	sell.modulate.a = 1.0 if can else SOLD
	var craft: GlossButton = Tok.make("res://ui/pieces/gloss_button.tscn")
	craft.text = "Craft"
	craft.font_size = 24
	craft.position = sell.position + Vector2(sell.size.x + GAP, 0)
	craft.size = sell.size
	page.add_child(craft)
	craft.gui_input.connect(func(ev): if Tap.tap(ev) and not mat.playing:
		if DraftShop.craftable(Game.state).is_empty():
			mat.show_toast("You need all the parts of an item.")
			return
		mat.choice = ""
		Game.draft_do(DraftShop.open_craft)
		if App.current:
			App.current.sync_hub())
	craft.set_meta("cmp", "shop:craft")
	craft.modulate.a = 1.0 if not DraftShop.craftable(s).is_empty() else SOLD
	var shelf := _shelf(page, mat, 0)
	shelf.position.y = sell.position.y - 8 - shelf.size.y
	# Badges: a tap opens the choice, the one tapped picked.
	var badge_h := page.size.y * BADGE_H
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
	y += BAND + 6 + badge_h + 8
	# Packs.
	var pack_h := shelf.position.y - y - BAND - 6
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
		tile.gui_input.connect(func(ev): if Tap.tap(ev): _pick(mat, opts[i].name))
		if mat.choice == opts[i].name:
			tile.add_child(MatChoice.ring(tile.size))
			tile.move_child(tile.get_child(-1), 0)
		packs.add_child(tile)
	if choice.shop_new:  # the shop opens, or comes back from one of its screens
		choice.shop_new = false
		for i in 5:
			Juice.pop([badges, packs, shelf, sell, craft][i], i * 0.06, 0.85)
	if mat.choice != "" and s.draft.shop.shelf.has(mat.choice):  # the item picked, its whole card over the shelf: what it's for
		var big := CardPop.side_card(mat.choice, CARD_W, false, 0.0, false, Draft.next_level(s, mat.choice))
		big.position = Vector2((w - CARD_W) / 2, shelf.position.y - big.size.y * big.scale.y - 6)
		big.set_meta("cmp", "shop:card")
		Juice._ignore_mouse(big)
		big.mouse_filter = Control.MOUSE_FILTER_STOP
		big.gui_input.connect(func(ev): if Tap.tap(ev): _pick(mat, mat.choice))  # put away
		page.add_child(big)


const CARD_W := 200.0


## Why nothing can be sold.
static func no_sale() -> String:
	return "You already sold here." if Game.state.draft.shop.sold else "Your deck keeps at least %d cards." % DraftPay.LEAST


## Picked, or let go again.
static func _pick(mat: DisplayMatScreen, n: String) -> void:
	if mat.playing:
		return
	mat.choice = "" if mat.choice == n else n
	mat._redraw()
	if App.current:
		App.current.sync_hub()


## The parts shelf: each item stands on a plank, its price over it (what's short, faded), its name on the
## plank's front. One bought leaves its gap.
static func _shelf(page: Control, mat: DisplayMatScreen, y: float) -> Control:
	const PRICE := 24.0
	const PIC := 58.0
	const PLANK := 34.0
	var s := Game.state
	var w := page.size.x
	var names: Array = s.draft.shop.shelf
	var foot := BAND + 6 + PRICE + PIC  # where they stand
	var c := _section(page, "Parts", y, foot + PLANK - 3 - BAND - 6, func(): pass)
	c.set_meta("cmp", "shop:shelf")
	c.modulate.a = 1.0 if names.any(func(n): return n != "") else SOLD
	if s.draft.shop.get("fresh"):
		var t := Tok.label("New stock!", 13, Tok.GLOW, 900)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		t.position = Vector2(w - GAP - 110, 0)
		t.size = Vector2(100, BAND)
		t.set_meta("cmp", "shop:fresh")
		c.add_child(t)
	var plank := Panel.new()
	plank.add_theme_stylebox_override("panel", Tok.box(Color("#7a4d25"), 6, 2, Color("#3b2412"), 5, 3, Color(0, 0, 0, 0.4)))
	plank.position = Vector2(GAP, foot - 3)
	plank.size = Vector2(w - 2 * GAP, PLANK)
	plank.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(plank)
	var ledge := ColorRect.new()
	ledge.color = Color("#b98347")
	ledge.position = Vector2(3, 2)
	ledge.size = Vector2(plank.size.x - 6, 4)
	ledge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plank.add_child(ledge)
	var cell := minf((w - 2 * GAP) / maxf(1, names.size()), 104)
	var px := minf(PIC, cell - 8)
	for i in names.size():
		var n: String = names[i]
		if n == "":
			continue
		var it := Control.new()
		it.position = Vector2(_x(i, names.size(), cell, w, 0), BAND + 5)
		it.size = Vector2(cell, c.size.y - BAND - 5)
		it.set_meta("cmp", "choice:" + n)
		if n == mat.choice:
			var r := MatChoice.ring(it.size - Vector2(14, 14))
			r.position += Vector2(7, 7)
			it.add_child(r)
		var need := DraftPay.part_price(n)
		var short := DraftPay.lacks(s, need)
		var cost: Array = []
		for su in need:
			for k in int(need[su]):
				cost.append(su)
		for k in cost.size():
			var d := Tok.icon("suitdisc:" + cost[k], PRICE)
			d.position = Vector2(cell / 2 + (k - cost.size() / 2.0) * PRICE, 0)
			d.modulate.a = 0.35 if short.has(cost[k]) else 1.0
			d.set_meta("cmp", "shelf:cost%d" % k)
			it.add_child(d)
		var ic := Tok.icon(Data.t("ITEM_EMOJI")[n], px)
		ic.position = Vector2((cell - px) / 2, foot - px - it.position.y)
		ic.set_meta("cmp", "shelf:icon:" + n)
		it.add_child(ic)
		var l := Tok.label(n, 11, Color.WHITE, 800)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_constant_override("line_spacing", -4)
		l.position = Vector2(0, foot + 3 - it.position.y)
		it.add_child(l)
		l.size = Vector2(cell, PLANK - 6)
		Juice._ignore_mouse(it)
		it.mouse_filter = Control.MOUSE_FILTER_STOP
		it.gui_input.connect(func(ev): if Tap.tap(ev): _pick(mat, n))
		c.add_child(it)
	return c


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
