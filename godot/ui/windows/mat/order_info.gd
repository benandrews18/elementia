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
	return "%s: %s" % [title_of(o), line_of(o)]


## The pill's words: "REQUEST ×2", "RESTRICTION −25%", "RULE".
static func pill_text(o: Dictionary) -> String:
	if Orders.is_rule(o):
		return "Changes the scoring"
	if is_request(o):
		return "×%s Quarks" % Util.js_str(Data.t("ORDER_REQUEST_MULT"))
	return "Broken: −%d%% Quarks" % roundi((1.0 - float(Data.t("ORDER_RESTRICT_MULT"))) * 100)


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
	var inner := w - 60
	win.size.x = w  # first: the title fits this width
	win.fit_title = true
	# One layout for every challenge (the user, 2026-12-19): its badge over the banner's left end, its name on the
	# banner, one short line, an example on the mat's felt, the effect's pill; OK and Reroll on the bottom edge.
	win.title = Draft.short(_ask.station) if o == null else name_of(o)
	for n in ["Desc", "Atom", "Rest", "Rule"]:
		get_node("Window/" + n).visible = false
	for c in _made:
		if is_instance_valid(c):
			c.queue_free()
	_made.clear()
	var y := 64.0 + win.extra_height
	if o != null:
		var line := Tok.label("Win a medal at the final check." if grand else line_of(o), 16, Tok.PARCH_INK, 800)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.position = Vector2(24, y)
		line.size = Vector2(w - 48, 0)
		line.set_meta("cmp", "order:line")
		_add(line)
		y += line.get_minimum_size().y + 10
		var ex := _example(o)
		var pieces: Array = ex[0]
		var fh := 0.0
		for pc: Control in pieces:
			fh = maxf(fh, pc.size.y)
		fh += 24
		var felt := Panel.new()
		felt.add_theme_stylebox_override("panel", Tok.box(FELT, 12, 2, FELT_LINE))
		felt.position = Vector2(30, y)
		felt.size = Vector2(inner, fh)
		felt.mouse_filter = MOUSE_FILTER_IGNORE
		felt.set_meta("cmp", "order:example")
		_add(felt)
		var gap := 10.0
		var total: float = pieces.reduce(func(a, pc): return a + pc.size.x + gap, -gap)
		var cx := (inner - total) / 2
		for pc: Control in pieces:
			pc.position = Vector2(cx, (fh - pc.size.y) / 2)
			felt.add_child(pc)
			cx += pc.size.x + gap
		if ex[1]:  # a request met: the tick, on the felt's corner, clear of the example
			var mark: Control = Tok.tick(Color.WHITE, 30, Tok.OK)
			mark.position = Vector2(inner - 20, fh - 22)
			felt.add_child(mark)
		y += fh + 12
		if not grand:
			if is_instance_valid(_pill):
				_pill.queue_free()
			_pill = _make_pill(o)
			_pill.position = Vector2((w - _pill.size.x) / 2, y)
			win.add_child(_pill)
			y += _pill.size.y + 12
	var h := y + RoundButton.D / 2 + 6
	win.size = Vector2(w, h)
	win.position = Vector2((size.x - w) / 2, maxf(40, (size.y - HubBar.H - h) / 2))
	var clock: Control = $Window/Clock
	for c in clock.get_children():
		c.queue_free()
	clock.visible = o == null or not Data.icons.has("chal:" + o.id)  # the Grand Exhibition: the round's clock
	clock.add_child(_clock(Draft.number(int(Game.state.visits)) if Draft.on(Game.state) else int(o.round) if o != null else 0))
	if o != null and Data.icons.has("chal:" + o.id):
		var badge := Tok.icon("chal:" + o.id, 74)
		badge.position = Vector2(-16, -24)
		badge.set_meta("cmp", "order:badge")
		_add(badge)
	_place_buttons(o, o != null and not grand and rival == null)  # a station's challenge is its own


const FELT := Color("#cda874")  # the Display Mat's felt (the results' best display too)
const FELT_LINE := Color("#a67c4a")
const KIND_COLOR := {"request": Color("#2e9a52"), "restriction": Color("#e0782a"), "rule": Color("#8a5ce0")}
const S := 58.0  # an example's piece
var _made: Array = []


func _add(c: Control) -> void:
	$Window.add_child(c)
	_made.append(c)


## A challenge's name (the banner) and its line, from CHALLENGE_TEXT / STATION_RULES (the user, 2026-12-19).
static func name_of(o: Dictionary) -> String:
	if o.id == "grand":
		return "Grand Exhibition!"
	if Orders.is_rule(o):
		return Data.t("STATION_RULES")[o.id].name
	return Data.t("CHALLENGE_TEXT")[o.id][0]


static func line_of(o: Dictionary) -> String:
	if Orders.is_rule(o):
		var t: String = Data.t("STATION_RULES")[o.id].text
		var of := str(o.get("of", "organic|reactive" if o.id == "keepOffGrass" else "metal"))
		return t % " and ".join(Array(of.split("|")).map(_suit_word)) if t.contains("%s") else t
	var t: String = Data.t("CHALLENGE_TEXT")[o.id][1]
	if not t.contains("%s"):
		return t
	if o.id in ["suitSet", "drought", "doubleDrought"]:
		return t % " or ".join(Array(String(o.p).split("|")).map(_suit_word))
	return t % String(o.p).trim_prefix("The ")


## The example: only what the challenge is about (the user, 2026-12-19): suit discs, station icons, slots or a
## plain card; what's not allowed crossed out, what a rule does tagged. [pieces, a tick (a request met)].
func _example(o: Dictionary) -> Array:
	var p = o.p
	var st := func(name, px := S): return _piece(Catalog.station(name).emoji, px)
	var disc := func(su, banned := false): return _piece("suitdisc:" + su, S, banned)
	match o.id:
		"grand": return [[_medals()], false]
		"stationWeek": return [[st.call(p), st.call(p), st.call(p)], true]
		"collector": return [[_plain("Apple", ""), _plain("Banana", "")], true]  # the Fruits collection (the user, 2026-12-19)
		"fullRecipe":  # the card = its whole recipe (the user: Glass, Wire and Battery)
			var e = Catalog.entry("Light Bulb")
			var out: Array = [_plain("Light Bulb", ""), _text("=")]
			for r in e.reqs:
				out.append(_piece(Data.t("ITEM_EMOJI").get(r.name if r is Dictionary else r, ""), S * 0.75))
			return [out, true]
		"suitSet": return [[disc.call(p), disc.call(p), disc.call(p)], true]
		"commonThread": return [[_thread_trees()], true]
		"rainbow": return [Data.t("ELEMENT_SUIT_LABEL").keys().map(func(su): return disc.call(su)), true]
		"grandTour": return [Data.t("STATION_BY_NAME").keys().slice(0, int(Data.t("ORDER_GRAND_TOUR_STATIONS"))).map(func(n): return st.call(n, 42.0)), true]
		"drought": return [[disc.call(p, true)], false]
		"doubleDrought": return [Array(String(p).split("|")).map(func(su): return disc.call(su, true)), false]
		"closedStation": return [[_piece(Catalog.station(p).emoji, S, true)], false]
		"trendShift": return [[_piece(Catalog.station(p).emoji), _piece(Catalog.station(p).emoji), _piece(Catalog.station(p).emoji, S, true)], false]  # 2 fine, a 3rd not
		"spreadOut": return [[_text("4"), _piece("🏠", S, true)], false]
		"shortTable": return [[_slot("card"), _slot("card"), _slot("card"), _slot("open")], true]
		"thinStock":  # 3 tier 1 cards fine, a 4th not
			var t1: Array = Data.t("MAT_CARDS").filter(Mat.is_tier1).slice(0, 4).map(func(c): return c.name)
			return [[_plain(t1[0], ""), _plain(t1[1], ""), _plain(t1[2], ""), _plain(t1[3], "", "", true)], false]
		"freshFaces": return [[_wrap(Tok.loop_arrow(Tok.PARCH_INK, S * 0.8)), _text("≤ ½")], false]
		"flood":  # colour and station combos gone; a shared part's still counts
			return [[disc.call("organic", true), _piece(Catalog.station("The Ocean").emoji, S, true), _shared("Wire")], false]
		"shortCircuit": return [[_hand()], false]
		"cropRotation":
			return [["organic", "reactive", "earth"].map(func(su): return _tagged(disc.call(su), "+1")), false]
		"caveIn": return [[_slot("open"), _slot("open"), _slot("blocked"), _slot("blocked")], false]
		"lowBranches": return [[_plain(_tier3(), "½", "20+")], false]
		"dayOld": return [[_piece("🕒", S), _plain("Banana Bread", "0")], false]
		"keepOffGrass": return [Array(str(o.get("of", "organic|reactive")).split("|")).map(func(su): return _tagged(disc.call(su), "½")), false]
		"eclipse": return [[_tagged(disc.call(o.get("of", "metal")), "0")], false]
	return [[], false]


static func _tier3() -> String:
	return Data.t("MAT_CARDS").filter(func(c): return c.tier == "CREATION")[0].name


func _piece(key: String, px := S, banned := false) -> Control:
	var c := Control.new()
	c.size = Vector2(px, px)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	var ic := Tok.icon(key, px * 0.86)
	ic.position = Vector2(px * 0.07, px * 0.07)
	c.add_child(ic)
	if banned:  # not allowed: the no-entry sign over it
		c.add_child(Tok.icon("🚫", px))
	return c


func _wrap(n: Control) -> Control:
	var c := Control.new()
	c.size = Vector2(S, S)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	n.position = (c.size - n.size) / 2
	c.add_child(n)
	return c


func _text(t: String) -> Control:
	var l := Tok.label(t, 26, Tok.PARCH_INK, 900)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size = Vector2(maxf(S * 0.7, l.get_minimum_size().x), S)
	return l


## What a rule does to a piece: a purple tag on its corner ("½", "0", "+1").
func _tagged(c: Control, tag: String) -> Control:
	if tag == "":
		return c
	var t := Tok.label(tag, 15, Color.WHITE, 900)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.add_theme_stylebox_override("normal", Tok.box(KIND_COLOR.rule, 12, 2, Color.WHITE))
	t.size = Vector2(maxf(26, t.get_minimum_size().x + 8), 24)
	t.position = Vector2(c.size.x - t.size.x + 10, -8)
	c.add_child(t)
	return c


## A plain card: its picture, nothing else; under it a number ("20+": the user, 2026-12-19).
func _plain(name: String, tag: String, under := "", banned := false) -> Control:
	var c := Panel.new()
	c.add_theme_stylebox_override("panel", Tok.box(Tok.PARCHMENT, 8, 2, Color("#2a1f14")))
	c.size = Vector2(S, S * 1.2)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	var ic := Tok.icon(Data.t("ITEM_EMOJI").get(name, ""), S * 0.74)
	ic.position = Vector2(S * 0.13, S * 0.23)
	c.add_child(ic)
	if banned:
		var no := Tok.icon("🚫", S * 0.9)
		no.position = Vector2(S * 0.05, S * 0.15)
		c.add_child(no)
	if under != "":
		var l := Tok.label(under, 15, Tok.PARCH_INK, 900)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(0, c.size.y + 2)
		l.size = Vector2(S, 18)
		c.add_child(l)
		var box := Control.new()  # its height with the number under it
		box.size = Vector2(S, c.size.y + 20)
		box.mouse_filter = MOUSE_FILTER_IGNORE
		box.add_child(c)
		return _tagged(box, tag)
	return _tagged(c, tag)


## A part shared by cards: its picture in a gold ring, a tick on it.
func _shared(name: String) -> Control:
	var c := Panel.new()
	c.add_theme_stylebox_override("panel", Tok.box(Color(Tok.GOLD, 0.25), S / 2, 3, Tok.GOLD))
	c.size = Vector2(S, S)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	var ic := Tok.icon(Data.t("ITEM_EMOJI").get(name, ""), S * 0.62)
	ic.position = Vector2(S * 0.19, S * 0.19)
	c.add_child(ic)
	var t := Tok.tick(Color.WHITE, 22, Tok.OK)
	t.position = Vector2(S - 16, -6)
	c.add_child(t)
	return c


## A hand of 4 card backs fanned, 2 of them crossed out (Short Circuit's discards).
func _hand() -> Control:
	var c := Control.new()
	c.size = Vector2(S * 3.2, S * 1.3)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	for i in 4:
		var k := _slot("gone" if i >= 2 else "card")
		k.pivot_offset = Vector2(k.size.x / 2, k.size.y)
		k.rotation = deg_to_rad((i - 1.5) * 9)
		k.position = Vector2(S * 0.35 + i * S * 0.62, S * 0.12 + absf(i - 1.5) * 4)
		c.add_child(k)
	return c


## A mat or hand slot: "open", "blocked" (no-entry), "card" (a card's back) or "gone" (a card crossed out).
func _slot(kind: String) -> Control:
	var c := Panel.new()
	var open := kind == "open"
	c.add_theme_stylebox_override("panel", Tok.box(Color(1, 1, 1, 0.3) if open else Color("#3a6fb0") if kind in ["card", "gone"] else Color(0.25, 0.18, 0.1, 0.55),
		8, 2, Color(0, 0, 0, 0.3) if open or kind == "blocked" else Color.WHITE))
	c.size = Vector2(S * 0.8, S * 1.1)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	if kind == "blocked":  # Cave-In: a rock card, as on the mat
		return DisplayMatScreen.rock_card(Rect2(Vector2.ZERO, Vector2(S * 0.8, S * 1.1)))
	if kind == "gone":
		var no := Tok.icon("🚫", S * 0.6)
		no.position = Vector2(S * 0.1, S * 0.25)
		c.add_child(no)
	return c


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
	var p := Tok.label(pill_text(o), 15, Color.WHITE, 900)
	p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sb := Tok.box(KIND_COLOR[Orders.KINDS[o.id][0]], 15, 2.5, Tok.GOLD, 4, 2, Color(0, 0, 0, 0.3))  # request green, restriction orange, rule purple
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	p.add_theme_stylebox_override("normal", sb)
	p.size = p.get_minimum_size()
	p.set_meta("cmp", "order:pill")
	return p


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
