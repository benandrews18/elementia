## The Display Mat: the score card (Quark
## Meter, combo chips) over the mat itself, a parchment page holding the
## cards in slots as the mat has grown. Redraws from Game.state on
## state_changed.
## This file, top to bottom:
##   setup and redraw: make, _ready, _redraw (keeps last redraw's nodes: keep, put)
##   the mat page: _draw_mat lays it all out, and slides the page
##   the parts around it: the Quark Meter, Draft & Craft's choice, the item list
##   what other files ask: folded, browse, shown, score, locked ...
##   cards: rows, tapping, enlarging, where a card is (hand, mat, discard)
##   capstones: on the page, the run's capstone, activating it
##   the Elements and Badges tabs, toasts, combo chips, the page's top edge
##   the slots, and the mat growing a stage
##   drawing helpers (static): rings, dashed slots, rock cards
class_name DisplayMatScreen
extends Control

## The layout is ui/screens/display_mat.tscn (the drawer, the mat page's two
## looks, the fold button); these numbers lay out what's built from the run.
const SCENE := "res://ui/screens/display_mat.tscn"
const HUB_H := HubBar.H  # the drawer ends at the hub bar's top

## Page sides, the top, the gap between mat columns, the mat page's padding,
## the gap between combo chips, a card's height to its width.
@export var side := 6.0  # the drawer's side padding
@export var top := 12.0  # the drawer's 2px top edge + 10px padding
@export var cols_gap := 5.0
@export var page_pad := 5.0  # .mat-zone-page padding + border (2px) are inside the 14px
@export var chip_gap := 6.0  # .mat-combos gap (rows and columns)
@export var card_ratio := 1.4
@export var mat_page: StyleBox
@export var elements_page: StyleBox

@onready var _drawer: Panel = $Drawer
@onready var _scroll: ScrollContainer = $Scroll
@onready var body: Control = $Body  # the mat half, drawn again on every change (over the list)
@onready var _page_node: Panel = $Body/Page
@onready var _own := body.get_children()  # the scene's own nodes there: off the tree while they don't show
@onready var buttons: MatButtons = $Buttons  # the rows of buttons under the mat and in its corners
@onready var hand: MatHand = $Hand  # a check's hand: picking, playing, discarding
@onready var inventory: MatInventory = $Inventory  # the list of your items, and its filter
@onready var draft: MatChoice = $Choice  # Draft & Craft: 1 of 3 packs, cards or stations
@onready var merge: MatMerge = $Merge  # Merge Mode: what the display's cards can be merged into
@onready var count: MatCount = $Count  # the Lock-In count, and a rival station's display
var inv_cards := {}  # item name -> its card in the list, to dim it in place
var inv_ring: Panel  # the selected card's green ring in the list
var inv_key := ""  # what the list was built for: item count and width
var draw_tray: ConvertTray  # the hub's Draw open over the hand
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
var hub_h := HUB_H
var mat_nodes := {}  # card name -> its card on the mat (the count bounces them)
var _empties: Array = []  # the mat's open slots (Rect2 on the page): where the picks' landings may show
var chip_nodes := {}  # "kind:name" -> its combo chip
var slot_rects := {}  # slot index -> its rect on screen (the expansion reveal)
var stage_override := -1  # the growth reveal draws the mat as it was first (grow())
var page: Panel
var page_y := -1.0  # where the page was last drawn (-1: not shown): a move up or down slides
var _place := ""  # which of the Station Shop's screens was last drawn (MatMoves),
var _place_from := ""  # the one before it,
var _placed_at := -10000  # and when it changed
var shop_opens := false  # the Station Shop comes on now, from elsewhere: its parts pop in
var _slid_at := 0  # when it last started sliding: what rides on it fades in after
var picks: Array = []  # the hand cards picked (up to 5), for Play (the hub's middle button) or Discard
var glows: Array = []  # _show_glow's
var last_tap := ""  # at a check: the last card tapped (hand or mat), its compact row under the mat
var viewer: Control  # that row's slot
var hand_view: HandView
var _old := {}  # the last redraw's nodes; what this one doesn't keep() goes when it's done
var _cards := {}  # the mat's cards by how they look (_mat_card), kept from one redraw to the next
var _chip_key := ""  # what the combo chips were built for (_chips)
var chip_row: Array = []  # and what was built
var _growing: Tween  # grow()'s
var play_show: PlayShow  # the last play still landing
var rival := {}  # Draft & Craft: the station's display on the mat, before its challenge (DraftStations.rival)
var tally: QuarkMeter  # its points, on that
var browsing := false  # a check: the deck count tapped, the whole Inventory shown (the user, 2026-11-23)


# ---- setup and redraw

static func make() -> DisplayMatScreen:
	return Tok.make(SCENE)


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_drawer.gui_input.connect(blank_tap)  # a blank space: let go of what's picked (the user, 2026-11-23)
	Game.state_changed.connect(_redraw)
	_page_node.gui_input.connect(blank_tap)
	resized.connect(_redraw)  # e.g. Safari's bar collapsing makes the screen wider
	_redraw()
	if DraftCaps.box(Game.state).has("press") and Game.check_hand() != null:  # a capstone's button paid before the app closed: its pick again
		(func(): if App.current: CardPick.show_on(App.current, "", "press")).call_deferred()


## The mat half is drawn again on every change, keeping the nodes that still
## look the same (the meter, the mat's cards, the combo chips, the hand: they
## were most of its time); the item list only when the items or the width
## change, otherwise its cards just re-dim.
func _redraw() -> void:
	if playing:
		return
	if is_instance_valid(play_show):
		play_show.finish()
	if _growing:
		_growing.kill()
	for g in glows:  # they ride on chips that may stay
		if is_instance_valid(g):
			g.queue_free()
	glows.clear()
	_old.clear()
	for c in body.get_children() + (page.get_children() if is_instance_valid(page) else []):
		_old[c] = true
	var place := MatMoves.place(self)
	var turned := place != _place
	shop_opens = turned and _place == "" and place == "shop"
	if turned:
		_place_from = _place
		_place = place
		_placed_at = Time.get_ticks_msec() if _place_from != "" and place != "" and Juice.on() else -10000
	var paper := {"rect": page.get_rect(), "look": page.get_theme_stylebox("panel"), "shown": page.visible} if is_instance_valid(page) else {}
	_draw_mat()
	var leaving: Array = []
	var push := turned and _placed_at > 0 and "shop" in [place, _place_from] and not paper.is_empty()
	for c: Node in _old:
		_cards.erase(c.get_meta("look", ""))
		if push and c is Control and not _own.has(c) and not c.is_queued_for_deletion():
			var tag: String = c.get_meta("cmp", "")
			c.set_meta("was", "page" if c.get_parent() == page else tag)
			if tag.ends_with(":bench") or c.get_parent() == page or c != _qm and not tag in MatMoves.STAYS:
				leaving.append(c)
		c.get_parent().remove_child(c)
		if not _own.has(c) and not c in leaving:
			c.queue_free()
	_old.clear()
	if push:
		MatMoves.leave(self, leaving, place, paper)
	var gone := (Time.get_ticks_msec() - _placed_at) / 1000.0
	if gone < MatMoves.TIME:
		MatMoves.enter(self, _place_from, _place, gone)


## Is n from the last redraw? Then it stays, over what's drawn so far, as new.
func keep(n: Variant) -> bool:
	if not is_instance_valid(n) or not _old.erase(n):
		return false
	n.get_parent().move_child(n, -1)
	n.modulate = Color(Color.WHITE, n.get_meta("alpha", 1.0))
	n.scale = Vector2.ONE
	return true


## One of the scene's own nodes shows, at at.
func put(n: Control, at: Vector2) -> void:
	if not keep(n):
		body.add_child(n)
	n.position = at


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for n in _own:
			if is_instance_valid(n) and n.get_parent() == null:
				n.free()


# ---- the mat page

func _draw_mat() -> void:
	page = null
	mat_nodes.clear()
	_empties.clear()
	chip_nodes.clear()
	slot_rects.clear()
	var s := Game.state
	var cards := shown()
	var sc := score(cards)
	_sc = sc
	var lab: bool = Game.ctx.get("comboLab", false)  # Combo Lab: the whole screen, under its exit bar
	hub_h = 0.0 if lab and Game.check_hand() == null else HUB_H  # a lab check with cards keeps the hub
	_drawer.size = Vector2(size.x, size.y - hub_h)
	var w := size.x - 2 * side
	var y := maxf(top, App.LAB_TOP) if lab and not Game.ctx.get("labFromRun") else top  # Combo Lab: below its top bar
	_draw_meter(sc, y, lab)
	y += _qm.size.y + 4
	# Combo chips (min height 40, one row closing up).
	var choosing := draft._draft_cards()
	var gathering: bool = Draft.on(s) and Game.ctx.get("gathering", false)  # the activities at the foot, as the choices after them (the user, 2026-12-20)
	if choosing or gathering:
		view = "mat"
		_cap_chips = []  # the title's there instead (_spotlight)
	var chips_h := 0.0 if choosing or gathering else _chips(sc, Vector2(side, y), w)
	_qm.show_icon(not chip_nodes.has("order"))
	var edge := CAP_EDGE if not (_cap_chips.is_empty() and (choosing or _edge_badges(choosing).is_empty()) and _edge_ability(choosing) == "") else 0.0  # a badge choice's: inside the page  # the capstones and badges ride the page's top edge
	y += chips_h + 6 + edge
	var L := Mat.layout(cards, stage(), _mods())
	var open: int = range(L.cols).filter(func(j): return L.kinds[j] != "locked" or L.rocks.has(j)).size()  # a Cave-In rock takes a column's room (the user, 2026-12-20: they were off the page)
	var room := _page_room(open, choosing, y)
	if folded() and not choosing:  # minimised: the mat's icons in a row, how full it is
		y = _mini_row(cards, L, Vector2(side, y), w) + 8
	else:
		page = _page_node
		var elements := view == "elements"
		if choosing:  # the choices at the foot, in thumb reach; the deck or badges between the header and them (the user, 2026-12-19)
			draft.head_end = MatChoice._head_rect(_qm.get_rect()).end.y + 6
			if draft.trading():  # the tabs, the list down to the bench, no page
				y = draft.head_end + 8
				room = {"width": size.x, "height": 0.0, "row": 0.0}
				draft.list_top = y + MatTrade.TAB_H + 8
				draft.list_end = size.y - hub_h - StationScreen.DRAWER - (16 if draft.crafting() else 6)  # its title sits on its edge
			elif draft.shopping():  # the shop: the whole screen under the station's header, but what there is to spend
				y = draft.head_end + 8
				room = {"width": size.x, "height": size.y - hub_h - draft.foot() - y - 14, "row": 0.0}
			else:
				y = maxf(y + 50, size.y - hub_h - draft.foot() - room.height - 14)
				draft.list_top = draft.head_end + 8
				draft.list_end = y - 50  # over the title
		elif gathering:
			y = maxf(y + 50, size.y - hub_h - MatChoice.FOOT - room.height - 14)
		page.add_theme_stylebox_override("panel", elements_page if elements else mat_page)
		put(page, Vector2((size.x - room.width) / 2, y))
		_slide_page(page, y)
		page.size = Vector2(room.width, room.height + 14)
		page.clip_contents = elements
		page.visible = not draft.trading()
		if elements:
			_elements(page)
		elif view == "caps":
			_caps(page)
		elif view == "badges":
			_badges(page)
		elif choosing:
			draft._choice(page)
		else:
			_slots(cards, sc, page, room.row, open)
		_place_ability(page, _edge_ability(choosing), sc)
		_place_caps(page)
		place_badges(page, _edge_badges(choosing), choosing, sc.get("badges", {}))
		y += page.size.y + 6  # the line right under it: the rest is the mat's (the user, 2026-11-28)
		if choosing:
			_draw_choosing(y)
			_after_slide()
			return
		if gathering:  # the activities over the page: nothing under it but what there is to spend
			buttons.show_suits(y)
			return
	page_y = -1.0 if page == null else page_y
	if not rival.is_empty():
		count._rival_head()
	var h = Game.check_hand()
	_scroll.visible = h == null or browsing
	if h != null and not browsing:  # a check with cards: the hand in place of the item list
		hand._hand_area(h, page)
		merge.show_options()
		return
	picks = []
	if h == null:
		last_tap = ""
	if not Catalog.owns(s, selected):
		selected = ""
	# As at a challenge (the user, 2026-12-03): the buttons under the mat, then the last card tapped.
	var row_y := y
	buttons._check_row(row_y)
	if h == null:
		buttons._tool_row(row_y)
	y = row_y + ROW + 4
	if not _plain_list():
		y = hand._add_viewer(row_y + ROW + 6 + buttons.cap_room())
		y = maxf(y, viewer.position.y + (viewer.get_child(-1).size.y if viewer.get_child_count() > 0 else viewer.size.y)) + 4  # Planet's row is taller
	_draw_list(y)
	ring_selected()
	buttons._show_collections()
	inventory._filter_button()


## The page moved up or down since it was last drawn (a challenge's mat on top, the choices at the
## foot): it slides there (the user, 2026-12-19: never a jump).
func _slide_page(page: Control, y: float) -> void:
	var was := page_y
	page_y = y
	if was < 0 or absf(was - y) < 30 or not Juice.on() or _placed_at > 0 and _place != "":  # the shop's screens push each other sideways
		return
	page.position.y = was
	Juice._tween(page, "position:y").tween_property(page, "position:y", y, SLIDE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_slid_at = Time.get_ticks_msec()

const SLIDE := 0.3


## The page isn't where the choice's title and Pass were placed for (the user, 2026-12-20: both sat
## up on the badges row, the page at the foot): drawn again, all of it together.
func _page_moved() -> void:
	if is_instance_valid(page) and page.is_inside_tree() and Draft.on(Game.state) and not playing and absf(page.position.y - page_y) > 2:
		_redraw()


## While it slides, the buttons and title placed where it ends (Pass, Reroll, the suits) fade in after it.
func _after_slide() -> void:
	var left := SLIDE - (Time.get_ticks_msec() - _slid_at) / 1000.0
	if left <= 0:
		return
	for n in body.get_children():
		var tag: String = str(n.get_meta("cmp", ""))
		if n != page and (tag.begins_with("choice:") or tag.begins_with("reroll:") or tag.begins_with("shop:") or tag == "mat:suits"):
			n.modulate.a = 0.0
			n.create_tween().tween_property(n, "modulate:a", 1.0, 0.15).set_delay(left)


# ---- the Quark Meter, the choice, the item list

## The Quark Meter along the top, with the gear.
func _draw_meter(sc: Dictionary, y: float, lab: bool) -> void:
	var s := Game.state
	if not keep(_qm):
		_qm = QuarkMeter.new()
		body.add_child(_qm)
	var qm := _qm
	qm.position = Vector2(side, y)
	qm.size = Vector2(size.x - side - StationScreen.GEAR_ROOM - 4, qm.custom_minimum_size.y)
	if Game.ctx.get("qr") == null:  # Quick Rules: the App's own gear is there (over everything)
		var gear := StationScreen.gear_button(size.x)
		gear.position.y += y - top  # the lab's exit bar is over it
		body.add_child(gear)
	var lc = null if lab else Orders.frozen(s)  # between checks: the check's own score (Game.meter(), without scoring the mat again)
	var m := [float(lc.total), Orders.tiers(int(lc.v))] if lc != null else [sc.total, Orders.tiers(Orders.check_round(s))]
	var goal := float(Missions.of(s).get("score", 0))
	if goal > 0:  # a score mission: the meter full is its goal
		m = [sc.total, {"one": goal * 0.25, "two": goal * 0.5, "three": goal * 0.75, "four": goal}]
	qm.show_score(m[0] if rival.is_empty() else 0.0, m[1])


## Draft & Craft's choice under the mat page: the deck's list, and over the dark what there is to spend.
func _draw_choosing(y: float) -> void:
	var s := Game.state
	_scroll.visible = not draft.yours() and not draft.shopping()
	if draft.shopping():
		pass
	elif draft.yours():  # the badges held instead of the deck (one to replace when full)
		draft._swap_row(draft.list_top)
	elif draft.trading():
		MatTrade.tabs(draft, draft.head_end + 8)
		draft._deck_list(draft.list_top)
	else:
		body.add_child(MatChoice.deck_head(Vector2(0, draft.list_top), size.x))
		draft._deck_list(draft.list_top + MatChoice.DECK_HEAD)
	get_tree().create_timer(SLIDE + 0.1).timeout.connect(_page_moved)
	var spot := draft._spotlight(page)  # this redraw's: find_cmp would find the last one's first, and its title would outlive it
	var head := MatChoice.station_head(_qm.get_rect(), size.x, draft.head_end)
	if head:
		body.add_child(head)
		for n in body.get_children():  # the title and the gear over it
			if n.get_meta("cmp", "") == "settings":
				body.move_child(n, -1)
		var t := find_cmp(spot, "choice:title")
		if t:
			t.reparent(body)
			body.move_child(t, -1)
	# the big card, the badges and Pass over the header: by order, never z_index, which would draw
	# them over windows and the title screen too
	var big := find_cmp(page, "choice:big")  # the picked card, big, over the header (the user, 2026-12-17)
	if big:
		big.reparent(body)
	for chip in badge_chips.values():
		if is_instance_valid(chip) and chip.get_parent() == body:
			body.move_child(chip, -1)
	for n in body.get_children().filter(func(c): return c.get_meta("cmp", "") in ["choice:pass", "choice:reroll", "reroll:cost0"]):  # last redraw's too (freed after it); Reroll and its price on the other corner
		body.move_child(n, -1)
	if draft.at_station():
		draft.shop_foot()
	else:
		buttons.show_suits(y)  # what there is to spend, over the dark
	if choice != "" and draft.chosen():
		buttons.light_suits(DraftPay.payment(s, draft.price()))
	buttons._show_collections()  # what to choose for


## The item list: search bar, then the owned cards by tier; built anew only when what it shows changed.
func _draw_list(y: float) -> void:
	var s := Game.state
	_scroll.position = Vector2(0, y)
	_scroll.size = Vector2(size.x, size.y - hub_h - y)
	var key := "%d%s|%d|%s|%s|%s" % [s.items.size(), s.get("ups", ""), int(size.x), list_on(), filt_st.keys(), filt_su.keys()]
	if key != inv_key:
		inv_key = key
		for c in _scroll.get_children():
			c.queue_free()
		inv_cards.clear()
		_scroll.add_child(inventory._inventory(size.x))
	else:
		for n in inv_cards:
			inv_cards[n].modulate = Color(0.6, 0.6, 0.6) if spent(n) else Color.WHITE
			mark_where(inv_cards[n], n)


## The mat page's size: as many columns as are open, and one row, a row and a
## half-height strip, or two, as the mat has grown. {width, height: its cards', row: a row's height}
func _page_room(open: int, choosing: bool, y: float) -> Dictionary:
	var st := stage()
	var full: bool = choosing or Draft.on(Game.state) and Game.ctx.get("gathering", false)
	if full:  # choices and activities: a full display's page, the same all run (the user, 2026-12-17)
		st = 3
		open = int(Data.t("MAT_SLOTS_COLS"))
	var row_h := ((size.x - 14 - (open - 1) * cols_gap) / open) * card_ratio
	var rows_k: float = 1.0 if st < 2 else (1.5 if st == 2 else 2.0)
	var rows_b: float = 0.0 if st < 2 else (4.0 if st == 2 else cols_gap)
	var mat_h: float = row_h * rows_k + rows_b
	var pw := size.x  # edge to edge (the user, 2026-12-03): it sets the cards' height
	if full:
		mat_h = minf(mat_h, size.y * 0.4)
	if Game.check_hand() != null and not full:
		# The mat spans the screen, the hand takes what's left (the user,
		# 2026-12-03); the combo icons keep to their one row.
		# A tablet: the hand is one row at the foot, the mat takes all above it, still edge
		# to edge, its cards a little squarer if need be (the user, 2026-12-04). The deck's
		# list gets the lower half.
		if Tok.wide():
			mat_h = minf(mat_h, size.y * 0.5 - UNDER - 14 - y if browsing else size.y - hub_h - 18 - WIDE_HAND - ROW - 6 - buttons.cap_room() - StationScreen.WIDE_ROW_H - 12 - 14 - y)
		row_h = (mat_h - rows_b) / rows_k
		pw = minf(size.x, row_h / (WIDE_RATIO if Tok.wide() else card_ratio) * open + 14 + (open - 1) * cols_gap)
	return {"width": pw, "height": mat_h, "row": row_h}


# ---- asked by other files

## The selection's green ring, moved onto its card (no list rebuild).
func ring_selected() -> void:
	if is_instance_valid(inv_ring):
		inv_ring.visible = inv_cards.has(selected)
		if inv_ring.visible:
			var c: Control = inv_cards[selected]
			inv_ring.position = c.position - Vector2(6, 6)
			inv_ring.size = c.size + Vector2(12, 12)


## The mat minimised: never while it's played on, shown in a tutorial or changed at will.
func folded() -> bool:
	if not locked():
		return lab_folded and Game.check_hand() == null
	return collapsed and Game.check_hand() == null and not Game._in_check() and not Game.ctx.get("gathering") and Game.ctx.get("qr") == null \
		and not (App.current and App.current.tutorial.running())


func fold(on: bool) -> void:
	if locked():
		collapsed = on
	else:
		lab_folded = on


func list_on() -> bool:
	return list_mode and Game.ctx.get("qr") == null


## The list alone: its rows say all the last-tapped row would, a tap opens the full card.
func _plain_list() -> bool:
	return folded() and list_on() and locked()


## The deck at a challenge, or back to the hand (the hub's middle button).
func browse(on: bool) -> void:
	browsing = on
	picks = []
	last_tap = ""
	_redraw()
	if App.current:
		App.current.sync_hub()


## What's on the mat: the player's cards, or the station's.
func shown() -> Array:
	return Mat.on_mat(Game.state) if rival.is_empty() else rival.cards.map(func(n): return Catalog.mat_card(n))


func score(cards: Array) -> Dictionary:
	if rival.has("ghost"):  # a Ghost Race's: the ghost's own (MECHANICS.md "F12")
		return DraftRace.ghost_score(Game.state, cards, rival)
	return Mat.score(cards, Game.state, Game.ctx) if rival.is_empty() else DraftStations.rival_score(Game.state, cards, rival.get("order"), str(rival.get("station", "")))


const CHOICE_GAP := 10.0
var choice := ""  # the card picked of the 3
var swap_out := ""  # with 4 badges held: the one a new badge replaces (the user, 2026-12-14)
## The run's mat between checks (card playing, the user 2026-11-23): locked
## in, changed only by playing cards at a check; tried freely in the lab,
## and arranged freely in a score mission.
func locked() -> bool:
	return browsing or (not Game.ctx.get("comboLab", false) and Game.check_hand() == null and not Missions.of(Game.state).has("score"))


# ---- cards: rows, taps, enlarging, where they are

## The minimised mat: the mat's cards as icons, 8 a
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
	var room := Tok.label("%d/%d" % [used, cap], 14, Tok.CARD_INK, 900)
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
		fold(false)
		_redraw())
	body.add_child(row)
	return at.y + h


## A tap (not a scroll): at a check, the card big; in the Combo Lab (the
## user, 2026-11-26) it goes on the mat, or off it, and onto the Crafting
## Bench; browsing a run, the list view's side card shows it (again: hidden).
func on_card_input(ev: InputEvent, name: String) -> void:
	if not Tap.tap(ev):
		return
	if Game.check_hand() != null:  # a check: a card laid is a card played; a tap shows it big
		last_tap = name
		hand._show_viewer()
		enlarge(name)
		return
	if draft.selling():
		draft.pick_sale(name)
		return
	if draft.crafting():
		draft.pick_craft(name)
		return
	if draft._draft_cards() or _plain_list():
		App.current.show_card(name)
		return
	if not locked():
		selected = name
		var msg := Game.toggle_mat_card(name)  # redraws when it changes the mat
		if msg != "":
			show_toast(msg)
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
	var at := mat_nodes.get(name) as Control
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
	var full: CardPop = hand_view.full_card(name) if is_instance_valid(hand_view) else CardPop.side_card(name, 150.0, true)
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


## Faded in the Inventory: on the mat, or (browsing mid-check) discarded:
## what's left shows what can still be drawn (the user, 2026-11-24).
func spent(n: String) -> bool:
	if _plain_list() or draft._draft_cards():  # just what's owned
		return false
	var h = Game.check_hand()
	if Data.t("ITEM_TIER").get(n, "") == "CAPSTONE":
		return Mat.caps_on(Game.state).has(n)
	return Game.state.mat.has(n) or _where(n) != ""


## Browsing the deck mid-check: where a card is, if not in the deck (the user, 2026-12-17):
## "mat", "hand", "discard"; "" in the deck (or not browsing).
func _where(n: String) -> String:
	var h = Game.check_hand()
	if not browsing or h == null or Data.t("ITEM_TIER").get(n, "") == "CAPSTONE":
		return ""
	return "mat" if Game.state.mat.has(n) or DraftMerge.used(Game.state).has(n) else "hand" if h.hand.has(n) else "discard" if h.discards.has(n) else ""


const WHERE := {"hand": ["ui:play", "#1f7a45"], "discard": ["res://assets/ui/cards_scatter.png", "#c0392b"], "mat": ["res://assets/ui/card.png", "#122e3c"]}


## Its place's icon in a deck row's top-right corner: the hand's button, the red
## Discard pile, the mat tab's card. None in the deck.
func mark_where(row: Control, n: String) -> void:
	var list := row.get_parent()
	if list == null:
		return
	var old := list.get_node_or_null("Where " + n.validate_node_name())
	if old:
		old.free()
	var k := _where(n)
	if k == "":
		return
	var px := 24.0 if row is ItemCard else 29.0  # a list row's: bigger, over its corner (the user, 2026-12-18)
	var d := Panel.new()
	d.name = "Where " + n.validate_node_name()  # beside the card, not in it: never faded with it
	d.add_theme_stylebox_override("panel", Tok.box(Color(WHERE[k][1]), px / 2, 1.5, Tok.GOLD, 0, 2, Color(0, 0, 0, 0.4)))
	d.size = Vector2(px, px)
	d.position = row.position + (Vector2(row.size.x - px * 0.6, -px * 0.4) if row is ItemCard else Vector2(-px * 0.25, -px * 0.25))  # over the corner, its own icons clear (a row's: the picture's, its suits are top right)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE  # no z_index: under the screen's buttons and the hub
	var path: String = WHERE[k][0]
	var ic: TextureRect = Tok.icon("ui:play", px * 0.7)
	if path.begins_with("res://"):
		ic.texture = load(path)
	ic.position = Vector2(px * 0.15, px * 0.15)
	d.add_child(ic)
	list.add_child(d)
	d.set_meta("cmp", "where:" + k)


const ROW := 34.0  # a check's buttons under the mat: the "?"'s size
const UNDER := 6 + ROW + 6 + StationScreen.WIDE_ROW_H + 24  # from the mat's foot to the deck's list
const CORNER := 50.0  # the buttons in the bottom corners
const WIDE_HAND := 168.0  # a tablet's hand
const WIDE_RATIO := 1.15  # the squarest its mat's cards get


## A tap on a blank space: nothing picked any more.
func blank_tap(ev: InputEvent) -> void:
	if Tap.tap(ev) and (not picks.is_empty() or selected != ""):
		picks = []
		selected = ""
		_redraw()


static func find_cmp(n: Node, tag: String) -> Control:
	for c in n.get_children():
		if c.get_meta("cmp", "") == tag and not c.is_queued_for_deletion():
			return c
	return null


## The same anywhere under n.
static func find_in(n: Node, tag: String) -> Control:
	for c in n.find_children("*", "Control", true, false):
		if c.get_meta("cmp", "") == tag and not c.is_queued_for_deletion():
			return c
	return null


# ---- capstones

## The Capstones tab: every capstone owned, two to a row,
## scrolling. With abilities: one is in use, a tap picks it (Draft & Craft has the one). In a mission a tap
## puts it on the mat or takes it off (2 at most: the user, 2026-12-03).
func _caps(page: Control) -> void:
	var owned := Mat.caps_owned(Game.state)
	var one := DraftCaps.classic(Game.state)
	if DraftCaps.cap(Game.state) != "" and owned.size() == 1:
		_run_cap(page)
		return
	var on := [DraftCaps.cap(Game.state)] if one else Mat.caps_on(Game.state)
	var most := int(Data.t("MAT_CAPSTONE_SLOTS"))
	var head := "Pick 1 capstone to use" if one else "Pick up to %d capstones (%d of %d)" % [most, on.size(), most]
	var l := Tok.label("Capstones you craft show here." if owned.is_empty() else head, 13, Tok.CARD_INK, 800)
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
				show_toast(msg)
				hand._show_viewer())
		list.add_child(card)
		if on.has(nm):
			card.add_child(selected_ring(-Vector2(2, 2), cell + Vector2(4, 4)))
			var t := Tok.tick(Color.WHITE, 24, Tok.OK, Tok.CARD)
			t.position = Vector2((cell.x - 24) / 2, cell.y - 16)  # bottom middle: the corners have its icons
			card.add_child(t)
	list.custom_minimum_size = Vector2(scroll.size.x, 5 + ceilf(owned.size() / 2.0) * (cell.y + gap))
	scroll.set_deferred("scroll_vertical", _caps_at)


var _caps_at := 0  # how far the Capstones tab is scrolled, kept through a pick's redraw


## The Capstones tab with one capstone, as in Draft & Craft: its full card as big as fits (the user,
## 2026-12-14); the card alone, activated from the mat's button (the user, 2026-12-15).
func _run_cap(page: Control) -> void:
	# its picture with the corner icons, and its two abilities' names; a tap: its full card (the user, 2026-12-19)
	var nm := DraftCaps.cap(Game.state)
	var h := page.size.y - 24
	var card := ItemCard.make(nm, {"in_grid": false, "no_name": true})
	card.size = Vector2(h * 0.8, h)
	card.position = Vector2(14, 10)
	card.set_meta("cmp", "caps:" + nm)
	page.add_child(card)
	var x := card.position.x + card.size.x + 14
	const D := 44.0
	var kinds := DraftCaps.kinds(Game.state, nm)
	var gap := (h - kinds.size() * D) / (kinds.size() + 1)
	for k in kinds.size():
		var y := card.position.y + gap + k * (D + gap)
		var d := Ability.disc(nm, kinds[k], D)
		d.position = Vector2(x, y)
		page.add_child(d)
		var l := Tok.label(DraftCaps.ability_now(Game.state, nm, kinds[k])[0], 17, Tok.CARD_INK, 900)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.position = Vector2(x + D + 10, y - 6)
		l.size = Vector2(page.size.x - x - D - 24, D + 12)
		l.set_meta("cmp", "caps:ability:" + str(kinds[k]))
		page.add_child(l)
	Juice._ignore_mouse(card)
	var tap := Control.new()  # the whole page (it's reused: never connect to it)
	tap.size = page.size
	tap.set_meta("cmp", "caps:tap")
	tap.gui_input.connect(func(ev): if Tap.tap(ev) and App.current: App.current.show_card(nm))
	page.add_child(tap)


## Activates a capstone for this challenge (DraftPay.activate): its button's window
## shrinks and flies onto its icon on the page's top edge (the user, 2026-12-24).
func activate(nm: String, win: CapConfirm = null, mix := {}) -> bool:  # mix: as DraftPay.activate()'s
	if not Game.draft_do(DraftPay.activate, [nm, mix]):
		return false
	_redraw()
	if win:
		win.land_on(chip_nodes.get("cap:" + nm))
	if DraftCaps.box(Game.state).has("press"):  # its button's cards to choose
		CardPick.show_on(App.current, "", "press")
	return true


# ---- the Elements tab, toasts

## The Elements page: every element held, 8 to a row.
func _elements(page: Control) -> void:
	var hand = Game.check_hand()
	var held := ConvertTray.held_now()
	var inner := page.size.x - 14
	var cw := (inner - 7 * 5) / 8
	var row0 := 7.0
	for i in held.size():
		var sym: String = held[i]
		var at := Vector2(7 + (i % 8) * (cw + 5), row0 + (i / 8) * (cw + 3 + 12 + 6))
		var box := ConvertTray.box(sym, cw, str(int(Game.state.elements[sym])))  # as in the Convert tray (the user, 2026-12-03)
		box.get_child(box.get_child_count() - 1).add_theme_color_override("font_color", Tok.PARCH_INK)
		box.position = at
		box.mouse_filter = MOUSE_FILTER_IGNORE  # drawing with them: the hub's Draw tray (ConvertTray.toggle_draw)
		page.add_child(box)
	if hand != null:  # Convert at the page's lower right (the user, 2026-11-26)
		var conv := StationScreen.convert_button(46)
		if conv:
			conv.position = page.size - Vector2(46 + 8, 46 + 8)
			page.add_child(conv)
	if held.is_empty():
		var none := Tok.label("No loose elements — visit a station and roll.", 14, Tok.PARCH_NOTE, 400)
		none.position = Vector2(12, 12)
		page.add_child(none)


## The mat's red message pill, for 2 seconds.
var toast: Control  # the one showing (a new one replaces it)
var _sc: Dictionary  # the mat's score at the last redraw (the preview's "before")


func show_toast(msg: String) -> void:
	if is_instance_valid(toast):
		toast.queue_free()
	var t := Tok.label(msg, 12.5, Color.WHITE, 800)
	toast = t
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sb := Tok.box(Tok.BAD, 16, 0, Color.BLACK, 6, 4, Color(0, 0, 0, 0.4))
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	t.add_theme_stylebox_override("normal", sb)
	t.size = t.get_minimum_size()
	t.position = Vector2((size.x - t.size.x) / 2, size.y - hub_h - 16 - t.size.y)
	if Game.check_hand() != null and is_instance_valid(hand_view) and hand_view.is_inside_tree():  # over the hand: never under the Play button (the user, 2026-12-10)
		t.position.y = hand_view.position.y - t.size.y - 4
	t.z_index = 20
	add_child(t)
	Juice.pop_in(t)
	get_tree().create_timer(2.0).timeout.connect(t.queue_free)


## The challenge's chip in the Quark icon's place, left of the meter (the
## user, 2026-12-03: the combo row is all combos).
func _order_spot(c: Control) -> void:
	var chip := MatChips._bigger(c, ORDER_SCALE)
	chip.position = _qm.position + Vector2(-5, -6)
	chip.set_meta("cmp", "chip_order")
	_add_chip("order", chip)


# ---- combo chips, the capstone's ability, badges

## The combo row: station / suit / component groups, then the collections
## star (minimised: the capstones first), the last redraw's if nothing they
## show has changed. Returns its height.
func _chips(sc: Dictionary, at: Vector2, w: float) -> float:
	var o = Orders.current(Game.state)
	var key := str([at, w, folded(), rival.get("station"), sc.sigs, sc.combos, sc.get("together"), sc.cols, Progress.prefs.get("everUnlockedMatCollections"),
		o, Orders.frozen(Game.state), o != null and Orders.met(o, Mat.on_mat(Game.state), sc.total, Game.state)])
	if key == _chip_key and (chip_row + _cap_chips).all(func(c): return is_instance_valid(c) and _old.has(c)):
		for c in chip_row:
			keep(c)
			if c.has_meta("chip"):
				chip_nodes[c.get_meta("chip")] = c
		return 40.0
	_chip_key = key
	chip_row = []
	var chips := MatChips.combo_chips(sc, rival.is_empty())
	_cap_chips = []
	if not folded():  # the capstones go on the page's top edge (_place_caps)
		var mine := DraftCaps.cap(Game.state)  # its ability chips stand for it (_place_ability)
		_cap_chips = chips.filter(func(c): return c.has_meta("cap") and c.get_meta("cap") != mine).map(func(c): return MatChips._bigger(c, CAP_PX / 27.0))
		chips = chips.filter(func(c): return not c.has_meta("cap"))
	if not chips.is_empty() and chips[0].get_meta("combo", "") == "order":
		_order_spot(chips.pop_front())
	if chips.is_empty():  # .mm-combo-none, centred in the row's 40px
		var hint := Tok.label("Three cards alike start a combo", 11.5, Tok.MUTE)
		hint.position = at + Vector2(0, (40 - hint.get_minimum_size().y) / 2)
		body.add_child(hint)
		chip_row.append(hint)
	return place_chips(chips, at, w)


const CAP_PX := 36.0  # a capstone's circle behind the page's top edge, its lower quarter hidden (the user, 2026-12-03)
const CAP_EDGE := 22.0  # room for them over the page
const ORDER_SCALE := 1.25
var _cap_chips: Array = []  # the capstone chips, for the page's top edge


func _add_chip(id: String, c: Control) -> void:
	c.set_meta("chip", id)
	chip_nodes[id] = c
	chip_row.append(c)
	body.add_child(c)


## The capstones peeking out from behind the page's top edge, side by side
## (the user, 2026-12-03).
func _place_caps(page: Control) -> void:
	var k := CAP_PX / 27.0
	var x := page.position.x + 10 - 3 * k + _ability_w
	for c: Control in _cap_chips:
		c.size = c.custom_minimum_size
		c.position = Vector2(x, page.position.y - CAP_PX * 0.75 - 6 * k)
		c.set_meta("cmp", "capchip:" + str(c.get_meta("cap")))
		if not keep(c):
			body.add_child(c)
		body.move_child(c, page.get_index())
		chip_nodes["cap:" + c.get_meta("cap")] = c
		x += CAP_PX


## The capstone in use, for its always-on ability on the page's top edge ("" for none).
func _edge_ability(choosing: bool) -> String:
	return "" if choosing or folded() or not rival.is_empty() else DraftCaps.cap(Game.state)


var _ability_chips := {}  # "always" / "button" -> its chip, kept between redraws
var _ability_w := 0.0  # the room it takes, the capstones after it


## The abilities first on the page's top edge, peeking out as the capstones
## do (the user, 2026-12-15): the always-on one (its station's icon), then
## the button's once activated (the capstone's picture); a tap pops that effect.
func _place_ability(page: Control, cap: String, sc: Dictionary) -> void:
	_ability_w = 0.0
	if cap == "":
		return
	var kinds := DraftCaps.kinds(Game.state, cap).filter(func(k): return k == "always" or Mat.caps_on(Game.state).has(cap))  # the button's only while it's on (the user, 2026-12-16)
	for kind in kinds:
		var key: String = cap + ":" + kind + (":gold" if Ability.gold_one(cap, kind) else "")
		var chip = _ability_chips.get(kind)  # untyped: a freed one is still in the dict
		if not is_instance_valid(chip) or chip.is_queued_for_deletion() or chip.get_meta("key") != key:
			chip = Control.new()  # a holder: keep() resets a node's own scale
			chip.size = Vector2.ONE * CAP_PX
			chip.add_child(Ability.disc(cap, kind, CAP_PX))
			chip.set_meta("key", key)
			chip.set_meta("cmp", "mat:ability" + ("" if kind == "always" else ":button"))
			chip.mouse_filter = Control.MOUSE_FILTER_STOP
			var k: String = kind
			chip.gui_input.connect(func(ev): if Tap.tap(ev): Ability.pop_kind(cap, k))
			_ability_chips[kind] = chip
		chip.position = Vector2(page.position.x + 10 + _ability_w, page.position.y - CAP_PX * 0.75)
		if not keep(chip):
			body.add_child(chip)
		body.move_child(chip, page.get_index())
		MatChips.mult_on(chip, int(sc.get("capMult", sc.get("capPoints", 0))) if kind == DraftCaps.mult_kind(cap) else 0)
		chip_nodes["cap:" + cap] = chip  # the activated card lands on the button's; the count's bounces too
		_ability_w += CAP_PX + 4


## The badges on the page's top edge: Draft & Craft's, on the player's own mat, open; none over a
## choice (a badge choice shows them in Your Badges, the user 2026-12-18).
func _edge_badges(choosing: bool) -> Array:
	if choosing:
		return []
	return [] if folded() or not rival.is_empty() else Badges.held(Game.state)


## The badges peeking out from behind the page's top edge, from its right
## corner leftwards (the capstones start at the left; the user, 2026-12-05),
## closer together when there are more than fit beside the capstones. A tap: the Badges tab.
func place_badges(page: Control, held: Array, choosing := false, mults := {}) -> void:
	if held.is_empty():
		return
	for i in held.size():
		var id: String = held[i]
		var b: BadgeView = badge_chips.get(id) if is_instance_valid(badge_chips.get(id)) and not badge_chips[id].is_queued_for_deletion() else null
		if b == null:
			b = BadgeView.make(id, CAP_PX)
			Juice._ignore_mouse(b)
			b.mouse_filter = MOUSE_FILTER_STOP
			b.gui_input.connect(func(ev): if Tap.tap(ev):
				view = "badges"
				_redraw())
			badge_chips[id] = b
		b.position = badge_spot(i, held.size())
		b.set_meta("cmp", "badgechip:" + id)
		b.mouse_filter = MOUSE_FILTER_IGNORE if choosing else MOUSE_FILTER_STOP  # the Badges tab waits till the choice is made
		if not keep(b):
			body.add_child(b)
		body.move_child(b, page.get_index())
		MatChips.mult_on(b, 0 if choosing else int(mults.get(id, 0)))


var badge_chips := {}  # id: its BadgeView on the page's edge, kept between redraws


## Where the i-th of n badges sits on the page's top edge, from its right corner leftwards.
func badge_spot(i: int, n: int) -> Vector2:
	var k := CAP_PX / 27.0
	var right := page.position.x + page.size.x - 10 + 3 * k - (MatChoice.PASS_D + 4 if draft._draft_cards() and Draft.phase(Game.state) in ["pick", "galactic", "badges", "cards"] else 0.0)
	var left := page.position.x + 10 + _ability_w + _cap_chips.size() * CAP_PX + 6
	var step := minf(CAP_PX, (right - left - CAP_PX) / maxf(1, n - 1))
	if draft._draft_cards():  # a badge choice: just inside the page's top border, under the banner (the user, 2026-12-18)
		return Vector2(right - CAP_PX - i * step, page.position.y + 5)
	return Vector2(right - CAP_PX - i * step, page.position.y - CAP_PX * 0.75 - 6 * k)


## The Badges tab: the badges held, their pictures, names and what they do.
func _badges(page: Control) -> void:
	var held := Badges.held(Game.state)
	if held.is_empty():
		var l := Tok.label("Badges you win at stations show here.", 13, Tok.CARD_INK, 800)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.size = page.size
		page.add_child(l)
		return
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.position = Vector2(4, 6)
	scroll.size = page.size - Vector2(8, 12)
	page.add_child(scroll)
	var list := Control.new()
	list.mouse_filter = MOUSE_FILTER_PASS
	scroll.add_child(list)
	var row_h := 56.0
	for i in held.size():
		var id: String = held[i]
		var row: Dictionary = Data.t("BADGE_BY_ID")[id]
		var b := BadgeView.make(id, 48)
		b.position = Vector2(6, i * row_h + 2)
		b.mouse_filter = MOUSE_FILTER_PASS
		list.add_child(b)
		var t := Tok.label(row.name, 14, Tok.CARD_INK, 900)
		t.position = Vector2(62, i * row_h + 2)
		list.add_child(t)
		var d := Tok.label(row.text, 12, Tok.CARD_INK, 600)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.position = Vector2(62, i * row_h + 20)
		d.size = Vector2(scroll.size.x - 70, row_h - 20)
		list.add_child(d)
		EffectText.of(d)
	list.custom_minimum_size = Vector2(scroll.size.x, held.size() * row_h)


## Lays chips out under at in one row, always (the user, 2026-12-03); returns
## its height.
func place_chips(chips: Array, at: Vector2, w: float) -> float:
	var fit := MatChips.row_fit(chips, w, chip_gap)
	var x := 0.0
	for i in chips.size():
		var c: Control = chips[i]
		if fit.k < 1.0:
			c = MatChips._bigger(c, fit.k)
			MatChips.floor_counts(c, 1.0)
		var sz := c.custom_minimum_size
		c.position = at + Vector2(x, (40 - sz.y) / 2)
		c.size = sz
		c.set_meta("cmp", "chip%d" % i)
		_add_chip("cap:" + c.get_meta("cap") if c.has_meta("cap") else c.get_meta("combo", ""), c)
		if c.has_meta("combo"):
			var combo: String = c.get_meta("combo")
			Juice._ignore_mouse(c)  # its circle and count take no taps: the chip does
			c.mouse_filter = MOUSE_FILTER_STOP
			c.gui_input.connect(func(ev): if Tap.tap(ev) and App.current: ComboInfo.open_for(App.current, combo))  # who makes the combo (the user, 2026-11-23)
		x += sz.x + fit.gap * fit.k
	return 40.0


# ---- slots and growing

## Only open slots are drawn; a stack of tier 1 cards
## shows a dashed square where another fits.
func _slots(cards: Array, sc: Dictionary, page: Control, row_h: float, open: int) -> void:
	var st := stage()
	var pack := Mat.pack(cards, st, _mods())
	var L: Dictionary = pack.L
	var cols: int = L.cols
	var inner := page.size.x - 2 * (page_pad + 2)
	var col_w := (inner - (open - 1) * cols_gap) / open  # open columns share the width
	var lit_suits: Array = sc.combos.suit.map(func(g): return g.name)
	var lit_st: Array = sc.combos.station.map(func(g): return g.name)
	var in_combo := MatChips.combo_members(cards, sc)
	var zero := Mat.zeroes(Game.state, cards) if rival.is_empty() else []
	var card_opts := func(c: Dictionary, mini: bool) -> Dictionary:
		return {"mini": mini, "complete": sc.completeNames.has(c.name), "x": sc.mergeX if sc.get("merged", []).has(c.name) else 2, "lit_suits": lit_suits, "lit_stations": lit_st,
			"combo": in_combo.has(c.name), "zero": zero.has(c.name),
			"level": Mat.level(Game.state, c.name) if rival.is_empty() else int(rival.get("ghost", {}).get("u", {}).get(c.name, 0))}
	var at_col := []  # a column's place among the open ones: the extra column (Corner Lot, Metropolis) sits right after them, not past locked ones off the page (the user, 2026-12-20)
	for c in cols:
		at_col.append(range(c).filter(func(j): return L.kinds[j] != "locked" or L.get("rocks", {}).has(j)).size())  # a Cave-In rock keeps its place
	for i in pack.slot.size():
		var sl: Dictionary = pack.slot[i]
		var r: int = i / cols
		var c: int = at_col[i % cols]
		var pos := Vector2(page_pad + 2 + c * (col_w + cols_gap), page_pad + 2 + r * (row_h + cols_gap))
		if sl.kind == "locked":
			var rocks: Dictionary = L.get("rocks", {})
			if rocks.has(i):  # Cave-In: a plain rock card, no icons, no points (the user, 2026-12-19); a half slot's is half
				page.add_child(rock_card(Rect2(pos, Vector2(col_w, row_h if rocks[i] == "full" else (row_h - 2) / 2))))
			continue
		var h := row_h if sl.kind == "full" else (row_h - 2) / 2
		slot_rects[i] = Rect2(page.position + pos, Vector2(col_w, row_h if sl.has("card") or sl.has("stack") and sl.kind != "top" else h))
		if sl.has("card"):
			if sl.card.name == selected:
				page.add_child(selected_ring(pos, Vector2(col_w, row_h)))
			_mat_card(sl.card.name, card_opts.call(sl.card, false), Rect2(pos, Vector2(col_w, row_h)))
		elif sl.has("stack") or sl.kind == "top":
			var stack: Array = sl.get("stack", [])
			var per: int = 1 if sl.kind == "top" else L.perSlot
			var mh := h if sl.kind == "top" else (row_h - (per - 1) * 2) / per  # the half-height strip holds one
			for k in per:
				var at := pos + Vector2(0, k * (mh + 2))
				if k < stack.size():
					if stack[k].card.name == selected:
						page.add_child(selected_ring(at, Vector2(col_w, mh)))
					_mat_card(stack[k].card.name, card_opts.call(stack[k].card, true), Rect2(at, Vector2(col_w, mh)))
				elif k == stack.size():
					page.add_child(dashed(Rect2(at, Vector2(col_w, mh)), 10))
					_empties.append(Rect2(at, Vector2(col_w, mh)))
		else:
			page.add_child(dashed(Rect2(pos, Vector2(col_w, h)), 12))
			_empties.append(Rect2(pos, Vector2(col_w, h)))


## A card on the mat: the last redraw's if it looks the same, or a new one.
func _mat_card(n: String, o: Dictionary, r: Rect2) -> void:
	var key := str(n, o, r.size)
	if not keep(_cards.get(key)):
		var made := BandCard.of(n, o)
		made.gui_input.connect(on_card_input.bind(n))
		made.size = r.size
		page.add_child(made)
		made.set_meta("look", key)
		_cards[key] = made
	var card: BandCard = _cards[key]
	card.position = r.position
	card.size = r.size
	mat_nodes[n] = card


## What changes the mat's slots: the rule and badges are the player's, not a station's display's.
func _mods() -> Dictionary:
	if rival.is_empty():
		return Mat.mods(Game.state)
	return {"caved": Mat.CAVE_IN} if rival.get("order") is Dictionary and rival.order.get("id") == "caveIn" else {}  # a station faces its Cave-In too (the user, 2026-12-20)


func stage() -> int:
	if stage_override >= 0:
		return stage_override
	var s := Game.state
	if Draft.on(s) and Draft.phase(s) != "check" and MatExpand.due(s):  # bigger only once the reveal has shown it (the user, 2026-12-14)
		return int(Util.get_or(s, "matExpandSeen", 0))
	return Mat.stage(s)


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
	for n in mat_nodes:
		was[n] = Rect2(mat_nodes[n].position, mat_nodes[n].size)
	var from := Rect2(page.position, page.size)
	stage_override = -1
	playing = false
	_redraw()
	var to := Rect2(page.position, page.size)
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_growing = tw
	page.size = from.size
	tw.tween_property(page, "size", to.size, secs)
	var moved := []
	for n in mat_nodes:
		if was.has(n):
			var c: Control = mat_nodes[n]
			moved.append(c)
			var at := Rect2(c.position, c.size)
			c.position = was[n].position  # now, not when the tween starts: no frame at the end first
			c.size = was[n].size
			tw.tween_property(c, "position", at.position, secs)
			tw.tween_property(c, "size", at.size, secs)
	for c in page.get_children():
		if not moved.has(c):
			c.modulate.a = 0.0
			tw.tween_property(c, "modulate:a", 1.0, 0.35).set_delay(secs)
	return [from, to]


# ---- drawing helpers

## .mm-card.selected: a 4px green outline, 2px out.
static func selected_ring(pos: Vector2, sz: Vector2) -> Panel:
	var r := Panel.new()
	r.add_theme_stylebox_override("panel", preload("res://ui/theme/styles/ring_selected.tres"))
	r.position = pos - Vector2(6, 6)
	r.size = sz + Vector2(12, 12)
	r.mouse_filter = MOUSE_FILTER_IGNORE
	return r


## An empty slot: a 2px dashed outline.
static func dashed(r: Rect2, radius: float) -> Control:
	var d: DashedBox = Tok.make("res://ui/screens/mat/empty_slot.tscn")
	d.position = r.position
	d.size = r.size
	d.radius = radius
	return d


## A Cave-In rock: a card's face with the Limestone picture only.
static func rock_card(r: Rect2) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", Tok.box(Color("#d8cbb4"), 10, 2, Color("#6b5a44")))
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.set_meta("cmp", "mat:rock")
	var px := minf(r.size.x, r.size.y) * 0.7
	var ic := Tok.icon("🪨", px)
	ic.position = (r.size - Vector2(px, px)) / 2
	p.add_child(ic)
	return p
