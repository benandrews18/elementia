## Draft & Craft's choices on the Display Mat: 1 of 3 packs, cards or
## stations, and the deck's list under them.
class_name MatChoice
extends Node

@onready var mat: DisplayMatScreen = get_parent()
var _jumped: Array = []  # the 3 that have jumped out, and when: a redraw never starts them over
var _jumped_at := 0


## Draft & Craft: 1 of 3 packs, cards or stations to choose, on the mat once
## the elements are in.
func _draft_cards() -> bool:
	return Draft.phase(Game.state) in ["pick", "badges", "galactic", "cards", "stations"] and not Game.ctx.get("gathering") and not Game.ctx.get("comboLab")


## The hub's middle button is the choice's too (also while the card taken flies to the deck).
func choosing() -> bool:
	return _draft_cards() or mat.playing and Draft.phase(Game.state) == "ready"


func chosen() -> bool:
	return mat.choice != "" and not mat.playing


## Skip and Gather, picked like a card (the user, 2026-12-10).
const GATHER := "@gather"
const GATHER_ROW := 30.0  # its squares hang below the display (the user, 2026-12-10): the list starts this much lower


func take_choice() -> void:
	if not chosen():
		return
	if mat.choice == GATHER:
		mat.choice = ""
		if App.current:
			App.current.draft_flow.draft_skip()
		return
	if Draft.phase(Game.state) != "cards":
		_chosen()
		return
	_take()  # free to take, paid when played (the user, 2026-12-10)


func _choice(page: Control) -> void:
	var opts: Array = Game.state.draft.opts
	var cw := minf((page.size.y - 2 * DisplayMatScreen.CHOICE_GAP) / mat.card_ratio,  # 4 with Seed Tray: narrower
		(page.size.x - (opts.size() + 1) * DisplayMatScreen.CHOICE_GAP) / maxf(1, opts.size()))
	if _jumped != opts:
		_jumped = opts.duplicate()
		_jumped_at = Time.get_ticks_msec()
	var phase := Draft.phase(Game.state)
	for i in opts.size():
		var n: String = opts[i].name if phase == "pick" else opts[i]
		var sz := Vector2(cw, cw * mat.card_ratio)
		var up: bool = phase == "cards" and Game.state.items.has(n)  # in the deck already: taken again, it's upgraded (the user, 2026-12-04)
		var card: Control = ItemCard.make(n, {"size": true, "level": Draft.next_level(Game.state, n)}) if phase == "cards" 			else badge_tile(n, sz) if phase == "badges" else galactic_tile(n, sz) if phase == "galactic" else choice_tile(opts[i], sz, int(Game.state.draft.get("tier", 1)))
		card.size = sz
		card.position = Vector2((page.size.x - opts.size() * cw - (opts.size() - 1) * DisplayMatScreen.CHOICE_GAP) / 2 + i * (cw + DisplayMatScreen.CHOICE_GAP), (page.size.y - card.size.y) / 2)
		Juice._ignore_mouse(card)
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.set_meta("cmp", "choice:" + n)
		if up and not Draft.can_take(Game.state, n):  # gold already: only to look at
			var grey := Panel.new()
			grey.add_theme_stylebox_override("panel", Tok.box(Color(0.2, 0.22, 0.25, 0.6), 12))
			grey.size = sz
			grey.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(grey)
			var t := Tok.tick(Color.WHITE, 30, Tok.OK)
			t.position = Vector2(sz.x - 22, -8)
			card.add_child(t)
			page.add_child(card)
			_jump(card, i)
			continue
		card.gui_input.connect(func(ev): if Tap.tap(ev):
			mat.choice = n
			mat._redraw()
			if App.current:
				App.current.sync_hub())
		if up:
			card.opts.up = true
		if n == mat.choice:
			var ring := Panel.new()
			ring.add_theme_stylebox_override("panel", preload("res://ui/theme/styles/ring_picked.tres"))
			ring.position = Vector2(-6, -6)
			ring.size = card.size + Vector2(12, 12)
			ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(ring)
			card.move_child(ring, 0)  # under a pack's tier
		page.add_child(card)
		_jump(card, i)
	if phase == "cards" and opts.has(mat.choice):  # the picked card big, its components shown (the user, 2026-12-10)
		var at := DisplayMatScreen._find_cmp(page, "choice:" + mat.choice)
		var w := minf(page.size.x * 0.5, 200.0)
		var big := CardPop.side_card(mat.choice, w)
		var h := big.size.y * big.scale.y
		var k := big.scale.x
		big.pivot_offset = Vector2(big.size.x / 2, big.size.y)  # grows from its foot
		big.position = Vector2(clampf(at.position.x + at.size.x / 2 - w / 2, 4, page.size.x - w - 4), at.position.y + at.size.y - h + 6) - big.pivot_offset * (1 - k)
		big.set_meta("cmp", "choice:big")
		Juice._ignore_mouse(big)
		page.add_child(big)
		if Juice.on():
			big.scale = Vector2.ONE * k * 0.7
			big.create_tween().tween_property(big, "scale", Vector2.ONE * k, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _jump(card: Control, i: int) -> void:
	var wait := 0.3 + i * 0.14 - (Time.get_ticks_msec() - _jumped_at) / 1000.0
	if Juice.on() and wait > 0:  # as in New Items Unlocked (UnlockReveal)
		card.pivot_offset = card.size / 2
		card.scale = Vector2.ZERO
		card.create_tween().tween_property(card, "scale", Vector2.ONE, 0.4).set_delay(wait) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A card pack's wrapper, sealed at its ends.
static func pack_wrap(sz: Vector2) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", Tok.box(Color("#6a3fb5"), 12, 4, Tok.GOLD, 5, 3))
	p.size = sz
	for i in 2:
		var seal := ColorRect.new()
		seal.color = Color("#4a2a86")
		seal.size = Vector2(sz.x - 8, 12)
		seal.position = Vector2(4, 4) if i == 0 else sz - Vector2(4, 4) - seal.size
		seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(seal)
	return p


## A pack (its icon, what's in it, its tier) or a station, the icon as big as it goes.
static func choice_tile(o: Variant, sz: Vector2, tier := 0) -> Panel:
	var pack: bool = o is Dictionary
	var kind: String = o.kind if pack else "station"
	var n: String = o.name if pack else o
	var p := pack_wrap(sz) if pack else Panel.new()
	if not pack:
		p.add_theme_stylebox_override("panel", Tok.box(Tok.station_color(n).darkened(0.25), 12, 4, Tok.GOLD, 5, 3))
	var seen: bool = pack and o.has("cards") and Draft.phase(Game.state) == "pick"  # Star Chart's (a starting pack holds its cards too)
	var px := minf(sz.x - 20, sz.y - (56 if kind == "suit" else 70) - (26 if seen else 0))
	var ic := Tok.icon(Catalog.station(n).emoji if kind == "station" else "suitdisc:" + n if kind == "suit"
		else {"top": "⭐", "galactic": "🌌"}.get(kind, Data.t("ITEM_EMOJI").get(n, "")), px)
	ic.position = Vector2((sz.x - px) / 2, 19)
	p.add_child(ic)
	var l := Tok.label({"station": Draft.short(n), "suit": n.capitalize(), "top": "Top Cards", "galactic": n}.get(kind, "Contains
" + n), 14, Color.WHITE, 900)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", -5)
	l.position = Vector2(6, 19 + px)
	l.size = Vector2(sz.x - 12, sz.y - px - 19 - (17 if pack else 6))
	p.add_child(l)
	if seen:  # Star Chart: what's inside, small along its foot
		var k: int = o.cards.size()
		var ipx := minf(26, (sz.x - 12) / k)
		for i in k:
			var ci := Tok.icon(Data.t("ITEM_EMOJI")[o.cards[i]], ipx)
			ci.position = Vector2((sz.x - k * ipx) / 2 + i * ipx, sz.y - ipx - 18)
			p.add_child(ci)
		l.size.y -= ipx
	tier = 4 if kind == "top" else 0 if kind == "galactic" else tier  # Tier IV's own; a galactic pack has none
	if pack and tier > 0:  # on its corner, where a card's points are (the user, 2026-12-04)
		var rim := ItemCard.round_rim(38)
		rim.position = Vector2(-9, -11)
		var t := TierNumeral.make(tier, 15, Tok.STAR_GOLD)  # serifed (the user, 2026-12-10)
		t.position = (rim.size - t.size) / 2
		rim.add_child(t)
		p.add_child(rim)
	return p


## A galactic pack's effect on offer: its picture, name and what it does.
static func galactic_tile(id: String, sz: Vector2) -> Panel:
	var g: Dictionary = Data.t("GALACTIC_BY_ID")[id]
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", Tok.box(Color("#1d1846"), 12, 4, Tok.GOLD, 5, 3))
	var px := minf(sz.x - 30, sz.y * 0.4)
	var ic := Tok.icon(g.emoji, px)
	ic.position = Vector2((sz.x - px) / 2, 12)
	p.add_child(ic)
	var name := Tok.label(g.name, 15, Tok.GLOW, 900)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.position = Vector2(4, 16 + px)
	name.size = Vector2(sz.x - 8, 20)
	p.add_child(name)
	var t := Tok.label(g.text, 11, Color.WHITE, 700)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_theme_constant_override("line_spacing", -4)
	t.position = Vector2(4, 38 + px)
	t.size = Vector2(sz.x - 8, sz.y - px - 42)
	p.add_child(t)
	return p


## A badge on offer: its picture, name and what it does, on its station's colour.
static func badge_tile(id: String, sz: Vector2) -> Panel:
	var row: Dictionary = Data.t("BADGE_BY_ID")[id]
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", Tok.box(Tok.station_color(row.station).darkened(0.35), 12, 4, Tok.GOLD, 5, 3))
	var px := minf(sz.x - 16, sz.y * 0.45)
	var b := BadgeView.make(id, px)
	b.position = Vector2((sz.x - px) / 2, 8)
	p.add_child(b)
	var name := Tok.label(row.name, 14, Tok.GLOW, 900)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name.position = Vector2(4, 8 + px)
	name.size = Vector2(sz.x - 8, 20)
	p.add_child(name)
	var t := Tok.label(row.text, 11, Color.WHITE, 700)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_theme_constant_override("line_spacing", -4)
	t.position = Vector2(4, 30 + px)
	t.size = Vector2(sz.x - 8, sz.y - px - 34)
	p.add_child(t)
	return p


## The picked pack opens, its cards in its place; the picked station is faced.
func _chosen() -> void:
	var n := mat.choice
	mat.choice = ""
	if Draft.phase(Game.state) == "pick":
		Game.draft_do(Draft.choose_pack, [n])
		return
	if Draft.phase(Game.state) == "galactic":  # done, or its cards to pick
		Game.draft_do(Draft.choose_galactic, [n])
		if Game.state.draft.has("cosmic") and App.current:
			CardPick.show_on(App.current, "", "", "cosmic")
		return
	if Draft.phase(Game.state) == "badges":  # then the display's cards, on the same mat
		Game.draft_do(Draft.choose_badge, [n])
		return
	mat.playing = true  # as it is until the curtain covers it
	Game.draft_do(Draft.choose_station, [n])
	App.current.draft_flow._draft_next()


## While they choose (the user, 2026-12-03): all but the mat
## dark, a gold glow round the mat, the title over it. Taps go through: the
## deck below can still be looked through.
func _spotlight(page: Control) -> void:
	var spot := Control.new()
	spot.size = Vector2(mat.size.x, mat.size.y - mat._hub_h)
	spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spot.set_meta("cmp", "choice:spot")
	var r := page.get_rect()
	var glow := Tok.box(Color.TRANSPARENT, 14, 4, Tok.GLOW, 12, 0, Color(Tok.GOLD_BRIGHT, 0.6))
	glow.draw_center = false  # round the mat, not over it
	spot.draw.connect(func():
		var dark := Color(4 / 255.0, 6 / 255.0, 10 / 255.0, 0.65)
		spot.draw_rect(Rect2(0, 0, mat.size.x, r.position.y), dark)
		spot.draw_rect(Rect2(0, r.end.y, mat.size.x, spot.size.y - r.end.y), dark)
		spot.draw_style_box(glow, r.grow(4)))
	var t := Tok.label({"pick": "", "badges": "Choose a Badge!", "galactic": "Galactic Pack!", "cards": "Choose 1 of %d Cards!" % Game.state.draft.opts.size(), "stations": "Choose a Station!"}[Draft.phase(Game.state)], 26, Tok.GLOW, 900)
	t.add_theme_color_override("font_shadow_color", Color.BLACK)
	t.add_theme_constant_override("shadow_offset_y", 3)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.position = Vector2(0, r.position.y - 46)
	t.size = Vector2(mat.size.x, 36)
	if Draft.phase(Game.state) == "pick":
		TierNumeral.in_title(t, "Choose a Tier", int(Game.state.draft.get("tier", 1)), "Pack!")
	spot.add_child(t)
	mat._body.add_child(spot)
	mat._body.move_child(spot, page.get_index())  # behind the mat
	_action(r)
	if Juice.on() and Time.get_ticks_msec() - _jumped_at < 100:
		spot.modulate.a = 0
		spot.create_tween().tween_property(spot, "modulate:a", 1.0, 0.3)


## The choice's one button, round on the middle of the mat's bottom edge
## (the user, 2026-12-10): what the picked one does (Open, Take, Use, Go), or
## with none picked Skip and Gather, the elements it could give beside it.
func _action(r: Rect2) -> void:
	var phase := Draft.phase(Game.state)
	var picked := mat.choice != ""
	var skip := not picked and phase == "galactic"
	var gather: bool = mat.choice == GATHER
	var up: bool = picked and phase == "cards" and Game.state.items.has(mat.choice)
	var word: String = "Skip" if skip else "Gather" if gather \
		else {"pick": "Open", "badges": "Take", "galactic": "Use", "cards": "Upgrade" if up else "Take", "stations": "Go"}[phase]
	var b := RoundButton.make(word, Color("#3fb46c") if skip or gather else Color("#8a5ce0"))
	b.add_theme_font_size_override("font_size", 13 if up else 16)
	b.disabled = not picked and not skip
	b.position = Vector2(r.get_center().x - b.size.x / 2, r.end.y - b.size.y / 2)
	b.set_meta("cmp", "choice:skip" if skip else "choice:take")
	b.pressed.connect(func():
		if skip:
			if not mat.playing and App.current:
				App.current.draft_flow.draft_skip()
		else:
			take_choice())
	mat._body.add_child(b)
	if phase != "cards":
		return
	# Skip and Gather: its elements, a choice like the cards (the user,
	# 2026-12-10): one blank square per element, its suit's border and icon.
	var suits := Draft.gather_suits(Game.state)
	const CW := 46.0
	var group := Control.new()
	group.size = Vector2(suits.size() * (CW + 8) - 8, CW)
	group.position = Vector2(r.get_center().x + b.size.x / 2 + 12, r.end.y + 10)  # below the display, not over it
	group.set_meta("cmp", "choice:gather")
	group.gui_input.connect(func(ev): if Tap.tap(ev):
		mat.choice = GATHER
		mat._redraw()
		if App.current:
			App.current.sync_hub())
	var core: Dictionary = Data.t("SUIT_CORE_ELEMENTS")
	for i in suits.size():
		var chip := StationScreen.element_chip(core[suits[i]][0], CW)
		for n in ["Sym", "Num", "Name"]:
			chip.get_node(n).visible = false
		var bd: Control = chip.get_node("Badge")  # the suit's icon, twice the usual (the user, 2026-12-10)
		bd.size = Vector2(30, 30)
		bd.position = Vector2(CW - 22, -8)
		bd.get_node("Glyph").size = bd.size
		chip.position = Vector2(i * (CW + 8), 0)
		Juice._ignore_mouse(chip)
		group.add_child(chip)
	if gather:
		var ring := Panel.new()
		ring.add_theme_stylebox_override("panel", preload("res://ui/theme/styles/ring_picked.tres"))
		ring.position = Vector2(-6, -6)
		ring.size = group.size + Vector2(12, 12)
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		group.add_child(ring)
		group.move_child(ring, 0)
	group.modulate.a = 0.45 if picked and not gather else 1.0
	mat._body.add_child(group)


## The deck under them, as rows by points, lowest first (the user, 2026-12-03).
func _deck_list(y: float) -> void:
	mat.selected = ""
	mat._scroll.position = Vector2(0, y)
	mat._scroll.size = Vector2(mat.size.x, mat.size.y - mat._hub_h - y)
	var key := "deck|%d|%d|%s" % [Game.state.items.size(), int(mat.size.x), Game.state.get("ups")]
	if key == mat._inv_key:
		_lit_rows()
		return
	mat._inv_key = key
	for c in mat._scroll.get_children():
		mat._scroll.remove_child(c)
		c.queue_free()
	mat._inv_cards.clear()
	var inv: Array = Game.state.items.map(func(n): return Mat.card(Game.state, n)).filter(func(c): return c != null and not Mat.is_capstone(c))  # capstones: off the board
	inv = Util.stable_sort(inv, func(a, b): return a.points - b.points if b.points != a.points else a.name.nocasecmp_to(b.name))
	var list := Control.new()
	list.mouse_filter = Control.MOUSE_FILTER_PASS
	mat._scroll.add_child(mat.inventory._inv_list(list, inv, 18, mat.size.x - 36, 8, mat.size.x))
	_lit_rows()


## A pack picked (the user, 2026-12-10): the deck's cards with its icon lit, the rest dimmed.
func _lit_rows() -> void:
	for n in mat._inv_cards:
		_lit_row(n)


func _lit_row(n: String) -> void:
	var pack = null
	if Draft.phase(Game.state) == "pick":
		for o in Game.state.draft.opts:
			if o.name == mat.choice and o.kind in ["suit", "station", "item"]:
				pack = o
	var row: Control = mat._inv_cards[n]
	var on: bool = pack != null and Draft.matches(n, pack)
	row.modulate = Color.WHITE if pack == null or on else Color(1, 1, 1, 0.4)
	var ring := row.get_node_or_null("Lit")
	if on and ring == null:
		ring = Panel.new()
		ring.name = "Lit"
		ring.add_theme_stylebox_override("panel", preload("res://ui/theme/styles/ring_picked.tres"))
		ring.position = Vector2(-4, -4)
		ring.size = row.size + Vector2(8, 8)
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(ring)
	elif not on and ring != null:
		ring.queue_free()


## The picked card taken: it swooshes down to its place in the deck's list,
## and is a row there.
func _take(picks := {}) -> void:
	if mat.playing:  # a second tap on Add
		return
	var n := mat.choice
	mat.choice = ""
	var card := DisplayMatScreen._find_cmp(mat._page, "choice:" + n)
	mat.playing = true  # stays as it is till the next challenge's curtain
	Sfx.play("coin")
	if card == null or not Game.draft_do(Draft.choose_card, [n, picks]):
		mat.playing = false
		return
	var fly := ItemCard.make(n, {"size": true})
	fly.size = card.size
	fly.position = card.global_position - mat.global_position
	Juice._ignore_mouse(fly)
	mat.add_child(fly)
	card.modulate.a = 0
	var from := mat._scroll.scroll_vertical
	_deck_list(mat._scroll.position.y)
	mat.inventory.flush()  # its row may be far down
	var row: Control = mat._inv_cards.get(n)
	if row == null:  # a capstone: not in the deck's list, its own card shows instead
		fly.queue_free()
		App.current.draft_flow.draft_got(n, false)
		return
	row.modulate.a = 0
	App.current.draft_flow.draft_got(n, false)
	await get_tree().process_frame  # the list's new height
	if not is_instance_valid(row):
		return
	var to := clampf(row.position.y - mat._scroll.size.y / 2, 0, maxf(0, row.get_parent().size.y - mat._scroll.size.y))
	mat._scroll.scroll_vertical = from
	var t := 0.5 if Juice.on() else 0.0
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(mat._scroll, "scroll_vertical", int(to), t)
	tw.tween_property(fly, "position", mat._scroll.position + row.position - Vector2(0, to), t)
	tw.tween_property(fly, "scale", Vector2.ONE * row.size.y / fly.size.y, t)
	var spot := DisplayMatScreen._find_cmp(mat._body, "choice:spot")
	if spot:
		tw.tween_property(spot, "modulate:a", 0.0, t * 0.6)
	tw.chain().tween_callback(func():
		fly.queue_free()
		if is_instance_valid(row):
			row.modulate.a = 1
			Juice.pop_in(row))
