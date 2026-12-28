## Mockup of the shared Sell and Craft screen (not the game's: PLAN.md, the Station Shop's review, E).
##   G --path godot --position -20000,-20000 res://tests/shots/shot.tscn -- --screen res://tests/shots/sell_craft_mock.gd --save res://tests/fixtures/station_visit7.json --mock sell|craft --wait 4 --out C:/x/y.png
extends Control

const TAB_H := 40.0
const BENCH := 150.0  # the wood over the stock bar's row
const SIDE := 12.0

var mat: DisplayMatScreen
var craft := false
var layer: Control


func _ready() -> void:
	craft = load("res://tests/shots/shot.gd")._args().get("mock", "sell") == "craft"
	var screen: Control = load("res://tests/shots/shot_states.gd").new()
	screen.state = "draft_craft" if craft else "draft_sell"
	add_child(screen)
	screen.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	await get_tree().create_timer(2.5).timeout
	mat = App.current.panel_node
	Game.state.elements = {"reactive": 1.0, "metal": 1.0}
	if craft:
		mat.choice = _makes()[0]
	mat._redraw()
	App.current.sync_hub()
	await get_tree().create_timer(0.6).timeout
	_build()


func _build() -> void:
	for tag in ["choice:spot", "deck:head", "craft:bench", "choice:title"]:
		for c in mat.find_children("*", "Control", true, false):
			if c.get_meta("cmp", "") == tag:
				c.visible = false
	mat.page.visible = false
	mat._scroll.visible = false
	layer = Control.new()
	layer.size = mat.size
	mat.body.add_child(layer)
	mat.body.move_child(layer, 0)
	var top: float = mat.draft.head_end + 8
	var bench_y := mat.draft.stock_y() - BENCH + 6
	_tabs(top)
	_list(top + TAB_H + 8, bench_y - 12)
	_bench(bench_y)


func _tabs(y: float) -> void:
	var w := (mat.size.x - 2 * SIDE) / 2
	var back := Panel.new()
	back.add_theme_stylebox_override("panel", Tok.box(Color("#0b1d27"), 12, 2, Tok.GOLD))
	back.position = Vector2(SIDE, y)
	back.size = Vector2(2 * w, TAB_H)
	layer.add_child(back)
	for i in 2:
		var on := (i == 1) == craft
		var l := Tok.label(["Sell", "Craft"][i], 19, Tok.CARD_INK if on else Color("#c9d6dc"), 900)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.position = Vector2(4 + i * w, 4) - Vector2(i * 4, 0)
		l.size = Vector2(w - 4, TAB_H - 8)
		if on:
			l.add_theme_stylebox_override("normal", Tok.box(Color("#f3e6c8"), 9))
		back.add_child(l)


## What the deck's parts make: what can be paid for first.
func _makes() -> Array:
	var all := DraftShop.craftable(Game.state)
	return all.filter(_payable) + all.filter(func(n): return not _payable(n))


func _payable(n: String) -> bool:
	return DraftPay.lacks(Game.state, DraftPay.part_price(n)).is_empty()


func _list(y: float, end: float) -> void:
	var box := Control.new()
	box.clip_contents = true
	box.position = Vector2(0, y)
	box.size = Vector2(mat.size.x, end - y)
	layer.add_child(box)
	var w := mat.size.x - 2 * SIDE
	var at := 4.0
	var names: Array = _makes() if craft else MatChoice.deck_cards().filter(func(c): return not Mat.is_capstone(c)).map(func(c): return c.name)
	if not craft:  # what this station pays for first
		var pay := func(n): return DraftPay.sale(Game.state, [n]).values().reduce(func(a, b): return a + b, 0)
		names = Util.stable_sort(names, func(a, b): return pay.call(b) - pay.call(a))
	for n: String in names:
		var row := StationScreen.wide_row(n, w if craft else w - 52, true, true)
		row.position = Vector2(SIDE, at)
		box.add_child(row)
		if craft:
			if Game.state.items.has(n):
				var up := ItemCard.up_tag(Draft.next_level(Game.state, n))
				row.add_child(up)
				up.add_theme_font_size_override("font_size", 11)
				up.reset_size()
				up.position = Vector2(28 - up.size.x / 2, 46)
			if not _payable(n):
				row.modulate.a = 0.45
		else:
			row.size.x = w
			var line := ColorRect.new()
			line.color = Color(0, 0, 0, 0.14)
			line.position = Vector2(w - 52, 6)
			line.size = Vector2(1.5, row.size.y - 12)
			row.add_child(line)
			var pays := DraftPay.sale(Game.state, [n])
			if pays.is_empty():
				var none := Tok.label("0", 16, Color("#8a7a5c"), 900)
				none.position = Vector2(w - 31, row.size.y / 2 - 12)
				row.add_child(none)
			for su in pays:
				var d := DraftBoard.element_disc(su, int(pays[su]), 38)
				d.position = Vector2(w - 45, (row.size.y - 38) / 2)
				row.add_child(d)
		if n == mat.choice or n in mat.draft.sale:
			row.add_child(MatChoice.ring(row.size))
		at += row.size.y + 6


func _bench(y: float) -> void:
	var b := BenchPanel.new()
	b.title = ""
	b.position = Vector2(0, y)
	b.size = Vector2(mat.size.x, mat.size.y - y + 20)
	layer.add_child(b)
	var mid := y + 74.0
	var arrow := Tok.icon("⬅️", 34)
	arrow.flip_h = true
	layer.add_child(arrow)
	if craft:
		_trade_craft(mid, arrow)
	else:
		_trade_sell(mid, arrow)


## The cards picked, in the 4 squares, and what they pay.
func _trade_sell(mid: float, arrow: Control) -> void:
	const H := 104.0
	const COL := 76.0
	var top := mid - H / 2
	var used := [0, 0]
	for c in 2:
		layer.add_child(DisplayMatScreen.dashed(Rect2(22 + c * (COL + 6), top, COL, H), 8))
	for n in mat.draft.sale:
		var big := DraftPay.sell_room(n) == 2
		var c := used.find(1) if not big and used.has(1) else used.find(0)
		var half := (H - 4) / 2
		var card := ItemCard.make(n, {"mini": true, "in_grid": false})
		card.size = Vector2(COL, H if big else half)
		card.position = Vector2(22 + c * (COL + 6), top + (half + 4 if used[c] == 1 else 0.0))
		used[c] += 2 if big else 1
		layer.add_child(card)
		var pts := card.get_node_or_null("Badge")
		if pts:
			pts.visible = false
	arrow.position = Vector2(192, mid - 17)
	var of := DraftPay.sale(Game.state, mat.draft.sale)
	var i := 0
	for su in of:
		var d := DraftBoard.element_disc(su, int(of[su]), 58)
		d.position = Vector2(mat.size.x - 22 - (of.size() - i) * 66, mid - 29)
		layer.add_child(d)
		i += 1


## The parts, and the item they make; its name and price over them.
func _trade_craft(mid: float, arrow: Control) -> void:
	var n := mat.choice
	var name_l := Tok.label(n, 21, Color.WHITE, 900)
	name_l.add_theme_constant_override("outline_size", 5)
	name_l.add_theme_color_override("font_outline_color", Color("#3b2312"))
	name_l.position = Vector2(24, mid - 52)
	layer.add_child(name_l)
	var x := 24 + Tok.font(900).get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 10
	var need := DraftPay.part_price(n)
	for su in need:
		for k in int(need[su]):
			var d := Tok.icon("suitdisc:" + su, 28)
			d.position = Vector2(x, mid - 52)
			layer.add_child(d)
			x += 32
	var parts: Array = Mat.direct_items(Mat.card(Game.state, n))
	var px := minf(48, 200.0 / parts.size() - 6)
	for i in parts.size():
		var ic := Tok.icon(Data.t("ITEM_EMOJI")[parts[i]], px)
		ic.position = Vector2(24 + i * (px + 6), mid - 10)
		layer.add_child(ic)
		var t := Tok.tick(Color.WHITE, 18, Tok.OK, Tok.CARD)
		t.position = ic.position + Vector2(px - 14, -5)
		layer.add_child(t)
	arrow.position = Vector2(236, mid - 10 + (px - 34) / 2)
	var made := Tok.icon(Data.t("ITEM_EMOJI")[n], 88)
	made.position = Vector2(mat.size.x - 22 - 88, mid - 46)
	layer.add_child(made)
	if Game.state.items.has(n):
		var up := ItemCard.up_tag(Draft.next_level(Game.state, n))
		layer.add_child(up)
		up.position = Vector2(made.position.x + 13, made.position.y + 76)
