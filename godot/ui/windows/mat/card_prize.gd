## Draft & Craft: a board node's cards (Draft.prize(), the user 2026-12-12): a
## pack's 3, any of them kept, or a single card. Tapped on and off, as on the
## mat; its elements in their place are the other choice (Skip and Gather).
## One button; what's taken hops up and is gone (no Inventory button on the board to fly to: the user, 2026-12-13).
class_name CardPrize
extends Control

const GAP := 14.0
const CHIP := 46.0

var picked: Array = []
var gather := false  # the elements picked, not cards
var _then: Callable
var _prize: Dictionary
var _last := ""  # the card just picked: shown big
var _items := {}  # name -> its card
var _chips: Array = []
var _taken := false


## Every prize waiting, one after another; then `then`.
static func run(app: App, then := Callable()) -> void:
	if Draft.prize(Game.state).is_empty():
		if then.is_valid():
			then.call()
		return
	var p := CardPrize.new()
	p._then = then
	p._prize = Draft.prize(Game.state)
	p.size = app.size
	p.set_meta("cmp", "draft:prize")
	app.add_child(p)
	app.sync_hub()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	gather = not _prize.cards.any(func(n): return Draft.can_take(Game.state, n))  # nothing else to take
	Sfx.play("chime")
	resized.connect(_build)
	_build()
	if Juice.on():
		modulate.a = 0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.2)
		for i in _items.size():
			var c: Control = _items.values()[i]
			c.scale = Vector2.ZERO
			c.create_tween().tween_property(c, "scale", Vector2.ONE, 0.4).set_delay(0.15 + i * 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _build() -> void:
	if _taken:
		return
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_items.clear()
	_chips.clear()
	var dim := ColorRect.new()
	dim.color = Color(4 / 255.0, 6 / 255.0, 10 / 255.0, 0.85)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	dim.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(dim)
	var s := Game.state
	var node: Dictionary = s.draft.nodes[int(_prize.node)]
	var cards: Array = _prize.cards
	var cw := minf(Tok.up(1.35) * (115.0 if cards.size() > 1 else 150.0), (size.x - (cards.size() + 1) * GAP) / maxi(1, cards.size()))
	var sz := Vector2(cw, cw * 1.4)
	var top := size.y * 0.47
	var title := Tok.label("Gold Card!" if not _prize.shine.is_empty() and node.k == "card" else "Top Card!", 28, Tok.GLOW, 900)
	title.add_theme_color_override("font_shadow_color", Color.BLACK)
	title.add_theme_constant_override("shadow_offset_y", 3)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, top - 66)
	title.size = Vector2(size.x, 38)
	if node.k == "pack":
		TierNumeral.in_title(title, "Tier", int(node.tier), "Pack!")
	title.visible = _last == ""  # the big card's in its place
	add_child(title)
	for i in cards.size():
		var n: String = cards[i]
		var free := Draft.can_take(s, n)
		var card := ItemCard.make(n, {"size": true, "level": Draft.next_level(s, n, _prize), "up": free and s.items.has(n)})
		card.size = sz
		card.pivot_offset = sz / 2
		card.position = Vector2((size.x - cards.size() * cw - (cards.size() - 1) * GAP) / 2 + i * (cw + GAP), top)
		Juice._ignore_mouse(card)
		card.set_meta("cmp", "prize:" + n)
		if free:
			card.mouse_filter = MOUSE_FILTER_STOP
			card.gui_input.connect(func(ev): if Tap.tap(ev): _pick(n))
		else:
			MatChoice.maxed(card)
		if n in picked:
			card.add_child(MatChoice.ring(sz))
			card.move_child(card.get_child(-1), 0)
		add_child(card)
		_items[n] = card
	var suits := Draft.gather_suits(s, _prize.from)
	var group := Control.new()
	group.size = Vector2(suits.size() * (CHIP + 8) - 8, CHIP)
	group.position = Vector2((size.x - group.size.x) / 2, top + sz.y + 34)
	group.set_meta("cmp", "prize:gather")
	group.modulate.a = 1.0 if picked.is_empty() else 0.45
	group.gui_input.connect(func(ev): if Tap.tap(ev): _pick(""))
	for i in suits.size():
		var chip := StationScreen.element_chip(suits[i], CHIP)
		chip.get_node("Name").visible = false
		chip.position = Vector2(i * (CHIP + 8), 0)
		Juice._ignore_mouse(chip)
		group.add_child(chip)
		_chips.append(chip)
	if gather:
		group.add_child(MatChoice.ring(group.size))
		group.move_child(group.get_child(-1), 0)
	add_child(group)
	var b := RoundButton.make("Gather" if gather else "Take" if picked.size() < 2 else "Take %d" % picked.size(), Color("#3fb46c") if gather else Color("#8a5ce0"))
	b.disabled = not gather and picked.is_empty()
	b.position = Vector2((size.x - b.size.x) / 2, group.position.y + CHIP + 24)
	b.set_meta("cmp", "prize:take")
	b.pressed.connect(_take)
	add_child(b)
	if _last == "":
		return
	var at: Control = _items[_last]  # the one just picked, big over the row: its cost and what it's for
	var w := minf(size.x * 0.5, 200.0)
	var big := CardPop.side_card(_last, w)
	var k := minf(big.scale.x, (top - 20) / big.size.y)
	big.scale = Vector2.ONE * k
	big.position = Vector2(clampf(at.position.x + cw / 2 - big.size.x * k / 2, 4, size.x - big.size.x * k - 4), top - 10 - big.size.y * k)
	big.set_meta("cmp", "prize:big")
	Juice._ignore_mouse(big)
	add_child(big)


## A card on or off; "": the elements.
func _pick(n: String) -> void:
	if _taken:
		return
	if n == "":
		gather = not gather
		picked.clear()
	else:
		gather = false
		if n in picked:
			picked.erase(n)
		else:
			picked.append(n)
	_last = n if n in picked else ""
	_build()


func _take() -> void:
	if _taken or picked.is_empty() and not gather:
		return
	_taken = true
	var fly: Array = _chips if gather else picked.map(func(n): return _items[n])
	Game.draft_do(Draft.take_prize, [picked])
	Juice.buzz()
	Sfx.play("coin")
	for c in fly:
		c.reparent(self)
		if not gather and c.get_child(0) is Panel and c.get_child(0).has_meta("ring"):
			c.get_child(0).visible = false
	for c in get_children():
		if not c in fly:
			c.create_tween().tween_property(c, "modulate:a", 0.0, 0.22)
	var tw := create_tween()
	tw.tween_interval(0.01)
	if Juice.on():
		for i in fly.size():
			var c: Control = fly[i]
			c.pivot_offset = c.size / 2
			tw.parallel().tween_property(c, "scale", Vector2.ONE * 1.12, 0.14).set_delay(i * 0.06).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(c, "position:y", c.position.y - 46, 0.3).set_delay(i * 0.06).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(c, "modulate:a", 0.0, 0.16).set_delay(0.18 + i * 0.06)
	tw.tween_callback(func():
		var app := App.current
		queue_free()
		run(app, _then))
