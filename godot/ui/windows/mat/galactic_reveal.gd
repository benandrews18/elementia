## A galactic effect shown on its card (the user, 2026-12-17): over a dim, the
## card as it was; then the change. Planets: its element icons shake and burst
## into the new element. Big Bang: the card bursts, its parts settle, then fly
## into the deck list. Any other: a burst into the card as it is now. Tap to go on.
class_name GalacticReveal
extends Control

signal done

const W := 0.5  # the card's width, of the screen's (its height: CardPick's shape)
const PART_W := 0.28  # Big Bang's parts, up to 3 a row

var id := ""
var _card: ItemCard
var _end_ok := false


## Opens with the card as it is, before the effect is applied: call play() after.
static func open(on: Control, effect: String, name: String) -> GalacticReveal:
	var r := GalacticReveal.new()
	r.id = effect
	r.size = on.size
	r.set_meta("cmp", "galactic:reveal")
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.72)
	bg.size = r.size
	bg.mouse_filter = MOUSE_FILTER_IGNORE
	r.add_child(bg)
	r._card = r._make(name, W * r.size.x)
	r._card.position = (r.size - r._card.size) / 2 - Vector2(0, 40)
	r.add_child(r._card)
	on.add_child(r)
	return r


func _make(name: String, w: float) -> ItemCard:
	var c := ItemCard.make(name, {"size": true})
	c.size = Vector2(w, w * 1.4)  # CardPick's shape
	c.pivot_offset = c.size / 2
	Juice._ignore_mouse(c)
	return c


## The effect applied: shows it. `parts`: cards new in the deck (Big Bang's, a Supernova's).
func play(parts: Array) -> void:
	if not Juice.on():
		_finish()
		return
	await get_tree().create_timer(0.25).timeout
	if DraftGalactic.PLANETS.has(id):
		await _planet()
	elif id == "big_bang":
		await _big_bang(parts)
		_close()
		return
	else:
		await _shake(_card, 0.35)
		_burst(_card)
		var now := _make(parts[0] if not parts.is_empty() else _card.item, W * size.x)
		now.position = _card.position
		_card.queue_free()
		_card = now
		add_child(now)
		_pop(now)
	_finish()


func _planet() -> void:
	var to: Texture2D = Data.icon("suitdisc:" + String(DraftGalactic.PLANETS[id]))
	var pips: Array = _card._pips
	var tw := create_tween().set_parallel()
	for p: Control in pips:
		p.pivot_offset = p.size / 2
		_shake_tw(tw, p, 0.5)
	await tw.finished
	for i in pips.size():
		var p: Control = pips[i]
		var g := p.get_child(0) as TextureRect
		g.texture = to
		p.set_meta("su", DraftGalactic.PLANETS[id])
		Juice.firework(self, get_global_transform().affine_inverse() * p.get_global_rect().get_center())
		Sfx.play("mult", i)
		var t := p.create_tween()
		t.tween_property(p, "scale", Vector2.ONE * 2.2, 0.08)
		t.tween_property(p, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await get_tree().create_timer(0.09).timeout


func _big_bang(parts: Array) -> void:
	await _shake(_card, 0.5)
	var at := _card.position + _card.size / 2
	_burst(_card)
	var t := _card.create_tween().set_parallel()
	t.tween_property(_card, "scale", Vector2.ONE * 1.5, 0.18)
	t.tween_property(_card, "modulate:a", 0.0, 0.18)
	t.chain().tween_callback(_card.queue_free)
	var cards: Array = []
	var per := mini(3, parts.size())
	var gap := 10.0
	for i in parts.size():
		var c := _make(parts[i], PART_W * size.x)
		c.position = at - c.size / 2
		c.scale = Vector2.ONE * 0.2
		add_child(c)
		var row := i / per
		var in_row := mini(per, parts.size() - row * per)
		var x := at.x + (i % per - (in_row - 1) / 2.0) * (c.size.x + gap) - c.size.x / 2
		var y := at.y - c.size.y / 2 + (row - (ceili(parts.size() / float(per)) - 1) / 2.0) * (c.size.y + gap)
		var mv := c.create_tween().set_parallel()
		mv.tween_property(c, "position", Vector2(x, y), 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(i * 0.05)
		mv.tween_property(c, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(i * 0.05)
		cards.append(c)
	Sfx.play("fanfare")
	await get_tree().create_timer(0.45 + parts.size() * 0.05 + 0.9).timeout  # settled, seen
	var to := _deck_at()
	for i in cards.size():
		var c: Control = cards[i]
		var fl := c.create_tween()
		fl.tween_interval(i * 0.07)
		fl.tween_property(c, "position", to - c.size / 2, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		fl.parallel().tween_property(c, "scale", Vector2.ONE * 0.3, 0.38)
		fl.tween_callback(Sfx.play.bind("plink", i))
		fl.tween_property(c, "modulate:a", 0.0, 0.08)
	var bg := get_child(0) as ColorRect
	var out := create_tween()
	out.tween_interval(cards.size() * 0.07 + 0.3)
	out.tween_property(bg, "modulate:a", 0.0, 0.2)
	await out.finished


## Where the deck list is (its header), else the screen's bottom middle.
func _deck_at() -> Vector2:
	var head := _find(App.current, "deck:head")
	if head:
		return get_global_transform().affine_inverse() * (head.get_global_rect().get_center() + Vector2(0, 40))
	return Vector2(size.x / 2, size.y - 80)


static func _find(n: Node, tag: String) -> Control:
	if n.get_meta("cmp", "") == tag and n is Control and n.is_visible_in_tree():
		return n
	for c in n.get_children():
		var f := _find(c, tag)
		if f:
			return f
	return null


func _shake(c: Control, t: float) -> void:
	var tw := create_tween()
	_shake_tw(tw, c, t)
	await tw.finished


func _shake_tw(tw: Tween, c: Control, t: float) -> void:
	var n := int(t / 0.05)
	var sub := c.create_tween()
	for i in n:
		var a := 0.12 * (1.0 if i % 2 == 0 else -1.0) * (0.4 + 0.6 * float(i) / n)
		sub.tween_property(c, "rotation", a, 0.05)
	sub.tween_property(c, "rotation", 0.0, 0.05)
	tw.tween_interval(t + 0.05)


func _burst(c: Control) -> void:
	Juice.firework(self, c.position + c.size / 2)
	Juice.buzz(true)
	Sfx.play("pop_out")


func _pop(c: Control) -> void:
	c.scale = Vector2.ONE * 0.6
	var t := c.create_tween()
	t.tween_property(c, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("chime")


func _finish() -> void:
	_end_ok = true
	var hint := Tok.label("Tap to continue", 20, Color.WHITE, 700)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.size = Vector2(size.x, 30)
	hint.position.y = (_card.position.y + _card.size.y + 30) if is_instance_valid(_card) else size.y * 0.75
	hint.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(hint)


func _gui_input(ev: InputEvent) -> void:
	if _end_ok and Tap.tap(ev):
		_close()


func _close() -> void:
	if is_queued_for_deletion():
		return
	done.emit()
	queue_free()
