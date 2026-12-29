## The Station Shop on the Display Mat's page (DraftShop, phase "shop"): badges, packs, the parts
## shelf, selling, crafting and upgrading, one under the other (the user, 2026-12-28). Selling, crafting, upgrading and badges open their own screens (MatChoice); an item or
## a pack tapped is picked, and the hub's middle button buys it. Continue, in the hub, goes on (MatChoice.leave_shop).
class_name MatShop

const GAP := 12.0
const PACK_GAP := 20.0  # room for a price and the next one's tier
const BAND := 26.0  # a section's name
const SELL_H := 46.0
const BADGE_H := 0.29  # of the page
const SOLD := 0.45  # how faint a section with nothing left is


static func fill(page: Control, choice: MatChoice) -> void:
	var s := Game.state
	var mat := choice.mat
	var w := page.size.x
	var y := 8.0
	var can := DraftShop.can_sell(s)
	var trades: Array[GlossButton] = []
	var tabs := MatTrade.open_tabs()
	for i in tabs.size():
		var to: String = tabs[i]
		var b: GlossButton = Tok.make("res://ui/pieces/gloss_button.tscn")
		b.text = to.capitalize()
		b.font_size = 21
		b.size = Vector2((w - (tabs.size() + 1) * GAP) / tabs.size(), SELL_H)
		b.position = Vector2(GAP + i * (b.size.x + GAP), page.size.y - SELL_H - 14)
		page.add_child(b)
		b.gui_input.connect(func(ev): if Tap.tap(ev) and not mat.playing: _trade(mat, to))
		b.set_meta("cmp", "shop:" + to)
		b.modulate.a = 1.0 if (can if to == "sell" else not DraftShop.craftable(s, to == "upgrade").is_empty()) else SOLD
		trades.append(b)
	var shelf := _shelf(page, mat, 0)
	shelf.position.y = trades[0].position.y - 8 - shelf.size.y
	# Badges: a tap opens the choice, the one tapped picked.
	var badge_h := page.size.y * BADGE_H
	var ids: Array = s.draft.shop.badges
	var badges := _section(page, "Badges", y, badge_h, func(): _open_badges(mat, ""), "You have %d/%d" % [Badges.held(s).size(), Badges.room(s)])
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
	if mat.shop_opens:  # not back from one of its screens: those slide (MatMoves)
		var parts: Array = [badges, packs, shelf] + trades
		for i in parts.size():
			Juice.pop(parts[i], i * 0.06, 0.85)
	if mat.choice != "" and s.draft.shop.shelf.has(mat.choice):  # the item picked, its whole card over the shelf: what it's for
		var big := CardPop.side_card(mat.choice, CARD_W, false, 0.0, false, Draft.next_level(s, mat.choice))
		big.position = Vector2((w - CARD_W) / 2, shelf.position.y - big.size.y * big.scale.y - 6)
		big.set_meta("cmp", "shop:card")
		Juice._ignore_mouse(big)
		big.mouse_filter = Control.MOUSE_FILTER_STOP
		big.gui_input.connect(func(ev): if Tap.tap(ev): _pick(mat, mat.choice))  # put away
		page.add_child(big)


const CARD_W := 200.0


## To selling, crafting or upgrading, or why not.
static func _trade(mat: DisplayMatScreen, to: String) -> void:
	var was := mat.choice
	mat.choice = ""
	if not Game.draft_do({"sell": DraftShop.open_sale, "craft": DraftShop.open_craft, "upgrade": DraftShop.open_upgrade}[to]):
		mat.choice = was
		mat.show_toast(why_not(to))
		return
	if App.current:
		App.current.sync_hub()


static func why_not(to: String) -> String:
	return no_sale() if to == "sell" else "You need all the parts of a new item." if to == "craft" else "You need an item and all its parts."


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
	const PLANK := 42.0
	var s := Game.state
	var w := page.size.x
	var names: Array = s.draft.shop.shelf
	var foot := BAND + 6 + PRICE + PIC  # where they stand
	var c := _section(page, "Parts", y, foot + PLANK - 3 - BAND - 6, func(): pass, "New stock!" if s.draft.shop.get("fresh") else "")
	c.set_meta("cmp", "shop:shelf")
	c.modulate.a = 1.0 if names.any(func(n): return n != "") else SOLD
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
		l.position = Vector2(0, foot + 10 - it.position.y)
		it.add_child(l)
		l.size = Vector2(cell, PLANK - 14)
		if s.items.has(n):  # owned: ticked, and what buying it again does
			var tk := Tok.tick(Color.WHITE, 20, Tok.OK)
			tk.position = ic.position + Vector2(px - 14, -4)
			tk.set_meta("cmp", "shelf:owned:" + n)
			it.add_child(tk)
			var up := ItemCard.up_tag(Draft.next_level(s, n))
			up.add_theme_font_size_override("font_size", 11)
			up.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			up.clip_text = true
			it.add_child(up)
			var tag := Vector2(minf(60, cell - 4), 18)  # 6 on the shelf: clear of its neighbours'
			up.set_deferred("size", tag)  # in the tree by then: before, a label keeps its first, wider least size
			up.position = Vector2((cell - tag.x) / 2, foot - 8 - it.position.y)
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


## A section: its name on the parchment between two lines, a break from the one above (the user, 2026-12-28; what's
## to say of it at its right end), room for h under it; a tap anywhere on it.
static func _section(page: Control, title: String, y: float, h: float, tapped: Callable, note := "") -> Control:
	var c := Control.new()
	c.position = Vector2(0, y)
	c.size = Vector2(page.size.x, BAND + 6 + h)
	var name := _line(title, 19, Tok.PARCH_INK, c)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var half := Tok.font(900).get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x / 2 + 10
	var end := c.size.x - GAP - (Tok.font(900).get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 8 if note != "" else 0.0)
	for x: Vector2 in [Vector2(GAP, c.size.x / 2 - half), Vector2(c.size.x / 2 + half, end)]:
		var ln := ColorRect.new()
		ln.color = Color(Tok.PARCH_INK, 0.45)
		ln.position = Vector2(x.x, BAND / 2)
		ln.size = Vector2(x.y - x.x, 2)
		ln.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(ln)
	if note != "":
		var l := _line(note, 13, Tok.PARCH_TEXT, c)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.set_meta("cmp", "shop:note")
	c.gui_input.connect(func(ev): if Tap.tap(ev): tapped.call())
	page.add_child(c)
	return c


static func _line(text: String, px: int, ink: Color, on: Control) -> Label:
	var l := Tok.label(text, px, ink, 900)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = Vector2(GAP, 0)
	l.size = Vector2(on.size.x - 2 * GAP, BAND)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	on.add_child(l)
	return l
