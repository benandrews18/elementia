## The Station Shop's Sell, Craft and Upgrade screen (the user, 2026-12-28/29): three tabs under the station's header, the list
## of cards, and at the foot the bench: what goes in on the left, what comes out on the right. The hub's
## middle button sells, crafts or upgrades, Back and the X go to the shop. What's picked and done: MatChoice.
class_name MatTrade

const TABS := ["sell", "craft", "upgrade"]
## Those the run has: Merge Mode upgrades nothing.
static func open_tabs() -> Array:
	return ["sell", "craft"] if DraftMerge.on(Game.state) else TABS


const TAB_H := 40.0
const SIDE := 12.0  # the list's margin
const STRIP := 52.0  # a row's right end when selling: what the card pays
const COL := 76.0  # a sold card's width on the bench
const DISPLAY_H := 92.0  # its height


## The list: selling, what this station pays most for first; crafting, what can be paid for first.
static func names(s: Dictionary) -> Array:
	if Draft.phase(s) != "sell":
		var all := DraftShop.made_here(s)
		return all.filter(_payable) + all.filter(func(n): return not _payable(n))
	var pay := func(n) -> int: return DraftPay.sale(s, [n]).values().reduce(func(a, b): return a + b, 0)
	return Util.stable_sort(MatChoice.deck_cards().map(func(c): return c.name).filter(func(n): return DraftPay.sellable(s, n)), func(a, b): return pay.call(b) - pay.call(a))


static func _payable(n: String) -> bool:
	return DraftPay.lacks(Game.state, DraftPay.part_price(n)).is_empty()


## What a row shows here over MatInventory.look(): the same, and it needn't be built again.
static func tag(n: String) -> String:
	if Draft.phase(Game.state) != "sell":
		return "craft|%s|%s" % [_payable(n), Draft.next_level(Game.state, n)]
	return "sell|%s" % DraftPay.sale(Game.state, [n])


## One card of the list, w wide.
static func row(n: String, w: float) -> Panel:
	if Draft.phase(Game.state) != "sell":
		var made := StationScreen.wide_row(n, w, true, true)
		if Game.state.items.has(n):  # owned: what it turns into
			var up := ItemCard.up_tag(Draft.next_level(Game.state, n))
			up.add_theme_font_size_override("font_size", 11)
			made.add_child(up)
			up.reset_size()
			up.position = Vector2(maxf(3.0, 28 - up.size.x / 2), StationScreen.WIDE_ROW_H - 20)
		if not _payable(n):
			made.self_modulate.a = 0.6
			for c in made.get_children():
				c.modulate.a = 0.45
		return made
	var r := StationScreen.wide_row(n, w - STRIP, true, true)
	r.size.x = w
	var line := ColorRect.new()
	line.color = Color(0, 0, 0, 0.14)
	line.position = Vector2(w - STRIP, 6)
	line.size = Vector2(1.5, r.size.y - 12)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(line)
	var pays := DraftPay.sale(Game.state, [n])
	if pays.is_empty():
		var none := Tok.label("0", 16, Color("#8a7a5c"), 900)
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		none.position = Vector2(w - STRIP, r.size.y / 2 - 12)
		none.size.x = STRIP
		r.add_child(none)
	for su in pays:
		var d := DraftBoard.element_disc(su, int(pays[su]), 38)
		d.position = Vector2(w - 45, (r.size.y - 38) / 2)
		Juice._ignore_mouse(d)
		r.add_child(d)
	return r


static func tabs(choice: MatChoice, y: float) -> void:
	var mat := choice.mat
	var back := Panel.new()
	back.add_theme_stylebox_override("panel", Tok.box(Color("#0b1d27"), 12, 2, Tok.GOLD))
	back.position = Vector2(SIDE, y)
	back.size = Vector2(mat.size.x - 2 * SIDE, TAB_H)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat.body.add_child(back)
	var all := open_tabs()
	var w := (back.size.x - 8) / all.size()
	for i in all.size():
		var to: String = all[i]
		var on := to == Draft.phase(Game.state)
		var l := Tok.label(to.capitalize(), 19, Tok.CARD_INK if on else Color("#c9d6dc"), 900)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.position = Vector2(4 + i * w, 4)
		l.size = Vector2(w, TAB_H - 8)
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		l.set_meta("cmp", "trade:tab:" + to)
		if on:
			l.add_theme_stylebox_override("normal", Tok.box(Color("#f3e6c8"), 9))
		else:
			l.modulate.a = 1.0 if DraftShop.can_turn(Game.state, to) else MatShop.SOLD
			l.gui_input.connect(func(ev): if Tap.tap(ev): choice.turn(to))
		back.add_child(l)


## The bench over the hub, its X going back to the shop.
static func bench(choice: MatChoice) -> Control:
	var mat := choice.mat
	var d: Control
	if choice.crafting():
		var e: Dictionary = Catalog.entry(mat.choice).duplicate()
		e.reqs = e.reqs.filter(func(r): return r.kind != "element")  # only the parts count here
		var item := ShopRow.make(e, mat.size.x - 36, Callable(), Callable())
		item.price = choice.price()
		d = StationScreen.drawer(item, mat.size)
		d.set_meta("cmp", "craft:bench")
	else:
		var trade := Control.new()
		trade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		trade.set_meta("cmp", "sell:tally")
		d = StationScreen.drawer(trade, mat.size, "")
		d.set_meta("cmp", "sell:bench")
		choice.payout = _sale(choice, trade, mat.size.x - 36)
	d.add_child(StationScreen.bench_close(mat.size, choice.go_back))
	return d


## The station's display of 4 squares (DraftPay.SELL_ROOM), the picked cards on it (tier 1 one square, the
## rest a column; a tap: back in the deck), and what they pay ({suit: n}, "any").
static func _sale(choice: MatChoice, on: Control, w: float) -> Control:
	const TOP := -14.0  # up into the bench's edge: no title there
	var half := (DISPLAY_H - 4) / 2
	var x0 := maxf(4.0, (w - 354) / 2)
	for c in 2:
		on.add_child(DisplayMatScreen.dashed(Rect2(x0 + c * (COL + 6), TOP, COL, DISPLAY_H), 8))
	var used := [0, 0]  # each column's squares
	for n in choice.sale:
		var big := DraftPay.sell_room(n) == 2
		var c := used.find(1) if not big and used.has(1) else used.find(0)
		if c < 0:
			continue
		var card := ItemCard.make(n, {"mini": true, "in_grid": false})
		card.size = Vector2(COL, DISPLAY_H if big else half)
		card.position = Vector2(x0 + c * (COL + 6), TOP + (half + 4 if used[c] == 1 else 0.0))
		used[c] += 2 if big else 1
		card.set_meta("cmp", "sell:card:" + n)
		Juice._ignore_mouse(card)
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.gui_input.connect(func(ev): if Tap.tap(ev): choice.pick_sale(n))
		on.add_child(card)
		var pts := card.get_node_or_null("Badge")  # no points here: what it pays is on the right
		if pts:
			pts.visible = false
	var x := x0 + 2 * COL + 6 + 10
	var arrow := Tok.icon("⬅️", 34)
	arrow.flip_h = true
	arrow.position = Vector2(x, TOP + DISPLAY_H / 2 - 17)
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	on.add_child(arrow)
	x += 34 + 8
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.position = Vector2(x, TOP)
	box.size = Vector2(minf(w, x0 + 354) - x, DISPLAY_H)
	on.add_child(box)
	discs(box, DraftPay.sale(Game.state, choice.sale))
	return box


## What a sale pays, in the middle of box: one line, two past 2 kinds.
static func discs(box: Control, of: Dictionary) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	var kinds: Array = (Data.t("ELEMENT_SUIT_LABEL").keys() + ["any"]).filter(func(k): return of.has(k))
	var per := 2 if kinds.size() <= 4 else 3
	var px := 58.0 if kinds.size() <= 2 else 42.0
	var lines := ceili(kinds.size() / float(per))
	for i in kinds.size():
		var d := DraftBoard.element_disc(kinds[i], int(of[kinds[i]]), px)
		var in_line := mini(per, kinds.size() - i / per * per)
		d.position = Vector2((box.size.x - in_line * (px + 8) + 8) / 2 + i % per * (px + 8), (box.size.y - lines * (px + 6) + 6) / 2 + i / per * (px + 6))
		d.set_meta("cmp", "sell:" + kinds[i])
		box.add_child(d)
