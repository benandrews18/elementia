## The hand at a check (card playing, PLAN.md work queue 5): its cards
## fanned like a card game's hand, in two rows of up to 5 (the user,
## 2026-11-23: portrait has the height, and fewer cards a row show more of
## each), each tilted along an arc. Each card overlaps the next one's left
## side, so every card's right side shows: its suits, its tier (the user, 2026-12-11,
## who chose it over the stations and points showing). A tap picks a card, another tap puts it back
## (lift(name): the screen keeps the picks, DisplayMatScreen). Picks sit
## raised and ticked in the fan; the last one tapped is over the others, just
## big enough to read its name (the user, 2026-12-03; its components are in the
## row above the hand). A ⭐ marks cards of a known collection the hand can
## finish. A tap on the hand's blank space: lift("") (let go of them all).
class_name HandView
extends Control

signal lift(name: String)  # a card tapped (pick or put back); "": a blank tap, let go of all

@export var card_w := 129.0  # at most: smaller when the two rows need it (112 until the user, 2026-12-10: 15% bigger)
@export var per_row := 5
@export var tilt_deg := 3.0  # per card from the row's middle
@export var arc := 1.5  # px each card drops from the middle, by its distance squared
@export var row_overlap := 0.3  # of a card's height: the back row tucked under the front one when short of room (the user, 2026-11-29: further, room for the viewer row)
@export var full_w := 150.0  # full_card's width (a capstone's landscape card: full_cap_w)
@export var full_cap_w := 260.0

@export var deal_stagger := 0.09  # entering a check: one card after another,
@export var deal_time := 0.32  # each flying up from below into its place

const NAME_W := 96.0  # the last pick at least this wide: its name easy to read
const SMALL := 72.0  # narrower: no name

var one_row := false  # a tablet: the whole hand in one row (the user, 2026-12-04)
var foot_side := 0.0  # kept clear at each end of the front row
var front_spread := false  # the front row spaced across the full width all the same (its cards still sized by foot_side): the corner buttons over its ends (the user, 2026-12-18: its names were hidden)
var front_clear := false  # cards small enough that the front row hides none of its icons
var top := ""  # the pick over the others
var picks: Array = []  # picked: raised (two or more: ticked)
var starred := {}  # card name -> its collection's id: its ⭐
var zero: Array = []  # the cards a station's rule makes score 0
var _cw := 0.0  # the fan's card width (show_hand)
## The fan cards built so far, reused by the next show_hand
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


func show_hand(names: Array, picked: Array = [], stars := {}, last_tap := "") -> void:
	if deal_at >= 0:  # held: silent till it's dealt
		var fresh := names.filter(func(n): return not _last.has(n))
		for i in (fresh.size() if fresh.size() <= 2 else 0):  # a card or two drawn: a flick each; the hand dealt: silent (the user, 2026-12-17)
			get_tree().create_timer(i * 0.07).timeout.connect(Sfx.play.bind("deal"))
		if fresh.is_empty() and _kept.is_empty() and not names.is_empty():  # back from the deck or another panel: one soft brush (the user, 2026-12-13)
			Sfx.play("hand")
	top = last_tap if picked.has(last_tap) else ""
	picks = picked
	starred = stars
	zero = []
	if DraftStations.rule(Game.state) != "":
		zero = names.filter(func(n): return Mat.zeroes(Game.state, Mat.on_mat(Game.state) + [Mat.card(Game.state, n)]).has(n))
	set_meta("quiet", true)  # a blank tap: no button's sound
	set_meta("cmp", "hand")  # the tutorial points at the fan
	if not gui_input.is_connected(_blank):
		gui_input.connect(_blank)
	for c in get_children():
		c.set_meta("old", true)
	_fans(names)
	for c in get_children():  # kept for when they show again
		if c.has_meta("old"):
			remove_child(c)
	for k in _kept.keys():  # a card gone from the hand: its nodes go too
		if not names.has(_kept[k].get_meta("hand")):
			_kept[k].queue_free()
			_kept.erase(k)
	for c in get_children():
		if c.get_meta("hand") == top:
			move_child(c, -1)


func _fans(names: Array) -> void:
	_note_arrivals(names)
	var n := names.size()
	if n == 0:
		return
	var rows: Array = [names] if one_row or n <= per_row and n * (card_w + 6) <= size.x - 16 - 2 * foot_side else [names.slice(0, n - n / 2), names.slice(n - n / 2)]
	var cw := minf(card_w, (size.y - 8 - (arc * 20.25 if one_row else 0.0)) / (rows.size() * (1.0 - row_overlap) + row_overlap) / 1.4)
	if one_row:  # a big hand: narrower cards, at least 60% of each showing
		cw = minf(cw, (size.x - 16 - 2 * foot_side) / (1 + 0.6 * (n - 1)))
	elif front_clear and rows.size() == 2:
		cw = minf(cw, (size.x - 16 - 2 * foot_side) / (1 + 0.9 * (mini(rows[1].size(), 3) - 1)))
	_cw = cw
	var ch := cw * 1.4
	var gap := minf(ch + 4, size.y - 8 - ch)  # foot to foot: apart when there's room, else tucked
	for r in rows.size():  # the back row first: the front one over it
		var foot := size.y - 6 - (rows.size() - 1 - r) * gap
		_fan(rows[r], cw, foot, 0 if r == 0 else rows[0].size(), foot_side if r == rows.size() - 1 and not front_spread else 0.0)


## One row, its cards' feet on `foot`.
func _fan(names: Array, cw: float, foot: float, first := 0, ends := 0.0) -> void:
	var n := names.size()
	var ch := cw * 1.4
	var lean := sin(deg_to_rad((n - 1) / 2.0 * tilt_deg)) * ch  # the outer cards' tops tip out this far: their corner icons stay on screen
	var step := minf(cw + 6, (size.x - 16 - 2 * maxf(ends, lean) - cw) / (n - 1)) if n > 1 else 0.0
	var x0 := (size.x - (cw + step * (n - 1))) / 2
	var mid := (n - 1) / 2.0
	for i in range(n - 1, -1, -1):  # right to left: each card drawn over the one to its right
		var nm: String = names[i]
		var sz := Vector2(cw, ch)
		if nm == top:
			sz *= maxf(1, NAME_W / cw)
		var o := {"size": true, "star": starred.get(nm, ""), "hand": true, "no_name": sz.x < SMALL, "zero": zero.has(nm)}
		var card := _kept_node("fan|%s|%s|%s|%s|%s|%s" % [nm, starred.get(nm, ""), cw, nm == top, zero.has(nm), DraftGalactic.effects(Game.state, nm).size()], func():  # an effect gained: built again
			var made := ItemCard.make(nm, o)
			made.size = sz
			made.set_meta("quiet", true)  # its own pick sound, not a button's too
			made.gui_input.connect(func(ev): if Tap.tap(ev): lift.emit(nm))
			return made)
		card.size = sz
		card.pivot_offset = Vector2(sz.x / 2, ch)  # tilts from its foot
		var d := i - mid
		card.position = Vector2(x0 + i * step - (sz.x - cw) / 2, foot - ch + (d * d - mid * mid) * arc)  # the outer cards sit lowest
		card.rotation_degrees = d * tilt_deg
		card.mouse_filter = MOUSE_FILTER_STOP
		card.set_meta("hand", nm)
		card.remove_meta("old")
		if card.get_parent():
			move_child(card, -1)
		else:
			add_child(card)
		if picks.has(nm):  # picked: raised; the last tapped a little more (the user, 2026-11-27)
			card.position.y -= 26 if nm == picks.back() else 18
		if picks.has(nm):  # raised and ticked: every pick alike (the user, 2026-11-27)
			var tk := Tok.tick(Color.WHITE, 22, Tok.OK, Tok.CARD)
			tk.position = Vector2(sz.x - 16, -8)
			tk.mouse_filter = MOUSE_FILTER_IGNORE
			tk.set_meta("tick", true)
			card.add_child(tk)
		_dealt_in(card, first + i)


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


## A mat card tapped: the full card (CardPop's side card, components and
## all), its picture the fan cards' size (the user, 2026-11-28).
func full_card(nm: String) -> CardPop:
	var cap: bool = Data.t("ITEM_TIER").get(nm, "") == "CAPSTONE"
	var pic := maxf(44.0, 0.9 * minf(_cw * 0.74, _cw * 1.4 * 0.56))  # ItemCard's picture for a fan card (its _ready)
	return CardPop.side_card(nm, full_cap_w if cap else full_w, true, pic if _cw > 0 else 0.0)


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
