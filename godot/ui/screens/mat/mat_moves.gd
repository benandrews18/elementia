## The Station Shop's changes of screen, one move for all: into a screen, the shop is pushed off to the
## left and the screen comes in from the right; Back, the other way round. The header, the elements held
## and Convert stay where they are; the bench rises and sinks. And what's paid: from the bar to the thing.
class_name MatMoves

const TIME := 0.28
const TAB := 60.0  # Sell to Craft to Upgrade: only the list, a little
const STAYS := ["draft:beaten", "settings", "mat:suits", "convert", "craft:bench", "sell:bench", "choice:spot"]


## Which of the shop's screens is on ("": none).
static func place(mat: DisplayMatScreen) -> String:
	return Draft.phase(Game.state) if mat.draft._draft_cards() and (mat.draft.shopping() or MatChoice.from_shop()) else ""


static func _shift(mat: DisplayMatScreen, to: String) -> float:
	return -mat.size.x if to == "shop" else mat.size.x


## The screen just drawn comes in; drawn again on the way (a tap), it goes on from where it was, `gone` s in.
static func enter(mat: DisplayMatScreen, from: String, to: String, gone: float) -> void:
	var by := _shift(mat, to)
	if from != "shop" and to != "shop":
		if mat._scroll.visible:
			_slide(mat._scroll, Vector2(TAB if MatTrade.TABS.find(to) > MatTrade.TABS.find(from) else -TAB, 0), Vector2.ZERO, gone)
		return
	for n: Control in mat.body.get_children().filter(func(c): return c is Control):
		if n != mat._qm and not n.get_meta("cmp", "") in STAYS:
			_slide(n, Vector2(by, 0), Vector2.ZERO, gone)
	if mat._scroll.visible:
		_slide(mat._scroll, Vector2(by, 0), Vector2.ZERO, gone)
	elif from in ["sell", "craft", "upgrade", "cards", "galactic"]:  # the list goes with its screen
		mat._scroll.visible = true
		_slide(mat._scroll, Vector2.ZERO, Vector2(-by, 0), gone, func():
			if mat._place == "shop":
				mat._scroll.visible = false
				mat._scroll.scroll_vertical = 0
			mat._scroll.offset_transform_position = Vector2.ZERO)


static func _slide(c: Control, a: Vector2, b: Vector2, gone: float, then := Callable()) -> void:
	c.offset_transform_enabled = true
	c.offset_transform_position = a
	var tw := Juice._tween(c, "offset_transform_position")
	tw.tween_property(c, "offset_transform_position", b, TIME).from(a).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if then.is_valid():
		tw.tween_callback(then)
	if gone > 0:
		tw.custom_step(gone)


## The last screen's things (gone: off the tree by now), out the other side; was: its page's rect and look.
static func leave(mat: DisplayMatScreen, gone: Array, to: String, was: Dictionary) -> void:
	var out := Control.new()
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.size = mat.size
	mat.add_child(out)
	mat.move_child(out, mat.body.get_index())  # under the new one
	var paper := Panel.new()
	paper.add_theme_stylebox_override("panel", was.look)
	paper.position = was.rect.position
	paper.size = was.rect.size
	paper.visible = was.shown
	for n: Control in gone:
		_untag(n)
		if n.get_meta("was", "") == "page":
			paper.add_child(n)
		elif n.get_meta("was", "").ends_with(":bench"):
			mat.add_child(n)
			mat.move_child(n, mat.body.get_index())
			StationScreen.slide(n, false)
		else:
			out.add_child(n)
	out.add_child(paper)
	Juice._ignore_mouse(out)
	_slide(out, Vector2.ZERO, Vector2(-_shift(mat, to), 0), 0, out.queue_free)


## Nothing finds what's leaving by its name any more.
static func _untag(n: Node) -> void:
	if n is Control:
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if n.has_meta("cmp"):
		n.remove_meta("cmp")
	for c in n.get_children():
		_untag(c)


# ---- paying

## The elements a price takes ({suit: n}, "?" too), over their places in the bar: made before it's paid, then pay()'d.
static func coins(mat: DisplayMatScreen, need: Dictionary) -> Array:
	var out := []
	if not Juice.on() or App.current == null:
		return out
	for su in need:
		var ring := mat.buttons.suit_ring(su)
		if ring == null:
			continue
		for i in int(need[su]):
			var c: Control = StationScreen.unknown_ring(ring.size.x) if su == "?" else Tok.icon("suitdisc:" + su, ring.size.x)
			c.set_meta("flying", true)  # not a window (App.window_open)
			App.current.add_child(c)
			Juice._ignore_mouse(c)
			c.global_position = ring.global_position
			c.visible = false
			out.append(c)
	return out


## What `price` takes from the bar; mix: how a price of any colour is paid.
static func cost(price: Dictionary, mix: Dictionary) -> Dictionary:
	if not mix.is_empty():
		return mix
	var p := DraftPay.payment(Game.state, price)
	var need: Dictionary = p.use.duplicate()
	if p.unknown > 0:
		need["?"] = p.unknown
	return need


## They fly to `at` (global) one after another; not paid after all (ok false): gone.
static func pay(of: Array, at: Vector2, ok := true) -> void:
	for i in of.size():
		var c: Control = of[i]
		if not ok:
			c.queue_free()
			continue
		c.visible = true
		c.pivot_offset = c.size / 2
		var tw := c.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw.tween_interval(i * 0.06)
		tw.tween_property(c, "global_position", at - c.size / 2, 0.26)
		tw.tween_property(c, "scale", Vector2.ONE * 0.2, 0.1)
		tw.parallel().tween_property(c, "modulate:a", 0.0, 0.1)
		tw.tween_callback(c.queue_free)


## A sale's elements (their suits: `syms`) fly into the bar, which counts them as they land; then `then`.
static func to_stock(mat: DisplayMatScreen, things: Array, syms: Array, then: Callable) -> void:
	for i in things.size():
		var c: Control = things[i]
		var ring := mat.buttons.suit_ring(syms[i])
		c.pivot_offset = c.size / 2
		if ring:
			Juice.fly_to(c, ring.get_global_rect().get_center(), i, func(): MatCount.bounce(ring))
	var end := mat.create_tween()
	end.tween_interval(maxi(0, things.size() - 1) * 0.045 + 0.5 if Juice.on() else 0.0)
	end.tween_callback(func():
		for c in things:
			if is_instance_valid(c):
				c.queue_free()
		mat.draft.stock_now())
	end.tween_interval(0.35 if Juice.on() else 0.0)  # the new counts, seen
	end.tween_callback(then)
