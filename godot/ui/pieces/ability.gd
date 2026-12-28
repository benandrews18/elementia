## A capstone's two abilities (the user, 2026-12-15): each an icon in
## a gold ring on navy (always-on: its station's icon; the button: the capstone's
## own picture) and its name. A row adds "?" (a tap says what it does); the box
## (the choice screen's, the full card's) says it under the name.
class_name Ability

const NAVY := Color("#122e3c")  # the map's station discs


static func has(cap: String) -> bool:
	return DraftCaps.works(Game.state) and Data.t("DRAFT_CAPS").has(cap)


static func icon_key(cap: String, kind: String) -> String:
	return Catalog.station(Catalog.entry(cap).station).emoji if kind == "always" else Data.t("ITEM_EMOJI")[cap]


## The run's gold capstone's stronger ability: its icon on gold.
const GOLD_DISC := Color("#c98a12")

static func gold_one(cap: String, kind: String) -> bool:
	return DraftCaps.cap(Game.state) == cap and DraftCaps.is_gold(Game.state) and DraftCaps.gold_kind(cap) == kind


## The icon in its ring, px across.
static func disc(cap: String, kind: String, px: float) -> Control:
	var c := MatChips._icon_circle(icon_key(cap, kind), GOLD_DISC if gold_one(cap, kind) else NAVY, Tok.GOLD, 2.0)
	c.scale = Vector2.ONE * px / c.size.x
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## One ability: icon, name, "?" (the "?" rides the name's right end, so a
## floored font never runs into it). A tap shows what it does.
static func row(cap: String, kind: String, h: float, ink: Color) -> Control:
	var ab := DraftCaps.ability_now(Game.state, cap, kind)
	var r := Control.new()
	r.add_child(disc(cap, kind, h))
	var nl := Tok.label(ab[0], h * 0.5, ink, 800)
	nl.position = Vector2(h + 6, 0)
	nl.size = Vector2(0, h)
	nl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	r.add_child(nl)
	var qd := h * 0.6
	var q := Tok.label("?", qd * 0.75, Color.WHITE, 900)  # unscaled, so the small-text floor reaches it
	q.add_theme_stylebox_override("normal", Tok.box(NAVY, 99, 1.5, Tok.GOLD))
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nl.add_child(q)
	var fit := func():  # round, beside the name, whatever font the floor gave them
		var m := q.get_minimum_size()
		var d := maxf(qd, maxf(m.x, m.y))
		q.size = Vector2(d, d)
		q.position = Vector2(maxf(nl.size.x, nl.get_minimum_size().x) + 5, (h - d) / 2)
	fit.call()
	nl.resized.connect(fit)
	q.minimum_size_changed.connect(fit)
	r.size = Vector2(h + 6 + nl.get_minimum_size().x + 5 + qd, h)
	r.set_meta("cmp", "ability:" + kind)
	Explain.on_tap(r, func(): return "%s: %s" % ab)
	return r


## Both rows, w wide: one over the other, left-aligned (their icons stacked), the pair centred (the user, 2026-12-17).
static func rows(cap: String, w: float, h: float, ink: Color) -> Control:
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rs: Array = DraftCaps.kinds(Game.state, cap).map(func(kind): return row(cap, kind, h, ink))
	var x := maxf(0, (w - rs.map(func(r): return r.size.x).max()) / 2)
	for i in rs.size():
		rs[i].position = Vector2(x, i * (h + 6))
		box.add_child(rs[i])
	box.size = Vector2(w, rs.size() * (h + 6) - 6)
	return box


## Both, with what they do: a navy window with a gold rim for each, stacked close, w wide;
## each headed "Passive Ability ∞" / "Active Ability" and its 3 elements (the user, 2026-12-18).
static func box(cap: String, w: float) -> Control:
	const GAP := 6.0
	var all := Control.new()
	all.mouse_filter = Control.MOUSE_FILTER_IGNORE
	all.set_meta("cmp", "ability:box")
	for kind in DraftCaps.kinds(Game.state, cap):
		var p := _box_one(cap, kind, w)
		all.add_child(p)
		p.resized.connect(_stack.bind(all, GAP))
	if Draft.on(Game.state) and DraftCaps.cap(Game.state) == cap and not Game.state.draft.has("gold"):  # the run's own only: choosing one, just its abilities (the user, 2026-12-28)
		var g := _goal_box(cap, w)
		all.add_child(g)
		g.resized.connect(_stack.bind(all, GAP))
	_stack(all, GAP)
	return all


## The boxes one under the other (again when one grows to fit its text).
static func _stack(all: Control, gap: float) -> void:
	var y := 0.0
	for p: Control in all.get_children():
		p.position.y = y
		y += p.size.y + gap
	all.size = Vector2(all.size.x if all.size.x > 0 else all.get_child(0).size.x, y - gap)


## What turns it gold: its recipe's items on the display together, those in the deck ticked;
## what it gives, and the x2 of the first display with the button on.
static func _goal_box(cap: String, w: float) -> Panel:
	const PAD := 12.0
	var s := Game.state
	var need := DraftCaps.goal(cap)
	var got: Array = need.filter(func(n): return s.items.has(n) or DraftCaps.pantry(s).has(n))
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", Tok.box(Tok.PARCH_WINDOW, 14, 3, Tok.GOLD, 8, 3, Color(0, 0, 0, 0.45)))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.set_meta("cmp", "ability:goal")
	var head := Tok.label("Display together for Gold", 13, Tok.PARCH_NOTE, 900)
	head.position = Vector2(PAD, PAD - 4)
	p.add_child(head)
	var num := Tok.label("%d / %d" % [got.size(), need.size()], 13, Tok.PARCH_INK, 900)
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	num.position = Vector2(PAD, PAD - 4)
	num.size = Vector2(w - 2 * PAD, 0)
	num.set_meta("cmp", "ability:goal:count")
	p.add_child(num)
	var step := (w - 2 * PAD) / need.size()
	var px := minf(30.0, step - 3)
	var y := PAD + 20
	for i in need.size():
		var ic := Tok.icon(Data.t("ITEM_EMOJI")[need[i]], px)
		ic.position = Vector2(PAD + i * step + (step - px) / 2, y)
		p.add_child(ic)
		if got.has(need[i]):
			var tk := Tok.tick(Color.WHITE, 13, Tok.OK)
			tk.position = Vector2(px - 9, px - 9)
			ic.add_child(tk)
		else:
			ic.modulate.a = 0.4
	y += px + 8
	var tl := Tok.label("%s The first time with its button on, the display scores x2." % Data.t("DRAFT_CAPS")[cap].gold, 13, Tok.PARCH_TEXT, 700)
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tl.position = Vector2(PAD, y)
	tl.size = Vector2(w - 2 * PAD, EffectText.text_h(tl.text, w - 2 * PAD, 13, 0))
	p.add_child(tl)
	var rt := EffectText.of(tl)
	p.size = Vector2(w, y + rt.size.y + PAD - 2)
	rt.resized.connect(func(): p.size.y = maxf(p.size.y, rt.position.y + rt.size.y + PAD - 2))
	return p


static func _box_one(cap: String, kind: String, w: float) -> Panel:
	const PAD := 12.0
	const D := 40.0
	const HEAD := 26.0
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", Tok.box(Tok.PARCH_WINDOW, 14, 3, Tok.GOLD, 8, 3, Color(0, 0, 0, 0.45)))  # parchment (the user, 2026-12-19)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.set_meta("cmp", "ability:box:" + kind)
	var head := Tok.label("Passive Ability" if kind == "always" else "Active Ability", 13, Tok.PARCH_NOTE, 900)
	head.position = Vector2(PAD, PAD - 4)
	head.size = Vector2(0, 20)
	head.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(head)
	if kind == "always":  # always on: ∞ after the title, big enough to read
		var inf := Tok.icon("♾️", 20)
		inf.position = Vector2(PAD + head.get_minimum_size().x + 6, PAD - 4)
		inf.set_meta("cmp", "ability:always")
		p.add_child(inf)
	if kind == "button":  # what it costs: its 3 elements in a row after the title
		var hx := PAD + head.get_minimum_size().x + 6
		for su in DraftPay.cap_suits(Game.state, cap):
			var ic := Tok.icon("suitdisc:" + su, 20)
			ic.position = Vector2(hx, PAD - 4)
			ic.set_meta("cmp", "ability:cost")
			p.add_child(ic)
			hx += 22
	var y := PAD + HEAD
	var tw := w - 2 * PAD - D - 10
	var ab := DraftCaps.ability_now(Game.state, cap, kind)
	var d := disc(cap, kind, D)
	d.position = Vector2(PAD, y)
	p.add_child(d)
	var nl := Tok.label(ab[0], 17, Tok.PARCH_INK, 900)
	nl.position = Vector2(PAD + D + 10, y)
	p.add_child(nl)
	var tl := Tok.label(ab[1], 14, Tok.PARCH_TEXT, 700)
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tl.position = Vector2(nl.position.x, y + 22)
	var more: String = EffectText.extra(cap, kind, 22)
	var th := tl.get_theme_font("font").get_multiline_string_size(ab[1], HORIZONTAL_ALIGNMENT_LEFT, tw, 14).y + (26.0 if more != "" else 0.0)
	tl.size = Vector2(tw, th)
	p.add_child(tl)
	var rt := EffectText.of(tl, more)
	y += maxf(D, 22 + th)
	p.size = Vector2(w, y + PAD)
	rt.resized.connect(func():  # bold words and icons can wrap a line longer than measured (the user, 2026-12-20: it ran out of the box)
		p.size.y = maxf(p.size.y, rt.position.y + rt.size.y + PAD))
	return p


## One effect, on its own (a tap on its icon on the mat; the user, 2026-12-16:
## the effect, never the whole card): the icon big, the name, what it does.
## A tap anywhere closes it.
static func pop(icon: String, text: String, more := "") -> Control:
	const W := 280.0
	const D := 76.0
	const PAD := 16.0
	var app := App.current
	var at := text.find(": ")
	var nm := text.left(at) if at > 0 else ""
	var what := text.substr(at + 2) if at > 0 else text
	var top := Control.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	top.set_meta("cmp", "ability:pop")
	var dim := ColorRect.new()
	dim.name = "Dim"  # Back taps it
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	top.add_child(dim)
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", Tok.box(NAVY, 16, 3, Tok.GOLD, 10, 4, Color(0, 0, 0, 0.5)))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(p)
	var c := MatChips._icon_circle(icon, NAVY, Tok.GOLD, 2.0)
	c.scale = Vector2.ONE * D / c.size.x
	c.position = Vector2((W - D) / 2, PAD)
	Juice._ignore_mouse(c)
	p.add_child(c)
	var y := PAD + D + 8
	if nm != "":
		var nl := Tok.label(nm, 20, Tok.GOLD_BRIGHT, 900)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.position = Vector2(PAD, y)
		nl.size = Vector2(W - 2 * PAD, 28)
		p.add_child(nl)
		y += 30
	var tl := Tok.label(what, 15, Color.WHITE, 700)
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var th := EffectText.text_h(what, W - 2 * PAD, 15, 0) + (28.0 if more != "" else 0.0)
	tl.position = Vector2(PAD, y)
	tl.size = Vector2(W - 2 * PAD, th)
	p.add_child(tl)
	EffectText.of(tl, more)
	p.size = Vector2(W, y + th + PAD)
	p.position = (app.size - p.size) / 2 - Vector2(0, HubBar.H / 2)
	app.add_child(top)
	top.gui_input.connect(func(ev): if Tap.tap(ev): top.queue_free())
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.mouse_filter = Control.MOUSE_FILTER_STOP
	Juice.pop_in(p, dim)
	return top


## A Draft & Craft capstone's ability kind, popped (pop()).
static func pop_kind(cap: String, kind: String) -> Control:
	var ab := DraftCaps.ability_now(Game.state, cap, kind)
	if kind == "always" and not DraftCaps.core(Game.state).is_empty():  # powered: what it does now
		ab[1] = "\n".join(DraftCaps.core_lines(DraftCaps.core(Game.state), Game.state))
	return pop(icon_key(cap, kind), "%s: %s" % ab, EffectText.extra(cap, kind, 22))
