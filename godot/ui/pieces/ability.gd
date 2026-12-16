## A Draft & Craft capstone's two abilities (the user, 2026-12-15): each an icon in
## a gold ring on navy (always-on: its station's icon; the button: the capstone's
## own picture) and its name. A row adds "?" (a tap says what it does); the box
## (the choice screen's, the full card's) says it under the name.
class_name Ability

const NAVY := Color("#122e3c")  # the map's station discs
const KINDS := ["always", "button"]


static func has(cap: String) -> bool:
	return Draft.on(Game.state) and Data.t("DRAFT_CAPS").has(cap)


static func icon_key(cap: String, kind: String) -> String:
	return Catalog.station(Catalog.entry(cap).station).emoji if kind == "always" else Data.t("ITEM_EMOJI")[cap]


## The icon in its ring, px across.
static func disc(cap: String, kind: String, px: float) -> Control:
	var c := MatChips._icon_circle(icon_key(cap, kind), NAVY, Tok.GOLD, 2.0)
	c.scale = Vector2.ONE * px / c.size.x
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## One ability: icon, name, "?" (the "?" rides the name's right end, so a
## floored font never runs into it). A tap shows what it does.
static func row(cap: String, kind: String, h: float, ink: Color) -> Control:
	var ab := DraftCaps.ability(cap, kind)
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


## Both rows, w wide: side by side when they fit, else one under the other.
static func rows(cap: String, w: float, h: float, ink: Color) -> Control:
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var a := row(cap, "always", h, ink)
	var b := row(cap, "button", h, ink)
	box.add_child(a)
	box.add_child(b)
	if a.size.x + 24 + b.size.x <= w:
		b.position.x = maxf(w / 2, a.size.x + 24)
		box.size = Vector2(w, h)
	else:
		b.position.y = h + 6
		box.size = Vector2(w, 2 * h + 6)
	return box


## Both, with what they do: a navy window with a gold rim, w wide.
static func box(cap: String, w: float) -> Panel:
	const PAD := 12.0
	const D := 40.0
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", Tok.box(NAVY, 14, 3, Tok.GOLD))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.set_meta("cmp", "ability:box")
	var y := PAD
	var tw := w - 2 * PAD - D - 10
	for kind in KINDS:
		var ab := DraftCaps.ability(cap, kind)
		var d := disc(cap, kind, D)
		d.position = Vector2(PAD, y)
		p.add_child(d)
		var nl := Tok.label(ab[0], 17, Tok.GOLD_BRIGHT, 900)
		nl.position = Vector2(PAD + D + 10, y)
		p.add_child(nl)
		var tl := Tok.label(ab[1], 14, Color.WHITE, 700)
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tl.position = Vector2(nl.position.x, y + 22)
		var more: String = EffectText.extra(cap, kind, 22)
		var th := tl.get_theme_font("font").get_multiline_string_size(ab[1], HORIZONTAL_ALIGNMENT_LEFT, tw, 14).y + (26.0 if more != "" else 0.0)
		tl.size = Vector2(tw, th)
		p.add_child(tl)
		EffectText.of(tl, more)
		y += maxf(D, 22 + th) + 12
	p.size = Vector2(w, y - 12 + PAD)
	return p
