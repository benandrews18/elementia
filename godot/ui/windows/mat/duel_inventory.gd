## Every card a Duel Mode player has played or made (Duel's side.had): parts for any later item, the most points first. A
## tap says its name. The window is ui/windows/mat/duel_inventory.tscn.
class_name DuelInventory
extends ParchDialog

const SCENE := "res://ui/windows/mat/duel_inventory.tscn"
const ICON := 45.0

var names: Array


static func show_on(on: Control, had: Array) -> DuelInventory:
	var d: DuelInventory = Tok.make(SCENE)
	d.names = had
	d.size = on.size
	on.add_child(d)
	return d


func _ready() -> void:
	var grid: GridContainer = $Window/Content/Scroll/Grid
	for n in Util.stable_sort(names, func(a, b): return int(Catalog.mat_card(b).points - Catalog.mat_card(a).points)):
		var ic := Tok.icon(Data.t("ITEM_EMOJI")[n], ICON)
		ic.set_meta("cmp", "had:" + n)
		Explain.on_tap(ic, func(): return Catalog.shown(n))
		ic.mouse_filter = MOUSE_FILTER_PASS  # a drag scrolls the window
		grid.add_child(ic)
	super()
	$Window/Content/Scroll.custom_minimum_size.y = minf(grid.get_combined_minimum_size().y, size.y * MergeList.MOST)
