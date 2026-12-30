## A station: the station's art behind
## everything; the walnut header (icon, name, its six elements, the crafted
## items folded into a bar); then the shop as cards with a pin and a Craft
## button under each. The page scrolls under the Quark bar.
## This file, top to bottom:
##   setup and redraw; the picked card and its ring; arriving
##   the header: name, the six elements
##   crafting, and the Crafting Bench drawer
##   the shop: its cards or its list, pins
##   parts other screens use (static): element chips, the gear, corner buttons, suit pills, Convert
class_name StationScreen
extends Control

## A tier 1 shop card: two of them, one above the other with the gap
## between, stand as tall as a tier 2/3 card (the user, 2026-11-24); the
## Inventory's and the mat's tier 1 cards are this size too.

## The layout is ui/screens/station.tscn: the art and its wash, the header
## (icon, title, labels, the crafted bar), the shop's heading. This fills
## them in from the station and packs the shop with the numbers below.
const SCENE := "res://ui/screens/station.tscn"
const TOP := QuarkTopBar.H

## The shop: columns, the gap between cards, a card's height to its width,
## and the pin / Craft row's height under each card.
@export var columns := 4
@export var gap := 8.0
@export var card_ratio := 1.4

var open_card := ""  # the shop card whose row is on the Crafting Bench (stationCardOpen); the side card's in the list view
const NAME_PX := 18  # the names under the shop's cards (the user, 2026-11-27: 1.5x the Market's)
const NAME_H := 42.0  # room for two lines
const HEAD_H := 295.0  # the header: the shop's title, then the crafted-items bar, to its foot
static var list_mode := false  # 📋: the shop as compact rows across the screen (the user, 2026-11-26: no side card; card view on every arrival)
var _down := 0.0  # how far the header's lower part sits under its place in the scene
var _seen := ""  # open_card at the last redraw
var _foot_y := 0.0  # where the shop ends on the page
var _bulbs := {}  # shop cards whose 💡 has shown this visit (station -> {name: true}): no fade-in again on a redraw
@onready var _scroll: ScrollContainer = $Scroll
@onready var _page: Control = $Scroll/Page


# ---- setup and redraw

static func make() -> StationScreen:
	return Tok.make(SCENE)


## The station you're in ("": none).
static func here() -> String:
	return Util.get_or(Game.ctx, "current", "")


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	Game.state_changed.connect(_redraw)
	resized.connect(_redraw)
	_redraw()


var stale := false  # a redraw skipped while covered (App.screen_covered())


func _redraw() -> void:
	if is_queued_for_deletion() or here() == "":
		return  # leaving the station: the app is swapping this screen out
	if App.current and App.current.screen_covered():  # under the Display Mat: redrawn when it closes
		stale = true
		return
	stale = false
	if open_card != "" and Game.state.items.has(open_card):
		open_card = ""  # crafted: off the Crafting Bench
	var keep := _scroll.scroll_vertical
	for holder in [$Scroll/Page/Chips, $Scroll/Page/Fold, $Scroll/Page/Crafted, $Scroll/Page/View, $Scroll/Page/Shop, $Top]:
		for c in holder.get_children():
			c.queue_free()
	var name := here()
	var st := Catalog.station(name)
	var w := size.x
	# The station's art, full width from the top, fixed behind the page; on
	# a screen taller than it, it grows to the bottom (its sides cropped).
	var art: TextureRect = $Art
	art.texture = load("res://assets/" + Data.t("STATION_BG")[name])
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.size = Vector2(w, maxf(size.y, w * art.texture.get_height() / art.texture.get_width()))
	$Wash.size = art.size
	var top := TOP if Game.state.get("matChecked") else 0.0  # no Quark bar yet: the header reaches the top
	_scroll.position = Vector2(0, top)
	_scroll.size = Vector2(w, size.y - top)
	var y := _shop_title(_header(_page, st, w))
	_foot_y = _shop_list(_page, name, w, y) if list_mode else _shop(_page, name, w, y)
	if Game.state.get("matChecked"):
		var qt := QuarkTopBar.make()
		qt.size = Vector2(w, TOP)
		$Top.add_child(qt)
	var qr = Game.ctx.get("qr")  # Quick Rules: no Settings; Convert once its step comes
	corner_buttons($Top, qr == null, qr == null or qr.get("convert", false))
	_picked(keep)


## A shop card tapped ("": none): its row on the Crafting Bench. The cards stay
## as they are (a whole redraw takes 0.1 s on a phone); the list's rows redraw.
func select(name: String) -> void:
	open_card = "" if Game.state.items.has(name) else name
	if list_mode:
		_redraw()
		return
	_picked(_scroll.scroll_vertical)


## What follows the picked card: its gold ring, the bench, room for that under the shop.
func _picked(keep: int) -> void:
	_bench()  # both views: the tapped item on it
	if not list_mode:
		_ring()
	var room: float = 80.0 if open_card == "" else DRAWER + 16  # what's over the hub: the corner buttons, the drawer
	_page.custom_minimum_size = Vector2(size.x, _foot_y + HubBar.H + room)
	if open_card != _seen:  # the tapped card stays in sight, over the drawer
		_seen = open_card
		var foot: float = $Scroll/Page/Shop.get_children().filter(func(c): return c.get_meta("cmp", "") == "st:" + open_card and not c.is_queued_for_deletion()) \
			.reduce(func(m, c): return maxf(m, c.position.y + c.size.y), 0.0)
		var down := int(foot + 8 - (_scroll.size.y - HubBar.H - room))
		if down > keep:
			get_tree().process_frame.connect(func(): _scroll.scroll_vertical = down, CONNECT_ONE_SHOT)  # once the page has grown
	_scroll.set_deferred("scroll_vertical", keep)


var _sel: Panel  # the picked card's ring

## .selected: a 4px gold outline, 2px out, behind the card and its name.
func _ring() -> void:
	if is_instance_valid(_sel):
		_sel.queue_free()
	_sel = null
	var shop: Control = $Scroll/Page/Shop
	var name_l: Control
	for c in shop.get_children():
		if open_card == "" or c.is_queued_for_deletion():
			continue
		if c.get_meta("cmp", "") == "st:name:" + open_card:
			name_l = c
		elif c is ItemCard and c.item == open_card:
			_sel = Panel.new()
			_sel.add_theme_stylebox_override("panel", Tok.box(Color.TRANSPARENT, 15 if c.opts.mini else 17, 4, Tok.WOOD_EDGE))
			_sel.position = c.position - Vector2(6, 6)
			_sel.size = c.size + Vector2(12, 12)
			_sel.mouse_filter = MOUSE_FILTER_IGNORE
			shop.add_child(_sel)
			shop.move_child(_sel, name_l.get_index())
			return


## Arriving from the map (step 26, the user 2026-11-26): the art fades in,
## the header drops into place, the cards come in from the right a row at a
## time, then the 🔍 marks pop on (App bounces the tracked pill with them).
## Visual only (offset_transform, scale): taps work throughout.
const ARRIVE_MARKS := 0.45  # when the 🔍 marks pop on

# ---- arriving

func arrive() -> void:
	if not Juice.on():
		return
	for n in [$Art, $Wash]:
		n.modulate.a = 0.0
		n.create_tween().tween_property(n, "modulate:a", 1.0, 0.35)
	for nm in ["Head", "Icon", "Title", "ElementsLabel", "Chips", "CraftedLabel", "Fold", "Bar", "Crafted", "View", "ShopLine", "ShopLabel", "ShopHint"]:  # the shop title falls with the header (the user, 2026-11-26)
		_arrive_slide(_page.get_node(nm), Vector2(0, -60), 0.0)
	var shop: Array = $Scroll/Page/Shop.get_children()
	var top := INF
	for c in shop:
		top = minf(top, c.position.y)
	for c in shop:
		if not c is Control:
			continue
		var tag := str(c.get_meta("cmp", ""))
		if tag.begins_with("st:slot:") and Game.feeds_tracked(tag.substr(8)):  # a 🔍: pops on last
			Juice.pop(c, ARRIVE_MARKS)
		else:
			_arrive_slide(c, Vector2(size.x * 0.6, 0), 0.1 + (c.position.y - top) * 0.0005 + c.position.x * 0.0002)


func _arrive_slide(c: Control, from: Vector2, delay: float) -> void:
	c.offset_transform_enabled = true
	c.offset_transform_position = from
	c.modulate.a = 0.0
	var tw := c.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "offset_transform_position", Vector2.ZERO, 0.3).set_delay(delay)
	tw.tween_property(c, "modulate:a", 1.0, 0.2).set_delay(delay)


# ---- the header

## The walnut header: icon and name, the element chips, the crafted-items bar.
## Returns where the shop starts (page coordinates).
func _header(page: Control, st: Dictionary, w: float) -> float:
	_name(st, w)
	_elements(st, w)
	# The fold button, the crafted icons in the bar, the list/cards switch.
	var bar: Control = $Scroll/Page/Bar
	var row_y := bar.position.y
	$Scroll/Page/Fold.add_child(_round_btn(Vector2.ZERO, true))
	if Game.state.get("collapseCraftedItems"):
		var x := bar.position.x + 9
		for e in _sorted(shop_entries(st.name)):
			if Catalog.owns(Game.state, e.name) and e.tier != "CAPSTONE":
				var i2 := Tok.icon(e.emoji, 18)
				i2.position = Vector2(x + 3, row_y + 8.3)
				var item: String = e.name
				i2.mouse_filter = MOUSE_FILTER_PASS
				i2.gui_input.connect(_on_tap.bind(func(): if App.current: App.current.show_card(item)))
				$Scroll/Page/Crafted.add_child(i2)
				var t := Tok.tick(Color.WHITE, 14, Tok.OK, Tok.CARD)  # .station-item-icon.owned::after
				t.position = Vector2(x + 24 - 9, row_y + 5 - 5)
				$Scroll/Page/Crafted.add_child(t)
				x += 29
	$Scroll/Page/View.add_child(_round_btn(Vector2.ZERO, false))
	return HEAD_H + _down


func _name(st: Dictionary, w: float) -> void:
	$Scroll/Page/Icon.texture = Data.icon(st.emoji)
	title($Scroll/Page/Title, st.name, w)


## The station's six elements in a row w wide, 4px apart.
static func element_row(st: Dictionary, w: float) -> Array:
	var dice := Catalog.sorted_dice(st)
	var cw := (w - 44 - 4 * (dice.size() - 1)) / dice.size()
	return range(dice.size()).map(func(i):
		var chip := element_chip(dice[i], cw, Tok.wide())
		chip.position.x = 22 + i * (cw + 4)
		return chip)


func _elements(st: Dictionary, w: float) -> void:
	var row := element_row(st, w)
	for i in row.size():
		var chip: Control = row[i]
		chip.position.y = 98.8
		chip.get_child(0).set_meta("cmp", "st:chip%d" % i)
		if not Tok.wide():  # a tablet's is black, inside the white square
			chip.get_node("Name").add_theme_color_override("font_color", Tok.WALNUT_INK)
		var sym: String = Catalog.sorted_dice(st)[i]
		chip.mouse_filter = MOUSE_FILTER_PASS  # a tap opens the Convert tray on it; a drag still scrolls
		chip.gui_input.connect(_on_tap.bind(func(): if App.current: App.current.open_convert(sym)))  # the user: convert into it
		$Scroll/Page/Chips.add_child(chip)
	# Taller squares than the scene's (a wide screen): the rest of the header moves down.
	var down := maxf(0, 98.8 + row[0].size.y + 9 - 176)
	for part in ["CraftedLabel", "Fold", "Bar", "View", "ShopLine", "ShopLabel", "ShopHint"]:
		var n: Control = _page.get_node(part)
		n.offset_top += down - _down
		n.offset_bottom += down - _down
	_down = down


## The header's name, smaller when it would run under the gear (Old Growth Forest).
static func title(l: Label, text: String, w: float) -> void:
	l.text = text
	l.add_theme_font_size_override("font_size", Tok.fit_px(text, l.get_theme_font("font"), 31, w - l.position.x - GEAR_ROOM - 6))


## A white line, "ITEM SHOP", the crafted-items bar, then "TAP ON ITEMS TO
## START CRAFTING" under it on the header's walnut (the user, 2026-11-26;
## all placed in the scene). Returns its foot.
func _shop_title(y: float) -> float:
	$Scroll/Page/Head.offset_bottom = y  # anchored across: size.y would warn
	return y


# ---- crafting and the bench

## Craft through the app (it asks which elements pay a suit cost); alone
## (tests), the simulator's picks.
func _craft(n: String, at: Rect2) -> void:
	if App.current:
		App.current.craft_flow.craft_tap(n, at)
	else:
		Game.craft(n, Game.suggest_suit_picks(n))


## The Crafting Bench as a drawer (the user, 2026-12-03): a shop row on wood
## that goes on down behind the hub; DRAWER of it shows over the hub's bar:
## the row, then the corner buttons (Convert, the suits held) in their place.
const DRAWER := 24 + ShopRow.H + 4 + 72

static func drawer(row: Control, sz: Vector2, title := "Crafting Bench") -> Control:
	if row is ShopRow:
		row.hub_craft = true
	var d := Control.new()
	d.mouse_filter = MOUSE_FILTER_IGNORE
	var b := BenchPanel.new()
	b.title = title
	b.size = Vector2(sz.x, DRAWER + HubBar.H + 20)  # its foot past the screen's
	b.position = Vector2(0, sz.y - HubBar.H - DRAWER)
	b.below = b.size.y - 24 - ShopRow.H - 18
	b.behind = HubBar.H + 20
	b.add_child(row)
	d.add_child(b)
	return d


## The X on a drawer's top right corner (the user, 2026-11-23), all of it on the screen.
static func bench_close(sz: Vector2, fn: Callable) -> TextureRect:
	var close := TextureRect.new()
	close.texture = load("res://assets/ui/btn_close.webp")
	close.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	close.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	close.size = Vector2(38, 38)
	close.position = Vector2(sz.x - 38 - 2, sz.y - HubBar.H - DRAWER - 6)
	Tok.grow_hit(close, 12)  # play testers missed it (the user, 2026-11-28)
	close.set_meta("cmp", "bench:close")
	close.gui_input.connect(func(ev): if Tap.tap(ev): fn.call())
	return close


## The row on the bench (null: none).
func bench_row() -> ShopRow:
	if not is_instance_valid(_drawer):
		return null
	return _drawer.get_child(0).get_children().filter(func(c): return c is ShopRow)[0]


## The drawer sliding out (up) or back in behind the hub, from where it is.
static func slide(d: Control, out: bool) -> void:
	var to := 0.0 if out else DRAWER + 30.0
	if not Juice.on() or QuickRules.running():  # its messages sit on the drawer: there at once
		d.position.y = to
		if not out:
			d.queue_free()
		return
	var tw := d.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT if out else Tween.EASE_IN)
	tw.tween_property(d, "position:y", to, 0.28 if out else 0.18)
	if not out:
		tw.tween_callback(d.queue_free)


var _drawer: Control  # the one out


## The tapped card's shop row (craft and pin from it) and the close button.
func _bench() -> void:
	var old: Control = _drawer if is_instance_valid(_drawer) else null
	_drawer = null
	var e = Catalog.entry(open_card) if open_card != "" else null
	var strips := $Top.get_children().filter(func(c): return c.get_meta("cmp", "") == "suits" and not c.is_queued_for_deletion())
	for c in strips:  # the bench has the whole element bar instead (the user, 2026-12-28)
		c.visible = e == null
	_tell_app.call_deferred()
	if e == null:
		if old:
			old.name = "Going"
			for c in old.find_children("*", "", true, false):
				c.remove_meta("cmp")
			Juice._ignore_mouse(old)
			slide(old, false)
		return
	_drawer = drawer(ShopRow.make(e, size.x - 36, _craft, func(n): App.pin(n)), size)
	if not strips.is_empty():
		_drawer.add_child(stock_bar(convert_at(size)))
	_drawer.add_child(bench_close(size, select.bind("")))
	$Bench.add_child(_drawer)
	if old:
		_drawer.position.y = old.position.y
		old.queue_free()
	else:
		_drawer.position.y = DRAWER + 30.0
	if _drawer.position.y > 0:
		slide(_drawer, true)


## The hub's middle button is the bench's Craft, or its own again; the tracked pill makes room.
func _tell_app() -> void:
	if App.current and App.current.screen == self:
		App.current.sync_hub()
		App.current.sync_floats()


# ---- the shop

## The fundamentals first (FUNDAMENTAL_ITEMS order), then by points.
static func _sorted(entries: Array) -> Array:
	var fund: Array = Data.t("FUNDAMENTAL_ITEMS")
	var rank := func(n): return fund.find(n) if fund.has(n) else 999
	var pts: Dictionary = Data.t("ITEM_POINTS")
	return Util.stable_sort(entries, func(a, b): return rank.call(a.name) - rank.call(b.name) if rank.call(a.name) != rank.call(b.name) else pts.get(a.name, 0) - pts.get(b.name, 0))


## Station shop: open items here, in data order.
static func shop_entries(station: String) -> Array:
	return Data.t("ENTRIES").filter(func(e): return e.station == station and Catalog.item_open(Game.state, e.name))


## Tier 1 (half height) in rows of 4, then the rest, a
## capstone 2 wide (dense: later cards fill the gaps it leaves). Folded
## crafted items leave the grid.
func _shop(page: Control, station: String, w: float, y: float) -> float:
	var s := Game.state
	y += 14
	page = $Scroll/Page/Shop
	var fold: bool = s.get("collapseCraftedItems", false)
	var shown := shop_entries(station).filter(func(e): return not (fold and s.items.has(e.name) and e.tier != "CAPSTONE"))
	var col_w := (w - 12 - (columns - 1) * gap) / columns
	var row_h := col_w * card_ratio
	var groups := [shown.filter(func(e): return e.tier == "MATERIAL"),
		shown.filter(func(e): return e.tier == "COMPONENT") + shown.filter(func(e): return e.tier == "CREATION") + shown.filter(func(e): return e.tier == "CAPSTONE")]
	for gi in 2:
		var items: Array = groups[gi]
		if items.is_empty():
			continue
		var card_h := (row_h - gap) / 2 if gi == 0 else row_h
		var cell_h := card_h + 3 + NAME_H  # the name under the card (the user, 2026-11-27: as in the Market); Pin and Craft are on the Crafting Bench
		var taken := {}  # "row,col" -> true (dense packing)
		var rows := 0
		# Tier 1 over several rows: the short row on top, the full ones on the rest (the user, 2026-11-26)
		var short := items.size() % columns if gi == 0 and items.size() > columns else 0
		for i in items.size():
			var e: Dictionary = items[i]
			var span := 2 if e.tier == "CAPSTONE" else 1
			var at := _first_free(taken, span, columns)
			if short > 0:
				at = Vector2i(0, i) if i < short else Vector2i(1 + (i - short) / columns, (i - short) % columns)
			for k in span:
				taken["%d,%d" % [at.x, at.y + k]] = true
			rows = maxi(rows, at.x + 1)
			var pos := Vector2(6 + at.y * (col_w + gap), y + at.x * (cell_h + gap))
			_cell(page, e, pos, Vector2(col_w * span + gap * (span - 1), card_h), gi == 0)
		y += rows * cell_h + (rows - 1) * gap + 12
	return y


## The list view's shop (the user's trial of a list + side card in place of
## the card grid and its Crafting Bench): the same items in the grid's
## order as compact rows on the left (no craftable mark: the user wants the
## shop explored through the bench, 2026-11-23; a tick,
## dimmed: crafted; gold edge: the one on the side card).
func _shop_list(page: Control, station: String, w: float, y: float) -> float:
	var s := Game.state
	y += 14
	page = $Scroll/Page/Shop
	var fold: bool = s.get("collapseCraftedItems", false)
	var shown := shop_entries(station).filter(func(e): return not (fold and s.items.has(e.name) and e.tier != "CAPSTONE"))
	var order := ["MATERIAL", "COMPONENT", "CREATION", "CAPSTONE"]
	var lw := w - 12  # across the screen
	for tier in order:
		for e in shown.filter(func(x): return x.tier == tier):
			var owned := Catalog.owns(s, e.name)
			var can := not owned and Catalog.can_craft(s, e) and Game.suit_cost_payable(e.name)
			var row := wide_row(e.name, lw)
			row.position = Vector2(6, y)
			row.set_meta("cmp", "st:" + e.name)
			if e.name == open_card:
				row.add_theme_stylebox_override("panel", Tok.box(Tok.ROW_FACE, 10, 3, Tok.WOOD_EDGE, 2, 1, Color(0, 0, 0, 0.25)))
			if owned:
				row.modulate = Color(0.7, 0.7, 0.7)
				var tick := Tok.tick(Color.WHITE, 16, Tok.OK)
				tick.position = Vector2(lw - 20, (WIDE_ROW_H - 16) / 2)
				row.add_child(tick)
			row.gui_input.connect(_on_tap.bind(func():
				open_card = e.name
				_redraw()))
			page.add_child(row)
			y += row.size.y + 6
	return y + 6


## The list view's row (the user, 2026-12-03: icons half as big again): the
## picture, then the points (on the round buttons' blue and gold), name, suit
## and station icons over the parts. Planet's 16 elements run onto a second line.
const WIDE_ROW_H := 66.0
const ROW_ICONS := 1.5  # row_parts' size here

## viewer: the hand's viewer row (the user, 2026-12-18): its suits and stations
## in the top right corner, the points in the bottom right, the name bigger.
static func wide_row(name: String, lw: float, uses := false, viewer := false) -> Panel:
	var row := Panel.new()
	var level := Mat.level(Game.state, name)
	row.add_theme_stylebox_override("panel", Tok.box(Tok.ROW_FACE if Mat.look(Game.state, name) == 0 else ItemCard.LEVELS[Mat.look(Game.state, name)], 10, 1.5, Tok.ROW_LINE, 2, 1, Color(0, 0, 0, 0.25)))
	row.mouse_filter = MOUSE_FILTER_PASS
	var ic := Tok.icon(Data.t("ITEM_EMOJI").get(name, ""), 45)
	ic.position = Vector2(6, (WIDE_ROW_H - 45) / 2)
	ic.set_meta("glow", "component:" + name)  # MatHand._show_glow
	ic.mouse_filter = MOUSE_FILTER_PASS  # its picture: the full card, over any screen (the user, 2026-12-14); the row's own tap otherwise
	ic.gui_input.connect(func(ev): if Tap.tap(ev) and App.current:
		ic.accept_event()
		App.current.show_card(name))
	row.add_child(ic)
	var fb := FxBadge.make(name, 24, true)  # a galactic effect's: tapped, what it does (the user, 2026-12-17)
	if fb:
		fb.position = ic.position + (Vector2(45, 45) - fb.size) / 2
		row.add_child(fb)
	if uses and Game.uses_left(name) >= 0:  # Hard Mode, in lists of what's owned
		var ut := Tok.uses_tag(Game.uses_left(name), 22)
		ut.position = Vector2(6 + (45 - ut.size.x) / 2, WIDE_ROW_H - ut.size.y - 3)
		row.add_child(ut)
	var pts := TextureRect.new()
	pts.texture = preload("res://assets/ui/btn_round.webp")
	pts.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pts.size = Vector2(28, 28)
	pts.position = Vector2(57, 1)
	pts.mouse_filter = MOUSE_FILTER_IGNORE
	var num := Tok.label(str(int(Data.t("ITEM_POINTS").get(name, 0)) * (1 + level)), 13, Tok.GOLD_BRIGHT, 900)
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	num.size = pts.size
	pts.add_child(num)
	row.add_child(pts)
	var x := 57.0
	var nm := Tok.label(name, 13, Tok.CARD_INK, 800)
	nm.position = Vector2(x + 32, 15 - Tok.font(800).get_height(13) / 2)
	row.add_child(nm)
	var marks := Control.new()  # its suits, then its stations (the user, 2026-12-11)
	marks.position = Vector2(x + 32 + Tok.font(800).get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 6, 4.5)
	marks.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(marks)
	var card: Dictionary = Mat.card(Game.state, name)
	var mx := 0.0
	for su in DraftPay.cap_suits(Game.state, name) if Draft.on(Game.state) and Mat.is_capstone(card) else card.pips:
		var g := Tok.icon("suitdisc:" + su, 21)
		g.position.x = mx
		g.set_meta("glow", "suit:" + su)
		marks.add_child(g)
		mx += 22
	mx += 4.0 if mx > 0 else 0.0
	for st in card.stations:
		var b := ItemCard.station_badge(st, 21)
		b.position.x = mx
		b.set_meta("glow", "station:" + st)
		marks.add_child(b)
		mx += 22
	marks.scale = Vector2.ONE * minf(1.0, (lw - 26 - marks.position.x) / maxf(1.0, mx))  # clear of the owned tick
	var room := lw - 26 - x  # clear of the owned tick
	if viewer:
		marks.scale = Vector2.ONE * minf(1.25, (lw - 160) / maxf(1.0, mx))
		marks.position = Vector2(lw - 6 - mx * marks.scale.x, 4)
		pts.position = Vector2(lw - 6 - pts.size.x, WIDE_ROW_H - pts.size.y - 4)
		var px := 16
		while px > 12 and Tok.font(800).get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > marks.position.x - x - 6:
			px -= 1
		nm.add_theme_font_size_override("font_size", px)
		nm.position = Vector2(x, 15 - Tok.font(800).get_height(px) / 2)
		room = pts.position.x - 4 - x
	var parts := MatInventory.row_parts(name, Vector2(x, 28.5), room, 0, ROW_ICONS)
	row.size = Vector2(lw, WIDE_ROW_H)
	if parts.get_child_count() == 0:  # Draft & Craft: made of elements only, its name in the middle
		for n: Control in ([nm] if viewer else [pts, nm, marks]):
			n.position.y += WIDE_ROW_H / 2 - 15
	if parts.get_meta("fit", 1.0) < 0.6:  # Planet
		parts.free()
		parts = MatInventory.row_parts(name, Vector2(x, 30), room, room)
		row.size.y += parts.size.y - 28
	for part: Control in parts.get_children():  # a component's icon: its own card, as the row's picture does (the user, 2026-12-16)
		var cn: String = String(part.get_meta("glow", "")).trim_prefix("component:")
		if cn != "" and part.has_meta("glow"):
			part.mouse_filter = MOUSE_FILTER_PASS
			part.gui_input.connect(func(ev): if Tap.tap(ev) and App.current:
				part.accept_event()
				App.current.show_card(cn))
	row.add_child(parts)
	return row


static func _first_free(taken: Dictionary, span: int, columns := 4) -> Vector2i:
	var r := 0
	while true:
		for c in range(0, columns + 1 - span):
			var ok := true
			for k in span:
				if taken.has("%d,%d" % [r, c + k]):
					ok = false
			if ok:
				return Vector2i(r, c)
		r += 1
	return Vector2i.ZERO


## One shop cell: the card (no craftable mark, the user, 2026-11-23; dimmed with a tick
## if owned). Pin and Craft are on the Crafting Bench a tap opens.
func _cell(page: Control, e: Dictionary, pos: Vector2, card_size: Vector2, t1: bool) -> void:
	var s := Game.state
	var owned: bool = s.items.has(e.name)
	var can := not owned and Catalog.can_craft(s, e) and Game.suit_cost_payable(e.name)
	# You are at its station: no station badges, tier 1 too (its others: on its full card; the user, 2026-11-29).
	var card := ItemCard.make(e.name, {"mini": t1, "wide": e.tier == "CAPSTONE", "tag": "st:" + e.name, "no_stations": true,
		"shop": not t1, "fade_suits": not owned, "no_name": true, "k": Tok.up(1.5),
		"level": Mat.level(s, e.name),
		"icon_px": minf(card_size.y * 0.78, card_size.x * 0.72) if t1 else minf(card_size.y * 0.62, card_size.x * 0.82)})  # the picture fills the room the name left (the user, 2026-11-27)
	var n := Tok.label(e.name, NAME_PX, Color(1, 1, 1, 0.7) if owned else Color.WHITE, 800)  # under the card, as in the Market (MarketTray._cell), 1.5x its size
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.max_lines_visible = 2
	n.add_theme_constant_override("line_spacing", -3)
	n.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	n.add_theme_constant_override("outline_size", 4)
	n.size = Vector2(card_size.x + 4, NAME_H)
	var longest: String = Array(e.name.split(" ")).reduce(func(a, b): return a if a.length() >= b.length() else b)
	n.add_theme_font_size_override("font_size", Tok.fit_px(longest, Tok.font(800), NAME_PX, n.size.x - 4))  # never a word broken in two
	n.position = pos + Vector2(-2, card_size.y + (10 if t1 else 3))  # tier 1: under its station badges
	n.mouse_filter = MOUSE_FILTER_IGNORE
	n.set_meta("cmp", "st:name:" + e.name)
	page.add_child(n)
	card.position = pos
	card.size = card_size
	card.gui_input.connect(_on_tap.bind(func(): select("" if open_card == e.name else e.name)))  # its row on the Crafting Bench
	if owned:
		card.modulate = Color(0.7, 0.7, 0.7)
	if can:  # the walkthrough's "Tap a green card" points here
		card.set_meta("tip", "st:craft:" + e.name)
	if can:
		# A soft 💡 on every card you can craft (the user, 2026-11-24), faded
		# in once a visit, not again each time a tap redraws the shop.
		var st := here()
		if not _bulbs.has(st):
			_bulbs = {st: {}}
		var bulb := HintBadge.new()
		bulb.tappable = false
		bulb.fade_in = not _bulbs[st].has(e.name)
		_bulbs[st][e.name] = true
		bulb.set_meta("cmp", "st:bulb:" + e.name)
		card.add_child(bulb)
	page.add_child(card)
	if owned:  # .st-owned::after: a green tick, bottom right
		var tick := Tok.tick(Color.WHITE, 20, Tok.OK)
		tick.position = pos + card_size - Vector2(15, 15)
		page.add_child(tick)
	else:
		page.add_child(_pin_slot(e.name, page, pos, card_size, t1))


## The card's bottom-right circle, across from the points (the user, 2026-11-23, 2026-12-11): a 🔍
## when the tracked item still needs this one (a tap: the To-Do List,
## this one lit in its breakdown); else the 📌 (a tap pins and tracks it, or
## unpins it), the tracked item's own card included.
func _pin_slot(item: String, page: Control, pos: Vector2, card_size: Vector2, t1: bool) -> Control:
	var d := 34.0  # one size on every tier, big enough to see and tap (the user, 2026-11-27)
	var feeds := Game.feeds_tracked(item)
	var pinned := Progress.is_pinned(item)
	var b := Panel.new()
	b.add_theme_stylebox_override("panel", StyleBoxEmpty.new() if feeds else Tok.box(Tok.GOLD_SOFT, d / 2, 2, Tok.GOLD if pinned else Tok.PIN_LINE))
	b.size = Vector2(d, d)
	b.position = pos + card_size - Vector2(d - 5, d - 5)  # straddling the corner
	b.set_meta("cmp", "st:slot:" + item)
	var ic := Tok.icon("📌", d * 0.6)
	if feeds:  # the tracked pill's own 🔍 button, easier to see (the user, 2026-12-03)
		ic.texture = preload("res://assets/ui/btn_search.webp")
		ic.size = Vector2(d + 4, d + 4)
	ic.position = (b.size - ic.size) / 2
	ic.mouse_filter = MOUSE_FILTER_IGNORE
	if not feeds and not pinned:
		b.modulate.a = 0.6
		ic.material = Tok.grey()
	b.add_child(ic)
	b.gui_input.connect(_on_tap.bind(func():
		if feeds and App.current:
			TodoTray.focus = item
			App.current.open_panel("todo")
		elif not feeds:
			_pin_tap(item, page, pos, card_size)))
	return b


# ---- parts other screens use

## A white element chip with its suit-coloured border, atomic number, the
## suit badge in the corner and the name under it. Its look
## is ui/pieces/element_chip.tscn; the colours and sizes come from the element
## and w. The name stays the last child (callers recaption or hide it).
## big (a tablet's rows): the suit twice the size, the number half as big again, the name in
## black inside the square (the user, 2026-12-04).
## Draft & Craft's (sym is the suit itself): the suit's icon in the middle.
static func element_chip(sym: String, w: float, big := false) -> Control:
	var col: Control = Tok.make("res://ui/pieces/element_chip.tscn")
	col.size = Vector2(w, w + 13.8)
	var suit: String = Data.t("ELEMENT_SUIT").get(sym, "")
	var color := Color(Data.t("ELEMENT_COLOR").get(sym, "#8a94a6"))
	var chip: Panel = col.get_node("Chip")
	var sb: StyleBoxFlat = chip.get_theme_stylebox("panel").duplicate()
	sb.border_color = color
	chip.add_theme_stylebox_override("panel", sb)
	chip.size = Vector2(w, w)
	var sym_l: Label = col.get_node("Sym")
	sym_l.text = sym
	sym_l.add_theme_font_size_override("font_size", int(round(minf(32, 0.55 * w))))
	sym_l.size = Vector2(w, w)
	var num: Label = col.get_node("Num")
	num.text = str(int(Data.t("ATOMIC_NUMBER").get(sym, 0)))
	num.add_theme_color_override("font_color", color)
	var b: Panel = col.get_node("Badge")
	b.visible = suit != ""
	if suit != "":
		b.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		b.position = Vector2(w - 15, 0)  # top/right -4px from inside the 5px border
		b.size = Vector2(15, 15)
		var g: TextureRect = b.get_node("Glyph")
		g.texture = Data.icon("suitdisc:" + suit)  # the suit disc (the user, 2026-11-28)
		g.position = Vector2.ZERO
		g.size = b.size
	var token := is_token(sym)
	sym_l.visible = not token
	num.visible = not token
	if token:
		b.size = Vector2.ONE * w * TOKEN
		b.position = Vector2.ONE * w * (1 - TOKEN) / 2
		b.get_node("Glyph").size = b.size
	var nm: Label = col.get_node("Name")
	nm.text = Data.t("ELEMENT_NAMES").get(sym, sym)
	nm.position = Vector2(-8, w + 3)
	nm.size = Vector2(w + 16, 10)
	if big and not token:
		col.size.y = w
		num.add_theme_font_size_override("font_size", 16)  # 22 was too much (the user)
		num.position = Vector2(9, 4)
		b.position = Vector2(w - 31, 1)
		b.size = Vector2(30, 30)
		b.get_node("Glyph").size = b.size
		sym_l.position.y = 4
		nm.add_theme_color_override("font_color", Color.BLACK)
		nm.add_theme_font_size_override("font_size", Tok.fit_px(nm.text, nm.get_theme_font("font"), 13, w - 12))
		nm.position = Vector2(0, w - 26)
		nm.size = Vector2(w, 18)
	return col


const TOKEN := 0.62  # a suit token's icon, of the square's width


## A suit standing for its own elements (Draft & Craft).
static func is_token(sym: String) -> bool:
	return Data.t("ELEMENT_SUIT_LABEL").has(sym)


## The 30px round header buttons: the fold toggle (chevron) and the
## list/cards switch.
func _round_btn(at: Vector2, fold: bool) -> Control:
	var on: bool = fold and Game.state.get("collapseCraftedItems", false)
	var b := Panel.new()
	b.add_theme_stylebox_override("panel", Tok.box(Tok.HAVE_FILL if on else Color(1, 1, 1, 0.1), 15 if fold else 8, 1.5,
		Color("#2c5c3c") if on else Color(1, 1, 1, 0.25)))
	b.position = at
	b.size = Vector2(30, 30)
	if fold:
		var c := Control.new()
		c.size = b.size
		c.mouse_filter = MOUSE_FILTER_IGNORE
		var col := Tok.OK if on else Color("#e6eef6")
		c.draw.connect(func():
			var pts := PackedVector2Array([Vector2(12, 10), Vector2(17, 15), Vector2(12, 20)]) if on \
				else PackedVector2Array([Vector2(10, 13), Vector2(15, 18), Vector2(20, 13)])
			c.draw_polyline(pts, col, 2, true))
		b.add_child(c)
		b.gui_input.connect(_on_tap.bind(func():
			Game.state.collapseCraftedItems = not Game.state.get("collapseCraftedItems", false)
			Game._changed()))  # saves, then redraws
	else:  # 📋: the list view and back
		var ic := Tok.icon("📋", 15)
		ic.position = Vector2(7.5, 7.5)
		b.add_child(ic)
		if list_mode:
			b.add_theme_stylebox_override("panel", Tok.box(Color(1, 1, 1, 0.1), 8, 2.5, Tok.GOLD))
		b.set_meta("cmp", "st:listview")
		b.gui_input.connect(_on_tap.bind(func():
			list_mode = not list_mode
			_redraw()))
	return b


const GEAR := 40.0
const GEAR_ROOM := GEAR + 4  # what it takes off the screen's right edge


## Settings' gear: always in the same spot, the top right corner of a screen w
## wide, the Quark Meter ending left of it (the user, 2026-12-13).
static func gear_button(w: float) -> TextureRect:
	var gear := TextureRect.new()
	gear.texture = load("res://assets/ui/btn_settings.webp")
	gear.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gear.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gear.size = Vector2(GEAR, GEAR)
	gear.position = Vector2(w - GEAR_ROOM, 5)
	gear.set_meta("cmp", "settings")
	gear.gui_input.connect(func(ev): if Tap.tap(ev) and App.current: App.current.open_settings())
	return gear


## Settings (gear_button(); on the map, under its card) and Convert (bottom
## right, once any element is held), on screen `on`.
static func corner_buttons(on: Control, settings: bool, convert := true, suits := true) -> void:
	var w := on.size.x
	if settings:
		on.add_child(gear_button(w))
	var conv := convert_button(58) if convert else null
	if conv:
		conv.position = convert_at(on.size).position
		if suits:
			on.add_child(suit_pill(conv.position))
		on.add_child(conv)


## Convert's place on a screen this big.
static func convert_at(sz: Vector2) -> Rect2:
	return Rect2(sz.x - App.EDGE - 58, sz.y - HubBar.H - 14 - 58, 58, 58)


## How many elements of each suit are held, {suit: n}; "?" too.
static func suits_held() -> Dictionary:
	var held := {"?": int(Util.get_or(Game.state, "emptyElements", 0))}
	for sym in Util.get_or(Game.state, "elements", {}):
		var su: String = Data.t("ELEMENT_SUIT").get(sym, "")
		held[su] = held.get(su, 0) + int(Catalog.count(Game.state, sym))
	return held


const BAR_W := 222.0
const BAR_H := 40.0

## What's held where something is bought or crafted (the user, 2026-12-28), the same in every mode: each suit
## and "?" with its count on its foot, on a bar that runs in under Convert (conv: its rect). A tap: Convert
## (on_tap: instead); a suit's own, with on_tap unset: which of its elements are held.
static func stock_bar(conv: Rect2, on_tap := Callable()) -> Panel:
	const D := 31.0
	var w := BAR_W * Tok.up(1.35)
	var bar := Panel.new()
	bar.add_theme_stylebox_override("panel", Tok.box(Color("#122e3c"), 12, 2, Tok.GOLD, 4, 2, Color(0, 0, 0, 0.4)))
	bar.position = Vector2(conv.position.x - w, conv.get_center().y - BAR_H / 2)
	bar.size = Vector2(w + conv.size.x / 2, BAR_H)
	bar.set_meta("cmp", "suits")
	var suits: Array = Data.t("ELEMENT_SUIT_LABEL").keys() + ["?"]
	var held := suits_held()
	var cell := (w - 8) / suits.size()
	for i in suits.size():
		var su: String = suits[i]
		var ring := unknown_ring(D) if su == "?" else suit_ring(su, D)
		ring.position = Vector2(4 + (i + 0.5) * cell - D / 2 - 3, 3)
		ring.set_meta("cmp", "suits:ring:" + su)
		var l := count_bubble(held.get(su, 0), ring.position + Vector2(D - 13, D - 18), 1.15)
		l.set_meta("cmp", "suits:" + su)
		for c: Control in [ring, l]:  # the count over its icon, lit too
			c.modulate.a = 1.0 if held.get(su, 0) > 0 else 0.4
			bar.add_child(c)
		if on_tap.is_valid():
			Juice._ignore_mouse(ring)
		elif su == "?":
			ring.gui_input.connect(func(ev): if Tap.tap(ev) and App.current: App.current.show_tip("unknown"))
		else:
			SuitSpend.on_tap(ring, su, true)
	bar.gui_input.connect(func(ev): if Tap.tap(ev):
		if on_tap.is_valid():
			on_tap.call()
		elif App.current:
			App.current.open_panel("convert"))
	return bar


## The suit strip (the user, 2026-11-26): left of Convert, each suit's icon
## in a thin gold ring sitting on a narrow pill, how many of its elements
## are held in a bubble on the ring's top right (what suit costs are paid
## from). A tap opens Convert too. Hidden over the Convert tray.
## on_tap: what any tap on it does instead: Draft & Craft's, under the mat (the user,
## 2026-12-13), on its own: conv_at the middle of its right end, "?" always in it, no pill
## behind (the user, 2026-12-14). held: whose elements (Merge Duel's players); the run's.
static func suit_pill(conv_at: Vector2, on_tap := Callable(), held := suits_held()) -> Control:
	var k := Tok.up(1.5)
	var D := SUIT_D * k  # a ring (four fit right of the screen's middle, clear of the tracked pill)
	var GAP := 4.0 * k
	var suits: Array = Data.t("ELEMENT_SUIT_LABEL").keys()
	var own := on_tap.is_valid()
	if own:  # "?" pays for any suit there
		suits = suits + ["?"]
		D *= 0.9  # five in the room of four, clear of the hub's middle button
		GAP = 3.0 * k
	var strip := Control.new()
	var row_w := suits.size() * D + (suits.size() - 1) * GAP
	strip.size = Vector2(4 + row_w + 4 + (0 if own else 29), 58)  # the pill's right end hides under the button's middle
	strip.position = Vector2(conv_at.x - strip.size.x, conv_at.y - 29) if own else Vector2(conv_at.x + 29 - strip.size.x, conv_at.y)
	strip.set_meta("cmp", "suits")
	if not own:
		var pill: Control = Tok.make("res://ui/pieces/tracked_pill.tscn")
		pill.get_node("Row").visible = false
		pill.size = Vector2(strip.size.x, 18)
		pill.position = Vector2(0, (58 - 18) / 2)
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		strip.add_child(pill)
	for i in suits.size():
		var su: String = suits[i]
		var ring := unknown_ring(D) if su == "?" else suit_ring(su, D)
		ring.position = Vector2(4 + i * (D + GAP), (58 - D) / 2)
		ring.set_meta("cmp", "suits:ring:" + su)
		if own:
			ring.mouse_filter = Control.MOUSE_FILTER_IGNORE  # the strip's tap
		elif su == "?":
			ring.gui_input.connect(func(ev): if Tap.tap(ev) and App.current: App.current.show_tip("unknown"))
		else:
			SuitSpend.on_tap(ring, su, true)  # its balloon with how many of each you hold (the user, 2026-11-26); the pill: Convert
		strip.add_child(ring)
	for i in suits.size():  # over every ring: a lit one is bigger, and hid its neighbour's count
		var n := count_bubble(held.get(suits[i], 0), Vector2(4 + i * (D + GAP) + D - 11 * k, (58 - D) / 2 - 9 * k), k)
		n.set_meta("cmp", "suits:" + suits[i])
		strip.add_child(n)
	strip.gui_input.connect(func(ev): if Tap.tap(ev):
		if own:
			on_tap.call()
		elif App.current:
			App.current.open_panel("convert"))
	return strip


const SUIT_D := 28.0


## A suit's disc in a thin gold ring (the user, 2026-11-28), px wide.
static func suit_ring(su: String, px: float) -> Panel:
	var ring := Panel.new()
	ring.add_theme_stylebox_override("panel", Tok.box(Color.TRANSPARENT, px / 2 + 1, 1.5, Tok.GOLD))
	ring.size = Vector2(px, px)
	var ic := Tok.icon("suitdisc:" + su, px)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.add_child(ic)
	return ring


## The "?" in the same ring.
static func unknown_ring(px: float) -> Panel:
	var ring := Panel.new()
	ring.add_theme_stylebox_override("panel", Tok.box(Color.WHITE, px / 2 + 1, 1.5, Tok.GOLD))
	ring.size = Vector2(px, px)
	var sq := LockInReward.unknown_square(px * 0.68)
	sq.position = Vector2.ONE * px * 0.16
	ring.add_child(sq)
	Juice._ignore_mouse(sq)
	return ring


## A count in a small round bubble (the suit strip's, the "?" counter's):
## white on navy with a gold rim, wider for longer numbers.
static func count_bubble(n: int, at: Vector2, k := 1.0) -> Label:
	var px := roundi(11 * k)
	var l := Tok.label(str(n), px, Color.WHITE, 900)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_stylebox_override("normal", Tok.box(Color("#0b1c25"), 9 * k, 1.5, Tok.GOLD))
	var tw := Tok.font(900).get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	l.size = Vector2(maxf(19 * k, tw + 10 * k), 19 * k)
	l.position = at
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Convert: on screen once any element is held (state.convertRevealed), with how many 3:1 conversions are
## possible; null before that. The caller places it.
static func convert_button(px: float) -> TextureRect:
	var held: Array = Util.get_or(Game.state, "elements", {}).values()
	if not (Game.state.get("convertRevealed") or held.any(func(v): return v > 0)):
		return null
	var conv := TextureRect.new()
	conv.texture = load("res://assets/ui/btn_quark.webp")
	conv.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	conv.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	conv.size = Vector2(px, px)
	conv.set_meta("cmp", "convert")
	conv.gui_input.connect(func(ev): if Tap.tap(ev) and App.current:
		if App.current.panel == "convert":
			App.current.close_panel()
		else:
			App.current.open_panel("convert"))
	var n := 0
	for v in held:
		n += int(v) / int(Data.t("CONVERT_RATE"))
	if n > 0:
		conv.add_child(HubBar._badge(str(n), Vector2(px + 7 - 24, -7)))
	return conv


# ---- finding and tapping

## The first control here (in tree order) whose "tip" or "cmp" tag starts
## with prefix: a tip's target (a craftable Craft button, a needed badge,
## the Convert button).
func find_tagged(prefix: String, tip_only := false) -> Control:
	var stack: Array = [self]
	while not stack.is_empty():
		var n: Node = stack.pop_front()
		if n is Control and not n.is_queued_for_deletion() and n.is_visible_in_tree():
			var tag: String = n.get_meta("tip", "") if tip_only else n.get_meta("tip", n.get_meta("cmp", ""))
			if tag.begins_with(prefix):
				return n
		stack.append_array(n.get_children())
	return null


## A card's 📌: pins it (saves, then redraws); once it's tracked, its icon
## flies from the card to the pill.
func _pin_tap(item: String, page: Control, pos: Vector2, card_size: Vector2) -> void:
	App.pin(item, Rect2(page.global_position + pos, Vector2(card_size.x, minf(card_size.x, 60))))


## A tap (not a scroll) runs fn.
func _on_tap(ev: InputEvent, fn: Callable) -> void:
	if Tap.tap(ev):
		fn.call()
