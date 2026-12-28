## The capstone button's window (the user, 2026-12-24): small, just over the button, so the
## viewer's row under it shows the capstone. Its button's name, what it does, the elements it
## costs (those you're short of faded) and Activate (faded too: it does nothing then).
## Activate's press is the opener's (MatButtons). Also what any element pays, a pack or a tier 1 item (show_price, MatChoice).
class_name CapConfirm
extends ParchDialog

const SCENE := "res://ui/windows/mat/cap_confirm.tscn"
const LAND_TIME := 0.4
const COST := 38.0  # an element it costs
var cap := ""
var need := {}  # a price of any colour to pay instead of a capstone's
var act := ""  # its button
var places := DraftCaps.CORE  # how many elements a price of any takes
var over := 0.0  # the button's top on the screen
var short: Array = []  # the suits it costs that you're short of
var mix: Array = []  # Space Station's: the elements chosen so far, any 3; Classic: those that pay, for any capstone


static func show_for(on: Control, nm: String, y: float) -> CapConfirm:
	var d: CapConfirm = Tok.make(SCENE)
	d.cap = nm
	d.over = y
	d.size = on.size
	on.add_child(d)
	return d


## Which element pays a price of any colour (the user, 2026-12-26), just over the hub.
static func show_price(on: Control, price: Dictionary, button: String) -> CapConfirm:
	var d: CapConfirm = Tok.make(SCENE)
	d.need = price
	d.act = button
	d.over = on.size.y - HubBar.H
	d.size = on.size
	on.add_child(d)
	return d


## A price's window: the element it would take by itself is in place already, a tap on another swaps it.
func _price_ready() -> void:
	places = int(need[DraftPay.ANY])
	var pay := DraftPay.payment(Game.state, need)
	mix = pay.use.keys() if not pay.use.is_empty() else ["?"]
	$Window.title = "Pay with"
	$Window/Content/Text.visible = false
	$Window/Content/ActRow/Activate/Text.text = act
	$Window/Content/ActRow/Activate.set_meta("cmp", "pack:pay")
	_show_mix()


func _ready() -> void:
	if not need.is_empty():
		_price_ready()
		super()
		return
	var ab := DraftCaps.ability_now(Game.state, cap, "button")
	$Window.title = ab[0]
	$Window/Content/Text.text = ab[1]
	EffectText.of($Window/Content/Text)
	short = DraftPay.lacks(Game.state, DraftPay.cap_price(cap))
	$Window/Content/ActRow/Activate.modulate.a = 1.0 if short.is_empty() else 0.4
	$Window/Content/ActRow/Activate.set_meta("cmp", "cap:activate")
	if not Draft.on(Game.state):
		max_width = 350.0
		mix = DraftPay.suggest(Game.state, DraftPay.cap_price(cap))
		_show_held()
		super()
		return
	if DraftPay.cap_price(cap).has(DraftPay.ANY):
		max_width = 350.0  # each line on one row, so it stays over the button
		_show_mix()
		super()
		return
	for su in Data.t("ITEM_SUIT_COST_TABLE").get(cap, []):
		var ic := Tok.icon("suitdisc:" + su, COST)
		ic.custom_minimum_size = Vector2(COST, COST)
		ic.modulate.a = 0.35 if short.has(su) else 1.0
		$Window/Content/ActRow/Suits.add_child(ic)
	super()


## The Core's choice: a tap on an element puts it in the next of the 3 places, a tap on a place takes it
## out. The lines over them say what this mix does (DraftCaps.core_lines).
func _show_mix() -> void:
	const PICK := 40.0
	var s := Game.state
	var content: Control = $Window/Content
	_clear()
	_say(DraftPay.counted(mix))
	var pay := DraftPay.payment(s, DraftPay.counted(mix))
	for su in Data.t("ELEMENT_SUIT_LABEL").keys() + ["?"]:
		var left := int(Util.get_or(s, "emptyElements", 0)) - int(pay.unknown) if su == "?" else int(Catalog.count(s, su)) - int(pay.use.get(su, 0))
		if su == "?" and int(Util.get_or(s, "emptyElements", 0)) == 0:
			continue
		var can: bool = left > 0 or mix.has(su) if places == 1 else left > 0 if su == "?" else mix.size() < places and DraftPay.lacks(s, DraftPay.counted(mix + [su])).is_empty()
		var b := _disc(StationScreen.unknown_ring(PICK) if su == "?" else Tok.icon("suitdisc:" + su, PICK), PICK, 1.0 if can else 0.35)
		b.add_child(StationScreen.count_bubble(left, Vector2(PICK - 14, -6), 1.2))
		b.set_meta("cmp", "core:pick:" + su)
		if can and (su != "?" or places == 1):  # among several, a "?" pays for a colour you're out of
			b.gui_input.connect(func(ev): if Tap.tap(ev): _mix([su] if places == 1 else mix + [su]))
		content.get_node("Picks").add_child(b)
	for i in places:
		var full := i < mix.size()
		var b := _disc(StationScreen.unknown_ring(COST) if full and mix[i] == "?" else Tok.icon("suitdisc:" + (mix[i] if full else DraftPay.ANY), COST), COST, 1.0 if full else 0.35)
		b.set_meta("cmp", "core:slot%d" % i)
		if full:
			b.gui_input.connect(func(ev): if Tap.tap(ev): _mix(mix.slice(0, i) + mix.slice(i + 1)))
		content.get_node("ActRow/Suits").add_child(b)
	short = [] if mix.size() == places else [DraftPay.ANY]
	$Window/Content/ActRow/Activate.modulate.a = 1.0 if short.is_empty() else 0.4


func _clear() -> void:
	var content: Control = $Window/Content
	for box in [content.get_node("Effects"), content.get_node("Picks"), content.get_node("ActRow/Suits")]:
		box.visible = true
		for c in box.get_children():
			c.visible = false  # freed after this tap, not inside it
			c.queue_free()


const LINE_PX := 13
const ICON := 26.0  # an element beside what it does
const STEP := 13.0  # several of a colour lie over each other
const ICONS_W := ICON + STEP * (DraftCaps.CORE - 1)
const GAP := 8.0

func _line_w() -> float:
	return minf(max_width, size.x - side_margin * 2) - 2 * $Window/Content.position.x - ICONS_W - GAP


## What the Core does with these colours, {suit: n}: a line each, its elements left of it; a faded
## one for each place still empty. The room is the tallest choice's from the start, so nothing moves.
func _say(suits: Dictionary) -> void:
	var box: VBoxContainer = $Window/Content/Effects
	box.visible = cap == "Space Station"
	if not box.visible:
		return
	if box.custom_minimum_size.y == 0:
		box.custom_minimum_size.y = _most_room(box.get_theme_constant("separation"))
	for su in suits:  # in the order they were chosen
		box.add_child(_line(su, int(suits[su]), DraftCaps.core_lines({su: suits[su]}, Game.state)[0]))
	for i in DraftCaps.CORE - mix.size():
		box.add_child(_line(DraftPay.ANY, 1, ""))


## The tallest any 3 elements' lines get.
func _most_room(sep: float) -> float:
	var all: Array = Data.t("ELEMENT_SUIT_LABEL").keys()
	var most := 0.0
	for a in all.size():
		for b in range(a, all.size()):
			for c in range(b, all.size()):
				var lines := DraftCaps.core_lines(DraftPay.counted([all[a], all[b], all[c]]), Game.state)
				most = maxf(most, lines.reduce(func(h, t): return h + maxf(ICON, EffectText.text_h(t, _line_w(), LINE_PX, 0)), (lines.size() - 1) * sep))
	return most


func _line(su: String, n: int, text: String) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", int(GAP))
	row.set_meta("cmp", "core:line:" + su)
	var icons := Control.new()
	icons.custom_minimum_size = Vector2(ICONS_W, ICON)
	icons.size_flags_vertical = SIZE_SHRINK_CENTER
	for i in n:
		var ic := Tok.icon("suitdisc:" + su, ICON)
		ic.position.x = (ICONS_W - ICON - STEP * (n - 1)) / 2 + STEP * i
		icons.add_child(ic)
	icons.modulate.a = 0.35 if text == "" else 1.0
	Juice._ignore_mouse(icons)
	row.add_child(icons)
	if text != "":
		var l := Tok.label(text, LINE_PX, Tok.PARCH_TEXT, 700)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = _line_w()
		l.size_flags_vertical = SIZE_SHRINK_CENTER
		row.add_child(l)
		EffectText.of(l)
	return row


## Classic pays with its elements: those held of the price's colours over it, the most held already in
## place. A tap on one puts it in (for the last of its colour if that's full), a tap on a place takes it out.
func _show_held() -> void:
	const W := 34.0
	var s := Game.state
	var suit: Dictionary = Data.t("ELEMENT_SUIT")
	var price: Array = [DraftPay.ANY, DraftPay.ANY, DraftPay.ANY] if DraftPay.cap_price(cap).has(DraftPay.ANY) else Data.t("ITEM_SUIT_COST_TABLE")[cap]
	var core := price.has(DraftPay.ANY)
	_clear()
	_say(DraftPay.counted(mix.map(func(sym): return suit[sym])))
	var flow := HFlowContainer.new()
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.mouse_filter = MOUSE_FILTER_IGNORE
	flow.size_flags_horizontal = SIZE_EXPAND_FILL
	$Window/Content/Picks.add_child(flow)
	for sym in ConvertTray.held_now():
		if not core and not price.has(suit.get(sym)):
			continue
		var left := int(Catalog.count(s, sym)) - mix.count(sym)
		var of: Array = mix.filter(func(x): return core or suit[x] == suit[sym])
		var room: bool = of.size() < (price.size() if core else price.count(suit[sym]))
		var b := _tile(sym, W, str(left), 1.0 if left > 0 and (room or not core) else 0.35)
		b.set_meta("cmp", "core:pick:" + sym)
		if left > 0 and (room or not core):
			b.gui_input.connect(func(ev): if Tap.tap(ev):
				var to := mix.duplicate()
				if not room:
					to.remove_at(to.rfind(of.back()))
				_held(to + [sym]))
		flow.add_child(b)
	var rest := mix.duplicate()
	for i in price.size():
		var at := rest.find_custom(func(x): return core or suit[x] == price[i])
		var full := at >= 0
		var sym: String = rest.pop_at(at) if full else ""
		var b := _tile(sym, W, "", 1.0) if full else _disc(Tok.icon("suitdisc:" + price[i], COST), COST, 0.35)
		b.size_flags_vertical = SIZE_SHRINK_CENTER
		b.set_meta("cmp", "core:slot%d" % i)
		if full:
			b.gui_input.connect(func(ev): if Tap.tap(ev):
				var to := mix.duplicate()
				to.remove_at(to.rfind(sym))
				_held(to))
		$Window/Content/ActRow/Suits.add_child(b)
	short = [] if rest.is_empty() and mix.size() == price.size() else [DraftPay.ANY]
	$Window/Content/ActRow/Activate.modulate.a = 1.0 if short.is_empty() else 0.4


func _held(to: Array) -> void:
	Sfx.play("pick")
	mix = to
	_show_held()


func _tile(sym: String, w: float, count: String, alpha: float) -> Control:
	var c := ConvertTray.box(sym, w, count)
	if count != "":
		c.get_child(c.get_child_count() - 1).add_theme_color_override("font_color", Tok.PARCH_INK)
	var hold := _disc(c, w, alpha)
	hold.custom_minimum_size.y = w + (14.0 if count != "" else 0.0)
	return hold


func _mix(to: Array) -> void:
	Sfx.play("pick")
	mix = to
	_show_mix()


func _disc(c: Control, px: float, alpha: float) -> Control:
	var hold := Control.new()
	hold.custom_minimum_size = Vector2(px, px)
	hold.size_flags_vertical = SIZE_SHRINK_CENTER
	Juice._ignore_mouse(c)
	c.modulate.a = alpha
	hold.add_child(c)
	return hold


func _layout() -> void:
	super()
	$Window.position.y = maxf(20, over - $Window.size.y - 6)


## Activated: it shrinks and flies onto `to`, the capstone's icon on the mat, hidden till then.
func land_on(to: Control) -> void:
	if not Juice.on() or to == null:
		queue_free()
		return
	Juice._ignore_mouse(self)
	var ref: WeakRef = weakref(to)  # a redraw may free it
	to.modulate.a = 0.0
	to.set_meta("alpha", 0.0)  # through the mat's redraws too (DisplayMatScreen.keep)
	tree_exiting.connect(func():  # however it goes, the icon shows
		var t: Control = ref.get_ref()
		if t:
			t.remove_meta("alpha")
			t.modulate.a = 1.0)
	var win: Control = $Window
	$Window/Close.visible = false
	var dest := App.current.local_rect(to.get_global_rect())
	var k := dest.size.y / win.size.y
	win.pivot_offset = Vector2.ZERO
	var fly := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	fly.tween_property(win, "position", dest.get_center() - win.size * k / 2, LAND_TIME)
	fly.tween_property(win, "scale", Vector2.ONE * k, LAND_TIME)
	fly.chain().tween_callback(func():
		Juice.buzz()
		Sfx.play("stamp")
		var at: Control = ref.get_ref()
		if at:  # it lands with a bounce
			Juice.pop(at, 0.0, 1.5)
		queue_free())
