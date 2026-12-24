## Draft & Craft's own screen (MECHANICS.md "F2"), in place of the map: the
## starting capstone, its station's first two packs; after them only what's
## behind the Display Mat, which has the challenges and the choices (packs,
## cards, stations), one straight after the other (the user, 2026-12-04).
## The hub's middle button does each step (DraftFlow._draft_home()).
## The titles, the wood and the background are ui/screens/draft.tscn.
class_name DraftScreen
extends Control

const SCENE := "res://ui/screens/draft.tscn"

const PAD := 14.0  # the tiles' gap to the screen's sides

var stale := false  # a redraw skipped under an open panel (App.sync)
var _deck := Control.new()  # the deck's list under the packs (the user, 2026-12-10)
var _rows := {}  # its rows by name
var _list: ScrollContainer  # the deck list that holds _rows
var _arriving: Array = []  # a pack's cards on their way into the list: hidden there till they land
var _swooped := false  # the packs came in once


static func make() -> DraftScreen:
	return Tok.make(SCENE)


func _ready() -> void:
	_deck.mouse_filter = MOUSE_FILTER_IGNORE
	$Packs.add_child(_deck)
	Game.state_changed.connect(_redraw)
	resized.connect(_redraw)
	_redraw()
	if App.current:
		App.current.draft_flow.warm()


func _redraw() -> void:
	if is_queued_for_deletion() or not Draft.on(Game.state):
		return
	if App.current and App.current.screen_covered():
		stale = true
		return
	stale = false
	for holder in [$Stations/Tiles, $Packs/Wood, $Corners, _deck]:
		for c in holder.get_children():
			c.queue_free()
	var phase := Draft.phase(Game.state)
	var packs := phase == "packs" or not _arriving.is_empty()  # the last pack's cards still landing
	$Stations.visible = phase == "start"
	var review: bool = phase == "ready" and Game.ctx.get("deckReview", false)  # the opening's deck, then Start (the user, 2026-12-18)
	$Packs.visible = packs or review
	$Packs/Wood.visible = packs
	$Packs/Title.position.y = 58  # high: 4 packs, then the deck, under it
	if phase == "start":
		_capstones()
	elif packs:
		TierNumeral.in_title($Packs/Title, "Open Your Tier", 1, "Packs!")
		_packs()
	elif review:
		for c in $Packs/Title.get_children():
			c.free()
		$Packs/Title.text = "Your Deck  %d" % Mat.deck_size(Game.state)
		_deck_list($Packs/Title.get_rect().end.y + 10, 56)  # its title says it; clear of the element counters
	StationScreen.corner_buttons($Corners, true, phase != "start")


var choice := ""  # the starting capstone picked


## The starting capstone: 1 of 3, the capstone cards themselves stacked
## (the user, 2026-12-10). One picked: all but it and the hub's middle button
## dimmed.
func _capstones() -> void:
	const TOP := 66.0
	var opts: Array = Game.state.draft.opts
	var cell_h := (size.y - HubBar.H - 34 - TOP) / opts.size()  # 34: the hub's middle button stands over its bar
	var tiles: Control = $Stations/Tiles
	var picked: Array = []
	for i in opts.size():
		var n: String = opts[i]
		var c: CardPop = Tok.make(CardPop.SCENE)  # a side card, landscape (side_card's is portrait-wide)
		c.side = true
		c.plain = true
		c.keep_ratio = true  # its usual 7:5, wide enough for its parts on a line (the user, 2026-12-10)
		c.size = Vector2(600, 600)
		c.show_item(n)
		var card: Control = c.get_node("Card")
		var k := minf((size.x - 2 * PAD) / card.size.x, (cell_h - 10) / card.size.y)  # Metropolis' buildings: only in its ability box (the user, 2026-12-17)
		c.scale = Vector2.ONE * k
		Tok.floor_text(c, k)
		var lab: Label = c.get_node("Card/Components")  # its text grown: clear of the parts under it
		var more := maxf(0.0, lab.get_theme_font("font").get_height(lab.get_theme_font_size("font_size")) - 14.8)
		lab.position.y -= more / 3
		c.get_node("Card/Parts").position.y += more / 2
		c.position = Vector2((size.x - card.size.x * k) / 2, TOP + i * cell_h + (cell_h - card.size.y * k) / 2)
		var hit := Control.new()  # the card takes no taps of its own (a side card)
		hit.position = c.position
		hit.size = card.size * k
		hit.set_meta("cmp", "start:" + n)
		hit.gui_input.connect(func(ev): if Tap.tap(ev):
			choice = n
			_redraw()
			if App.current:
				App.current.sync_hub())
		tiles.add_child(c)
		tiles.add_child(hit)
		if n == choice:
			picked = [c, hit]
	if picked.is_empty():
		return
	var r := Rect2(picked[1].position, picked[1].size)
	var home := App.current.hub.button_center("home") - global_position if App.current else Vector2(size.x / 2, size.y - 40)
	var dim := ColorRect.new()  # over the hub too (z), but for the card and the middle button
	dim.size = size
	dim.z_index = 10
	dim.mouse_filter = MOUSE_FILTER_IGNORE  # the others can still be picked
	var m := ShaderMaterial.new()
	m.shader = preload("res://ui/theme/spotlight.gdshader")
	m.set_shader_parameter("hole_pos", r.position - Vector2(4, 4))
	m.set_shader_parameter("hole_size", r.size + Vector2(8, 8))
	m.set_shader_parameter("circle_pos", home)
	m.set_shader_parameter("circle_r", HubBar.HOME / 2 + 4)
	dim.material = m
	var glow := Tok.box(Color.TRANSPARENT, 14, 4, Tok.GLOW, 12, 0, Color(Tok.GOLD_BRIGHT, 0.6))
	glow.draw_center = false
	var rings := Control.new()
	rings.size = size
	rings.z_index = 10
	rings.mouse_filter = MOUSE_FILTER_IGNORE
	rings.draw.connect(func():
		rings.draw_style_box(glow, r.grow(4))
		rings.draw_arc(home, HubBar.HOME / 2 + 6, 0, TAU, 64, Tok.GLOW, 4, true))
	tiles.add_child(dim)
	tiles.add_child(rings)
	var abil := Ability.box(choice, minf(260, size.x * 0.64))  # what both abilities do, on top to the card's right (the user, 2026-12-15)
	abil.position = Vector2(size.x - abil.size.x - 6, clampf(r.get_center().y, TOP, size.y - HubBar.H - 40 - abil.size.y))
	abil.z_index = 11
	tiles.add_child(abil)


## The picked capstone's station's two packs (the hub's Go).
func begin() -> void:
	if choice != "":
		Juice.buzz()
		Game.draft_do(Draft.begin, [choice])


## The first packs, 2 to a row, on the wood as every later choice of packs is; they
## swoop in from the right (the user, 2026-12-10). The deck's list under them.
func _packs() -> void:
	var left: Array = Game.state.draft.opts
	var page: Panel = $Packs/Wood
	const GAP := 12.0
	const SZ := Vector2(130, 182)
	const K := 0.86  # 4 packs (the user, 2026-12-18): two rows, their names still readable
	var sz := SZ * K
	var rows := ceili(DraftPacks.START / 2.0)
	page.size.y = rows * sz.y + (rows - 1) * GAP + 28
	page.position.y = size.y - HubBar.H - MatChoice.FOOT - page.size.y  # at the foot, in thumb reach, as the choices after a challenge (the user, 2026-12-20)
	$Packs/Title.position.y = page.position.y - 50
	for i in left.size():
		var p := MatChoice.choice_tile(left[i], SZ, 1)
		p.size = SZ
		p.scale = Vector2.ONE * K
		var in_row := mini(2, left.size() - i / 2 * 2)
		p.position = Vector2((page.size.x - in_row * sz.x - (in_row - 1) * GAP) / 2 + i % 2 * (sz.x + GAP), 14 + i / 2 * (sz.y + GAP))
		Juice._ignore_mouse(p)
		p.mouse_filter = MOUSE_FILTER_STOP
		p.set_meta("cmp", "draft:pack")
		p.gui_input.connect(func(ev): if Tap.tap(ev) and _arriving.is_empty() and App.current: App.current.draft_flow.draft_pack(i))
		page.add_child(p)
		if not _swooped and Juice.on():
			var to := p.position
			p.position.x += size.x
			p.create_tween().tween_property(p, "position", to, 0.55).set_delay(0.15 + i * 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_swooped = true
	const TOP := 58.0  # the deck above, between the gear and the title
	_deck.add_child(MatChoice.deck_head(Vector2(0, TOP), size.x))
	_deck_list(TOP + MatChoice.DECK_HEAD, size.y - HubBar.H - 30 - $Packs/Title.position.y + 4)


## The deck as rows, the capstone on top, then by points, lowest first, as on the mat's choices.
func _deck_list(y: float, under := 0.0) -> void:
	var scroll := ScrollContainer.new()
	_list = scroll
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.position = Vector2(0, y)
	scroll.size = Vector2(size.x, size.y - HubBar.H - 30 - y - under)
	var list := Control.new()
	var names: Array = MatChoice.deck_cards().map(func(c): return c.name)
	_rows.clear()
	var ry := 0.0
	for n in names:
		var row := StationScreen.wide_row(n, size.x - 36, true)
		row.position = Vector2(18, ry)
		row.mouse_filter = MOUSE_FILTER_IGNORE
		if _arriving.has(n):
			row.modulate.a = 0
		_rows[n] = row
		list.add_child(row)
		ry += row.size.y + 6
	list.custom_minimum_size = Vector2(size.x, ry)
	scroll.add_child(list)
	_deck.add_child(scroll)


## A pack opened (the user, 2026-12-10): its cards fanned out as full cards,
## their components shown; a tap and they fly into the deck's list.
func reveal(got: Array, done: Callable) -> void:
	Sfx.play("tear")
	for i in got.size():  # its cards fanning out
		get_tree().create_timer(0.15 + i * 0.08, false).timeout.connect(Sfx.play.bind("deal"))
	_arriving = got.duplicate()
	_redraw()
	var layer := Control.new()
	layer.size = size
	layer.z_index = 10  # over the hub too
	layer.set_meta("cmp", "draft:reveal")
	var dim := ColorRect.new()
	dim.color = Color(4 / 255.0, 6 / 255.0, 10 / 255.0, 0.8)
	dim.size = size
	dim.mouse_filter = MOUSE_FILTER_IGNORE
	layer.add_child(dim)
	var head := Tok.label("Card Pack!", 30, Tok.GLOW, 900)
	head.add_theme_color_override("font_shadow_color", Color.BLACK)
	head.add_theme_constant_override("shadow_offset_y", 3)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.size = Vector2(size.x, 40)
	head.position = Vector2(0, size.y * 0.16)
	layer.add_child(head)
	add_child(layer)
	var n := got.size()
	var w := minf(170.0, (size.x - 56) / (1 + 0.7 * (n - 1)))  # room for the outer ones' tilt
	var mid := (n - 1) / 2.0
	var cards := []
	for i in n:
		var c := CardPop.side_card(got[i], w)
		var k := c.scale.x
		var at := Vector2(size.x / 2 + (i - mid) * w * 0.7 - w / 2, size.y * 0.42 - c.size.y * k / 2 + pow(i - mid, 2) * 10)
		c.pivot_offset = Vector2(c.size.x / 2, c.size.y)  # tilts from its foot
		c.rotation = deg_to_rad((i - mid) * 6)
		c.position = at - c.pivot_offset * (1 - k)  # scale works round the pivot too
		c.mouse_filter = MOUSE_FILTER_IGNORE
		layer.add_child(c)
		cards.append(c)
		if Juice.on():  # dealt out of the pack, one after another
			c.modulate.a = 0
			var full := c.scale
			c.scale = full * 0.6  # grows up out of its foot
			var tw := c.create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(c, "scale", full, 0.45).set_delay(i * 0.12)
			tw.tween_property(c, "modulate:a", 1.0, 0.2).set_delay(i * 0.12)
			await get_tree().process_frame  # one a frame: three at once were a stutter as the pack opens
	var hint := Tok.label("Tap to add them to your deck", 15, Color(1, 1, 1, 0.8), 800)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.size = Vector2(size.x, 24)
	hint.position = Vector2(0, size.y * 0.74)
	layer.add_child(hint)
	head.mouse_filter = MOUSE_FILTER_IGNORE
	hint.mouse_filter = MOUSE_FILTER_IGNORE
	layer.gui_input.connect(func(ev): if Tap.tap(ev) and not layer.has_meta("going"):
		layer.set_meta("going", true)
		_land(layer, cards, got, done))


## The revealed cards fly down into their rows, as a card taken on the mat does.
func _land(layer: Control, cards: Array, got: Array, done: Callable) -> void:
	var first: Control = _rows.get(got[0])
	if first and is_instance_valid(first):  # the latest list's (an old one may still wait to be freed)
		_list.ensure_control_visible(first)
	await get_tree().process_frame
	var floor_y := global_position.y + size.y - HubBar.H  # a row further down the list: they land on the hub's top edge, never behind it (the user, 2026-12-14)
	var t := 0.5 if Juice.on() else 0.0
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(layer.get_child(0), "modulate:a", 0.0, t * 0.6)
	for i in cards.size():
		var c: CardPop = cards[i]
		var row: Control = _rows.get(got[i])
		if row == null or not is_instance_valid(row):
			continue
		var r := row.get_global_rect()
		r.position.y = minf(r.position.y, floor_y - r.size.y)
		var k := r.size.y / c.size.y
		tw.tween_property(c, "position", r.position - global_position - c.pivot_offset * (1 - k), t).set_delay(i * 0.08)
		tw.tween_property(c, "scale", Vector2.ONE * k, t).set_delay(i * 0.08)
		tw.tween_property(c, "rotation", 0.0, t).set_delay(i * 0.08)
		tw.tween_property(c, "modulate:a", 0.0, t * 0.4).set_delay(i * 0.08 + t * 0.6)
		tw.tween_callback(Sfx.play.bind("plink", i)).set_delay(i * 0.08 + t * 0.9)
	tw.chain().tween_callback(func():
		layer.queue_free()
		_arriving.clear()
		for n in got:
			var row: Control = _rows.get(n)
			if row and is_instance_valid(row):
				row.modulate.a = 1
				Juice.pop_in(row)
		done.call())
