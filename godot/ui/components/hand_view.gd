## The hand at a challenge: every card's full width, none over its neighbours. A phone: up to 5
## in a row; more are two rows, 4 + 2 to 4 + 4, then 5 + 4 and 5 + 5 (rows_of),
## the top row's names tucked under the bottom one. A tablet: one row. A tap picks a card, another tap puts
## it back (lift(name): the screen keeps the picks, DisplayMatScreen). Picks rise a little, ticked and
## edged green, in their own places; the row above the hand shows the last one. A tap on the hand's blank space: lift("") (let go of them all).
class_name HandView
extends Control

signal lift(name: String)  # a card tapped (pick or put back); "": a blank tap, let go of all

@export var per_row := 5
@export var full_w := 150.0  # full_card's width (a capstone's landscape card: full_cap_w)
@export var full_cap_w := 260.0

@export var deal_stagger := 0.09  # entering a check: one card after another,
@export var deal_time := 0.32  # each flying up from below into its place

const SIDE := 4.0  # from the screen's edge
const GAP := 3.0
const TALL := 1.8  # a card's height by its width, room allowing
const TUCK := 22.0  # the top row's feet under the bottom one: a name's height
const LIFT := 8.0  # a pick raised this much

var one_row := false  # a tablet: the whole hand in one row (the user, 2026-12-04)
var picks: Array = []
var zero: Array = []  # the cards a station's rule makes score 0
var _cw := 0.0  # a card's width (show_hand)
## The cards built so far, reused by the next show_hand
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


func show_hand(names: Array, picked: Array = []) -> void:
	if deal_at >= 0:  # held: silent till it's dealt
		var fresh := names.filter(func(n): return not _last.has(n))
		for i in (fresh.size() if fresh.size() <= 2 else 0):  # a card or two drawn: a flick each; the hand dealt: silent (the user, 2026-12-17)
			get_tree().create_timer(i * 0.07, false).timeout.connect(Sfx.play.bind("deal"))
		if fresh.is_empty() and _kept.is_empty() and not names.is_empty():  # back from the deck or another panel: one soft brush (the user, 2026-12-13)
			Sfx.play("hand")
	picks = picked
	zero = []
	if DraftStations.rule(Game.state) != "":
		zero = names.filter(func(n): return Mat.zeroes(Game.state, Mat.on_mat(Game.state) + [Mat.card(Game.state, n)]).has(n))
	set_meta("quiet", true)  # a blank tap: no button's sound
	set_meta("cmp", "hand")  # the tutorial points at the hand
	if not gui_input.is_connected(_blank):
		gui_input.connect(_blank)
	for c in get_children():
		c.set_meta("old", true)
	_rows(names)
	for c in get_children():  # kept for when they show again
		if c.has_meta("old"):
			remove_child(c)
	for k in _kept.keys():  # a card gone from the hand: its nodes go too
		if not names.has(_kept[k].get_meta("hand")):
			_kept[k].queue_free()
			_kept.erase(k)


func _rows(names: Array) -> void:
	_note_arrivals(names)
	if names.is_empty():
		return
	var rows: Array = [names] if one_row else rows_of(names)
	var per := names.size() if one_row else per_row  # a phone's cards: the same width however many
	var w := (size.x - 2 * SIDE - (per - 1) * GAP) / per
	var h := minf(w * TALL, (size.y - LIFT + (rows.size() - 1) * TUCK) / rows.size())
	if one_row:  # few cards: no wider than their height asks
		w = minf(w, h / TALL)
	_cw = w
	for r in range(rows.size() - 1, -1, -1):  # the bottom row last: its picks rise over the row above
		var row: Array = rows[r]
		var x := (size.x - row.size() * w - (row.size() - 1) * GAP) / 2
		for i in row.size():
			var card := _card(row[i], Vector2(x + i * (w + GAP), size.y - h - r * (h - TUCK)), Vector2(w, h), r * TUCK)
			_dealt_in(card, names.find(row[i]))


## The bottom row, then the one above it: the 5th to 8th cards build the top one, the 9th joins the
## bottom, the 10th the top.
static func rows_of(names: Array) -> Array:
	if names.size() <= 5:
		return [names]
	return [names.slice(0, 4) + names.slice(8, 9), names.slice(4, 8) + names.slice(9)]


## One card, in its place at `at`, `hid` of its foot under the bottom row.
func _card(nm: String, at: Vector2, sz: Vector2, hid: float) -> BandCard:
	if picks.has(nm):
		at.y -= LIFT
	var card: BandCard = _kept_node("%s|%s|%s|%s|%s" % [nm, sz, zero.has(nm), hid, DraftGalactic.effects(Game.state, nm).size()], func():  # an effect gained: built again
		var made := BandCard.of(nm, {"hand": true, "tucked": hid, "zero": zero.has(nm)})
		made.size = sz
		made.set_meta("quiet", true)  # its own pick sound, not a button's too
		made.gui_input.connect(func(ev): if Tap.tap(ev): lift.emit(nm))
		return made)
	card.position = at
	card.picked = picks.has(nm)
	card.mouse_filter = MOUSE_FILTER_STOP
	card.set_meta("hand", nm)
	card.remove_meta("old")
	if card.get_parent():
		move_child(card, -1)
	else:
		add_child(card)
	return card


## A node built once for `key` (make.call()) and kept for the next show_hand;
## it comes back clean: no rise still running.
func _kept_node(key: String, make: Callable) -> Control:
	var n: Control = _kept.get(key)
	if n == null:
		n = make.call()
		n.set_meta("kept", true)
		_kept[key] = n
		return n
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
## all), its picture the hand cards' size (the user, 2026-11-28).
func full_card(nm: String) -> CardPop:
	var cap: bool = Data.t("ITEM_TIER").get(nm, "") == "CAPSTONE"
	return CardPop.side_card(nm, full_cap_w if cap else full_w, true, maxf(44.0, _cw - 8) if _cw > 0 else 0.0)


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
