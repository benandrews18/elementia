## The hand at a check (card playing, PLAN.md work queue 5): its cards
## fanned like a card game's hand, in two rows of up to 5 (the user,
## 2026-11-23: portrait has the height, and fewer cards a row show more of
## each), each tilted along an arc. Each card overlaps the next one's left
## side, so every card's right side shows: its suit pips, its size badge
## (the user, 2026-11-22). A tap picks a card, another tap puts it back
## (lift(name): the screen keeps the picks, DisplayMatScreen). Picks sit
## raised in the fan (two or more with a tick); the last one tapped shows as
## the full card, components and all, big but in its place in the fan (the
## user, 2026-11-26). A ⭐ marks cards of a known collection the hand can
## finish. A tap on the hand's blank space: lift("") (let go of them all).
class_name HandView
extends Control

signal lift(name: String)  # a card tapped (pick or put back); "": a blank tap, let go of all

@export var card_w := 112.0  # at most: smaller when the two rows need it
@export var per_row := 5
@export var tilt_deg := 3.0  # per card from the row's middle
@export var arc := 1.5  # px each card drops from the middle, by its distance squared
@export var row_overlap := 0.3  # of a card's height: the back row tucked under the front one when short of room (the user, 2026-11-29: further, room for the viewer row)
@export var lifted_w := 150.0  # the lifted card's width (a capstone's landscape card: lifted_cap_w)
@export var lifted_cap_w := 260.0
@export var lift_over := 14.0  # the lifted card's top at most this far over the hand's (the buttons' labels are above it)

@export var deal_stagger := 0.09  # entering a check: one card after another,
@export var deal_time := 0.32  # each flying up from below into its place

var foot_side := 0.0  # kept clear at each end of the front row
var lifted := ""
var picks: Array = []  # picked: raised (two or more: ticked)
var starred := {}  # card name -> its collection's id: its ⭐
var _cw := 0.0  # the fan's card width (show_hand)
## The fan cards and lifted cards built so far, reused by the next show_hand
## (review 10: building ~10 cards was most of a tap's time): key -> node.
## Out of the tree between shows; freed with the hand or when their card leaves it.
var _kept := {}
## When the check's deal starts (Time ticks, ms; 0: none). The hand is
## rebuilt on every redraw, so each card works out how far along its own
## fly-in is from this, and a redraw mid-deal doesn't restart it.
static var deal_at := 0
## Cards new since the last redraw (a draw, the refill after a play or a
## discard) rise from below like the deal: name -> when (ms) its rise starts.
static var _arrive := {}
static var _last: Array = []  # the names shown last ([]: a fresh deal, nothing rises)


## Entering a check (the user, 2026-11-23): the hand is dealt in once the
## shutters have parted, `after` seconds from now.
static func deal(after: float) -> void:
	deal_at = 0 if Juice.calm() else Time.get_ticks_msec() + int(after * 1000 / Engine.time_scale)
	_last = []
	_arrive = {}


## The check's opening (the user, 2026-11-23): the hand waits below the
## screen until the challenge window is closed, then deal() brings it in.
static func hold() -> void:
	deal_at = -1
	_last = []
	_arrive = {}


func show_hand(names: Array, lifted_name: String, picked: Array = [], stars := {}) -> void:
	lifted = lifted_name
	picks = picked
	starred = stars
	set_meta("cmp", "hand")  # the tutorial points at the fan
	if not gui_input.is_connected(_blank):
		gui_input.connect(_blank)
	for c in get_children():
		remove_child(c)
		if not c.has_meta("kept"):
			c.queue_free()
	for k in _kept.keys():  # a card gone from the hand: its nodes go too
		if not names.has(_kept[k].get_meta("hand")):
			_kept[k].queue_free()
			_kept.erase(k)
	_note_arrivals(names)
	var n := names.size()
	if n == 0:
		return
	var rows: Array = [names] if n <= per_row and n * (card_w + 6) <= size.x - 16 - 2 * foot_side else [names.slice(0, n - n / 2), names.slice(n - n / 2)]
	var cw := minf(card_w, (size.y - 8) / (rows.size() * (1.0 - row_overlap) + row_overlap) / 1.4)
	_cw = cw
	var ch := cw * 1.4
	var gap := minf(ch + 4, size.y - 8 - ch)  # foot to foot: apart when there's room, else tucked
	var lift_x := -1.0
	var lift_foot := size.y - 4
	for r in rows.size():  # the back row first: the front one over it
		var foot := size.y - 6 - (rows.size() - 1 - r) * gap
		var x = _fan(rows[r], cw, foot, 0 if r == 0 else rows[0].size(), foot_side if r == rows.size() - 1 else 0.0)
		if x >= 0:
			lift_x = x
			lift_foot = foot
	if lift_x >= 0:
		_lifted_card(lifted, lift_x, maxf(lift_foot - ch - 26, -lift_over))  # last: over the whole hand


## One row, its cards' feet on `foot`. Returns the lifted card's centre x
## if it's in this row, else -1.
func _fan(names: Array, cw: float, foot: float, first := 0, ends := 0.0) -> float:
	var n := names.size()
	var ch := cw * 1.4
	var step := minf(cw + 6, (size.x - 16 - 2 * ends - cw) / (n - 1)) if n > 1 else 0.0
	var x0 := (size.x - (cw + step * (n - 1))) / 2
	var mid := (n - 1) / 2.0
	var lift_x := -1.0
	for i in range(n - 1, -1, -1):  # right to left: each card drawn over the one to its right
		var nm: String = names[i]
		var card := _kept_node("fan|%s|%s|%s" % [nm, starred.get(nm, ""), cw], func():
			var made := ItemCard.make(nm, {"size": true, "star": starred.get(nm, ""), "no_name": cw < 96})  # too small for a name clear of the badges: as on the mat
			made.gui_input.connect(func(ev): if Tap.tap(ev): lift.emit(nm))
			return made)
		card.size = Vector2(cw, ch)
		card.pivot_offset = Vector2(cw / 2, ch)  # tilts from its foot
		var d := i - mid
		card.position = Vector2(x0 + i * step, foot - ch + (d * d - mid * mid) * arc)  # the outer cards sit lowest
		card.rotation_degrees = d * tilt_deg
		card.mouse_filter = MOUSE_FILTER_STOP
		card.set_meta("hand", nm)
		card.modulate.a = 1.0
		if nm == lifted:
			card.modulate.a = 0.35  # its place in the fan; the full card is over it
			lift_x = card.position.x + cw / 2
		add_child(card)
		if picks.has(nm):  # picked: raised; the last tapped a little more (the user, 2026-11-27)
			card.position.y -= 26 if nm == picks.back() else 18
		if picks.has(nm):  # raised and ticked: every pick alike (the user, 2026-11-27)
			var tk := Tok.tick(Color.WHITE, 22, Tok.OK, Tok.CARD)
			tk.position = Vector2(cw - 16, -8)
			tk.mouse_filter = MOUSE_FILTER_IGNORE
			tk.set_meta("tick", true)
			card.add_child(tk)
		_dealt_in(card, first + i)
	return lift_x


## The last card tapped: the full card (CardPop's side card), its top where a
## picked card's top is (the user, 2026-11-28: no higher), growing down over
## the hand, shrunk to fit the hand's area; ticked like every pick; a tap
## puts it back.
func _lifted_card(nm: String, centre_x: float, top: float) -> void:
	var room := size.y - 2 - top
	var holder := _kept_node("lifted|%s|%s|%s|%s" % [nm, starred.get(nm, ""), _cw, room], func():
		var full := full_card(nm)
		var sz: Vector2 = full.size * full.scale
		if sz.y > room:  # taller than the room under its top: smaller
			full.scale *= room / sz.y
			Tok.floor_text(full, full.scale.x)
			sz = full.size * full.scale
		var made := Control.new()  # takes the tap (the side card ignores the mouse)
		made.size = sz
		made.mouse_filter = MOUSE_FILTER_STOP
		made.set_meta("cmp", "hand:lifted")
		made.add_child(full)
		if starred.has(nm):  # on the picture's top right, 26 px on screen
			var pic: Control = full.get_node("Card/Icon")
			var star := ItemCard.star_button(26 / full.scale.x, starred[nm])
			star.position = Vector2(pic.size.x - star.size.x * 0.6, -star.size.x * 0.3)
			pic.add_child(star)
		var tk := Tok.tick(Color.WHITE, 22, Tok.OK, Tok.CARD)  # ticked like every pick (the user, 2026-11-28)
		tk.position = Vector2(sz.x - 16, -8)
		tk.mouse_filter = MOUSE_FILTER_IGNORE
		made.add_child(tk)
		made.gui_input.connect(func(ev): if Tap.tap(ev): lift.emit(nm))
		return made)
	holder.set_meta("hand", nm)
	holder.position = Vector2(clampf(centre_x - holder.size.x / 2, 4, size.x - 4 - holder.size.x), top)
	add_child(holder)


## A node built once for `key` (make.call()) and kept for the next show_hand;
## a fan card comes back clean: no tick, no rise still running.
func _kept_node(key: String, make: Callable) -> Control:
	var n: Control = _kept.get(key)
	if n == null:
		n = make.call()
		n.set_meta("kept", true)
		_kept[key] = n
		return n
	for c in n.get_children():
		if c.has_meta("tick"):
			c.free()
	if n.has_meta("rise"):  # get_meta(k, null) errors when k is missing
		var tw = n.get_meta("rise")
		if tw is Tween and tw.is_valid():
			tw.kill()
	return n


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:  # the hand freed: the kept nodes not shown now have no parent to free them
		for k in _kept:
			if is_instance_valid(_kept[k]) and _kept[k].get_parent() == null:
				_kept[k].free()


## The full card (CardPop's side card, components and all) at the lifted
## size, its picture the fan cards' size (the user, 2026-11-28; the mat's
## tapped cards use it too).
func full_card(nm: String) -> CardPop:
	var cap: bool = Data.t("ITEM_TIER").get(nm, "") == "CAPSTONE"
	var pic := maxf(44.0, 0.9 * minf(_cw * 0.74, _cw * 1.4 * 0.56))  # ItemCard's picture for a fan card (its _ready)
	return CardPop.side_card(nm, lifted_cap_w if cap else lifted_w, true, pic if _cw > 0 else 0.0)


## The names not shown last time start rising now, one after another.
func _note_arrivals(names: Array) -> void:
	var now := Time.get_ticks_msec()
	var k := 0
	for nm in names:
		if not _last.is_empty() and not _last.has(nm) and not _arrive.has(nm) and Juice.on():
			_arrive[nm] = now + int(k * deal_stagger * 1000 / Engine.time_scale)
			k += 1
	for nm in _arrive.keys():
		if not names.has(nm):
			_arrive.erase(nm)
	_last = names.duplicate()


## The deal: the k-th card flies up from below the screen into its place,
## from wherever it has got to (a redraw mid-deal picks it up there). A
## card new since the last redraw rises the same way.
func _dealt_in(card: Control, k: int) -> void:
	var nm: String = card.get_meta("hand")
	if _arrive.has(nm):
		_rise(card, _arrive[nm])
		return
	if deal_at == 0:
		return
	if deal_at < 0:  # held: out of sight below
		card.position.y = size.y + 40
		return
	_rise(card, deal_at + int(k * deal_stagger * 1000 / Engine.time_scale))


func _rise(card: Control, start: int) -> void:
	var ts := Engine.time_scale  # the clock is real time; tweens follow the game's speed
	var now := Time.get_ticks_msec()
	var p := clampf(float(now - start) * ts / (deal_time * 1000), 0.0, 1.0)
	if p >= 1.0:
		return
	var to := card.position
	var from := Vector2(to.x, size.y + 40)
	card.position = from.lerp(to, ease(p, 0.4))
	var tw := card.create_tween()
	card.set_meta("rise", tw)
	if now < start:
		tw.tween_interval((start - now) * ts / 1000.0)
	tw.tween_property(card, "position", to, deal_time * (1.0 - p)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _blank(ev: InputEvent) -> void:
	if Tap.tap(ev):
		lift.emit("")
