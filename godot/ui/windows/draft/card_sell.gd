## Selling cards at a Draft & Craft station's shop (the user, 2026-12-04): the
## whole deck as CardPick shows it; under it the tapped card, what it sells for
## and Sell.
class_name CardSell
extends CardPick

const SELL := "res://ui/windows/draft/card_sell.tscn"
const BAR := 76.0
const PAD := 14.0

var picked := ""
var _bar: Control


func _ready() -> void:
	$Window/Content/Scroll.custom_minimum_size.y = minf(500, size.y - HubBar.H - 289)  # all but the window's other parts
	_bar = Control.new()
	_bar.custom_minimum_size = Vector2(0, BAR)
	$Window/Content.add_child(_bar)
	super()


func _names(_h: Variant) -> Array:
	var out: Array = Game.state.items.filter(func(n): return Draft.PLAIN.has(Data.t("ITEM_TIER")[n]))
	return Util.stable_sort(out, func(a, b): return Mat.card(Game.state, a).points - Mat.card(Game.state, b).points)


func _take(name: String) -> void:
	picked = name
	for c in find_children("*", "Control", true, false):
		if c.has_meta("card"):
			c.modulate = Color.WHITE if c.get_meta("card") == name else Color(0.55, 0.55, 0.55)
	if not Draft.can_sell(Game.state, name):
		_show(name, "Your deck needs %d cards" % Draft.LEAST, [])
		return
	var pays := Draft.pays(name)
	_show(name, "" if not pays.is_empty() else "Nothing", pays.map(func(su): return Tok.icon("suitdisc:" + su, 24)))
	var b: Control = Tok.make("res://ui/pieces/pill_button.tscn")
	b.get_node("Text").text = "Sell"
	b.size = Vector2(90, 42)
	b.position = Vector2($Window/Content.size.x - 90 - PAD, (BAR - 42) / 2)
	b.set_meta("cmp", "sell:go")
	b.gui_input.connect(func(ev): if Tap.tap(ev): _sell.call_deferred())  # it's freed with its row
	_bar.add_child(b)


## The card's picture and name, under it what it pays (icons, else the text),
## on the Crafting Bench's wood (the user, 2026-12-04).
func _show(name: String, text: String, pays: Array) -> void:
	for c in _bar.get_children():
		_bar.remove_child(c)
		c.queue_free()
	var wood := Frame9.new()
	wood.size = Vector2($Window/Content.size.x, BAR)
	_bar.add_child(wood)
	var ic := Tok.icon(Data.t("ITEM_EMOJI")[name], 46)
	ic.position = Vector2(PAD, (BAR - 46) / 2)
	_bar.add_child(ic)
	var x := PAD + 54
	var room: float = $Window/Content.size.x - x - 96 - PAD
	var l := Tok.label(name, Tok.fit_px(name, Tok.font(900), 17, room), Color.WHITE, 900)
	l.position = Vector2(x, 12)
	_bar.add_child(l)
	var t := Tok.label(text, 14, Color("#ffe9bf"), 800)
	t.position = Vector2(x, 39)
	_bar.add_child(t)
	for i in pays.size():
		pays[i].position = Vector2(x + i * 28, 38)
		_bar.add_child(pays[i])


func _sell() -> void:
	var got = Game.draft_do(Draft.sell, [picked])
	if got == null:
		return
	Juice.buzz()
	for c in find_children("*", "Control", true, false):
		if c.has_meta("card"):
			c.modulate = Color.WHITE
			if c.get_meta("card") == picked:
				_empty.erase(c)
				c.queue_free()
	_show(picked, "Sold!" if got.is_empty() else "", got.map(func(sym):  # the elements it brought
		var chip := StationScreen.element_chip(sym, 24)
		for part in ["Name", "Num", "Badge"]:
			chip.get_node(part).visible = false
		var sb: StyleBoxFlat = chip.get_node("Chip").get_theme_stylebox("panel")
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(6)
		return chip))
	picked = ""
