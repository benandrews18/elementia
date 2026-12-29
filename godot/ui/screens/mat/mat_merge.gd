## Merge Mode on the Display Mat (DraftMerge): along the page's foot, the picture of each item its cards can be merged
## into, with what that would change in the score, the best first; a tap merges, the parts fly into the item. The last
## merged card has an undo on it until the next play.
class_name MatMerge
extends Node

const D := 46.0  # an item's picture
const STEP := Vector2(54, 62)  # from one to the next, and to the row over them
const CAP := 34.0  # kept clear each side of the middle: the capstone button
const UNDO := 34.0
const FLY := 0.25  # the parts flying together

@onready var mat: DisplayMatScreen = get_parent()
var _seen := []  # those shown last time: only a new one pops


## Over the page's cards, on each redraw of a challenge's mat.
func show_options() -> void:
	var s := Game.state
	var now := []
	if DraftMerge.on(s) and mat.view == "mat" and mat.rival.is_empty():
		var all: Array = DraftMerge.options(s).map(func(r): return r.merged({"gain": _gain(r)}))
		all.sort_custom(func(a, b): return a.gain > b.gain)
		for i in all.size():
			now.append(all[i].name)
			_option(all[i], _place(i))
		if DraftMerge.can_undo(s):
			_undo_button(mat.mat_nodes[s.draft.merges[-1].item])
	_seen = now


func _gain(r: Dictionary) -> int:
	var t := DraftMerge.after(Game.state, r.name, r.items)
	return roundi(Mat.score(Mat.on_mat(t), t, Game.ctx).total - mat._sc.total)


## The i-th picture's corner: left of the capstone button, then right of it, then a row up.
func _place(i: int) -> Vector2:
	var side := maxi(1, int((mat.page.size.x / 2 - CAP - 4) / STEP.x))
	var k := i % (2 * side)
	var x := 6 + k * STEP.x if k < side else mat.page.size.x - 6 - D - (2 * side - 1 - k) * STEP.x
	return Vector2(x, mat.page.size.y - D - 12 - i / (2 * side) * STEP.y)


func _option(r: Dictionary, at: Vector2) -> void:
	var b := Control.new()
	b.size = Vector2.ONE * D
	b.position = at
	b.set_meta("cmp", "merge:" + r.name)
	var circle := MatChips._icon_circle(Data.t("ITEM_EMOJI")[r.name], Tok.PARCHMENT, Tok.GOLD, 2)
	circle.scale = Vector2.ONE * D / circle.size.x
	b.add_child(circle)
	var d: int = r.gain
	var pill := Tok.label("%+d" % d, 12, Color.WHITE, 900)
	pill.add_theme_stylebox_override("normal", Tok.box(Tok.OK if d > 0 else Tok.BAD if d < 0 else Tok.MUTE, 8, 1.5, Color.WHITE))
	pill.size = pill.get_minimum_size() + Vector2(8, 0)
	pill.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pill.position = Vector2((D - pill.size.x) / 2, D - 8)
	b.add_child(pill)
	Juice._ignore_mouse(b)
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.gui_input.connect(func(ev): if Tap.tap(ev): _merge(r))
	if not r.fits:
		b.modulate = Color(0.7, 0.7, 0.7, 0.8)
	mat.page.add_child(b)
	if not _seen.has(r.name) and Juice.on():
		Juice.pop(b, 0.35)  # once the play's cards are down


func _undo_button(card: Control) -> void:
	var b := MatChips._icon_circle("↩️", Tok.PARCHMENT, Tok.GOLD, 2)
	b.scale = Vector2.ONE * UNDO / b.size.x
	b.position = card.position + Vector2(card.size.x - UNDO - 3, minf(62, card.size.y - UNDO - 3))  # clear of its icons
	Juice._ignore_mouse(b)
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.set_meta("cmp", "merge:undo")
	b.gui_input.connect(func(ev): if Tap.tap(ev): _undo())
	mat.page.add_child(b)


func _undo() -> void:
	if not mat.playing and Game.draft_do(DraftMerge.undo):
		Sfx.play("unpick")


func _merge(r: Dictionary) -> void:
	if mat.playing:
		return
	if not r.fits:
		mat.show_toast("There's no room for %s on the mat." % r.name)
		return
	if is_instance_valid(mat.play_show):  # the last play still landing
		mat.play_show.finish()
	var from: Array = r.items.map(func(n): return mat.mat_nodes[n].get_global_rect())
	var was := mat._qm.score()
	if not Game.draft_do(DraftMerge.merge, [r.name]):
		return
	Sfx.play("craft")
	Juice.buzz()
	mat._qm.count_from(was, FLY if Juice.on() else 0.0, Juice.cfg.play_count)
	if not Juice.on() or App.current == null:
		return
	var to: Control = mat.mat_nodes[r.name]
	var dest := App.current.local_rect(to.get_global_rect())
	for i in from.size():  # the parts into the item, which grows out of them
		var at: Rect2 = App.current.local_rect(from[i])
		var c := BandCard.of(r.items[i], {"hand": true})
		c.size = at.size
		c.position = at.position
		c.pivot_offset = at.size / 2
		c.set_meta("flying", true)
		Juice._ignore_mouse(c)
		App.current.add_child(c)
		var tw := c.create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(c, "position", dest.get_center() - at.size / 2, FLY)
		tw.tween_property(c, "scale", Vector2.ONE * 0.35, FLY)
		tw.chain().tween_callback(c.queue_free)
	Juice.pop(to, FLY)
	Juice.dust(App.current, dest.get_center())
