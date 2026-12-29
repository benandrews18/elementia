## Merge Mode on the Display Mat (DraftMerge): while its cards can be merged, a 🧩 on every open spot (on a full mat: in
## its corner); a tap lists the items to choose from (MergeList), and the parts fly into the one picked. The last merged
## card has an undo on it until the next play.
class_name MatMerge
extends Node

const UNDO := 34.0
const FLY := 0.25  # the parts flying together

@onready var mat: DisplayMatScreen = get_parent()
var _seen := []  # the items there were last time: the 🧩 pops when there's a new one


## Over the page's cards, on each redraw of a challenge's mat.
func show_options() -> void:
	var s := Game.state
	var now := []
	if DraftMerge.on(s) and mat.view == "mat" and mat.rival.is_empty():
		now = DraftMerge.options(s).filter(func(r): return r.fits).map(func(r): return r.name)
		if not now.is_empty():
			var new: bool = now.any(func(n): return not _seen.has(n))
			for b in spots(mat.page, mat._empties, _choose):
				if new and Juice.on():
					Juice.pop(b, 0.35)  # once the play's cards are down
		if DraftMerge.can_undo(s):
			undo_button(mat.page, mat.mat_nodes[s.draft.merges[-1].item], _undo)
	_seen = now


## The 🧩 on each of a page's open spots; with none, in its corner.
static func spots(page: Control, empties: Array, tap: Callable) -> Array:
	var at := empties if not empties.is_empty() else [Rect2(0, page.size.y - 52, 52, 52)]
	return at.map(func(r):
		var b := MergeList.spot(r, tap)
		page.add_child(b)
		return b)


static func undo_button(page: Control, card: Control, tap: Callable) -> void:
	var b := MatChips._icon_circle("↩️", Tok.PARCHMENT, Tok.GOLD, 2)
	b.scale = Vector2.ONE * UNDO / b.size.x
	b.position = card.position + Vector2(card.size.x - UNDO - 3, minf(62, card.size.y - UNDO - 3))  # clear of its icons
	Juice._ignore_mouse(b)
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.set_meta("cmp", "merge:undo")
	b.gui_input.connect(func(ev): if Tap.tap(ev): tap.call())
	page.add_child(b)


func _choose() -> void:
	if not mat.playing and App.current:
		MergeList.ask(App.current, DraftMerge.choices(Game.state, Game.ctx), _merge)


func _undo() -> void:
	if not mat.playing and Game.draft_do(DraftMerge.undo):
		Sfx.play("unpick")


func _merge(r: Dictionary) -> void:
	if mat.playing:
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
	join(r.items, from, mat.mat_nodes[r.name])


## The parts fly from where they were (global) into the item's card, which grows out of them.
static func join(parts: Array, from: Array, to: Control, plain := false) -> void:
	if not Juice.on() or App.current == null:
		return
	var dest := App.current.local_rect(to.get_global_rect())
	for i in from.size():
		var at: Rect2 = App.current.local_rect(from[i])
		var c := BandCard.of(parts[i], {"hand": true, "plain": plain})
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
