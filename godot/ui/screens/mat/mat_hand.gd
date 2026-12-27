## A check played with cards: the hand under the Display Mat, picking cards,
## what playing them would add, Play (with none picked, Pass) and Discard.
class_name MatHand
extends Node

@onready var mat: DisplayMatScreen = get_parent()
var _preview: Control  # with cards picked: what playing them adds, over the mat
var _fits := false  # the picked cards fit on the mat (_show_preview works it out once per change)
var _best_in: Variant = null  # the check whose best play so far _best is
var _best := 0.0
var _ending := false  # the mat is full: its Lock In is on its way
const WIDE_SIDE := 3 * DisplayMatScreen.ROW + 2 * 4 + 6  # the buttons at each end of it
const SET_NAMES := {3: "Triple", 4: "Quadruple", 5: "Quintuple", 6: "Hextuple", 7: "Septuple", 8: "Octuple", 9: "Nonuple", 10: "Decuple"}


## Card playing (PLAN.md steps 14-15): under the mat the page's views,
## Collections and the deck (Play or Pass, Discard and Draw on the hub, the
## challenge on its chip above the mat); no Lock In: the check
## ends itself once nothing in the hand or deck fits; the hand
## fanned in two rows below. Picked hand cards play together from the hub's
## middle button (CheckFlow._hand_tap), packed onto the mat automatically; what
## they'd add shows over the mat.
func _hand_area(h: Dictionary, page: Panel) -> void:
	mat.picks = mat.picks.filter(func(n): return h.hand.has(n))
	mat.selected = ""
	var bottom := mat.size.y - mat.hub_h - 18  # clear of the hub's raised buttons
	var row_y := page.position.y + page.size.y + 6  # right under the page
	var wide := Tok.wide()
	var block := wide and not Draft.on(Game.state)  # Draft & Craft's buttons are placed as on a phone (the user, 2026-12-11)
	var block_y := row_y
	mat.buttons._check_row(row_y, block)
	if block:
		_add_viewer(row_y + (DisplayMatScreen.WIDE_BLOCK - StationScreen.WIDE_ROW_H) / 2, WIDE_SIDE)
		row_y += DisplayMatScreen.WIDE_BLOCK + 6
	else:
		row_y = _add_viewer(row_y + DisplayMatScreen.ROW + 6 + mat.buttons.cap_room())
	if not _ending and HandView.deal_at >= 0 and Hand.mat_full(h, Game.state) and App.current:  # nothing more fits: the check ends itself
		_ending = true
		get_tree().create_timer(1.3, false).timeout.connect(func(): if App.current and is_same(Game.check_hand(), h): App.current.check_flow.auto_lock_in())  # no node captured: a freed one errors
	var top_y := row_y + DisplayMatScreen.PICKS
	if not mat.keep(mat.hand_view):
		mat.hand_view = HandView.new()
		mat.hand_view.lift.connect(_lift)
		mat.body.add_child(mat.hand_view)
	mat.hand_view.one_row = wide
	mat.hand_view.arc = 0.9 if wide else 1.5
	mat.hand_view.tilt_deg = 1.8 if wide else 3.0
	mat.hand_view.foot_side = 12.0 if block else DisplayMatScreen.CORNER + (12.0 if wide else 0.0)  # the front row between the corner buttons
	mat.hand_view.front_spread = not wide and not block  # a phone: spread as wide as the back row
	mat.hand_view.front_clear = Draft.on(Game.state)
	mat.hand_view.position = Vector2(0, top_y)
	mat.hand_view.size = Vector2(mat.size.x, bottom - top_y)
	if block:
		mat.buttons._show_collections(block_y - 4)
		mat.buttons._show_deck(h.deck.size(), block_y + DisplayMatScreen.ROW + 2)
	else:
		mat.buttons._show_collections()
		mat.buttons._show_deck(h.deck.size())
	mat.hand_view.show_hand(h.hand, mat.picks, {}, mat.last_tap)  # no stars in the hand: the Collections button's "!" says it (the user, 2026-12-17)
	_show_preview()
	if App.current:
		App.current.sync_hub()


## A tablet's room between the mat and the hand, and under the hand: its buttons and the last card's row.
func block_h() -> float:
	if not Draft.on(Game.state):
		return DisplayMatScreen.WIDE_BLOCK + mat.buttons.cap_room()
	return DisplayMatScreen.ROW + mat.buttons.cap_room() + StationScreen.WIDE_ROW_H


## The last card tapped, its compact row, at y; empty, the same room (the
## user, 2026-11-29: no jumping). Returns its bottom.
func _add_viewer(y: float, inset := 0.0) -> float:
	mat.viewer = Control.new()
	mat.viewer.position = Vector2(mat.side + inset, y)
	mat.viewer.size = Vector2(mat.size.x - 2 * (mat.side + inset), StationScreen.WIDE_ROW_H)
	mat.viewer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat.viewer.set_meta("cmp", "hand:viewer")
	mat.body.add_child(mat.viewer)
	_show_viewer()
	return y + mat.viewer.size.y


## The viewer's row: the hand card picked last; in the deck (and Capstones, or its button
## tapped) the last card tapped; between checks the one selected. Or nothing. shortcut: Planet's row wraps taller than the slot; it spills over the buttons under it.
func _show_viewer() -> void:
	if not is_instance_valid(mat.viewer):
		return
	for c in mat.viewer.get_children():
		c.queue_free()
	var n: String = mat.picks.back() if not mat.picks.is_empty() else ""
	if Game.check_hand() == null:
		n = mat.selected
	elif mat.browsing or (mat.view == "caps" or DraftCaps.works(Game.state)) and Data.t("ITEM_TIER").get(mat.last_tap) == "CAPSTONE":
		n = mat.last_tap
	if n == "" or Catalog.entry(n) == null:
		return  # nothing yet: no empty box (the user, 2026-12-16: it looked like a stray bar)
	var row := StationScreen.wide_row(n, mat.viewer.size.x, false, true)
	row.set_meta("cmp", "hand:viewer:" + n)
	Juice._ignore_mouse(row)
	row.get_child(0).mouse_filter = Control.MOUSE_FILTER_PASS  # its picture opens the full card (wide_row)
	for part in row.find_children("*", "Control", true, false):  # its components' icons too (the user, 2026-12-18)
		if String(part.get_meta("glow", "")).begins_with("component:") and part.gui_input.get_connections().size() > 0:
			part.mouse_filter = Control.MOUSE_FILTER_PASS
	for b in row.get_children().filter(func(c): return c is FxBadge):
		b.mouse_filter = Control.MOUSE_FILTER_STOP  # its effect, told
	mat.viewer.add_child(row)


## The hub's middle button passes: nothing picked, the player's own turn.
func can_pass() -> bool:
	return Game.check_hand() != null and mat.picks.is_empty() and not mat.playing and mat.rival.is_empty() and HandView.deal_at >= 0


const PASS_AFTER := 800  # ms after a play: a second tap on Play never passes
var _played_at := -PASS_AFTER


## Done: no more plays this check, lock in. Asks first while a hand card
## still fits (a slip of the finger shouldn't end the check).
func hand_pass() -> void:
	if not can_pass() or App.current == null or Time.get_ticks_msec() - _played_at < PASS_AFTER:
		return
	var app := App.current
	if Game.check_hand().hand.any(func(n): return Hand.fits(Game.state, [n])):
		ConfirmDialog.ask(app, "Finish this challenge now?\nSome cards in your hand still fit on the mat.", app.check_flow.hand_lock_in)
	else:
		app.check_flow.hand_lock_in()


## Pass lit, in colour (the user, 2026-11-28): every tier 1 card played or discarded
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
			return Mat.fits(Mat.on_mat({"mat": s.mat + [e.name], "items": s.items + [e.name]}), Mat.stage(s), Mat.mods(s))
	return false


## A hand card tapped: picked, or put back if it was ("": a blank tap in
## the hand, let go of them all); any number. Changes only the hand
## and the preview, not the whole drawer (a full redraw took ~100ms on a PC
## with a turn-18 mat).
func _lift(n: String) -> void:
	if mat.playing:  # a play's banner or count is showing: taps would be lost (review 3)
		return
	if n == "":
		if not mat.picks.is_empty():
			Sfx.play("unpick")
		mat.picks = []
	elif mat.picks.has(n):
		mat.picks.erase(n)
		Sfx.play("unpick")
	else:
		mat.picks.append(n)
		Sfx.play("pick")
	mat.last_tap = n
	_show_viewer()
	if n != "" and mat.view != "mat":  # any page: the mat's cards again (the user, 2026-12-12)
		mat.view = "mat"
		mat._redraw()
		return
	mat.hand_view.show_hand(Game.state.hand.hand, mat.picks, {}, mat.last_tap)
	_show_preview()
	if App.current:
		App.current.sync_hub()


## With cards picked: what playing them would add to the score, in a pill
## over the mat's top edge (or that they don't fit).
func _show_preview() -> void:
	_show_glow()
	if is_instance_valid(_preview):
		_preview.queue_free()
	_preview = null
	var after = Hand.score_after(Game.state, Game.ctx, mat.picks) if not mat.picks.is_empty() else null
	_fits = after != null
	if is_instance_valid(mat._qm) and Game.check_hand() != null:
		mat._qm.show_potential(after.total if after != null else 0.0)
	if mat.picks.is_empty() or not is_instance_valid(mat.page) or mat.view != "mat":
		return
	var before: Dictionary = mat._sc  # the mat's score as drawn (picks don't change it)
	var g = after.total - before.total if after != null else null
	var d := roundi(g) if g != null else 0
	var why := "Flood cards can't be played." if mat.picks.any(Catalog.is_flood) else "No room on the mat."
	var pill := Tok.label(why if g == null else "+%d" % d if d > 0 else "%d" % d if d < 0 else "±0", 13, Color.WHITE, 900)
	pill.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sb := Tok.box(Tok.MUTE if g == null or d == 0 else Tok.OK if d > 0 else Tok.BAD, 10, 2, Color.WHITE, 3, 2, Color(0, 0, 0, 0.4))
	sb.content_margin_left = 9
	sb.content_margin_right = 9
	pill.add_theme_stylebox_override("normal", sb)
	pill.size = pill.get_minimum_size()
	pill.position = Vector2((mat.page.size.x - pill.size.x) / 2, 6)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.set_meta("cmp", "hand:gain")
	# Before Play: the combos the picks would make or grow (the user, 2026-11-24:
	# playing blind was too much of a gamble), over the mat's top edge; the
	# score they'd bring is on the meter's total (the user, 2026-12-18).
	var shown: Control = pill
	if after != null:
		var chips := MatChips._preview_chips(before, after)
		shown = null
		if not chips.is_empty():
			var box := Panel.new()
			box.add_theme_stylebox_override("panel", Tok.box(Color(1, 0.953, 0.839, 0.96), 12, 2, Tok.GOLD, 0, 3, Color(0, 0, 0, 0.35)))
			box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var inner := chip_lines(chips, mat.size.x - 8 - 14)
			inner.position = Vector2(8, 4)  # a count badge rides 6px up
			box.add_child(inner)
			box.size = Vector2(inner.size.x * inner.scale.x + 14, maxf(inner.size.y * inner.scale.y + 6, 32))
			box.position = Vector2((mat.page.size.x - box.size.x) / 2, 10 - box.size.y)
			box.set_meta("cmp", "hand:preview")
			shown = box
		pill.free()
	var layer := Control.new()  # the lit slots, then the pill over them: one queue_free clears it all
	layer.size = mat.page.size
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat.page.add_child(layer)
	_preview = layer
	if g != null:
		for r in _landings(mat.picks):  # where each picked card would go, lit (the user, 2026-11-23)
			var lit := Panel.new()
			lit.add_theme_stylebox_override("panel", Tok.box(Color(Tok.OK, 0.28), 10, 3, Tok.OK))
			lit.position = r.position
			lit.size = r.size
			lit.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lit.set_meta("cmp", "hand:landing")
			layer.add_child(lit)
	if shown:
		layer.add_child(shown)


## With cards picked (the user, 2026-12-03): the mat's live combos they share
## glow: the combo's icon over the mat, and the same icon on the picked cards
## and in the row above the hand.
func _show_glow() -> void:
	for g in mat.glows:
		if is_instance_valid(g):
			g.queue_free()
	mat.glows.clear()
	if mat.picks.is_empty() or not is_instance_valid(mat.hand_view):
		return
	var live := {}
	for kind in ["station", "suit", "component"]:
		for g in mat._sc.combos[kind]:
			live[kind + ":" + g.name] = true
	for card in mat.hand_view.get_children():
		if not mat.picks.has(card.get_meta("hand")) or not card is ItemCard:
			continue
		var c: Dictionary = Mat.card(Game.state, card.item)  # gained icons glow too
		for key in ["component:" + c.name] + Mat.direct_items(c).map(func(n): return "component:" + n) + c.stations.map(func(n): return "station:" + n) + c.pips.map(func(n): return "suit:" + n):
			if live.has(key):
				_glow(mat.chip_nodes.get(key))
		for i in c.pips.size():
			if live.has("suit:" + c.pips[i]):
				_glow(card._pips[i])
		for i in c.stations.size():
			if live.has("station:" + c.stations[i]):
				_glow(card._stations.get_child(i))
	if is_instance_valid(mat.viewer):
		for n in mat.viewer.find_children("*", "Control", true, false):
			if live.has(n.get_meta("glow", "")):
				_glow(n)


func _glow(on: Control) -> void:
	if on == null or mat.glows.any(func(g): return is_instance_valid(g) and g.get_parent() == on):
		return
	var g := Panel.new()
	g.add_theme_stylebox_override("panel", Tok.box(Tok.GOLD_BRIGHT, 30, 0, Color.BLACK, 7, 0, Color("#ffc21a", 0.9)))
	g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, -2)
	g.show_behind_parent = true
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.set_meta("cmp", "glow")
	on.add_child(g)
	mat.glows.append(g)


## Where the picked cards would sit, at face value (the user, 2026-11-28):
## the open places the page shows now, filled in order. A bigger card takes
## the next empty slot; a tier 1 card the next place in a stack with room,
## then a half-height strip, then starts a stack in an empty slot. Nothing
## on the mat moves in the preview (the play itself packs the mat for the
## clearest look); a card with no place at face value isn't lit.
func _landings(names: Array) -> Array:
	var pack := Mat.pack(Mat.on_mat(Game.state), mat.stage(), Mat.mods(Game.state))  # the mat as drawn
	var per: int = pack.L.perSlot
	var free_full := []  # empty full-size slots
	var stacks := []  # [slot, cards in it, its room] with room left
	var tops := []  # empty half-height strips
	for i in pack.slot.size():
		var sl: Dictionary = pack.slot[i]
		if sl.kind == "locked" or not mat.slot_rects.has(i) or sl.has("card"):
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
	var r: Rect2 = mat.slot_rects[i]
	var mh := (r.size.y - (room - 1) * 2) / room
	return Rect2(r.position - mat.page.position + Vector2(0, k * (mh + 2)), Vector2(r.size.x, mh))


## Can the picked cards be played (the hub's Play in full colour)?
func can_play() -> bool:
	return not mat.picks.is_empty() and not mat.playing and _fits


## The hub's Discard: the picked hand cards (any number), for
## one discard; the hand refills 1 for 1.
func hand_discard() -> void:
	var h = Game.check_hand()
	if h == null or mat.playing:
		return
	if mat.picks.is_empty():
		mat.show_toast("Select the cards to discard from your hand first.")
		return
	var tossed := mat.picks.duplicate()
	mat.last_tap = ""
	var from := _hand_rects(tossed)
	var msg := Hand.discard(h, mat.picks, Game.state)
	if msg != "":
		mat.show_toast(msg)
		return
	mat.picks = []
	Game._changed()
	Sfx.play("discard")
	for i in tossed.size():  # off to the left, the refill rising in their place (HandView)
		if from.has(tossed[i]):
			Juice.toss(ItemCard.make(tossed[i], {"size": true}), from[tossed[i]][0], from[tossed[i]][1], i)


## The fan cards of these hand cards: name -> [global rect, rotation].
func _hand_rects(names: Array) -> Dictionary:
	var out := {}
	if is_instance_valid(mat.hand_view):
		for c in mat.hand_view.get_children():
			if c is ItemCard and c.has_meta("hand") and names.has(c.get_meta("hand")):
				out[c.get_meta("hand")] = [Rect2(c.global_position, c.size * c.get_global_transform().get_scale()), c.rotation]
	return out


## Play (the hub's middle button; none picked, it's Pass: the user, 2026-12-13): the picked cards onto the mat, packed
## automatically; each flies from the hand into its place. A mat with no
## room left for anything ends the check (CheckFlow.hand_lock_in).
func hand_play() -> void:
	var h = Game.check_hand()
	if h == null or mat.playing:
		return
	if mat.picks.is_empty():
		hand_pass()
		return
	var played := mat.picks.duplicate()
	mat.last_tap = ""  # the capstone looked at goes from the viewer
	var gain = Hand.gain(Game.state, Game.ctx, played)
	if gain == null:
		mat.show_toast(Hand.play(h, Game.state, played))  # why not (changes nothing)
		return
	var tg := Mat.together(Mat.on_mat({"mat": played}), {"matPlays": [played]})
	if App.current and not Game.ctx.get("demo"):  # the collections it completes: their window first, then the count
		var had := Mat.completed_in(Mat.on_mat(Game.state)).map(func(c): return c.id)
		var made: Array = Hand.score_after(Game.state, Game.ctx, played).cols.filter(func(c): return not had.has(c.id) or not Progress.is_found(c.id))
		if not made.is_empty():
			mat.playing = true
			await CollectionFound.show_on(App.current, made, tg.cols.map(func(c): return c.id)).closed
			if not is_instance_valid(mat):
				return
			await get_tree().process_frame
			if not is_instance_valid(mat):
				return
			mat.playing = false
			if not is_same(Game.check_hand(), h):
				return
		tg.cols = []  # shown already; Quick Rules has no window: its banner says them
	if is_instance_valid(mat.play_show):  # the last one still landing
		mat.play_show.finish()
	var from := {}
	if is_instance_valid(mat.hand_view):
		for c in mat.hand_view.get_children():
			if c.has_meta("hand") and played.has(c.get_meta("hand")) and not c.is_queued_for_deletion():
				from[c.get_meta("hand")] = c.get_global_rect()
	var held: Array = h.hand.filter(func(n): return not played.has(n))
	var at := _hand_rects(held)
	var msg := Hand.play(h, Game.state, played)
	if msg != "":
		mat.show_toast(msg)
		return
	_played_at = Time.get_ticks_msec()
	mat.view = "mat"
	mat.picks = []
	var was := mat._qm.score()
	Game._changed()
	Sfx.play("play")
	var added := mat._qm.score() - was
	if not is_same(_best_in, h):
		_best_in = h
		_best = 0.0
	PlayShow.start(mat, played, from, was, power(added, mat._qm.goal(), _best), tg)
	_best = maxf(_best, added)
	var lost: Array = held.filter(func(n): return not h.hand.has(n))  # Short Circuit's
	if not lost.is_empty():
		mat.show_toast("Short Circuit!")
	for i in lost.size():
		if at.has(lost[i]):
			Juice.toss(ItemCard.make(lost[i], {"size": true}), at[lost[i]][0], at[lost[i]][1], i)


## How strong a play lands, 0 to 3 (PlayShow): what it adds as a share of the goal. The strongest is only
## for the challenge's best play so far: late in a run every play is over half the goal.
static func power(added: float, goal: float, best: float) -> int:
	var p := 0
	for share in Juice.cfg.play_shares:
		if goal > 0 and added >= goal * share:
			p += 1
	return p if added > best else mini(p, 2)


## The banner of a play's own combos, over the hand as the cards land: the board stays in sight (the user, 2026-12-26): each
## line the icons it's made of, then its name, like a card hand's: a station's
## set ("Triple" ... "Decuple"), a shared component ("3 of a Kind"), a suit
## ("Flush"); a whole recipe (in Quick Rules a collection too) by its own. The fewest icons on top;
## the lines come in one after another (the user, 2026-12-03).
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
		lines.append([int(t.k), func(_i): return MatChips._icon_circle(icon, bg, Tok.GOLD if part else Color.TRANSPARENT, 2 if part else 0, t.kind != "suit"),  # parchment on parchment: a gold ring
			SET_NAMES[clampi(int(t.k), 3, 10)] if t.kind == "station" else "%d of a Kind" % int(t.k) if part else "Flush"])
	for set in tg.complete.map(func(n): return [n, Mat.direct_items(Catalog.mat_card(n)) + [n]]) + tg.cols.map(func(c): return [c.name, c.items]):
		lines.append([set[1].size(), func(i): return Tok.icon(Data.t("ITEM_EMOJI").get(set[1][i], ""), 27), set[0]])
	lines = Util.stable_sort(lines, func(a, b): return a[0] - b[0])
	var box := Panel.new()
	box.add_theme_stylebox_override("panel", Tok.box(Color("#fff3d6"), 16, 3, Tok.GOLD, 8, 4, Color(0, 0, 0, 0.45)))
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE  # it holds up nothing
	box.set_meta("cmp", "hand:together")
	var widest := 0.0
	for r in lines.size():
		var row := Control.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.position = Vector2(PAD, 10 + r * ROW_H)
		box.add_child(row)
		var n: int = lines[r][0]
		var l := Tok.label(lines[r][2], TEXT, Tok.CARD_INK, 900)
		l.size = Vector2(Tok.font(900).get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT).x + 4, l.get_minimum_size().y)
		var step := minf(ICON + 3, (mat.size.x - 24 - 2 * PAD - 8 - l.size.x - ICON) / maxf(1, n - 1))  # many: they overlap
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
			row.create_tween().tween_property(row, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(r * minf(0.12, 0.5 / lines.size()))
	box.size = Vector2(widest + 2 * PAD, 20 + lines.size() * ROW_H)
	box.position = (mat.size - box.size) / 2
	if is_instance_valid(mat.hand_view):  # over the hand, never the board; many lines grow up from its foot
		var r := mat.hand_view.get_rect()
		box.position.y = minf(r.get_center().y - box.size.y / 2, r.end.y - box.size.y)
	mat.body.add_child(box)
	Juice.pop_in(box)
	return box


## The chips in one line when they fit w, else in two, both drawn smaller if those don't either.
static func chip_lines(chips: Array, w: float) -> Control:
	var inner := Control.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sum: float = chips.reduce(func(a, c): return a + c.custom_minimum_size.x + 2, -2.0)
	var per := chips.size() if sum <= w else ceili(chips.size() / 2.0)
	var at := Vector2.ZERO
	var line_h := 0.0
	for i in chips.size():
		if i > 0 and i % per == 0:
			at = Vector2(0, at.y + line_h + 4)
			line_h = 0.0
		var c: Control = chips[i]
		c.position = at
		c.size = c.custom_minimum_size
		Juice._ignore_mouse(c)
		inner.add_child(c)
		at.x += c.size.x + 2
		line_h = maxf(line_h, c.size.y)
		inner.size = Vector2(maxf(inner.size.x, at.x - 2), at.y + line_h)
	var k := minf(1.0, w / maxf(1.0, inner.size.x))
	inner.scale = Vector2(k, k)
	if k < 1.0:
		MatChips.floor_counts(inner, k)
	return inner
