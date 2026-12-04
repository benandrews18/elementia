## The Display Mat (renderMatTop(), display-mat.css): the score card (Quark
## Meter, combo chips) over the mat itself, a parchment page holding the
## cards in slots as the mat has grown. Redraws from Game.state on
## state_changed.
class_name DisplayMatScreen
extends Control

## The layout is ui/screens/display_mat.tscn (the drawer, the mat page's two
## looks, the fold button); these numbers lay out what's built from the run.
const SCENE := "res://ui/screens/display_mat.tscn"
const HUB_H := HubBar.H  # the drawer ends at the hub bar's top
const GOLD_LINE := Color("#e2b25a")

## Page sides, the top, the gap between mat columns, the mat page's padding,
## the gap between combo chips, a card's height to its width.
@export var side := 6.0  # #drawerTop padding 10px 6px 0
@export var top := 12.0  # the drawer's 2px top edge + #drawerTop's 10px
@export var cols_gap := 5.0
@export var page_pad := 5.0  # .mat-zone-page padding + border (2px) are inside the 14px
@export var chip_gap := 6.0  # .mat-combos gap (rows and columns)
@export var card_ratio := 1.4
@export var mat_page: StyleBox
@export var elements_page: StyleBox

@onready var _drawer: Panel = $Drawer
@onready var _scroll: ScrollContainer = $Scroll
@onready var _body: Control = $Body  # the mat half, rebuilt on every change (drawn over the list)
var _inv_cards := {}  # item name -> its card in the list, to dim it in place
var _inv_ring: Panel  # the selected card's green ring in the list
var _inv_key := ""  # what the list was built for: item count and width
var view := "mat"  # which page under the score card: "mat" or "elements" (matDrawerView)
var selected := ""  # the card on the Crafting Bench (matListOpen)
var _big: Control  # a mat card shown big at a check (enlarge())
static var filt_st := {}  # the Inventory's filter (the user, 2026-11-28: it's back; cleared on leaving): stations shown (none: all)
static var filt_su := {}  # and suits; ORed within each, ANDed across (matFilt)
static var filter_open := false  # its tray showing
static var collapsed := true  # the fold button: the mat minimised to a row of its icons, out of challenges (the user, 2026-12-03)
static var lab_folded := false  # the same where the mat can be changed
static var list_mode := true  # the 📋 view: a compact list on the left, the selected card on the right
var playing := false  # the Lock-In count is running: no redraws under it
var _qm: QuarkMeter
var _hub_h := HUB_H
var _mat_nodes := {}  # card name -> its card on the mat (the count bounces them)
var _empties: Array = []  # the mat's open slots (Rect2 on the page): where the picks' landings may show
var _chip_nodes := {}  # "kind:name" -> its combo chip
var slot_rects := {}  # slot index -> its rect on screen (the expansion reveal)
var stage_override := -1  # the growth reveal draws the mat as it was first (grow())
var _page: Panel
var picks: Array = []  # the hand cards picked (up to 5), for Play (the hub's middle button) or Discard
var _glows: Array = []  # _show_glow's
var last_tap := ""  # at a check: the last card tapped (hand or mat), its compact row under the mat
var _viewer: Control  # that row's slot
var _hand_view: HandView
var _preview: Control  # with cards picked: what playing them adds, over the mat
var _fits := false  # the picked cards fit on the mat (_show_preview works it out once per change)
var _ending := false  # the mat is full: its Lock In is on its way
var rival := {}  # Draft & Craft: the station's display on the mat, before its challenge (Draft.rival)
var _rival_top: Control  # its header, over the meter
var _tally: QuarkMeter  # its points, on that
var browsing := false  # a check: the deck count tapped, the whole Inventory shown (the user, 2026-11-23)


static func make() -> DisplayMatScreen:
	return Tok.make(SCENE)


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_drawer.gui_input.connect(_blank_tap)  # a blank space: let go of what's picked (the user, 2026-11-23)
	Game.state_changed.connect(_redraw)
	resized.connect(_redraw)  # e.g. Safari's bar collapsing makes the screen wider
	_redraw()


## The mat half is rebuilt on every change (it's small); the item list only
## when the items or the width change, otherwise its cards just re-dim. A
## full rebuild with a late-game inventory took ~70ms on a PC.
func _redraw() -> void:
	if playing:
		return
	_mat_nodes.clear()
	_empties.clear()
	_chip_nodes.clear()
	slot_rects.clear()
	var hv_keep: HandView = null  # the hand is kept, its cards reused (review 10: rebuilding them was a third of a redraw)
	for c in _body.get_children():
		if c == _hand_view:
			_body.remove_child(c)
			hv_keep = c
			continue
		c.queue_free()
	_hand_view = null
	var s := Game.state
	var cards := _shown()
	var sc := _score(cards)
	_sc = sc
	var lab: bool = Game.ctx.get("comboLab", false)  # Combo Lab: the whole screen, under its exit bar
	_hub_h = 0.0 if lab and Game.check_hand() == null else HUB_H  # a lab check with cards keeps the hub
	_drawer.size = Vector2(size.x, size.y - _hub_h)
	var w := size.x - 2 * side
	var y := maxf(top, App.LAB_TOP) if lab and not Game.ctx.get("labFromRun") else top  # [data-combo-lab] #drawerTop: padding-top 52px
	# Quark Meter line.
	var qm := QuarkMeter.new()
	qm.position = Vector2(side, y)
	qm.size = Vector2(w, qm.custom_minimum_size.y)
	_body.add_child(qm)
	_qm = qm
	var lc = null if lab else Orders.frozen(s)  # between checks: the check's own score (Game.meter(), without scoring the mat again)
	var m := [float(lc.total), Orders.tiers(int(lc.v))] if lc != null else [sc.total, Orders.tiers(Orders.check_round(s))]
	var goal := float(Missions.of(s).get("score", 0))
	if goal > 0:  # a score mission: the meter full is its goal
		m = [sc.total, {"one": goal * 0.25, "two": goal * 0.5, "three": goal * 0.75, "four": goal}]
	qm.show_score(m[0] if rival.is_empty() else 0.0, m[1])
	y += qm.size.y + 4
	# Combo chips (min height 40, one row closing up), Settings at their end;
	# in a check with cards Settings is on the hub (the user, 2026-11-29).
	var gear_on: bool = Game.ctx.get("qr") == null and Game.check_hand() == null  # Quick Rules: the App's own gear is there (over everything)
	if gear_on:
		var gear := StationScreen.gear_button(40)
		gear.position = Vector2(side + w - 40, y)
		_body.add_child(gear)
	var choosing := _draft_cards()
	if choosing:
		view = "mat"
		_cap_chips = []  # the title's there instead (_spotlight)
	var chips_h := 40.0 if choosing else _chips(sc, Vector2(side, y), w - 48 if gear_on else w)
	var edge := CAP_EDGE if not _cap_chips.is_empty() else 0.0  # the capstones ride the page's top edge
	y += chips_h + 6 + edge
	# The mat page: as many columns as are open, and one row, a row and a
	# half-height strip, or two, as the mat has grown.
	var st := _stage()
	var L := Mat.layout(cards, st)
	var open: int = L.kinds.slice(0, L.cols).filter(func(k): return k != "locked").size()
	var row_h := ((size.x - 14 - (open - 1) * cols_gap) / open) * card_ratio
	var rows_k: float = 1.0 if st < 2 else (1.5 if st == 2 else 2.0)
	var rows_b: float = 0.0 if st < 2 else (4.0 if st == 2 else cols_gap)
	var mat_h: float = row_h * rows_k + rows_b
	var pw := size.x  # edge to edge (the user, 2026-12-03): it sets the cards' height
	if choosing:  # the 3 cards span the mat (the user, 2026-12-03)
		mat_h = minf((size.x - 4 * CHOICE_GAP) / 3 * card_ratio, size.y * 0.4) + 2 * CHOICE_GAP - 14
	if Game.check_hand() != null:
		# The mat spans the screen, the hand takes what's left (the user,
		# 2026-12-03); the combo icons keep to their one row.
		# A tablet: the hand is one row at the foot, the mat takes all above it, still edge
		# to edge, its cards a little squarer if need be (the user, 2026-12-04). The deck's
		# list gets the lower half.
		if Tok.wide():
			mat_h = minf(mat_h, size.y * 0.5 - UNDER - 14 - y if browsing else size.y - _hub_h - 18 - WIDE_HAND - PICKS - WIDE_BLOCK - 12 - 14 - y)
		row_h = (mat_h - rows_b) / rows_k
		pw = minf(size.x, row_h / (WIDE_RATIO if Tok.wide() else card_ratio) * open + 14 + (open - 1) * cols_gap)
	if _folded() and not choosing:  # minimised: the mat's icons in a row, how full it is
		y = _mini_row(cards, L, Vector2(side, y), w) + 8
	else:
		var page := Panel.new()
		var elements := view == "elements"
		page.add_theme_stylebox_override("panel", elements_page if elements else mat_page)
		page.position = Vector2((size.x - pw) / 2, y)
		page.size = Vector2(pw, mat_h + 14)
		page.clip_contents = elements
		page.set_meta("cmp", "mat:page")
		_body.add_child(page)
		_page = page
		page.gui_input.connect(_blank_tap)
		if elements:
			_elements(page)
		elif view == "caps":
			_caps(page)
		elif choosing:
			_choice(page)
		else:
			_slots(cards, sc, page, row_h, open)
		_place_caps(page)
		y += page.size.y + 6  # the line right under it: the rest is the mat's (the user, 2026-11-28)
		if choosing:
			_scroll.visible = true
			_deck_list(y + 6)
			_spotlight(page)
			_corner("collections", 3)  # what to choose for
			return
	if not rival.is_empty():
		_rival_head()
	var h = Game.check_hand()
	_scroll.visible = h == null or browsing
	if h != null and not browsing:  # a check with cards: the hand in place of the item list
		_hand_area(h, _page, hv_keep)
		return
	if hv_keep:
		hv_keep.queue_free()
	picks = []
	if h == null:
		last_tap = ""
	if not Catalog.owns(s, selected):
		selected = ""
	# As at a challenge (the user, 2026-12-03): the buttons under the mat, then the last card tapped.
	var row_y := y
	_check_row(row_y)
	if h == null:
		_tool_row(row_y)
	y = row_y + ROW + 4
	if not _plain_list():
		y = _add_viewer(row_y + ROW + 6)
		y = maxf(y, _viewer.position.y + _viewer.get_child(0).size.y) + 4  # Planet's row is taller
	# The item list: search bar, then the owned cards by tier.
	_scroll.position = Vector2(0, y)
	_scroll.size = Vector2(size.x, size.y - _hub_h - y)
	var key := "%d%s|%d|%s|%s|%s" % [s.items.size(), s.get("ups", ""), int(size.x), _list_on(), filt_st.keys(), filt_su.keys()]
	if key != _inv_key:
		_inv_key = key
		for c in _scroll.get_children():
			c.queue_free()
		_inv_cards.clear()
		_scroll.add_child(_inventory(size.x))
	else:
		for n in _inv_cards:
			_inv_cards[n].modulate = Color(0.6, 0.6, 0.6) if _spent(n) else Color.WHITE
	# The selection's green ring, moved onto its card (no list rebuild).
	if is_instance_valid(_inv_ring):
		_inv_ring.visible = _inv_cards.has(selected)
		if _inv_ring.visible:
			var c: Control = _inv_cards[selected]
			_inv_ring.position = c.position - Vector2(6, 6)
			_inv_ring.size = c.size + Vector2(12, 12)
	_corner("collections", 3)
	_filter_button()


## The mat minimised: never while it's played on, shown in a tutorial or changed at will.
func _folded() -> bool:
	if not locked():
		return lab_folded and Game.check_hand() == null
	return collapsed and Game.check_hand() == null and not Game._in_check() and not Game.ctx.get("gathering") and Game.ctx.get("qr") == null \
		and not (App.current and App.current.tutorial.running())


func _fold(on: bool) -> void:
	if locked():
		collapsed = on
	else:
		lab_folded = on


func _list_on() -> bool:
	return list_mode and Game.ctx.get("qr") == null


## The list alone: its rows say all the last-tapped row would, a tap opens the full card.
func _plain_list() -> bool:
	return _folded() and _list_on() and locked()


## The deck at a challenge, or back to the hand (the hub's middle button).
func _browse(on: bool) -> void:
	browsing = on
	picks = []
	last_tap = ""
	_redraw()
	if App.current:
		App.current.sync_hub()


## What's on the mat: the player's cards, or the station's.
func _shown() -> Array:
	return Mat.on_mat(Game.state) if rival.is_empty() else rival.cards.map(func(n): return Catalog.mat_card(n))


func _score(cards: Array) -> Dictionary:
	return Mat.score(cards, Game.state, Game.ctx) if rival.is_empty() else Mat.score(cards, {"visits": Game.state.visits}, {})


## A station's display to beat (the user, 2026-12-04): its header covers the
## meter, but for the points; its cards wait to come in (play_lock_in()).
func _rival_head() -> void:
	var foot := top + QuarkMeter.H + 3
	_rival_top = Control.new()
	_rival_top.size = Vector2(size.x, foot)
	_rival_top.set_meta("cmp", "rival:head")
	var from := StationScreen.make()
	for part in ["Head", "Icon", "Title", "ShopLine"]:
		var n: Control = from.get_node("Scroll/Page/" + part)
		n.get_parent().remove_child(n)
		n.owner = null
		_rival_top.add_child(n)
	from.free()
	var st := Catalog.station(rival.station)
	_rival_top.get_node("Head").offset_bottom = foot
	_rival_top.get_node("ShopLine").position.y = foot - 1.5
	var ic: TextureRect = _rival_top.get_node("Icon")
	ic.texture = Data.icon(st.emoji)
	ic.set_deferred("size", Vector2(36, 36))
	ic.position = Vector2(8, (foot - 36) / 2)
	var t: Label = _rival_top.get_node("Title")
	t.position = Vector2(52, 0)
	StationScreen.title(t, st.name, size.x - 30)
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.set_deferred("size", Vector2(size.x - 130, foot - 3))
	_tally = QuarkMeter.new()
	_tally.bare = true
	_tally.position = _qm.position
	_tally.size = _qm.size
	_tally.show_score(0, Orders.tiers(Orders.check_round(Game.state)))
	_rival_top.add_child(_tally)
	_body.add_child(_rival_top)
	for c in _mat_nodes.values() + _chip_nodes.values():
		c.modulate.a = 0.0


## Its cards fly in from the right, one after another, into their slots.
func _rival_in() -> void:
	var i := 0
	for c: Control in _mat_nodes.values():
		c.modulate.a = 1.0
		if Juice.on():
			var to := c.position.x
			c.position.x += size.x
			c.create_tween().tween_property(c, "position:x", to, 0.4).set_delay(i * 0.09).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		i += 1
	await get_tree().create_timer(0.5 + i * 0.09 if Juice.on() else 0.0).timeout
	if not is_instance_valid(self):
		return
	for c: Control in _chip_nodes.values():
		c.modulate.a = 1.0
		bounce(c)


## Swept off to the left, the header up off the meter: the player's turn.
func rival_out(done: Callable) -> void:
	var over := func():
		rival = {}
		playing = false
		_redraw()
		done.call()
	if not Juice.on():
		over.call()
		return
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	var i := 0
	for c: Control in _mat_nodes.values():
		tw.tween_property(c, "position:x", c.position.x - size.x * 1.2, 0.4).set_delay(i * 0.04)
		i += 1
	for c: Control in _chip_nodes.values():
		tw.tween_property(c, "modulate:a", 0.0, 0.3)
	tw.tween_property(_rival_top, "position:y", -_rival_top.size.y - 10, 0.4).set_delay(0.3)
	tw.chain().tween_callback(over)


## The Lock-In count (playLockInSequence()): the meter drops to 0 and builds
## back up one scoring beat at a time (score_beats()), bouncing the cards and
## chips each beat is for; then it snaps to the real total, the Quarks
## bounce, and on_done runs. Collections locked in for the first time are
## discovered on the way (one Star each).
## shortcut: a first-time collection bounces the "!" chip instead of
## revealing its own chip, fine until the collections row gets its reveal.
func play_lock_in(on_done: Callable) -> void:
	playing = true
	var cards := _shown()
	var sc := _score(cards)
	var beats := score_beats(cards, sc)
	var tiers := Orders.tiers(Orders.check_round(Game.state))
	var qm := _qm
	if not rival.is_empty():
		qm = _tally
		await _rival_in()
		if not is_instance_valid(self):
			return
	qm.show_score(0, tiers)
	var pts := 0.0
	var mult := 1.0
	for i in beats.size():
		await get_tree().create_timer(0.22 if i > 0 else 0.0).timeout
		if not is_instance_valid(self):
			return
		var b: Dictionary = beats[i]
		for n in b.cards:
			bounce(_mat_nodes.get(n, _chip_nodes.get("cap:" + n)))
		if not b.cards.is_empty():
			_beat_pop(_mat_nodes.get(b.cards[0], _chip_nodes.get("cap:" + b.cards[0])), b)
		if b.has("chip"):
			bounce(_chip_nodes.get(b.chip, _chip_nodes.get("new") if b.chip == "collection" else null))
		pts += b.points
		mult += b.mult
		qm.show_score(pts * mult, tiers)
		bounce(qm.total_label())
	await get_tree().create_timer(0.38 + 0.15).timeout
	qm.show_score(sc.total, tiers)
	bounce(qm.total_label())
	bounce(_chip_nodes.get("order"))
	await get_tree().create_timer(0.38 + 0.3).timeout
	for col in sc.cols if rival.is_empty() else []:
		if not Util.get_or(Progress.prefs, "everUnlockedMatCollections", []).has(col.id):
			Progress.discover_collection(col.id)
	on_done.call()


## lockInScoreBeats(): every card's points; every complete recipe again
## (the card and its ingredients); each completed collection's bonus; each
## station / suit / component combo's multiplier; then whatever the
## capstone signatures add, as one points beat and one multiplier beat.
static func score_beats(cards: Array, sc: Dictionary) -> Array:
	var beats := []
	for c in cards:
		beats.append({"cards": [c.name], "points": c.points, "mult": 0})
	for c in cards:
		if Mat.is_complete(c, cards):
			var need := Mat.direct_items(c)
			beats.append({"cards": [c.name] + cards.filter(func(m): return need.has(m.name)).map(func(m): return m.name), "points": c.points, "mult": 0})
	for col in sc.cols:
		beats.append({"cards": cards.filter(func(c): return col.items.has(c.name)).map(func(c): return c.name), "points": col.bonus, "mult": 0, "chip": "collection"})
	for kind in ["station", "suit", "component"]:
		for g in sc.combos[kind]:
			var members: Array = cards.filter(func(c): return (c.stations.has(g.name) if kind == "station"
				else c.pips.has(g.name) if kind == "suit" else c.name == g.name or Mat.direct_items(c).has(g.name)))
			beats.append({"cards": members.map(func(c): return c.name), "points": 0, "mult": g.bonus, "chip": kind + ":" + g.name})
	# Made inside one play: counted again (Mat.together).
	var tg: Dictionary = sc.get("together", {"combos": [], "complete": [], "cols": []})
	for g in tg.combos:
		var members: Array = cards.filter(func(c): return (c.stations.has(g.name) if g.kind == "station"
			else c.pips.has(g.name) if g.kind == "suit" else c.name == g.name or Mat.direct_items(c).has(g.name)))
		beats.append({"cards": members.map(func(c): return c.name), "points": 0, "mult": g.bonus, "chip": g.kind + ":" + g.name})
	for c in cards:
		if tg.complete.has(c.name) and Mat.is_complete(c, cards):
			beats.append({"cards": [c.name] + Mat.direct_items(c).filter(func(n): return Mat.has(cards, n)), "points": c.points, "mult": 0})
	for col in tg.cols:
		beats.append({"cards": cards.filter(func(c): return col.items.has(c.name)).map(func(c): return c.name), "points": col.bonus, "mult": 0, "chip": "collection"})
	var sig := func(names: Array) -> Array: return cards.filter(func(c): return names.has(c.name)).map(func(c): return c.name)
	var pts := 0.0
	var mult := 0.0
	for b in beats:
		pts += b.points
		mult += b.mult
	if sc.base + sc.colBonus - pts != 0:
		beats.append({"cards": sig.call(["Robot", "Homestead", "Maglev Train", "Space Station"]), "points": sc.base + sc.colBonus - pts, "mult": 0})
	if sc.mult - 1 - mult != 0:
		beats.append({"cards": sig.call(["Coral Reef", "Ecosystem"]), "points": 0, "mult": sc.mult - 1 - mult})
	return beats


## A punch with weight (the user, 2026-11-26: Balatro-like, not a glide):
## snaps to 1.3x in 70 ms, then springs back past 1 and settles (elastic).
## A new punch on the same node replaces the one running.
static func bounce(c) -> void:
	if not is_instance_valid(c):
		return
	c.pivot_offset = c.size / 2
	var tw: Tween = Juice._tween(c)
	tw.tween_property(c, "scale", Vector2(1.3, 1.3), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "scale", Vector2.ONE, 0.36).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## A Lock-In beat's "+points" or "+×mult" pops out over its first card,
## overshooting, then drifts up and fades.
func _beat_pop(on: Control, b: Dictionary) -> void:
	if not is_instance_valid(on) or not Juice.on() or App.current == null:
		return
	var pts: bool = b.points != 0
	var l := Tok.label(("+%s" % _num(b.points)) if pts else ("+×%s" % _num(b.mult)), 20, Color.WHITE if pts else Color("#ffd166"), 900)
	l.add_theme_color_override("font_outline_color", Tok.OK.darkened(0.35) if pts else Color("#4a2f8a"))
	l.add_theme_constant_override("outline_size", 6)
	l.size = l.get_minimum_size()
	var r := App.current.local_rect(on.get_global_rect())
	l.position = Vector2(r.get_center().x - l.size.x / 2, r.position.y - l.size.y * 0.4)
	l.pivot_offset = l.size / 2
	l.scale = Vector2(0.3, 0.3)
	App.current.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.12)
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 26, 0.36).set_delay(0.28)
	tw.tween_property(l, "modulate:a", 0.0, 0.36).set_delay(0.28)
	tw.chain().tween_callback(l.queue_free)


## The row right under the mat (the user, 2026-12-03): the page's views on
## the left, "?" on the right, all its size; a challenge's Pass beside it and its
## rule in the middle, bigger (the user, 2026-12-04).
## A tablet's hand (block): Pass and "?" go under the views, the rule to the right end.
func _check_row(y: float, block := false) -> void:
	var h = Game.check_hand()
	if h != null:
		_hand_button("pass", null, Vector2(side + ROW + 4, y + ROW + 4) if block else Vector2(size.x - side - 2 * ROW - 6, y), ROW, hand_pass, pass_hint(h))
		var o = Orders.current(Game.state)
		if o != null:
			var k := ORDER_SCALE * 1.5
			var rule := _bigger(_order_chip(o, _sc), k)
			rule.size = rule.custom_minimum_size
			rule.position = (Vector2(size.x - side - CORNER - 6 - 26, y + WIDE_BLOCK / 2) if block else Vector2(size.x / 2, y + ROW / 2 - 2)) - Vector2(3 + 13.5, 6 + 13.5) * k  # its circle's middle there
			rule.set_meta("cmp", "hand:rule")
			rule.get_child(0).modulate.a = 1.0  # the small one over the mat dims while it has no effect
			rule.get_child(0).gui_input.connect(func(ev): if Tap.tap(ev) and App.current: OrderInfo.open(App.current))
			_body.add_child(rule)
	var help := _help_button()
	help.position = Vector2(side + 2 * (ROW + 4), y + ROW + 4) if block else Vector2(size.x - side - ROW, y)
	_body.add_child(help)
	_view_buttons(Vector2(side, y), ROW)


## The rules "?" (the Inventory & Display tutorial, App.inventory_rules).
func _help_button() -> TextureRect:
	var help := TextureRect.new()
	help.texture = load("res://assets/ui/btn_help.webp")
	help.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	help.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	help.size = Vector2(ROW, ROW)
	help.set_meta("cmp", "btn:rules")
	help.gui_input.connect(func(ev): if Tap.tap(ev) and App.current: App.current.inventory_rules())
	return help


## The Inventory's filter, in the bottom-right corner: its tray over it toggles stations
## and suits (lit: shown; none lit: everything). The button glows gold while
## a filter is on.
func _filter_button() -> void:
	var at := Vector2(size.x - 3 - CORNER, size.y - _hub_h - 6 - CORNER)
	var on := not (filt_st.is_empty() and filt_su.is_empty())
	var b := TextureRect.new()
	b.texture = load("res://assets/ui/btn_filter.webp")
	b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	b.size = Vector2(CORNER, CORNER)
	b.position = at
	b.set_meta("cmp", "inv:filter")
	if on:
		b.add_child(_lit_ring(CORNER))
	b.gui_input.connect(func(ev): if Tap.tap(ev):
		filter_open = not filter_open
		_redraw())
	_body.add_child(b)
	if not filter_open:
		return
	var catch := Control.new()  # a tap outside closes it
	catch.size = size
	catch.gui_input.connect(func(ev): if Tap.tap(ev):
		filter_open = false
		_redraw())
	_body.add_child(catch)
	_body.move_child(catch, b.get_index())
	var stations: Array = Data.t("STATION_TRACKER_ORDER")
	var suits: Array = Data.t("ELEMENT_SUIT_LABEL").keys()
	const CELL := 40.0
	var tw := 14 + 4 * (CELL + 4) - 4 + 14  # 4 a row: the stations in two, the suits under them
	var tray := Panel.new()
	tray.add_theme_stylebox_override("panel", Tok.box(Color("#14263a"), 12, 2, Tok.GOLD, 6, 3))
	tray.size = Vector2(tw, 38 + 3 * (CELL + 6) + 8)
	tray.position = Vector2(size.x - 10 - tray.size.x, at.y - 8 - tray.size.y)
	tray.set_meta("cmp", "inv:filtertray")
	_body.add_child(tray)
	var title := Tok.label("Filter", 14, Color.WHITE, 900)
	title.position = Vector2(14, 8)
	tray.add_child(title)
	var clear := Tok.label("Clear", 13, Tok.GOLD, 800)
	clear.position = Vector2(tw - 56, 9)
	clear.size = Vector2(44, 18)
	clear.mouse_filter = MOUSE_FILTER_STOP
	clear.set_meta("cmp", "inv:filterclear")
	clear.gui_input.connect(func(ev): if Tap.tap(ev):
		filt_st.clear()
		filt_su.clear()
		_redraw())
	tray.add_child(clear)
	var cells: Array = stations.map(func(st): return [filt_st, st, Catalog.station(st).emoji]) + suits.map(func(su): return [filt_su, su, "suitdisc:" + su])
	for i in cells.size():
		var c: Array = cells[i]
		var set: Dictionary = c[0]
		var key: String = c[1]
		var row := i / 4 if i < stations.size() else 2
		var col := i % 4 if i < stations.size() else i - stations.size()
		var cell := Panel.new()
		cell.add_theme_stylebox_override("panel", Tok.box(Color("#2a4766") if set.has(key) else Color("#1b2f45"), 9, 2, Tok.GOLD if set.has(key) else Color("#35506e")))
		cell.size = Vector2(CELL, CELL)
		cell.position = Vector2(14 + col * (CELL + 4), 38 + row * (CELL + 6))
		var ic := Tok.icon(c[2], 26)
		ic.position = Vector2(7, 7)
		cell.add_child(ic)
		if not set.has(key) and not set.is_empty():
			cell.modulate = Color(0.75, 0.75, 0.75)
		cell.set_meta("cmp", "filter:" + key)
		cell.gui_input.connect(func(ev): if Tap.tap(ev):
			if set.has(key):
				set.erase(key)
			else:
				set[key] = true
			_redraw())
		tray.add_child(cell)


## Between checks, in the row under the mat: the fold in the middle, the Combo
## Lab (or a run's lab's way out) beside "?", and where the mat can be changed
## 💾 and Clear left of it.
func _tool_row(y: float) -> void:
	var fold := _tile(ROW)
	fold.position = Vector2((size.x - ROW) / 2, y)
	fold.add_child(_chevron())
	fold.set_meta("cmp", "mat:fold")
	Tok.grow_hit(fold, 3)
	fold.gui_input.connect(func(ev): if Tap.tap(ev):
		_fold(not _folded())
		_redraw())
	_body.add_child(fold)
	var x2 := size.x - side - ROW - 6
	var out: bool = Game.ctx.get("labFromRun", false)
	if out or locked() and not Game._in_check():  # the lab is where combos are tried, with this run's items; never during a check, even before its hand is dealt (the user, 2026-11-26)
		x2 -= ROW
		var lab := _tile(ROW)
		lab.position = Vector2(x2, y)
		var pic := _card_icon("btn_close.webp") if out else Tok.icon("🧪", 24)
		pic.size = Vector2(24, 24)
		pic.position = Vector2(5, 5)
		lab.add_child(pic)
		lab.set_meta("cmp", "hand:exit" if out else "hand:lab")
		Tok.grow_hit(lab, 3)
		lab.gui_input.connect(func(ev): if Tap.tap(ev) and App.current:
			if out:
				App.current.exit_run_lab()
			else:
				App.current.open_combo_lab(true))
		_body.add_child(lab)
		x2 -= 6
	if locked() or view != "mat":
		return
	for b in [["Clear", 0.0, Game.clear_mat], ["💾", 30.0, func(): if App.current: LayoutsWindow.show_on(App.current)]]:
		var text: String = b[0]
		var is_text: bool = b[1] == 0.0
		var bw: float = b[1] if not is_text else Tok.font(800).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 24
		var bh := ROW if is_text else 30.0
		var btn := _round_button(text if is_text else "", Vector2(bw, bh), 12 if is_text else 13, Tok.GOLD)
		if not is_text:  # 💾 as its Noto image
			var ic: Control = Tok.icon(text, 15)
			ic.position = (Vector2(bw, bh) - ic.size) / 2
			btn.add_child(ic)
		x2 -= bw
		btn.position = Vector2(x2, y + (ROW - bh) / 2)
		btn.pressed.connect(b[2])
		btn.set_meta("cmp", "btn:" + text)
		_body.add_child(btn)
		x2 -= 3


## Draft & Craft: 1 of 3 packs, cards or stations to choose, on the mat once
## the elements are in.
func _draft_cards() -> bool:
	return Draft.phase(Game.state) in ["pick", "cards", "stations"] and not Game.ctx.get("gathering") and not Game.ctx.get("comboLab")


## The hub's middle button is the choice's too (also while the card taken flies to the deck).
func choosing() -> bool:
	return _draft_cards() or playing and Draft.phase(Game.state) in ["ready", "shop"]


func chosen() -> bool:
	return choice != "" and not playing


func take_choice() -> void:
	if not chosen():
		return
	if Draft.phase(Game.state) == "cards":
		_take()
	else:
		_chosen()


const CHOICE_GAP := 10.0
var choice := ""  # the card picked of the 3
var _jumped: Array = []  # the 3 that have jumped out, and when: a redraw never starts them over
var _jumped_at := 0


func _choice(page: Control) -> void:
	var opts: Array = Game.state.draft.opts
	var cw := (page.size.y - 2 * CHOICE_GAP) / card_ratio
	if _jumped != opts:
		_jumped = opts.duplicate()
		_jumped_at = Time.get_ticks_msec()
	var phase := Draft.phase(Game.state)
	for i in opts.size():
		var n: String = opts[i].name if phase == "pick" else opts[i]
		var sz := Vector2(cw, cw * card_ratio)
		var up: bool = phase == "cards" and Game.state.items.has(n)  # in the deck already: taken again, it's upgraded (the user, 2026-12-04)
		var card: Control = ItemCard.make(n, {"size": true, "level": Draft.next_level(Game.state, n)}) if phase == "cards" else choice_tile(opts[i], sz, int(Game.state.draft.get("tier", 1)))
		card.size = sz
		card.position = Vector2((page.size.x - opts.size() * cw - (opts.size() - 1) * CHOICE_GAP) / 2 + i * (cw + CHOICE_GAP), (page.size.y - card.size.y) / 2)
		Juice._ignore_mouse(card)
		card.mouse_filter = MOUSE_FILTER_STOP
		card.set_meta("cmp", "choice:" + n)
		if up and not Draft.can_take(Game.state, n):  # gold already: only to look at
			var grey := Panel.new()
			grey.add_theme_stylebox_override("panel", Tok.box(Color(0.2, 0.22, 0.25, 0.6), 12))
			grey.size = sz
			grey.mouse_filter = MOUSE_FILTER_IGNORE
			card.add_child(grey)
			var t := Tok.tick(Color.WHITE, 30, Tok.OK)
			t.position = Vector2(sz.x - 22, -8)
			card.add_child(t)
			page.add_child(card)
			_jump(card, i)
			continue
		card.gui_input.connect(func(ev): if Tap.tap(ev):
			choice = n
			_redraw()
			if App.current:
				App.current.sync_hub())
		if up:
			card.opts.up = true
		if n == choice:
			var ring := Panel.new()
			ring.add_theme_stylebox_override("panel", Tok.box(Color.TRANSPARENT, 14, 4, Color("#4fe583")))
			ring.position = Vector2(-6, -6)
			ring.size = card.size + Vector2(12, 12)
			ring.mouse_filter = MOUSE_FILTER_IGNORE
			card.add_child(ring)
			card.move_child(ring, 0)  # under a pack's tier
			var add := _round_button({"pick": "Open", "cards": "Upgrade" if up else "Add", "stations": "Go"}[phase], Vector2(84 if up else 62 if phase != "cards" else 56, DraftScreen.BUY), 14, Color("#4fe583"))  # where the shop's Craft is
			add.position = Vector2((cw - add.size.x) / 2, -DraftScreen.OVER)
			add.set_meta("cmp", "choice:take")
			add.pressed.connect(take_choice)
			card.add_child(add)
		page.add_child(card)
		_jump(card, i)


func _jump(card: Control, i: int) -> void:
	var wait := 0.3 + i * 0.14 - (Time.get_ticks_msec() - _jumped_at) / 1000.0
	if Juice.on() and wait > 0:  # as in New Items Unlocked (UnlockReveal)
		card.pivot_offset = card.size / 2
		card.scale = Vector2.ZERO
		card.create_tween().tween_property(card, "scale", Vector2.ONE, 0.4).set_delay(wait) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


const TIERS := ["I", "II", "III", "IV"]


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
		seal.mouse_filter = MOUSE_FILTER_IGNORE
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
	var foe: bool = not pack and Util.get_or(Game.state.draft, "rivals", {}).has(n)
	var px := minf(sz.x - 20, sz.y - (88 if foe else 56 if kind == "suit" else 70))
	var ic := Tok.icon(Catalog.station(n).emoji if kind == "station" else "suitdisc:" + n if kind == "suit" else Data.t("ITEM_EMOJI")[n], px)
	ic.position = Vector2((sz.x - px) / 2, 19)
	p.add_child(ic)
	var l := Tok.label({"station": n, "suit": n.capitalize()}.get(kind, "Contains
" + n), 14, Color.WHITE, 900)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", -5)
	l.position = Vector2(6, 19 + px)
	l.size = Vector2(sz.x - 12, sz.y - px - 19 - (17 if pack else 6))
	p.add_child(l)
	if pack and tier > 0:  # on its corner, where a card's points are (the user, 2026-12-04)
		var rim := ItemCard.round_rim(38)
		rim.position = Vector2(-9, -11)
		var t := Tok.label(TIERS[tier - 1], 16, Color("#ffd166"), 900)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		t.size = rim.size
		rim.add_child(t)
		p.add_child(rim)
	if foe:  # how hard its display is to beat (the user, 2026-12-04)
		l.size.y -= 24
		var hard := Draft.hardness(Game.state, n)
		var sc := Tok.label(Draft.LEVELS[hard], 17, [Color("#7dff9b"), Color("#ffe08a"), Color("#ff9d7d")][hard], 900)
		sc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sc.position = Vector2(6, sz.y - 32)
		sc.size = Vector2(sz.x - 12, 24)
		p.add_child(sc)
	return p


## The picked pack opens, its cards in its place; the picked station is faced.
func _chosen() -> void:
	var n := choice
	choice = ""
	if Draft.phase(Game.state) == "pick":
		Game.draft_do(Draft.choose_pack, [n])
		return
	playing = true  # as it is until the curtain covers it
	Game.draft_do(Draft.choose_station, [n])
	if Draft.phase(Game.state) == "shop":
		App.current.close_panel()
	else:
		App.current._draft_next()


## While they choose (the user, 2026-12-03): all but the mat
## dark, a gold glow round the mat, the title over it. Taps go through: the
## deck below can still be looked through.
func _spotlight(page: Control) -> void:
	var spot := Control.new()
	spot.size = Vector2(size.x, size.y - _hub_h)
	spot.mouse_filter = MOUSE_FILTER_IGNORE
	spot.set_meta("cmp", "choice:spot")
	var r := page.get_rect()
	var glow := Tok.box(Color.TRANSPARENT, 14, 4, Color("#ffe08a"), 12, 0, Color("#ffd35a", 0.6))
	glow.draw_center = false  # round the mat, not over it
	spot.draw.connect(func():
		var dark := Color(4 / 255.0, 6 / 255.0, 10 / 255.0, 0.65)
		spot.draw_rect(Rect2(0, 0, size.x, r.position.y), dark)
		spot.draw_rect(Rect2(0, r.end.y, size.x, spot.size.y - r.end.y), dark)
		spot.draw_style_box(glow, r.grow(4)))
	var t := Tok.label({"pick": "Choose a Tier %s Pack!" % TIERS[int(Game.state.draft.get("tier", 1)) - 1], "cards": "Choose 1 of %d Cards!" % Game.state.draft.opts.size(), "stations": "Choose a Station!"}[Draft.phase(Game.state)], 26, Color("#ffe08a"), 900)
	t.add_theme_color_override("font_shadow_color", Color.BLACK)
	t.add_theme_constant_override("shadow_offset_y", 3)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.position = Vector2(0, r.position.y - 46)
	t.size = Vector2(size.x, 36)
	spot.add_child(t)
	_body.add_child(spot)
	_body.move_child(spot, page.get_index())  # behind the mat: Add stands over its edge
	if Juice.on() and Time.get_ticks_msec() - _jumped_at < 100:
		spot.modulate.a = 0
		spot.create_tween().tween_property(spot, "modulate:a", 1.0, 0.3)


## The deck under them, as rows by points, lowest first (the user, 2026-12-03).
func _deck_list(y: float) -> void:
	selected = ""
	_scroll.position = Vector2(0, y)
	_scroll.size = Vector2(size.x, size.y - _hub_h - y)
	var key := "deck|%d|%d|%s" % [Game.state.items.size(), int(size.x), Game.state.get("ups")]
	if key == _inv_key:
		return
	_inv_key = key
	for c in _scroll.get_children():
		_scroll.remove_child(c)
		c.queue_free()
	_inv_cards.clear()
	var inv: Array = Game.state.items.map(func(n): return Mat.card(Game.state, n)).filter(func(c): return c != null)
	inv = Util.stable_sort(inv, func(a, b): return a.points - b.points if b.points != a.points else a.name.nocasecmp_to(b.name))
	var list := Control.new()
	list.mouse_filter = MOUSE_FILTER_PASS
	_scroll.add_child(_inv_list(list, inv, 18, size.x - 36, 8, size.x))


## The picked card taken: it swooshes down to its place in the deck's list,
## and is a row there.
func _take() -> void:
	if playing:  # a second tap on Add
		return
	var n := choice
	choice = ""
	var card := _find_cmp(_page, "choice:" + n)
	playing = true  # stays as it is till the next challenge's curtain
	if card == null or not Game.draft_do(Draft.choose_card, [n]):
		playing = false
		return
	var fly := ItemCard.make(n, {"size": true})
	fly.size = card.size
	fly.position = card.global_position - global_position
	Juice._ignore_mouse(fly)
	add_child(fly)
	card.modulate.a = 0
	var from := _scroll.scroll_vertical
	_deck_list(_scroll.position.y)
	var row: Control = _inv_cards[n]
	row.modulate.a = 0
	App.current.draft_got(n, false)
	await get_tree().process_frame  # the list's new height
	if not is_instance_valid(row):
		return
	var to := clampf(row.position.y - _scroll.size.y / 2, 0, maxf(0, row.get_parent().size.y - _scroll.size.y))
	_scroll.scroll_vertical = from
	var t := 0.5 if Juice.on() else 0.0
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_scroll, "scroll_vertical", int(to), t)
	tw.tween_property(fly, "position", _scroll.position + row.position - Vector2(0, to), t)
	tw.tween_property(fly, "scale", Vector2.ONE * row.size.y / fly.size.y, t)
	var spot := _find_cmp(_body, "choice:spot")
	if spot:
		tw.tween_property(spot, "modulate:a", 0.0, t * 0.6)
	tw.chain().tween_callback(func():
		fly.queue_free()
		if is_instance_valid(row):
			row.modulate.a = 1
			Juice.pop_in(row))


## The run's mat between checks (card playing, the user 2026-11-23): locked
## in, changed only by playing cards at a check; tried freely in the lab,
## and arranged freely in a score mission.
func locked() -> bool:
	return browsing or (not Game.ctx.get("comboLab", false) and Game.check_hand() == null and not Missions.of(Game.state).has("score"))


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


## The minimised mat (matMiniRowHTML()): the mat's cards as icons, 8 a
## row, then how full it is in tier 1 units (a tier 1 card 1, a normal card
## a slot's worth; capstones sit beside the mat); a tap shows the mat again. Returns the
## y under it.
func _mini_row(cards: Array, L: Dictionary, at: Vector2, w: float) -> float:
	var per: int = L.perSlot
	var used := 0
	for c in cards:
		used += 0 if Mat.is_capstone(c) else 1 if Mat.is_tier1(c) else per  # capstones: beside the mat
	var cap := 0
	for k in L.kinds:
		if k != "locked":
			cap += 1 if k == "top" else per
	var row := Panel.new()
	row.add_theme_stylebox_override("panel", Tok.box(Color("#cda874"), 12, 2, Color("#a67c4a")))
	row.set_meta("cmp", "mat:mini")
	var room := Tok.label("%d/%d" % [used, cap], 14, Color("#181614"), 900)
	var rw := room.get_minimum_size().x
	var cell := (w - 16 - rw - 8 - 7 * 3) / 8
	var lines := maxi(1, ceili(cards.size() / 8.0))
	var h := 12 + lines * 28 + (lines - 1) * 3
	row.position = at
	row.size = Vector2(w, h)
	if cards.is_empty():
		var none := Tok.label("Nothing on the mat yet", 12, Color(0.094, 0.086, 0.078, 0.7), 700)
		none.position = Vector2(8, (h - none.get_minimum_size().y) / 2)
		row.add_child(none)
	for i in cards.size():
		var ic := Tok.icon(cards[i].emoji, 24)
		ic.position = Vector2(8 + (i % 8) * (cell + 3) + (cell - 24) / 2, 6 + (i / 8) * 31 + 2)
		ic.mouse_filter = MOUSE_FILTER_IGNORE
		row.add_child(ic)
	room.position = Vector2(w - 8 - rw, (h - room.get_minimum_size().y) / 2)
	row.add_child(room)
	row.gui_input.connect(func(ev): if Tap.tap(ev):
		_fold(false)
		_redraw())
	_body.add_child(row)
	return at.y + h


## The fold button's chevron (.mcb-chev: a 9px corner, pointing up).
func _chevron() -> Control:
	var c := Control.new()
	c.position = Vector2(ROW / 2 - 19, ROW / 2 - 10)
	c.size = Vector2(38, 20)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var pts := PackedVector2Array([Vector2(13, 7), Vector2(19, 13), Vector2(25, 7)]) if _folded() \
			else PackedVector2Array([Vector2(13, 13), Vector2(19, 7), Vector2(25, 13)])  # down when minimised
		c.draw_polyline(pts, GOLD_LINE, 2.5, true))
	return c


## The scrolling item list (.dbody padding 16px 18px; renderMatResultsGrid()):
## search bar, then owned cards by tier, highest first; tapping one puts it
## on the mat or takes it off.
func _inventory(width: float) -> Control:
	var list := Control.new()
	list.mouse_filter = MOUSE_FILTER_PASS  # wheel and touch drags reach the ScrollContainer
	var pad := 18.0
	var w := width - 2 * pad
	var y := 8.0
	var search := Label.new()
	search.text = "Search items or components…"
	search.add_theme_font_override("font", Tok.font(400))
	search.add_theme_font_size_override("font_size", 13)
	search.add_theme_color_override("font_color", Tok.MUTE)
	var ssb := Tok.box(Tok.SUNKEN, 8, 1.5, Tok.LINE)
	ssb.content_margin_left = 10
	search.add_theme_stylebox_override("normal", ssb)
	search.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	search.position = Vector2(pad, y)
	search.size = Vector2(w - 38 - 8, 38)
	search.set_meta("cmp", "inv:search")
	list.add_child(search)
	var b := Panel.new()  # 📋: the list view and back (Collections moved above, the user 2026-11-28)
	b.add_theme_stylebox_override("panel", Tok.box(Color("#241c3a"), 8, 2.5 if list_mode else 1.5, Tok.GOLD if list_mode else Color("#4a3a75")))
	var ic := Tok.icon("📋", 20)
	ic.position = Vector2(9, 9)
	b.add_child(ic)
	b.position = Vector2(pad + w - 38, y)
	b.size = Vector2(38, 38)
	b.set_meta("cmp", "inv:listview")
	b.gui_input.connect(func(ev): if Tap.tap(ev):
		list_mode = not list_mode
		_redraw())
	list.add_child(b)
	y += 38 + 10
	var inv: Array = Game.state.items.map(func(n): return Mat.card(Game.state, n)).filter(func(c): return c != null)
	var all_n := inv.size()
	var shows := func(c) -> bool: return (filt_st.is_empty() or c.stations.any(func(st): return filt_st.has(st))) and (filt_su.is_empty() or c.pips.any(func(su): return filt_su.has(su)))
	inv = inv.filter(shows)
	if inv.is_empty() and all_n > 0:  # the filter hides everything
		var none := Tok.label("Nothing matches those filters.", 14, Tok.MUTE, 700)
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		none.position = Vector2(pad, y + 20)
		none.size = Vector2(w, 20)
		none.set_meta("cmp", "inv:nomatch")
		list.add_child(none)
		list.custom_minimum_size = Vector2(width, y + 200)
		return list
	inv = Util.stable_sort(inv, func(a, b): return b.points - a.points if b.points != a.points else a.name.nocasecmp_to(b.name))
	if _list_on():
		return _inv_list(list, inv, pad, w, y, width)
	var col_w := (w - 3 * 8) / 4
	var row_h := col_w * card_ratio
	for band in Data.t("MAT_TIER_BANDS"):
		var items := inv.filter(func(c): return c.tier == band.tier)
		if items.is_empty():
			continue
		# Heading: a label between two lines (.mat-tier-heading, 6px padding, 10px below).
		var head := Tok.label(band.label, 13, Tok.INK2, 800)
		var hw := Tok.font(800).get_string_size(band.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		head.position = Vector2(pad + (w - hw) / 2, y + 6)
		head.set_meta("cmp", "inv:head:" + band.key)
		list.add_child(head)
		for k in 2:
			var ln := ColorRect.new()
			ln.color = Tok.LINE2
			ln.size = Vector2((w - hw) / 2 - 8, 2)
			ln.position = Vector2(pad + k * ((w + hw) / 2 + 8), y + 6 + 9)
			list.add_child(ln)
		y += 6 + 18 + 6 + 10
		var t1: bool = band.tier == "MATERIAL"
		var h := (row_h - 2) / 2 if t1 else row_h
		var x := 0
		for c in items:
			var span := 2 if c.tier == "CAPSTONE" else 1
			if x + span > 4:
				x = 0
				y += h + 8
			var opts := {"mini": t1, "wide": span == 2, "on": _spent(c.name), "tag": "inv:" + c.name,
				"stations_left": true}  # stations bottom-left, left to right (the user, 2026-11-27)
			if Game.uses_left(c.name) >= 0:  # Hard Mode: uses left on the picture (the Inventory, never the mat)
				opts.uses = Game.uses_left(c.name)
			var card := ItemCard.make(c.name, opts)
			card.position = Vector2(pad + x * (col_w + 8), y)
			card.size = Vector2(col_w * span + 8 * (span - 1), h)
			card.set_meta("cmp", "inv:" + c.name)
			_inv_cards[c.name] = card
			card.gui_input.connect(_on_card_input.bind(c.name))
			list.add_child(card)
			x += span
		y += h + 14
	_inv_ring = _selected_ring(Vector2.ZERO, Vector2.ZERO)
	_inv_ring.visible = false
	list.add_child(_inv_ring)
	list.move_child(_inv_ring, 0)
	list.custom_minimum_size = Vector2(width, y + 150)  # room to scroll clear of the hub
	return list


## The 📋 view: the station list view's one-line rows, across the screen
## (picture, name, suit icons, parts; the user, 2026-11-27); a tap puts the
## item on the Crafting Bench above, as in the card view.
const ROW_FIT := 0.99  # row_parts' shared size: every row fits at it but Car, Fruit Cake (0.82) and Planet, which shrink


func _inv_list(list: Control, inv: Array, pad: float, w: float, y: float, width: float) -> Control:
	for c in inv:
		var row := StationScreen.wide_row(c.name, w, true)
		row.position = Vector2(pad, y)
		row.set_meta("cmp", "inv:" + c.name)
		if _spent(c.name):
			row.modulate = Color(0.6, 0.6, 0.6)
		_inv_cards[c.name] = row
		row.gui_input.connect(_on_card_input.bind(c.name))
		list.add_child(row)
		y += row.size.y + 6
	_inv_ring = _selected_ring(Vector2.ZERO, Vector2.ZERO)
	_inv_ring.visible = false
	list.add_child(_inv_ring)
	list.move_child(_inv_ring, 0)
	list.custom_minimum_size = Vector2(width, y + 150)
	return list


## A row's components in one line (elements first, then items by points; no
## "+"), at ROW_FIT, shrunk to fit room when wider. Planet's 16 elements
## shrink too.
## wrap > 0: full size, onto a new line (22 + 4 down) past that width
## instead of shrinking (the list view's rows: only Planet wraps).
## u: every part this many times the size.
static func row_parts(name: String, at: Vector2, room: float, wrap := 0.0, u := 1.0) -> Control:
	var e = Catalog.entry(name)
	var holder := Control.new()
	holder.position = at
	holder.mouse_filter = MOUSE_FILTER_IGNORE
	if e == null:
		return holder
	var seen := {}
	var toks := []
	for r in e.reqs:
		if not seen.has(r.kind + ":" + r.name):
			seen[r.kind + ":" + r.name] = true
			toks.append(r)
	var pts: Dictionary = Data.t("ITEM_POINTS")
	toks = toks.filter(func(r): return r.kind == "element") + Util.stable_sort(toks.filter(func(r): return r.kind != "element"),
		func(a, b): return pts.get(a.name, 0) - pts.get(b.name, 0))
	var x := 0.0
	for r in toks:
		var part: Control
		if r.kind == "element":
			var l := Tok.label(r.name, 11 * u, Color("#181614"), 800)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.add_theme_stylebox_override("normal", Tok.box(Color.WHITE, 6, 1.5, Color.BLACK))
			l.clip_text = true
			l.size = Vector2(Tok.font(800).get_string_size(r.name, HORIZONTAL_ALIGNMENT_LEFT, -1, int(round(11 * u))).x + 10 * u, 22 * u)
			part = l
		else:
			part = Tok.icon(Data.t("ITEM_EMOJI").get(r.name, ""), 22 * u)
			part.size = Vector2(22, 22) * u
			part.set_meta("glow", "component:" + r.name)
		var line := 0
		if wrap > 0 and x > 0 and x + part.size.x > wrap:
			x = 0.0
			line = holder.get_meta("lines", 1)
			holder.set_meta("lines", line + 1)
		part.position = Vector2(x, 26.0 * holder.get_meta("lines", 1) - 26.0)
		part.mouse_filter = MOUSE_FILTER_IGNORE
		holder.add_child(part)
		x += part.size.x + 4 * u
	if wrap > 0:
		holder.size = Vector2(wrap, 26.0 * holder.get_meta("lines", 1) - 4)
		return holder
	var natural := maxf(1, x - 4 * u)
	var k := minf(ROW_FIT, room / natural)
	holder.scale = Vector2(k, k)
	holder.set_meta("fit", k)
	holder.size = Vector2(natural, 22 * u)
	return holder


## A tap (not a scroll): at a check, the card big; in the Combo Lab (the
## user, 2026-11-26) it goes on the mat, or off it, and onto the Crafting
## Bench; browsing a run, the list view's side card shows it (again: hidden).
func _on_card_input(ev: InputEvent, name: String) -> void:
	if not Tap.tap(ev):
		return
	if Game.check_hand() != null:  # a check: a card laid is a card played; a tap shows it big
		last_tap = name
		_show_viewer()
		enlarge(name)
		return
	if _draft_cards() or _plain_list():
		App.current.show_card(name)
		return
	if not locked():
		selected = name
		var msg := Game.toggle_mat_card(name)  # redraws when it changes the mat
		if msg != "":
			_show_toast(msg)
			_redraw()
		return
	selected = "" if selected == name else name
	_redraw()


## A mat card tapped at a check (the user, 2026-11-26): its full card, big
## (like the hand's), over its own place; a tap on it or anywhere else puts
## it back. The same card again: just back.
func enlarge(name: String) -> void:
	var was := ""
	if is_instance_valid(_big):
		was = _big.get_meta("card")
		_big.queue_free()
		_big = null
	var at := _mat_nodes.get(name) as Control
	if was == name or at == null or App.current == null:
		return
	var app := App.current
	_big = Control.new()
	_big.size = app.size
	_big.mouse_filter = MOUSE_FILTER_IGNORE
	_big.set_meta("card", name)
	_big.set_meta("cmp", "mat:big")
	var back := Control.new()  # the whole screen: any tap (or Back: App.back finds "Close") puts it back
	back.name = "Close"
	back.size = app.size
	back.gui_input.connect(func(ev): if Tap.tap(ev): enlarge(name))
	_big.add_child(back)
	var full: CardPop = _hand_view.full_card(name) if is_instance_valid(_hand_view) else CardPop.side_card(name, 150.0, true)
	var sz: Vector2 = full.size * full.scale
	var r: Rect2 = app.local_rect(at.get_global_rect())
	full.position = Vector2(clampf(r.get_center().x - sz.x / 2, 8, app.size.x - 8 - sz.x), clampf(r.get_center().y - sz.y / 2, 8, app.size.y - 8 - sz.y))
	Juice._ignore_mouse(full)  # its taps reach the Close under it
	_big.add_child(full)
	app.add_child(_big)
	if Juice.on():  # grows out of the mat card
		var s0: Vector2 = full.scale
		full.pivot_offset = (r.get_center() - full.position) / s0  # pivot in the card's own units
		full.position -= full.pivot_offset * (Vector2.ONE - s0)  # a pivot shifts a scaled card: it ends where it was put, on screen (it went off the right edge)
		full.scale = s0 * (r.size.x / sz.x)
		full.create_tween().tween_property(full, "scale", s0, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _exit_tree() -> void:
	filt_st.clear()  # the filter lasts only while the Inventory is open (the user, 2026-11-28)
	filt_su.clear()
	filter_open = false
	if is_instance_valid(_big):  # it's on the App: it goes with the mat
		_big.queue_free()


## Card playing (PLAN.md steps 14-15): under the mat the page's views,
## Pass, Collections and the deck (Discard and Draw on the hub, the
## challenge on its chip above the mat); no Lock In: the check
## ends itself once nothing in the hand or deck fits; the hand
## fanned in two rows below. Picked hand cards play together from the hub's
## middle button (App._hand_tap), packed onto the mat automatically; what
## they'd add shows over the mat.
func _hand_area(h: Dictionary, page: Panel, keep: HandView = null) -> void:
	picks = picks.filter(func(n): return h.hand.has(n))
	selected = ""
	var bottom := size.y - _hub_h - 18  # clear of the hub's raised buttons
	var row_y := page.position.y + page.size.y + 6  # right under the page
	var wide := Tok.wide()
	var block_y := row_y
	_check_row(row_y, wide)
	if wide:
		_add_viewer(row_y + (WIDE_BLOCK - StationScreen.WIDE_ROW_H) / 2, WIDE_SIDE)
		row_y += WIDE_BLOCK + 6
	else:
		row_y = _add_viewer(row_y + ROW + 6)
	if not _ending and HandView.deal_at >= 0 and Hand.mat_full(h, Game.state) and App.current:  # nothing more fits: the check ends itself
		_ending = true
		get_tree().create_timer(0.9).timeout.connect(func(): if App.current and is_same(Game.check_hand(), h): App.current.auto_lock_in())  # no node captured: a freed one errors
	var top_y := row_y + PICKS
	_hand_view = keep if keep else HandView.new()
	if not keep:
		_hand_view.lift.connect(_lift)
	_hand_view.one_row = wide
	_hand_view.arc = 0.9 if wide else 1.5
	_hand_view.tilt_deg = 1.8 if wide else 3.0
	_hand_view.foot_side = 12.0 if wide else CORNER  # the front row between the corner buttons
	_hand_view.position = Vector2(0, top_y)
	_hand_view.size = Vector2(size.x, bottom - top_y)
	_body.add_child(_hand_view)
	if wide:
		_corner("collections", side, null, Callable(), block_y + ROW + 4, ROW)
	else:
		_corner("collections", 3)
	var dn := Tok.label(str(h.deck.size()), 17, Color.WHITE, 900)
	dn.add_theme_color_override("font_outline_color", Color("#0b2a40"))
	dn.add_theme_constant_override("outline_size", 6)
	dn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dn.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dn.size = Vector2(CORNER, CORNER - 6)
	dn.mouse_filter = MOUSE_FILTER_IGNORE
	_corner("deck", size.x - (side if wide else 3.0) - CORNER, dn, _browse.bind(true), block_y + (WIDE_BLOCK - CORNER) / 2 if wide else -1.0)
	_hand_view.show_hand(h.hand, picks, starred(h), last_tap)
	_show_preview()
	if App.current:
		App.current.sync_hub()


## The last card tapped, its compact row, at y; empty, the same room (the
## user, 2026-11-29: no jumping). Returns its bottom.
func _add_viewer(y: float, inset := 0.0) -> float:
	_viewer = Control.new()
	_viewer.position = Vector2(side + inset, y)
	_viewer.size = Vector2(size.x - 2 * (side + inset), StationScreen.WIDE_ROW_H)
	_viewer.mouse_filter = MOUSE_FILTER_IGNORE
	_viewer.set_meta("cmp", "hand:viewer")
	_body.add_child(_viewer)
	_show_viewer()
	return y + _viewer.size.y


## The viewer's row: the hand card picked last; in the deck (and Capstones)
## the last card tapped; between checks the one selected. Or a faint empty box. shortcut: Planet's row wraps taller than the slot; it spills over the buttons under it.
func _show_viewer() -> void:
	if not is_instance_valid(_viewer):
		return
	for c in _viewer.get_children():
		c.queue_free()
	var n: String = picks.back() if not picks.is_empty() else ""
	if Game.check_hand() == null:
		n = selected
	elif browsing or view == "caps" and Data.t("ITEM_TIER").get(last_tap) == "CAPSTONE":
		n = last_tap
	var ok: bool = n != "" and Catalog.entry(n) != null
	var row: Control
	if ok:
		row = StationScreen.wide_row(n, _viewer.size.x)
		row.set_meta("cmp", "hand:viewer:" + n)
	else:
		row = Panel.new()
		row.add_theme_stylebox_override("panel", Tok.box(Color(1, 1, 1, 0.04), 10, 1.5, Color(1, 1, 1, 0.12)))
		row.size = _viewer.size
	Juice._ignore_mouse(row)
	_viewer.add_child(row)


## Done: no more plays this check, lock in. Asks first while a hand card
## still fits (a slip of the finger shouldn't end the check).
func hand_pass() -> void:
	if Game.check_hand() == null or playing or App.current == null:
		return
	if browsing:
		_browse(false)
	var app := App.current
	if Game.check_hand().hand.any(func(n): return Hand.fits(Game.state, [n])):
		ConfirmDialog.ask(app, "Finish this check now?\nSome cards in your hand still fit on the mat.", app.hand_lock_in)
	else:
		app.hand_lock_in()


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
		ic.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(ic)
		var to: String = t[1]
		if view == to and not _folded():
			b.modulate = Color(0.55, 0.55, 0.55, 0.85)  # showing: greyed
		b.set_meta("cmp", "tab:" + t[0])
		Tok.grow_hit(b, 3)
		b.gui_input.connect(func(ev): if Tap.tap(ev) and (view != to or _folded()):
			view = to
			if _folded():
				_fold(false)
			_redraw())
		_body.add_child(b)
		x += px + 4
	return x


## Pass lit (the user, 2026-11-28): every tier 1 card played or discarded
## (none in the hand or the deck), a tier 1 space still open on the mat, and
## cards still in the hand: what's left can't fill it.
static func pass_hint(h: Dictionary) -> bool:
	if h.hand.is_empty():
		return false
	var t1 := func(n): return Catalog.mat_card(n) != null and Mat.is_tier1(Catalog.mat_card(n))
	if (h.hand + h.deck).any(t1):
		return false
	var s := Game.state
	for e in Data.t("ENTRIES"):  # any tier 1 card off the mat: would one fit?
		if e.tier == "MATERIAL" and t1.call(e.name) and not s.mat.has(e.name):
			return Mat.fits(Mat.on_mat({"mat": s.mat + [e.name], "items": s.items + [e.name]}), Mat.stage(s))
	return false


## Faded in the Inventory: on the mat, or (browsing mid-check) discarded:
## what's left shows what can still be drawn (the user, 2026-11-24).
func _spent(n: String) -> bool:
	if _plain_list() or _draft_cards():  # just what's owned
		return false
	var h = Game.check_hand()
	if Data.t("ITEM_TIER").get(n, "") == "CAPSTONE":
		return Mat.caps_on(Game.state).has(n)
	return Game.state.mat.has(n) or (browsing and h != null and h.discards.has(n))


func _tile(px: float) -> Panel:
	var b := Panel.new()
	b.add_theme_stylebox_override("panel", Tok.box(Color("#17334e"), px * 0.16, 2.5, Color("#2d5072"), 3, 2, Color(0, 0, 0, 0.6)))
	b.size = Vector2(px, px)
	return b


## Draw: the mat's Elements page (spend an element on a card), or back.
func _flip_view() -> void:
	if playing:
		return
	view = "mat" if view == "elements" else "elements"
	_redraw()


const ROW := 34.0  # a check's buttons under the mat: the "?"'s size
const PICKS := 24.0  # room over the hand for raised picks
const UNDER := 6 + ROW + 6 + StationScreen.WIDE_ROW_H + PICKS  # from the mat's foot to the hand
const CORNER := 50.0  # the buttons in the bottom corners
const WIDE_HAND := 168.0  # a tablet's hand
const WIDE_BLOCK := 2 * ROW + 4  # and the strip over it: buttons, the last card's row, buttons
const WIDE_SIDE := 3 * ROW + 2 * 4 + 6  # the buttons at each end of it
const WIDE_RATIO := 1.15  # the squarest its mat's cards get


## A white card icon (images/playing_card_icons.png, cut by hand into
## assets/ui), 32px on its long side.
static func _card_icon(n: String) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load("res://assets/ui/" + (n if n.contains(".") else n + ".png"))
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.size = Vector2(32, 32)
	t.mouse_filter = MOUSE_FILTER_IGNORE
	return t


## In a bottom corner, as 🔍 and Convert elsewhere (the user, 2026-12-03):
## Collections left; right the deck (or the Inventory's filter).
func _corner(id: String, x: float, rides: Control = null, fn := Callable(), y := -1.0, px := CORNER) -> void:  # y: not in the corner (a tablet's hand has the width)
	var at := Vector2(x, size.y - _hub_h - 6 - px if y < 0 else y)
	if id != "collections":
		_hand_button(id, rides, at, px, fn)
		return
	var b := ItemCard.round_star(px)
	b.position = at
	b.set_meta("cmp", "hand:collections")
	b.gui_input.connect(func(ev): if Tap.tap(ev): CollectionsWindow.from_button(b.get_global_rect()))
	_body.add_child(b)


## Pass / the deck: the user's square tile (assets/icons/v2/
## card_<id>.png, the picture is the button), what rides on it (the deck's count).
func _hand_button(id: String, rides: Control, at: Vector2, px: float, fn: Callable, lit := false) -> void:
	var b := TextureRect.new()
	b.texture = load("res://assets/icons/v2/card_%s.png" % id)
	b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	b.position = at
	b.size = Vector2(px, px)
	b.mouse_filter = MOUSE_FILTER_STOP
	Tok.grow_hit(b, 5)
	b.set_meta("cmp", "hand:" + id)
	if lit:
		b.add_child(_lit_ring(px))
	if id == "deck":  # a gold border on the tile, which fills this part of its square picture
		var gold := Panel.new()
		gold.add_theme_stylebox_override("panel", Tok.box(Color.TRANSPARENT, 8, 2.5, Tok.GOLD))
		gold.position = Vector2(0.025, 0.1) * px
		gold.size = Vector2(0.97, 0.775) * px
		gold.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(gold)
	if rides:
		b.add_child(rides)
	b.gui_input.connect(func(ev): if Tap.tap(ev): fn.call())
	_body.add_child(b)


## Draw while its page shows: a pale gold ring round the button.
static func _lit_ring(px: float) -> Panel:
	var r := Panel.new()
	r.add_theme_stylebox_override("panel", Tok.box(Color.TRANSPARENT, 14, 3, Color("#ffe08a")))  # round the square tile
	r.position = Vector2(-3, -3)
	r.size = Vector2(px + 6, px + 6)
	r.mouse_filter = MOUSE_FILTER_IGNORE
	return r


## A hand card tapped: picked, or put back if it was ("": a blank tap in
## the hand, let go of them all); any number. Changes only the hand
## and the preview, not the whole drawer (a full redraw took ~100ms on a PC
## with a turn-18 mat).
func _lift(n: String) -> void:
	if playing:  # a play's banner or count is showing: taps would be lost (review 3)
		return
	if n == "":
		picks = []
	elif picks.has(n):
		picks.erase(n)
	else:
		picks.append(n)
	last_tap = n
	_show_viewer()
	if view == "elements" and not picks.is_empty():  # picking to play: the mat again
		view = "mat"
		_redraw()
		return
	_hand_view.show_hand(Game.state.hand.hand, picks, starred(Game.state.hand), last_tap)
	_show_preview()
	if App.current:
		App.current.sync_hub()


## A tap on a blank space: nothing picked any more.
func _blank_tap(ev: InputEvent) -> void:
	if Tap.tap(ev) and (not picks.is_empty() or selected != ""):
		picks = []
		selected = ""
		_redraw()


## With cards picked: what playing them would add to the score, in a pill
## over the mat's top edge (or that they don't fit).
func _show_preview() -> void:
	_show_glow()
	if is_instance_valid(_preview):
		_preview.queue_free()
	_preview = null
	var after = Hand.score_after(Game.state, Game.ctx, picks) if not picks.is_empty() else null
	_fits = after != null
	if is_instance_valid(_qm) and Game.check_hand() != null:
		_qm.show_potential(after.total if after != null else 0.0)
	if picks.is_empty() or not is_instance_valid(_page) or view != "mat":
		return
	var before: Dictionary = _sc  # the mat's score as drawn (picks don't change it)
	var g = after.total - before.total if after != null else null
	var d := roundi(g) if g != null else 0
	var pill := Tok.label("No room on the mat" if g == null else "+%d" % d if d > 0 else "%d" % d if d < 0 else "±0", 13, Color.WHITE, 900)
	pill.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sb := Tok.box(Tok.MUTE if g == null or d == 0 else Tok.OK if d > 0 else Tok.BAD, 10, 2, Color.WHITE, 3, 2, Color(0, 0, 0, 0.4))
	sb.content_margin_left = 9
	sb.content_margin_right = 9
	pill.add_theme_stylebox_override("normal", sb)
	pill.size = pill.get_minimum_size()
	pill.position = Vector2((_page.size.x - pill.size.x) / 2, 6)
	pill.mouse_filter = MOUSE_FILTER_IGNORE
	pill.set_meta("cmp", "hand:gain")
	# Before Play: the combos the picks would make or grow, and the score
	# they'd bring the mat to (the user, 2026-11-24: playing blind was too
	# much of a gamble against the breakpoint).
	var shown: Control = pill
	if after != null:
		var chips := _preview_chips(before, after)
		var box := Panel.new()
		box.add_theme_stylebox_override("panel", Tok.box(Color(1, 0.953, 0.839, 0.96), 12, 2, Tok.GOLD, 0, 3, Color(0, 0, 0, 0.35)))
		box.mouse_filter = MOUSE_FILTER_IGNORE
		var x := 8.0
		var ch := 0.0
		for c in chips:
			c.position = Vector2(x, 4)  # its count badge rides 6px up
			c.size = c.custom_minimum_size
			Juice._ignore_mouse(c)
			box.add_child(c)
			x += c.size.x + 2
			ch = maxf(ch, c.size.y)
		var tot := Tok.label("= %d" % roundi(after.total), 13, Tok.CARD_INK, 900)
		var bh := maxf(ch + 6, 32)
		pill.add_theme_stylebox_override("normal", StyleBoxEmpty.new())  # one piece with the chips (the user, 2026-11-26): the gain as green text
		pill.add_theme_color_override("font_color", Tok.OK.darkened(0.25) if d > 0 else Tok.BAD if d < 0 else Tok.MUTE)
		pill.add_theme_font_size_override("font_size", 16)
		pill.size = pill.get_minimum_size()
		pill.position = Vector2(x + 4, (bh - pill.size.y) / 2)
		box.add_child(pill)
		tot.position = Vector2(pill.position.x + pill.size.x + 6, (bh - tot.get_minimum_size().y) / 2)
		tot.mouse_filter = MOUSE_FILTER_IGNORE
		box.add_child(tot)
		box.size = Vector2(tot.position.x + tot.get_minimum_size().x + 10, bh)
		box.position = Vector2((_page.size.x - box.size.x) / 2, 4)
		box.set_meta("cmp", "hand:preview")
		shown = box
	var layer := Control.new()  # the lit slots, then the pill over them: one queue_free clears it all
	layer.size = _page.size
	layer.mouse_filter = MOUSE_FILTER_IGNORE
	_page.add_child(layer)
	_preview = layer
	if g != null:
		for r in _landings(picks):  # where each picked card would go, lit (the user, 2026-11-23)
			var lit := Panel.new()
			lit.add_theme_stylebox_override("panel", Tok.box(Color(Tok.OK, 0.28), 10, 3, Tok.OK))
			lit.position = r.position
			lit.size = r.size
			lit.mouse_filter = MOUSE_FILTER_IGNORE
			lit.set_meta("cmp", "hand:landing")
			layer.add_child(lit)
	layer.add_child(shown)


## With cards picked (the user, 2026-12-03): the mat's live combos they share
## glow: the combo's icon over the mat, and the same icon on the picked cards
## and in the row above the hand.
func _show_glow() -> void:
	for g in _glows:
		if is_instance_valid(g):
			g.queue_free()
	_glows.clear()
	if picks.is_empty() or not is_instance_valid(_hand_view):
		return
	var live := {}
	for kind in ["station", "suit", "component"]:
		for g in _sc.combos[kind]:
			live[kind + ":" + g.name] = true
	for card in _hand_view.get_children():
		if not picks.has(card.get_meta("hand")) or not card is ItemCard:
			continue
		var c: Dictionary = Catalog.mat_card(card.item)
		for key in ["component:" + c.name] + Mat.direct_items(c).map(func(n): return "component:" + n) + c.stations.map(func(n): return "station:" + n) + c.pips.map(func(n): return "suit:" + n):
			if live.has(key):
				_glow(_chip_nodes.get(key))
		for i in c.pips.size():
			if live.has("suit:" + c.pips[i]):
				_glow(card._pips[i])
		for i in c.stations.size():
			if live.has("station:" + c.stations[i]):
				_glow(card._stations.get_child(i))
	if is_instance_valid(_viewer):
		for n in _viewer.find_children("*", "Control", true, false):
			if live.has(n.get_meta("glow", "")):
				_glow(n)


func _glow(on: Control) -> void:
	if on == null or _glows.any(func(g): return is_instance_valid(g) and g.get_parent() == on):
		return
	var g := Panel.new()
	g.add_theme_stylebox_override("panel", Tok.box(Color("#ffd35a"), 30, 0, Color.BLACK, 7, 0, Color("#ffc21a", 0.9)))
	g.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, -2)
	g.show_behind_parent = true
	g.mouse_filter = MOUSE_FILTER_IGNORE
	g.set_meta("cmp", "glow")
	on.add_child(g)
	_glows.append(g)


## Each combo's count as its chip shows it (combo_chips()).
static func _combo_counts(sc: Dictionary) -> Dictionary:
	var n := {}
	for kind in ["station", "suit", "component"]:
		for g in sc.combos[kind]:
			n[kind + ":" + g.name] = int(g.k)
	for t in sc.together.combos:
		n[t.kind + ":" + t.name] = n.get(t.kind + ":" + t.name, 0) + int(t.k)
	var found: Array = Util.get_or(Progress.prefs, "everUnlockedMatCollections", [])
	n.collection = sc.cols.filter(func(c): return found.has(c.id)).size()
	n.new = sc.cols.size() - n.collection
	return n


## The chips a play would add or grow (before -> after), and a chip for
## each item it would complete (with its recipe: x2, x3 made in one play).
static func _preview_chips(before: Dictionary, after: Dictionary) -> Array:
	var was := _combo_counts(before)
	var now := _combo_counts(after)
	var out := []
	for c in combo_chips(after, false):
		var k: String = c.get_meta("combo", "")
		if k != "" and now.get(k, 0) != was.get(k, 0):
			out.append(c)
		else:
			c.free()
	var homestead: bool = after.sigs.any(func(g): return g.name == "Homestead")
	for nm in after.completeNames:
		if not before.completeNames.has(nm):
			var x: int = (3 if homestead else 2) + (1 if after.together.complete.has(nm) else 0)
			out.append(_chip(_icon_circle(Data.t("ITEM_EMOJI").get(nm, ""), Tok.PARCHMENT, Tok.GOLD, 2), "×%d" % x))
	return out


## Where the picked cards would sit, at face value (the user, 2026-11-28):
## the open places the page shows now, filled in order. A bigger card takes
## the next empty slot; a tier 1 card the next place in a stack with room,
## then a half-height strip, then starts a stack in an empty slot. Nothing
## on the mat moves in the preview (the play itself packs the mat for the
## clearest look); a card with no place at face value isn't lit.
func _landings(names: Array) -> Array:
	var pack := Mat.pack(Mat.on_mat(Game.state), _stage())  # the mat as drawn
	var per: int = pack.L.perSlot
	var free_full := []  # empty full-size slots
	var stacks := []  # [slot, cards in it, its room] with room left
	var tops := []  # empty half-height strips
	for i in pack.slot.size():
		var sl: Dictionary = pack.slot[i]
		if sl.kind == "locked" or not slot_rects.has(i) or sl.has("card"):
			continue
		if sl.has("stack"):
			var room: int = 1 if sl.kind == "top" else per
			if sl.stack.size() < room:
				stacks.append([i, sl.stack.size(), room])
		elif sl.kind == "top":
			tops.append(i)
		else:
			free_full.append(i)
	var out := []
	var small := []
	for n in names:
		var c = Catalog.mat_card(n)
		if c == null:
			continue
		if Mat.is_tier1(c):
			small.append(n)
		elif not free_full.is_empty():
			out.append(_place(free_full.pop_front(), 0, 1))
	for n in small:
		if stacks.is_empty() and not tops.is_empty():
			stacks.append([tops.pop_front(), 0, 1])
		elif stacks.is_empty() and not free_full.is_empty():
			stacks.append([free_full.pop_front(), 0, per])
		if stacks.is_empty():
			break
		var st: Array = stacks[0]
		out.append(_place(st[0], st[1], st[2]))
		st[1] += 1
		if st[1] >= st[2]:
			stacks.pop_front()
	return out


## Place k of `room` in slot i (a stack's k-th card; room 1: the whole slot),
## in the page's coordinates.
func _place(i: int, k: int, room: int) -> Rect2:
	var r: Rect2 = slot_rects[i]
	var mh := (r.size.y - (room - 1) * 2) / room
	return Rect2(r.position - _page.position + Vector2(0, k * (mh + 2)), Vector2(r.size.x, mh))


## Can the picked cards be played (the hub's Play in full colour)?
func can_play() -> bool:
	return not picks.is_empty() and not playing and _fits


## The hub's Discard: the picked hand cards (any number), for
## one discard; the hand refills 1 for 1.
func hand_discard() -> void:
	var h = Game.check_hand()
	if h == null or playing:
		return
	if picks.is_empty():
		_show_toast("Tap cards in your hand first.")
		return
	var tossed := picks.duplicate()
	var from := _hand_rects(tossed)
	var msg := Hand.discard(h, picks)
	if msg != "":
		_show_toast(msg)
		return
	picks = []
	Game._changed()
	for i in tossed.size():  # off to the left, the refill rising in their place (HandView)
		if from.has(tossed[i]):
			Juice.toss(ItemCard.make(tossed[i], {"size": true}), from[tossed[i]][0], from[tossed[i]][1], i)


## The fan cards of these hand cards: name -> [global rect, rotation].
func _hand_rects(names: Array) -> Dictionary:
	var out := {}
	if is_instance_valid(_hand_view):
		for c in _hand_view.get_children():
			if c is ItemCard and c.has_meta("hand") and names.has(c.get_meta("hand")):
				out[c.get_meta("hand")] = [Rect2(c.global_position, c.size * c.get_global_transform().get_scale()), c.rotation]
	return out


## Play (the hub's middle button): the picked cards onto the mat, packed
## automatically; each flies from the hand into its place. A mat with no
## room left for anything ends the check (App.hand_lock_in).
func hand_play() -> void:
	var h = Game.check_hand()
	if h == null or playing:
		return
	if picks.is_empty():
		_show_toast("Tap cards in your hand to play them.")
		return
	var played := picks.duplicate()
	var gain = Hand.gain(Game.state, Game.ctx, played)
	if gain == null:
		_show_toast(Hand.play(h, Game.state, played))  # why not (changes nothing)
		return
	var found: Array = Util.get_or(Progress.prefs, "everUnlockedMatCollections", [])
	var fresh: Array = Hand.score_after(Game.state, Game.ctx, played).cols.filter(func(c): return not found.has(c.id))
	if not fresh.is_empty() and App.current and not Game.ctx.get("demo"):  # a collection found: its reveal first, then the count
		playing = true
		for col in fresh:
			await CollectionFound.show_on(App.current, col).closed
			if not is_instance_valid(self):
				return
			await get_tree().process_frame  # its Add discovers it after closing
			if not is_instance_valid(self):
				return
		playing = false
		if not is_same(Game.check_hand(), h):
			return
	var tg := Mat.together(Mat.on_mat({"mat": played}), {"matPlays": [played]})
	if not (tg.combos.is_empty() and tg.complete.is_empty() and tg.cols.is_empty()):
		playing = true  # the reveal: no redraws, no second Play
		var banner := _together_banner(tg)
		if is_instance_valid(_hand_view):
			for c in _hand_view.get_children():
				if c.has_meta("hand") and played.has(c.get_meta("hand")):
					bounce(c)
		await get_tree().create_timer(0.9 if Juice.calm() else 1.5).timeout
		if not is_instance_valid(self):
			return
		banner.queue_free()
		playing = false
		if not is_same(Game.check_hand(), h):
			return
	var from := {}
	if is_instance_valid(_hand_view):
		for c in _hand_view.get_children():
			if c.has_meta("hand") and played.has(c.get_meta("hand")) and not c.is_queued_for_deletion():
				from[c.get_meta("hand")] = c.get_global_rect()
	var msg := Hand.play(h, Game.state, played)
	if msg != "":
		_show_toast(msg)
		return
	view = "mat"
	picks = []
	Game._changed()
	Juice.buzz()
	for n in played:
		var to := _mat_nodes.get(n) as ItemCard
		if to and from.has(n):  # its look there: a small card stays small
			Juice.fly(ItemCard.make(n, to.opts.duplicate()), from[n], to)


## The window a play's own combos show in, in the middle of the screen: each
## line the icons it's made of, then its name, like a card hand's: a station's
## set ("Triplet" ... "Decuple"), a shared component ("3 of a Kind"), a suit
## ("Flush"); a whole recipe or collection by its own. The fewest icons on top;
## the lines come in one after another (the user, 2026-12-03).
const SET_NAMES := {3: "Triplet", 4: "Quadruplet", 5: "Quintuplet", 6: "Hextuple", 7: "Septuple", 8: "Octuple", 9: "Nonuple", 10: "Decuple"}
func _together_banner(tg: Dictionary) -> Control:
	const ICON := 32.0
	const TEXT := 18
	const ROW_H := 42.0
	const PAD := 18.0
	var lines := []  # [how many icons, the i-th one, the words]
	for t in tg.combos:
		var icon: String = Catalog.station(t.name).emoji if t.kind == "station" else "suit:" + t.name if t.kind == "suit" else Data.t("ITEM_EMOJI").get(t.name, "")
		var bg: Color = Tok.station_color(t.name) if t.kind == "station" else Tok.suit_color(t.name) if t.kind == "suit" else Tok.PARCHMENT
		var part: bool = t.kind == "component"
		lines.append([int(t.k), func(_i): return _icon_circle(icon, bg, Tok.GOLD if part else Color.TRANSPARENT, 2 if part else 0, t.kind != "suit"),  # parchment on parchment: a gold ring
			SET_NAMES[clampi(int(t.k), 3, 10)] if t.kind == "station" else "%d of a Kind" % int(t.k) if part else "Flush"])
	for set in tg.complete.map(func(n): return [n, Mat.direct_items(Catalog.mat_card(n)) + [n]]) + tg.cols.map(func(c): return [c.name, c.items]):
		lines.append([set[1].size(), func(i): return Tok.icon(Data.t("ITEM_EMOJI").get(set[1][i], ""), 27), set[0]])
	lines = Util.stable_sort(lines, func(a, b): return a[0] - b[0])
	var box := Panel.new()
	box.add_theme_stylebox_override("panel", Tok.box(Color("#fff3d6"), 16, 3, Tok.GOLD, 8, 4, Color(0, 0, 0, 0.45)))
	box.mouse_filter = MOUSE_FILTER_STOP  # nothing under it while it shows
	box.set_meta("cmp", "hand:together")
	var widest := 0.0
	for r in lines.size():
		var row := Control.new()
		row.mouse_filter = MOUSE_FILTER_IGNORE
		row.position = Vector2(PAD, 10 + r * ROW_H)
		box.add_child(row)
		var n: int = lines[r][0]
		var l := Tok.label(lines[r][2], TEXT, Tok.CARD_INK, 900)
		l.size = Vector2(Tok.font(900).get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT).x + 4, l.get_minimum_size().y)
		var step := minf(ICON + 3, (size.x - 24 - 2 * PAD - 8 - l.size.x - ICON) / maxf(1, n - 1))  # many: they overlap
		for i in n:
			var c: Control = lines[r][1].call(i)
			c.size = Vector2(27, 27)
			c.scale = Vector2.ONE * ICON / 27
			c.position = Vector2(i * step, (ROW_H - ICON) / 2)
			row.add_child(c)
		l.position = Vector2((n - 1) * step + ICON + 8, (ROW_H - l.size.y) / 2)
		row.add_child(l)
		row.size = Vector2(l.position.x + l.size.x, ROW_H)
		widest = maxf(widest, row.size.x)
		if Juice.on():
			row.pivot_offset = Vector2(0, ROW_H / 2)
			row.scale = Vector2.ZERO
			row.create_tween().tween_property(row, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.1 + r * minf(0.12, 0.5 / lines.size()))
	box.size = Vector2(widest + 2 * PAD, 20 + lines.size() * ROW_H)
	box.position = (size - box.size) / 2
	_body.add_child(box)
	Juice.pop_in(box)
	return box


static func _find_cmp(n: Node, tag: String) -> Control:
	for c in n.get_children():
		if c.get_meta("cmp", "") == tag and not c.is_queued_for_deletion():
			return c
	return null


## The Capstones tab: every capstone owned, two to a row,
## scrolling; a tap puts it on the mat or takes it off (2 at most: the user,
## 2026-12-03).
func _caps(page: Control) -> void:
	var owned := Mat.caps_owned(Game.state)
	var on := Mat.caps_on(Game.state)
	var most := int(Data.t("MAT_CAPSTONE_SLOTS"))
	var l := Tok.label("Capstones you craft show here. Pick up to %d for your mat." % most if owned.is_empty() else "Pick up to %d capstones (%d of %d)" % [most, on.size(), most], 13, Tok.CARD_INK, 800)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position = Vector2(14, 4)
	l.size = page.size - Vector2(28, 14) if owned.is_empty() else Vector2(page.size.x - 28, 20)
	l.set_meta("cmp", "caps:none" if owned.is_empty() else "caps:head")
	page.add_child(l)
	if owned.is_empty():
		return
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.position = Vector2(4, 26)
	scroll.size = page.size - Vector2(8, 31)
	page.add_child(scroll)
	var list := Control.new()
	list.mouse_filter = MOUSE_FILTER_PASS
	scroll.add_child(list)
	var gap := 8.0
	var cell := Vector2((scroll.size.x - 8 - gap) / 2, 84)
	for k in owned.size():
		var nm: String = owned[k]
		var card := ItemCard.make(nm, {"in_grid": false, "no_name": true})  # as on the mat: no names
		card.size = cell
		card.position = Vector2(4 + (k % 2) * (cell.x + gap), 5 + floorf(k / 2.0) * (cell.y + gap))
		card.set_meta("cmp", "caps:" + nm)
		card.mouse_filter = MOUSE_FILTER_PASS
		card.gui_input.connect(func(ev): if Tap.tap(ev):
			last_tap = nm
			_caps_at = scroll.scroll_vertical
			var msg := Game.toggle_capstone(nm)
			if msg != "":
				_show_toast(msg)
				_show_viewer())
		list.add_child(card)
		if on.has(nm):
			card.add_child(_selected_ring(-Vector2(2, 2), cell + Vector2(4, 4)))
			var t := Tok.tick(Color.WHITE, 24, Tok.OK, Tok.CARD)
			t.position = Vector2(cell.x - 22, cell.y - 22)
			card.add_child(t)
	list.custom_minimum_size = Vector2(scroll.size.x, 5 + ceilf(owned.size() / 2.0) * (cell.y + gap))
	scroll.set_deferred("scroll_vertical", _caps_at)


var _caps_at := 0  # how far the Capstones tab is scrolled, kept through a pick's redraw


## The Elements page: every element held, 8 to a row (elementsGridHTML()).
func _elements(page: Control) -> void:
	var hand = Game.check_hand()
	var held: Array = Game.state.elements.keys().filter(func(k): return Game.state.elements[k] > 0)
	var an: Dictionary = Data.t("ATOMIC_NUMBER")
	held = Util.stable_sort(held, func(a, b): return an.get(a, 999) - an.get(b, 999))
	var inner := page.size.x - 14
	var cw := (inner - 7 * 5) / 8
	var row0 := 7.0
	if hand != null and not (held.is_empty() and int(Util.get_or(Game.state, "emptyElements", 0)) == 0):
		var tip := Tok.label("Spend elements to draw a card of the same type", 12, Color.BLACK, 800)
		tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tip.position = Vector2(7, 6)
		tip.size = Vector2(page.size.x - 14, 18)
		tip.clip_text = true
		tip.set_meta("cmp", "el:tip")
		page.add_child(tip)
		row0 = 28.0
	for i in held.size():
		var sym: String = held[i]
		var at := Vector2(7 + (i % 8) * (cw + 5), row0 + (i / 8) * (cw + 3 + 12 + 6))
		var box := ConvertTray.box(sym, cw, str(int(Game.state.elements[sym])))  # as in the Convert tray (the user, 2026-12-03)
		box.get_child(box.get_child_count() - 1).add_theme_color_override("font_color", Color("#3b2412"))
		box.position = at
		box.mouse_filter = MOUSE_FILTER_IGNORE
		if hand != null:  # a check with cards: 1 of it draws a card of its suit
			box.mouse_filter = MOUSE_FILTER_STOP
			box.set_meta("cmp", "el:" + sym)
			box.gui_input.connect(func(ev): if Tap.tap(ev): _element_draw(hand, sym))
		page.add_child(box)
	var unknown := int(Util.get_or(Game.state, "emptyElements", 0))
	if hand != null and unknown > 0:  # a check with cards: an Unknown Element picks any deck card
		var at := Vector2(7 + (held.size() % 8) * (cw + 5), row0 + (held.size() / 8) * (cw + 3 + 12 + 6))
		var sq := LockInReward.unknown_square(cw)
		sq.position = at
		sq.mouse_filter = MOUSE_FILTER_STOP
		sq.set_meta("cmp", "el:?")
		sq.gui_input.connect(func(ev): if Tap.tap(ev):
			if hand.hand.size() >= Hand.most() or hand.deck.is_empty():
				_show_toast("Your hand is full." if not hand.deck.is_empty() else "The deck is empty.")
			elif App.current:
				CardPick.show_on(App.current))
		page.add_child(sq)
		var q := Tok.label(str(unknown), 11, Color("#3b2412"), 800)
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q.position = at + Vector2(0, cw + 3)
		q.size = Vector2(cw, 12)
		page.add_child(q)
	if hand != null:  # Convert at the page's lower right (the user, 2026-11-26)
		var conv := StationScreen.convert_button(46)
		if conv:
			conv.position = page.size - Vector2(46 + 8, 46 + 8)
			page.add_child(conv)
	if held.is_empty():
		var none := Tok.label("No loose elements — visit a station and roll.", 14, Color("#8a6a48"), 400)
		none.position = Vector2(12, 12)
		page.add_child(none)


## An element's draw: the deck's cards of its suit to pick from (the user,
## 2026-11-26); closing the picker spends nothing.
func _element_draw(hand: Dictionary, sym: String) -> void:
	if Hand.suit_card(hand, sym) == "" or hand.hand.size() >= Hand.most():
		_show_toast(Hand.suit_draw(hand, Game.state, sym))  # why not (spends nothing)
		return
	CardPick.show_on(App.current if App.current else self, sym)


## The mat's red message pill (.mat-toast), for 2 seconds.
var _toast: Control  # the one showing (a new one replaces it)
var _sc: Dictionary  # the mat's score at the last redraw (the preview's "before")


func _show_toast(msg: String) -> void:
	if is_instance_valid(_toast):
		_toast.queue_free()
	var t := Tok.label(msg, 12.5, Color.WHITE, 800)
	_toast = t
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sb := Tok.box(Tok.BAD, 16, 0, Color.BLACK, 6, 4, Color(0, 0, 0, 0.4))
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	t.add_theme_stylebox_override("normal", sb)
	t.size = t.get_minimum_size()
	t.position = Vector2((size.x - t.size.x) / 2, size.y - _hub_h - 16 - t.size.y)
	add_child(t)
	Juice.pop_in(t)
	get_tree().create_timer(2.0).timeout.connect(t.queue_free)


## The challenge's chip in the Quark icon's place, left of the meter (the
## user, 2026-12-03: the combo row is all combos).
func _order_spot(c: Control) -> void:
	var chip := _bigger(c, ORDER_SCALE)
	chip.position = _qm.position + Vector2(-5, -6)
	chip.set_meta("cmp", "chip_order")
	_chip_nodes["order"] = chip
	_qm.hide_icon()
	_body.add_child(chip)


## The combo row: station / suit / component groups, then the collections
## star (minimised: the capstones first). Returns its height.
func _chips(sc: Dictionary, at: Vector2, w: float) -> float:
	var chips := combo_chips(sc, rival.is_empty())
	_cap_chips = []
	if not _folded():  # the capstones go on the page's top edge (_place_caps)
		_cap_chips = chips.filter(func(c): return c.has_meta("cap"))
		chips = chips.filter(func(c): return not c.has_meta("cap"))
	if not chips.is_empty() and chips[0].get_meta("combo", "") == "order":
		_order_spot(chips.pop_front())
	if chips.is_empty():  # .mm-combo-none, centred in the row's 40px
		var hint := Tok.label("Three cards alike start a combo", 11.5, Tok.MUTE)
		hint.position = at + Vector2(0, (40 - hint.get_minimum_size().y) / 2)
		_body.add_child(hint)
	# Wrap into rows (gap 8px between rows, 10px between chips).
	return _place_chips(chips, at, w)


## matComboChipsHTML(): the mat's combo chips, in order: the challenge (live:
## only on the mat itself), the signature cards, station, suit and component
## combos, the collections star, and "!" for an undiscovered collection.
static func combo_chips(sc: Dictionary, live := true) -> Array:
	var chips := []
	var o = Orders.current(Game.state) if live else null
	if o != null:
		chips.append(_order_chip(o, sc))
		chips[-1].set_meta("combo", "order")
		chips[-1].set_meta("tip", "order")  # the challenge hint's 💡
		chips[-1].gui_input.connect(func(ev): if Tap.tap(ev) and App.current: OrderInfo.open(App.current))
	for g in sc.sigs:  # the picked capstones and a Cruise Ship on the mat: a tap shows its card (the user, 2026-11-26)
		var cap := _chip(_icon_circle(Data.t("ITEM_EMOJI")[g.name], Tok.PARCHMENT, Tok.GOLD, 2), "" if live else g.label, 0.45 if not g.on else 1.0)  # the mat's own: no number (the user, 2026-11-29)
		cap.set_meta("cap", g.name)
		Juice._ignore_mouse(cap)
		cap.mouse_filter = MOUSE_FILTER_STOP
		var nm: String = g.name
		cap.gui_input.connect(func(ev): if Tap.tap(ev) and App.current: App.current.show_card(nm))
		chips.append(cap)
	var twice := {}  # a combo made inside a play counts again: its count too (3 played together: 6)
	for t in sc.get("together", {}).get("combos", []):
		twice[t.kind + ":" + t.name] = twice.get(t.kind + ":" + t.name, 0) + int(t.k)
	for g in sc.combos.station:
		chips.append(_counted(_icon_circle(Catalog.station(g.name).emoji, Tok.station_color(g.name), Color.TRANSPARENT, 0, true), g.k + twice.get("station:" + g.name, 0)))
		chips[-1].set_meta("combo", "station:" + g.name)
	for g in sc.combos.suit:
		chips.append(_counted(_icon_circle("suit:" + g.name, Tok.suit_color(g.name)), g.k + twice.get("suit:" + g.name, 0)))
		chips[-1].set_meta("combo", "suit:" + g.name)
	for g in sc.combos.component:
		var em = Data.t("ITEM_EMOJI").get(g.name)
		chips.append(_counted(_icon_circle(em if em else "", Tok.PARCHMENT, Color.TRANSPARENT, 0, true), g.k + twice.get("component:" + g.name, 0)))
		chips[-1].set_meta("combo", "component:" + g.name)
	var found: Array = Util.get_or(Progress.prefs, "everUnlockedMatCollections", [])
	var known: Array = sc.cols.filter(func(c): return found.has(c.id))
	if not known.is_empty():
		var star := _icon_circle("", Color("#241c3a"), Color("#8a5ce0"), 1.5)
		var st_ic := Tok.star(Color("#ffd166"), 15)
		st_ic.position = Vector2(6, 5.5)
		star.add_child(st_ic)
		chips.append(_counted(star, known.size(), Color("#8a5ce0"), Color.WHITE))
		chips[-1].set_meta("combo", "collection")
	if sc.cols.any(func(c): return not found.has(c.id)):
		chips.append(_chip(_text_circle("!", 18, Color.WHITE, Tok.BAD, Color.WHITE, 2), ""))
		chips[-1].set_meta("combo", "new")
	return chips


const CAP_PX := 36.0  # a capstone's circle behind the page's top edge, its lower quarter hidden (the user, 2026-12-03)
const CAP_EDGE := 22.0  # room for them over the page
const ORDER_SCALE := 1.25
var _cap_chips: Array = []  # the capstone chips, for the page's top edge


## c inside a holder k times its size (the challenge chip), the holder
## taking over what the row reads (combo, tip).
static func _bigger(c: Control, k: float) -> Control:
	var hold := Control.new()
	hold.mouse_filter = MOUSE_FILTER_PASS
	hold.custom_minimum_size = c.custom_minimum_size * k
	for m in ["combo", "tip", "cap"]:
		if c.has_meta(m):
			hold.set_meta(m, c.get_meta(m))
	c.scale = Vector2(k, k)
	hold.add_child(c)
	return hold


## The capstones peeking out from behind the page's top edge, side by side
## (the user, 2026-12-03).
func _place_caps(page: Control) -> void:
	var k := CAP_PX / 27.0
	var x := page.position.x + 10 - 3 * k
	for chip: Control in _cap_chips:
		var c := _bigger(chip, k)
		c.size = c.custom_minimum_size
		c.position = Vector2(x, page.position.y - CAP_PX * 0.75 - 6 * k)
		c.set_meta("cmp", "capchip:" + str(c.get_meta("cap")))
		_body.add_child(c)
		_body.move_child(c, page.get_index())
		_chip_nodes["cap:" + c.get_meta("cap")] = c
		x += CAP_PX


## Lays chips out under at in one row, always (the user, 2026-12-03); returns
## its height.
func _place_chips(chips: Array, at: Vector2, w: float) -> float:
	var fit := row_fit(chips, w, chip_gap)
	var x := 0.0
	for i in chips.size():
		var c: Control = chips[i]
		if fit.k < 1.0:
			c = _bigger(c, fit.k)
		var sz := c.custom_minimum_size
		c.position = at + Vector2(x, (40 - sz.y) / 2)
		c.size = sz
		c.set_meta("cmp", "chip%d" % i)
		_body.add_child(c)
		if c.has_meta("cap"):
			_chip_nodes["cap:" + c.get_meta("cap")] = c
		if c.has_meta("combo"):
			_chip_nodes[c.get_meta("combo")] = c
			var combo: String = c.get_meta("combo")
			Juice._ignore_mouse(c)  # its circle and count take no taps: the chip does
			c.mouse_filter = MOUSE_FILTER_STOP
			c.gui_input.connect(func(ev): if Tap.tap(ev) and App.current: ComboInfo.open_for(App.current, combo))  # who makes the combo (the user, 2026-11-23)
		x += sz.x + fit.gap * fit.k
	return 40.0


## How chips fit on one row w wide: the gap closes up as they pile on, down
## to MIN_GAP (a circle just clear of the last one's number); past that they
## shrink. {gap, k}
const MIN_GAP := -5.0
static func row_fit(chips: Array, w: float, most: float) -> Dictionary:
	var sum := 0.0
	for c: Control in chips:
		sum += c.custom_minimum_size.x
	var n := chips.size() - 1
	var gap := most if n < 1 else clampf((w - sum) / n, MIN_GAP, most)
	return {"gap": gap, "k": minf(1.0, w / maxf(1.0, sum + gap * n))}


## .mm-combo: an icon circle, padding 6px 7px 2px 3px; its label (a count,
## "+8", "×2") a bubble on the circle's top-right corner, never a line under
## it (the user, 2026-11-27: the chip rows stay compact).
static func _chip(circle: Control, label: String, alpha := 1.0, color := Tok.GOLD, ink := Color.TRANSPARENT) -> Control:
	var c := Control.new()
	c.mouse_filter = MOUSE_FILTER_PASS
	circle.position = Vector2(3, 6)
	c.add_child(circle)
	c.custom_minimum_size = Vector2(37, 6.0 + 27.0 + 2.0)
	if label != "":
		var num := Tok.label(label, 10.5, ink if ink.a > 0 else (Color.WHITE if color == Tok.BAD else Tok.CARD_INK), 900)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var w := maxf(17, num.get_minimum_size().x + 6 + 3)
		num.add_theme_stylebox_override("normal", Tok.box(color, 9, 1.5))
		num.size = Vector2(w, 17)
		num.position = Vector2(maxf(27 + 8 - w, 13), -6)  # a count overhangs the corner; a wider label (+55, ×0.75) runs on right, clear of the icon
		circle.add_child(num)
		c.custom_minimum_size.x = maxf(37, 3 + num.position.x + w + 2)
	c.modulate.a = alpha
	return c


## A chip whose icon carries a count badge on its top-right corner (.mm-ccount).
static func _counted(circle: Control, n: int, bg := Tok.GOLD, ink := Tok.CARD_INK) -> Control:
	return _chip(circle, str(n), 1.0, bg, ink)


static func _order_chip(o: Dictionary, sc: Dictionary) -> Control:
	var grand: bool = o.id == "grand"
	var kind = null if grand else Orders.KINDS[o.id][0]
	var ok := Orders.met(o, Mat.on_mat(Game.state), sc.total, Game.state)
	var lc = Orders.frozen(Game.state)
	if lc != null and not grand:  # between checks: as the check scored it
		ok = float(lc.mult) > 1.0 if kind == "request" else float(lc.mult) >= 1.0
	var circle: Control
	match o.id:
		"stationWeek", "closedStation", "trendShift":
			circle = _icon_circle(Catalog.station(o.p).emoji, Color("#fff3c4"), Tok.GOLD, 2)
		"suitSet", "drought":
			circle = _icon_circle("suit:" + o.p, Color("#fff3c4"), Tok.GOLD, 2)
		"doubleDrought":  # both banned suits, side by side
			circle = _icon_circle("", Color("#fff3c4"), Tok.GOLD, 2)
			var two: PackedStringArray = o.p.split("|")
			for i in 2:
				var ic := Tok.icon("suitdisc:" + two[i], 11)
				ic.position = Vector2(2.5 + i * 11, 8)
				circle.add_child(ic)
		_:
			var glyph: String = {"grand": "🏛️", "collector": "★", "fullRecipe": "🧩", "commonThread": "🧵", "freshFaces": "🆕",
				"rainbow": Data.t("ITEM_EMOJI")["Rainbow"], "grandTour": "🗺️",
				"shortTable": "🪑", "thinStock": "📦", "spreadOut": "🏠"}.get(o.id, "?")
			if o.id == "collector":  # ★: drawn (not in Nunito)
				circle = _icon_circle("", Color("#fff3c4"), Tok.GOLD, 2)
				var st := Tok.star(Tok.GOLD, 15)
				st.position = Vector2(6, 5.5)
				circle.add_child(st)
			else:  # an emoji: its Noto image
				circle = _icon_circle(glyph, Color("#fff3c4"), Tok.GOLD, 2)
	if o.id in ["closedStation", "trendShift", "drought", "doubleDrought", "spreadOut"]:  # crossed out, as in its window (OrderInfo._rule)
		circle.add_child(Tok.icon("🚫", 27))
	var bad: bool = kind == "restriction" and not ok
	if bad:
		circle.get_meta("box").border_color = Tok.BAD
		circle.get_meta("box").bg_color = Color("#371913")
	var chip := _chip(circle, "", 1.0 if bad or (kind == "request" and ok) else 0.55, Tok.BAD if bad else Tok.GOLD)
	return chip


static func _num(x: float) -> String:
	return str(int(x)) if x == int(x) else str(x)


## A 27px circle holding an icon (.mm-cico). outline: the dark icon edge
## used on station and item icons.
static func _icon_circle(key: String, bg: Color, border := Color.TRANSPARENT, bw := 0.0, outline := false) -> Panel:
	var p := Panel.new()
	var sb := Tok.box(bg, 13.5, bw, border)
	p.add_theme_stylebox_override("panel", sb)
	p.set_meta("box", sb)
	p.size = Vector2(27, 27)
	p.mouse_filter = MOUSE_FILTER_IGNORE
	if key.begins_with("suit:"):  # the suit disc fills the circle (the user, 2026-11-28)
		sb.bg_color = Color.TRANSPARENT
		p.add_child(Tok.icon("suitdisc:" + key.substr(5), 27))
	elif key != "":
		var ic := Tok.icon(key, 18)
		ic.position = Vector2(4.5, 4.5)
		if outline:
			ic.material = Tok.outline(18)
		p.add_child(ic)
	return p


static func _text_circle(text: String, px: float, ink: Color, bg: Color, border: Color, bw: float) -> Panel:
	var p := _icon_circle("", bg, border, bw)
	var l := Tok.label(text, px, ink, 900)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	p.add_child(l)
	return p


## renderMatGridCells(): only open slots are drawn; a stack of tier 1 cards
## shows a dashed square where another fits.
func _slots(cards: Array, sc: Dictionary, page: Control, row_h: float, open: int) -> void:
	var st := _stage()
	var pack := Mat.pack(cards, st)
	var L: Dictionary = pack.L
	var cols: int = L.cols
	var inner := page.size.x - 2 * (page_pad + 2)
	var col_w := (inner - (open - 1) * cols_gap) / open  # open columns share the width
	var lit_suits: Array = sc.combos.suit.map(func(g): return g.name)
	var lit_st: Array = sc.combos.station.map(func(g): return g.name)
	var in_combo := combo_members(cards, sc)
	var stars := starred(Game.check_hand()) if Game.check_hand() != null else {}
	var card_opts := func(c: Dictionary, mini: bool) -> Dictionary:
		return {"mini": mini, "in_grid": false, "complete": sc.completeNames.has(c.name), "lit_suits": lit_suits, "lit_stations": lit_st,
			"combo": in_combo.has(c.name), "star": stars.get(c.name, ""), "no_name": true,
			"level": Mat.level(Game.state, c.name) if rival.is_empty() else 0}  # no names on the mat (the user, 2026-11-27)
	for i in pack.slot.size():
		var sl: Dictionary = pack.slot[i]
		if sl.kind == "locked":
			continue
		var r: int = i / cols
		var c: int = i % cols
		var pos := Vector2(page_pad + 2 + c * (col_w + cols_gap), page_pad + 2 + r * (row_h + cols_gap))
		var h := row_h if sl.kind == "full" else (row_h - 2) / 2
		slot_rects[i] = Rect2(page.position + pos, Vector2(col_w, row_h if sl.has("card") or sl.has("stack") and sl.kind != "top" else h))
		if sl.has("card"):
			if sl.card.name == selected:
				page.add_child(_selected_ring(pos, Vector2(col_w, row_h)))
			var card := ItemCard.make(sl.card.name, card_opts.call(sl.card, false))
			card.gui_input.connect(_on_card_input.bind(sl.card.name))
			card.position = pos
			card.size = Vector2(col_w, row_h)
			page.add_child(card)
			_mat_nodes[sl.card.name] = card
		elif sl.has("stack") or sl.kind == "top":
			var stack: Array = sl.get("stack", [])
			var per: int = 1 if sl.kind == "top" else L.perSlot
			var mh := h if sl.kind == "top" else (row_h - (per - 1) * 2) / per  # the half-height strip holds one
			for k in per:
				var at := pos + Vector2(0, k * (mh + 2))
				if k < stack.size():
					if stack[k].card.name == selected:
						page.add_child(_selected_ring(at, Vector2(col_w, mh)))
					var mini := ItemCard.make(stack[k].card.name, card_opts.call(stack[k].card, true))
					mini.gui_input.connect(_on_card_input.bind(stack[k].card.name))
					mini.position = at
					mini.size = Vector2(col_w, mh)
					page.add_child(mini)
					_mat_nodes[stack[k].card.name] = mini
				elif k == stack.size():
					page.add_child(_dashed(Rect2(at, Vector2(col_w, mh)), 10))
					_empties.append(Rect2(at, Vector2(col_w, mh)))
		else:
			page.add_child(_dashed(Rect2(pos, Vector2(col_w, h)), 12))
			_empties.append(Rect2(pos, Vector2(col_w, h)))


## The cards in a live station, suit or component combo (a solid gold
## border: the user, 2026-11-26).
static func combo_members(cards: Array, sc: Dictionary) -> Dictionary:
	var out := {}
	for c in cards:
		if sc.combos.station.any(func(g): return c.stations.has(g.name)) or sc.combos.suit.any(func(g): return c.pips.has(g.name)) 				or sc.combos.component.any(func(g): return c.name == g.name or Mat.direct_items(c).has(g.name)):
			out[c.name] = true
	return out


## The cards that get a ⭐ (name -> the collection's id; the user,
## 2026-11-26): each known collection
## whose cards are all on screen (the hand and the mat) with at least one
## still in the hand (not when all are on the mat).
static func starred(h: Dictionary) -> Dictionary:
	var out := {}
	var found: Array = Util.get_or(Progress.prefs, "everUnlockedMatCollections", [])
	var on_mat: Array = Game.state.get("mat", [])
	for col in Mat.collections():
		if found.has(col.id) and col.items.all(func(n): return h.hand.has(n) or on_mat.has(n)) and col.items.any(func(n): return h.hand.has(n)):
			for n in col.items:
				if not out.has(n):  # in two: its first collection's
					out[n] = col.id
	return out


func _stage() -> int:
	return stage_override if stage_override >= 0 else Mat.stage(Game.state)


## The mat as it was before this check grew it (under the shutter, before
## grow()); held so nothing redraws it until grow() runs.
func show_stage(st: int) -> void:
	stage_override = st
	_redraw()
	playing = true


## The mat growing (the user, 2026-11-22): from the old stage show_stage()
## drew to the real one. The page eases to its new size; each card slides and
## resizes from its old slot to its new one; everything new (empty slots,
## cards that didn't fit before, the tabs) fades in after. Returns the
## page's rect before and after, for the reveal's hole to follow.
func grow(secs := 0.9) -> Array:
	var was := {}
	for n in _mat_nodes:
		was[n] = Rect2(_mat_nodes[n].position, _mat_nodes[n].size)
	var from := Rect2(_page.position, _page.size)
	stage_override = -1
	playing = false
	_redraw()
	var to := Rect2(_page.position, _page.size)
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_page.size = from.size
	tw.tween_property(_page, "size", to.size, secs)
	var moved := []
	for n in _mat_nodes:
		if was.has(n):
			var c: Control = _mat_nodes[n]
			moved.append(c)
			var at := Rect2(c.position, c.size)
			c.position = was[n].position  # now, not when the tween starts: no frame at the end first
			c.size = was[n].size
			tw.tween_property(c, "position", at.position, secs)
			tw.tween_property(c, "size", at.size, secs)
	for c in _page.get_children():
		if not moved.has(c):
			c.modulate.a = 0.0
			tw.tween_property(c, "modulate:a", 1.0, 0.35).set_delay(secs)
	return [from, to]


## .mm-card.selected: a 4px green outline, 2px out.
static func _selected_ring(pos: Vector2, sz: Vector2) -> Panel:
	var r := Panel.new()
	r.add_theme_stylebox_override("panel", Tok.box(Color.TRANSPARENT, 17, 4, Tok.OK))
	r.position = pos - Vector2(6, 6)
	r.size = sz + Vector2(12, 12)
	r.mouse_filter = MOUSE_FILTER_IGNORE
	return r


## An empty slot: a 2px dashed outline (.mm-slot.empty, .mm-mini-empty).
static func _dashed(r: Rect2, radius: float) -> Control:
	var d := DashedBox.new()
	d.position = r.position
	d.size = r.size
	d.radius = radius
	d.mouse_filter = MOUSE_FILTER_IGNORE  # a tap on an empty slot is a blank tap (the page's)
	return d
