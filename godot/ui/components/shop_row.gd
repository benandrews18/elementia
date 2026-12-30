## A shop row: the item's icon in a
## dark square, its name and suit-cost badges, its recipe (elements as
## outlined chips, items as icons, joined by "+", a tick on what you have),
## and the Craft button at the right; the pin hangs off the top-left corner.
## The Crafting Bench shows one; the list view a column of them.
## On a bench over the hub (hub_craft) the parts lead by an arrow to the item, big on the right, and there
## is no Craft button: the hub's middle one crafts (App.bench_row()).
class_name ShopRow
extends Control

## The layout is ui/components/shop_row.tscn (the face, icon box, name,
## Craft button and pin, their styles); this fills in the item.
const SCENE := "res://ui/components/shop_row.tscn"
const H := 86.0

@export var can_style: StyleBox
@export var locked_style: StyleBox
@export var locked_color := Color("#7d8899")
@export var pin_on: StyleBox
@export var pin_off: StyleBox

var entry: Dictionary
var on_craft: Callable
var on_pin: Callable
var price = null  # Draft & Craft's, {suit: n} (DraftPay): set, it's a card crafted into the deck, one owned upgraded
var hub_craft := false
var blocked := false  # not now, whatever is held (Duel Mode: the robot's turn)
var can := false  # it can be crafted now
var _room := 0.0  # where the name's line and the recipe end
var plain := false  # the Inventory's row: no have/missing marks


static func make(e: Dictionary, width: float, craft: Callable, pin: Callable, plain_row := false) -> ShopRow:
	var r: ShopRow = Tok.make(SCENE)
	r.plain = plain_row
	r.entry = e
	r.on_craft = craft
	r.on_pin = pin
	r.size = Vector2(width, H)
	r.custom_minimum_size = r.size
	return r


func _ready() -> void:
	var s := RefTree.run()
	var e := entry
	var draft: bool = price != null
	var owned: bool = s.items.has(e.name) and not draft
	var lacks: Array = DraftPay.lacks(s, price) if draft else []
	can = lacks.is_empty() and not blocked if draft else not owned and Catalog.can_craft(s, e) and Game.suit_cost_payable(e.name)
	set_meta("cmp", "row:" + e.name)
	if owned:
		$IconBox.modulate.a = 0.62
	$IconBox/Icon.texture = Data.icon(e.emoji)  # straight on the bench's wood, big (the user, 2026-11-28: no pale face)
	$IconBox/Icon.material = Tok.outline(72)
	_opens_card($IconBox, e.name)  # the picture and the component icons open the full card (the user, 2026-11-26)
	var name_l: Label = $Name
	var left := name_l.position.x
	_room = $Craft.position.x if not owned else size.x - 12
	if hub_craft:
		left = LEFT
		$IconBox.scale = Vector2.ONE * MADE / 72
		$IconBox.position = Vector2(size.x - MADE - 6, (H - MADE) / 2 + 4)
		name_l.position.x = left
		_room = $IconBox.position.x
		var arrow := Tok.icon("⬅️", ARROW)
		arrow.flip_h = true
		arrow.position = Vector2(_room - ARROW - 8, 50)
		arrow.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(arrow)
	name_l.text = e.name
	# Suit-cost badges after the name: lit while the surplus covers them.
	var x := name_l.position.x + name_l.get_theme_font("font").get_string_size(e.name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_l.get_theme_font_size("font_size")).x + 12
	var bare: bool = draft and e.reqs.is_empty()  # only a price: in the recipe's place
	if bare:
		x = left
	var x0 := x
	var reserved: Dictionary = Catalog.needs_of(e.reqs).els
	var seen := {}
	var cost: Array = Data.t("ITEM_SUIT_COST_TABLE").get(e.name, [])
	if draft:
		cost = []
		for su in price:
			for i in int(price[su]):
				cost.append(su)
	for su in cost:
		var k: int = seen.get(su, 0)
		seen[su] = k + 1
		var lit: bool = not lacks.has(su) if draft else owned or Game.suit_surplus(su, reserved) > k
		var b := Panel.new()
		b.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		b.position = Vector2(x, 46 if bare else 6)
		b.size = Vector2(28, 28)
		b.mouse_filter = MOUSE_FILTER_IGNORE
		b.set_meta("cmp", "row:cost:" + su)
		if not lit and not draft:  # short of it: a tap opens Convert, this bench on top (the user, 2026-11-26)
			b.mouse_filter = MOUSE_FILTER_STOP
			b.set_meta("cmp", "tax:short:" + su)
			b.gui_input.connect(func(ev): if Tap.tap(ev) and App.current:  # Convert, a random element of that suit to make (the user, 2026-11-27)
				App.current.open_convert(Data.t("SUIT_CORE_ELEMENTS")[su].pick_random(), e.name))
			Tok.grow_hit(b, 5)
		var g := Tok.icon("suitdisc:" + su, 28)  # the card's suit disc (the user, 2026-11-28); short of it: grey
		if not lit:
			g.material = Tok.grey()
			b.set_meta("short", true)
		b.add_child(g)
		$Badges.add_child(b)
		x += 32
	var fit := minf(1.0, (_room - 6 - x0) / maxf(1.0, x - 4 - x0)) if not owned else 1.0
	$Badges.scale = Vector2(fit, fit)  # never under Craft or the item (Ecosystem's three)
	$Badges.position = Vector2(x0, 20) * (1.0 - fit)
	if hub_craft:
		_room -= ARROW + 8
	_recipe(Vector2(left, 53))
	# Craft (centred down the right edge), or the owned tick.
	var btn: Label = $Craft
	btn.set_meta("cmp", "craft:" + e.name)
	btn.visible = not owned and not hub_craft
	# The pill buttons' 3D green with its gold rim (the user, 2026-11-28: not flat); greyed when it can't craft
	btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	var pill: NineSlice = Tok.make("res://ui/pieces/pill_button.tscn")
	pill.get_node("Text").free()
	pill.mouse_filter = MOUSE_FILTER_IGNORE
	pill.show_behind_parent = true
	pill.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	btn.add_child(pill)
	btn.add_theme_color_override("font_outline_color", Color("#123d22"))
	btn.add_theme_constant_override("outline_size", 5)
	if can:
		btn.mouse_filter = MOUSE_FILTER_STOP
		Tok.grow_hit(btn, 10)  # easier to hit (the user, 2026-11-27)
		btn.gui_input.connect(func(ev): if Tap.tap(ev): on_craft.call(e.name, _tax_anchor(btn)))
	else:
		pill.material = Tok.grey()
		pill.modulate = Color(0.75, 0.75, 0.75)
		btn.add_theme_color_override("font_color", Color("#e6e6e6"))
		btn.add_theme_color_override("font_outline_color", Color("#3a3a3a"))
	if owned and not plain:  # .item.owned::after: a 28px tick, top right (station shops only: the user, 2026-11-27)
		var t := Tok.tick(Color.WHITE, 28, Tok.OK, Tok.CARD)
		t.position = Vector2(size.x - 20, -8)
		$Tick.add_child(t)
	# The pin, off the top-left corner (14px out from inside the border).
	var pinned := Progress.is_pinned(e.name)
	var pin: Panel = $Pin
	if draft:  # no pins there; owned already: what it turns into
		pin.visible = false
		if s.items.has(e.name):
			var up := ItemCard.up_tag(Draft.next_level(s, e.name))
			up.set_meta("cmp", "row:up")
			$IconBox.add_child(up)
			up.reset_size()
			up.position = Vector2((72 - up.size.x) / 2, 54)
		return
	pin.set_meta("cmp", "pin:" + e.name)
	pin.add_theme_stylebox_override("panel", pin_on if pinned else pin_off)
	pin.modulate.a = 1.0 if pinned else 0.5
	if not pinned:
		$Pin/Icon.material = Tok.grey()
	if Game.feeds_tracked(e.name):  # .item-pin-badge: the tracked item's icon; a tap: the To-Do List
		pin.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		pin.modulate.a = 1.0
		$Pin/Icon.material = null
		$Pin/Icon.texture = preload("res://assets/ui/btn_search.webp")
		$Pin/Icon.position = -Vector2(2, 2)
		$Pin/Icon.size = pin.size + Vector2(4, 4)
		pin.gui_input.connect(func(ev): if Tap.tap(ev) and App.current: App.current.open_panel("todo"))
		return
	pin.gui_input.connect(func(ev): if Tap.tap(ev): on_pin.call(e.name))


const LEFT := 10.0
const MADE := 84.0
const ARROW := 32.0

## The hub's Craft. It can't be made yet: what's missing bounces.
func craft() -> void:
	if can:
		on_craft.call(entry.name, _tax_anchor($Craft))
		return
	Sfx.play("unpick")
	for c: Control in $Recipe.get_children() + $Badges.get_children():
		if c.has_meta("short"):
			Juice.pop(c, 0.0, 1.35)


## What a suit cost's picker points at (the user, 2026-11-23): the row's
## suit badges, why it asks; the Craft button when there are none.
func _tax_anchor(btn: Control) -> Rect2:
	var r := Rect2()
	for b in $Badges.get_children():
		r = b.get_global_rect() if r.size == Vector2.ZERO else r.merge(b.get_global_rect())
	return r if r.size != Vector2.ZERO else btn.get_global_rect()


## Planet's 16 elements on the bench: two rows of even chips, no "+", red
## where you're short (a tap opens Convert on it), shrunk to fit beside Craft.
const ROW_OF := 8
func _recipe_rows(els: Array, n: Dictionary, at: Vector2) -> void:
	var s := RefTree.run()
	var px := 12
	var cw := 24.0
	var ch := 19.0
	var gap := 3.0
	var top := at.y - 13
	for i in els.size():
		var sym: String = els[i].name
		var have: bool = plain or Catalog.count(s, sym) >= n.els[sym]
		var color := Color("#1c2b3d") if have else Tok.NEED_INK
		var chip := Tok.label(sym, px, color, 800)
		chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		chip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		chip.add_theme_stylebox_override("normal", Tok.box(Color.WHITE, 6, 1.5, color))
		chip.position = Vector2(at.x + (i % ROW_OF) * (cw + gap), top + (i / ROW_OF) * (ch + gap))
		chip.size = Vector2(cw, ch)
		chip.set_meta("part", sym)
		if not have:
			chip.set_meta("cmp", "need:" + sym)
			chip.set_meta("short", true)
			chip.mouse_filter = MOUSE_FILTER_STOP
			chip.gui_input.connect(func(ev): if Tap.tap(ev) and App.current: App.current.open_convert(sym, entry.name))
		$Recipe.add_child(chip)
	var room := _room - 8 - at.x
	var k := minf(1.0, room / (ROW_OF * cw + (ROW_OF - 1) * gap))
	$Recipe.scale = Vector2(k, k)
	$Recipe.position = Vector2(at.x, top) * (1.0 - k)  # shrinks toward its top-left
	Tok.floor_text($Recipe, k)  # never under MIN_TEXT on screen


## The recipe tokens: elements first (declared order), then items by points,
## each once, "+" between.
func _opens_card(c: Control, item: String) -> void:
	c.mouse_filter = MOUSE_FILTER_STOP
	c.set_meta("opens", item)
	c.gui_input.connect(func(ev): if Tap.tap(ev) and App.current: App.current.show_card(item))


func _recipe(at: Vector2) -> void:
	var e := entry
	var s := RefTree.run()
	var n := Catalog.needs_of(e.reqs)
	var seen := {}
	var toks := []
	for r in e.reqs:
		var k: String = r.kind + ":" + r.name
		if not seen.has(k):
			seen[k] = true
			toks.append(r)
	var pts: Dictionary = Data.t("ITEM_POINTS")
	var els := toks.filter(func(r): return r.kind == "element")
	var items := Util.stable_sort(toks.filter(func(r): return r.kind != "element"), func(a, b): return pts.get(a.name, 0) - pts.get(b.name, 0))
	if els.size() >= 10:  # Planet: 2 rows of 8 (the user, 2026-11-28)
		_recipe_rows(els, n, at)
		return
	var x := at.x
	var first := true
	var convertible := 0
	for v in s.elements.values():
		convertible += int(v) / int(Data.t("CONVERT_RATE"))
	for r in els + items:
		if not first:
			var plus := Tok.label("+", 14, Tok.GLOW, 900)  # on the wood
			plus.position = Vector2(x + 5, at.y + 2)
			$Recipe.add_child(plus)
			x += 5 + 9.9 + 5
		first = false
		var have: bool
		var w: float
		if r.kind == "element":
			have = plain or Catalog.count(s, r.name) >= n.els[r.name]
			var color := Color("#1c2b3d") if have else Tok.NEED_INK
			var tw := Tok.font(800).get_string_size(r.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			w = tw + 22 + 3
			var chip := Label.new()
			chip.text = r.name
			chip.add_theme_font_override("font", Tok.font(800))
			chip.add_theme_font_size_override("font_size", 15)
			chip.add_theme_color_override("font_color", color)
			chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			chip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			var sb := Tok.box(Color.WHITE, 9, 1.5, color, 0, 0)
			sb.shadow_color = Color(0, 0, 0, 0.25)
			sb.shadow_offset = Vector2(0, 2)
			sb.shadow_size = 1
			chip.add_theme_stylebox_override("normal", sb)
			chip.position = Vector2(x, at.y - 3)
			chip.size = Vector2(w, 30)
			$Recipe.add_child(chip)
			var su: String = Data.t("ELEMENT_SUIT").get(r.name, "")
			if su != "":  # its suit disc on the top-left corner, as on the element cards (the user, 2026-11-28)
				var d := Tok.icon("suitdisc:" + su, 15)
				d.position = Vector2(x - 5, at.y - 9)
				$Recipe.add_child(d)
			if not have:  # .tok.el.need: a tap opens Convert with it on the To side
				var sym: String = r.name
				chip.set_meta("cmp", "need:" + sym)
				chip.set_meta("short", true)
				chip.mouse_filter = MOUSE_FILTER_STOP
				chip.gui_input.connect(func(ev): if Tap.tap(ev) and App.current: App.current.open_convert(sym, e.name))
			if not have and convertible > 0:  # "Convert could cover this"
				var cv := TextureRect.new()
				cv.texture = load("res://assets/ui/btn_quark.webp")
				cv.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				cv.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				cv.position = Vector2(x + w - 12, at.y - 13)
				cv.size = Vector2(22, 22)
				cv.mouse_filter = MOUSE_FILTER_IGNORE  # a tap on it reaches the chip
				$Recipe.add_child(cv)
		else:
			have = Catalog.owns(s, r.name)
			w = 26
			var item_ic := Tok.icon(Data.t("ITEM_EMOJI").get(r.name, ""), 26)
			item_ic.position = Vector2(x, at.y)
			item_ic.material = Tok.outline(26.0 * 1.5 / 1.0)  # 1px black outline
			_opens_card(item_ic, r.name)
			if not have:
				item_ic.set_meta("short", true)
			$Recipe.add_child(item_ic)
			var left := Game.uses_left(r.name)
			if left >= 0:  # Hard Mode: uses left under the part (the user, 2026-11-29), no owned tick (most important here)
				var ut := Tok.uses_tag(left, 18)
				ut.position = Vector2(x + (26 - ut.size.x) / 2, at.y + 26 - 6)
				$Recipe.add_child(ut)
				have = false
		if have and not plain:
			var t := Tok.tick(Color.WHITE, 15, Tok.OK, Tok.CARD)
			t.position = Vector2(x + w - 9, at.y - 6)
			$Recipe.add_child(t)
		x += w
	# Never under the Craft button (the user, 2026-11-23): a long recipe shrinks to fit beside it.
	var room := _room - 8 - at.x
	var k := minf(1.3, room / maxf(1.0, x - at.x))  # and grows into the bench's room (the user, 2026-11-28)
	$Recipe.scale = Vector2(k, k)
	$Recipe.position = at * (1.0 - k) + Vector2(0, 13 * (1.0 - k))  # shrinks toward its start, kept on the line's middle

