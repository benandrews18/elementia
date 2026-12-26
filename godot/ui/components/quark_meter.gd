## The Quark Meter line: the
## Quark icon, four pill segments filling toward this round's breakpoints,
## each with the score it takes and the die (or the "?") it earns at its end
## (the user, 2026-12-03), and the running total in a gold bubble. Set it with
## show_score(); show_potential() lights what the picked cards would add. At
## the Grand Exhibition (the user, 2026-11-29): three segments to the Bronze,
## Silver and Gold scores, a medal at each end in place of the dice. Every
## breakpoint at one score (a Draft & Craft station's): one bar, the top one's
## picture at its end (the user, 2026-12-04).
class_name QuarkMeter
extends Control

const H := 29.0
const SEG_H := 18.0
const SEG_GAP := 2.0
const LINE_GAP := 8.0
const DIE := 24.0
const LAST := 28.0  # the Unknown Element

var _icon: TextureRect
var _total: Label
var _gain: Label  # with cards picked: what they add, under the total (the total shows the score they'd bring)
var _segs: Array[Panel] = []
var _fills: Array[Panel] = []
var _ghosts: Array[Panel] = []  # what the picked cards would add
var _breaks: Array[Control] = []
var _labels: Array[Label] = []
var _bounds := [0.0, 0.0, 0.0, 0.0, 0.0]
var _score := 0.0
var _potential := 0.0
var _tiers := {}
var _counting: Tween  # count_from()'s
var _count_to := 0.0
var _passed := 0
var _grand := false
var _n := 4  # the segments showing
var bare := false  # the total alone, over a station's header


func _init() -> void:
	custom_minimum_size = Vector2(0, H)
	mouse_filter = MOUSE_FILTER_PASS
	gui_input.connect(_on_tap)  # the Display Mat rules: what Quarks and the dice mean (step 27)
	_icon = Tok.icon("⚛️", 22)
	_icon.custom_minimum_size = Vector2(30, 22)
	add_child(_icon)
	for i in 4:
		var seg := Panel.new()
		seg.add_theme_stylebox_override("panel", Tok.box(Tok.LINE, 6))
		seg.clip_contents = true
		seg.mouse_filter = MOUSE_FILTER_IGNORE
		seg.set_meta("cmp", "qm:seg%d" % i)
		var ghost := Panel.new()
		ghost.add_theme_stylebox_override("panel", Tok.box(Color("#3fd47a"), 6))
		ghost.mouse_filter = MOUSE_FILTER_IGNORE
		ghost.set_meta("cmp", "qm:ghost%d" % i)
		seg.add_child(ghost)
		_ghosts.append(ghost)
		var fill := Panel.new()
		fill.mouse_filter = MOUSE_FILTER_IGNORE
		seg.add_child(fill)
		add_child(seg)
		_segs.append(seg)
		_fills.append(fill)
	for i in 4:
		var lab := Tok.label("", 11, Color.WHITE, 900)
		lab.add_theme_color_override("font_outline_color", Color("#0b1a2a"))
		lab.add_theme_constant_override("outline_size", 4)
		lab.set_meta("cmp", "qm:label%d" % i)
		add_child(lab)
		_labels.append(lab)
	for i in 4:
		var b := Tok.icon("🎲", DIE)
		if i == 3:  # the Unknown Element: the Convert button's picture, small (the user, 2026-11-28)
			b.texture = load("res://assets/ui/btn_quark.webp")
			b.size = Vector2(LAST, LAST)
		b.set_meta("cmp", "qm:break%d" % i)
		add_child(b)
		_breaks.append(b)
	_total = Tok.label("0", 15, Tok.GOLD, 900)
	_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_total.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_total.add_theme_stylebox_override("normal", Tok.box(Tok.GOLD_SOFT, 999, 1.5, Tok.GOLD))
	_total.set_meta("cmp", "qm:total")
	add_child(_total)
	_gain = Tok.label("", 13, Color.WHITE, 900)
	_gain.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gain.set_meta("cmp", "qm:gain")
	_gain.mouse_filter = MOUSE_FILTER_IGNORE
	_gain.visible = false
	add_child(_gain)
	resized.connect(_layout)


func _ready() -> void:
	_layout()  # labels measure in the default font until they're in the tree


## total: the mat's Quarks; tiers: {one, two, three, four} for this round.
func show_score(total: float, tiers: Dictionary) -> void:
	if _counting:
		_counting.kill()
		_counting = null
	_draw_score(total, tiers)


## The score it shows, counted up to from `was`, after `wait` s, over `secs`.
func count_from(was: float, wait: float, secs: float) -> void:
	settle()
	_count_to = _score
	_draw_score(was, _tiers)
	_counting = create_tween()
	_counting.tween_interval(maxf(wait, 0.001))
	_counting.tween_method(func(v: float): _draw_score(v, _tiers), was, _count_to, secs)
	_counting.tween_callback(settle)


## Still counting: at its end now.
func settle() -> void:
	if _counting:
		show_score(_count_to, _tiers)


func score() -> float:
	return _score


## The score that fills it: the top breakpoint, a station's goal.
func goal() -> float:
	return _bounds[4]


func _draw_score(total: float, tiers: Dictionary) -> void:
	_tiers = tiers
	var o = Orders.current(Game.state)
	_grand = o != null and o.id == "grand"
	_bounds = [0.0, tiers.one, tiers.two, tiers.three, tiers.four]
	if _grand:
		var m: Array = Orders.medals()
		_bounds = [0.0, float(m[0]), float(m[1]), float(m[2]), float(m[2])]
	_n = 3 if _grand else 1 if tiers.one == tiers.four else 4
	_icon.visible = not bare
	_score = total
	_potential = total
	_passed = _reached(total, _bounds)
	for i in 4:
		for part in [_segs, _breaks, _labels]:
			part[i].visible = i < _n and not bare
		if i < 3:  # the die, or the medal
			_breaks[i].texture = _breaks[3].texture if _n == 1 else Data.icon(Orders.MEDALS[i + 1] if _grand else "🎲")
			_breaks[i].size = Vector2.ONE * (LAST if _n == 1 else DIE)
		var lit := _part(total, i) >= 1
		_fills[i].add_theme_stylebox_override("panel", Tok.box(Color(Tok.GOLD if lit else Tok.GOLD.darkened(0.2)), 6))
	_total.text = Util.thousands(int(total))
	_total.add_theme_color_override("font_color", Tok.GOLD)
	_total.add_theme_stylebox_override("normal", Tok.box(Tok.GOLD_SOFT, 999, 1.5, Tok.GOLD))
	_gain.visible = false
	_gain.text = ""
	_gain.remove_theme_stylebox_override("normal")
	_light()
	_layout()


## The score the picked cards would bring the mat to: lit on the meter, with
## the dice it would earn (the user, 2026-12-03). The score itself: nothing lit.
func show_potential(total: float) -> void:
	settle()
	_potential = maxf(total, _score)
	var d := roundi(total - _score) if total > 0 else 0
	_gain.visible = d != 0 and not bare
	var ink: Color = Tok.OK if d > 0 else Tok.BAD
	_total.text = Util.thousands(int(_score + d))
	_total.add_theme_color_override("font_color", ink.darkened(0.3) if d != 0 else Tok.GOLD)
	_total.add_theme_stylebox_override("normal", Tok.box(Tok.GOLD_SOFT, 999, 2.5 if d != 0 else 1.5, ink if d != 0 else Tok.GOLD))
	_gain.text = "%+d" % d if _gain.visible else ""  # hidden: as a new meter's
	_gain.remove_theme_stylebox_override("normal")
	if _gain.visible:
		var sb := Tok.box(ink, 9, 1.5, Color.WHITE)
		sb.content_margin_left = 6
		sb.content_margin_right = 6
		_gain.add_theme_stylebox_override("normal", sb)
	_light()
	_layout()


## How full segment i is at this score, 0 to 1.
func _part(total: float, i: int) -> float:
	var lo: float = _bounds[i]
	var hi: float = _bounds[i + 1]
	return clampf((total - lo) / (hi - lo), 0, 1) if hi > lo else (1.0 if total >= lo else 0.0)


## The dice: earned bright, those the picked cards would earn outlined in
## green and a little bigger, the rest dim.
func _light() -> void:
	var would := _reached(_potential, _bounds)
	for i in 4:
		var more := i >= _passed and i < would
		_breaks[i].self_modulate = Color.WHITE if i < would else Color(0.62, 0.62, 0.62)
		_breaks[i].material = Tok.glow(DIE) if more else null
		_breaks[i].scale = Vector2.ONE * (1.15 if more else 1.0)


## The Display Mat's challenge sits there instead (same room, a little wider).
func show_icon(on: bool) -> void:
	if on == (_icon.texture != null):
		return
	_icon.texture = Data.icon("⚛️") if on else null
	_icon.custom_minimum_size.x = 30 if on else 34
	_layout()


## The bar without the scores it takes (the Bonus Dice window: the user, 2026-12-03).
func hide_numbers() -> void:
	for l in _labels:
		l.modulate.a = 0.0


func total_label() -> Control:
	return _total


static func _reached(total: float, bounds: Array) -> int:
	var n := 0
	for i in range(1, 5):
		if total >= bounds[i]:
			n = i
	return n


## Icon | meter | total, centred on one line.
func _layout() -> void:
	var mid := size.y / 2
	var icon_sz := _icon.custom_minimum_size
	_icon.size = icon_sz
	_icon.position = Vector2(0, mid - icon_sz.y / 2)
	# min-width 56px; padding 4px 10px; border 1.5px; line-height 1.1
	var tw := Tok.font(900).get_string_size(_total.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	var tsz := Vector2(maxf(56, tw + 23), 15 * 1.1 + 8 + 3)
	_total.size = tsz
	_total.position = Vector2(size.x - tsz.x, mid - tsz.y / 2)
	_gain.size = _gain.get_minimum_size()
	_gain.position = Vector2(_total.position.x + (tsz.x - _gain.size.x) / 2, _total.position.y + tsz.y - 4)  # hanging under the total
	var x0 := icon_sz.x + LINE_GAP
	var w := size.x - x0 - tsz.x - LINE_GAP
	var n := _n
	# The same room for every score, between the dice (centred on the gaps; the
	# last picture inside the bar's end).
	var end: float = _breaks[n - 1].size.x - 4
	var room := (w - (n - 1) * (SEG_GAP + DIE) - end) / n
	var x := x0
	for i in n:
		var seg_w := room + (DIE / 2 if i > 0 else 0.0) + (DIE / 2 if i < n - 1 else end)
		_segs[i].position = Vector2(x, mid - SEG_H / 2)
		_segs[i].size = Vector2(seg_w, SEG_H)
		_fills[i].size = Vector2(seg_w * _part(_score, i), SEG_H)
		_ghosts[i].size = Vector2(seg_w * _part(_potential, i), SEG_H)
		_ghosts[i].visible = _potential > _score
		# What it earns, at its end (the last one inside the bar); the score it takes left of it.
		var b := _breaks[i]
		b.pivot_offset = b.size / 2
		b.position = Vector2(x + seg_w + SEG_GAP / 2 - b.size.x / 2 if i < n - 1 else x0 + w - b.size.x + 4, mid - b.size.y / 2)
		var need := int(round(_bounds[i + 1]))
		_labels[i].text = Util.thousands(need)
		var lsz := _labels[i].get_minimum_size()
		if lsz.x > room + 2:  # a narrow meter: 13.3k
			_labels[i].text = "%sk" % str(snappedf(need / 1000.0, 0.1)).trim_suffix(".0")
			lsz = _labels[i].get_minimum_size()
		_labels[i].size = lsz
		_labels[i].position = Vector2(b.position.x - lsz.x - maxf(0, room - lsz.x) / 2, mid - lsz.y / 2)
		x += seg_w + SEG_GAP


func _on_tap(ev: InputEvent) -> void:
	if not Tap.tap(ev) or App.current == null:
		return
	var p := get_parent()
	while p != null:  # in a window (the Bonus Dice), it's part of the story: no rules over it
		if p is ParchDialog or p is LockInReward:
			return
		p = p.get_parent()
	MatRules.show_on(App.current)
