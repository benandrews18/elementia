## A galactic effect shown on its card (the user, 2026-12-17): over a dim, the
## card as it was; then the change. Planets: its element icons shake and burst
## into the new element. Big Bang: the card bursts, its parts settle, then fly
## into the deck list. Any other: a burst into the card as it is now. Tap to go on.
## This file, top to bottom:
##   opening: open (a card's effect), open_free and play_free (no card)
##   card-less effects: Comet, Solar Flare, Lucky Star, Collapse, Space Dock
##   play(): the effect on the card: Nebula, Supernova, Pulsar, Meteorite, Prism, Mirror, stamps, Planets, Big Bang
##   small motions (shake, burst, pop) and closing
class_name GalacticReveal
extends Control

signal done

const W := 0.5  # the card's width, of the screen's (its height: CardPick's shape)
const ICONS := 0.166  # a corner icon's width, of the card's (CardPop's full card; 27: ItemCard's pip)
const PART_W := 0.28  # Big Bang's parts, up to 3 a row

var id := ""
var _card: ItemCard
var _end_ok := false
var _hurry: Hurry  # a tap before the end runs it fast


# ---- opening, and effects with no card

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
	r._hurry = Hurry.on(r)
	return r


## A card-less effect (Comet, Solar Flare, Lucky Star, Collapse, Space Dock; the user,
## 2026-12-17): call before it's applied, then play_free() with what it changed.
static func open_free(on: Control, effect: String) -> GalacticReveal:
	var r := GalacticReveal.new()
	r.id = effect
	r.size = on.size
	r.set_meta("cmp", "galactic:reveal")
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.72)
	bg.size = r.size
	bg.mouse_filter = MOUSE_FILTER_IGNORE
	r.add_child(bg)
	r._was = {"badges": Badges.held(Game.state).duplicate(), "elements": Game.state.elements.duplicate(), "ups": Util.get_or(Game.state, "ups", {}).duplicate()}
	on.add_child(r)
	r._hurry = Hurry.on(r)
	return r


var _was := {}  # a card-less effect's: the run before it
var _span := Vector2(0, 0)  # what it shows, top and bottom: its heading over it, the hint under it


## What a card-less effect did, shown; then a tap (Comet's badge and Solar Flare's elements fly to the Inventory).
func play_free() -> void:
	var s := Game.state
	var heading := ""
	var flying: Array = []
	if not Juice.on():
		_finish()
		return
	await get_tree().create_timer(0.2, false).timeout
	match id:
		"comet":
			var got: Array = Badges.held(s).filter(func(b): return not _was.badges.has(b))
			if got.is_empty() and s.draft.get("freeBadge") and not s.draft.opts.is_empty():  # full: offered in one's place
				got = [s.draft.opts[0]]
			heading = "New Badge!"
			if not got.is_empty():
				flying = await _comet(got[0])
				if not Badges.has(s, got[0]):  # yours once you've picked one to swap out
					flying = []
		"solar_flare":
			var more := []
			for sym in s.elements:
				for i in int(Catalog.count(s, sym) - float(_was.elements.get(sym, 0))):
					more.append(sym)
			heading = "+%d Elements!" % more.size()
			flying = await _flare(more)
		"lucky_star":
			var ups: Dictionary = Util.get_or(s, "ups", {})
			var to := ""
			for n in ups:
				if int(ups[n]) != int(_was.ups.get(n, 0)):
					to = n
			heading = "Gold-Plated!"
			if to != "":
				await _lucky(to)
		"collapse":
			heading = "Pick 1 badge to count twice"
			await _collapse()
		"space_dock":
			heading = "+1 Badge Slot"
			await _dock()
	if is_instance_valid(_card):
		_span = Vector2(_card.position.y, _card.position.y + _card.size.y)
	_title(heading)
	_end_ok = true
	_hurry.queue_free()
	_hint()
	await done
	if not flying.is_empty():
		var live := flying.filter(func(c): return is_instance_valid(c))
		for c in live:
			c.reparent(App.current)
		Juice.to_inventory(live, func(): pass)


func _title(text: String) -> void:
	if text == "":
		return
	var t := Tok.label(text, 30, Tok.GLOW, 900)
	t.add_theme_color_override("font_shadow_color", Color.BLACK)
	t.add_theme_constant_override("shadow_offset_y", 3)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.size = Vector2(size.x, 44)
	t.position.y = maxf(10, _span.x - 56)
	t.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(t)
	Juice.pop(t, 0.0, 0.6)


func _hint() -> void:
	var hint := Tok.label("Tap to continue", 20, Color.WHITE, 700)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.size = Vector2(size.x, 30)
	hint.position.y = minf(size.y - 40, _span.y + 40)
	hint.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(hint)


func _centre() -> Vector2:
	return Vector2(size.x / 2, size.y * 0.45)


## Comet: a streak from the top corner; where it lands, the badge.
func _comet(badge: String) -> Array:
	var px := size.x * 0.12
	var c := Tok.icon(Data.t("GALACTIC_BY_ID")["comet"].emoji, px)
	c.pivot_offset = c.size / 2
	c.position = Vector2(-px, size.y * 0.08)
	add_child(c)
	var t := create_tween()
	t.tween_property(c, "position", _centre() - c.size / 2, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(c, "scale", Vector2.ONE * 1.6, 0.45)
	for i in 6:  # its tail
		t.parallel().tween_callback(_spark.bind(c)).set_delay(i * 0.06)
	await t.finished
	c.queue_free()
	Juice.firework(self, _centre())
	Sfx.play("fanfare")
	var b := BadgeView.make(badge, size.x * 0.32)
	_span = Vector2(_centre().y - b.size.y * 0.7, _centre().y + b.size.y / 2 + 40)  # its art spills past its box
	b.position = _centre() - b.size / 2
	b.pivot_offset = b.size / 2
	Juice._ignore_mouse(b)
	add_child(b)
	_pop(b)
	var nm := Tok.label(String(Data.t("BADGES").filter(func(r): return r.id == badge)[0].name), 20, Color.WHITE, 800)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.size = Vector2(size.x, 30)
	nm.position.y = b.position.y + b.size.y + 10
	nm.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(nm)
	var w := size.x * 0.7  # what it does, under its name (the user, 2026-12-17)
	var said := MatChoice.effect_text(Data.t("BADGE_BY_ID")[badge].text, Rect2((size.x - w) / 2, nm.position.y + 34, w, 70))
	Juice._ignore_mouse(said)
	add_child(said)
	_span.y = said.position.y + said.size.y
	await get_tree().create_timer(0.3, false).timeout
	return [b]


func _spark(from: Control) -> void:
	if not is_instance_valid(from):
		return
	var d := ColorRect.new()
	d.color = Color(1, 0.9, 0.5)
	d.size = Vector2(6, 6)
	d.position = from.position + from.size / 2
	d.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(d)
	var t := d.create_tween()
	t.tween_property(d, "modulate:a", 0.0, 0.35)
	t.parallel().tween_property(d, "scale", Vector2.ONE * 0.2, 0.35)
	t.tween_callback(d.queue_free)


## Solar Flare: a sun swells and turns, and the elements gained burst out of it into a ring.
func _flare(syms: Array) -> Array:
	var px := size.x * 0.3
	var sun := Tok.icon(Data.t("GALACTIC_BY_ID")["solar_flare"].emoji, px)
	sun.pivot_offset = sun.size / 2
	sun.position = _centre() - sun.size / 2
	sun.scale = Vector2.ONE * 0.2
	add_child(sun)
	var t := create_tween()
	t.tween_property(sun, "scale", Vector2.ONE * 1.15, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(sun, "rotation", 1.2, 0.8)
	await t.finished
	Juice.firework(self, _centre())
	Sfx.play("fanfare")
	var out := []
	var dpx := size.x * 0.11
	_span = Vector2(_centre().y - px * 0.95 - dpx / 2, _centre().y + px * 0.95 + dpx / 2)
	for i in syms.size():
		var g := Tok.icon("suitdisc:" + String(syms[i]), dpx)
		g.position = _centre() - g.size / 2
		g.pivot_offset = g.size / 2
		add_child(g)
		var a := TAU * i / maxf(1, syms.size()) - PI / 2
		var mv := g.create_tween()
		mv.tween_property(g, "position", _centre() + Vector2(cos(a), sin(a)) * px * 0.95 - g.size / 2, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(i * 0.04)
		mv.tween_callback(Sfx.play.bind("plink", i))
		out.append(g)
	sun.create_tween().tween_property(sun, "scale", Vector2.ONE * 0.8, 0.4)
	await get_tree().create_timer(0.45 + syms.size() * 0.04, false).timeout
	return out


## Lucky Star: a star strikes the card it picked; the card turns gold.
func _lucky(name: String) -> void:
	_card = _make(name, W * size.x)
	_card.position = (size - _card.size) / 2 - Vector2(0, 20)
	var lv: Dictionary = Game.state.ups
	var now_lv: int = int(lv.get(name, 0))
	lv[name] = int(_was.ups.get(name, 0))  # drawn as it was
	add_child(_card)
	lv[name] = now_lv
	var star := Tok.icon(Data.t("GALACTIC_BY_ID")["lucky_star"].emoji, size.x * 0.16)
	star.pivot_offset = star.size / 2
	star.position = Vector2(size.x, -star.size.y)
	add_child(star)
	var t := create_tween()
	t.tween_property(star, "position", _mid() - star.size / 2, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(star, "rotation", -TAU, 0.4)
	for i in 6:
		t.parallel().tween_callback(_spark.bind(star)).set_delay(i * 0.06)
	await t.finished
	star.queue_free()
	await _nebula("")  # its heading says it


## Collapse: the badges held spiral into the middle and vanish into a point.
func _collapse() -> void:
	var held: Array = _was.badges
	var px := size.x * 0.18
	var hole := Tok.icon(Data.t("GALACTIC_BY_ID")["collapse"].emoji, size.x * 0.3)
	hole.position = _centre() - hole.size / 2
	add_child(hole)
	Juice.pop(hole, 0.0, 0.3)
	var bs := []
	_span = Vector2(_centre().y - size.x * 0.34 - px / 2, _centre().y + size.x * 0.34 + px / 2)
	for i in held.size():
		var b := BadgeView.make(held[i], px)
		b.pivot_offset = b.size / 2
		var a := TAU * i / held.size()
		b.position = _centre() + Vector2(cos(a), sin(a)) * size.x * 0.34 - b.size / 2
		Juice._ignore_mouse(b)
		add_child(b)
		bs.append([b, a])
	await get_tree().create_timer(0.45, false).timeout
	var t := create_tween().set_parallel()
	for e in bs:
		var b: Control = e[0]
		t.tween_method(func(k: float):
			var r := size.x * 0.34 * (1.0 - k)
			var a: float = e[1] + k * TAU * 0.75
			b.position = _centre() + Vector2(cos(a), sin(a)) * r - b.size / 2
			b.scale = Vector2.ONE * (1.0 - 0.8 * k), 0.0, 1.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(hole, "rotation", TAU, 0.7)
	await t.finished
	for e in bs:
		e[0].queue_free()
	Juice.firework(self, _centre())
	Sfx.play("pop_out")
	Juice.buzz(true)


## Space Dock: the badges held in a row, and a new empty slot pops in at its end.
func _dock() -> void:
	var held: Array = _was.badges
	var px := minf(size.x * 0.16, (size.x - 40) / (held.size() + 1) - 8)
	var n := held.size() + 1
	var x0 := (size.x - n * px - (n - 1) * 8) / 2
	for i in held.size():
		var b := BadgeView.make(held[i], px)
		b.position = Vector2(x0 + i * (px + 8), _centre().y - px / 2)
		Juice._ignore_mouse(b)
		add_child(b)
	var dock := Tok.icon(Data.t("GALACTIC_BY_ID")["space_dock"].emoji, px * 1.4)
	dock.pivot_offset = dock.size / 2
	dock.position = Vector2(size.x / 2 - dock.size.x / 2, _centre().y - px * 2.4)
	add_child(dock)
	_pop(dock)
	_span = Vector2(dock.position.y, _centre().y + px)
	await get_tree().create_timer(0.4, false).timeout
	var slot := Panel.new()
	slot.add_theme_stylebox_override("panel", Tok.box(Color(1, 1, 1, 0.08), px / 2, 3, Tok.GOLD))
	slot.size = Vector2(px, px)
	slot.pivot_offset = slot.size / 2
	slot.position = Vector2(x0 + held.size() * (px + 8), _centre().y - px / 2)
	slot.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(slot)
	_pop(slot)
	Juice.firework(self, slot.position + slot.size / 2)
	_float("+1", slot.position + slot.size / 2 + Vector2(0, -px))


# ---- effects on the card

func _make(name: String, w: float) -> ItemCard:
	var c := ItemCard.make(name, {"size": true, "k": maxf(1.0, w * ICONS / 27.0)})  # its icons as on the full card (the user, 2026-12-18)
	c.size = Vector2(w, w * 1.4)  # CardPick's shape
	c.pivot_offset = c.size / 2
	Juice._ignore_mouse(c)
	return c


## The effect applied: shows it. `parts`: cards new in the deck (Big Bang's, a Supernova's).
func play(parts: Array) -> void:
	if not Juice.on():
		_finish()
		return
	await get_tree().create_timer(0.25, false).timeout
	if DraftGalactic.PLANETS.has(id):
		await _planet()
	elif DraftGalactic.home(id) != "":
		await _home()
	elif id == "big_bang":
		await _big_bang(parts)
		_close()
		return
	else:
		match id:
			"nebula":  # a card of the next tier (the user, 2026-12-18)
				await _nebula("Upgraded!", parts[0] if not parts.is_empty() else "")
			"lucky_star":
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


## Nebula: a glow sweeps up the card, it turns into `to`, the next tier's; Lucky Star: its face turns gold.
func _nebula(word := "Upgraded!", to := "") -> void:
	var glow := ColorRect.new()
	glow.color = Color(1, 1, 1, 0.0)
	glow.size = _card.size
	glow.mouse_filter = MOUSE_FILTER_IGNORE
	_card.add_child(glow)
	var t := create_tween()
	t.tween_property(_card, "scale", Vector2.ONE * 1.06, 0.35).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(glow, "color:a", 0.85, 0.35)
	await t.finished
	var now := _swap(to)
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
	if word != "":
		_float(word, _card.position + Vector2(_card.size.x / 2, -10))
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
	await get_tree().create_timer(0.35, false).timeout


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
	await get_tree().create_timer(0.35, false).timeout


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
	await get_tree().create_timer(0.5, false).timeout
	var corner: Vector2 = _card.position + Vector2(_card.size.x * 0.9, _card.size.y * 0.12)  # its icons' column
	for i in discs.size():
		var g: Control = discs[i]
		var t := g.create_tween()
		t.tween_interval(i * 0.07)
		t.tween_property(g, "position", corner + Vector2(0, i * px * 0.5) - g.size / 2, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(g, "scale", Vector2.ONE * 0.5, 0.3)
		t.tween_callback(Sfx.play.bind("mult", i))
		t.tween_callback(g.queue_free)
	await get_tree().create_timer(0.32 + discs.size() * 0.07, false).timeout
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
		Juice.pop(fb, 0.0, 1.5)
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
	await get_tree().create_timer(0.45, false).timeout


func _planet() -> void:
	var to: Texture2D = Data.icon("suitdisc:" + String(DraftGalactic.PLANETS[id]))
	var pips: Array = _card._pips
	if pips.is_empty():  # tier 1: no icon to turn, it gets one (the user, 2026-12-18)
		await _shake(_card, 0.3)
		var now := _swap()
		for p: Control in now._pips:
			p.pivot_offset = p.size / 2
			Juice.firework(self, get_global_transform().affine_inverse() * p.get_global_rect().get_center())
			Sfx.play("mult")
			p.scale = Vector2.ONE * 2.2
			await p.create_tween().tween_property(p, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).finished
		return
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
		await get_tree().create_timer(0.09, false).timeout


## A station's icon added after the card's own.
func _home() -> void:
	await _shake(_card, 0.3)
	var b: Control = _swap()._stations.get_child(-1)
	b.pivot_offset = b.size / 2
	Juice.firework(self, get_global_transform().affine_inverse() * b.get_global_rect().get_center())
	Sfx.play("mult")
	b.scale = Vector2.ONE * 2.2
	await b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).finished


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
	await get_tree().create_timer(0.45 + parts.size() * 0.05 + 0.9, false).timeout  # settled, seen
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


# ---- small motions and closing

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
	Juice.pop(c, 0.0, 0.6)
	Sfx.play("chime")


func _finish() -> void:
	_end_ok = true
	_hurry.queue_free()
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
