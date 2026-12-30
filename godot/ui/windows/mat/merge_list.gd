## What the display's parts can be merged into (Merge Mode, Duel Mode): a wooden row for each item, with its parts and
## what it would change in the score; a tap merges. Opened by the 🧩 on the display's open spots (spot()).
## The window is ui/windows/mat/merge_list.tscn; the rows are built here.
class_name MergeList
extends ParchDialog

const SCENE := "res://ui/windows/mat/merge_list.tscn"
const ROW_H := 50.0
const MOST := 0.6  # of the screen's height: more rows scroll
const SPOT := 44.0  # the 🧩, at most

var rows: Array  # DraftMerge.choices()
var on_pick: Callable  # on_pick(row)


static func ask(on: Control, choices: Array, pick: Callable) -> MergeList:
	var d: MergeList = Tok.make(SCENE)
	d.rows = choices
	d.on_pick = pick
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
	for r in rows:
		$Window/Content/Scroll/Rows.add_child(_row(r))
	super()
	$Window/Content/Scroll.custom_minimum_size.y = minf($Window/Content/Scroll/Rows.get_combined_minimum_size().y, size.y * MOST)


func _row(r: Dictionary) -> Control:
	var b: GlossButton = Tok.make("res://ui/pieces/gloss_button.tscn")
	b.custom_minimum_size = Vector2(0, ROW_H)
	b.set_meta("cmp", "merge:" + r.name)
	b.mouse_filter = MOUSE_FILTER_PASS  # a drag scrolls the list
	var row: HBoxContainer = b.get_node("Row")
	row.offset_left = 10
	row.offset_right = -10
	row.add_child(_pic(r.name, 34))
	row.move_child(row.get_child(-1), 0)
	b.text = Catalog.shown(r.name)
	var word: Label = row.get_node("Text")
	word.size_flags_horizontal = SIZE_EXPAND_FILL
	word.clip_text = true
	for p in r.items:
		row.add_child(_pic(p, 22))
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


func _pic(item: String, px: float) -> Control:
	var ic := Tok.icon(Data.t("ITEM_EMOJI")[item], px)
	ic.size_flags_vertical = SIZE_SHRINK_CENTER
	return ic
