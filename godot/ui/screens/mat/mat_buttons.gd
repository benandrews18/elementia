## The Display Mat's buttons: the row under the mat, its tools between
## checks, and the bottom corners.
class_name MatButtons
extends Node

@onready var mat: DisplayMatScreen = get_parent()
const GOLD_LINE := Color("#e2b25a")


## The row right under the mat (the user, 2026-12-03): the page's views on
## the left, "?" on the right, all its size; a challenge's Pass beside it and its
## rule in the middle, bigger (the user, 2026-12-04).
## A tablet's hand (block): Pass and "?" go under the views, the rule to the right end.
func _check_row(y: float, block := false) -> void:
	var h = Game.check_hand()
	if h != null:
		_hand_button("pass", null, Vector2(mat.side + DisplayMatScreen.ROW + 4, y + DisplayMatScreen.ROW + 4) if block else Vector2(mat.size.x - mat.side - 2 * DisplayMatScreen.ROW - 6, y), DisplayMatScreen.ROW, mat.hand.hand_pass, MatHand.pass_hint(h))
		var o = Orders.current(Game.state)
		if o != null:
			var k := DisplayMatScreen.ORDER_SCALE * 1.5
			var rule := MatChips._bigger(MatChips._order_chip(o, mat._sc), k)
			rule.size = rule.custom_minimum_size
			rule.position = (Vector2(mat.size.x - mat.side - DisplayMatScreen.CORNER - 6 - 26, y + DisplayMatScreen.WIDE_BLOCK / 2) if block else Vector2(mat.size.x / 2, y + DisplayMatScreen.ROW / 2 - 2)) - Vector2(3 + 13.5, 6 + 13.5) * k  # its circle's middle there
			rule.set_meta("cmp", "hand:rule")
			rule.get_child(0).modulate.a = 1.0  # the small one over the mat dims while it has no effect
			rule.get_child(0).gui_input.connect(func(ev): if Tap.tap(ev) and App.current: OrderInfo.open(App.current))
			mat._body.add_child(rule)
	var help := _help_button()
	help.position = Vector2(mat.side + 2 * (DisplayMatScreen.ROW + 4), y + DisplayMatScreen.ROW + 4) if block else Vector2(mat.size.x - mat.side - DisplayMatScreen.ROW, y)
	mat._body.add_child(help)
	_view_buttons(Vector2(mat.side, y), DisplayMatScreen.ROW)


## The rules "?" (the Inventory & Display tutorial, App.inventory_rules).
func _help_button() -> TextureRect:
	var help := TextureRect.new()
	help.texture = load("res://assets/ui/btn_help.webp")
	help.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	help.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	help.size = Vector2(DisplayMatScreen.ROW, DisplayMatScreen.ROW)
	help.set_meta("cmp", "btn:rules")
	help.gui_input.connect(func(ev): if Tap.tap(ev) and App.current: App.current.inventory_rules())
	return help


## Between checks, in the row under the mat: the fold in the middle, the Combo
## Lab (or a run's lab's way out) beside "?", and where the mat can be changed
## 💾 and Clear left of it.
func _tool_row(y: float) -> void:
	var fold := _tile(DisplayMatScreen.ROW)
	fold.position = Vector2((mat.size.x - DisplayMatScreen.ROW) / 2, y)
	fold.add_child(_chevron())
	fold.set_meta("cmp", "mat:fold")
	Tok.grow_hit(fold, 3)
	fold.gui_input.connect(func(ev): if Tap.tap(ev):
		mat._fold(not mat._folded())
		mat._redraw())
	mat._body.add_child(fold)
	var x2 := mat.size.x - mat.side - DisplayMatScreen.ROW - 6
	var out: bool = Game.ctx.get("labFromRun", false)
	if out or mat.locked() and not Game._in_check():  # the lab is where combos are tried, with this run's items; never during a check, even before its hand is dealt (the user, 2026-11-26)
		x2 -= DisplayMatScreen.ROW
		var lab := _tile(DisplayMatScreen.ROW)
		lab.position = Vector2(x2, y)
		var pic := _card_icon("btn_close.webp") if out else Tok.icon("🧪", 24)
		pic.size = Vector2(24, 24)
		pic.position = Vector2(5, 5)
		lab.add_child(pic)
		lab.set_meta("cmp", "hand:exit" if out else "hand:lab")
		Tok.grow_hit(lab, 3)
		lab.gui_input.connect(func(ev): if Tap.tap(ev) and App.current:
			if out:
				App.current.lab_flow.exit_run_lab()
			else:
				App.current.lab_flow.open_combo_lab(true))
		mat._body.add_child(lab)
		x2 -= 6
	if mat.locked() or mat.view != "mat":
		return
	for b in [["Clear", 0.0, Game.clear_mat], ["💾", 30.0, func(): if App.current: LayoutsWindow.show_on(App.current)]]:
		var text: String = b[0]
		var is_text: bool = b[1] == 0.0
		var bw: float = b[1] if not is_text else Tok.font(800).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 24
		var bh := DisplayMatScreen.ROW if is_text else 30.0
		var btn := _round_button(text if is_text else "", Vector2(bw, bh), 12 if is_text else 13, Tok.GOLD)
		if not is_text:  # 💾 as its Noto image
			var ic: Control = Tok.icon(text, 15)
			ic.position = (Vector2(bw, bh) - ic.size) / 2
			btn.add_child(ic)
		x2 -= bw
		btn.position = Vector2(x2, y + (DisplayMatScreen.ROW - bh) / 2)
		btn.pressed.connect(b[2])
		btn.set_meta("cmp", "btn:" + text)
		mat._body.add_child(btn)
		x2 -= 3


func _round_button(text: String, sz: Vector2, font_px: int, bg: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", Tok.font(900 if font_px >= 18 else 800))
	b.add_theme_font_size_override("font_size", font_px)
	b.add_theme_color_override("font_color", Tok.CARD_INK)
	b.add_theme_color_override("font_pressed_color", Tok.CARD_INK)
	b.add_theme_color_override("font_hover_color", Tok.CARD_INK)
	for k in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(k, Tok.box(bg.darkened(0.08) if k == "pressed" else bg, sz.y / 2, 2, Color("#5c4a20"), 4, 3))
	b.size = sz
	return b


## The fold button's chevron (.mcb-chev: a 9px corner, pointing up).
func _chevron() -> Control:
	var c := Control.new()
	c.position = Vector2(DisplayMatScreen.ROW / 2 - 19, DisplayMatScreen.ROW / 2 - 10)
	c.size = Vector2(38, 20)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var pts := PackedVector2Array([Vector2(13, 7), Vector2(19, 13), Vector2(25, 7)]) if mat._folded() \
			else PackedVector2Array([Vector2(13, 13), Vector2(19, 7), Vector2(25, 13)])  # down when minimised
		c.draw_polyline(pts, GOLD_LINE, 2.5, true))
	return c


## The page's views (the user, 2026-11-28: they were tabs): Elements
## (Convert's button), the Display Mat (a tilted card) and the Capstones
## (a trophy) on tiles like the hand's buttons, px square, 4 apart from at;
## the one showing greyed. Returns the right end.
func _view_buttons(at: Vector2, px: float) -> float:
	var x := at.x
	for t in [["Elements", "elements"], ["Display Mat", "mat"], ["Capstones", "caps"]]:
		var b := _tile(px)
		b.position = Vector2(x, at.y)
		var ic: TextureRect
		match t[1]:
			"elements":
				ic = TextureRect.new()
				ic.texture = load("res://assets/ui/btn_quark.webp")
				ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			"mat":
				ic = _card_icon("card")
			_:
				ic = Tok.icon("🏆", px)
		ic.size = Vector2(px, px) * 0.72
		ic.position = (b.size - ic.size) / 2
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(ic)
		var to: String = t[1]
		if mat.view == to and not mat._folded():
			b.modulate = Color(0.55, 0.55, 0.55, 0.85)  # showing: greyed
		b.set_meta("cmp", "tab:" + t[0])
		Tok.grow_hit(b, 3)
		b.gui_input.connect(func(ev): if Tap.tap(ev) and (mat.view != to or mat._folded()):
			mat.view = to
			if mat._folded():
				mat._fold(false)
			mat._redraw())
		mat._body.add_child(b)
		x += px + 4
	return x


func _tile(px: float) -> Panel:
	var b := Panel.new()
	b.add_theme_stylebox_override("panel", Tok.box(Color("#17334e"), px * 0.16, 2.5, Color("#2d5072"), 3, 2, Color(0, 0, 0, 0.6)))
	b.size = Vector2(px, px)
	return b


## Draw: the mat's Elements page (spend an element on a card), or back.
func _flip_view() -> void:
	if mat.playing:
		return
	mat.view = "mat" if mat.view == "elements" else "elements"
	mat._redraw()


## A white card icon (images/playing_card_icons.png, cut by hand into
## assets/ui), 32px on its long side.
static func _card_icon(n: String) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load("res://assets/ui/" + (n if n.contains(".") else n + ".png"))
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.size = Vector2(32, 32)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## In a bottom corner, as 🔍 and Convert elsewhere (the user, 2026-12-03):
## Collections left; right the deck (or the Inventory's filter).
func _corner(id: String, x: float, rides: Control = null, fn := Callable(), y := -1.0, px := DisplayMatScreen.CORNER) -> void:  # y: not in the corner (a tablet's hand has the width)
	var at := Vector2(x, mat.size.y - mat._hub_h - 6 - px if y < 0 else y)
	if id != "collections":
		_hand_button(id, rides, at, px, fn)
		return
	var b := ItemCard.round_star(px)
	b.position = at
	b.set_meta("cmp", "hand:collections")
	b.gui_input.connect(func(ev): if Tap.tap(ev): CollectionsWindow.from_button(b.get_global_rect()))
	mat._body.add_child(b)


## Pass / the deck: the user's square tile (assets/icons/v2/
## card_<id>.png, the picture is the button), what rides on it (the deck's count).
func _hand_button(id: String, rides: Control, at: Vector2, px: float, fn: Callable, lit := false) -> void:
	var b := TextureRect.new()
	b.texture = load("res://assets/icons/v2/card_%s.png" % id)
	b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	b.position = at
	b.size = Vector2(px, px)
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	Tok.grow_hit(b, 5)
	b.set_meta("cmp", "hand:" + id)
	if lit:
		b.add_child(_lit_ring(px))
	if id == "deck":  # a gold border on the tile, which fills this part of its square picture
		var gold := Panel.new()
		gold.add_theme_stylebox_override("panel", Tok.box(Color.TRANSPARENT, 8, 2.5, Tok.GOLD))
		gold.position = Vector2(0.025, 0.1) * px
		gold.size = Vector2(0.97, 0.775) * px
		gold.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(gold)
	if rides:
		b.add_child(rides)
	b.gui_input.connect(func(ev): if Tap.tap(ev): fn.call())
	mat._body.add_child(b)


## Draw while its page shows: a pale gold ring round the button.
static func _lit_ring(px: float) -> Panel:
	var r := Panel.new()
	r.add_theme_stylebox_override("panel", Tok.box(Color.TRANSPARENT, 14, 3, Color("#ffe08a")))  # round the square tile
	r.position = Vector2(-3, -3)
	r.size = Vector2(px + 6, px + 6)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
