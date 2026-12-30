## The Items screen (the hub's Items button):
## every item that's open (capstone unlocks stay hidden until their capstone
## is made), one row each (RefRow), pinned ones in their own table on top.
## Search filters by name, tier, station or recipe; sort by name or points.
## The search bar sticks under the Quark bar as the list scrolls. A row opens
## its breakdown (RefTree, dark). Opening it builds the rows on screen, the
## rest a few a frame (Staged); closed, the App hides it and keeps its rows.
## Hard Mode: My Recipes first (_book()). The layout is
## ui/screens/items_screen.tscn.
class_name ItemsScreen
extends Control

const SCENE := "res://ui/screens/items_screen.tscn"

static var sort_mode := 0  # 0 A-Z, 1 points low-high, 2 points high-low (refSortMode, kept for the session)
static var query := ""  # the search (refFilterQuery)

@export var table_gap := 14.0  # under the search bar, and between the tables
@export var pinned_gap := 20.0

var _rows: Array[RefRow] = []  # those built so far
var _order: Array = []  # every item shown: [its entry, pinned]
var _later := Staged.new()
var _kept := {}  # item -> [its row, what it was filled with]: unchanged rows are kept
static var folded := false  # My Recipes folded away
static var crafted := false  # its Crafted Items unfolded
var _made: Control  # My Recipes (Hard Mode)
@onready var _scroll: ScrollContainer = $Scroll
@onready var _page: Control = $Scroll/Page


static func make() -> ItemsScreen:
	return Tok.make(SCENE)


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_later)
	$Scroll/Page/Title/Icon.texture = Data.icon("📖")
	$Scroll/Page/Title/Icon.visible = $Scroll/Page/Title/Icon.texture != null
	_style_bar()
	$Bar/Search.text = query
	$Bar/Search.text_changed.connect(func(t):
		query = t
		_layout())
	$Bar/Sort.selected = sort_mode
	$Bar/Sort.item_selected.connect(func(i):
		sort_mode = i
		_redraw())
	_scroll.get_v_scroll_bar().value_changed.connect(func(_v): _stick())
	Game.state_changed.connect(_redraw)
	if RefTree.duel:
		RefTree.duel.changed.connect(_redraw)
	resized.connect(_redraw)
	_redraw()


## Shown again (App.open_panel), from its top.
func reopen() -> void:
	show()
	_scroll.scroll_vertical = 0
	_redraw()


func _redraw() -> void:
	if is_queued_for_deletion() or not visible:  # hidden: drawn again as it opens
		return
	var keep := _scroll.scroll_vertical
	var s := RefTree.run()
	var top := QuarkTopBar.H if s.get("matChecked") else 0.0
	for c in $Top.get_children():
		c.queue_free()
	if top > 0:
		var qt := QuarkTopBar.make()
		qt.size = Vector2(size.x, top)
		$Top.add_child(qt)
	if RefTree.duel:  # what crafting can spend, beside the title
		var stock := StationScreen.suit_pill(Vector2(size.x - 6, 28), func(): pass, s.elements.merged({"?": s.emptyElements}))
		stock.set_meta("cmp", "duel:stock")
		Juice._ignore_mouse(stock)
		$Top.add_child(stock)
	else:
		StationScreen.corner_buttons($Top, true, false)  # the gear; no Convert here
	_scroll.position = Vector2(0, top)
	_scroll.size = Vector2(size.x, size.y - top - HubBar.H)
	# Every open item once, sorted; the pinned ones in their own table.
	var seen := {}
	var items := []
	for e in Data.t("ENTRIES"):
		if not seen.has(e.name) and Catalog.item_open(s, e.name) and (RefTree.duel == null or RefTree.duel.lists(e.name)):
			seen[e.name] = true
			items.append(e)
	var by_name := func(a, b): return -1 if a.name.naturalnocasecmp_to(b.name) < 0 else (1 if a.name.naturalnocasecmp_to(b.name) > 0 else 0)
	match sort_mode:
		1: items = Util.stable_sort(items, func(a, b): return int(a.points - b.points) if a.points != b.points else by_name.call(a, b))
		2: items = Util.stable_sort(items, func(a, b): return int(b.points - a.points) if a.points != b.points else by_name.call(a, b))
		_: items = Util.stable_sort(items, by_name)
	# A row is made again only when what it shows changed (rebuilding all
	# ~99 took ~360 ms per change: review 11). An open row always is: its
	# breakdown shows what else is owned. A row not built yet waits its turn
	# unless it's on the first screen; _layout() leaves its room.
	_rows.clear()
	_order.clear()
	_later.clear()
	_book()
	var w: float = size.x - 24 - 2
	var tree := RefTree.new(RefTree.DARK, func(path):
		if TodoTray.expanded.has(path):
			TodoTray.expanded.erase(path)
		else:
			TodoTray.expanded[path] = true
		_redraw())
	if _kept.values().any(func(k): return not k[1].is_empty() and k[1][2] != w):  # another width: all of them
		for k in _kept.values():
			k[0].queue_free()
		_kept.clear()
	var kept := {}
	var pins := RefTree.pins()
	var q := query.strip_edges().to_lower()
	var room := size.y  # for the first screenful
	for e in Util.stable_sort(items, func(a, b): return int(pins.has(b.name)) - int(pins.has(a.name))):  # the pinned table's first
		_order.append([e, pins.has(e.name)])
		var path: String = "refroot/" + e.name
		var open := TodoTray.expanded.has(path)
		var pinned: bool = pins.has(e.name)
		var sig := [Catalog.owns(s, e.name), pinned, w, Draft.on(s)]
		var old: Array = _kept.get(e.name, [])
		var i := _order.size() - 1
		var build := func() -> void:
			var row := RefRow.make()
			row.fill(e, w, open, tree)
			row.gui_input.connect(func(ev): if Tap.tap(ev): tree.on_toggle.call(path))
			row.tag("ref:row%d" % i)
			kept[e.name] = [row, sig if not open else []]
			(($Scroll/Page/PinTable if pinned else $Scroll/Page/Table) as Control).add_child(row)
			_rows.append(row)
		if not open and not old.is_empty() and old[1] == sig:  # its table goes with sig's pinned
			_kept.erase(e.name)
			old[0].tag("ref:row%d" % i)
			kept[e.name] = old
			_rows.append(old[0])
		elif not old.is_empty() or room > 0 and _matches(e, q):
			build.call()
		else:
			_later.add(func():
				build.call()
				_layout())
		if _matches(e, q):
			room -= RefRow.H
	for left in _kept.values():  # rows no longer shown, or made again
		left[0].queue_free()
	_kept = kept
	_layout()
	_scroll.set_deferred("scroll_vertical", keep)
	_stick.call_deferred()


## Hard Mode's My Recipes (the user, 2026-12-03): what was made this run and
## broke, each on its own small Crafting Bench with Craft as in the shops; under
## them Crafted Items, those still owned, as the Inventory's list view has them.
## A tap on a heading folds its part. Kept while nothing they show changed.
func _book() -> void:
	if RefTree.duel:
		_duel_book(RefTree.duel)
		return
	var names := Game.recipes()
	var g := Game.state
	var sig := str([names, folded, crafted, size.x, g.items, g.elements, g.get("itemUses"), Progress.prefs.pinnedItems, Game.ctx.get("tracked")])
	if is_instance_valid(_made):
		if _made.get_meta("sig") == sig:
			return
		_made.queue_free()
	_made = null
	if names.is_empty():
		return
	_made = Control.new()
	_made.set_meta("sig", sig)
	_made.mouse_filter = MOUSE_FILTER_PASS
	_page.add_child(_made)
	var w := size.x - 24
	_heading("My Recipes", "recipes:head", 0, not folded, func(): folded = not folded)
	var y := 36.0
	for n in [] if folded else names.filter(func(n): return not Catalog.owns(g, n)):
		var wood := bench_wood(w)
		wood.position = Vector2(0, y)
		wood.set_meta("cmp", "recipe:" + n)
		var row := ShopRow.make(Catalog.entry(n), w - 28,
			func(m, at: Rect2): if App.current: App.current.craft_flow.craft_tap(m, at), func(m): App.pin(m))
		row.position = Vector2(14, 9)
		row.mouse_filter = MOUSE_FILTER_PASS
		wood.add_child(row)
		var pin: Control = row.get_node("Pin")  # on the picture's top-left corner
		pin.scale = Vector2(0.75, 0.75)
		pin.position = Vector2(-8, -4)
		_made.add_child(wood)
		y += 112
	var owned := names.filter(func(n): return Catalog.owns(g, n))
	if not folded and not owned.is_empty():
		_heading("Crafted Items (%d)" % owned.size(), "recipes:crafted", y, crafted, func(): crafted = not crafted)
		y += 36
		for n in owned if crafted else []:
			var row := StationScreen.wide_row(n, w, true)
			row.position = Vector2(0, y)
			row.set_meta("cmp", "crafted:" + n)
			row.gui_input.connect(func(ev): if Tap.tap(ev) and App.current: App.current.show_card(n))
			_made.add_child(row)
			y += row.size.y + 6
	_made.size = Vector2(w, y + 10)


## Duel Mode's, in the same places: the player's inventory, folded to its heading, then the items of earlier ages they
## missed, each on its own bench with its price in elements. Built a few a frame: there can be 60.
func _duel_book(duel: DuelScreen) -> void:
	var had := duel.inventory()
	var missed := duel.missed()
	var sig := str([had, missed, folded, crafted, size.x, RefTree.run().elements, RefTree.run().emptyElements, duel.can_craft_now(), RefTree.pins()])
	if is_instance_valid(_made):
		if _made.get_meta("sig") == sig:
			return
		_made.queue_free()
	_made = Control.new()
	_made.set_meta("sig", "")
	_made.mouse_filter = MOUSE_FILTER_PASS
	_page.add_child(_made)
	var made := _made
	var w := size.x - 24
	var y := 0.0
	_heading("Inventory (%d)" % had.size(), "duel:inventory", y, crafted, func(): crafted = not crafted)
	y += 36
	for n in had if crafted else []:
		var row := StationScreen.wide_row(n, w, false, true, RefTree.run())
		row.position.y = y
		row.set_meta("cmp", "had:" + n)
		made.add_child(row)
		y += row.size.y + 6
	if not missed.is_empty():
		_heading("Craft Missed Items (%d)" % missed.size(), "duel:missed", y, not folded, func(): folded = not folded)
		y += 36
		for n in missed if not folded else []:
			var build := func(at: float):
				var bench := duel.bench(n, w)
				bench.position.y = at
				made.add_child(bench)
			if y < size.y:
				build.call(y)
			else:
				_later.add(build.bind(y))
			y += 112
	_later.add(func(): made.set_meta("sig", sig))  # whole: kept from now on
	made.size = Vector2(w, y + 10)


## A bench's wood for a row (Hard Mode's recipes, Duel Mode's missed items).
static func bench_wood(w: float) -> Control:
	var wood := Control.new()
	wood.size = Vector2(w, 106)
	wood.mouse_filter = MOUSE_FILTER_PASS
	wood.draw.connect(func(): Frame9.draw_frame(wood, Rect2(Vector2.ZERO, wood.size), preload("res://assets/ui/hub_frame.webp")))
	return wood


func _heading(text: String, tag: String, y: float, open: bool, flip: Callable) -> void:
	var head := Control.new()
	head.position.y = y
	head.size = Vector2(size.x - 24, 30)
	head.mouse_filter = MOUSE_FILTER_PASS
	head.set_meta("cmp", tag)
	var arrow := RefTree.arrow(open, Tok.GOLD)
	arrow.position = Vector2(2, 10)
	head.add_child(arrow)
	var l := Tok.label(text, 16, Tok.GOLD, 900)
	l.position = Vector2(20, 3)
	head.add_child(l)
	head.gui_input.connect(func(ev): if Tap.tap(ev):
		flip.call()
		_redraw())
	_made.add_child(head)


## Every row built now (the tests look at them all).
func flush() -> void:
	_later.flush()


static var _search := {}  # item -> what the search matches


static func _matches(e: Dictionary, q: String) -> bool:
	if q == "":
		return true
	if not _search.has(e.name):
		_search[e.name] = RefRow.search_text(e)
	return _search[e.name].contains(q)


## Stacks the rows the search keeps, in their tables, and sizes the page.
func _layout() -> void:
	var q := query.strip_edges().to_lower()
	var title_h := 40.5
	var y: float = 4.0 + title_h + 6 + $Bar.size.y + table_gap
	if is_instance_valid(_made):
		_made.visible = q == ""
		_made.position = Vector2(12, y)
		y += _made.size.y if q == "" else 0.0
	var built := {}
	for r in _rows:
		built[r.item] = r
	var pin_head: Control = $Scroll/Page/PinHead
	for t: Control in [$Scroll/Page/PinTable, $Scroll/Page/Table]:
		var ty := 1.0
		for o in _order:
			if o[1] != (t == $Scroll/Page/PinTable):
				continue
			var r: RefRow = built.get(o[0].name)
			var on := _matches(o[0], q)
			if r:
				r.visible = on
				r.position = Vector2(1, ty)
			if on:
				ty += r.size.y if r else RefRow.H
		t.visible = ty > 1.0
		if t == $Scroll/Page/PinTable:
			pin_head.visible = t.visible
			if t.visible:
				pin_head.position.y = y + 4
				y += 4 + 15 + 8
		t.position = Vector2(12, y)
		t.size = Vector2(size.x - 24, ty + 1)
		if t.visible:
			y += t.size.y + (pinned_gap if t == $Scroll/Page/PinTable else 0.0)
	_page.custom_minimum_size = Vector2(size.x, y + 20)
	$Bar.size.x = size.x - 24


## The search bar: under the title, then stuck under the Quark bar (sticky).
func _stick() -> void:
	$Bar.position = Vector2(12, _scroll.position.y + maxf(0, 50.5 - _scroll.scroll_vertical))


## The search field and the sort list as the Inventory's search (the user, 2026-12-19; were Godot's dark boxes).
func _style_bar() -> void:
	var field := Tok.box(Tok.SUNKEN, 8, 1.5, Tok.LINE)
	field.content_margin_left = 10
	field.content_margin_right = 8
	var search: LineEdit = $Bar/Search
	for k in ["normal", "focus"]:
		search.add_theme_stylebox_override(k, field)
	search.add_theme_color_override("font_color", Tok.INK)
	search.add_theme_color_override("font_placeholder_color", Tok.MUTE)
	search.add_theme_color_override("caret_color", Tok.INK)
	var sort: OptionButton = $Bar/Sort
	for k in ["normal", "hover", "pressed", "focus"]:
		sort.add_theme_stylebox_override(k, field)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		sort.add_theme_color_override(k, Tok.INK)
	var pop := sort.get_popup()
	var menu := Tok.box(Tok.SUNKEN, 8, 1.5, Tok.LINE)
	menu.set_content_margin_all(6)
	pop.add_theme_stylebox_override("panel", menu)
	pop.add_theme_stylebox_override("hover", Tok.box(Tok.LINE, 6))
	pop.add_theme_color_override("font_color", Tok.INK)
	pop.add_theme_color_override("font_hover_color", Tok.INK)
	pop.add_theme_font_override("font", Tok.font(700))
