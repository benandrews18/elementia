## Selling cards at a Draft & Craft station's shop (the user, 2026-12-04): the
## whole deck as CardPick shows it; a tapped card's price and its button (a
## tier 3 card: one per colour it can pay in) are under it.
class_name CardSell
extends CardPick

const SELL := "res://ui/overlays/card_sell.tscn"

var picked := ""
var _bar: VBoxContainer


func _ready() -> void:
	_bar = VBoxContainer.new()
	_bar.custom_minimum_size = Vector2(0, 78)
	_bar.add_theme_constant_override("separation", 6)
	$Window/Content.add_child(_bar)
	super()
	_show("Tap a card to sell it.")


func _names(_h: Variant) -> Array:
	var out: Array = Game.state.items.filter(func(n): return Draft.PLAIN.has(Data.t("ITEM_TIER")[n]))
	return Util.stable_sort(out, func(a, b): return Mat.card(Game.state, a).points - Mat.card(Game.state, b).points)


func _take(name: String) -> void:
	picked = name
	for c in find_children("*", "Control", true, false):
		if c.has_meta("card"):
			c.modulate = Color.WHITE if c.get_meta("card") == name else Color(0.55, 0.55, 0.55)
	if not Draft.can_sell(Game.state, name):
		_show("Your deck needs at least %d cards." % Draft.LEAST)
		return
	match Data.t("ITEM_TIER")[name]:
		"MATERIAL": _show("%s sells for nothing." % name, [""])
		"COMPONENT": _show("%s sells for 1 random element." % name, [""])
		_: _show("%s sells for 1 element. Pick its color:" % name, Catalog.mat_card(name).pips)


## The line under the cards, and a button per way to be paid ("": just Sell).
func _show(text: String, ways := []) -> void:
	for c in _bar.get_children():
		_bar.remove_child(c)
		c.queue_free()
	var l := Tok.label(text, 15, Color("#5e4026"), 800)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = $Window/Content.size.x
	_bar.add_child(l)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	_bar.add_child(row)
	for su in ways:
		var b: Control
		if su == "":
			b = Tok.make("res://ui/pieces/pill_button.tscn")
			b.get_node("Text").text = "Sell"
			b.custom_minimum_size = Vector2(90, 42)
		else:
			b = Tok.icon("suitdisc:" + su, 42)
			b.mouse_filter = MOUSE_FILTER_STOP
		b.set_meta("cmp", "sell:" + su)
		b.gui_input.connect(func(ev): if Tap.tap(ev): _sell.call_deferred(su))  # it's freed with its row
		row.add_child(b)


func _sell(suit: String) -> void:
	var got = Game.draft_do(Draft.sell, [picked, suit])
	if got == null:
		return
	Juice.buzz()
	for c in find_children("*", "Control", true, false):
		if c.has_meta("card"):
			c.modulate = Color.WHITE
			if c.get_meta("card") == picked:
				_empty.erase(c)
				c.queue_free()
	_show("%s sold!" % picked if got.is_empty() else "%s sold! You got 1 %s." % [picked, Data.t("ELEMENT_NAMES").get(got[0], got[0])])
	picked = ""
