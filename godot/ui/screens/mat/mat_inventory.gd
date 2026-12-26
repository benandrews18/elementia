## The Inventory under the Display Mat: the list of your items, its rows and
## its filter.
class_name MatInventory
extends Node

@onready var mat: DisplayMatScreen = get_parent()
var later: Staged  # the list's cards past the first screenful, a few a frame


## Builds one of the list's cards: now if it's on the first screen, else in its turn
## (Draft & Craft: all in their turn, as the list comes with a window or the choices flying in over it).
func _stage_in(list: Control, y: float, build: Callable) -> void:
	if y < mat.size.y * 0.6 and not Draft.on(Game.state):  # what the mat leaves the list, at most
		build.call()
		return
	if not is_instance_valid(later) or later.get_parent() != list:
		later = Staged.new()
		list.add_child(later)
	later.add(func():
		build.call()
		if mat.inv_cards.has(mat.selected):
			mat.ring_selected())


## The whole list built now (a card in it is needed).
func flush() -> void:
	if is_instance_valid(later):
		later.flush()


## The 📋 view: the station list view's one-line rows, across the screen
## (picture, name, suit icons, parts; the user, 2026-11-27); a tap puts the
## item on the Crafting Bench above, as in the card view.
const ROW_FIT := 0.99  # row_parts' shared size: every row fits at it but Car, Fruit Cake (0.82) and Planet, which shrink


## The Inventory's filter, in the bottom-right corner: its tray over it toggles stations
## and suits (lit: shown; none lit: everything). The button glows gold while
## a filter is on.
func _filter_button() -> void:
	if not DisplayMatScreen.filter_open:
		return
	var catch := Control.new()  # a tap outside closes it
	catch.size = mat.size
	catch.gui_input.connect(func(ev): if Tap.tap(ev):
		DisplayMatScreen.filter_open = false
		mat._redraw())
	mat.body.add_child(catch)
	var stations: Array = Data.t("STATION_TRACKER_ORDER")
	var suits: Array = Data.t("ELEMENT_SUIT_LABEL").keys()
	const CELL := 40.0
	var tw := 14 + 4 * (CELL + 4) - 4 + 14  # 4 a row: the stations in two, the suits under them
	var tray := Panel.new()
	tray.add_theme_stylebox_override("panel", Tok.box(Color("#14263a"), 12, 2, Tok.GOLD, 6, 3))
	tray.size = Vector2(tw, 38 + 3 * (CELL + 6) + 8)
	tray.position = Vector2(mat.size.x - 10 - tray.size.x, mat._scroll.position.y + 8 + 38 + 6 - mat._scroll.scroll_vertical)  # hung under its button by the search bar
	tray.set_meta("cmp", "inv:filtertray")
	mat.body.add_child(tray)
	var title := Tok.label("Filter", 14, Color.WHITE, 900)
	title.position = Vector2(14, 8)
	tray.add_child(title)
	var clear := Tok.label("Clear", 13, Tok.GOLD, 800)
	clear.position = Vector2(tw - 56, 9)
	clear.size = Vector2(44, 18)
	clear.mouse_filter = Control.MOUSE_FILTER_STOP
	clear.set_meta("cmp", "inv:filterclear")
	clear.gui_input.connect(func(ev): if Tap.tap(ev):
		DisplayMatScreen.filt_st.clear()
		DisplayMatScreen.filt_su.clear()
		mat._redraw())
	tray.add_child(clear)
	var cells: Array = stations.map(func(st): return [DisplayMatScreen.filt_st, st, Catalog.station(st).emoji]) + suits.map(func(su): return [DisplayMatScreen.filt_su, su, "suitdisc:" + su])
	for i in cells.size():
		var c: Array = cells[i]
		var set: Dictionary = c[0]
		var key: String = c[1]
		var row := i / 4 if i < stations.size() else 2
		var col := i % 4 if i < stations.size() else i - stations.size()
		var cell := Panel.new()
		cell.add_theme_stylebox_override("panel", Tok.box(Color("#2a4766") if set.has(key) else Color("#1b2f45"), 9, 2, Tok.GOLD if set.has(key) else Color("#35506e")))
		cell.size = Vector2(CELL, CELL)
		cell.position = Vector2(14 + col * (CELL + 4), 38 + row * (CELL + 6))
		var ic := Tok.icon(c[2], 26)
		ic.position = Vector2(7, 7)
		cell.add_child(ic)
		if not set.has(key) and not set.is_empty():
			cell.modulate = Color(0.75, 0.75, 0.75)
		cell.set_meta("cmp", "filter:" + key)
		cell.gui_input.connect(func(ev): if Tap.tap(ev):
			if set.has(key):
				set.erase(key)
			else:
				set[key] = true
			mat._redraw())
		tray.add_child(cell)


## The scrolling item list (.dbody padding 16px 18px):
## search bar, then owned cards by tier, highest first; tapping one puts it
## on the mat or takes it off.
func _inventory(width: float) -> Control:
	if is_instance_valid(later):  # the last list's, still to be freed
		later.clear()
	var list := Control.new()
	list.mouse_filter = Control.MOUSE_FILTER_PASS  # wheel and touch drags reach the ScrollContainer
	var pad := 18.0
	var w := width - 2 * pad
	var y := 8.0
	var search := Label.new()
	search.text = "Search items or parts..."
	search.add_theme_font_override("font", Tok.font(400))
	search.add_theme_font_size_override("font_size", 13)
	search.add_theme_color_override("font_color", Tok.MUTE)
	var ssb := Tok.box(Tok.SUNKEN, 8, 1.5, Tok.LINE)
	ssb.content_margin_left = 10
	search.add_theme_stylebox_override("normal", ssb)
	search.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	search.position = Vector2(pad, y)
	var count := deck_count(Mat.deck_size(Game.state))
	search.size = Vector2(w - 2 * (38 + 8) - count.size.x - 8, 38)
	count.position = Vector2(pad + search.size.x + 8, y)
	list.add_child(count)
	search.set_meta("cmp", "inv:search")
	list.add_child(search)
	var ic := Tok.icon("📋", 20)  # the list view and back (Collections moved above, the user 2026-11-28)
	ic.position = Vector2(9, 9)
	var listed := _search_button("inv:listview", ic, DisplayMatScreen.list_mode, func(): DisplayMatScreen.list_mode = not DisplayMatScreen.list_mode)
	listed.position = Vector2(pad + w - 38, y)
	list.add_child(listed)
	var fi := TextureRect.new()  # the filter, beside 📋 (the user, 2026-12-10; was in the bottom-right corner); gold while a filter is on
	fi.texture = load("res://assets/ui/btn_filter.webp")
	fi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fi.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	fi.size = Vector2(34, 34)
	fi.position = Vector2(2, 2)
	fi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var on := not (DisplayMatScreen.filt_st.is_empty() and DisplayMatScreen.filt_su.is_empty())
	var filter := _search_button("inv:filter", fi, on, func(): DisplayMatScreen.filter_open = not DisplayMatScreen.filter_open)
	filter.position = Vector2(pad + w - 2 * 38 - 8, y)
	list.add_child(filter)
	y += 38 + 10
	var inv: Array = Game.state.items.map(func(n): return Mat.card(Game.state, n)).filter(func(c): return c != null)
	var all_n := inv.size()
	var shows := func(c) -> bool: return (DisplayMatScreen.filt_st.is_empty() or c.stations.any(func(st): return DisplayMatScreen.filt_st.has(st))) and (DisplayMatScreen.filt_su.is_empty() or c.pips.any(func(su): return DisplayMatScreen.filt_su.has(su)))
	inv = inv.filter(shows)
	if inv.is_empty() and all_n > 0:  # the filter hides everything
		var none := Tok.label("Nothing matches those filters.", 14, Tok.MUTE, 700)
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		none.position = Vector2(pad, y + 20)
		none.size = Vector2(w, 20)
		none.set_meta("cmp", "inv:nomatch")
		list.add_child(none)
		list.custom_minimum_size = Vector2(width, y + 200)
		return list
	inv = Util.stable_sort(inv, func(a, b): return int(Mat.is_capstone(b)) - int(Mat.is_capstone(a)) if Mat.is_capstone(a) != Mat.is_capstone(b) else b.points - a.points if b.points != a.points else a.name.nocasecmp_to(b.name))
	if mat.list_on():
		return _inv_list(list, inv, pad, w, y, width)
	var col_w := (w - 3 * 8) / 4
	var row_h := col_w * mat.card_ratio
	for band in Data.t("MAT_TIER_BANDS"):
		var items := inv.filter(func(c): return c.tier == band.tier)
		if items.is_empty():
			continue
		_tier_heading(list, band, pad, w, y)
		y += 6 + 18 + 6 + 10
		var t1: bool = band.tier == "MATERIAL"
		var h := (row_h - 2) / 2 if t1 else row_h
		var x := 0
		for c in items:
			var span := 2 if c.tier == "CAPSTONE" else 1
			if x + span > 4:
				x = 0
				y += h + 8
			var r := Rect2(pad + x * (col_w + 8), y, col_w * span + 8 * (span - 1), h)
			_stage_in(list, y, func():
				var opts := {"mini": t1, "wide": span == 2, "on": mat.spent(c.name), "tag": "inv:" + c.name}
				if Game.uses_left(c.name) >= 0:  # Hard Mode: uses left on the picture (the Inventory, never the mat)
					opts.uses = Game.uses_left(c.name)
				var card := ItemCard.make(c.name, opts)
				card.position = r.position
				card.size = r.size
				card.set_meta("cmp", "inv:" + c.name)
				mat.inv_cards[c.name] = card
				card.gui_input.connect(mat.on_card_input.bind(c.name))
				list.add_child(card)
				mat.mark_where(card, c.name))
			x += span
		y += h + 14
	mat.inv_ring = DisplayMatScreen.selected_ring(Vector2.ZERO, Vector2.ZERO)
	mat.inv_ring.visible = false
	list.add_child(mat.inv_ring)
	list.move_child(mat.inv_ring, 0)
	list.custom_minimum_size = Vector2(width, y + 150)  # room to scroll clear of the hub
	return list


## The deck's icon and how many cards it has (Mat.deck_size), as tall as the search bar.
static func deck_count(n: int) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := TextureRect.new()
	ic.texture = preload("res://assets/icons/v2/card_deck.png")
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.position.y = 6
	ic.size = Vector2(26, 26)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(ic)
	var l := Tok.label(str(n), 16, Color.WHITE, 900)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position.x = 30
	l.size = Vector2(l.get_minimum_size().x, 38)
	l.set_meta("cmp", "deck:count")
	c.add_child(l)
	c.size = Vector2(30 + l.size.x, 38)
	return c


## A button beside the search bar, gold-edged while it's on.
func _search_button(cmp: String, pic: Control, on: bool, flip: Callable) -> Panel:
	var b := Panel.new()
	b.add_theme_stylebox_override("panel", Tok.box(Color("#241c3a"), 8, 2.5 if on else 1.5, Tok.GOLD if on else Color("#4a3a75")))
	b.add_child(pic)
	b.size = Vector2(38, 38)
	b.set_meta("cmp", cmp)
	b.gui_input.connect(func(ev): if Tap.tap(ev):
		flip.call()
		mat._redraw())
	return b


## A tier's heading: a label between two lines (6px padding; 10px below).
func _tier_heading(list: Control, band: Dictionary, pad: float, w: float, y: float) -> void:
	var head := Tok.label(band.label, 13, Tok.INK2, 800)
	var hw := Tok.font(800).get_string_size(band.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	head.position = Vector2(pad + (w - hw) / 2, y + 6)
	head.set_meta("cmp", "inv:head:" + band.key)
	list.add_child(head)
	for k in 2:
		var ln := ColorRect.new()
		ln.color = Tok.LINE2
		ln.size = Vector2((w - hw) / 2 - 8, 2)
		ln.position = Vector2(pad + k * ((w + hw) / 2 + 8), y + 6 + 9)
		list.add_child(ln)


## kept: {look(): its row} already in the list: they stay, each moved to its place.
func _inv_list(list: Control, inv: Array, pad: float, w: float, y: float, width: float, kept := {}) -> Control:
	if is_instance_valid(later):
		later.clear()
	var at := [y]  # the next row's top
	var step := StationScreen.WIDE_ROW_H + 6
	for i in inv.size():
		var c: Dictionary = inv[i]
		_stage_in(list, y + i * step, func():
			var row: Control = kept.get(look(c.name))
			if row == null:
				row = StationScreen.wide_row(c.name, w, true, true)  # laid out as the hand's viewer (the user, 2026-12-20)
				row.set_meta("cmp", "inv:" + c.name)
				row.gui_input.connect(mat.on_card_input.bind(c.name))
				row.set_meta("look", look(c.name))
				list.add_child(row)
			row.position = Vector2(pad, at[0])
			mat.inv_cards[c.name] = row
			at[0] += row.size.y + 6
			list.custom_minimum_size.y = at[0] + (inv.size() - i - 1) * step + 150  # Planet's row is taller
			if mat.draft._draft_cards():
				mat.draft._lit_row(c.name)
			elif mat.spent(c.name):
				row.modulate = Color(0.6, 0.6, 0.6)
			mat.mark_where.call_deferred(row, c.name))
	mat.inv_ring = DisplayMatScreen.selected_ring(Vector2.ZERO, Vector2.ZERO)
	mat.inv_ring.visible = false
	list.add_child(mat.inv_ring)
	list.move_child(mat.inv_ring, 0)
	list.custom_minimum_size = Vector2(width, at[0] + (inv.size() - mat.inv_cards.size()) * step + 150)
	return list


## All that a row shows of the item: the same, and it needn't be built again.
static func look(name: String) -> String:
	return str([name, Mat.look(Game.state, name), DraftCaps.in_goal(Game.state, name), Mat.level(Game.state, name), Mat.card(Game.state, name).pips, Mat.card(Game.state, name).stations, Game.uses_left(name)])


## A row's components in one line (elements first, then items by points; no
## "+"), at ROW_FIT, shrunk to fit room when wider. Planet's 16 elements
## shrink too.
## wrap > 0: full size, onto a new line (22 + 4 down) past that width
## instead of shrinking (the list view's rows: only Planet wraps).
## u: every part this many times the size.
static func row_parts(name: String, at: Vector2, room: float, wrap := 0.0, u := 1.0) -> Control:
	var e = Catalog.entry(name)
	var holder := Control.new()
	holder.position = at
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if e == null:
		return holder
	var x := 0.0
	for r in RefTree.components(e):
		var part: Control
		if r.kind == "element":
			var l := Tok.label(r.name, 11 * u, Tok.CARD_INK, 800)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.add_theme_stylebox_override("normal", Tok.box(Color.WHITE, 6, 1.5, Color.BLACK))
			l.clip_text = true
			l.size = Vector2(Tok.font(800).get_string_size(r.name, HORIZONTAL_ALIGNMENT_LEFT, -1, int(round(11 * u))).x + 10 * u, 22 * u)
			part = l
		else:
			part = Tok.icon(Data.t("ITEM_EMOJI").get(r.name, ""), 22 * u)
			part.size = Vector2(22, 22) * u
			part.set_meta("glow", "component:" + r.name)
		var line := 0
		if wrap > 0 and x > 0 and x + part.size.x > wrap:
			x = 0.0
			line = holder.get_meta("lines", 1)
			holder.set_meta("lines", line + 1)
		part.position = Vector2(x, 26.0 * holder.get_meta("lines", 1) - 26.0)
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(part)
		x += part.size.x + 4 * u
	if wrap > 0:
		holder.size = Vector2(wrap, 26.0 * holder.get_meta("lines", 1) - 4)
		return holder
	var natural := maxf(1, x - 4 * u)
	var k := minf(ROW_FIT, room / natural)
	holder.scale = Vector2(k, k)
	holder.set_meta("fit", k)
	holder.size = Vector2(natural, 22 * u)
	return holder
