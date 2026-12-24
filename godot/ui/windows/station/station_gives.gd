## Draft & Craft: a station tapped among the 3 to choose from (DraftBoard):
## the badges and the cards beating it could give, a tap on one for its
## details; then Go (`pressed`), or the X to look at another. The layout is
## ui/windows/station/station_gives.tscn.
class_name StationGives
extends ParchDialog

const SCENE := "res://ui/windows/station/station_gives.tscn"
const CELL := 70.0  # one's width: 4 to a row
const BADGE := 50.0
const CARD := 42.0

var station: String


static func show_on(on: Control, st: String) -> StationGives:
	var d: StationGives = Tok.make(SCENE)
	d.station = st
	d.size = on.size
	on.add_child(d)
	return d


func _ready() -> void:
	$Window.title = Draft.short(station)
	$Window.icon = Data.icon(Catalog.station(station).emoji)
	var g := DraftStations.gives(Game.state, station)
	for id in g.badges:
		var row: Dictionary = Data.t("BADGE_BY_ID")[id]
		var c := _cell(BadgeView.make(id, BADGE), row.name)
		Explain.on_tap(c, func(): return row.text)
		$Window/Content/Badges.add_child(c)
	for n in g.cards:
		var c := _cell(Tok.icon(Data.t("ITEM_EMOJI").get(n, ""), CARD), n)
		c.mouse_filter = MOUSE_FILTER_STOP
		c.gui_input.connect(func(ev): if Tap.tap(ev): App.current.show_card(n))
		$Window/Content/Cards.add_child(c)
	for part in ["Badges", "Cards"]:  # nothing to give there: no heading
		var any: bool = $Window/Content.get_node(part).get_child_count() > 0
		$Window/Content.get_node(part).visible = any
		$Window/Content.get_node(part + "Title").visible = any
	super()
	pressed.connect(func(_b): close())


## A picture with its name under it.
static func _cell(pic: Control, text: String) -> Control:
	var c := VBoxContainer.new()
	c.custom_minimum_size.x = CELL
	c.add_theme_constant_override("separation", 1)
	pic.size_flags_horizontal = SIZE_SHRINK_CENTER
	c.add_child(pic)
	var l := Tok.label(text, 12, Tok.PARCH_INK, 800)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", -3)
	l.custom_minimum_size.x = CELL
	c.add_child(l)
	Juice._ignore_mouse(c)
	return c
