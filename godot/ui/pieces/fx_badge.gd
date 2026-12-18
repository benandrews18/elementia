## A card's galactic effect (the user, 2026-12-17): its icon on a dark disc in
## the middle of the card's picture (DraftGalactic.effects; the latest shown).
## In the hand: only shown. In the viewer: tapped, a pop-out says what each one does.
class_name FxBadge
extends Panel

var ids: Array = []


## null when the card carries none.
static func make(name: String, px: float, tappable := false) -> FxBadge:
	var got := DraftGalactic.effects(Game.state, name)
	if got.is_empty():
		return null
	var b := FxBadge.new()
	b.ids = got
	b.size = Vector2(px, px)
	b.add_theme_stylebox_override("panel", Tok.box(Color("#1b1440"), px / 2, maxf(1.5, px * 0.07), Tok.GOLD))
	b.set_meta("cmp", "fx:" + name)
	var g := Tok.icon(Data.t("GALACTIC_BY_ID")[got[-1]].emoji, px * 0.72)
	g.position = Vector2(px * 0.14, px * 0.14)
	g.mouse_filter = MOUSE_FILTER_IGNORE
	b.add_child(g)
	b.mouse_filter = MOUSE_FILTER_STOP if tappable else MOUSE_FILTER_IGNORE
	if tappable:
		b.gui_input.connect(func(ev): if Tap.tap(ev):
			b.accept_event()
			b.explain())
	return b


## What it did to this card (the pack's own text is about choosing cards).
static func said(id: String) -> String:
	var text: String = Data.t("GALACTIC_BY_ID")[id].text
	if DraftGalactic.PLANETS.has(id):
		return "All its element icons became %s." % String(DraftGalactic.PLANETS[id]).capitalize()
	match id:
		"nebula":
			return "Upgraded by one tier."
		"lucky_star":
			return "Upgraded to Gold-Plated."
		"pulsar":
			return "+10 points."
		"meteorite":
			return "+25 points, and no element icons."
		"mirror":
			return "A copy of another card in your deck."
	if text.count("\"") >= 2:  # Give 1 card: "+1 multiplier".
		return text.get_slice("\"", 1) + "."
	return text


## The pop-out: each effect's icon, name and what it does; any tap closes it.
func explain() -> void:
	var app := App.current
	if app == null:
		return
	var back := Control.new()
	back.name = "Close"  # Android's Back closes it
	back.size = app.size
	back.set_meta("cmp", "fx:pop")
	var box := Panel.new()
	box.add_theme_stylebox_override("panel", Tok.box(Color("#122e3c"), 12, 2.5, Tok.GOLD, 10, 4, Color(0, 0, 0, 0.5)))
	var w := minf(300.0, app.size.x - 24)
	var y := 10.0
	for id in ids:
		var row: Dictionary = Data.t("GALACTIC_BY_ID")[id]
		var ic := Tok.icon(row.emoji, 30)
		ic.position = Vector2(10, y)
		box.add_child(ic)
		var nm := Tok.label(row.name, 17, Tok.GOLD_BRIGHT, 900)
		nm.position = Vector2(48, y - 1)
		box.add_child(nm)
		var t := Tok.label(said(id), 14, Color.WHITE, 600)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.size = Vector2(w - 58, 0)
		t.position = Vector2(48, y + 22)
		box.add_child(t)
		y += 22 + maxf(18.0, t.get_minimum_size().y) + 10
	box.size = Vector2(w, y)
	var at: Vector2 = app.local_rect(get_global_rect()).get_center()
	box.position = Vector2(clampf(at.x - w / 2, 12, app.size.x - 12 - w), at.y - y - size.y)
	if box.position.y < 12:
		box.position.y = at.y + size.y
	back.add_child(box)
	Juice._ignore_mouse(box)
	back.gui_input.connect(func(ev): if Tap.tap(ev): back.queue_free())
	app.add_child(back)
	Juice.pop_in(box)
