## What the display's parts can be merged into (Merge Mode, Duel Mode): a wooden row for each item, with its parts and
## what it would change in the score; a tap merges. Opened by the 🧩 on the display's open spots (spot()).
## The window is ui/windows/mat/merge_list.tscn; the rows are built here.
class_name MergeList
extends ParchDialog

const SCENE := "res://ui/windows/mat/merge_list.tscn"
const ROW_H := 50.0
const MOST := 0.6  # of the screen's height: more rows scroll
const SPOT := 44.0  # the 🧩, at most

var rows: Array  # DraftMerge.choices(); Duel Mode's: with goal, the item it leads to
var most := 0  # rows shown at first, the rest behind More (0: all)
var must := false  # one has to be picked: no ✕
var on_pick: Callable  # on_pick(row)


static func ask(on: Control, choices: Array, pick: Callable, opts := {}) -> MergeList:
	var d: MergeList = Tok.make(SCENE)
	d.rows = choices
	d.on_pick = pick
	d.most = opts.get("most", 0)
	d.must = opts.get("must", false)
	if opts.has("title"):
		d.get_node("Window").title = opts.title
	d.size = on.size
	on.add_child(d)
	return d


## The 🧩 in the middle of an open spot.
static func spot(r: Rect2, tap: Callable) -> Control:
	var b := MatChips._icon_circle("🧩", Tok.PARCHMENT, Tok.GOLD, 2)
	var d := minf(SPOT, minf(r.size.x, r.size.y) - 8)
	b.scale = Vector2.ONE * d / b.size.x
	b.position = r.get_center() - Vector2.ONE * d / 2
	Juice._ignore_mouse(b)
	b.mouse_filter = MOUSE_FILTER_STOP
	b.set_meta("cmp", "merge:spot")
	b.gui_input.connect(func(ev): if Tap.tap(ev): tap.call())
	return b


func _ready() -> void:
	_list(rows if most == 0 or rows.size() <= most + 1 else rows.slice(0, most))
	if must:
		$Window/Close.free()
		dim_closes = false
	super()
	_fit()


func _list(some: Array) -> void:
	var list: VBoxContainer = $Window/Content/Scroll/Rows
	for r in some:
		list.add_child(_row(r))
	if some.size() < rows.size():
		var b: GlossButton = Tok.make("res://ui/pieces/gloss_button.tscn")
		b.custom_minimum_size = Vector2(0, 38)
		b.text = "%d More" % (rows.size() - some.size())
		b.mouse_filter = MOUSE_FILTER_PASS
		b.set_meta("cmp", "merge:more")
		b.gui_input.connect(func(ev): if Tap.tap(ev):
			for c in list.get_children():
				list.remove_child(c)
				c.queue_free()
			_list(rows)
			_fit())
		list.add_child(b)


func _fit() -> void:
	$Window/Content/Scroll.custom_minimum_size.y = minf($Window/Content/Scroll/Rows.get_combined_minimum_size().y, size.y * MOST)


func _row(r: Dictionary) -> Control:
	var b: GlossButton = Tok.make("res://ui/pieces/gloss_button.tscn")
	b.custom_minimum_size = Vector2(0, ROW_H)
	b.set_meta("cmp", "merge:" + r.name)
	b.mouse_filter = MOUSE_FILTER_PASS  # a drag scrolls the list
	var row: HBoxContainer = b.get_node("Row")
	row.offset_left = 10
	row.offset_right = -10
	var pic := _pic(r.name, 34)
	if r.has("goal"):  # leads to the capstone or the pinned item
		var mark := goal_mark(r.goal, 20)
		mark.position = Vector2(19, 18)
		pic.add_child(mark)
	row.add_child(pic)
	row.move_child(row.get_child(-1), 0)
	b.text = Catalog.shown(r.name)
	var word: Label = row.get_node("Text")
	word.size_flags_horizontal = SIZE_EXPAND_FILL
	word.clip_text = true
	for p in r.items:
		row.add_child(_pic(p, 22))
	if not r.has("gain"):  # a capstone
		if not must:
			var star := Tok.star(Tok.STAR_GOLD, 22)
			star.size_flags_vertical = SIZE_SHRINK_CENTER
			row.add_child(star)
		Juice._ignore_mouse(row)
		b.gui_input.connect(func(ev): if Tap.tap(ev):
			close()
			on_pick.call(r))
		return b
	var gain := Tok.label("%+d" % r.gain, 13, Color.WHITE, 900)
	gain.add_theme_stylebox_override("normal", Tok.box(Tok.OK if r.gain > 0 else Tok.BAD if r.gain < 0 else Tok.MUTE, 8, 1.5, Color.WHITE))
	gain.custom_minimum_size.x = gain.get_minimum_size().x + 8
	gain.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gain.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(gain)
	Juice._ignore_mouse(row)
	if r.fits:
		b.gui_input.connect(func(ev): if Tap.tap(ev):
			close()
			on_pick.call(r))
	else:  # no room for it on the display
		b.modulate.a = 0.45
	return b


## The small round picture of the goal something leads to.
static func goal_mark(goal: String, px: float) -> Control:
	var m := MatChips._icon_circle(Data.t("ITEM_EMOJI")[goal], Tok.PARCHMENT, Tok.GOLD, 2)
	m.scale = Vector2.ONE * px / m.size.x
	Juice._ignore_mouse(m)
	return m


func _pic(item: String, px: float) -> Control:
	var ic := Tok.icon(Data.t("ITEM_EMOJI")[item], px)
	ic.size_flags_vertical = SIZE_SHRINK_CENTER
	return ic
