## Draft & Craft's showdown (the user, 2026-12-16; MECHANICS.md "F11"): the player's display,
## committed, slides down over the hand; the station's header and its empty mat come down from
## above, its cards in from the right; both counted at once, a Quark Meter each between them
## (the station's left). finished(won) once the higher score shows (a tie is the player's).
## The station's side is a second DisplayMatScreen (rival), hidden, its mat and meter lent here.
class_name Showdown
extends Control

signal finished(won: bool)

const SLIDE := 0.45
const GAP := 6.0
const HOLD := 1.1  # the result, a moment, before the rewards

var foe: Dictionary
var _mat: DisplayMatScreen
var _rival: DisplayMatScreen
var _moved: Array = []  # [node, parent, position, scale, size]: the player's, put back after
var _done := [false, false]  # the station's count, the player's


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
	# Where it all goes: the header, their mat, the meters, the player's mat just over the hub.
	var band_h := _mat.top + 52.0
	var band := MatChoice.station_head(Rect2(0, _mat.top, w, band_h - _mat.top), w, band_h, foe.station)
	add_child(band)
	var k := minf(1.0, (hub_top - band_h - QuarkMeter.H - 4 * GAP) / (theirs.size.y + mine.size.y))
	var their_to := Vector2(w * (1 - k) / 2, band_h + GAP)
	var mine_to := Vector2(w * (1 - k) / 2, hub_top - GAP - mine.size.y * k)
	var meters_y := (their_to.y + theirs.size.y * k + mine_to.y) / 2 - QuarkMeter.H / 2
	var mw := (w - 3 * _mat.side) / 2
	var tiers := Orders.tiers(Orders.check_round(Game.state))
	rq.size = Vector2(mw, QuarkMeter.H)
	rq.show_score(0, tiers)
	# In: the dark over the hand, the player's mat down; then the station's from above.
	bg.modulate.a = 0
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var t := SLIDE if Juice.on() else 0.0
	tw.tween_property(bg, "modulate:a", 1.0, t * 0.6)
	tw.tween_property(mine, "position", mine_to, t)
	tw.tween_property(mine, "scale", Vector2.ONE * k, t)
	tw.tween_property(qm, "position", Vector2(_mat.side * 2 + mw, meters_y), t)
	tw.tween_property(qm, "size", Vector2(mw, QuarkMeter.H), t)
	theirs.scale = Vector2.ONE * k
	theirs.position = Vector2(their_to.x, -theirs.size.y * k - band_h)
	band.position.y = -band_h
	rq.position = Vector2(_mat.side, -QuarkMeter.H - 10)
	tw.tween_property(band, "position:y", 0.0, t).set_delay(t * 0.7)
	tw.tween_property(theirs, "position", their_to, t).set_delay(t * 0.7)
	tw.tween_property(rq, "position:y", meters_y, t).set_delay(t * 0.7)
	tw.chain().tween_callback(func(): qm.show_score(qm._score, tiers))  # laid out at its new width
	tw.chain().tween_callback(_count)


## Both counted: the station's first brings its cards in, then they go beat for beat; its
## sounds wait while the player's play.
func _count() -> void:
	_rival.count.quiet = true
	_rival.count.showdown = true
	_rival.count.play_lock_in(func(): _end(0))
	await get_tree().create_timer((0.5 + _rival._mat_nodes.size() * 0.09) if Juice.on() else 0.0).timeout
	if not is_instance_valid(_mat):
		return
	_mat.count.play_lock_in(func():
		_rival.count.quiet = false
		_end(1))


func _end(i: int) -> void:
	_done[i] = true
	if _done.has(false):
		return
	var mine: float = Game.mat_score().total
	var won := mine >= float(foe.score)
	var win: QuarkMeter = _mat._qm if won else _rival._tally
	MatCount.bounce(win.total_label(), 1.6)
	Sfx.play("total")
	for m in [_rival._tally if won else _mat._qm]:
		m.modulate.a = 0.45
	await get_tree().create_timer(HOLD if Juice.on() else 0.0).timeout
	_put_back()
	if App.current:
		App.current.hub.greyed = false
		App.current.hub._build()
	finished.emit(won)
	queue_free()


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
