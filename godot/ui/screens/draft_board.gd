## Draft & Craft's board (the user, 2026-12-11): the run's total Quarks round
## the map like a crib board: up the left side, across the top, down the
## right, then back along the bottom and up the middle. A station stands at
## each stop (DraftPath.STATIONS), empty till it's beaten: one in the middle of
## every turn, the left's and the right's at the same heights (the user,
## 2026-12-13); DraftPath.board_at() says
## how far along the run is. After a challenge its score pours out of the
## Quark Meter at the top into the track (_pour()), a station just beaten first
## flipping over to its icon; then it closes by itself (the user,
## 2026-12-12). Between the stops are the reward nodes (DraftPath.new_nodes()): each
## a plain circle that lights as the Quarks pass; what it gave is shown once the
## score is in (CardPrize). The hub's Map only shows it. Its bottom bar is
## Draft & Craft's own (the user, 2026-12-13).
## The layout is ui/screens/draft_board.tscn (the map, the plaque); the track
## and its stations are laid out here for the screen's size.
class_name DraftBoard
extends Control

const SCENE := "res://ui/screens/draft_board.tscn"
const RIM := preload("res://assets/ui/clock_rim.webp")
const STOP := 54.0  # a station on the track
const END := 72.0  # the Grand Exhibition's
const NODE := 24.0  # a reward between two stations: a circle, not what it gives (the user, 2026-12-13)
const HOLES := 9  # peg holes from a stop to the next: the nodes on the 3rd and 6th
const DROPS := 16  # Quarks flying from the meter
const HOLD := 0.7  # once it's all in, before it closes
const HOLD_DUE := 1.1  # a station reached: its firework seen, then the stations to choose from
const FLIP := 0.44
const LANE := 12.0  # a Ghost Race's two tracks: each this far from the middle (the user, 2026-12-18: two clear paths)

## The track: the brass, the groove in it, the Quarks filling it.
@export var edge := Color("#4a2a08")
@export var brass := Color("#d8952b")
@export var groove := Color("#0c2029")
@export var fill := Color("#ffb31f")
@export var shine := Color("#ffe9a3")
@export var ghost_fill := Color("#4f9dff")  # a Ghost Race's other bar (MECHANICS.md "F12")

var at := 0.0  # along the board: 0 the start, 1 the first station, ...
var _free := -1.0  # a solo run's total on the board, past `at` (a station it stops at): faded there
var total := 0.0
var score := {}  # a challenge's to pour in: {from, to: along the board, was: the total before, q, tiers, due: a station's or the finish is reached, beat: the stop just beaten (-1: none), wait: closed by a tap, not by itself (a screenshot), nodes: the reward nodes passed}
var done: Callable
var _pts := PackedVector2Array()
var _len := PackedFloat32Array()  # how far along each point is
var _legs := PackedFloat32Array()  # how far along each stop is
var _hub: HubBar
var _tween: Tween
var _meter: QuarkMeter
var _stops: Array[Control] = []
var _nodes: Array[Control] = []
var _new: Array = []  # the nodes passed now, their cards not opened yet
var _popped := {}
var _collecting := false
var _ended := false
var _choosing := false  # the next station
var _face_down := -1  # the stop just beaten, empty till it flips over
var _k := 1.0  # a tablet's bigger
var ghost := -1.0  # the ghost's bar, along the board as `at` (-1: no ghost)
var _ghost_from := -1.0
var _ghost_to := -1.0


## The board as it is, over everything; score: poured in first. then: called once it's closed.
static func show_on(app: App, pour := {}, then := Callable()) -> DraftBoard:
	var b: DraftBoard = Tok.make(SCENE)
	b.score = pour
	b.done = then
	app.dip()  # the map: faded in, never cut
	app.add_child(b)
	return b


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	set_meta("cmp", "draft:board")
	_k = Tok.up(1.35)
	at = score.get("from", DraftPath.board_at(Game.state))
	var late := DraftPath.unmapped(Game.state)  # looked at before the last score is in: as it was
	total = score.get("was", Draft.quarks(Game.state) - (float(Game.state.checkLog[-1].q) if late else 0.0))
	if score.is_empty() and DraftPath.solo_board(Game.state):  # looked at: the total, held at the next station
		_free = DraftPath.free_at(total)
		at = minf(_free, DraftPath.reach(Game.state))
	elif score.has("free"):
		_free = score.from
	var g := DraftRace.ghost_of(Game.state)
	if not g.is_empty():  # its bar beside the player's, to the same round
		var k: int = Game.state.draft.rounds.size()
		_ghost_to = DraftRace.ghost_at(g, k - (1 if late and score.is_empty() else 0))
		_ghost_from = DraftRace.ghost_at(g, k - 1) if not score.is_empty() else _ghost_to
		ghost = _ghost_from
	$Track.draw.connect(_draw_track)  # drawn once; only Fill again as the Quarks run in
	$Fill.draw.connect(_draw_fill)
	_face_down = score.get("beat", DraftPath.beaten_stations(Game.state).size() - 1 if DraftPath.stop_unmapped(Game.state) else -1)
	_new = score.get("nodes", [])
	gui_input.connect(func(ev): if Tap.tap(ev): _tap())
	_hub = HubBar.make()
	_hub.name = "Close"  # Android's Back taps it
	_hub.gui_input.connect(func(ev): if Tap.tap(ev): _tap())
	_hub.board = true
	_hub.pressed.connect(_on_hub)
	add_child(_hub)
	_hub.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_show_hub()
	resized.connect(_layout)
	_layout()
	if score.is_empty():
		add_child(StationScreen.gear_button(size.x))
	else:
		_pour()
	if score.is_empty() and Draft.phase(Game.state) == "stations":  # a saved run: still to choose
		_offer()


# ---- the track

func _layout() -> void:
	$Art.texture = MapScreen.art(size)
	var side := 42.0 * _k
	var top := 62.0 + 40 * _k
	var low := size.y - HubBar.H - 36 - STOP / 2 * _k  # clear of Home's circle
	var mid := size.x / 2
	var plaque: Control = $Total
	plaque.size = Vector2(minf(190 * _k, size.x - 2 * side - 70 * _k), 74)
	plaque.position = Vector2(mid - plaque.size.x / 2, top + 46 * _k)
	var corners := [Vector2(side, low), Vector2(side, top), Vector2(size.x - side, top), Vector2(size.x - side, low), Vector2(mid, low),
		Vector2(mid, plaque.position.y + plaque.size.y + 24 + END * _k / 2)]
	var r := 34.0 * _k
	_pts = PackedVector2Array([corners[0]])
	var turns := []  # the middle point of each turn
	for i in range(1, corners.size() - 1):  # each turn rounded
		var c: Vector2 = corners[i]
		var a: Vector2 = c.move_toward(corners[i - 1], r)
		var z: Vector2 = c.move_toward(corners[i + 1], r)
		for j in 13:
			_pts.append(a.bezier_interpolate(a.lerp(c, 0.55), z.lerp(c, 0.55), z, j / 12.0))
		turns.append(_pts.size() - 7)
	_pts.append(corners[-1])
	_pts[0].y = _pts[turns[2]].y  # the start level with the turn across from it
	_len = PackedFloat32Array([0.0])
	for i in range(1, _pts.size()):
		_len.append(_len[i - 1] + _pts[i].distance_to(_pts[i - 1]))
	var at_turn := turns.map(func(i): return _len[i])
	# The stations: the start, halfway up, the two top turns, halfway down the right side, the middle of the
	# U bend at the bottom, halfway up the middle, the finish (the user, 2026-12-20).
	_legs = PackedFloat32Array([0.0, at_turn[0] / 2, at_turn[0], at_turn[1], (at_turn[1] + at_turn[2]) / 2, (at_turn[2] + at_turn[3]) / 2, (at_turn[3] + _len[-1]) / 2, _len[-1]])
	$Track.queue_redraw()
	_place_stops()
	_place_nodes()
	_show(at, total)


## How far along the track this is on the board: even from each stop to the next.
func _dist(x: float) -> float:
	var i := clampi(int(x), 0, DraftPath.STATIONS - 1)
	return lerpf(_legs[i], _legs[i + 1], clampf(x - i, 0, 1))


## The point this far along the board.
func point(x: float) -> Vector2:
	var d := _dist(x)
	var i := clampi(_len.bsearch(d), 1, _len.size() - 1)
	return _pts[i - 1].lerp(_pts[i], (d - _len[i - 1]) / maxf(0.001, _len[i] - _len[i - 1]))


func _draw_track() -> void:
	var t: Control = $Track
	if ghost >= 0:  # racing a ghost: two tracks side by side, a gap between (yours on the inside)
		for off in [-LANE * _k, LANE * _k]:
			var lane := _side(_pts, off)
			for w in [[20.0, edge], [16.0, brass], [10.0, groove]]:
				_line(t, lane, w[0] * _k, w[1])
		return
	for w in [[30.0, edge], [25.0, brass], [17.0, groove]]:
		_line(t, _pts, w[0] * _k, w[1])
	for i in DraftPath.STATIONS * HOLES + 1:  # the peg holes
		t.draw_circle(point(i / float(HOLES)), 2.4 * _k, Color(brass, 0.55), true, -1, true)


func _draw_fill() -> void:
	var t: Control = $Fill
	if ghost < 0:
		if _free > at + 0.02:  # only past a station it stops at: the rest of the score, faded (the user, 2026-12-20)
			_bar(t, minf(_free, DraftPath.STATIONS), Color(fill, 0.35), 0.0, 1.0)
		_bar(t, at, fill, 0.0, 1.0)
		return
	_bar(t, ghost, ghost_fill, LANE * _k, 0.6)  # each in its own track (_draw_track)
	_bar(t, at, fill, -LANE * _k, 0.6)


## One bar along the track to x, `off` to the side of the groove's middle, `k` as thick.
func _bar(t: Control, x: float, c: Color, off: float, k: float) -> void:
	var d := _dist(x)
	var n := _len.bsearch(d)
	var full := _side(_pts, off).slice(0, n)  # shifted along the whole track: its ends turn right too
	var head := point(x) + _normal(_pts[clampi(n - 1, 0, _pts.size() - 2)], _pts[clampi(n, 1, _pts.size() - 1)]) * off
	full.append(head)
	if full.size() > 1 and d > 0.5:
		_line(t, full, 22 * _k * k, Color(c, 0.28))
		_line(t, full, 13 * _k * k, c)
		_line(t, full, 4 * _k * k, shine if c == fill else Color.WHITE.lerp(c, 0.4))
	t.draw_circle(head, 15 * _k * k, Color(c, 0.35), true, -1, true)
	t.draw_circle(head, 9.5 * _k * k, Color.WHITE, true, -1, true)
	t.draw_circle(head, 6.5 * _k * k, c, true, -1, true)


## The points moved `off` to the side (0: as they are).
func _side(pts: PackedVector2Array, off: float) -> PackedVector2Array:
	if off == 0.0:
		return pts
	var out := PackedVector2Array()
	for i in pts.size():
		out.append(pts[i] + _normal(pts[maxi(i - 1, 0)], pts[mini(i + 1, pts.size() - 1)]) * off)
	return out


static func _normal(a: Vector2, b: Vector2) -> Vector2:
	return (b - a).orthogonal().normalized() if a.distance_to(b) > 0.001 else Vector2.ZERO


func _line(t: Control, pts: PackedVector2Array, w: float, c: Color) -> void:
	if pts.size() > 1:
		t.draw_polyline(pts, c, w, true)
	if c.a == 1:
		for p in [pts[0], pts[-1]]:
			t.draw_circle(p, w / 2, c, true, -1, true)


## The stations at the stops: the beaten ones with their icons, the next ones
## empty; the Grand Exhibition at the finish.
func _place_stops() -> void:
	for s in _stops:
		s.queue_free()
	_stops.clear()
	var names := DraftPath.beaten_stations(Game.state)
	for i in DraftPath.STATIONS + 1:
		var last := i == DraftPath.STATIONS
		var d := (END if last else STOP) * _k
		var s := Control.new()
		s.size = Vector2(d, d)
		s.pivot_offset = s.size / 2
		s.position = point(i) - s.size / 2
		s.mouse_filter = MOUSE_FILTER_IGNORE
		s.set_meta("cmp", "board:stop%d" % i)
		var won: bool = i < names.size() and i != _face_down
		var disc := Panel.new()
		disc.name = "Disc"
		disc.position = Vector2.ONE * d * 0.07
		disc.size = Vector2.ONE * d * 0.86
		disc.add_theme_stylebox_override("panel", Tok.box(Tok.station_color(names[i]).darkened(0.25) if won and names[i] != "" else Color("#122e3c"), d / 2, 0, Color.BLACK, 6, 3, Color(0, 0, 0, 0.5)))
		s.add_child(disc)
		var key: String = "🏁" if last else Catalog.station(names[i]).emoji if won and names[i] != "" else "✅" if won else ""
		if key != "":
			var ic := Tok.icon(key, d * 0.54)
			ic.position = (s.size - ic.size) / 2
			if last and not Game.state.draft.get("won"):
				ic.modulate = Color(1, 1, 1, 0.75)
			s.add_child(ic)
		var rim := TextureRect.new()
		rim.name = "Rim"
		rim.texture = RIM
		rim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rim.size = s.size
		rim.modulate = Color.WHITE if won or last else Color(0.72, 0.72, 0.78)
		s.add_child(rim)
		Juice._ignore_mouse(s)
		$Stops.add_child(s)
		_stops.append(s)


## The reward nodes: dark circles, gold once passed.
func _place_nodes() -> void:
	for n in _nodes:
		n.queue_free()
	_nodes.clear()
	var all: Array = Game.state.draft.get("nodes", [])
	for i in all.size():
		var n := Panel.new()
		n.size = Vector2.ONE * NODE * _k
		n.pivot_offset = n.size / 2
		n.position = point(DraftPath.node_at(i)) - n.size / 2
		n.mouse_filter = MOUSE_FILTER_IGNORE
		n.set_meta("cmp", "board:node%d" % i)
		_light_node(n, all[i].get("got", false) and (not i in _new or _popped.has(i)))
		$Nodes.add_child(n)
		_nodes.append(n)


func _light_node(n: Panel, on: bool) -> void:
	n.add_theme_stylebox_override("panel", Tok.box(shine if on else Color("#122e3c"), NODE * _k / 2, NODE * _k * 0.13, edge if on else Tok.GOLD, 4, 2, Color(0, 0, 0, 0.5)))


## Elements on a small brass-rimmed disc: the suit ("any": a die) and how many (what a sale pays).
static func element_disc(suit: String, count: int, px: float) -> Control:
	var n := Panel.new()
	n.size = Vector2(px, px)
	n.pivot_offset = n.size / 2
	n.add_theme_stylebox_override("panel", Tok.box(Color("#122e3c"), px / 2, px * 0.07, Tok.GOLD, 5, 2, Color(0, 0, 0, 0.5)))
	var w := px * 0.66
	var ic := Tok.icon("🎲" if suit == "any" else "suitdisc:" + suit, w)
	ic.position = Vector2.ONE * (px - w) / 2
	n.add_child(ic)
	if count > 1:
		var l := Tok.label(str(count), maxf(11, px * 0.32), Color.WHITE, 900)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_stylebox_override("normal", Tok.box(Color("#1f7a45"), px * 0.22, 1.5, Color.WHITE))
		l.size = Vector2.ONE * px * 0.44
		l.position = Vector2(px * 0.68, -px * 0.1)
		n.add_child(l)
	Juice._ignore_mouse(n)
	return n


## The Quarks reach a node: it lights and bounces.
func _pop(i: int) -> void:
	_popped[i] = true
	var n := _nodes[i]
	_light_node(n, true)
	if not Juice.on():
		return
	Sfx.play("mult")
	Juice.buzz()
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector2.ONE * 1.8, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_SINE)


# ---- what it says

func _show(x: float, q: float) -> void:
	at = x
	total = q
	$Total/Count.text = Util.thousands(int(q))
	$Total/Left.text = _left()
	$Fill.queue_redraw()
	if _new.is_empty() or _collecting:
		return
	for i in _new:
		if not _popped.has(i) and (x >= DraftPath.node_at(i) or x >= score.to):
			_pop(i)


## Under the total: the Quarks to the next stop.
func _left() -> String:
	var s := Game.state
	if not Draft.on(s):  # the run left while it counted
		return ""
	if Draft.grand(s) and (score.is_empty() or _ended):
		return "The Grand Exhibition!"
	if not s.draft.has("leg"):
		return "Beat your first station"
	var last := int(s.draft.stop) >= DraftPath.STATIONS - 1
	var more := int(ceilf(s.draft.leg.to - total))
	if more > 0:
		return "%s to the %s" % [Util.thousands(more), "finish" if last else "next station"]
	if DraftPath.station_due(s) or DraftStations.rival(s, int(s.visits)) != null:
		return "Station reached!"
	return "The finish!" if last else "One more challenge to go"


# ---- the pour

## The challenge's score runs out of the meter at the top and along the track.
func _pour() -> void:
	var bar := Panel.new()
	bar.add_theme_stylebox_override("panel", Tok.box(Tok.BG_SOFT, 14, 2, Tok.GOLD, 8, 3, Color(0, 0, 0, 0.5)))
	bar.position = Vector2(8, 6)
	bar.size = Vector2(size.x - 16, QuarkMeter.H + 18)
	bar.mouse_filter = MOUSE_FILTER_IGNORE
	_meter = QuarkMeter.new()
	_meter.position = Vector2(12, 9)
	_meter.size = Vector2(bar.size.x - 24, QuarkMeter.H)
	_meter.mouse_filter = MOUSE_FILTER_IGNORE
	_meter.show_score(score.q, score.tiers)
	_meter.hide_numbers()
	bar.add_child(_meter)
	add_child(bar)
	if not Juice.on():
		_finish()
		return
	var long := clampf(1.3 + absf(score.get("free", score.to) - score.from) * 1.1, 1.4, 2.4)
	_tween = create_tween()
	_tween.tween_interval(0.45)
	if _face_down >= 0:
		_tween.tween_property(_stops[_face_down], "scale:x", 0.0, FLIP / 2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_tween.tween_callback(_flip)
		_tween.tween_interval(FLIP / 2 + 0.35)
	_tween.tween_callback(_drops.bind(long))
	_tween.tween_method(_step, 0.0, 1.0, long).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).set_delay(0.35)
	_tween.tween_callback(_finish)


## The beaten stop's other side: its station's icon.
func _flip() -> void:
	var i := _face_down
	_face_down = -1
	_place_stops()
	Sfx.play("deal")
	Juice.buzz()
	var s := _stops[i]
	s.scale = Vector2(0, 1.3)
	var tw := s.create_tween()
	tw.tween_property(s, "scale", Vector2.ONE * 1.3, FLIP / 2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_SINE)


func _step(p: float) -> void:
	_meter.show_score(score.q * (1 - p), score.tiers)
	if _ghost_to >= 0:
		ghost = lerpf(_ghost_from, _ghost_to, p)
	if score.has("free"):  # one continuous fill; the solid part stops at the station, the rest goes on faded
		_free = lerpf(score.from, score.free, p)
		_show(minf(_free, score.to), score.was + score.q * p)
		return
	_show(lerpf(score.from, score.to, p), score.was + score.q * p)


## Quarks leaving the meter's total one after another for the track's end,
## wherever it has got to.
func _drops(long: float) -> void:
	for i in DROPS:
		var d := Panel.new()
		var px := 12.0 * _k
		d.add_theme_stylebox_override("panel", Tok.box(shine, px / 2, 2, fill, 6, 0, Color(fill, 0.6)))
		d.size = Vector2(px, px)
		d.mouse_filter = MOUSE_FILTER_IGNORE
		d.modulate.a = 0.0
		d.set_meta("drop", true)
		add_child(d)
		var from := _meter.total_label().get_global_rect().get_center() - global_position + Vector2(-8.0 * (i % 3), 0)
		var bend := Vector2(size.x * (0.35 + 0.3 * (i % 2)), from.y + size.y * 0.16)
		var tw := d.create_tween()
		tw.tween_interval(long * 0.85 * i / DROPS)
		tw.tween_callback(func(): d.modulate.a = 1.0)
		tw.tween_method(func(p: float): d.position = from.bezier_interpolate(from.lerp(bend, 0.6), bend, point(at), p) - d.size / 2, 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_callback(Sfx.play.bind("plink", mini(i, 8)))
		tw.tween_callback(d.queue_free)


func _finish() -> void:
	if _ghost_to >= 0:
		ghost = _ghost_to
	if _ended:
		return
	_ended = true
	if _tween:
		_tween.kill()
	for c in get_children().filter(func(c): return c.has_meta("drop")):
		c.queue_free()
	_step(1.0)
	if _face_down >= 0:  # tapped before it flipped
		_face_down = -1
		_place_stops()
	_show_hub()
	if not score.get("wait", false):
		create_tween().tween_callback(_tap).set_delay(HOLD_DUE if score.get("due", false) else HOLD)
	if not score.get("due", false):
		return
	var s := _stops[roundi(score.to)]  # a station reached
	s.get_node("Rim").modulate = Color.WHITE
	Sfx.play("fanfare")
	Juice.buzz(true)
	if Juice.on():
		Juice.firework(self, s.position + s.size / 2)
		var tw := s.create_tween()
		tw.tween_property(s, "scale", Vector2.ONE * 1.45, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(s, "scale", Vector2.ONE * 1.15, 0.25).set_trans(Tween.TRANS_SINE)


## A tap: the pour to its end; then (Next, anywhere, or by itself) on, what
## follows opening over it as it fades.
func _tap() -> void:
	if is_queued_for_deletion() or has_meta("fx"):
		return
	if not score.is_empty() and not _ended:
		_finish()
		return
	if _collecting or _choosing:
		return
	if not _new.is_empty() or not DraftPath.prize(Game.state).is_empty():  # its prize opened before anything else (the user, 2026-12-17: You Found under the next challenge)
		_collect()
		return
	if Draft.phase(Game.state) == "stations":
		_offer()
		return
	if score.get("end"):  # the run's end: the results over the board, which stays (RunFlow._show_end())
		if not has_meta("over") and done.is_valid():
			set_meta("over", true)
			done.call()
		return
	if done.is_valid():
		set_meta("fx", true)  # not a window any more (App.window_open)
		mouse_filter = MOUSE_FILTER_IGNORE
		done.call()
		if App.current.get_children().any(func(c): return c is Shutter):  # the map stays till the doors have shut on it (the user, 2026-12-17)
			get_tree().create_timer(Shutter.CLOSE + 0.05, false).timeout.connect(queue_free)
			return
	if score.is_empty() or not Juice.on():
		App.current.dip()
		queue_free()
		return
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.22)
	tw.tween_callback(queue_free)


## A station reached: the challenge waiting there, and under it 1 of 3 stations to face it at (the user, 2026-12-20).
func _offer() -> void:
	_choosing = true
	var over := ColorRect.new()
	over.color = Color(4 / 255.0, 6 / 255.0, 10 / 255.0, 0.72)
	over.size = size
	over.set_meta("cmp", "board:stations")
	add_child(over)
	var pick := StationPick.make(Game.state.draft.opts, minf(size.x - 20, 420 * _k), Color.WHITE)
	pick.position = Vector2((size.x - pick.size.x) / 2, (size.y - pick.size.y) / 2 + 70).round()
	over.add_child(pick)
	var t := Tok.label("Choose a Station!", 28, Tok.GLOW, 900)
	t.add_theme_color_override("font_shadow_color", Color.BLACK)
	t.add_theme_constant_override("shadow_offset_y", 3)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.position = Vector2(0, pick.position.y - 62)
	t.size = Vector2(size.x, 38)
	t.mouse_filter = MOUSE_FILTER_IGNORE
	over.add_child(t)
	if Juice.on():
		over.modulate.a = 0
		over.create_tween().tween_property(over, "modulate:a", 1.0, 0.2)
	var card := _challenge_card(Game.state.draft.order, minf(size.x - 32, 400 * _k))
	card.position = Vector2((size.x - card.size.x) / 2, t.position.y - card.size.y - 26).round()
	over.add_child(card)
	pick.ask = func(st: String, go: Callable): StationGives.show_on(App.current, st).pressed.connect(func(_b): go.call())
	pick.picked.connect(func(st: String):
		Game.draft_do(DraftStations.choose_station, [st])
		_choosing = false
		_tap())


## A station's challenge as the challenge window has it: its badge, its name, its line.
func _challenge_card(o: Dictionary, w: float) -> Control:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", Tok.box(Tok.PARCH_WINDOW, 16, 3, Tok.GOLD, 8, 4, Color(0, 0, 0, 0.5)))
	box.set_meta("cmp", "board:challenge")
	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 14)
	box.add_child(pad)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	pad.add_child(row)
	var badge := Tok.icon("chal:" + o.id, 72)
	badge.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(badge)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.size_flags_vertical = SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation", 0)
	row.add_child(words)
	words.add_child(Tok.label(OrderInfo.name_of(o), 21, Tok.PARCH_INK, 900))
	var line := Tok.label(OrderInfo.line_of(o), 15, Tok.PARCH_TEXT, 700)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size.x = w - 28 - 12 - 72 - 6
	words.add_child(line)
	Juice._ignore_mouse(box)
	box.size = Vector2(w, 72 + 28 + 6)
	return box


## The nodes passed: all they gave in one window (the user, 2026-12-17); then the board closes.
func _collect() -> void:
	_collecting = true
	var suits := []
	for i in _new:
		var d: Dictionary = Game.state.draft.nodes[i]
		if d.k in ["elements", "unknown"]:
			suits += CardPrize.node_suits(d)
	_new.clear()
	CardPrize.run(App.current, func():
		_collecting = false
		_tap(), suits)


# ---- its bottom bar

## Map lit; Close, or Next once the score is in.
func _show_hub() -> void:
	var look := score.is_empty()
	var check := look and App.current.hub.hand
	_hub.muted = not look and not _ended
	_hub.show_state("close" if look else "next", {"jobs": true}, {}, false, check, {"market": true, "inv": check or not look, "codex": not look})


## Map again or the middle: closed; Inventory and Items: closed, then theirs.
func _on_hub(id: String) -> void:
	if _hub.off.get(id) and score.is_empty():
		return
	_tap()
	var app := App.current
	if id in ["inv", "codex"] and is_queued_for_deletion() and app.panel != ("drawer" if id == "inv" else "codex"):
		app.on_hub(id)
