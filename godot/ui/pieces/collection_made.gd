## One recipe or station set in the window of those a play completed (CollectionFound):
## its name (a recipe's item pictured before it), its bonus and its items. A new set is gold, with a "New" mark; a
## station's whole set has the station's picture behind it all. The look is
## ui/pieces/collection_made.tscn.
class_name CollectionMade
extends PanelContainer

const TILE := 46.0  # an item's square
const SCENE := "res://ui/pieces/collection_made.tscn"
## How far down a station's picture the card's middle is, so its subject shows above the items.
const ART_AT := {"The Observatory": 0.67, "The City": 0.62, "Greenhouse": 0.45, "The Bakery": 0.5}

@export var new_style: StyleBox
@export var tile_style: StyleBox
@export var plate_style: StyleBox  # under the name, on a picture


static func make(c: Dictionary, bonus: int, is_new: bool) -> CollectionMade:
	var row: CollectionMade = Tok.make(SCENE)
	row._fill(c, bonus, is_new)
	return row


func _fill(c: Dictionary, bonus: int, is_new: bool) -> void:
	if is_new:
		add_theme_stylebox_override("panel", new_style)
	$Over/New.visible = is_new
	var st := Mat.station_of(c)
	var nm: Label = $Pad/Box/Plate/Head/Name
	nm.text = c.name
	nm.add_theme_font_size_override("font_size", Tok.fit_px(c.name, nm.get_theme_font("font"), nm.get_theme_font_size("font_size"), 150 if st == "" else 182))
	if st == "":
		var item := Tok.icon(Data.t("ITEM_EMOJI").get(c.name, ""), 34)
		item.custom_minimum_size = Vector2(34, 34)
		$Pad/Box/Plate/Head.add_child(item)
		$Pad/Box/Plate/Head.move_child(item, 0)
	$Pad/Box/Plate/Head/Bonus.text = "+%d" % bonus
	for n in c.items:
		var t := Panel.new()
		t.custom_minimum_size = Vector2(TILE, TILE)
		t.mouse_filter = MOUSE_FILTER_IGNORE
		t.add_theme_stylebox_override("panel", tile_style)
		var ic := Tok.icon(Data.t("ITEM_EMOJI").get(n, ""), 34)
		ic.position = Vector2(6, 6)
		t.add_child(ic)
		$Pad/Box/Icons.add_child(t)
	if st != "":
		_picture(st)


func _picture(st: String) -> void:
	$Art.visible = true
	$Pad/Box/View.visible = true  # room to see it, between the name and the items
	$Pad/Box/Plate.add_theme_stylebox_override("panel", plate_style)
	var frame: StyleBoxFlat = get_theme_stylebox("panel").duplicate()
	frame.set_border_width_all(5)  # its colour still says known or new
	add_theme_stylebox_override("panel", frame)
	var pic: Texture2D = load("res://assets/" + Data.t("STATION_BG")[st])
	var part := AtlasTexture.new()
	part.atlas = pic
	var h := pic.get_width() * 0.9  # about the card's shape
	part.region = Rect2(0, pic.get_height() * float(ART_AT.get(st, 0.55)) - h / 2, pic.get_width(), h)
	$Art/Picture.texture = part
