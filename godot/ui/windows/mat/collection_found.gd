## What a play completed, all in one window: each recipe (its item, its parts, what it pays), then a
## station's whole set, gold with a "New" mark the first time, with its
## picture and its own fanfare. New sets are discovered for good (a Star each)
## as it opens, however it's closed. With a new one it waits for "Nice!"; with
## none it goes by itself. A tap hurries it. The layout is
## ui/windows/mat/collection_found.tscn.
class_name CollectionFound
extends ParchDialog

const SCENE := "res://ui/windows/mat/collection_found.tscn"
const STEP := 0.22  # from one row to the next
const READ := 1.1  # none new: this long to read, and as long again for a station's set

var collections: Array = []  # Mat.recipes_in() and Mat.collections() entries, in the order shown
var twice: Array = []  # the ids whose bonus counts twice: made whole in one play
var _new: Array = []
var _shut := false


static func show_on(on: Control, cols: Array, twice_ids := []) -> CollectionFound:
	var d: CollectionFound = Tok.make(SCENE)
	d.collections = Util.stable_sort(cols.duplicate(), func(a, b): return _rank(a) - _rank(b))
	d.twice = twice_ids
	d.size = on.size
	on.add_child(d)
	return d


## The recipes that pay least first, a station's whole set after them all.
static func _rank(c: Dictionary) -> int:
	return int(c.bonus) + (10000 if Mat.station_of(c) != "" else 0)


func _ready() -> void:
	_new = collections.filter(func(c): return Mat.station_of(c) != "" and not Progress.is_found(c.id)).map(func(c): return c.id)
	for id in _new:
		Progress.discover_collection.call_deferred(id)  # saves
	$Window/Content/Add.visible = not _new.is_empty()
	$Window/Content/Add/Row/Icon.texture = Data.icon("📖")
	$Window/Content/Add.gui_input.connect(func(ev): if Tap.tap(ev): close())
	for c in collections:
		$Window/Content/CardHolder/Rows.add_child(CollectionMade.make(c, int(c.bonus) * (2 if twice.has(c.id) else 1), _new.has(c.id)))
	super()
	closed.connect(func(): _shut = true)
	_show()


## Too many for the screen: the whole window smaller.
func _layout() -> void:
	super()
	var win: Control = $Window
	var k := minf(1.0, (size.y - 40) / win.size.y)
	win.scale = Vector2(k, k)
	if k < 1.0:
		win.position = (size - win.size * k) / 2


## They come in one after another; a station's set with its fanfare.
func _show() -> void:
	var hurry := Hurry.on(self)
	var rows := $Window/Content/CardHolder/Rows.get_children()
	var read := READ
	if Juice.on():
		for i in rows.size():
			Juice.pop(rows[i], 0.1 + i * STEP)
	for i in rows.size():
		await get_tree().create_timer(0.1 if i == 0 else STEP, false).timeout
		if _shut or not is_inside_tree():
			return
		if Mat.station_of(collections[i]) != "":
			read = READ * 2
			Sfx.play("station_set")
			Juice.buzz(true)
			if Juice.on():
				var art: Control = rows[i].get_node("Art")
				Juice.firework(self, art.get_global_transform() * (art.size / 2) - global_position)
	if not _new.is_empty():  # waits for its button: nothing left to hurry
		hurry.queue_free()
		return
	await get_tree().create_timer(read, false).timeout
	if not _shut and is_inside_tree():
		close()
