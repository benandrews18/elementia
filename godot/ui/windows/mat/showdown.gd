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
const GAP := 6.0
const HOLD := 1.1  # the result, a moment, before the rewards

var foe: Dictionary
var _mat: DisplayMatScreen
var _rival: DisplayMatScreen
var _moved: Array = []  # [node, parent, position, scale, size]: the player's, put back after
var _done := [false, false]  # the station's count, the player's
var _k := 1.0  # the mats' scale, side by side
var _from: Array  # the player's meter's position and size, its mat's position: before
var _to: Array  # and after
var _band: Control
var _theirs: Control
var _rq: QuarkMeter
var _mine: Control
var _qm: QuarkMeter
var _bg: ColorRect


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
	var hub_top := size.y - HubBar.H
	var bg := ColorRect.new()
	bg.color = (_mat.get_node("Bg") as ColorRect).color
	bg.size = size
	bg.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(bg)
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
	# Its combo icons under its page, over its meter (mirrored: the user, 2026-12-17).
	var page_top := _rival._page.position.y  # in the holder now
	var chips: Array = theirs.get_children().filter(func(c): return c.position.y < page_top - 1)
	var foot := 0.0
	for c: Control in theirs.get_children():
		if not c in chips:
			c.visible = c == _rival._page  # no challenge icon on its foot (the user, 2026-12-17)
			c.position.y -= page_top
			if c.visible:
				foot = maxf(foot, c.position.y + c.size.y)
	for c: Control in chips:
		c.position.y += foot + 2
	_ghost_badges(theirs, foot)
	theirs.size.y = foot + 2 + page_top
	# Where it all goes, top down: the header, their mat, their meter, the player's meter, the player's mat.
	var band_h := _mat.top + 52.0
	_band = MatChoice.station_head(Rect2(0, _mat.top, w, band_h - _mat.top), w, band_h, foe.station, foe if foe.has("ghost") else {})
	add_child(_band)
	var H := QuarkMeter.H
	_k = minf(1.0, (hub_top - band_h - 4 * GAP - 2 * H - 2) / (theirs.size.y + mine.size.y))
	var mw := w - 2 * _mat.side
	var tiers := Orders.tiers(Orders.check_round(Game.state))
	rq.size = Vector2(mw, H)
	rq.position.x = _mat.side
	for m: QuarkMeter in [rq, qm]:  # the two alike (the user, 2026-12-17)
		m.show_icon(true)
	rq.show_score(0, tiers)
	theirs.scale = Vector2.ONE * _k
	theirs.position.x = w * (1 - _k) / 2
	_theirs = theirs
	_rq = rq
	_mine = mine
	_qm = qm
	_from = [qm.position, qm.size, mine.position]
	var q1 := band_h + GAP + theirs.size.y * _k + GAP + H + GAP
	_to = [Vector2(_mat.side, q1), Vector2(mw, H), Vector2(w * (1 - _k) / 2, q1 + H + 2)]
	_push(0.0)
	bg.modulate.a = 0
	var t := SLIDE * 2 if Juice.on() else 0.0
	var tw := create_tween()
	tw.tween_property(bg, "modulate:a", 1.0, t * 0.3)
	tw.parallel().tween_method(_push, 0.0, 1.0, t).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func(): qm.show_score(qm._score, tiers))  # laid out at its new width
	tw.tween_callback(_count)
	_bg = bg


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
	var q1: float = _to[0].y
	var bottom := lerpf(0.0, q1 - GAP, p)  # the station's meter's foot
	var qy := maxf(q0, bottom + GAP)
	var f := (qy - q0) / maxf(1.0, q1 - q0)
	_qm.position = Vector2(lerpf(_from[0].x, _to[0].x, f), qy)
	_qm.size = _from[1].lerp(_to[1], f)
	_mine.position = _from[2].lerp(_to[2], f)
	_mine.scale = Vector2.ONE * lerpf(1.0, _k, f)
	_rq.position.y = bottom - H
	_theirs.position.y = _rq.position.y - GAP - _theirs.size.y * _k
	_band.position.y = _theirs.position.y - GAP - _band.size.y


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
	var win: QuarkMeter = _mat._qm if won else _rival._tally
	MatCount.bounce(win.total_label(), 1.6)
	Sfx.play("total")
	for m in [_rival._tally if won else _mat._qm]:
		m.modulate.a = 0.45
	await get_tree().create_timer(HOLD * 0.5 if Juice.on() else 0.0).timeout
	await _winner(_mine if won else _theirs, "You Win!" if won else str(foe.get("nick", Draft.short(foe.station))) + " Wins!")
	if Juice.on():  # the player's mat pushes the station's back up, home again
		for m in [_rival._tally, _mat._qm]:
			m.modulate.a = 1.0
		var tw := create_tween()
		tw.tween_method(_push, 1.0, 0.0, SLIDE * 2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(_bg, "modulate:a", 0.0, 0.15)
		await tw.finished
	_put_back()
	if App.current:
		App.current.hub.greyed = false
		App.current.hub._build()
	finished.emit(won)
	queue_free()


## "Winner" over the display that scored higher; OK goes on (the user, 2026-12-17).
func _winner(over: Control, text: String) -> void:
	var r := Rect2(over.position, over.size * over.scale)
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
