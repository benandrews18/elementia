## Area 2 mockups (test-only, shot_states "mock_*"): a Draft & Craft check
## with a full hand and two picks, today's look ("mock_today") or the
## proposed fixes. a / b differ only in how the score pill shows the gain.
## Deleted once the user picks.
extends RefCounted


static func apply(app: App, state: String) -> void:
	var mat := app.panel_node as DisplayMatScreen
	Game.state.hand.hand = ["Soil", "Rubber", "Tree", "Cloud", "Plastic", "Computer", "Stainless Steel", "Clock", "Bridge", "Robot"]
	Game.state.demoStage = 3  # the mat grown to two rows, as late in a run
	Game.state.mat = ["Fiberglass", "Building", "Car"]
	HandView.deal_at = 0
	mat._redraw()
	await app.get_tree().process_frame
	mat.hand._lift("Computer")
	await app.get_tree().create_timer(0.5).timeout  # the check's own redraws done
	MatHand.mock_wide_front = false
	if state == "mock_today":
		return
	# 1. The fan: the front row as wide as the back one (today it's squeezed between the ★ and deck buttons),
	# so each card shows as much as a back-row card; the corner buttons over its outer corners.
	MatHand.mock_wide_front = true
	mat._redraw()
	await app.get_tree().create_timer(0.5).timeout
	# 2. The preview: the combo icons alone, higher (over the mat's top edge); the gain at the score pill.
	var layer: Control = mat.hand._preview
	var box: Control = null
	for c in layer.get_children():
		if c.get_meta("cmp", "") == "hand:preview":
			box = c
	var gain := ""
	var total := ""
	if box:
		var labels := box.get_children().filter(func(c): return c is Label)
		gain = labels[0].text
		total = labels[1].text.trim_prefix("= ")
		for l in labels:
			l.queue_free()
		var right := 0.0
		for c in box.get_children():
			if not c is Label:
				right = maxf(right, c.position.x + c.size.x)
		box.size.x = right + 8
		box.position.x = (layer.size.x - box.size.x) / 2
		mat._page.clip_contents = false
		box.position.y = -box.size.y + 10
	var qm: QuarkMeter = mat._qm
	var pill: Label = qm._total
	var tag := Tok.label(gain, 13, Color.WHITE, 900)
	var sb := Tok.box(Tok.OK, 9, 1.5, Color.WHITE)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	tag.add_theme_stylebox_override("normal", sb)
	tag.size = tag.get_minimum_size()
	if state == "mock_a":  # the pill shows where the score would go, the gain hanging under it
		pill.text = total
		pill.add_theme_color_override("font_color", Tok.OK.darkened(0.3))
		pill.add_theme_stylebox_override("normal", Tok.box(Tok.GOLD_SOFT, 999, 2.5, Tok.OK))
		tag.position = Vector2(pill.position.x + (pill.size.x - tag.size.x) / 2, pill.position.y + pill.size.y - 4)
	else:  # b: today's score, the gain as a green tag on its left
		tag.position = Vector2(pill.position.x - tag.size.x + 6, pill.position.y + (pill.size.y - tag.size.y) / 2)
	qm.add_child(tag)
	# 4. The tapped card's bar: suits and stations 30% bigger, the bar the same size.
	for row in mat._viewer.get_children():
		if row.is_queued_for_deletion():
			continue
		for m in row.get_children():
			if m.get_class() == "Control" and m.position.x > 80 and m.get_child_count() > 0:
				m.scale *= 1.3
				m.position.y -= 3
	# 6. The combo counts: 9px on screen (the chips are drawn at 80%).
	for l in mat.find_children("Count", "Label", true, false):
		var k: float = l.get_global_transform().get_scale().x
		l.add_theme_font_size_override("font_size", ceili(9.0 / maxf(0.1, k)) if k < 0.81 else 11)


## 5. Challenge Test: one short line and the X.
static func test_window(app: App) -> void:
	var d: Control = app.get_child(-1)
	d.get_node("Window/Content/Message").text = "Pick a check"
	var x := TextureRect.new()
	x.texture = load("res://assets/ui/btn_close.webp")
	x.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	x.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var w: Control = d.get_node("Window")
	x.size = Vector2(44, 44)
	x.position = Vector2(w.size.x - 44, 0)
	w.add_child(x)
