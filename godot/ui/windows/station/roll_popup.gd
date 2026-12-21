## The roll: the screen dims,
## a card shows the rolled elements as big chips, each first covered by a
## die that tumbles, then fades to reveal the element; Collect sends them
## flying into the Inventory button. The roll itself has already happened
## (Game.do_roll()); this only shows it. Emits done.
class_name RollPopup
extends Control

signal done

const CHIP := 84.0  # a chip's own layout size; drawn at K of it
const K := 0.8  # the user, 2026-11-21: smaller squares, closer together
const GAP := 8.0
const STAGGER := 0.09
const TUMBLE := 0.5
const PAUSE := 0.35
const PIP := Color("#c9d3e0")
const PIPS := {1: [4], 2: [0, 8], 3: [0, 4, 8], 4: [0, 2, 6, 8], 5: [0, 2, 4, 6, 8], 6: [0, 2, 3, 5, 6, 8]}

## The layout is ui/windows/station/roll_popup.tscn (the card, its title);
## this lays out the rolled chips and plays the reveal.
const SCENE := "res://ui/windows/station/roll_popup.tscn"
const SPOT := preload("res://ui/theme/spotlight.gdshader")

var roll: Array  # [{face, sym}]
var pool := ""  # the station whose elements show over the dice (Draft & Craft; the user, 2026-12-04)
var station := ""  # its icon and name on a pill in the title's place: the opening's gift (Draft & Craft, the user 2026-12-11)
var bonus := 0  # the last this many dice are the bonus earned at the last check: a row of their own in one frame
var reward: LockInReward  # its window, meter and all, holds the dice in place of this one's card (Draft & Craft, the user 2026-12-12)
var offer: Array = []  # stations to choose from first (Draft & Craft, the user 2026-12-12): on_pick(station) returns the dice, `more` of them
var more := 0
var on_pick: Callable  # (station, i: which of `offer`) -> the elements
var actions: Array = []  # each of offer's [name, icon]; none: DraftPay.action()'s
var each := false  # all of them tapped in turn (a beaten station's activities)
var heading := ""  # the title over `offer` ("": Choose an Activity!)
var page: Control  # Draft & Craft's challenge reward: the activities on this mat page, the elements
	# shown where the tapped one was, flying into the mat's counter by themselves; no Gather (the user, 2026-12-16)
var _strip: Control  # the counter, over the dark
var fly_to := Vector2.ZERO  # the Inventory button's centre
var _chips: Array[Control] = []
var collecting := false  # Collect tapped: the chips are flying (Home is back to its own face)
var _rolled := false  # the dice have all landed: Gather collects
@onready var _box: Panel = $Box


static func make() -> RollPopup:
	return Tok.make(SCENE)


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	if not actions:
		actions = offer.map(func(st): return DraftPay.action(Game.state, st))
	if page != null:
		_on_mat()
		return
	# Rows of 3, each centred; the check's bonus dice start a row of their
	# own, inside one gold frame with a "+" circle at its top-right.
	var cw := CHIP * K
	var ch := (CHIP + 17) * K
	var plain := roll.size() + more - bonus
	var slots := []  # [row, column, dice in that row] per die
	var row := 0
	for group in [plain, bonus]:
		for j in group:
			slots.append([row + j / 3, j % 3, mini(3, group - j / 3 * 3)])
		if group > 0:
			row += ceili(group / 3.0)
	var frame_gap := 10.0 if bonus > 0 and plain > 0 else 0.0
	var row_h := row * ch + (row - 1) * GAP + frame_gap
	var bw := minf(size.x - 32, maxf(3 * cw + 2 * GAP + 2 * 34, 250))  # fits the dice (the user, 2026-11-23: smaller)
	var top := 18 + 19 + 16 + (8.0 if bonus > 0 and plain == 0 else 0.0)
	if pool != "":
		bw = size.x - 16
		top += _pool(bw)
	if station != "":
		top += _station_pill(bw)
	if reward != null:
		bw = reward.get_node("Window").size.x
		top = 76  # under its banner
	elif not offer.is_empty():
		bw = minf(420, size.x - 40)
	var pick: StationPick
	var dice_h := row_h
	if not offer.is_empty():
		pick = StationPick.make(offer, bw - (48 if reward != null else 24), Tok.PARCH_INK, actions)  # the box is parchment now (the user, 2026-12-19)
		row_h = maxf(row_h, pick.size.y + SOON + 8)
	var bh := top + row_h + (20.0 if reward == null else 36.0)  # no Collect button: the hub's Gather (the user, 2026-11-26)
	_box.size = Vector2(bw, bh)
	_box.position = (size - _box.size) / 2
	var title: Control = $Box/Title
	title.size = title.get_combined_minimum_size()
	title.position.x = (bw - title.size.x) / 2
	title.visible = station == "" and reward == null
	if reward != null:
		_box.position = reward.hold(_box, bh)
	if pick != null:
		pick.position = Vector2((bw - pick.size.x) / 2, top + (row_h - pick.size.y - SOON - 8) / 2)
		$Box/Chips.add_child(pick)
		var soon := _soon(bw, pick.position.y + pick.size.y + 8)
		_title(heading if heading != "" else ("Tap the Activity!" if offer.size() == 1 else "Tap the Activities!") if each else "Choose an Activity!")
		pick.picked.connect(func(st: String):
			_title("Gathering")
			soon.queue_free()
			roll = on_pick.call(st, pick.picked_i) + roll
			more = 0
			_tumble(slots, bw, top + (row_h - dice_h) / 2, frame_gap, pick.burst_at))
	else:
		_tumble(slots, bw, top, frame_gap)
	_head()
	if reward == null:
		modulate.a = 0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.22)


## A beaten station's header over the Quark Meter, where the choices after it have it.
func _head() -> void:
	if offer.is_empty() or not App.current or not App.current.panel_node is DisplayMatScreen:
		return
	var qm: Rect2 = App.current.panel_node._qm.get_rect()
	var head := MatChoice.station_head(qm, size.x, MatChoice._head_rect(qm).end.y + 6)  # the header only, as the choices after it
	if head:
		add_child(head)
		move_child(head, 1)  # over the dark, under the title
		if Juice.on():
			var to := head.position.y
			head.position.y = -head.size.y - 10
			create_tween().tween_property(head, "position:y", to, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The activities on the mat's page, its title over it as the mat's choices have theirs
## (MatChoice._spotlight), the element counter lit over the dark.
func _on_mat() -> void:
	var r := page.get_global_rect()
	var mat = App.current.panel_node if App.current else null
	if mat is DisplayMatScreen and mat.page_y >= 0:  # where it lands: it may still be sliding down (the user, 2026-12-20)
		r.position.y += mat.page_y - page.position.y
	_box.position = r.position - global_position
	_box.size = r.size
	_box.add_theme_stylebox_override("panel", page.get_theme_stylebox("panel"))
	$Box/Title.visible = false
	var glow := Panel.new()
	var gb := Tok.box(Color.TRANSPARENT, 14, 4, Tok.GLOW, 12, 0, Color(Tok.GOLD_BRIGHT, 0.6))
	gb.draw_center = false
	glow.add_theme_stylebox_override("panel", gb)
	glow.position = _box.position - Vector2(4, 4)
	glow.size = r.size + Vector2(8, 8)
	glow.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(glow)
	move_child(glow, _box.get_index())
	var t := Tok.label(("Tap the Activity!" if offer.size() == 1 else "Tap the Activities!") if each else "Choose an Activity!", 26, Tok.GLOW, 900)
	t.set_meta("cmp", "roll:title")
	t.add_theme_color_override("font_shadow_color", Color.BLACK)
	t.add_theme_constant_override("shadow_offset_y", 3)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.position = Vector2(0, _box.position.y - 46)
	t.size = Vector2(size.x, 36)
	add_child(t)
	var suits = App.current.panel_node.buttons._suits if App.current and App.current.panel_node is DisplayMatScreen else null
	if is_instance_valid(suits):
		_strip = suits.duplicate()
		Juice._ignore_mouse(_strip)
		add_child(_strip)
		_strip.global_position = suits.global_position
	var bw := r.size.x
	var pick := StationPick.make(offer, bw - 24, Tok.PARCH_INK, actions)
	var f := (r.size.y - SOON - 24) / pick.size.y
	if f < 1:  # a short page: smaller, the elements to come still on it
		var d: float = pick.get_child(0).size.x * f
		pick.free()
		pick = StationPick.make(offer, 3 * d + 2 * StationPick.GAP, Tok.PARCH_INK, actions)
	pick.each = each
	pick.position = Vector2((bw - pick.size.x) / 2, maxf(8, (r.size.y - pick.size.y - SOON - 8) / 2))
	$Box/Chips.add_child(pick)
	var soon := _soon(bw, pick.position.y + pick.size.y + 8)
	var left := [offer.size() if each else 1]
	pick.picked.connect(func(st: String):
		if is_instance_valid(soon):
			soon.queue_free()
		var got: Array = on_pick.call(st, pick.picked_i)
		left[0] -= 1
		_spill(got + roll, got.size(), pick.burst_at, left[0] == 0)
		roll = [])  # what came with the challenge: with the first
	_head()
	modulate.a = 0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.22)


## The elements thrown out where the activity popped (at), face up; a moment, then each
## flies into its suit's ring on the counter, its number going up as it lands (the first
## `new` of them: the rest are counted already). last: then it's done.
func _spill(got: Array, new: int, at: Vector2, last: bool) -> void:
	var cw := CHIP * K
	var rows := ceili(got.size() / 3.0)
	var chips: Array[Control] = []
	for j in got.size():
		var c := _chip(got[j])
		c.get_meta("die").visible = false
		c.get_meta("face").modulate.a = 1.0
		c.pivot_offset = c.size / 2
		Tok.floor_text(c, K)
		var per := mini(3, got.size() - j / 3 * 3)
		var mid := at + Vector2((j % 3 - (per - 1) / 2.0) * (cw + GAP), (j / 3 - (rows - 1) / 2.0) * ((CHIP + 17) * K + GAP))
		mid.x = clampf(mid.x, cw / 2 + 6, _box.size.x - cw / 2 - 6)
		$Box/Chips.add_child(c)
		chips.append(c)
		c.position = mid - c.size / 2
		if Juice.on():
			c.position = at - c.size / 2
			c.scale = Vector2.ONE * K * 0.2
			var out := c.create_tween().set_parallel(true).set_ease(Tween.EASE_OUT)
			out.tween_property(c, "position", mid - c.size / 2, 0.34).set_trans(Tween.TRANS_CUBIC).set_delay(j * 0.03)
			out.tween_property(c, "scale", Vector2.ONE * K, 0.34).set_trans(Tween.TRANS_BACK).set_delay(j * 0.03)
		else:
			c.scale = Vector2.ONE * K
	var fly := create_tween()
	fly.tween_interval(0.9 if Juice.on() else 0.0)  # a look at them first
	fly.tween_callback(func():
		for j in chips.size():
			var su := _suit_of(str(got[j].sym))
			var ring := _find(_strip, "suits:ring:" + su)
			Juice.fly_to(chips[j], ring.get_global_rect().get_center() if ring else App.current.hub.button_global_center("inv") if App.current else fly_to, j)
			if j < new:
				var bump := create_tween()
				bump.tween_interval(j * 0.045 + 0.48)
				bump.tween_callback(_bump.bind(su)))
	if last:
		fly.tween_interval((chips.size() - 1) * 0.045 + 0.6)
		fly.tween_callback(func():
			done.emit()
			queue_free())


## The suit an element counts under on the counter.
static func _suit_of(sym: String) -> String:
	if sym == "?" or StationScreen.is_token(sym):
		return sym
	return Data.t("ELEMENT_SUIT").get(sym, "")


static func _find(on: Node, cmp: String) -> Control:
	if on == null:
		return null
	for n in on.find_children("*", "Control", true, false):
		if n.get_meta("cmp", "") == cmp:
			return n
	return null


## One more on the counter's suit: its number goes up with a bounce.
func _bump(su: String) -> void:
	var l := _find(_strip, "suits:" + su) as Label
	if l == null:
		return
	l.text = str(int(l.text) + 1)
	l.pivot_offset = l.size / 2
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE * 1.35, 0.08)
	tw.tween_property(l, "scale", Vector2.ONE, 0.14)


const SOON := 36.0

## Under the activities, the dice about to be rolled (the user, 2026-12-14), and the "?" that comes with them.
func _soon(bw: float, y: float) -> Control:
	var row := Control.new()
	row.name = "Soon"
	row.set_meta("cmp", "roll:soon")
	row.mouse_filter = MOUSE_FILTER_IGNORE
	var icons := []
	for i in more:
		icons.append(Tok.icon("🎲", SOON))
	for r in roll.filter(func(r): return r.sym == "?"):
		icons.append(LockInReward.unknown_square(SOON))
	row.position = Vector2((bw - icons.size() * (SOON + 14) + 14) / 2, y)
	for i in icons.size():
		icons[i].position.x = i * (SOON + 14)
		icons[i].mouse_filter = MOUSE_FILTER_IGNORE
		row.add_child(icons[i])
	$Box/Chips.add_child(row)
	return row


func _title(text: String) -> void:
	if _box.has_node("Window"):  # the reward's (itself gone by the time a station's tapped)
		_box.get_node("Window").title = text
		return
	$Box/Title/Text.text = text.to_upper()
	var title: Control = $Box/Title
	title.size = title.get_combined_minimum_size()
	title.position.x = (_box.size.x - title.size.x) / 2


## The dice in their places (thrown there out of `from`, the station that popped), each
## tumbling, then its element; Gather once they've landed.
func _tumble(slots: Array, bw: float, top: float, frame_gap: float, from := Vector2.INF) -> void:
	var cw := CHIP * K
	var ch := (CHIP + 17) * K
	var plain := roll.size() - bonus
	var bonus_rect := Rect2()
	for i in roll.size():
		var c := _chip(roll[i])
		c.pivot_offset = c.size / 2
		c.scale = Vector2(K, K)
		Tok.floor_text(c, K)
		var sl: Array = slots[i]
		var at := Vector2((bw - (sl[2] * cw + (sl[2] - 1) * GAP)) / 2 + sl[1] * (cw + GAP),
			top + sl[0] * (ch + GAP) + (frame_gap if i >= plain else 0.0))
		c.position = at - c.size * (1 - K) / 2
		if i >= plain:
			var sq := Rect2(at, Vector2(cw, cw))
			bonus_rect = sq if bonus_rect.size == Vector2.ZERO else bonus_rect.merge(sq)
		$Box/Chips.add_child(c)
		_chips.append(c)
		if from != Vector2.INF and Juice.on():
			var to := c.position
			c.position = from - c.size / 2
			c.scale = Vector2.ONE * K * 0.2
			var out := c.create_tween().set_parallel(true).set_ease(Tween.EASE_OUT)
			out.tween_property(c, "position", to, 0.34).set_trans(Tween.TRANS_CUBIC).set_delay(i * 0.03)
			out.tween_property(c, "scale", Vector2.ONE * K, 0.34).set_trans(Tween.TRANS_BACK).set_delay(i * 0.03)
	if bonus > 0:
		_bonus_frame(bonus_rect.grow(6))
	_spotlight()
	# Each die tumbles, holds on its face, then fades off the element.
	for i in _chips.size():
		var die: Control = _chips[i].get_meta("die")
		var t0 := i * STAGGER
		var tw := create_tween()
		tw.tween_interval(t0)
		tw.tween_callback(Sfx.play.bind("die"))
		for k in [[-18.0, 1.12], [14.0, 0.94], [-8.0, 1.06], [0.0, 1.0]]:
			tw.tween_property(die, "rotation_degrees", k[0], TUMBLE / 4).set_trans(Tween.TRANS_SINE)
			tw.parallel().tween_property(die, "scale", Vector2(k[1], k[1]), TUMBLE / 4).set_trans(Tween.TRANS_SINE)
		tw.tween_interval(PAUSE)
		tw.tween_property(die, "modulate:a", 0.0, 0.18)
		tw.parallel().tween_property(_chips[i].get_meta("face"), "modulate:a", 1.0, 0.18)
	var hurry := Hurry.on(self)  # a tap (on Gather, or anywhere) lands them
	var last := (_chips.size() - 1) * STAGGER + TUMBLE + PAUSE + 0.3
	var show := create_tween()
	show.tween_interval(last)
	show.tween_callback(func():
		_rolled = true
		hurry.queue_free())


## The starting station's pill over the dice. Returns the room it takes past the title's.
func _station_pill(bw: float) -> float:
	var pill := station_pill(station)
	pill.name = "Station"
	pill.set_meta("cmp", "roll:station")
	pill.position = Vector2((bw - pill.size.x) / 2, 14)
	_box.add_child(pill)
	return 20.0


## A station's icon and name on its colour, its text px tall (a beaten station's window too), at most w wide.
static func station_pill(station: String, px := 20, w := INF) -> Panel:
	var pill := Panel.new()
	var k := px / 20.0
	pill.add_theme_stylebox_override("panel", Tok.box(Tok.station_color(station).darkened(0.2), 21 * k, 2.5, Tok.GOLD, 6, 2, Color(0, 0, 0, 0.4)))
	var ic := Tok.icon(Catalog.station(station).emoji, 28 * k)
	var text := Draft.short(station)
	px = Tok.fit_px(text, Tok.font(900), px, w - 68 * k)  # Old Growth Forest is long
	var l := Tok.label(text, px, Color.WHITE, 900)
	var tw := Tok.font(900).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	pill.size = Vector2(tw + 68 * k, 42 * k)
	ic.position = Vector2(14, 7) * k
	l.position = Vector2(50 * k, 0)
	l.size = Vector2(tw + 2, 42 * k)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pill.add_child(ic)
	pill.add_child(l)
	Juice._ignore_mouse(pill)
	return pill


## The station's elements, as a station's header shows them, at the window's
## top; the title goes under them. Returns their height.
func _pool(bw: float) -> float:
	var l := Tok.label("ELEMENTS FOUND HERE:", 12, Tok.PARCH_NOTE, 800)
	l.add_theme_font_override("font", Tok.font(800, 2))
	l.position = Vector2(18, 14)
	_box.add_child(l)
	var h := 0.0
	for chip: Control in StationScreen.element_row(Catalog.station(pool), size.x):
		chip.position += Vector2((bw - size.x) / 2, 40)  # where they'd be on the screen
		Juice._ignore_mouse(chip)
		_box.add_child(chip)
		h = chip.size.y
	var line := ColorRect.new()
	line.color = Tok.LINE
	line.position = Vector2(14, 40 + h + 12)
	line.size = Vector2(bw - 28, 1.5)
	line.mouse_filter = MOUSE_FILTER_IGNORE
	_box.add_child(line)
	$Box/Title.position.y += 40 + h + 12
	return 40 + h + 12


## A rolled element: the white chip (suit border, number, badge, name),
## with the die face over it until the reveal.
func _chip(r: Dictionary) -> Control:
	var sym: String = r.sym
	var color := Color(Data.t("ELEMENT_COLOR").get(sym, "#8a94a6"))
	var c := Control.new()
	c.size = Vector2(CHIP, CHIP + 17)
	if sym == "?":  # the top breakpoint's Unknown Element: never a die
		c.add_child(LockInReward.unknown_square(CHIP))
		for part in ["die", "face"]:
			var none := Control.new()
			c.add_child(none)
			c.set_meta(part, none)
		return c
	var face := Control.new()  # everything revealed (faded in)
	face.size = c.size
	face.modulate.a = 0
	var sq := Panel.new()
	sq.add_theme_stylebox_override("panel", Tok.box(Color.WHITE, 12, 6, color))
	sq.size = Vector2(CHIP, CHIP)
	c.add_child(sq)
	c.add_child(face)
	if StationScreen.is_token(sym):  # Draft & Craft: the suit itself
		var g := Tok.icon("suitdisc:" + sym, CHIP * StationScreen.TOKEN)
		g.position = Vector2.ONE * CHIP * (1 - StationScreen.TOKEN) / 2
		face.add_child(g)
		_die(c, face, r)
		return c
	var s := Tok.label(sym, 32, Tok.ELEMENT_INK, 800)
	Tok.centre_name(s, CHIP, 18, 36)
	face.add_child(s)
	var num := Tok.label(str(int(Data.t("ATOMIC_NUMBER").get(sym, 0))), 12, color, 800)
	num.position = Vector2(12, 8)
	face.add_child(num)
	var nm := Tok.label(Data.t("ELEMENT_NAMES").get(sym, sym), 10.5, Color.BLACK, 700)
	Tok.centre_name(nm, CHIP, 56, 14)
	face.add_child(nm)
	var suit: String = Data.t("ELEMENT_SUIT").get(sym, "")
	if suit != "":
		var b := Panel.new()
		b.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		b.position = Vector2(CHIP - 6 + 7 - 20, -7 + 6)
		b.size = Vector2(20, 20)
		b.add_child(Tok.icon("suitdisc:" + suit, 20))
		face.add_child(b)
	_die(c, face, r)
	return c


## .rc-die: the face's pips on a dark square, over the chip till it's revealed.
func _die(c: Control, face: Control, r: Dictionary) -> void:
	var die := Control.new()
	die.size = Vector2(CHIP, CHIP)
	die.pivot_offset = die.size / 2
	var pips: Array = PIPS[int(r.face)]
	die.draw.connect(func():
		die.draw_style_box(Tok.box(Tok.SUNKEN, 12, 2, Tok.LINE), Rect2(Vector2.ZERO, die.size))
		for p in pips:
			var at := Vector2([0.2, 0.5, 0.8][p % 3], [0.2, 0.5, 0.8][p / 3]) * CHIP
			die.draw_circle(at, CHIP * 0.3 * 0.45 / 2 * 1.6, PIP))
	c.add_child(die)
	c.set_meta("die", die)
	c.set_meta("face", face)


## The bonus dice's frame (the user, 2026-11-22): gold round all of them,
## behind the chips, a "+" circle at its top-right.
func _bonus_frame(r: Rect2) -> void:
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", Tok.box(Color("#4a3410"), 16, 4, Tok.GOLD, 6, 0, Color(1, 0.84, 0.47, 0.45)))
	frame.position = r.position
	frame.size = r.size
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	$Box/Chips.add_child(frame)
	$Box/Chips.move_child(frame, 0)
	var plus := Panel.new()
	plus.add_theme_stylebox_override("panel", Tok.box(Tok.GOLD, 14, 2, Color("#4a3410")))
	plus.size = Vector2(28, 28)
	plus.position = r.position + Vector2(r.size.x - 12, -16)  # out past the last chip's suit badge
	plus.mouse_filter = MOUSE_FILTER_IGNORE
	var pl := Tok.label("+", 22, Tok.PARCH_INK, 900)
	Tok.centre_name(pl, 28, -2, 28)
	pl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	plus.add_child(pl)
	$Box/Chips.add_child(plus)


## Collect: each chip flies to the Inventory button, shrinking into it; the
## card fades away underneath.
func _on_collect(ev: InputEvent) -> void:
	if Tap.tap(ev):
		collect()


## The hub's centre circle reads Gather (App.home_face()) and shows through
## the dim in a gold spotlight ring: a second tap there collects too (the
## user, 2026-11-26: tap twice to gather).
func _spotlight() -> void:
	var home: Control = App.current.hub.button("home") if App.current else null
	if home == null:
		return
	var r := home.get_global_rect().grow(6)
	var m := ShaderMaterial.new()
	m.shader = SPOT
	m.set_shader_parameter("shade", $Dim.color)
	m.set_shader_parameter("hole_pos", r.position - global_position)
	m.set_shader_parameter("hole_size", r.size)
	m.set_shader_parameter("radius", r.size.x / 2)
	$Dim.material = m
	var ring := Panel.new()
	ring.name = "Gather"
	ring.set_meta("cmp", "roll:gather")
	ring.add_theme_stylebox_override("panel", Tok.box(Color.TRANSPARENT, r.size.x / 2, 4, Tok.GOLD))
	ring.position = r.position - global_position
	ring.size = r.size
	ring.gui_input.connect(_on_collect)
	add_child(ring)


## Collect (the hub's Gather): the chips fly into the Inventory.
func collect() -> void:
	if not _rolled or collecting:
		return
	collecting = true
	if App.current:
		App.current.sync_hub()
	Juice.buzz()
	var fade := create_tween()
	fade.tween_property(_box, "modulate:a", 0.0, 0.22)
	fade.parallel().tween_property(get_child(0), "modulate:a", 0.0, 0.22)
	if has_node("Gather"):
		fade.parallel().tween_property($Gather, "modulate:a", 0.0, 0.22)
	for i in _chips.size():
		var c := _chips[i]
		var at := c.global_position
		c.reparent(self)
		c.global_position = at
		Juice.fly_to(c, App.current.hub.button_global_center("inv") if App.current else fly_to, i)
	var end := create_tween()
	end.tween_interval((_chips.size() - 1) * 0.045 + 0.5)
	end.tween_callback(func():
		done.emit()
		queue_free())
