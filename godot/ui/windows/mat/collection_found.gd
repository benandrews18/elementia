## "New collection!" (maybeShowCollectionFound()): a named collection just
## completed on the mat (in a run, not Combo Lab), discovered for good (a
## Star) as its window opens (the user, 2026-12-03), however it's closed. The
## app opens it once nothing else is on screen, one at a time. The layout is
## ui/windows/mat/collection_found.tscn.
class_name CollectionFound
extends ParchDialog

const SCENE := "res://ui/windows/mat/collection_found.tscn"

var collection: Dictionary


static func show_on(on: Control, c: Dictionary) -> CollectionFound:
	var d: CollectionFound = Tok.make(SCENE)
	d.collection = c
	d.size = on.size
	on.add_child(d)
	return d


func _ready() -> void:
	Progress.discover_collection.call_deferred(collection.id)  # saves
	var card := ClueCard.make()
	card.fill(collection, collection.items, "", true, "New collection!", "+%d on your mat whenever it's all there" % int(collection.bonus))
	$Window/Content/CardHolder.add_child(card)
	$Window/Content/Add/Row/Icon.texture = Data.icon("🏆")
	$Window/Content/Add.gui_input.connect(func(ev): if Tap.tap(ev): close())
	super()
