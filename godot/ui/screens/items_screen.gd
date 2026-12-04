## The Items screen (renderCodex(), Item Reference; the hub's Items button):
## every item that's open (capstone unlocks stay hidden until their capstone
## is made), one row each (RefRow), pinned ones in their own table on top.
## Search filters by name, tier, station or recipe; sort by name or points.
## The search bar sticks under the Quark bar as the list scrolls. A row opens
## its breakdown (RefTree, dark). Item Info on a card jumps here (jump_to).
## Hard Mode: My Recipes first (_book()). The layout is
## ui/screens/items_screen.tscn.
class_name ItemsScreen
extends Control

const SCENE := "res://ui/screens/items_screen.tscn"

static var sort_mode := 0  # 0 A-Z, 1 points low-high, 2 points high-low (refSortMode, kept for the session)
static var query := ""  # the search (refFilterQuery)

@export var table_gap := 14.0  # under the search bar, and between the tables
@export var pinned_gap := 20.0

var _rows: Array[RefRow] = []
var _kept := {}  # item -> [its row, what it was filled with]: unchanged rows are kept
var _jump := ""
static var folded := false  # My Recipes folded away
var _made: Control  # My Recipes (Hard Mode)
@onready var _scroll: ScrollContainer = $Scroll
@onready var _page: Control = $Scroll/Page


static func make() -> ItemsScreen:
	return Tok.make(SCENE)


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	$Scroll/Page/Title/Icon.texture = Data.icon("📖")
	$Scroll/Page/Title/Icon.visible = $Scroll/Page/Title/Icon.texture != null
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
	resized.connect(_redraw)
	_redraw()


## Opens name's breakdown (and only it), scrolled to its row (goToRefItem()).
func jump_to(name: String) -> void:
	TodoTray.expanded.clear()
	TodoTray.expanded["refroot/" + name] = true
	_jump = name
	_redraw()


func _redraw() -> void:
	if is_queued_for_deletion():
		return
	var keep := _scroll.scroll_vertical
	var s := Game.state
	var top := QuarkTopBar.H if s.get("matChecked") else 0.0
	for c in $Top.get_children():
		c.queue_free()
	if top > 0:
		var qt := QuarkTopBar.make()
		qt.size = Vector2(size.x, top)
		$Top.add_child(qt)
	StationScreen.corner_buttons($Top, true, false)  # the gear; no Convert here
	_scroll.position = Vector2(0, top)
	_scroll.size = Vector2(size.x, size.y - top - HubBar.H)
	# Every open item once, sorted; the pinned ones in their own table.
	var seen := {}
	var items := []
	for e in Data.t("ENTRIES"):
		if not seen.has(e.name) and Catalog.item_open(s, e.name):
			seen[e.name] = true
			items.append(e)
	var by_name := func(a, b): return -1 if a.name.naturalnocasecmp_to(b.name) < 0 else (1 if a.name.naturalnocasecmp_to(b.name) > 0 else 0)
	match sort_mode:
		1: items = Util.stable_sort(items, func(a, b): return int(a.points - b.points) if a.points != b.points else by_name.call(a, b))
		2: items = Util.stable_sort(items, func(a, b): return int(b.points - a.points) if a.points != b.points else by_name.call(a, b))
		_: items = Util.stable_sort(items, by_name)
	# A row is made again only when what it shows changed (rebuilding all
	# ~99 took ~360 ms per change: review 11). An open row always is: its
	# breakdown shows what else is owned.
	_rows.clear()
	var w: float = size.x - 24 - 2
	var tree := RefTree.new(RefTree.DARK, func(path):
		if TodoTray.expanded.has(path):
			TodoTray.expanded.erase(path)
		else:
			TodoTray.expanded[path] = true
		_redraw())
	var kept := {}
	var at := {$Scroll/Page/PinTable: 0, $Scroll/Page/Table: 0}
	for e in items:
		var path: String = "refroot/" + e.name
		var open := TodoTray.expanded.has(path)
		var pinned := Progress.is_pinned(e.name)
		var sig := [Catalog.owns(s, e.name), pinned, w]
		var old: Array = _kept.get(e.name, [])
		var row: RefRow
		if not open and not old.is_empty() and old[1] == sig:
			row = old[0]
			_kept.erase(e.name)
		else:
			row = RefRow.make()
			row.fill(e, w, open, tree)
			row.set_meta("search", RefRow.search_text(e))
			row.gui_input.connect(func(ev): if Tap.tap(ev): tree.on_toggle.call(path))
		kept[e.name] = [row, sig if not open else []]
		var table: Control = $Scroll/Page/PinTable if pinned else $Scroll/Page/Table
		if row.get_parent() != table:
			if row.get_parent():
				row.reparent(table, false)
			else:
				table.add_child(row)
		table.move_child(row, at[table])
		at[table] += 1
		_rows.append(row)
	for left in _kept.values():  # rows no longer shown, or made again
		left[0].queue_free()
	_kept = kept
	_book()
	_layout()
	var i := 0
	for t in [$Scroll/Page/PinTable, $Scroll/Page/Table]:  # tagged (meta cmp) in page order
		for r in t.get_children().filter(func(c): return c is RefRow):
			r.tag("ref:row%d" % i)
			i += 1
	if _jump != "":  # the row's top just under the search bar
		for r in _rows:
			if r.item == _jump:
				var table: Control = r.get_parent()
				keep = int(maxf(0, table.position.y + r.position.y - $Bar.size.y - 12))
		_jump = ""
	_scroll.set_deferred("scroll_vertical", keep)
	_stick.call_deferred()


## Hard Mode's My Recipes (the user, 2026-12-03): what was made this run, the
## broken ones first, each on its own small Crafting Bench with Craft as in the
## shops. A tap on the heading folds them away. Kept while nothing they show changed.
func _book() -> void:
	var names := Game.recipes()
	var g := Game.state
	var sig := str([names, folded, size.x, g.items, g.elements, g.get("itemUses"), Progress.prefs.pinnedItems, Game.ctx.get("tracked")])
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
	var head := Control.new()
	head.size = Vector2(w, 30)
	head.mouse_filter = MOUSE_FILTER_PASS
	head.set_meta("cmp", "recipes:head")
	var arrow := RefTree.arrow(not folded, Tok.GOLD)
	arrow.position = Vector2(2, 10)
	head.add_child(arrow)
	var l := Tok.label("My Recipes", 16, Tok.GOLD, 900)
	l.position = Vector2(20, 3)
	head.add_child(l)
	head.gui_input.connect(func(ev): if Tap.tap(ev):
		folded = not folded
		_redraw())
	_made.add_child(head)
	var y := 36.0
	for n in [] if folded else names:
		var wood := Control.new()
		wood.position = Vector2(0, y)
		wood.size = Vector2(w, 106)
		wood.mouse_filter = MOUSE_FILTER_PASS
		wood.set_meta("cmp", "recipe:" + n)
		wood.draw.connect(func(): Frame9.draw_frame(wood, Rect2(Vector2.ZERO, wood.size), preload("res://assets/ui/hub_frame.webp")))
		var row := ShopRow.make(Catalog.entry(n), w - 28,
			func(m, at: Rect2): if App.current: App.current.craft_tap(m, at), func(m): App.pin(m))
		row.position = Vector2(14, 9)
		row.mouse_filter = MOUSE_FILTER_PASS
		wood.add_child(row)
		var pin: Control = row.get_node("Pin")  # on the picture's top-left corner
		pin.scale = Vector2(0.75, 0.75)
		pin.position = Vector2(-8, -4)
		_made.add_child(wood)
		y += 112
	_made.size = Vector2(w, y + 10)


## Stacks the rows the search keeps, in their tables, and sizes the page.
func _layout() -> void:
	var q := query.strip_edges().to_lower()
	var title_h := 40.5
	var y: float = 4.0 + title_h + 6 + $Bar.size.y + table_gap
	if is_instance_valid(_made):
		_made.visible = q == ""
		_made.position = Vector2(12, y)
		y += _made.size.y if q == "" else 0.0
	var pin_head: Control = $Scroll/Page/PinHead
	for t: Control in [$Scroll/Page/PinTable, $Scroll/Page/Table]:
		var ty := 1.0
		for r: RefRow in t.get_children().filter(func(c): return c is RefRow and not c.is_queued_for_deletion()):
			r.visible = q == "" or String(r.get_meta("search")).contains(q)
			if r.visible:
				r.position = Vector2(1, ty)
				ty += r.size.y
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
