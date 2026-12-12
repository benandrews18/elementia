## The Display Mat's buttons: the row under the mat, its tools between
## checks, and the bottom corners. They are in ui/screens/display_mat.tscn
## (under Body): their looks are there; this places the ones that show.
class_name MatButtons
extends Node

const ROW := DisplayMatScreen.ROW
const LAB := preload("res://assets/icons/u1f9ea.png")
const CLOSE := preload("res://assets/ui/btn_close.webp")

@onready var mat: DisplayMatScreen = get_parent()
@onready var _views := {"elements": $"../Body/Elements", "mat": $"../Body/Mat", "caps": $"../Body/Capstones", "badges": $"../Body/Badges"}
@onready var _fold: Control = $"../Body/Fold"
@onready var _lab: Control = $"../Body/Lab"
@onready var _clear: Button = $"../Body/Clear"
@onready var _layouts: Button = $"../Body/Layouts"
@onready var _help: Control = $"../Body/Help"
@onready var _pass: Control = $"../Body/Pass"
@onready var _collections: Control = $"../Body/Collections"
@onready var _deck: Control = $"../Body/Deck"
var _suits: Control  # Draft & Craft: the suit strip out of the deck


func _ready() -> void:
	for to in _views:
		_views[to].gui_input.connect(func(ev): if Tap.tap(ev) and (mat.view != to or mat._folded()):
			mat.view = to
			if mat._folded():
				mat._fold(false)
			mat._redraw())
	_fold.gui_input.connect(func(ev): if Tap.tap(ev):
		mat._fold(not mat._folded())
		mat._redraw())
	_lab.gui_input.connect(func(ev): if Tap.tap(ev) and App.current:
		if Game.ctx.get("labFromRun", false):
			App.current.lab_flow.exit_run_lab()
		else:
			App.current.lab_flow.open_combo_lab(true))
	_clear.pressed.connect(Game.clear_mat)
	_layouts.pressed.connect(func(): if App.current: LayoutsWindow.show_on(App.current))
	_help.gui_input.connect(func(ev): if Tap.tap(ev) and App.current: App.current.inventory_rules())  # the Inventory & Display tutorial
	_pass.gui_input.connect(func(ev): if Tap.tap(ev): mat.hand.hand_pass())
	_collections.gui_input.connect(func(ev): if Tap.tap(ev): CollectionsWindow.from_button(_collections.get_global_rect()))
	_deck.gui_input.connect(func(ev): if Tap.tap(ev): mat._browse(not mat.browsing))  # the deck view, and back


## The row right under the mat (the user, 2026-12-03): the page's views on
## the left, "?" on the right, all its size; a challenge's Pass beside it and its
## rule in the middle, bigger (the user, 2026-12-04).
## A tablet's hand (block): Pass and "?" go under the views, the rule to the right end.
func _check_row(y: float, block := false) -> void:
	var h = Game.check_hand()
	if h != null:
		mat.put(_pass, Vector2(_right(block) + ROW + 4, y - 4) if block else Vector2(mat.size.x - mat.side - 2 * ROW - 6, y))
		_pass.get_node("Lit").visible = MatHand.pass_hint(h)
		var o = Orders.current(Game.state)
		if Draft.on(Game.state) and mat.rival.is_empty() and Draft.button_cap(Game.state) != "":  # its challenge: the chip beside the meter
			_capstone(y, block)
		elif o != null:
			var k := DisplayMatScreen.ORDER_SCALE * 1.5
			var rule := MatChips._bigger(MatChips._order_chip(o, mat._sc), k)
			rule.size = rule.custom_minimum_size
			rule.position = (Vector2(mat.side + ROW / 2 + 4, y + ROW + 4 + ROW / 2) if block else Vector2(mat.size.x / 2, y + ROW / 2 - 2)) - Vector2(3 + 13.5, 6 + 13.5) * k  # its circle's middle there
			rule.set_meta("cmp", "hand:rule")
			rule.get_child(0).modulate.a = 1.0  # the small one over the mat dims while it has no effect
			rule.get_child(0).gui_input.connect(func(ev): if Tap.tap(ev) and App.current: OrderInfo.open(App.current))
			mat._body.add_child(rule)
	mat.put(_help, Vector2(_right(block) + 2 * (ROW + 4), y - 4) if block else Vector2(mat.size.x - mat.side - ROW, y))
	var x := mat.side
	for to in _views:
		if to == "badges" and Badges.held(Game.state).is_empty():  # Draft & Craft's, once one's won
			continue
		mat.put(_views[to], Vector2(x, y))
		if mat.view == to and not mat._folded():
			_views[to].modulate = Color(0.55, 0.55, 0.55, 0.85)  # showing: greyed
		x += ROW + 4


const CAP_D := 50.0  # the capstone button
const CAP_GAP := 4.0


## Draft & Craft's Capstone Activation button (the user, 2026-12-11), in the
## challenge's place in the middle: the capstone's icon over the suits it costs, as in the
## suit strip, those not all held faded. Active: a tick, no suits, a tap shows its card.
## A tablet: at the left, the suits across from the strip.
func _capstone(y: float, block: bool) -> void:
	var nm := Draft.button_cap(Game.state)
	var active := Mat.caps_on(Game.state).has(nm)
	var suits: Array = [] if active else Data.t("ITEM_SUIT_COST_TABLE").get(nm, [])
	var short := Draft.lacks(Game.state, Draft.build_price(nm).need)
	var d := StationScreen.SUIT_D * Tok.up(1.5)
	var w := 3 * d + 2 * CAP_GAP
	var mid := mat.side + w / 2 if block else mat.size.x / 2
	var top := y + ROW + 2 if block else y - 12
	var circle := MatChips._icon_circle(Data.t("ITEM_EMOJI")[nm], Tok.PARCHMENT, Tok.GOLD, 2)
	circle.scale = Vector2.ONE * CAP_D / circle.size.x
	circle.position = Vector2(mid - CAP_D / 2, top)
	circle.mouse_filter = Control.MOUSE_FILTER_STOP
	circle.set_meta("cmp", "mat:capstone")
	circle.gui_input.connect(func(ev): if Tap.tap(ev): _capstone_tap(nm))
	mat._body.add_child(circle)
	if active:
		var t := Tok.tick(Color.WHITE, 20, Tok.OK, Tok.CARD)
		t.position = circle.position + Vector2(CAP_D - 16, CAP_D - 18)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mat._body.add_child(t)
	for i in suits.size():
		var ring := StationScreen.suit_ring(suits[i], d)
		ring.position = Vector2(mid + (i - (suits.size() - 1) / 2.0) * (d + CAP_GAP) - d / 2, top + CAP_D + 1)
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.modulate.a = 0.35 if short.has(suits[i]) else 1.0
		ring.set_meta("cmp", "mat:capstone:suit%d" % i)
		mat._body.add_child(ring)


## The room its suits take under the row, on a phone.
func cap_room() -> float:
	return CAP_D - 12 + StationScreen.SUIT_D + 5 - ROW - 6 if Draft.on(Game.state) and Game.check_hand() != null and not Tok.wide() and Draft.button_cap(Game.state) != "" else 0.0


func _capstone_tap(nm: String) -> void:
	if mat.playing or App.current == null:
		return
	if Mat.caps_on(Game.state).has(nm):
		App.current.show_card(nm)
	elif not mat.activate(nm):
		mat._show_toast("Not enough elements to activate %s." % nm)


## Between checks, in the row under the mat: the fold in the middle, the Combo
## Lab (or a run's lab's way out) beside "?", and where the mat can be changed
## Clear and 💾 left of it.
func _tool_row(y: float) -> void:
	mat.put(_fold, Vector2((mat.size.x - ROW) / 2, y))
	_fold.get_node("Chevron").scale.y = -1 if mat._folded() else 1  # down when minimised
	var x2 := mat.size.x - mat.side - ROW - 6
	var out: bool = Game.ctx.get("labFromRun", false)
	if out or mat.locked() and not Game._in_check():  # the lab is where combos are tried, with this run's items; never during a check, even before its hand is dealt (the user, 2026-11-26)
		x2 -= ROW
		mat.put(_lab, Vector2(x2, y))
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


## Draw: the mat's Elements page (spend an element on a card), or back.
func _flip_view() -> void:
	if mat.playing:
		return
	mat.view = "mat" if mat.view == "elements" else "elements"
	mat._redraw()


## Collections: in the bottom-left corner (the user, 2026-12-03), or a
## tablet's hand: in the row at y, its size.
func _show_collections(y := -1.0) -> void:
	mat.put(_collections, Vector2(3, corner_y()) if y < 0 else Vector2(_right(), y))  # a tablet: on the right, with Pass and ? over the deck (the user, 2026-12-10)
	_collections.scale = Vector2.ONE * (1.0 if y < 0 else ROW / DisplayMatScreen.CORNER)


## A tablet's right-hand buttons, three over the deck: the first one's x.
func _right(_block := true) -> float:
	return mat.size.x - mat.side - 3 * ROW - 2 * 4


## The deck and what's left in it, in the bottom-right corner or (a tablet) at y.
func _show_deck(left: int, y := -1.0) -> void:
	mat.put(_deck, Vector2(mat.size.x - (3.0 if y < 0 else mat.side) - DisplayMatScreen.CORNER, corner_y() if y < 0 else y))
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
	if is_instance_valid(_suits):
		_suits.queue_free()
	if Draft.on(Game.state) and not mat.browsing:  # the suit strip out of the deck, as Classic's out of Convert (the user, 2026-12-10): a tap, the element side and back
		var c := DisplayMatScreen.CORNER
		_suits = StationScreen.suit_pill(_deck.position + Vector2(c / 2 - 29, c / 2 - 29), _flip_view)
		_suits.set_meta("cmp", "mat:suits")
		if y >= 0:  # a tablet: hung under the deck, clear of the last card's row
			_suits.position = Vector2(_deck.position.x + c - (_suits.size.x - 29) - 14, _deck.position.y + c - 2)
		_deck.get_parent().add_child(_suits)
		_deck.get_parent().move_child(_deck, -1)  # over its strip, both over the hand (by order, never z_index: that shows through the windows and the title screen)


func corner_y() -> float:
	return mat.size.y - mat._hub_h - 6 - DisplayMatScreen.CORNER
