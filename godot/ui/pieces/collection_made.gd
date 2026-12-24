## One collection in the window of those a play completed (CollectionFound):
## its name, its bonus and its items. A new one is gold, with a "New" mark; a
## station's whole set has the station's picture over it. The look is
## ui/pieces/collection_made.tscn.
class_name CollectionMade
extends PanelContainer

const TILE := 46.0  # an item's square
const SCENE := "res://ui/pieces/collection_made.tscn"
const ART_AT := 0.55  # how far down the station's picture the strip's middle is: every one's subject is there

@export var new_style: StyleBox
@export var tile_style: StyleBox


static func make(c: Dictionary, bonus: int, is_new: bool) -> CollectionMade:
	var row: CollectionMade = Tok.make(SCENE)
	row._fill(c, bonus, is_new)
	return row


func _fill(c: Dictionary, bonus: int, is_new: bool) -> void:
	if is_new:
		add_theme_stylebox_override("panel", new_style)
	$Over/New.visible = is_new
	var nm: Label = $Box/Head/Name
	nm.text = c.name
	nm.add_theme_font_size_override("font_size", Tok.fit_px(c.name, nm.get_theme_font("font"), nm.get_theme_font_size("font_size"), 190))
	$Box/Head/Bonus.text = "+%d" % bonus
	for n in c.items:
		var t := Panel.new()
		t.custom_minimum_size = Vector2(TILE, TILE)
		t.mouse_filter = MOUSE_FILTER_IGNORE
		t.add_theme_stylebox_override("panel", tile_style)
		var ic := Tok.icon(Data.t("ITEM_EMOJI").get(n, ""), 34)
		ic.position = Vector2(6, 6)
		t.add_child(ic)
		$Box/Icons.add_child(t)
	var st := Mat.station_of(c)
	$Box/Art.visible = st != ""
	if st != "":
		var pic: Texture2D = load("res://assets/" + Data.t("STATION_BG")[st])
		var strip := AtlasTexture.new()
		strip.atlas = pic
		var h: float = pic.get_width() * $Box/Art.custom_minimum_size.y / 240.0
		strip.region = Rect2(0, pic.get_height() * ART_AT - h / 2, pic.get_width(), h)
		$Box/Art/Picture.texture = strip
