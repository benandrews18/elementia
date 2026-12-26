## One item on the Items screen (the user, 2026-12-03): its picture with 📌 on
## the corner, the name (✓ when owned) and suit costs, its points, its parts,
## "▸ Expand" and the stations that make it. A tap on the row opens or
## closes its breakdown (RefTree, dark) under it. The look is ui/pieces/ref_row.tscn.
class_name RefRow
extends Panel

const SCENE := "res://ui/pieces/ref_row.tscn"

@export var owned_style: StyleBox
@export var pin_on: StyleBox
@export var pin_off: StyleBox

var item := ""
const H := 98.0



static func make() -> RefRow:
	return Tok.make(SCENE)


## Fills the row for entry e at width w (open: its breakdown shows, built by
## tree); returns its height.
func fill(e: Dictionary, w: float, open: bool, tree: RefTree) -> float:
	item = e.name
	size.x = w
	var owned := Catalog.owns(Game.state, e.name)
	if owned:
		add_theme_stylebox_override("panel", owned_style)
	$Icon.texture = Data.icon(e.emoji)
	$Icon.material = Tok.outline(62)
	for su in DraftPay.cap_suits(Game.state, e.name) if Draft.on(Game.state) else Data.t("ITEM_SUIT_COST_TABLE").get(e.name, []):  # the suit discs (the user, 2026-11-28)
		var g := Tok.icon("suitdisc:" + su, 20)
		g.custom_minimum_size = g.size
		$Suits.add_child(g)
	var name_l: Label = $Name
	name_l.text = e.name
	var nx: float = name_l.position.x + name_l.get_theme_font("font").get_string_size(e.name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_l.get_theme_font_size("font_size")).x + 8
	if owned:  # .reftop .tick: a green ✓ after the name
		var t := Tok.tick(Color("#8ff0ae"), 16)
		t.position = Vector2(nx, name_l.position.y + 4)
		add_child(t)
		nx += 22
	$Suits.position.x = nx
	var parts := MatInventory.row_parts(e.name, Vector2(92, 41), w - 92 - 18)
	add_child(parts)
	$Pts/Row/Num.text = str(int(e.points))
	for st in _homes(e.name):
		$Where.add_child(Tok.icon(Catalog.station(st).emoji, 20))
	$Expand/Label.text = "Collapse" if open else "Expand"  # short words (the user, 2026-12-19; was "Full breakdown")
	var arrow := RefTree.arrow(open, Color("#ffebb3"))
	arrow.scale = Vector2(0.7, 0.7)
	arrow.position = Vector2(0, 6.5)
	$Expand/Arrow.add_child(arrow)
	var pinned := Progress.is_pinned(e.name)
	$Pin.add_theme_stylebox_override("panel", pin_on if pinned else pin_off)
	$Pin.modulate.a = 1.0 if pinned else 0.5
	$Pin/Icon.material = null if pinned else Tok.grey()
	$Pin.gui_input.connect(func(ev): if Tap.tap(ev):
		App.pin(e.name))
	var h := H
	var comps := RefTree.components(e)
	$Expand.visible = not comps.is_empty()
	if open and not comps.is_empty():  # .ref-tree: the full row's width, under the body
		var tr: Control = $Tree
		tr.size.x = w - 32
		var bottom := tree.nodes(tr, comps, "ref/" + e.name, {e.name: true}, Vector2.ZERO, tr.size.x)
		h = tr.position.y + bottom + 14
	size.y = h
	return h


## Names its parts (meta cmp: k, k:icon, k:name...) for the tests.
func tag(k: String) -> void:
	set_meta("cmp", k)
	for n in [["Icon", "icon"], ["Name", "name"], ["Pts", "pts"], ["Where", "where"], ["Expand", "expand"], ["Pin", "pin"], ["Suits", "suits"]]:
		get_node(n[0]).set_meta("cmp", k + ":" + n[1])


## The stations that make it (an item can be made at more than one).
static func _homes(name: String) -> Array:
	var out := []
	for x in Data.t("ENTRIES"):
		if x.name == name and not out.has(x.station):
			out.append(x.station)
	return out


## What the search matches: name, tier, stations, recipe (data-ref).
static func search_text(e: Dictionary) -> String:
	return ("%s %s %s %s" % [e.name, e.tier, " ".join(_homes(e.name)), e.get("recipe", "")]).to_lower()
