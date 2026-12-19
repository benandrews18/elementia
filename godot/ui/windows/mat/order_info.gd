## The challenge window (openOrderInfo(), #comboInfoOverlay): the round
## clock on its top-left corner, what it asks in plain words on the banner
## (TITLES: "3 Ocean Cards", "No Organic Cards"; always one line), the rule
## in big icons, Reroll (one Unknown Element for another challenge) beside
## OK, and a pill on the bottom edge: "REQUEST ×2" or "RESTRICTION −25%"
## (the user, 2026-11-26). Also the
## challenge's line on the shutter (orderShutterLine()). Names and wording
## live here: Orders holds only the rules.
class_name OrderInfo
extends Control

## The banner: what the challenge asks, in plain words ("%s": the station
## or suit names). The user, 2026-11-21: a title that says the ask itself.
const TITLES := {
	"stationWeek": "3 %s Cards", "collector": "Complete a Collection", "fullRecipe": "A Card and Its Whole Recipe",
	"suitSet": "3 %s Cards", "commonThread": "3 Cards Sharing a Part", "drought": "No %s Cards",
	"closedStation": "No %s Cards", "freshFaces": "Mostly New Cards", "shortTable": "Leave 1 Slot Empty",
	"rainbow": "All 4 Suits", "grandTour": "5 Stations",
	"thinStock": "3 or Fewer Tier I Cards", "trendShift": "No %s Combo", "doubleDrought": "No %s Cards",
	"spreadOut": "No 4 Cards From One Station",
}
const ICON := 52.0  # the rule's icons (the user: large and clear)


## The banner's title for o.
static func title_of(o: Dictionary) -> String:
	if o.id == "grand":
		return "Grand Exhibition!"
	if Orders.is_rule(o):  # a station's rule: its name (STATION_RULES)
		return Data.t("STATION_RULES")[o.id].name
	var t: String = TITLES[o.id]
	if not t.contains("%s"):
		return t
	var p: String = o.p
	if o.id in ["suitSet", "drought", "doubleDrought"]:
		return t % " or ".join(Array(p.split("|")).map(_suit_word))
	return t % p.trim_prefix("The ")


static func is_request(o: Dictionary) -> bool:
	return o.id != "grand" and Orders.KINDS[o.id][0] == "request"


static func _suit_word(su: String) -> String:
	return String(Data.t("ELEMENT_SUIT_LABEL")[su]).capitalize()


## What a station's rule does, in words.
static func rule_text(o: Dictionary) -> String:
	var t: String = Data.t("STATION_RULES")[o.id].text
	return "%s: %s" % [title_of(o), t % _suit_word(o.of) if t.contains("%s") else t]


## The pill's words: "REQUEST ×2", "RESTRICTION −25%", "STATION RULE".
static func pill_text(o: Dictionary) -> String:
	if Orders.is_rule(o):
		return "STATION RULE"
	if is_request(o):
		return "REQUEST ×" + Util.js_str(Data.t("ORDER_REQUEST_MULT"))
	return "RESTRICTION −%d%%" % roundi((1.0 - float(Data.t("ORDER_RESTRICT_MULT"))) * 100)


static func mult_label(o: Dictionary) -> String:
	if o.id == "grand":
		return Util.thousands(int(Orders.medals()[0]))
	return "×" + Util.js_str(Data.t("ORDER_REQUEST_MULT") if is_request(o) else Data.t("ORDER_RESTRICT_MULT"))


## orderShutterLine()
static func shutter_line(o) -> String:
	if o == null:
		return ""
	if o.id == "grand":
		return "Grand Exhibition: win a medal!"
	if Orders.is_rule(o):
		return rule_text(o)
	return "%s: %s (%s)" % ["Request" if is_request(o) else "Restriction", title_of(o), mult_label(o)]


## The layout is ui/windows/mat/order_info.tscn (the window, the text's style,
## the swap and OK buttons); this fills in the challenge.
const SCENE := "res://ui/windows/mat/order_info.tscn"


## ask: {station, order} of one to face next, not chosen yet: Back, or Go (the user, 2026-12-14).
static func open(on: Control, ask := {}) -> OrderInfo:
	var w: OrderInfo = Tok.make(SCENE)
	w._ask = ask
	w.size = on.size
	on.add_child(w)
	return w


signal go


## Closed: shrinks and flies to the challenge's icon on the mat, where a tap opens it
## again (the user, 2026-12-17); else just gone.
func _away() -> void:
	if is_queued_for_deletion() or has_meta("away"):
		return
	var m = App.current.panel_node if App.current else null
	var chip: Control = m._chip_nodes.get("order") if _ask.is_empty() and m is DisplayMatScreen else null
	if not Juice.on() or not is_instance_valid(chip) or not chip.is_visible_in_tree():
		queue_free()
		return
	set_meta("away", true)
	mouse_filter = MOUSE_FILTER_IGNORE
	$Dim.mouse_filter = MOUSE_FILTER_IGNORE
	var win: Control = $Window
	var k := chip.size.x * chip.get_global_transform().get_scale().x / win.size.x
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property($Dim, "modulate:a", 0.0, 0.3)
	tw.tween_property(win, "scale", Vector2.ONE * k, 0.35)
	tw.tween_property(win, "global_position", chip.get_global_rect().get_center() - win.size * k / 2, 0.35)
	tw.tween_property(win, "modulate:a", 0.3, 0.35)
	tw.chain().tween_callback(func():
		MatCount.bounce(chip)
		queue_free())

var _ask := {}
var _can_swap := false
var _pill: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var tap := func(ev): return Tap.tap(ev)
	$Dim.gui_input.connect(func(ev): if tap.call(ev): _away())
	Tok.grow_hit($Window/Close, 12)
	$Window/Close.gui_input.connect(func(ev): if tap.call(ev): _away())
	# OK round on the window's bottom edge, Reroll a smaller round one beside
	# it: ↻ round the "?" square it costs, its word under (the user, 2026-12-10).
	$Window/OK.visible = false
	$Window/Swap.visible = false
	var ok := RoundButton.make("OK" if _ask.is_empty() else "Go", Color("#1f7a45"), RoundButton.D)
	ok.name = "RoundOK"
	ok.set_meta("cmp", "order:ok")
	ok.pressed.connect(func():
		_away()
		go.emit())
	$Window.add_child(ok)
	if not _ask.is_empty():
		var back := RoundButton.make("Back", Color("#8a5ce0"), SWAP_D)
		back.name = "RoundBack"
		back.set_meta("cmp", "order:back")
		back.pressed.connect(queue_free)
		$Window.add_child(back)
	var sw := reroll_button(LockInReward.unknown_square(SWAP_D * 0.3))
	sw.name = "RoundSwap"
	sw.set_meta("cmp", "order:reroll")
	sw.pressed.connect(func(): if _can_swap and Game.reroll_order(): _build())
	$Window.add_child(sw)
	_build()


const SWAP_D := 58.0


## The small round Reroll: an arrow round its price (Draft & Craft's cards have it too).
static func reroll_button(sq: Control = null) -> RoundButton:
	var sw := RoundButton.make("", Color("#8a5ce0"), SWAP_D)
	var a := 0.78 if sq else 0.5  # without a picture in it: a smaller arrow, the word under it, both inside (the user, 2026-12-18)
	var arrow := Tok.loop_arrow(Color.WHITE, SWAP_D * a, true)
	arrow.position = Vector2(SWAP_D * (1 - a) / 2, SWAP_D * (0.02 if sq else 0.13))
	sw.add_child(arrow)
	if sq:
		sq.position = Vector2(SWAP_D * 0.5 - sq.size.x / 2, SWAP_D * 0.41 - sq.size.y / 2)
		sq.mouse_filter = MOUSE_FILTER_IGNORE
		sw.add_child(sq)
	var word := Tok.label("Reroll", 11 if sq else 10, Color.WHITE, 900)
	word.add_theme_color_override("font_shadow_color", Color.BLACK)
	word.add_theme_constant_override("shadow_offset_y", 1)
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word.position = Vector2(0, SWAP_D * (0.66 if sq else 0.6))
	word.size = Vector2(SWAP_D, 14)
	word.mouse_filter = MOUSE_FILTER_IGNORE
	sw.add_child(word)
	return sw


func _build() -> void:
	var o = Orders.current(Game.state) if _ask.is_empty() else _ask.order
	var rival = DraftStations.rival(Game.state, int(Game.state.visits)) if _ask.is_empty() else _ask
	if o == null and rival == null:
		queue_free()
		return
	var grand: bool = o != null and o.id == "grand"
	var win: ParchmentWindow = $Window
	var w := minf(420, size.x - 40)
	var inner := w - 2 * 38
	win.size.x = w  # first: the title fits this width
	win.fit_title = true
	win.title = Draft.short(_ask.station) if not _ask.is_empty() else "Station Challenge" if rival != null else title_of(o)
	var text := "Win a medal at the final check"  # the Grand Exhibition's (the user, 2026-11-29); a challenge's: its pill
	var d: Label = $Window/Desc
	d.remove_theme_font_size_override("font_size")
	var ruled: bool = o != null and Orders.is_rule(o)
	if rival != null:  # Draft & Craft: the challenge, big, under the banner (the user, 2026-12-10)
		text = "" if o == null else rule_text(o) if ruled else title_of(o)
		d.add_theme_font_size_override("font_size", 18 if ruled else 26)
	elif ruled:  # a station rule with no display to beat (a Ghost Race's): its name on the banner, what it does here
		text = rule_text(o).trim_prefix(title_of(o) + ": ")
		d.add_theme_font_size_override("font_size", 18)
	d.visible = grand or ((rival != null or ruled) and text != "")
	var f := d.get_theme_font("font")
	var px := d.get_theme_font_size("font_size")
	d.text = text.replace("⚛", "")
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var lines := f.get_multiline_string_size(d.text + "  ", HORIZONTAL_ALIGNMENT_LEFT, inner - 24, px).y / f.get_height(px)
	var dh := roundf(lines) * px * 1.5 if d.visible else 0.0
	d.size = Vector2(inner, dh)
	d.position = Vector2(38, 59 + win.extra_height)
	var rule: Control = $Window/Rule
	for c in rule.get_children():
		c.queue_free()
	rule.size = Vector2.ZERO
	if o != null:
		_rule(o, rule)
	rule.position = Vector2(38 + (inner - rule.size.x) / 2, d.position.y + dh + 6 + 4)
	var by := rule.position.y + rule.size.y + 12 + 18
	if o == null:  # no rule under the text
		by -= 26
	var h := by + 26 + RoundButton.D / 2  # the pill where the buttons were; they ride the bottom edge
	win.size = Vector2(w, h)
	win.position = Vector2((size.x - w) / 2, maxf(40, (size.y - HubBar.H - h) / 2))
	_place_atom(text, grand, inner, dh)
	if is_instance_valid(_pill):
		_pill.queue_free()
	if o != null and not grand:
		_pill = _make_pill(o)
		_pill.position = Vector2((w - _pill.size.x) / 2, by)
		win.add_child(_pill)
	var clock: Control = $Window/Clock
	for c in clock.get_children():
		c.queue_free()
	clock.visible = rival == null or o == null  # a station's: the challenge's icon in its place
	clock.add_child(_clock(Draft.number(int(Game.state.visits)) if Draft.on(Game.state) else int(o.round)))
	if has_node("Window/Badge"):
		$Window/Badge.free()
	if rival != null and o != null:  # the challenge's round icon on the banner's left end
		_put_badge(o)
	_place_buttons(o, o != null and not grand and rival == null)  # a station's challenge is its own


## The multiplier's atom, after the text (a Noto image: not in Nunito),
## when it all fits on one line.
func _place_atom(text: String, grand: bool, inner: float, dh: float) -> void:
	var d: Label = $Window/Desc
	var f := d.get_theme_font("font")
	var px := d.get_theme_font_size("font_size")
	var atom: Control = $Window/Atom
	var rest: Label = $Window/Rest
	var tw := f.get_string_size(d.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	atom.visible = grand and text.contains("⚛") and tw < inner - 20
	rest.visible = false
	if atom.visible:
		var mx := f.get_string_size(text.get_slice("⚛", 0), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var after := f.get_string_size(text.get_slice("⚛", 1), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		d.text = text.get_slice("⚛", 0)
		d.autowrap_mode = TextServer.AUTOWRAP_OFF
		var x0 := 38 + (inner - (mx + 18 + after)) / 2
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		d.position.x = x0
		atom.position = Vector2(x0 + mx + 1, d.position.y + (dh - 16) / 2)
		if after > 0:
			rest.visible = true
			rest.text = text.get_slice("⚛", 1)
			rest.position = Vector2(x0 + mx + 18, d.position.y)
			rest.size = Vector2(after + 4, dh)
		d.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


## The challenge's round icon on the banner's left end.
func _put_badge(o: Dictionary) -> void:
	var win: ParchmentWindow = $Window
	win._fit()
	var bn: Control = win.get_node("Banner")
	var key := MatChips.glyph_of(o)
	var badge := Panel.new()
	badge.name = "Badge"
	badge.mouse_filter = MOUSE_FILTER_IGNORE
	const BD := 62.0
	badge.add_theme_stylebox_override("panel", Tok.box(Tok.CREAM, BD / 2, 3, Tok.GOLD, 0, 2, Color(0, 0, 0, 0.4)))
	badge.size = Vector2(BD, BD)
	badge.position = Vector2(bn.position.x - BD * 0.55, bn.position.y + (bn.size.y - BD) / 2)
	var gi := Tok.icon("suitdisc:" + o.p if key.begins_with("suit:") else key, BD * 0.7)
	gi.position = Vector2(BD * 0.15, BD * 0.15)
	badge.add_child(gi)
	win.add_child(badge)


## OK on the middle of the bottom edge, Reroll beside it (not for the Grand Exhibition or a station).
func _place_buttons(o, swaps: bool) -> void:
	var win: ParchmentWindow = $Window
	var ok: Control = $Window/RoundOK
	ok.position = Vector2((win.size.x - ok.size.x) / 2, win.size.y - ok.size.y / 2 - 10)
	if has_node("Window/RoundBack"):
		var back: Control = $Window/RoundBack
		back.position = Vector2(ok.position.x - back.size.x - 8, ok.position.y + ok.size.y - back.size.y)
	var sw: RoundButton = $Window/RoundSwap
	sw.visible = swaps
	_can_swap = sw.visible and Util.get_or(Game.state, "emptyElements", 0) > 0 and not Game.ctx.lockInCommitted \
		and Orders.draw(Game.state, int(o.round), o) != null
	sw.disabled = not _can_swap
	sw.modulate.a = 1.0 if _can_swap else 0.55
	sw.position = Vector2(ok.position.x + ok.size.x + 8, ok.position.y + ok.size.y - sw.size.y)


## The pill on the window's bottom edge: green for a request, red for a
## restriction.
func _make_pill(o: Dictionary) -> Label:
	var p := Tok.label(pill_text(o), 13, Color.WHITE, 900)
	var sb := Tok.box(Tok.OK if is_request(o) else Tok.GOLD if Orders.is_rule(o) else Tok.BAD, 14, 2, Tok.PARCH_INK, 3, 2, Color(0, 0, 0, 0.35))
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	p.add_theme_stylebox_override("normal", sb)
	p.size = p.get_minimum_size()
	p.set_meta("cmp", "order:pill")
	return p


## .ord-rule: the rule in big icons and figures (ICON), 12px apart.
func _rule(o: Dictionary, row: Control) -> void:
	var parts: Array[Control] = []
	var p = o.p
	var I := ICON
	var st := func(): return Tok.icon(Catalog.station(p).emoji, I)
	var txt := func(t: String): return Tok.label(t, I * 0.85, Tok.PARCH_INK, 900)
	var no := func(c: Control) -> Control:  # the red cross-out on top of what's restricted (the user, 2026-11-23)
		var x := Tok.icon("🚫", I)
		x.mouse_filter = MOUSE_FILTER_IGNORE
		c.add_child(x)
		x.set_anchors_and_offsets_preset(PRESET_FULL_RECT)  # follows the icon's size, set below
		return c
	if Orders.is_rule(o):
		parts = [st.call()]  # the station whose rule it is
	match o.id:
		"grand": parts = [_medals()]
		"eclipse": parts.append(no.call(_suit(o.of)))
		"stationWeek": parts = [txt.call("3+"), st.call()]
		"collector": parts = [Tok.star(Tok.GOLD, I), Tok.tick(Tok.OK, I * 0.9)]
		"fullRecipe": parts = [Tok.icon("🧩", I), txt.call("×2")]
		"suitSet": parts = [txt.call("3+"), _suit(p)]
		"commonThread": parts = [_thread_trees()]
		"rainbow":
			for su in Data.t("ELEMENT_SUIT_LABEL"):
				parts.append(_suit(su))
		"grandTour": parts = [txt.call("%d+" % int(Data.t("ORDER_GRAND_TOUR_STATIONS"))), Tok.icon("🗺️", I)]
		"drought": parts = [no.call(_suit(p))]
		"closedStation": parts = [no.call(st.call())]
		"freshFaces": parts = [Tok.loop_arrow(Tok.PARCH_INK, I * 0.9), txt.call("≤ ½")]
		"shortTable": parts = [Tok.icon("⬜", I), txt.call("1+")]
		"thinStock": parts = [txt.call("I ≤ 3")]
		"trendShift": parts = [txt.call("3+"), no.call(st.call())]
		"doubleDrought":
			for su in String(p).split("|"):
				parts.append(no.call(_suit(su)))
		"spreadOut": parts = [txt.call("4+"), no.call(Tok.icon("🏠", I))]
	var rh := I * 1.2
	var x := 0.0
	for c in parts:
		var sz := Vector2(Tok.font(900).get_string_size(c.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(round(I * 0.85))).x, rh) if c is Label else c.size
		if c is TextureRect:
			sz = Vector2(I, I)
		c.size = sz
		c.position = Vector2(x, (rh - sz.y) / 2)
		row.add_child(c)
		x += sz.x + 12
	row.size = Vector2(x - 12, rh)


## The Grand Exhibition's rule: Bronze, Silver and Gold, each its medal
## over its score.
static func _medals() -> Control:
	const COL := 84.0
	var c := Control.new()
	c.mouse_filter = MOUSE_FILTER_IGNORE
	var m: Array = Orders.medals()
	for i in 3:
		var ic := Tok.icon(Orders.MEDALS[i + 1], 46)
		ic.position = Vector2(i * COL + (COL - 46) / 2, 0)
		c.add_child(ic)
		var l := Tok.label(Util.thousands(int(m[i])), 17, Tok.PARCH_INK, 900)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(i * COL, 48)
		l.size = Vector2(COL, 22)
		c.add_child(l)
	c.size = Vector2(3 * COL, 72)
	return c


## Cards Sharing a Part (the user, 2026-12-10: items, not shapes): three
## little recipe trees, each a card over two of its parts, Wire (ringed in
## gold) in all three; it moves about: a match, not a position.
const THREAD := [["Clock", "Battery"], ["Light Bulb", "Glass"], ["Computer", "Plastic"]]
static func _thread_trees() -> Control:
	const TW := 78.0  # one tree's width
	const H := 92.0
	var c := Control.new()
	c.size = Vector2(TW * 3 + 16, H)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	var em: Dictionary = Data.t("ITEM_EMOJI")
	var at := []
	for t in 3:
		var x0 := t * (TW + 8)
		var top := Vector2(x0 + TW / 2, 20)
		var kids := [Vector2(x0 + TW * 0.25, H - 18), Vector2(x0 + TW * 0.75, H - 18)]
		var wire_left := t == 1
		at.append([top, kids])
		var parts := [[THREAD[t][0], top, 40.0, false],
			["Wire", kids[0] if wire_left else kids[1], 32.0, true],
			[THREAD[t][1], kids[1] if wire_left else kids[0], 30.0, false]]
		for p in parts:
			if p[3]:  # the shared part: a gold ring behind it
				var ring := Panel.new()
				ring.add_theme_stylebox_override("panel", Tok.box(Color(Tok.GOLD, 0.25), 19, 2.5, Tok.GOLD))
				ring.size = Vector2(38, 38)
				ring.position = p[1] - ring.size / 2
				ring.mouse_filter = MOUSE_FILTER_IGNORE
				c.add_child(ring)
			var ic := Tok.icon(em.get(p[0], "?"), p[2])
			ic.position = p[1] - Vector2(p[2], p[2]) / 2
			c.add_child(ic)
	c.draw.connect(func():
		for a in at:
			for k in a[1]:
				c.draw_line(a[0], k, Tok.PARCH_NOTE, 2.5, true))
	return c


## .ord-suit: a circle in the suit's colour with its white icon.
func _suit(su: String) -> Control:
	var c := Panel.new()
	var d := ICON * 1.1
	c.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	c.size = Vector2(d, d)
	c.add_child(Tok.icon("suitdisc:" + su, d))
	return c


## roundClockSVG(): a cream clock face with ticks and the round number.
static func _clock(n: int) -> Control:
	var c := Control.new()
	c.size = Vector2(58, 58)
	c.draw.connect(func():
		var k := 58.0 / 60.0
		var o := Vector2(30, 30) * k
		c.draw_circle(o + Vector2(0, 2), 28 * k, Color(0, 0, 0, 0.3))
		c.draw_circle(o, 28 * k, Tok.IVORY)
		c.draw_arc(o, 28 * k, 0, TAU, 48, Tok.BRONZE, 3 * k, true)
		for i in 12:
			var a := i * PI / 6
			var r1 := (22.0 if i % 3 else 19.0) * k
			var dir := Vector2(sin(a), -cos(a))
			c.draw_line(o + dir * r1, o + dir * 25.5 * k, Tok.PARCH_TEXT, 2 * k, true))
	var l := Tok.label(str(n), 21, Tok.PARCH_INK, 900)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size = c.size
	c.add_child(l)
	return c
