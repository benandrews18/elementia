## Mockups of the station screen for the area 1 review (PLAN 3c, 2026-12-18):
## the real screen with its nodes moved, for pictures only (states mock_a,
## mock_b in shot_states.gd; not in STATES). Delete once a layout is built.
## A: a wood title banner, the header on parchment. B: today's dark look.
## Both: the captions gone, the crafted bar a "✓ n" chip by the list
## button, a wood band for the corner buttons over the hub.
extends RefCounted

const INK := Color("#3b2412")


static func apply(st: StationScreen, a: bool) -> void:
	var p: Control = st.get_node("Scroll/Page")
	for n in ["ElementsLabel", "CraftedLabel", "ShopHint", "Bar", "Crafted", "Fold"]:
		p.get_node(n).visible = false
	var up := 30.0  # the chips move up into the "Elements found here" line
	_shift(p.get_node("Chips"), -up if not a else 0.0)
	var chips_top: float = 98.8 - (0.0 if a else up)
	var line_y := chips_top + 76.0
	_place(p.get_node("ShopLine"), line_y)
	_place(p.get_node("ShopLabel"), line_y + 6)
	var view: Control = p.get_node("View")
	view.position = Vector2(st.size.x - 46, line_y + 4)
	var done: int = Game.state.items.filter(func(n): return StationScreen.shop_entries(StationScreen.here()).any(func(e): return e.name == n)).size()
	var chip := _chip(done, a)
	chip.position = Vector2(st.size.x - 46 - 8 - 52, line_y + 8)
	p.add_child(chip)
	var head_foot := line_y + 34
	var head: Panel = p.get_node("Head")
	head.offset_bottom = head_foot
	p.get_node("Shop").position.y -= 295.0 - head_foot
	if a:
		head.add_theme_stylebox_override("panel", Tok.box(Color("#e6cf9f"), 0, 0, Color("#c9a571")))
		var title: Label = p.get_node("Title")
		var banner := _banner()
		banner.position = Vector2(10, 8)
		banner.size = Vector2(st.size.x - 70, 62)
		p.add_child(banner)
		p.move_child(banner, head.get_index() + 1)
		title.add_theme_color_override("font_color", Color("#fff7e0"))
		(p.get_node("ShopLabel") as Label).add_theme_color_override("font_color", INK)
		(p.get_node("ShopLine") as ColorRect).color = Color("#c9a571")
		for c in p.get_node("Chips").get_children():
			for l in c.find_children("*", "Label", true, false):
				if l.get_parent() == c:
					(l as Label).add_theme_color_override("font_color", INK)
	# The corner buttons' band, over the hub bar.
	var band := HubWood.new()
	band.size = Vector2(st.size.x, 78)
	band.position = Vector2(0, st.size.y - HubBar.H - 74)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	st.add_child(band)
	st.move_child(band, st.get_node("Scroll").get_index() + 1)  # under the corner buttons


static func _banner() -> Control:
	var b := NineSlice.new()
	b.texture = load("res://assets/ui/banner_wood.webp")
	b.margin_x = 96.0
	b.margin_y = 64.0
	b.corner = 13.0
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


static func _chip(n: int, a: bool) -> Control:
	var pan := PanelContainer.new()
	pan.add_theme_stylebox_override("panel", Tok.box(Color("#3fb46c") if not a else Color("#2f8f55"), 12, 2, Color(1, 1, 1, 0.6)))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.custom_minimum_size = Vector2(52, 24)
	row.add_child(Tok.tick(Color.WHITE, 14))
	row.add_child(Tok.label(str(n), 14, Color.WHITE, 900))
	pan.add_child(row)
	return pan


static func _shift(n: Control, dy: float) -> void:
	n.position.y += dy


static func _place(n: Control, y: float) -> void:
	var h := n.offset_bottom - n.offset_top
	n.offset_top = y
	n.offset_bottom = y + h
