## Spending an Unknown Element (openEmptyElPicker(), #emptyElPick): "Pick an
## element" with the "?" square on the banner, this station's elements in a
## row; a tap turns one "?" into that element. A tap outside closes it.
## The layout is ui/windows/station/unknown_pick.tscn; this fills in the station.
class_name UnknownPick
extends Control

const SCENE := "res://ui/windows/station/unknown_pick.tscn"



static func open(on: Control) -> UnknownPick:
	var p: UnknownPick = Tok.make(SCENE)
	p.size = on.size
	on.add_child(p)
	return p


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	$Dim.gui_input.connect(func(ev): if Tap.tap(ev): queue_free())
	var at = Game.ctx.current if Game.ctx.current else Game.state.get("lastStation")
	if not at:
		queue_free()
		return
	var st := Catalog.station(at)
	var dice := Catalog.sorted_dice(st)
	# The chips exactly as at the station (the user, 2026-11-26): its size,
	# 4px apart in one row, numbers and names, on the station header's navy.
	var row_w := size.x - 44  # the station's: (w - 44 - 4 * 5) / 6 a chip
	var cw := (row_w - 4 * (dice.size() - 1)) / dice.size()
	var w := minf(size.x - 4, row_w + 2 * 18)
	var chips: Control = $Window/Chips
	var h := chips.position.y + cw + 14 + 8 + 48
	var win: Control = $Window
	win.size = Vector2(w, h)
	win.position = Vector2((size.x - w) / 2, maxf(20, (size.y - HubBar.H - h) / 2))
	var banner: Control = $Window/Banner
	var sq := LockInReward.unknown_square(24)  # room for it: the title starts with spaces
	sq.position = Vector2(26, (banner.size.y - 24) / 2 - 1)
	banner.add_child(sq)
	# The station's emoji and name, centred together.
	var em: TextureRect = $Window/Emoji
	var nl: Label = $Window/Name
	em.texture = Data.icon(st.emoji)
	nl.text = at
	var name_w := nl.get_theme_font("font").get_string_size(at, HORIZONTAL_ALIGNMENT_LEFT, -1, nl.get_theme_font_size("font_size")).x
	em.position.x = (w - name_w - 32) / 2
	nl.position.x = em.position.x + 32
	var x0 := (w - row_w) / 2
	for i in dice.size():  # on the parchment itself, names in black (the user, 2026-11-26)
		var sym: String = dice[i]
		var c := StationScreen.element_chip(sym, cw)
		(c.get_node("Name") as Label).add_theme_color_override("font_color", Color.BLACK)
		c.position = Vector2(x0 + i * (cw + 4), 0)
		c.mouse_filter = MOUSE_FILTER_STOP
		c.gui_input.connect(func(ev): if Tap.tap(ev): _take(sym, c))
		chips.add_child(c)


## The pick shown (the user, 2026-11-28: the window just vanished): the
## chosen element grows in the middle of the screen with "+1 <name>", then
## flies into the Inventory, which bounces.
func _take(sym: String, chip: Control) -> void:
	var app := App.current
	var from := chip.global_position
	get_parent().remove_child(self)  # never freed inside its own tap (web)
	queue_free()
	if not Game.spend_unknown(sym) or app == null or not Juice.on():
		return
	var fly := StationScreen.element_chip(sym, chip.size.x)
	fly.get_node("Name").visible = false  # "+1 <name>" says it
	fly.mouse_filter = MOUSE_FILTER_IGNORE
	fly.pivot_offset = fly.size / 2
	fly.global_position = from
	app.add_child(fly)
	var plus := Tok.label("+1 " + String(Data.t("ELEMENT_NAMES").get(sym, sym)), 22, Color.WHITE, 900)
	plus.add_theme_constant_override("outline_size", 6)
	plus.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	plus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plus.size = Vector2(app.size.x, 30)
	plus.mouse_filter = MOUSE_FILTER_IGNORE
	plus.modulate.a = 0.0
	app.add_child(plus)
	var mid := app.size / 2 - Vector2(0, HubBar.H / 2) - fly.size / 2
	plus.position = Vector2(0, mid.y - fly.size.y * 0.4 - 44)
	var target := app.hub.button_global_center("inv") - fly.size / 2
	var tw := fly.create_tween()
	tw.tween_property(fly, "position", mid, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(fly, "scale", Vector2(1.8, 1.8), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(plus, "modulate:a", 1.0, 0.2)
	tw.tween_interval(0.6)
	tw.tween_property(plus, "modulate:a", 0.0, 0.2)
	tw.parallel().tween_property(fly, "position", target, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(fly, "scale", Vector2(0.3, 0.3), 0.45)
	tw.tween_callback(func():
		fly.queue_free()
		plus.queue_free()
		app.hub.punch("inv"))
