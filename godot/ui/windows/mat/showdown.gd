## Draft & Craft's showdown (the user, 2026-12-16/17; MECHANICS.md "F11"): the player's display
## committed, the station's header, display and meter come down from above and push the player's
## meter and display down; both counted at once on two full-width meters, the station's combo
## icons over its meter, the player's under theirs; then the player's pushes it back up. finished(won) once the higher score shows (a tie is the player's).
## The station's side is a second DisplayMatScreen (rival), hidden, its mat and meter lent here.
class_name Showdown
extends Control

signal finished(won: bool)
signal tick  # both counts' beats, together

const SLIDE := 0.45
const GAP := 4.0
const HOLD := 1.1  # the result, a moment, before the rewards
## The arena split (the user, 2026-12-18): their half red on top, the player's blue below, a plate each, the scores and VS between.
const PLATE := 48.0
const S_H := 38.0
const TRAY := 36.0  # each side's combo icons' band
const BADGE_ROOM := 10.0  # under the player's page: its badges peek out
const RED := Color("#c0392b")
const BLUE := Color("#2471c8")

var foe: Dictionary
var _mat: DisplayMatScreen
var _rival: DisplayMatScreen
var _moved: Array = []  # [node, parent, position, scale, size]: the player's, put back after
var _done := [false, false]  # the station's count, the player's
var _from: Array  # the player's meter's position and size, its mat's position, its tray's top: before
var _lay: Dictionary  # where each part ends up (_ready)
var _trays: Array  # their tray, the player's
var _band: Control
var _theirs: Control
var _rq: QuarkMeter
var _mine: Control
var _qm: QuarkMeter
var _bg: ColorRect
var _red: ColorRect
var _seam: ColorRect
var _scores: Control
var _you: Control
var _nums: Array = []  # the station's big score, the player's
var _backs: Array = []  # a pill behind each meter, its side's colour
var _hid: Array = []  # the player's nodes hidden here, shown again after


static func play(app: App, station: Dictionary, done: Callable) -> Showdown:
	var s := Showdown.new()
	s.foe = station
	s._mat = app.panel_node
	s.size = app.size
	s.mouse_filter = MOUSE_FILTER_STOP
	s.set_meta("cmp", "showdown")
	s.finished.connect(func(won: bool): done.call(won))
	app.hub.greyed = true
	app.hub._build()
	app.add_child(s)
	return s


func _ready() -> void:
	var w := size.x
	var hub_top := size.y  # the hub under the showdown, covered: its room is the displays' (the user, 2026-12-18: never shrink them unless they can't fit)
	var bg := ColorRect.new()
	bg.color = Color("#16324f")  # muted halves (the user, 2026-12-18)
	bg.size = size
	bg.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(bg)
	_red = ColorRect.new()
	_red.color = Color("#3f2030")
	_red.size = Vector2(size.x, 0)
	_red.mouse_filter = MOUSE_FILTER_IGNORE
	bg.add_child(_red)
	_seam = ColorRect.new()
	_seam.color = Tok.GOLD
	_seam.size = Vector2(size.x, 4)
	_seam.mouse_filter = MOUSE_FILTER_IGNORE
	bg.add_child(_seam)
	for c in [RED, BLUE]:
		var b := Panel.new()
		b.add_theme_stylebox_override("panel", Tok.box(c.darkened(0.45), 999, 2, c.lightened(0.2)))
		b.mouse_filter = MOUSE_FILTER_IGNORE
		bg.add_child(b)
		_backs.append(b)
	_mat.playing = true
	var qm := _mat._qm
	var mine := _lend(_mat, qm.position.y + qm.size.y + 2, _mat._page.position.y + _mat._page.size.y, true)
	_keep(qm)
	qm.reparent(self)
	# The station's side, drawn by its own mat (rival mode), browsing so no hand is drawn there.
	_rival = DisplayMatScreen.make()
	_rival.rival = foe
	_rival.browsing = true
	add_child(_rival)
	_rival.size = size
	_rival.playing = true
	var rq := _rival._tally
	var theirs := _lend(_rival, _rival._qm.position.y + _rival._qm.size.y + 2, _rival._page.position.y + _rival._page.size.y, false)
	rq.reparent(self)
	rq.bare = false
	_rival.visible = false
	_rival.count.showdown = true
	for c: Control in _rival._mat_nodes.values() + _rival._chip_nodes.values():  # its display comes in whole
		c.modulate.a = 1.0
	# Its combo icons go in its tray, under its page (mirrored: the user, 2026-12-17); nothing else on its foot.
	var page_top := _rival._page.position.y  # in the holder now
	var t_chips: Array = theirs.get_children().filter(func(c): return c.position.y < page_top - 1)
	for c: Control in theirs.get_children():
		if not c in t_chips:
			c.visible = c == _rival._page  # no challenge icon on its foot (the user, 2026-12-17)
	_ghost_badges(theirs, page_top + _rival._page.size.y)
	for c in mine.get_children() + t_chips:
		if (c is Label and c.text.begins_with("Three cards")) or str(c.get_meta("cmp", "")).begins_with("mat:capstone"):
			if c.visible and c.get_parent() == mine:
				_hid.append(c)
			c.visible = false  # the plates and trays say it
	t_chips = t_chips.filter(func(c): return c.visible)
	var m_chips: Array = mine.get_children().filter(func(c): return c.visible and c.position.y < _mat._page.position.y - 1)
	var m_tray0 := qm.position.y + qm.size.y + 2  # where the player's combo icons were
	# Every showdown laid out alike (the user, 2026-12-18): fixed slots from the screen's size alone; only the
	# displays' scale changes with their size; combo icons, capstone icons and badges in one row per tray.
	var H := QuarkMeter.H
	var mw := w - 2 * _mat.side
	var plate_y := _mat.top + 4
	var you_y := hub_top - PLATE - 8
	var sc_y := roundf((you_y - BADGE_ROOM - S_H + plate_y + PLATE) / 2)  # the scores: the two mats' slots alike
	_lay = {"plate": plate_y, "sc": sc_y, "rq": sc_y - GAP - H, "tt": sc_y - 2 * GAP - H - TRAY,
		"qm": sc_y + S_H + GAP, "mt": sc_y + S_H + 2 * GAP + H}
	_lay.pt = _fit(_rival._page, theirs, plate_y + PLATE + GAP, _lay.tt - GAP, true)
	_lay.pm = _fit(_mat._page, mine, _lay.mt + TRAY + GAP, you_y - BADGE_ROOM, false)
	theirs.scale = Vector2.ONE * _lay.pt[1]
	var ghost: Dictionary = foe.get("ghost", {})
	var their_key: String = Data.t("ITEM_EMOJI").get(ghost.get("cap", ""), "👻") if foe.has("ghost") else Catalog.station(foe.station).emoji
	_band = _plate(their_key, str(foe.get("nick", Catalog.station(foe.station).name)), RED, w)
	add_child(_band)
	_you = _plate(Data.t("ITEM_EMOJI").get(str(Game.state.get("draft", {}).get("cap", "")), "🔬"), "You", BLUE, w)
	_you.position.y = you_y
	add_child(_you)
	_trays = [_tray_row(t_chips, w), _tray_row(m_chips, w)]
	var tiers := Orders.tiers(Orders.check_round(Game.state))
	rq.size = Vector2(mw, H)
	rq.position.x = _mat.side
	for m: QuarkMeter in [rq, qm]:  # the two alike (the user, 2026-12-17)
		m.show_icon(true)
		m.total_label().visible = false  # the big scores say it
	rq.show_score(0, tiers)
	_theirs = theirs
	_rq = rq
	_mine = mine
	_qm = qm
	_from = [qm.position, qm.size, mine.position, m_tray0]
	_scores = _score_row(w)
	add_child(_scores)
	_push(0.0)
	bg.modulate.a = 0
	_you.modulate.a = 0
	var t := SLIDE * 2 if Juice.on() else 0.0
	var tw := create_tween()
	tw.tween_property(bg, "modulate:a", 1.0, t * 0.3)
	tw.parallel().tween_property(_you, "modulate:a", 1.0, t * 0.3).set_delay(t * 0.7)
	tw.parallel().tween_method(_push, 0.0, 1.0, t).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func(): qm.show_score(qm._score, tiers))  # laid out at its new width
	tw.tween_callback(_count)
	_bg = bg


## Where a display's holder goes so its page fills the slot top..bottom (shrunk only when taller), centred
## across; up: against the slot's foot (their side, toward the middle), else its top. [position, scale]
func _fit(page: Control, _h: Control, top: float, bottom: float, up: bool) -> Array:
	var k := minf(1.0, minf((bottom - top) / page.size.y, (size.x - 2 * _mat.side) / page.size.x))
	var x := (size.x - page.size.x * k) / 2 - page.position.x * k
	var y := bottom - (page.position.y + page.size.y) * k if up else top - page.position.y * k
	return [Vector2(x, y), k]


## A side's tray: a darker band edge to edge (the user, 2026-12-18), its combo icons, capstone icons and
## badges in one line, left to right, shrunk together when they don't fit.
func _tray_row(chips: Array, w: float) -> Control:
	var slot := Control.new()
	slot.mouse_filter = MOUSE_FILTER_IGNORE
	slot.size = Vector2(w, TRAY)
	slot.set_meta("cmp", "showdown:tray")
	add_child(slot)
	var band := Panel.new()
	band.add_theme_stylebox_override("panel", Tok.box(Color(0, 0, 0, 0.28), 0))
	band.mouse_filter = MOUSE_FILTER_IGNORE
	band.size = slot.size
	slot.add_child(band)
	var line := Control.new()
	line.mouse_filter = MOUSE_FILTER_IGNORE
	slot.add_child(line)
	var first := func(c: Control) -> int: return 0 if str(c.get_meta("cmp", "")).begins_with("mat:ability") or c.has_meta("cap") else 1
	chips.sort_custom(func(a: Control, b: Control) -> bool:
		if first.call(a) != first.call(b):
			return first.call(a) < first.call(b)
		return a.position.y < b.position.y - 2 or (absf(a.position.y - b.position.y) <= 2 and a.position.x < b.position.x))
	var hmax := 1.0
	for c: Control in chips:
		hmax = maxf(hmax, c.size.y * c.scale.y)
	var x := 0.0
	for c: Control in chips:
		c.reparent(line, false)
		var sz := c.size * c.scale
		c.position = Vector2(x, (hmax - sz.y) / 2)
		x += sz.x + 6
	var k := minf(1.0, minf((w - 2 * _mat.side) / maxf(1.0, x - 6), (TRAY - 6) / hmax))
	line.scale = Vector2.ONE * k
	line.position = Vector2(_mat.side, (TRAY - hmax * k) / 2)
	return slot


## A ghost's badges as they were that round, peeking out from under its page's bottom right corner:
## the player's own (DisplayMatScreen._place_badges), mirrored (the user, 2026-12-18).
func _ghost_badges(theirs: Control, foot: float) -> void:
	var held: Array = foe.get("ghost", {}).get("b", [])
	var page := _rival._page
	var C := DisplayMatScreen.CAP_PX
	var k := C / 27.0
	var right := page.position.x + page.size.x - 10 + 3 * k
	for i in held.size():
		var b := BadgeView.make(str(held[i]), C)
		Juice._ignore_mouse(b)
		b.position = Vector2(right - C - i * C, foot - C * 0.25 + 6 * k)
		b.set_meta("cmp", "ghostbadge:" + str(held[i]))
		theirs.add_child(b)
		theirs.move_child(b, page.get_index())


## The station's side comes down from above; where it meets the player's meter it pushes it,
## and the player's mat under it, down with it (p: 0 to 1; back up the same way).
func _push(p: float) -> void:
	var H := QuarkMeter.H
	var q0: float = _from[0].y
	var q1: float = _lay.qm
	var bottom := lerpf(0.0, _lay.sc + S_H, p)  # the scores' foot
	var d: float = bottom - _lay.sc - S_H  # their side: all of it, rigid
	var qy := maxf(q0, bottom + GAP)
	var f := (qy - q0) / maxf(1.0, q1 - q0)
	_qm.position = Vector2(lerpf(_from[0].x, _mat.side, f), qy)
	_qm.size = _from[1].lerp(Vector2(size.x - 2 * _mat.side, H), f)
	_mine.position = _from[2].lerp(_lay.pm[0], f)
	_mine.scale = Vector2.ONE * lerpf(1.0, _lay.pm[1], f)
	_trays[1].position.y = lerpf(_from[3], _lay.mt, f)
	_scores.position.y = _lay.sc + d
	_rq.position.y = _lay.rq + d
	_trays[0].position.y = _lay.tt + d
	_theirs.position = _lay.pt[0] + Vector2(0, d)
	_band.position.y = _lay.plate + d
	var seam := maxf(0.0, bottom - S_H / 2)
	_red.size.y = seam
	_seam.position.y = seam - 2
	for i in 2:
		var m: QuarkMeter = [_rq, _qm][i]
		_backs[i].position = m.position - Vector2(6, 3)
		_backs[i].size = m.size + Vector2(12, 6)


func _process(_d: float) -> void:
	if _nums.size() == 2:
		_nums[0].text = Util.thousands(int(_rq._score))
		_nums[1].text = Util.thousands(int(_qm._score))


## A side's plate: its picture in a gold ring, its name on a pill of its colour.
func _plate(key: String, text: String, col: Color, w: float) -> Control:
	var c := Control.new()
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.size = Vector2(w, PLATE)
	var px := Tok.fit_px(text, Tok.font(900), 22, w - PLATE - 120)
	var tw := Tok.font(900).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var pill_w := tw + 34 + PLATE * 0.5
	var x := (w - PLATE - pill_w + PLATE * 0.5) / 2
	var pill := Panel.new()
	pill.add_theme_stylebox_override("panel", Tok.box(col, 999, 3, Tok.GOLD, 4, 2, Color(0, 0, 0, 0.4)))
	pill.position = Vector2(x + PLATE * 0.5, 7)
	pill.size = Vector2(pill_w, PLATE - 14)
	c.add_child(pill)
	var l := Tok.label(text, px, Color.WHITE, 900)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = Vector2(PLATE * 0.5 + 14, 0)
	l.size = Vector2(tw + 4, pill.size.y)
	pill.add_child(l)
	var ring := Panel.new()
	ring.add_theme_stylebox_override("panel", Tok.box(col.darkened(0.35), 999, 4, Tok.GOLD, 4, 2, Color(0, 0, 0, 0.4)))
	ring.position = Vector2(x, 0)
	ring.size = Vector2(PLATE, PLATE)
	ring.set_meta("cmp", "showdown:ring")
	c.add_child(ring)
	var ic := Tok.icon(key, PLATE - 16)
	ic.position = Vector2(8, 8)
	ring.add_child(ic)
	Juice._ignore_mouse(c)
	return c


## Their score (red), VS, the player's (blue), big, on the seam.
func _score_row(w: float) -> Control:
	var c := Control.new()
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.size = Vector2(w, S_H)
	var vs := 50.0
	var pw := (w - 2 * _mat.side - vs - 8) / 2
	for i in 2:
		var col: Color = [RED, BLUE][i]
		var pill := Panel.new()
		pill.add_theme_stylebox_override("panel", Tok.box(col, 999, 3, col.lightened(0.35), 4, 3, Color(0, 0, 0, 0.45)))
		pill.size = Vector2(pw, S_H)
		pill.position.x = _mat.side if i == 0 else w - _mat.side - pw
		c.add_child(pill)
		var n := Tok.label("0", 28, Color.WHITE, 900)
		n.add_theme_color_override("font_outline_color", col.darkened(0.5))
		n.add_theme_constant_override("outline_size", 6)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		n.size = pill.size
		n.set_meta("cmp", "showdown:score%d" % i)
		pill.add_child(n)
		_nums.append(n)
	var v := Panel.new()
	v.add_theme_stylebox_override("panel", Tok.box(Color("#7a4a1c"), 999, 4, Tok.GOLD, 6, 3, Color(0, 0, 0, 0.5)))
	v.size = Vector2(vs, vs)
	v.position = Vector2((w - vs) / 2, (S_H - vs) / 2)
	c.add_child(v)
	var t := Tok.label("VS", 21, Tok.GLOW, 900)
	t.add_theme_color_override("font_outline_color", Color("#3a2008"))
	t.add_theme_constant_override("outline_size", 6)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.size = v.size
	v.add_child(t)
	return c


## Both counted at once, beat for beat (the user, 2026-12-17); the station's sounds wait while the player's play.
func _count() -> void:
	_rival.count.quiet_until = MatCount.all_beats(Game.state, Game.ctx).size()  # its sounds once the player's beats are done
	var t := Timer.new()
	t.wait_time = 0.22
	t.timeout.connect(tick.emit)
	add_child(t)
	t.start()
	for c in [_rival.count, _mat.count]:
		c.clock = self
	_rival.count.play_lock_in(func(): _end(0))
	_mat.count.play_lock_in(func(): _end(1))


func _end(i: int) -> void:
	_done[i] = true
	if _done.has(false):
		return
	for c in [_rival.count, _mat.count]:
		c.clock = null
	var mine: float = Game.mat_score().total
	var won := mine >= float(foe.score)
	MatCount.bounce(_nums[1 if won else 0], 1.6)
	Sfx.play("total")
	for m in [_rival._tally if won else _mat._qm, _band if won else _you, _nums[0 if won else 1].get_parent()]:
		m.modulate.a = 0.45
	var ring: Control = (_you if won else _band).get_children().filter(func(n): return n.get_meta("cmp", "") == "showdown:ring")[0]
	var crown := Tok.icon("👑", 34)
	crown.position = Vector2((PLATE - 34) / 2, -24)
	crown.rotation = -0.25
	ring.add_child(crown)
	Juice.pop_in(crown)
	await get_tree().create_timer(HOLD * 0.5 if Juice.on() else 0.0).timeout
	await _winner(_mat._page if won else _rival._page, "You Win!" if won else str(foe.get("nick", Draft.short(foe.station))) + " Wins!")
	if Juice.on():  # the player's mat pushes the station's back up, home again
		for m in [_rival._tally, _mat._qm]:
			m.modulate.a = 1.0
		var tw := create_tween()
		tw.tween_method(_push, 1.0, 0.0, SLIDE * 2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(_bg, "modulate:a", 0.0, 0.15)
		await tw.finished
	_mat._qm.total_label().visible = true
	for n in _hid:
		if is_instance_valid(n):
			n.visible = true
	_put_back()
	if App.current:
		App.current.hub.greyed = false
		App.current.hub._build()
	finished.emit(won)
	queue_free()


## "Winner" over the display that scored higher; OK goes on (the user, 2026-12-17).
func _winner(over: Control, text: String) -> void:
	var r := Rect2(over.global_position - global_position, over.size * over.get_global_transform().get_scale())
	var box := Panel.new()
	box.add_theme_stylebox_override("panel", Tok.box(Color("#122e3c"), 16, 3, Tok.GOLD, 10, 4, Color(0, 0, 0, 0.5)))
	box.size = Vector2(minf(260, size.x - 40), 70 + RoundButton.D / 2)
	box.position = (r.get_center() - box.size / 2).round()
	box.set_meta("cmp", "showdown:winner")
	add_child(box)
	var t := Tok.label(text, 28, Tok.GLOW, 900)
	t.add_theme_color_override("font_shadow_color", Color.BLACK)
	t.add_theme_constant_override("shadow_offset_y", 3)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.size = Vector2(box.size.x, 40)
	t.position.y = 14
	box.add_child(t)
	var ok := RoundButton.make("OK", Color("#1f7a45"), RoundButton.D)
	ok.name = "Close"  # Android's Back presses it
	ok.set_meta("cmp", "showdown:ok")
	ok.position = Vector2((box.size.x - ok.size.x) / 2, box.size.y - ok.size.y / 2 - 6)
	box.add_child(ok)
	Juice.pop_in(box)
	Sfx.play("chime")
	await ok.pressed
	remove_child(box)
	box.queue_free()


## The nodes of a mat's display (its combo chips to its page's foot, under its meter), into a
## holder here where they are on screen; the player's are kept to be put back.
func _lend(m: DisplayMatScreen, y0: float, y1: float, keep: bool) -> Control:
	var h := Control.new()
	h.mouse_filter = MOUSE_FILTER_IGNORE
	h.position = m._body.global_position + Vector2(0, y0) - global_position
	h.size = Vector2(m.size.x, y1 - y0)
	add_child(h)
	for n in m._body.get_children():
		if n is Control and n.visible and n.position.y >= y0 - 2 and n.position.y < y1 and n != m._qm and n.get_meta("cmp", "") != "mat:suits":
			if keep:
				_keep(n)
			n.reparent(h)
	return h


func _keep(n: Control) -> void:
	_moved.append([n, n.get_parent(), n.position, n.scale, n.size])


func _put_back() -> void:
	for e in _moved:
		var n: Control = e[0]
		if not is_instance_valid(n) or not is_instance_valid(e[1]):
			continue
		n.reparent(e[1], false)
		n.position = e[2]
		n.scale = e[3]
		n.size = e[4]
	_moved.clear()
