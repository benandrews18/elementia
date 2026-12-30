## Duel Mode's to-do list for a goal (the capstone, the pinned item): a wooden row for each of its parts, ticked once it's
## in the inventory; one still missing opens to its own parts with a tap. One of an earlier age has its price and Craft on
## it (Duel.craft()). The robot's: only to look at.
## The window is ui/windows/mat/duel_goal.tscn; the rows are built here.
class_name DuelGoal
extends ParchDialog

const SCENE := "res://ui/windows/mat/duel_goal.tscn"
const ROW_H := 46.0
const STEP := 16.0  # a part's part is this much further in
const MOST := 0.6  # of the screen's height: more rows scroll

var game: Dictionary
var who := Duel.YOU
var goal := ""
var on_craft: Callable  # on_craft(item)
var _open := {}  # the rows opened


static func show_on(on: Control, g: Dictionary, side: int, item: String, craft := Callable()) -> DuelGoal:
	var d: DuelGoal = Tok.make(SCENE)
	d.game = g
	d.who = side
	d.goal = item
	d.on_craft = craft
	d.size = on.size
	on.add_child(d)
	return d


func _ready() -> void:
	$Window.title = goal
	$Window/Content/Change.visible = who == Duel.YOU and goal == game.sides[who].pin
	_list()
	super()


func _list() -> void:
	var list: VBoxContainer = $Window/Content/Scroll/Rows
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	_rows(list, goal, 0, [goal])
	$Window/Content/Scroll.custom_minimum_size.y = minf(list.get_combined_minimum_size().y, size.y * MOST)


## above: what it's a part of, so nothing opens inside itself.
func _rows(list: Control, item: String, deep: int, above: Array) -> void:
	for p in Duel.parts(item):
		list.add_child(_row(p, deep))
		if _open.has(p) and not above.has(p):
			_rows(list, p, deep + 1, above + [p])


func _row(item: String, deep: int) -> Control:
	var side: Dictionary = game.sides[who]
	var has: bool = side.had.has(item)
	var box := MarginContainer.new()
	box.add_theme_constant_override("margin_left", int(minf(deep, 4) * STEP))
	box.mouse_filter = MOUSE_FILTER_PASS
	var b: GlossButton = Tok.make("res://ui/pieces/gloss_button.tscn")
	b.custom_minimum_size = Vector2(0, ROW_H)
	b.mouse_filter = MOUSE_FILTER_PASS  # a drag scrolls the list
	b.set_meta("cmp", "goal:" + item)
	b.text = Catalog.shown(item)
	box.add_child(b)
	var row: HBoxContainer = b.get_node("Row")
	row.offset_left = 10
	row.offset_right = -8
	row.add_child(_pic(item, 32))
	row.move_child(row.get_child(-1), 0)
	var word: Label = row.get_node("Text")
	word.size_flags_horizontal = SIZE_EXPAND_FILL
	word.clip_text = true
	var parts := Duel.parts(item)
	if has:
		row.add_child(Tok.tick(Color.WHITE, 22, Tok.OK))
		row.get_child(-1).size_flags_vertical = SIZE_SHRINK_CENTER
	else:
		for p in parts:
			var pic := _pic(p, 22)
			pic.modulate.a = 1.0 if side.had.has(p) else 0.45
			row.add_child(pic)
	Juice._ignore_mouse(row)
	if not has and who == Duel.YOU and int(game.turn) == Duel.YOU and not game.over and Duel.craftable(game, item):
		row.add_child(_craft(item))
	if not has and not parts.is_empty():
		b.gui_input.connect(func(ev): if Tap.tap(ev):
			if not _open.erase(item):
				_open[item] = true
			_list())
	return box


## Its price and Craft; greyed when it can't be paid, or the display is full.
func _craft(item: String) -> Control:
	var b: Control = Tok.make("res://ui/pieces/pill_button.tscn")
	var cost := Duel.price(item)
	b.custom_minimum_size = Vector2(56 + cost.size() * 19, 34)
	b.size_flags_vertical = SIZE_SHRINK_CENTER
	b.set_meta("cmp", "goal:craft:" + item)
	var text: Label = b.get_node("Text")
	text.text = "Craft"
	text.add_theme_font_size_override("font_size", 13)
	text.offset_left = cost.size() * 19 + 6
	for i in cost.size():
		var ring := DuelScreen.element("?" if cost[i] == DraftPay.ANY else cost[i], 17)
		ring.position = Vector2(9 + i * 19, 8.5)
		b.add_child(ring)
	if not Duel.can_craft(game, item):
		b.modulate = Color(0.6, 0.6, 0.6, 0.8)
		b.mouse_filter = MOUSE_FILTER_IGNORE
		return b
	b.mouse_filter = MOUSE_FILTER_STOP
	b.gui_input.connect(func(ev): if Tap.tap(ev):
		close()
		on_craft.call(item))
	return b


static func _pic(item: String, px: float) -> Control:
	var ic := Tok.icon(Data.t("ITEM_EMOJI")[item], px)
	ic.size_flags_vertical = SIZE_SHRINK_CENTER
	return ic
