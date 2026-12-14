## The Lock-In reward (showLockInRewardModal(), #lockInRewardOverlay): a
## parchment "Bonus Dice" window, a "+" and the dice popping in left to right
## (or "No bonus dice this time"), "+1 Unknown Element" at the top
## breakpoint, a copy of the quark meter that earned them on top of it, and Nice. The corner "?" says why; the "?" square what an
## Unknown Element does. Nice or a tap outside runs on_done (the travel).
## medal >= 0: the Grand Exhibition's medal in the dice's place, after the
## final count (the user, 2026-11-29): its picture and name, or none.
class_name LockInReward
extends Control

## The layout is ui/windows/mat/lock_in_reward.tscn (texts, styles, the "?"
## corner); this fills in the dice and stacks the lines that are showing.
const SCENE := "res://ui/windows/mat/lock_in_reward.tscn"

## Where the first line starts, and the parchment under Nice.
@export var top := 72.0
@export var bottom_pad := 30.0
## The corner "?" line's texts (%s: the Quarks; %d: the dice).
@export_multiline var why_none := "%s Quarks: below the first breakpoint\nNo bonus dice this time"
@export_multiline var why_dice := "%s Quarks: +%d dice at every station\nuntil the next board check"

var dice := 0
var unknown := false  # the top breakpoint's "?" element
var quarks := 0.0
var tiers := {}  # this round's breakpoints: the meter at the top shows which were passed
var on_done: Callable
var medal := -1  # the final check: 0 no medal, 1 bronze, 2 silver, 3 gold
var success := ""  # the station beaten (Draft & Craft): only its name and icon over "Challenge Complete!", no reward (the user, 2026-12-04, 2026-12-13)
var sc := {}  # the mat's score: its combo icons under the meter, the reward's why (the user, 2026-11-29)


static func make() -> LockInReward:
	return Tok.make(SCENE)


var fanfare := false  # its sound: the fanfare (a station beaten), else a chime


func _ready() -> void:
	Sfx.play("fanfare" if fanfare else "chime")
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	$Dim.gui_input.connect(func(ev): if Tap.tap(ev): _done())
	$Window/Nice.visible = false  # the round one on the bottom edge in its place (the user, 2026-12-10)
	var nice := RoundButton.make("Nice", Color("#1f7a45"), NICE_D)
	nice.name = "Round"
	nice.set_meta("cmp", "reward:nice")
	nice.pressed.connect(_done)
	$Window.add_child(nice)
	$Window/Help.gui_input.connect(func(ev): if Tap.tap(ev):
		$Window/Why.visible = not $Window/Why.visible
		_layout())
	var w := minf(420, size.x - 40)
	var inner := w - 2 * 38
	$Window.size.x = w
	_meter(w)
	var q := Util.thousands(int(quarks))
	if medal >= 0:
		$Window.title = "Grand Exhibition"
		_medal_row(inner)
		var m: Array = Orders.medals()
		$Window/Why.text = "%s Quarks
Bronze %s, Silver %s, Gold %s" % [q, Util.thousands(int(m[0])), Util.thousands(int(m[1])), Util.thousands(int(m[2]))]
	elif success != "":
		$Window.title = ""
		var pill := RollPopup.station_pill(success, 26, inner + 40)
		pill.name = "Station"
		pill.set_meta("cmp", "reward:station")
		pill.position = Vector2((w - pill.size.x) / 2, 30)
		$Window.add_child(pill)
		top = 88  # no banner over it, the pill
		$Window/Dice.position.y = top
		$Window/Help.visible = false
		$Window/Dice/Plus.visible = false
		var l: Label = $Window/Dice/None
		l.text = "Challenge Complete!"
		l.add_theme_font_size_override("font_size", 22)
		l.add_theme_color_override("font_color", Tok.PARCH_INK)
	else:
		_dice_row(inner)
		$Window/Why.text = why_none % q if dice == 0 else why_dice % [q, dice]
	$Window/Why.visible = false
	$Window/Hint.visible = false
	$Window/Unknown.visible = unknown
	if unknown:  # "+1 Unknown Element" and its "?" square, centred together
		var t: Label = $Window/Unknown/Text
		var tw := t.get_theme_font("font").get_string_size(t.text, HORIZONTAL_ALIGNMENT_LEFT, -1, t.get_theme_font_size("font_size")).x
		var lx := (inner - tw - 10 - 34) / 2
		t.position.x = lx
		t.size.x = tw
		var sq := unknown_square(34)
		sq.position = Vector2(lx + tw + 10, 0)
		sq.mouse_filter = MOUSE_FILTER_STOP
		sq.gui_input.connect(func(ev): if Tap.tap(ev):
			$Window/Hint.visible = not $Window/Hint.visible
			_layout())
		$Window/Unknown.add_child(sq)
	_layout()



const NICE_D := RoundButton.D


func _done() -> void:
	queue_free()
	on_done.call()


## Nice tapped in Draft & Craft (the user, 2026-12-12): the window and its meter
## go into `box` (RollPopup's), emptied for dice `h` tall in all. Returns where
## the box goes: the meter stays put, unless the window wouldn't fit under it.
func hold(box: Panel, h: float) -> Vector2:
	var win: Control = $Window
	for n in ["Dice", "Why", "Unknown", "Hint", "Help", "Round", "Station"]:
		if win.has_node(n):
			win.get_node(n).visible = false
	win.title = "Gathering"
	var at := Vector2(win.position.x, minf(win.position.y, size.y - HubBar.H - h - 24))
	box.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var bar := get_node_or_null("MeterBar") as Control
	for n: Control in [bar, win]:
		if n == null:
			continue
		var was := n.position - win.position if n == bar else Vector2.ZERO
		Juice._ignore_mouse(n)
		n.reparent(box, false)
		box.move_child(n, 0 if n == bar else int(bar != null))  # behind the dice
		n.position = was
	win.size.y = h
	return at


## The quark meter as it stands (the user, 2026-11-26), so the player sees
## which breakpoints earned the dice: on a dark strip on top of the window.
func _meter(w: float) -> void:
	if tiers.is_empty():
		return
	var bar := Panel.new()  # on top of the window, not on the parchment (the user): the top bar's dark
	bar.name = "MeterBar"
	bar.add_theme_stylebox_override("panel", Tok.box(Tok.BG_SOFT, 14, 2, Color(0, 0, 0, 0.5)))
	bar.mouse_filter = MOUSE_FILTER_IGNORE
	bar.size = Vector2(w, QuarkMeter.H + 20)
	var qm := QuarkMeter.new()
	qm.name = "Meter"
	qm.set_meta("cmp", "reward:meter")
	qm.position = Vector2(12, 10)
	qm.size = Vector2(w - 24, qm.custom_minimum_size.y)
	qm.show_score(quarks, tiers)
	qm.hide_numbers()
	bar.add_child(qm)
	if not sc.is_empty():
		var chips := MatChips.combo_chips(sc)
		if not chips.is_empty() and chips[0].get_meta("combo", "") == "order":  # the challenge left of the meter, as on the mat (the user, 2026-12-13)
			var c := MatChips._bigger(chips.pop_front(), DisplayMatScreen.ORDER_SCALE)
			c.position = qm.position + Vector2(-5, -6)
			c.set_meta("cmp", "reward:order")
			Juice._ignore_mouse(c)
			bar.add_child(c)
			qm.show_icon(false)
		var h := _chip_row(bar, chips, w - 24, bar.size.y - 6)
		bar.size.y += h
	add_child(bar)
	move_child(bar, $Window.get_index())  # behind the frame: its corner knobs stay on top


## The mat's combo icons as they show at the top of the screen, one centred
## row on the meter's strip (only to look at: no taps). Returns its height.
func _chip_row(bar: Control, chips: Array, w: float, y: float) -> float:
	if chips.is_empty():
		return 0.0
	var sum := 0.0
	for c: Control in chips:
		sum += c.custom_minimum_size.x
	var fit := MatChips.row_fit(chips, w, 6.0)
	var x := 12 + maxf(0.0, (w - (sum + fit.gap * (chips.size() - 1)) * fit.k) / 2)
	var row_h := 0.0
	for c: Control in chips:
		if fit.k < 1.0:
			c = MatChips._bigger(c, fit.k)
		c.size = c.custom_minimum_size
		c.position = Vector2(x, y)
		Juice._ignore_mouse(c)
		bar.add_child(c)
		x += c.size.x + fit.gap * fit.k
		row_h = maxf(row_h, c.size.y)
	return row_h + 4


## "+" and the dice popping in left to right, centred (bounceIn, 150ms
## apart); or "No bonus dice this time".
func _dice_row(inner: float) -> void:
	var row: Control = $Window/Dice
	var plus: Label = $Window/Dice/Plus
	$Window/Dice/None.visible = dice == 0
	plus.visible = dice > 0
	if dice == 0:
		return
	var pw := plus.get_theme_font("font").get_string_size("+", HORIZONTAL_ALIGNMENT_LEFT, -1, plus.get_theme_font_size("font_size")).x
	var x := (inner - (pw + dice * 36 + 14 * dice)) / 2
	plus.position.x = x
	plus.size.x = pw
	x += pw + 14
	for i in dice:
		var c := Tok.icon("🎲", 36)
		c.position = Vector2(x, 4)
		c.pivot_offset = c.size / 2
		c.modulate.a = 0
		c.scale = Vector2(0.82, 0.82)
		var tw := c.create_tween()
		tw.tween_interval(i * 0.15)
		tw.tween_property(c, "modulate:a", 1.0, 0.1)
		tw.parallel().tween_property(c, "scale", Vector2(1.05, 1.05), 0.22)
		tw.tween_property(c, "scale", Vector2.ONE, 0.18)
		row.add_child(c)
		x += 36 + 14


## The medal popping in over its name ("Gold Medal!"), or "No medal this
## time" and what Bronze takes.
const MEDAL_PX := 72.0
func _medal_row(inner: float) -> void:
	var row: Control = $Window/Dice
	$Window/Dice/Plus.visible = false
	var none: Label = $Window/Dice/None
	none.visible = medal == 0
	if medal == 0:
		none.text = "No medal this time
%s Quarks for Bronze" % Util.thousands(int(Orders.medals()[0]))
		none.autowrap_mode = TextServer.AUTOWRAP_OFF
		none.size = Vector2(inner, 44)
		return
	var c := Tok.icon(Orders.MEDALS[medal], MEDAL_PX)
	c.position = Vector2((inner - MEDAL_PX) / 2, 0)
	c.set_meta("cmp", "reward:medal")
	row.add_child(c)
	c.pivot_offset = c.size / 2  # pops in like the dice
	c.scale = Vector2(0.6, 0.6)
	var tw := c.create_tween()
	tw.tween_property(c, "scale", Vector2(1.12, 1.12), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "scale", Vector2.ONE, 0.18)
	var l := Tok.label("%s Medal!" % Orders.MEDAL_NAMES[medal], 22, Tok.PARCH_INK, 900)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(0, MEDAL_PX + 2)
	l.size = Vector2(inner, 28)
	row.add_child(l)


## Stacks the lines that are showing (a "?" opens or closes one), then sizes
## and centres the window to them.
func _layout() -> void:
	var why: bool = $Window/Why.visible
	var y := top + (MEDAL_PX + 32.0 if medal > 0 else 44.0)
	if why:
		$Window/Why.position.y = y + 16
		y += 16 + 13 * 1.4 * 2
	if unknown:
		y += 4.0 + (0.0 if why else 8.0)
		$Window/Unknown.position.y = y
		y += 34
		if $Window/Hint.visible:
			$Window/Hint.position.y = y + 8
			y += 8 + 13 * 1.4 * 2
	var h := y + 16 + NICE_D / 2 + bottom_pad
	var win: Control = $Window
	win.size.y = h
	$Window/Round.position = Vector2((win.size.x - NICE_D) / 2, h - NICE_D / 2 - 10)  # the frame draws 10px inside its box
	var bar := get_node_or_null("MeterBar") as Control
	var over := bar.size.y if bar else 0.0  # the meter right on top of the window (no gap, the user), the pair centred
	win.position = Vector2((size.x - win.size.x) / 2, maxf(20 + over, (size.y - HubBar.H - h + over) / 2))
	if bar:
		bar.position = Vector2(win.position.x, win.position.y - over + 10)  # the frame draws 10px inside its box


static func _center(l: Label, w: float, h: float) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size = Vector2(w, h)
	return l


## emptyElSquareHTML(): an element square with a "?" (white face, 3px black
## border) and a solid black suit badge in its corner.
static func unknown_square(px: float) -> Control:
	var sq := Panel.new()  # the user's "?" square (2026-11-27), on a bare panel (callers take taps on it)
	sq.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	sq.size = Vector2(px, px)
	var ic := Tok.icon("unknown", px)
	ic.texture = load("res://assets/icons/v2/unknown.png")
	sq.add_child(ic)
	return sq
