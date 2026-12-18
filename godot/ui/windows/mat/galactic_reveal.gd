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
		match id:
			"nebula", "lucky_star":
				await _nebula()
			"supernova":
				await _supernova(parts[0] if not parts.is_empty() else _card.item)
			"pulsar":
				await _boost("+10")
			"meteorite":
				await _meteorite()
			"prism":
				await _prism()
			"mirror":
				await _mirror(parts[0] if not parts.is_empty() else _card.item)
			_:  # Quasar, Echo, Gravity, Asteroid Mine: its mark stamped on the picture
				await _stamp()
	_finish()


## The card as it is now, in place of the one shown (its face, points, icons).
func _swap(name := "") -> ItemCard:
	var now := _make(_card.item if name == "" else name, W * size.x)
	now.position = _card.position
	now.rotation = _card.rotation
	_card.queue_free()
	_card = now
	add_child(now)
	return now


## A word rising off the card and fading (+10, +1 multiplier).
func _float(text: String, at: Vector2, color := Tok.GOLD_BRIGHT) -> void:
	var l := Tok.label(text, 30, color, 900)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(240, 40)
	l.position = at - l.size / 2
	l.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(l)
	var t := l.create_tween()
	t.tween_property(l, "position:y", l.position.y - 60, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.6)
	t.tween_callback(l.queue_free)


func _mid() -> Vector2:
	return _card.position + _card.size / 2


## Nebula (and Lucky Star): a glow sweeps up the card, its face turns silver or gold.
func _nebula() -> void:
	var glow := ColorRect.new()
	glow.color = Color(1, 1, 1, 0.0)
	glow.size = _card.size
	glow.mouse_filter = MOUSE_FILTER_IGNORE
	_card.add_child(glow)
	var t := create_tween()
	t.tween_property(_card, "scale", Vector2.ONE * 1.06, 0.35).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(glow, "color:a", 0.85, 0.35)
	await t.finished
	var now := _swap()
	Juice.firework(self, _mid())
	Sfx.play("fanfare")
	var g2 := ColorRect.new()
	g2.color = Color(1, 1, 1, 0.85)
	g2.size = now.size
	g2.mouse_filter = MOUSE_FILTER_IGNORE
	now.add_child(g2)
	now.scale = Vector2.ONE * 1.06
	var t2 := create_tween()
	t2.tween_property(g2, "color:a", 0.0, 0.4)
	t2.parallel().tween_property(now, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t2.tween_callback(g2.queue_free)
	_float("Upgraded!", _card.position + Vector2(_card.size.x / 2, -10))
	await t2.finished


## Supernova: the card collapses to a point of light, the new card flares out of it.
func _supernova(to: String) -> void:
	await _shake(_card, 0.3)
	var t := create_tween()
	t.tween_property(_card, "scale", Vector2.ONE * 0.05, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(_card, "rotation", 1.2, 0.25)
	await t.finished
	_burst(_card)
	Juice.firework(self, _mid())
	var now := _swap(to)
	now.rotation = -0.6
	now.scale = Vector2.ONE * 0.05
	var t2 := create_tween()
	t2.tween_property(now, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t2.parallel().tween_property(now, "rotation", 0.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("fanfare")
	await t2.finished


## Pulsar: its points throb, then jump.
func _boost(word: String) -> void:
	var pts := _pts(_card)
	var t := create_tween()
	for i in 3:
		t.tween_property(pts, "scale", Vector2.ONE * 1.35, 0.09)
		t.tween_property(pts, "scale", Vector2.ONE, 0.09)
	await t.finished
	var now := _swap()
	var p2 := _pts(now)
	p2.scale = Vector2.ONE * 1.8
	p2.create_tween().tween_property(p2, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Juice.firework(self, get_global_transform().affine_inverse() * p2.get_global_rect().get_center())
	_float(word, get_global_transform().affine_inverse() * p2.get_global_rect().get_center() + Vector2(0, -20))
	Sfx.play("total")
	await get_tree().create_timer(0.35).timeout


## The points badge (its size circle's pivot set), the card if none.
func _pts(c: ItemCard) -> Control:
	var p: Control = null
	for n in c.find_children("*", "Control", true, false):
		if String(n.get_meta("cmp", "")).ends_with(":pts"):
			p = n
			break
	if p == null:
		p = c
	p.pivot_offset = p.size / 2
	return p


## Meteorite: a rock drops onto the card; its element icons scatter; +25.
func _meteorite() -> void:
	var rock := Tok.icon(Data.t("GALACTIC_BY_ID")["meteorite"].emoji, _card.size.x * 0.4)
	rock.position = Vector2(_mid().x + 80, -rock.size.y)
	rock.pivot_offset = rock.size / 2
	rock.z_index = 2
	add_child(rock)
	var t := create_tween()
	t.tween_property(rock, "position", _mid() - rock.size / 2, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(rock, "rotation", -2.0, 0.38)
	await t.finished
	_burst(_card)
	rock.queue_free()
	for i in _card._pips.size():  # knocked off
		var p: Control = _card._pips[i]
		var g := p.duplicate() as Control
		g.position = get_global_transform().affine_inverse() * p.get_global_position()
		add_child(g)
		var fly := g.create_tween().set_parallel()
		fly.tween_property(g, "position", g.position + Vector2(randf_range(40, 120) * (1 if i % 2 == 0 else -1), randf_range(-80, 40)), 0.5)
		fly.tween_property(g, "rotation", randf_range(-3, 3), 0.5)
		fly.tween_property(g, "modulate:a", 0.0, 0.5)
		fly.chain().tween_callback(g.queue_free)
	var c := _card
	var sh := create_tween()
	for i in 4:
		sh.tween_property(c, "position:y", c.position.y + (10 if i % 2 == 0 else -6), 0.05)
	sh.tween_property(c, "position:y", c.position.y, 0.05)
	await sh.finished
	var now := _swap()
	var p2 := _pts(now)
	_float("+25", get_global_transform().affine_inverse() * p2.get_global_rect().get_center() + Vector2(0, -20))
	await get_tree().create_timer(0.35).timeout


## Prism: the four element colours fly in from around the card and become its icons.
func _prism() -> void:
	var suits: Array = Data.t("ELEMENT_SUIT_LABEL").keys()
	var px := _card.size.x * 0.22
	var discs := []
	for i in suits.size():
		var g := Tok.icon("suitdisc:" + suits[i], px)
		var a := TAU * i / suits.size() - PI / 2
		g.position = _mid() + Vector2(cos(a), sin(a)) * _card.size.x * 1.1 - g.size / 2
		g.pivot_offset = g.size / 2
		g.modulate.a = 0.0
		add_child(g)
		discs.append(g)
		var t := g.create_tween()
		t.tween_property(g, "modulate:a", 1.0, 0.15).set_delay(i * 0.08)
	await get_tree().create_timer(0.5).timeout
	var corner: Vector2 = _card.position + Vector2(_card.size.x * 0.9, _card.size.y * 0.12)  # its icons' column
	for i in discs.size():
		var g: Control = discs[i]
		var t := g.create_tween()
		t.tween_interval(i * 0.07)
		t.tween_property(g, "position", corner + Vector2(0, i * px * 0.5) - g.size / 2, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(g, "scale", Vector2.ONE * 0.5, 0.3)
		t.tween_callback(Sfx.play.bind("mult", i))
		t.tween_callback(g.queue_free)
	await get_tree().create_timer(0.32 + discs.size() * 0.07).timeout
	_pop(_swap())
	Juice.firework(self, _mid())


## Mirror: the card steps aside and its copy slides out from behind it.
func _mirror(copy: String) -> void:
	var off := _card.size.x * 0.39 + 6  # the pair, side by side, centred
	var x0 := _card.position.x
	var t := create_tween().set_parallel()
	t.tween_property(_card, "scale", Vector2.ONE * 0.78, 0.3)
	t.tween_property(_card, "position:x", x0 - off, 0.3).set_trans(Tween.TRANS_CUBIC)
	await t.finished
	var c := _make(copy, W * size.x)
	c.position = _card.position
	c.scale = _card.scale
	add_child(c)
	move_child(c, _card.get_index())  # from behind it
	var t2 := create_tween()
	t2.tween_property(c, "position:x", x0 + off, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await t2.finished
	Juice.firework(self, c.position + c.size * c.scale / 2)
	Sfx.play("chime")


## Quasar, Echo, Gravity, Asteroid Mine: the effect's icon drops onto the picture and stays (FxBadge).
func _stamp() -> void:
	var icon := Tok.icon(Data.t("GALACTIC_BY_ID")[id].emoji, _card.size.x * 0.55)
	icon.pivot_offset = icon.size / 2
	icon.position = _mid() - icon.size / 2 + Vector2(0, -_card.size.y * 0.75)
	icon.scale = Vector2.ONE * 1.6
	icon.modulate.a = 0.0
	icon.z_index = 2
	add_child(icon)
	var t := create_tween()
	t.tween_property(icon, "modulate:a", 1.0, 0.15)
	t.parallel().tween_property(icon, "position", _mid() - icon.size / 2 - Vector2(0, _card.size.y * 0.08), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(icon, "scale", Vector2.ONE * 0.45, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	await t.finished
	icon.queue_free()
	Sfx.play("stamp")
	Juice.buzz(true)
	var now := _swap()
	var fb := FxBadge.make(now.item, now.size.x * 0.3)
	if fb:
		fb.pivot_offset = fb.size / 2
		fb.position = (now.size - fb.size) / 2 - Vector2(0, now.size.y * 0.08)
		fb.z_index = 1
		now.add_child(fb)
		fb.scale = Vector2.ONE * 1.5
		fb.create_tween().tween_property(fb, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var ring := Panel.new()
	ring.add_theme_stylebox_override("panel", Tok.box(Color.TRANSPARENT, 999, 4, Tok.GOLD))
	ring.size = Vector2.ONE * now.size.x * 0.3
	ring.pivot_offset = ring.size / 2
	ring.position = _mid() - ring.size / 2 - Vector2(0, now.size.y * 0.08)
	ring.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(ring)
	var rt := ring.create_tween().set_parallel()
	rt.tween_property(ring, "scale", Vector2.ONE * 3.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	rt.tween_property(ring, "modulate:a", 0.0, 0.45)
	rt.chain().tween_callback(ring.queue_free)
	_float(FxBadge.said(id).trim_suffix("."), _card.position + Vector2(_card.size.x / 2, -10))
	await get_tree().create_timer(0.45).timeout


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
