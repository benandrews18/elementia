## The Display Mat's buttons: the row under the mat, its tools between
## checks, and the bottom corners. They are in ui/screens/display_mat.tscn
## (under Body): their looks are there; this places the ones that show.
class_name MatButtons
extends Node

const ROW := DisplayMatScreen.ROW
const LAB := preload("res://assets/icons/u1f9ea.png")
const CLOSE := preload("res://assets/ui/btn_close.webp")

@onready var mat: DisplayMatScreen = get_parent()
@onready var _views := {"elements": %Elements, "mat": %Mat, "caps": %Capstones, "badges": %Badges}
@onready var _fold: Control = %Fold
@onready var _lab: Control = %Lab
@onready var _clear: Button = %Clear
@onready var _layouts: Button = %Layouts
@onready var _help: Control = %Help
@onready var _collections: Control = %Collections
@onready var _deck: Control = %Deck
var _suits: Control  # Draft & Craft: the element counter at the row's right end
var _suits_y := 0.0


func _ready() -> void:
	for to in _views:
		_views[to].gui_input.connect(func(ev): if Tap.tap(ev) and (mat.view != to or mat.folded()):
			mat.view = to
			if mat.folded():
				mat.fold(false)
			mat._redraw())
	_fold.gui_input.connect(func(ev): if Tap.tap(ev):
		mat.fold(not mat.folded())
		mat._redraw())
	_lab.gui_input.connect(func(ev): if Tap.tap(ev) and App.current:
		if Game.ctx.get("labFromRun", false):
			App.current.lab_flow.exit_run_lab()
		else:
			App.current.lab_flow.open_combo_lab(true))
	_clear.pressed.connect(Game.clear_mat)
	_layouts.pressed.connect(func(): if App.current: LayoutsWindow.show_on(App.current))
	_help.gui_input.connect(func(ev): if Tap.tap(ev) and App.current: App.current.inventory_rules())  # the Inventory & Display tutorial
	_collections.gui_input.connect(func(ev): if Tap.tap(ev): CollectionsWindow.from_button(_collections.get_global_rect()))
	_deck.gui_input.connect(func(ev): if Tap.tap(ev): mat.browse(not mat.browsing))  # the deck view, and back


## The row right under the mat (the user, 2026-12-03): the page's views on
## the left (the challenge's rule is the chip beside the meter: the user, 2026-12-18, it was here too); on the
## right, the deck in a challenge or "?" between them, and Draft & Craft's element counter, under the deck when both show.
func _check_row(y: float) -> void:
	var h = Game.check_hand()
	if h != null and DraftCaps.works(Game.state) and mat.rival.is_empty() and DraftPay.button_cap(Game.state) != "":  # its challenge: the chip beside the meter
		_capstone(y)
	if counts():
		show_suits(y)
	if h != null:
		_show_deck(h.deck.size(), y)
	elif not counts():
		mat.put(_help, Vector2(mat.size.x - mat.side - ROW, y))
	var x := mat.side
	for to in _views:
		if to == "badges" and Badges.held(Game.state).is_empty():  # Draft & Craft's, once one's won
			continue
		if to == "elements" and counts():  # the counter opens it
			continue
		mat.put(_views[to], Vector2(x, y))
		if mat.view == to and not mat.folded():
			_views[to].modulate = Color(0.55, 0.55, 0.55, 0.85)  # showing: greyed
		x += ROW + 4


const CAP_D := 50.0  # the capstone button
const CAP_SUIT := 32.0  # an element it costs
const CAP_LAP := 9.0  # its suits over its rim
const RIM := preload("res://assets/ui/clock_rim.webp")  # the hub's middle button's
const CAP_UP := 26.0  # its top over the row's
const CAP_STEP := deg_to_rad(52)  # between its suits, round it


## The Capstone Activation button (the user, 2026-12-11), in the
## challenge's place in the middle, over the mat's bottom edge: the capstone's icon in
## the hub's brass rim, the suits it costs curved round its foot, a little over the rim, those not all held faded. Active: it and its
## suits glow gold, no tick (the user, 2026-12-20: on the board, its elements count too). A tap shows it in the viewer and, not active yet, opens its window (CapConfirm).
func _capstone(y: float) -> void:
	var nm := DraftPay.button_cap(Game.state)
	var active := Mat.caps_on(Game.state).has(nm)
	var suits: Array = DraftPay.cap_suits(Game.state, nm)
	var short := DraftPay.lacks(Game.state, DraftPay.cap_price(nm))
	var d := CAP_SUIT
	var mid := Vector2(mat.size.x / 2, y - CAP_UP + CAP_D / 2)
	if active:
		mat.body.add_child(_glow(mid, CAP_D + 8, "mat:capstone:glow"))
	var circle := MatChips._icon_circle(Data.t("ITEM_EMOJI")[nm], Tok.PARCHMENT if Mat.look(Game.state, nm) == 0 else ItemCard.LEVELS[Draft.GOLD])
	circle.scale = Vector2.ONE * CAP_D / circle.size.x
	circle.position = mid - Vector2.ONE * CAP_D / 2
	circle.mouse_filter = Control.MOUSE_FILTER_STOP
	circle.set_meta("cmp", "mat:capstone")
	circle.gui_input.connect(func(ev): if Tap.tap(ev): _capstone_tap(nm))
	mat.body.add_child(circle)
	var rim := TextureRect.new()
	rim.texture = RIM
	rim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rim.size = Vector2.ONE * (CAP_D + 8)
	rim.position = mid - rim.size / 2
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rim.set_meta("cmp", "mat:capstone:rim")
	mat.body.add_child(rim)
	for i in suits.size():
		var ring := Tok.icon("suitdisc:" + suits[i], d)
		ring.position = mid + Vector2.DOWN.rotated(((suits.size() - 1) / 2.0 - i) * CAP_STEP) * ((CAP_D + 8 + d) / 2 - CAP_LAP) - Vector2.ONE * d / 2
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.modulate.a = 0.35 if short.has(suits[i]) and not active else 1.0
		if active:
			mat.body.add_child(_glow(ring.position + Vector2.ONE * d / 2, d, "mat:capstone:suitglow%d" % i))
		ring.set_meta("cmp", "mat:capstone:suit%d" % i)
		mat.body.add_child(ring)


## A gold glow round a circle of diameter `dia` centred at `at`.
func _glow(at: Vector2, dia: float, cmp: String) -> Panel:
	var g := Panel.new()
	g.add_theme_stylebox_override("panel", Tok.box(Color(Tok.GOLD_BRIGHT, 0.35), dia / 2 + 3, 3, Tok.GLOW, 10, 0, Color(Tok.GOLD_BRIGHT, 0.7)))
	g.size = Vector2.ONE * (dia + 6)
	g.position = at - g.size / 2
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.set_meta("cmp", cmp)
	return g


## The element counter this far under the deck: its bubbles clear of it.
static func _counter_down() -> float:
	return ROW + (14.0 if Tok.wide() else 3.0)


## The room taken under the row: by the capstone's suits, the element counter.
func cap_room() -> float:
	var counter := _counter_down() - 2 if counts() and Game.check_hand() != null else 0.0
	return maxf(counter, CAP_D - CAP_UP + 4 - CAP_LAP + CAP_SUIT + 5 - ROW - 6 if DraftCaps.works(Game.state) and Game.check_hand() != null and DraftPay.button_cap(Game.state) != "" else 0.0)


func _capstone_tap(nm: String) -> void:
	if mat.playing or App.current == null:
		return
	mat.last_tap = nm
	mat.hand._show_viewer()
	if Mat.caps_on(Game.state).has(nm):
		Sfx.play("pick")
		return
	var at := DisplayMatScreen.find_cmp(mat.body, "mat:capstone")
	var d := CapConfirm.show_for(App.current, nm, App.current.local_rect(at.get_global_rect()).position.y)
	d.pressed.connect(func(b): if b == "Activate" and d.short.is_empty():
		if not mat.activate(nm, d, DraftPay.counted(d.mix)):
			d.close()
			mat.show_toast("Nothing for %s to do right now." % nm))


## Between checks, in the row under the mat: the fold in the middle, the Combo
## Lab (or a run's lab's way out) beside "?", and where the mat can be changed
## Clear and 💾 left of it.
func _tool_row(y: float) -> void:
	mat.put(_fold, Vector2((mat.size.x - ROW) / 2, y))
	_fold.get_node("Chevron").scale.y = -1 if mat.folded() else 1  # down when minimised
	var x2 := mat.size.x - mat.side - ROW - 6
	var out: bool = Game.ctx.get("labFromRun", false)
	if out or mat.locked() and not Game._in_check():  # the lab is where combos are tried, with this run's items; never during a check, even before its hand is dealt (the user, 2026-11-26)
		x2 -= ROW
		mat.put(_lab, Vector2(mat.side + 3 * (ROW + 4) if counts() else x2, y))  # the counter's on the right: after the views
		_lab.get_node("Icon").texture = CLOSE if out else LAB
		_lab.get_node("Icon").material = null if out else Tok.outline(24)
		_lab.set_meta("cmp", "hand:exit" if out else "hand:lab")
		x2 -= 6
	if mat.locked() or mat.view != "mat":
		return
	for b: Button in [_clear, _layouts]:
		x2 -= b.size.x
		mat.put(b, Vector2(x2, y + (ROW - b.size.y) / 2))
		x2 -= 3


## The mat's Elements page, or back.
func _flip_view() -> void:
	if mat.playing:
		return
	mat.view = "mat" if mat.view == "elements" else "elements"
	mat._redraw()


## Collections, in the bottom-left corner: with the item or deck list, not over the hand.
## Not at a station's shop (the user, 2026-12-28).
func _show_collections() -> void:
	if not mat.draft.at_station():
		mat.put(_collections, Vector2(3, mat.size.y - mat.hub_h - 6 - DisplayMatScreen.CORNER))


## The deck and what's left in it, at the right end of the row at y, its size.
func _show_deck(left: int, y: float) -> void:
	mat.put(_deck, Vector2(mat.size.x - mat.side - ROW, y))
	_deck.scale = Vector2.ONE * ROW / DisplayMatScreen.CORNER
	_deck.get_node("Count").text = str(left)
	_deck.self_modulate.a = 0.0 if mat.browsing else 1.0  # in the deck view: the hand, on a green disc
	_deck.get_node("Count").visible = not mat.browsing
	_deck.get_node("Edge").visible = not mat.browsing
	if mat.browsing and not _deck.has_node("Hand"):
		var c := DisplayMatScreen.CORNER
		var disc := Panel.new()
		disc.name = "Hand"
		disc.add_theme_stylebox_override("panel", Tok.box(Color("#1f7a45"), c / 2, 2.5, Tok.GOLD, 0, 3, Color(0, 0, 0, 0.4)))
		disc.size = Vector2(c, c)
		disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ic := Tok.icon("ui:play", c * 0.68)
		ic.position = Vector2(c * 0.16, c * 0.16)
		disc.add_child(ic)
		_deck.add_child(disc)
	elif not mat.browsing and _deck.has_node("Hand"):
		_deck.get_node("Hand").free()  # gone, as on a fresh mat


## Draft & Craft's element counter is on the mat (the Combo Lab has none).
func counts() -> bool:
	return Draft.on(Game.state) and not Game.ctx.get("comboLab", false)


## The counter, all four suits and "?" (the user, 2026-12-13), at the right end of the row
## at y, in a challenge under the deck (again where it was: its counts anew). A tap: the mat's element side and back; over a choice, Convert.
func show_suits(y := _suits_y) -> void:
	_suits_y = y
	var at := Vector2(mat.size.x - mat.side, y + ROW / 2)
	if Game.check_hand() != null:  # the deck has the row's end: under it
		at.y += _counter_down()
	if is_instance_valid(_suits):
		_suits.queue_free()
	_suits = StationScreen.suit_pill(at, func():
		if Game.check_hand() != null:
			ConvertTray.toggle_draw(mat)  # in a challenge: Draw's tray
		elif not mat.draft._draft_cards():
			_flip_view()
		elif not mat.playing and App.current:
			App.current.open_panel("convert"))
	_suits.set_meta("cmp", "mat:suits")
	mat.body.add_child(_suits)


## At a station, what's held in a bar just over the hub (the user, 2026-12-28): each suit and "?" with
## its count beside it. What the picked thing takes is lit, with how many (light_suits). A tap: Convert.
func show_stock(r: Rect2) -> void:
	const D := 30.0
	const GAP := 7.0  # a lit one's glow clear of its count
	if is_instance_valid(_suits):
		_suits.queue_free()
	_suits = Panel.new()
	_suits.add_theme_stylebox_override("panel", Tok.box(Color("#122e3c"), 12, 2, Tok.GOLD, 4, 2, Color(0, 0, 0, 0.4)))
	_suits.position = r.position
	_suits.size = r.size
	_suits.set_meta("cmp", "mat:suits")
	var suits: Array = Data.t("ELEMENT_SUIT_LABEL").keys() + ["?"]
	var cell := (r.size.x - 8) / suits.size()
	for i in suits.size():
		var su: String = suits[i]
		var n := int(Util.get_or(Game.state, "emptyElements", 0)) if su == "?" else DraftPay.held(Game.state, su)
		var l := Tok.label(str(n), 19, Color.WHITE, 900)
		var tw := Tok.font(900).get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		var x := 4 + i * cell + (cell - D - GAP - tw) / 2
		var ring := StationScreen.unknown_ring(D) if su == "?" else StationScreen.suit_ring(su, D)
		ring.position = Vector2(x, (r.size.y - D) / 2)
		ring.set_meta("cmp", "suits:ring:" + su)
		l.position = Vector2(x + D + GAP, 0)
		l.size = Vector2(tw + 2, r.size.y)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.set_meta("cmp", "suits:" + su)
		for c: Control in [ring, l]:
			c.modulate.a = 1.0 if n > 0 else 0.4
			Juice._ignore_mouse(c)
			_suits.add_child(c)
	_suits.gui_input.connect(func(ev): if Tap.tap(ev) and not mat.playing and App.current:
		App.current.open_panel("convert"))
	mat.body.add_child(_suits)


const LIT := preload("res://ui/theme/styles/suit_lit.tres")
const LIT_UP := 1.18  # a lit ring's size


## The element strip's icon for a suit (null: none shown).
func elements_tab() -> Control:
	return _views.elements


func suit_ring(suit: String) -> Control:
	if not is_instance_valid(_suits):
		return null
	for ring: Control in _suits.get_children():
		if ring.get_meta("cmp", "") == "suits:ring:" + suit:
			return ring
	return null


## The counter's suits that pay for the picked card (DraftPay.payment(); {}: none)
## lit (the user, 2026-12-12).
func light_suits(pay: Dictionary) -> void:
	if not is_instance_valid(_suits):
		return
	var on: Array = pay.get("use", {}).keys() + (["?"] if pay.get("unknown", 0) > 0 else [])
	for ring: Control in _suits.get_children():
		var tag: String = ring.get_meta("cmp", "")
		if not tag.begins_with("suits:ring:"):
			continue
		var lit := on.has(tag.trim_prefix("suits:ring:"))
		if ring.has_node("Lit") == lit:
			continue
		ring.pivot_offset = ring.size / 2
		ring.scale = Vector2.ONE * (LIT_UP if lit and not mat.draft.at_station() else 1.0)
		if not lit:
			ring.get_node("Lit").free()
			continue
		var glow := Panel.new()
		glow.name = "Lit"
		glow.add_theme_stylebox_override("panel", LIT)
		glow.position = -Vector2.ONE * 3
		glow.size = ring.size + Vector2.ONE * 6
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.add_child(glow)
		ring.move_child(glow, 0)
		if mat.draft.at_station():  # and how many it takes
			var su := tag.trim_prefix("suits:ring:")
			var take := StationScreen.count_bubble(-int(pay.unknown if su == "?" else pay.use[su]), Vector2(-3, -13))
			take.add_theme_stylebox_override("normal", Tok.box(Tok.BAD, 9, 1.5, Color.WHITE))
			take.set_meta("cmp", "suits:take:" + su)
			ring.add_child(take)
