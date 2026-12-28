## Draft & Craft's choices on the Display Mat: 1 of 3 packs or cards
## (stations: on the board), and the deck's list under them; last, cards of it to sell to a
## beaten station (the user, 2026-12-12).
## This file, top to bottom:
##   what's happening: choosing, chosen, swapping, selling ...
##   the tiles: station and deck heads, packs, cards, galactic effects, badges
##   taking a choice: the picked pack opens, a badge flies in
##   selling cards to a beaten station
##   the spotlight, the action button, the swap row
##   the deck's list under the choice
class_name MatChoice
extends Node

@onready var mat: DisplayMatScreen = get_parent()
var _jumped: Array = []  # the 3 that have flown in, and when: a redraw never starts them over
var _jumped_at := 0
var sale: Array = []  # the deck's cards picked to sell
var _tally: Control  # what they pay, on the mat
var shop_new := true  # the Station Shop comes on screen next: its parts pop in


# ---- what's happening

## Draft & Craft: 1 of 3 packs or cards to choose, on the mat once
## the elements are in.
func _draft_cards() -> bool:
	return Draft.phase(Game.state) in ["pick", "shop", "badges", "galactic", "cards", "sell", "craft"] and not Draft.waiting(Game.state) and not Game.ctx.get("gathering") and not Game.ctx.get("prize") and not Game.ctx.get("comboLab")


## The hub's middle button is the choice's too (also while the card taken flies to the deck).
func choosing() -> bool:
	return _draft_cards() or mat.playing and Draft.phase(Game.state) in ["ready", "map"]


func chosen() -> bool:
	return (mat.choice != "" and not _short() and not _no_twin(mat.choice) and (not swapping() or Badges.has(Game.state, mat.swap_out)) or selling()) and not mat.playing


## The Station Shop itself, none of its screens open.
func shopping() -> bool:
	return Draft.phase(Game.state) == "shop" and _draft_cards()


## The pack picked, {}: none.
func _pack() -> Dictionary:
	var of: Array = Game.state.draft.opts.filter(func(p): return p.name == mat.choice) if Draft.phase(Game.state) in ["pick", "shop"] else []
	return {} if of.is_empty() else of[0]


## An item on the shop's shelf is picked.
func _part() -> bool:
	return shopping() and mat.choice != "" and Game.state.draft.shop.get("shelf", []).has(mat.choice)


func pack_picked() -> bool:
	return not _pack().is_empty()


## What the pack, item or badge picked costs, {suit: n}.
func price() -> Dictionary:
	if _part():
		return DraftPay.part_price(mat.choice)
	if not _pack().is_empty():
		return DraftPay.pack_price(Game.state, _pack())
	return {} if Game.state.draft.get("freeBadge") else DraftPay.price(mat.choice)


## Collapse's or Carbon Copy's pick: a badge a second count can't help (greyed).
static func _no_twin(id: String) -> bool:
	return Game.state.draft.has("twin") and id != "" and not Badges.doubles(id)


## A badge on offer with 4 held: the one it replaces is tapped on the page's edge.
## A badge on offer (not a Count Twice pick): the badges held shown under it, with room for more.
func yours() -> bool:
	return Draft.phase(Game.state) == "badges" and not Game.state.draft.has("twin") and _draft_cards()


func swapping() -> bool:
	return Draft.phase(Game.state) == "badges" and Badges.full(Game.state) and not Game.state.draft.has("twin") and _draft_cards()


## The pack or badge picked costs more than the elements held.
func _short() -> bool:
	return mat.choice != "" and not DraftPay.lacks(Game.state, price()).is_empty()


# ---- heads

static func _head_rect(r: Rect2) -> Rect2:
	return r.grow_individual(0, 5 * Tok.up(1.35), 0, 5 * Tok.up(1.35))  # a little taller than the meter


## The station just beaten, through all it gives: the elements, a badge, a card of its
## display, cards sold to it (the user, 2026-12-13). Its colour across the screen's top, w
## wide, down to `bottom` (the user, 2026-12-16): its icon and name as big as a station's
## own header, on the Quark Meter's row (r); the title and the gear go over it. null: none.
## A ghost's (MECHANICS.md "F12"): its nickname and capstone instead (its badges: on its mat, Showdown).
static func station_head(r: Rect2, w: float, bottom: float, st := "", ghost := {}) -> Control:
	st = st if st != "" else str(Game.state.draft.get("buyer", "")) if Draft.on(Game.state) else ""
	if st == "":
		return null
	var bar := Panel.new()
	var sb := Tok.box(Tok.station_color(st).darkened(0.2), 0, 0, Tok.GOLD, 6, 3, Color(0, 0, 0, 0.45))
	sb.border_width_bottom = 3
	bar.add_theme_stylebox_override("panel", sb)
	bar.size = Vector2(w, bottom)
	var ic := Tok.icon(Data.t("ITEM_EMOJI").get(ghost.get("ghost", {}).get("cap", ""), "👻") if not ghost.is_empty() else Catalog.station(st).emoji, 44)
	var text: String = str(ghost.nick) if not ghost.is_empty() else Draft.short(st) + " Shop" if Draft.phase(Game.state) == "shop" else Catalog.station(st).name
	var left := 16.0
	var px := Tok.fit_px(text, Tok.font(900), 31, w - 60 - left - StationScreen.GEAR_ROOM - 6)
	var l := Tok.label(text, px, Color.WHITE, 900)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var mid := clampf(r.get_center().y, 26, bottom - 26)
	var tw := Tok.font(900).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var x := maxf(left, minf((w - 58 - tw) / 2, w - StationScreen.GEAR_ROOM - 6 - 58 - tw))  # centred, clear of the gear
	ic.position = Vector2(x, mid - 22)
	l.position = Vector2(x + 58, mid - 22)
	l.size = Vector2(tw + 4, 44)
	bar.add_child(ic)
	bar.add_child(l)
	Juice._ignore_mouse(bar)
	bar.set_meta("cmp", "draft:beaten")
	return bar


## One of the Station Shop's own screens: its badges, a pack opened from it, the sale.
static func from_shop() -> bool:
	var s := Game.state
	return DraftShop.on(s) and s.draft.shop.station != "" and Draft.phase(s) in ["badges", "galactic", "cards", "sell", "craft"] and not s.draft.get("from", {}).get("won")


## The choices are a station's: under its header, what's held in a bar over the hub.
func at_station() -> bool:
	return _draft_cards() and str(Game.state.draft.get("buyer", "")) != ""


const STOCK_H := 40.0
const STOCK_UP := 30.0  # its foot over the hub's: clear of the raised middle button
const FOOT_W := 74.0  # Back's and Continue's places, kept free either side: what's held never moves or resizes (the user, 2026-12-28)

func stock_y() -> float:
	return mat.size.y - mat.hub_h - STOCK_UP - STOCK_H


## The room under the page.
func foot() -> float:
	return STOCK_UP + STOCK_H + 8 if at_station() else FOOT


## A station's row over the hub (the user, 2026-12-28): what's held in the middle, Back on its left in the
## shop's own screens, Continue on its right in the shop.
func shop_foot() -> void:
	var r := Rect2(5, stock_y(), mat.size.x - 10, STOCK_H)
	if from_shop():
		mat.body.add_child(_back(r.position))
	elif shopping():
		var go: Control = Tok.make("res://ui/pieces/pill_button.tscn")
		go.get_node("Text").text = "Continue"
		go.get_node("Text").add_theme_font_size_override("font_size", 13)
		go.position = Vector2(r.end.x - FOOT_W, r.position.y)
		go.size = Vector2(FOOT_W, STOCK_H)
		go.set_meta("cmp", "shop:continue")
		go.gui_input.connect(func(ev): if Tap.tap(ev) and not mat.playing and App.current:
			mat.choice = ""
			App.current.draft_flow.draft_skip())
		mat.body.add_child(go)
	mat.buttons.show_stock(r.grow_individual(-FOOT_W - 5, 0, -FOOT_W - 5, 0))


## Back to the shop. A pack is paid for: leaving its cards asks first.
func _back(at: Vector2) -> Control:
	var b: GlossButton = Tok.make("res://ui/pieces/gloss_button.tscn")
	b.text = "Back"
	b.emoji = "⬅️"
	b.font_size = 14
	b.position = at
	b.size = Vector2(FOOT_W, STOCK_H)
	b.set_meta("cmp", "shop:back")
	b.gui_input.connect(func(ev): if Tap.tap(ev) and not mat.playing and App.current:
		if Draft.phase(Game.state) in ["cards", "galactic"] or Game.state.draft.has("twin"):
			ConfirmDialog.ask(App.current, "Leave this pack without taking anything?", _to_shop)
		else:
			_to_shop())
	return b


func _to_shop() -> void:
	mat.choice = ""
	if selling():
		sale.clear()
		Game.draft_do(DraftPay.sell, [[]])
		App.current.draft_flow._draft_next()
	elif crafting():
		Game.draft_do(DraftShop.back)
		App.current.draft_flow._draft_next()
	else:
		App.current.draft_flow.draft_skip()


func crafting() -> bool:
	return Draft.phase(Game.state) == "craft" and _draft_cards()


func selling() -> bool:
	return Draft.phase(Game.state) == "sell" and _draft_cards()


const PASS_D := 58.0  # Pass, smaller than Take, on the mat's top-right corner


## "Your Item Card Deck" over the deck's list (the user, 2026-12-17); its height.
const DECK_HEAD := 28.0
static func deck_head(at: Vector2, w: float) -> Label:
	var l := Tok.label("Your Item Card Deck  %d" % Mat.deck_size(Game.state), 18, Color.WHITE, 900)
	l.add_theme_color_override("font_shadow_color", Color.BLACK)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = at
	l.size = Vector2(w, DECK_HEAD)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_meta("cmp", "deck:head")
	return l


## Under the choices' page: the suits, clear of the hub's raised buttons.
const FOOT := DisplayMatScreen.ROW + 30
var head_end := 0.0  # the station's header's foot
var list_top := 0.0  # the deck's list or Your Badges: under the header (selling: under the mat)
var list_end := 0.0  # their foot: the title over the choices


# ---- the choice and its tiles

func take_choice() -> void:
	if not chosen():
		if _short() and not mat.playing:
			mat.show_toast("Not enough elements for %s." % Data.t("BADGE_BY_ID").get(mat.choice, {"name": mat.choice if _part() else "this pack"}).name)
		elif _no_twin(mat.choice) and not mat.playing:
			mat.show_toast("That badge can't count twice.")
		elif swapping() and mat.choice != "" and not mat.playing:
			mat.show_toast("Tap one of your badges to replace.")
		elif shopping() and not mat.playing:
			mat.show_toast("Tap something to buy.")
		return
	if selling():
		_sell()
		return
	if crafting():
		_craft()
		return
	if Draft.phase(Game.state) != "cards":
		_chosen()
		return
	_take()


## A capstone takes 2 of the places, 2 cards wide as everywhere (the user, 2026-12-13).
static func _places(opt: Variant) -> int:
	return 2 if opt is String and Data.t("ITEM_TIER").get(opt) == "CAPSTONE" else 1


func _choice(page: Control) -> void:
	if selling():
		_sell_page(page)
		return
	if crafting():
		_craft_page(page)
		return
	if shopping():
		MatShop.fill(page, self)
		return
	shop_new = true
	var opts: Array = Game.state.draft.opts
	var places := 0
	for n in opts:
		places += _places(n)
	var cw := minf((page.size.y - 2 * DisplayMatScreen.CHOICE_GAP - 48) / mat.card_ratio,  # 48: room under 2 tall ones; 4 with Seed Tray: narrower
		(page.size.x - (places + 1) * DisplayMatScreen.CHOICE_GAP) / maxf(1, places))
	if Draft.phase(Game.state) == "pick":  # packs: 1.3x the cards inside (3 across), not the whole mat (the user, 2026-12-19)
		cw = minf(cw, 1.3 * (page.size.x - (DraftPacks.PACK + 1) * DisplayMatScreen.CHOICE_GAP) / DraftPacks.PACK)
	var x := (page.size.x - places * cw - (places - 1) * DisplayMatScreen.CHOICE_GAP) / 2
	if _jumped != opts:
		_jumped = opts.duplicate()
		_jumped_at = Time.get_ticks_msec() + 10000  # not yet: _jump() sets off
	var phase := Draft.phase(Game.state)
	for i in opts.size():
		var n: String = opts[i].name if phase == "pick" else opts[i]
		var sz := Vector2(cw * _places(n) + (_places(n) - 1) * DisplayMatScreen.CHOICE_GAP, cw * mat.card_ratio)
		var up: bool = phase == "cards" and Game.state.items.has(n)  # in the deck already: taken again, it's upgraded (the user, 2026-12-04)
		var card: Control = ItemCard.make(n, {"size": true, "wide": _places(n) == 2, "level": Draft.next_level(Game.state, n)}) if phase == "cards" 			else badge_tile(n, sz) if phase == "badges" else galactic_tile(n, sz) if phase == "galactic" else priced_pack(opts[i], sz)
		card.size = sz
		card.position = Vector2(x, (page.size.y - card.size.y) / 2)
		x += sz.x + DisplayMatScreen.CHOICE_GAP
		Juice._ignore_mouse(card)
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.set_meta("cmp", "choice:" + n)
		if up and not Draft.can_take(Game.state, n):  # gold already: only to look at
			maxed(card)
			page.add_child(card)
			_jump(card, i)
			continue
		card.gui_input.connect(func(ev): if Tap.tap(ev):  # taken by the hub's middle button only (the user, 2026-12-20: no tap again)
			mat.choice = n
			mat._redraw()
			if App.current:
				App.current.sync_hub())
		if up:
			card.opts.up = true
		if n == mat.choice:
			card.add_child(ring(card.size))
			card.move_child(card.get_child(-1), 0)  # under a pack's tier
		page.add_child(card)
		_jump(card, i)
	if phase == "cards" and opts.has(mat.choice):  # the picked card big, its components shown (the user, 2026-12-10)
		var at := DisplayMatScreen.find_cmp(page, "choice:" + mat.choice)
		var cap := _places(mat.choice) == 2
		var w := maxf(320, at.size.x * 1.1) if cap else minf(page.size.x * 0.5, 200.0)
		var slot: Vector2 = at.get_meta("slot")  # it may still be flying in
		var big := CardPop.side_card(mat.choice, w, false, 0.0, cap, Draft.next_level(Game.state, mat.choice))  # as it will be once taken
		var over := _head_rect(mat._qm.get_rect()).end.y + 10 if Game.state.draft.has("buyer") else 14.0  # under the beaten station's header, else on the screen
		var fit := (page.position.y + slot.y + at.size.y + 6 - over) / (big.size.y * big.scale.y)
		if fit < 1:
			big.scale *= fit
			w *= fit
		var h := big.size.y * big.scale.y
		var k := big.scale.x
		big.pivot_offset = Vector2(big.size.x / 2, big.size.y)  # grows from its foot
		big.position = Vector2(clampf(slot.x + at.size.x / 2 - w / 2, 4, page.size.x - w - 4), slot.y + at.size.y - h + 6) - big.pivot_offset * (1 - k)
		big.set_meta("cmp", "choice:big")
		Juice._ignore_mouse(big)
		big.mouse_filter = Control.MOUSE_FILTER_STOP
		page.add_child(big)
		if Juice.on():
			big.scale = Vector2.ONE * k * 0.7
			var grow := big.create_tween()
			grow.tween_property(big, "scale", Vector2.ONE * k, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			big.set_meta("grow", grow)


## The picked one's ring, round something this big.
static func ring(sz: Vector2) -> Panel:
	var r := Panel.new()
	r.add_theme_stylebox_override("panel", preload("res://ui/theme/styles/ring_picked.tres"))
	r.position = Vector2(-6, -6)
	r.size = sz + Vector2(12, 12)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_meta("ring", true)
	return r


## Gold already: greyed, ticked.
static func maxed(card: Control) -> void:
	var grey := Panel.new()
	grey.add_theme_stylebox_override("panel", Tok.box(Color(0.2, 0.22, 0.25, 0.6), 12))
	grey.size = card.size
	grey.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(grey)
	var t := Tok.tick(Color.WHITE, 30, Tok.OK)
	t.position = Vector2(card.size.x - 22, -8)
	card.add_child(t)


## In from the right, one after another (the user, 2026-12-13); a redraw on
## the way goes on from where it was.
const FLY := 0.45
const FLY_STEP := 0.1

func _jump(card: Control, i: int) -> void:
	var to := card.position
	card.set_meta("slot", to)
	var gone := (Time.get_ticks_msec() - _jumped_at) / 1000.0
	var wait := 0.1 + i * FLY_STEP
	if not Juice.on() or gone >= wait + FLY:
		return
	card.pivot_offset = card.size / 2
	card.position.x += mat.size.x
	card.rotation_degrees = 10
	var tw := card.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)  # no overshoot: from so far it would cross the next card
	tw.tween_property(card, "position", to, FLY).set_delay(wait)
	tw.tween_property(card, "rotation_degrees", 0.0, FLY).set_trans(Tween.TRANS_BACK).set_delay(wait)
	if gone > 0.05:
		tw.custom_step(gone)
		return
	tw.pause()  # from the first frame after the choices are built: building them ate the start of the flight
	for f in 2:
		await get_tree().process_frame
	if tw.is_valid():
		_jumped_at = Time.get_ticks_msec()
		tw.play()


## A card pack's wrapper, sealed at its ends.
static func pack_wrap(sz: Vector2) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	p.size = sz
	var art := TextureRect.new()  # the user's foil pack (2026-12-16): its window holds the icon, its band the name
	art.texture = preload("res://assets/ui/pack.webp")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.size = sz
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(art)
	return p


## A pack to buy: its tier, and its price down its other corner (what's short, faded).
static func priced_pack(o: Dictionary, sz: Vector2) -> Panel:
	var p := choice_tile(o, sz, DraftPacks.tier_of(Game.state, o))
	var need := DraftPay.pack_price(Game.state, o)
	var short := DraftPay.lacks(Game.state, need)
	var i := 0
	var px := minf(COST, sz.x * 0.32)  # a shop's small pack: clear of its name
	for su: String in need:
		for k in int(need[su]):
			var d := Tok.icon("suitdisc:" + su, px)
			d.position = Vector2(sz.x - px + 4, -8 + i * (px - 2))
			d.modulate.a = 0.35 if short.has(su) else 1.0
			d.set_meta("cmp", "pack:cost%d" % i)
			p.add_child(d)
			i += 1
	Juice._ignore_mouse(p)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	return p


## A pack (its icon, what's in it, its tier) or a station, the icon as big as it goes.
static func choice_tile(o: Variant, sz: Vector2, tier := 0) -> Panel:
	var pack: bool = o is Dictionary
	var kind: String = o.kind if pack else "station"
	var n: String = o.name if pack else o
	var p := pack_wrap(sz) if pack else Panel.new()
	if not pack:
		p.add_theme_stylebox_override("panel", Tok.box(Tok.station_color(n).darkened(0.25), 12, 4, Tok.GOLD, 5, 3))
	var seen: bool = pack and o.has("cards") and Draft.phase(Game.state) in ["pick", "shop"]  # Star Chart's (a starting pack holds its cards too)
	var px := minf(sz.x - 20, sz.y - (56 if kind == "suit" else 70) - (26 if seen else 0))
	if pack:  # inside the art's window (x 11-90 %, y 14-73 %)
		px = minf(sz.x * 0.66, sz.y * 0.52 - (26 if seen else 0))
	var ic := Tok.icon(Catalog.station(n).emoji if kind == "station" else "suitdisc:" + n if kind == "suit"
		else {"top": "⭐", "galactic": "🌌"}.get(kind, Data.t("ITEM_EMOJI").get(n, "")), px)
	ic.position = Vector2((sz.x - px) / 2, sz.y * 0.435 - px / 2 - (13 if seen else 0) if pack else 19)
	p.add_child(ic)
	var l := Tok.label({"station": Draft.short(n), "suit": n.capitalize(), "top": "Top Cards", "galactic": n}.get(kind, n if pack else "Contains
" + n), 14, Color.WHITE, 900)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", -5)
	l.position = Vector2(6, 19 + px)
	l.size = Vector2(sz.x - 12, sz.y - px - 19 - 6)
	if pack:  # on the art's band (y 77-83 %), spilling evenly over it; an item's pack: its name alone, one line (the user, 2026-12-20: "Contains" ran off the band)
		l.add_theme_font_size_override("font_size", 13)
		l.add_theme_constant_override("outline_size", 4)
		l.add_theme_color_override("font_outline_color", Color("#2a0f55"))
		l.position = Vector2(6, sz.y * 0.70)
		l.size = Vector2(sz.x - 12, sz.y * 0.20)
	p.add_child(l)
	if seen:  # Star Chart: what's inside, small along its foot
		var k: int = o.cards.size()
		var ipx := minf(26, (sz.x - 12) / k)
		for i in k:
			var ci := Tok.icon(Data.t("ITEM_EMOJI")[o.cards[i]], ipx)
			ci.position = Vector2((sz.x - k * ipx) / 2 + i * ipx, sz.y * 0.73 - ipx - 4)
			p.add_child(ci)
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
	var name := Tok.label(g.name, Tok.fit_px(g.name, Tok.font(900), 15, sz.x - 16), Tok.GLOW, 900)
	Tok.centre_name(name, sz.x, 16 + px, 20)
	p.add_child(name)
	p.add_child(effect_text(g.text, Rect2(4, 38 + px, sz.x - 8, sz.y - px - 42)))
	return p


## A badge's or galactic effect's text in box: the size they share, or smaller till it fits (the user, 2026-12-16).
## most: at most this size (Your Badges: the offer's, _offer_px).
static func effect_text(text: String, box: Rect2, most := 0, ink := Color.WHITE) -> RichTextLabel:
	var common := EffectText.common_px(box.size.x, box.size.y)
	var px := EffectText.fit_px(text, box.size.x, box.size.y, mini(common, most) if most > 0 else common)
	var t := Tok.label(text, px, ink, 700)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_theme_constant_override("line_spacing", EffectText.LINE)
	t.position = box.position
	t.size = box.size
	var r := EffectText.of(t)
	r.set_meta("cmp", "effect:text")
	return r


const COST := 34.0  # an element of a price
const NAME_H := 16.0  # a badge on offer's name under it

## A badge on offer (the user, 2026-12-16): just the badge, its price down its top-right
## corner (those short faded); under it what it does, light on its own dark panel.
static func badge_tile(id: String, sz: Vector2) -> Panel:
	var row: Dictionary = Data.t("BADGE_BY_ID")[id]
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var px := minf(sz.x - 8, sz.y * 0.5)
	var b := BadgeView.make(id, px)
	b.position = Vector2((sz.x - px) / 2, 0)
	p.add_child(b)
	var short := DraftPay.short_suits(Game.state, id)
	if _no_twin(id):
		p.modulate = Color(0.55, 0.55, 0.55)
	for i in (0 if Game.state.draft.get("freeBadge") else row.cost.size()):  # a Comet's, Collapse's: free
		var su := Tok.icon("suitdisc:" + row.cost[i], COST)
		su.position = Vector2(minf(b.position.x + px - COST * 0.6, sz.x - COST + 4), i * (COST - 2))
		su.modulate.a = 0.35 if short.has(row.cost[i]) else 1.0
		su.set_meta("cmp", "badge:cost%d" % i)
		p.add_child(su)
	var nm := Tok.label(row.name, 11, Color.BLACK, 800)  # its name, as under Your Badges (_swap_row), black on the parchment (the user, 2026-12-18)
	Tok.centre_name(nm, sz.x, px + 1, NAME_H)
	nm.set_meta("cmp", "badge:name")
	p.add_child(nm)
	var back := text_back(Rect2(0, px + NAME_H + 3, sz.x, sz.y - px - NAME_H - 3))
	p.add_child(back)
	var box := back.get_rect().grow_individual(-5, -4, -5, -4)
	_offer_px = EffectText.common_px(box.size.x, box.size.y)
	p.add_child(centred(effect_text(row.text, box)))
	return p


## A badge's text's own background: dark on the mat and on the page alike.
static func text_back(r: Rect2) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", Tok.box(Color("#0b1d27"), 8))
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func centred(t: RichTextLabel) -> RichTextLabel:
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return t


static var _offer_px := 0  # the badges on offer's text size: Your Badges' under them no bigger (the user, 2026-12-18)


# ---- taking it

## The picked pack opens, its cards in its place; a badge or an effect is taken.
func _chosen() -> void:
	var n := mat.choice
	if Draft.phase(Game.state) in ["pick", "shop"]:
		if price().has(DraftPay.ANY) and _payers() > 1 and App.current:
			var d := CapConfirm.show_price(App.current, price(), "Buy" if _part() else "Open")
			d.pressed.connect(func(b): if b == "Activate" and mat.choice == n:
				d.close()
				_buy(n, DraftPay.counted(d.mix)))
			return
		_buy(n)
		return
	mat.choice = ""
	if Draft.phase(Game.state) == "galactic":  # done, or its cards to pick
		var free: bool = int(Data.t("GALACTIC_BY_ID")[n].cards) == 0 and App.current != null
		var reveal: GalacticReveal = GalacticReveal.open_free(App.current, n) if free else null  # the card-less: shown (the user, 2026-12-17)
		if not Game.draft_do(DraftGalactic.choose_galactic, [n]):
			if reveal:
				reveal.queue_free()
			return
		if reveal:
			reveal.play_free()
			await reveal.done
		if not App.current:
			return
		if Game.state.draft.has("cosmic"):  # its cards picked (or fewer): on (it stopped on the mat, the user 2026-12-16)
			var run := Game.state
			CardPick.show_on(App.current, "", "cosmic").tree_exited.connect(func():
				if is_same(Game.state, run) and App.current:
					App.current.draft_flow._draft_next(), CONNECT_DEFERRED)
		elif Draft.phase(Game.state) in ["ready", "map"]:
			App.current.draft_flow._draft_next()
		return
	var out := mat.swap_out
	mat.swap_out = ""
	var fly: Control = null
	if not Badges.has(Game.state, n):  # a new one (take_choice checked it can be had): it lands first
		mat.playing = true
		fly = await _badge_flies(n, out)
		if not is_instance_valid(mat):
			return
		mat.playing = false
	Game.draft_do(DraftStations.choose_badge, [n, out])  # then back to the shop; a Comet's from a challenge's pack: on
	if fly:
		fly.queue_free()
	if Draft.phase(Game.state) in ["ready", "map"] and App.current:
		App.current.draft_flow._draft_next()


func _buy(n: String, mix := {}) -> void:
	var part := _part()
	mat.choice = ""
	Sfx.play("coin")
	if part:
		var ic: Control = DisplayMatScreen.find_cmp(mat.page, "shelf:icon:" + n)
		var fly: Control = null
		if ic and App.current and Juice.on():  # off the shelf into the deck
			fly = Tok.icon(Data.t("ITEM_EMOJI")[n], ic.size.x)
			fly.set_meta("flying", true)  # not a window (App.window_open)
			App.current.add_child(fly)
			fly.global_position = ic.global_position
			Juice._ignore_mouse(fly)
		Game.draft_do(DraftShop.buy_part, [n, mix])
		if fly:
			Juice.to_inventory([fly], fly.queue_free)
		if App.current:
			App.current.sync_hub()
		return
	Game.draft_do(DraftPacks.choose_pack, [n, mix])


## How many kinds of element could pay for a pack of any colour: the colours held, and a "?".
static func _payers() -> int:
	var s := Game.state
	return Data.t("ELEMENT_SUIT_LABEL").keys().filter(func(su): return DraftPay.held(s, su) > 0).size() + (1 if int(Util.get_or(s, "emptyElements", 0)) > 0 else 0)


## The badge taken flies into Your Badges: the first empty place, or onto the one it replaces,
## knocking it out (the user, 2026-12-18), before the screen moves on. Returns it, landed (the caller frees it).
func _badge_flies(id: String, out: String) -> Control:
	var tile := DisplayMatScreen.find_cmp(mat.page, "choice:" + id) if is_instance_valid(mat.page) else null
	if tile == null or not App.current or not Juice.on():
		return null
	var b: Control = tile.get_child(0)
	var fly := BadgeView.make(id, b.size.x)
	App.current.add_child(fly)
	fly.global_position = b.global_position
	fly.pivot_offset = Vector2.ZERO
	Juice._ignore_mouse(fly)
	var gone := DisplayMatScreen.find_cmp(mat.body, "swap:" + out) if out != "" else null
	var spot := gone if gone else DisplayMatScreen.find_cmp(mat.body, "swap:empty")
	if spot == null:
		fly.queue_free()
		return null
	var tw := fly.create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(fly, "global_position", spot.global_position, 0.45)
	tw.tween_property(fly, "scale", Vector2.ONE * SWAP_PX / fly.size.x, 0.45)
	if gone:  # hit as it lands: spun off, up and out
		gone.pivot_offset = gone.size / 2
		var k := tw.chain().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		k.tween_callback(Sfx.play.bind("pop_in"))
		k.tween_property(gone, "position", gone.position + Vector2(70, -90), 0.35)
		k.tween_property(gone, "rotation", 1.4, 0.35)
		k.tween_property(gone, "modulate:a", 0.0, 0.35)
	Sfx.play("pick")
	await tw.finished
	return fly


# ---- selling

## The station buying, and beside it what the picked cards pay.
func _sell_page(page: Control) -> void:
	sale = sale.filter(func(n): return Game.state.items.has(n))
	_tally = Control.new()  # the whole page: no station card (the user, 2026-12-17)
	_tally.size = page.size
	_tally.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tally.set_meta("cmp", "sell:tally")
	page.add_child(_tally)
	_pays(DraftPay.sale(Game.state, sale))


## "Sell Items" in a band, the 4 colours on its foot (the user, 2026-12-18); under it on
## the left the station's display of 4 squares (DraftPay.SELL_ROOM), the picked cards
## filling it (tier 1 one square, the rest a column; picture and icons, a tap: back),
## on the right a darker "Payout" box with the elements they pay ({suit: n}, "any").
var _discs: Array = []
var _payout: Control  # its box: bounces when the sale is made
func _pays(of: Dictionary) -> void:
	for c in _tally.get_children():
		_tally.remove_child(c)
		c.queue_free()
	_discs.clear()
	const GAP := 12.0
	const BAND := 34.0
	const SUIT := 24.0
	var w := _tally.size.x - 2 * GAP
	var band := MatShop.band("Sell Items", w, BAND, BAND - SUIT / 2 + 4)
	band.position = Vector2(GAP, 8)
	band.set_meta("cmp", "sell:head")
	_tally.add_child(band)
	var suits: Array = Data.t("ELEMENT_SUIT_LABEL").keys()
	for i in suits.size():  # over the band's bottom border
		var ic := Tok.icon("suitdisc:" + suits[i], SUIT)
		ic.position = Vector2(_tally.size.x / 2 + (i - suits.size() / 2.0) * (SUIT + 4) + 2, band.position.y + BAND - SUIT / 2)
		_tally.add_child(ic)
	var top := band.position.y + BAND + SUIT / 2 + 6
	var foot := _tally.size.y - RoundButton.D / 2 - 6  # the round button on the page's foot
	var h := foot - top
	var col := minf(h * 0.72, (w - GAP) * 0.3)  # a card's width; a column is a card's height
	var cols := 2
	for c in cols:
		_tally.add_child(DisplayMatScreen.dashed(Rect2(GAP + c * (col + 6), top, col, h), 10))
	var half := (h - 6) / 2
	var used := [0, 0]  # each column's squares
	for n in sale:
		var big := DraftPay.sell_room(n) == 2
		var c := used.find(1) if not big and used.has(1) else used.find(0)
		if c < 0:
			continue
		var card := ItemCard.make(n, {"mini": true, "in_grid": false})
		card.size = Vector2(col, h if big else half)
		card.position = Vector2(GAP + c * (col + 6), top + (half + 6 if used[c] == 1 else 0.0))
		used[c] += 2 if big else 1
		card.set_meta("cmp", "sell:card:" + n)
		Juice._ignore_mouse(card)
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.gui_input.connect(func(ev): if Tap.tap(ev):
			pick_sale(n))
		_tally.add_child(card)
		var pts := card.get_node_or_null("Badge")  # no points here: what it pays is on the right
		if pts:
			pts.visible = false
	var bx := GAP + cols * (col + 6)
	var box := Panel.new()
	_payout = box
	box.add_theme_stylebox_override("panel", Tok.box(Color(0, 0, 0, 0.18), 10))
	box.position = Vector2(bx, top)
	box.size = Vector2(GAP + w - bx, h)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tally.add_child(box)
	var pl := Tok.label("Payout", 14, Tok.CARD_INK, 900)
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pl.size = Vector2(box.size.x, 22)
	pl.position.y = 4
	box.add_child(pl)
	var keys: Array = (suits + ["any"]).filter(func(k): return of.has(k))
	var per := 2 if keys.size() > 2 else 1  # a column, or two
	var px := minf(Tok.up(1.35) * 46, minf((box.size.x - GAP) / per - GAP, (h - 30) / ceilf(keys.size() / float(per)) - 6))
	for i in keys.size():  # none (tier 1 cards, not its own): for nothing
		var d := DraftBoard.element_disc(keys[i], int(of[keys[i]]), px)
		var in_row := mini(per, keys.size() - i / per * per)
		var rows := ceili(keys.size() / float(per))
		d.position = box.position + Vector2((box.size.x - in_row * (px + GAP) + GAP) / 2 + i % per * (px + GAP), 26 + (h - 30 - rows * (px + 6) + 6) / 2 + i / per * (px + 6))
		d.set_meta("cmp", "sell:" + keys[i])
		_tally.add_child(d)
		_discs.append(d)


## A row of the deck's list tapped: on or off.
func pick_sale(n: String) -> void:
	if mat.playing:
		return
	if not DraftPay.sellable(Game.state, n):
		mat.show_toast("Your capstone can't be sold.")
		return
	if n in sale:
		sale.erase(n)
		Sfx.play("unpick")
	elif sale.size() >= DraftPay.most_sold(Game.state):
		mat.show_toast("Your deck keeps at least %d cards." % DraftPay.LEAST)
		return
	elif not DraftPay.sale_fits(sale + [n]):
		mat.show_toast("The display holds %d squares." % DraftPay.SELL_ROOM)
		return
	else:
		sale.append(n)
		Sfx.play("pick")
	mat._redraw()
	if App.current:
		App.current.sync_hub()


## Sold: the rows go, the dice turn into their elements, which fly to the
## Inventory; then on. None picked: just on.
func _sell() -> void:
	var names := sale.duplicate()
	sale.clear()
	mat.playing = true  # stays as it is till the next challenge's curtain
	if Juice.on() and not names.is_empty():  # seen to go, paid or not: the cards shrink away, the Payout bounces (the user, 2026-12-20)
		Sfx.play("unpick")
		for n in names:
			var gone: Array = [mat.inv_cards.get(n)] + _tally.get_children().filter(func(c): return c.get_meta("cmp", "") == "sell:card:" + n)
			for c in gone:
				if c is Control and is_instance_valid(c):
					c.pivot_offset = c.size / 2
					var tw: Tween = c.create_tween().set_parallel()
					tw.tween_property(c, "scale", Vector2.ONE * 0.2, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
					tw.tween_property(c, "modulate:a", 0.0, 0.3)
		MatCount.bounce(_payout, 1.15)
		create_tween().tween_callback(_sold.bind(names)).set_delay(0.45)
		return
	_sold(names)


## The sale made, the elements paid (if any).
func _sold(names: Array) -> void:
	var got: Array = Game.draft_do(DraftPay.sell, [names])
	if got.is_empty():
		App.current.draft_flow._draft_next()
		return
	Juice.buzz()
	Sfx.play("coin")
	_deck_list(mat._scroll.position.y)
	var of := {}
	for g in got:
		of[g.sym] = of.get(g.sym, 0) + 1
	_pays(of)
	var fly := _discs.duplicate()
	for d: Control in fly:
		d.reparent(App.current)  # over the hub
		d.set_meta("flying", true)  # not a window (App.window_open)
		Juice.pop_in(d)
	var tw := create_tween()
	tw.tween_interval(0.9 if Juice.on() else 0.0)  # seen first
	tw.tween_callback(Juice.to_inventory.bind(fly, func():
		for d in fly:
			d.queue_free()
		App.current.draft_flow._draft_next()))


# ---- crafting

const CRAFT_GAP := 12.0
const ARROW := 34.0

## The picked item's trade: its parts on the left, an arrow, the item as it will be. The first of the list to begin with.
func _craft_page(page: Control) -> void:
	var all := DraftShop.craftable(Game.state)
	if not mat.choice in all:
		mat.choice = all[0]
	const BAND := 34.0
	var w := page.size.x - 2 * CRAFT_GAP
	var band := MatShop.band("Craft", w, BAND)
	band.position = Vector2(CRAFT_GAP, 8)
	page.add_child(band)
	var top := 8 + BAND + 12
	var h := page.size.y - top - 14
	var iw := minf(h / mat.card_ratio, w * 0.4)
	var parts := Mat.direct_items(Catalog.mat_card(mat.choice))
	var rows := 1 if parts.size() <= 2 else 2
	var cols := ceili(parts.size() / float(rows))
	var room := w - iw - ARROW - 16
	var pw := minf((room - (cols - 1) * 6) / cols, ((h - (rows - 1) * 6) / rows) / (mat.card_ratio if rows == 1 else 1.0))
	var ph := minf(pw * mat.card_ratio, (h - (rows - 1) * 6) / rows)
	var left := CRAFT_GAP + (room - cols * pw - (cols - 1) * 6) / 2
	for i in parts.size():
		var in_row := mini(cols, parts.size() - i / cols * cols)
		var c := ItemCard.make(parts[i], {"mini": true, "in_grid": false})
		c.size = Vector2(pw, ph)
		c.position = Vector2(left + (cols - in_row) * (pw + 6) / 2 + i % cols * (pw + 6), top + (h - rows * ph - (rows - 1) * 6) / 2 + i / cols * (ph + 6))
		c.set_meta("cmp", "craft:part:" + parts[i])
		Juice._ignore_mouse(c)
		page.add_child(c)
		var pts := c.get_node_or_null("Badge")
		if pts:
			pts.visible = false
	var arrow := Tok.icon("⬅️", ARROW)
	arrow.flip_h = true
	arrow.position = Vector2(CRAFT_GAP + room + 8, top + (h - ARROW) / 2)
	page.add_child(arrow)
	var item := ItemCard.make(mat.choice, {"size": true, "level": Draft.next_level(Game.state, mat.choice), "up": Game.state.items.has(mat.choice)})
	item.size = Vector2(iw, minf(h, iw * mat.card_ratio))
	item.position = Vector2(CRAFT_GAP + w - iw, top + (h - item.size.y) / 2)
	item.set_meta("cmp", "craft:item")
	Juice._ignore_mouse(item)
	page.add_child(item)


## A row of the list tapped: its trade shown.
func pick_craft(n: String) -> void:
	if mat.playing or mat.choice == n:
		return
	mat.choice = n
	Sfx.play("pick")
	mat._redraw()
	if App.current:
		App.current.sync_hub()


## The parts fly into the item, which bounces and goes to the deck; then the next, or the shop.
func _craft() -> void:
	var n := mat.choice
	var s := Game.state
	var item := DisplayMatScreen.find_cmp(mat.page, "craft:item")
	if Juice.on() and item:
		mat.playing = true
		Sfx.play("unpick")
		var tw := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		for p in Mat.direct_items(Catalog.mat_card(n)):
			var c := DisplayMatScreen.find_cmp(mat.page, "craft:part:" + p)
			c.pivot_offset = c.size / 2
			tw.tween_property(c, "position", item.position + (item.size - c.size) / 2, 0.35)
			tw.tween_property(c, "scale", Vector2.ONE * 0.2, 0.35)
		await tw.finished
		if not is_instance_valid(item) or not is_same(Game.state, s):
			return
		Juice.buzz()
		Sfx.play("stamp")
		MatCount.bounce(item, 1.15)
		await get_tree().create_timer(0.35, false).timeout
		if not is_instance_valid(item) or not is_same(Game.state, s):
			return
		item.reparent(App.current)
		item.set_meta("flying", true)  # not a window (App.window_open)
		Juice.to_inventory([item], item.queue_free)
		mat.playing = false
	mat.choice = ""
	Game.draft_do(DraftShop.craft, [n])
	if App.current:
		App.current.sync_hub()


# ---- the spotlight, the action button, the swap row

## While they choose (the user, 2026-12-03): all but the mat
## dark, a gold glow round the mat, the title over it. Taps go through: the
## deck below can still be looked through.
func _spotlight(page: Control) -> Control:
	var spot := Control.new()
	spot.size = Vector2(mat.size.x, mat.size.y - mat.hub_h)
	spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spot.set_meta("cmp", "choice:spot")
	var r := page.get_rect()
	r.position.y = mat.page_y  # where it lands: while it slides (_slide_page) it still sits where it was
	var phase := Draft.phase(Game.state)
	var glow := Tok.box(Color.TRANSPARENT, 14, 4, Tok.GLOW, 12, 0, Color(Tok.GOLD_BRIGHT, 0.6))
	glow.draw_center = false  # round the mat, not over it
	spot.draw.connect(func():
		var dark := Color(4 / 255.0, 6 / 255.0, 10 / 255.0, 0.65)
		spot.draw_rect(Rect2(0, 0, mat.size.x, head_end), dark)  # the deck's list under it stays lit
		spot.draw_style_box(glow, r.grow(4)))
	var t := Tok.label({"pick": "", "badges": "Count Twice!" if Game.state.draft.has("twin") else "Choose a Badge!", "galactic": "Galactic Pack!", "cards": "Choose 1 of %d Cards!" % Game.state.draft.opts.size(), "sell": "", "craft": "", "shop": ""}[phase], 26, Tok.GLOW, 900)  # sell: no title, the mat has "Sell Items" (the user, 2026-12-19)
	t.add_theme_color_override("font_shadow_color", Color.BLACK)
	t.add_theme_constant_override("shadow_offset_y", 3)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.position = Vector2(0, r.position.y - 46)
	t.size = Vector2(mat.size.x, 36)
	t.set_meta("cmp", "choice:title")
	if phase == "pick":
		if Game.state.draft.opts.any(func(p): return p.has("tier")):  # a tier I one among them (DraftPacks._payable)
			t.text = "Choose a Pack!"
		else:
			TierNumeral.in_title(t, "Choose a Tier", Draft.stage(Game.state), "Pack!")
	t.visible = not phase in ["sell", "craft"] and not (phase == "cards" and Game.state.draft.opts.has(mat.choice))  # the picked card, big, would cover half of it
	spot.add_child(t)
	mat.body.add_child(spot)
	mat.body.move_child(spot, page.get_index())  # behind the mat
	_action(r)
	if Juice.on() and Time.get_ticks_msec() - _jumped_at < 100:
		spot.modulate.a = 0
		spot.create_tween().tween_property(spot, "modulate:a", 1.0, 0.3)
	return spot


## No Take button: the hub's middle button takes it (no tap again: the user, 2026-12-20), and sells (Sell, Done: the page at the foot, its own button would sit on the hub's).
## Reroll on the top-left corner for cards (the user, 2026-12-19). Pass is its own button on the mat's
## top-right corner (the user, 2026-12-18).
func _action(r: Rect2) -> void:
	var phase := Draft.phase(Game.state)
	if phase in ["pick", "galactic", "badges", "cards"]:
		var pass_b := RoundButton.make("Pass", Color("#3fb46c"), PASS_D)
		pass_b.add_theme_font_size_override("font_size", 14)
		pass_b.position = Vector2(r.end.x - PASS_D - 4, r.position.y - PASS_D / 2)  # over the station's header too (_draw_choosing)
		pass_b.set_meta("cmp", "choice:pass")
		pass_b.pressed.connect(func():
			if not mat.playing and App.current:
				mat.choice = ""
				App.current.draft_flow.draft_skip())
		mat.body.add_child(pass_b)
	if phase != "cards" or Game.state.draft.get("rerolled"):
		return
	var need := DraftPacks.reroll_price(Game.state)  # beside it, other cards for one ? element (the user, 2026-12-18)
	var re := OrderInfo.reroll_button()
	re.set_meta("cmp", "choice:reroll")
	re.modulate.a = 1.0 if not need.is_empty() else 0.45
	re.position = Vector2(r.position.x + 4, r.position.y - re.size.y / 2)  # the top-left corner, opposite Pass (the user, 2026-12-19)
	re.pressed.connect(func():
		if mat.playing:
			return
		if need.is_empty():
			mat.show_toast("No ? element to reroll.")
			return
		mat.choice = ""
		Game.draft_do(DraftPacks.reroll))
	mat.body.add_child(re)
	var ic := LockInReward.unknown_square(COST)
	ic.position = Vector2(re.position.x + re.size.x + 6, re.position.y + (re.size.y - COST) / 2)  # its price beside it
	ic.modulate.a = re.modulate.a
	ic.set_meta("cmp", "reroll:cost0")
	mat.body.add_child(ic)


const SWAP_PX := 64.0

## Under a badge choice (the user, 2026-12-18: always, was with 4 held): "Your Badges 2/4", the ones held
## and an empty place for each still free; full, a tap marks the one the new badge replaces (red, an X);
## under each its name and what it does (the user, 2026-12-17).
func _swap_row(y: float) -> void:
	var held := Badges.held(Game.state)
	var room := maxi(Badges.room(Game.state), held.size())
	var head := deck_head(Vector2(0, y), mat.size.x)
	head.text = "Your Badges  %d/%d" % [held.size(), Badges.room(Game.state)]
	var replace := swapping() and mat.choice != "" and mat.swap_out == ""  # a new one picked, no room: which goes?
	if replace:
		head.text = "Tap a Badge to Replace"
		head.add_theme_color_override("font_color", Tok.GLOW)
	head.set_meta("cmp", "badges:head")
	mat.body.add_child(head)
	y += DECK_HEAD
	var gap := 8.0
	var cw := (mat.size.x - 16 - (room - 1) * gap) / room
	var x := 8.0
	var text_y := y + 6 + SWAP_PX + 32
	var text_h := minf(150.0, list_end - text_y)
	var fit_h := 0.0  # the frames fit the longest text (the user, 2026-12-18), all the same height
	for id: String in held:
		var tx: String = Data.t("BADGE_BY_ID")[id].text
		var common := EffectText.common_px(cw - 8, text_h - 6)
		var px := EffectText.fit_px(tx, cw - 8, text_h - 6, mini(common, _offer_px) if _offer_px > 0 else common)
		fit_h = maxf(fit_h, EffectText.text_h(tx, cw - 8, px) + 10)
	text_h = minf(text_h, fit_h)
	if swapping() and mat.choice != "":  # the badges to choose from, framed as the page of new ones is
		_replace_frame(Rect2(3, y - DECK_HEAD - 2, mat.size.x - 6, text_y + text_h + 6 - (y - DECK_HEAD - 2)), replace)
	for i in room - held.size():  # room for more: an empty place
		var empty := DisplayMatScreen.dashed(Rect2(8 + (held.size() + i) * (cw + gap) + (cw - SWAP_PX) / 2, y + 6, SWAP_PX, SWAP_PX), SWAP_PX * 0.25)
		if i == 0:
			empty.set_meta("cmp", "swap:empty")  # where a new badge lands (_badge_flies)
		mat.body.add_child(empty)
	for id: String in held:
		if text_h > 30:
			mat.body.add_child(text_back(Rect2(x, text_y, cw, text_h)))
			var t := centred(effect_text(Data.t("BADGE_BY_ID")[id].text, Rect2(x + 4, text_y + 3, cw - 8, text_h - 6), _offer_px))
			Juice._ignore_mouse(t)
			t.set_meta("cmp", "swap:text:" + id)
			mat.body.add_child(t)
		var b := BadgeView.make(id, SWAP_PX)
		b.position = Vector2(x + (cw - SWAP_PX) / 2, y + 6)
		b.set_meta("cmp", "swap:" + id)
		Juice._ignore_mouse(b)
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		b.gui_input.connect(func(ev): if Tap.tap(ev) and not mat.playing and swapping():  # full: the one to replace
			mat.swap_out = "" if mat.swap_out == id else id
			mat._redraw()
			if App.current:
				App.current.sync_hub())
		if mat.swap_out == id:
			b.modulate = Color(1, 0.55, 0.55)
			var out := TextureRect.new()
			out.texture = MatButtons.CLOSE
			out.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			out.size = Vector2.ONE * SWAP_PX * 0.45
			out.position = Vector2(SWAP_PX * 0.6, -SWAP_PX * 0.05)
			b.add_child(out)
		mat.body.add_child(b)
		var nm := Tok.label(Data.t("BADGE_BY_ID")[id].name, 11, Tok.GLOW, 800)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nm.position = Vector2(x, y + 6 + SWAP_PX + 2)
		nm.size = Vector2(cw, 30)
		mat.body.add_child(nm)
		x += cw + gap


## The gold frame round Your Badges, pulsing till one is tapped.
func _replace_frame(r: Rect2, pulse: bool) -> void:
	var f := Panel.new()
	var glow := Tok.box(Color.TRANSPARENT, 14, 4, Tok.GLOW, 12, 0, Color(Tok.GOLD_BRIGHT, 0.6))
	glow.draw_center = false  # round them, not over them
	f.add_theme_stylebox_override("panel", glow)
	f.position = r.position
	f.size = r.size
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.set_meta("cmp", "swap:frame")
	mat.body.add_child(f)
	mat.body.move_child(f, DisplayMatScreen.find_cmp(mat.body, "badges:head").get_index())  # behind them all
	if pulse and Juice.on():
		var tw := f.create_tween().set_loops(4)
		tw.tween_property(f, "modulate:a", 0.35, 0.35)
		tw.tween_property(f, "modulate:a", 1.0, 0.35)


# ---- the deck's list

## The deck under them, as rows: the capstone, then by points, lowest first (the user, 2026-12-03).
static func deck_cards() -> Array:
	var out: Array = Game.state.items.map(func(n): return Mat.card(Game.state, n)).filter(func(c): return c != null)
	return Util.stable_sort(out, func(a, b): return int(Mat.is_capstone(b)) - int(Mat.is_capstone(a)) if Mat.is_capstone(a) != Mat.is_capstone(b) else a.points - b.points if b.points != a.points else a.name.nocasecmp_to(b.name))


func _deck_list(y: float) -> void:
	mat.selected = ""
	mat._scroll.position = Vector2(0, y)
	mat._scroll.size = Vector2(mat.size.x, list_end - y)
	var makes := DraftShop.craftable(Game.state) if crafting() else []
	var key := "deck|%d|%d|%s|%s" % [Game.state.items.size(), int(mat.size.x), Game.state.get("ups"), makes]
	if key == mat.inv_key:
		_lit_rows()
		return
	var inv := makes.map(func(n): return Mat.card(Game.state, n)) if crafting() else deck_cards()
	if mat.inv_key.begins_with("deck|") and mat.inv_key.get_slice("|", 2) == key.get_slice("|", 2):  # a card taken or upgraded: the other rows stay
		var looks := inv.map(func(c): return MatInventory.look(c.name))
		var kept := {}
		for row: Control in mat.inv_cards.values():
			if row.get_meta("look") in looks:
				kept[row.get_meta("look")] = row
			else:
				row.queue_free()
		mat.inv_cards.clear()
		mat.inv_ring.queue_free()
		mat.inventory._inv_list(mat._scroll.get_child(0), inv, 18, mat.size.x - 36, 8, mat.size.x, kept)
		mat.inventory.flush()
	else:
		for c in mat._scroll.get_children():
			mat._scroll.remove_child(c)
			c.queue_free()
		mat.inv_cards.clear()
		var list := Control.new()
		list.mouse_filter = Control.MOUSE_FILTER_PASS
		mat._scroll.add_child(mat.inventory._inv_list(list, inv, 18, mat.size.x - 36, 8, mat.size.x))
	mat.inv_key = key
	_lit_rows()


## A pack picked (the user, 2026-12-10): the deck's cards with its icon lit, the rest dimmed.
func _lit_rows() -> void:
	for n in mat.inv_cards:
		_lit_row(n)


func _lit_row(n: String) -> void:
	if selling():
		_ring_row(mat.inv_cards[n], n in sale)
		return
	if crafting():
		_ring_row(mat.inv_cards[n], n == mat.choice)
		return
	var pack = null
	if Draft.phase(Game.state) == "pick":
		for o in Game.state.draft.opts:
			if o.name == mat.choice and o.kind in ["suit", "station", "item"]:
				pack = o
	var row: Control = mat.inv_cards[n]
	var on: bool = pack != null and DraftPacks.matches(n, pack)
	row.modulate = Color.WHITE  # none faded: the matching ones ringed (the user, 2026-12-17)
	_ring_row(row, on)
	for g in row.find_children("*", "Panel", true, false):
		if g.get_meta("cmp", "") == "glow":
			mat.glows.erase(g)
			g.get_parent().remove_child(g)
			g.queue_free()
	var keys := _related(mat.choice)
	if keys.is_empty():
		return
	for part: Control in row.find_children("*", "Control", true, false):
		if keys.has(part.get_meta("glow", "")):
			mat.hand._glow(part)


## A card picked on offer (the user, 2026-12-18): what lights in the deck's rows,
## the card itself (in a recipe, or its own row), its stations and its colours.
func _related(n: String) -> Dictionary:
	if Draft.phase(Game.state) != "cards" or not Game.state.draft.opts.has(n):
		return {}
	var c = Mat.card(Game.state, n)
	if c == null:
		return {}
	var keys := {"component:" + n: true}
	for st in c.stations:
		keys["station:" + st] = true
	for su in c.pips:
		keys["suit:" + su] = true
	return keys


func _ring_row(row: Control, on: bool) -> void:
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
func _take() -> void:
	if mat.playing:  # a second tap on Add
		return
	var n := mat.choice
	mat.choice = ""
	var card := DisplayMatScreen.find_cmp(mat.page, "choice:" + n)
	mat.playing = true  # stays as it is till the next challenge's curtain
	Sfx.play("pick")
	if card == null or not Game.draft_do(DraftPacks.choose_card, [n]):
		mat.playing = false
		return
	var fly: Control = DisplayMatScreen.find_cmp(mat.body, "choice:big")  # the big card itself shrinks into the deck (the user, 2026-12-13)
	if fly:
		if fly.has_meta("grow"):
			fly.get_meta("grow").kill()
		var at := fly.get_global_rect().position - mat.global_position
		fly.reparent(mat, false)
		fly.pivot_offset = Vector2.ZERO
		fly.position = at
	else:  # a capstone, a Galactic card: none shown big
		fly = ItemCard.make(n, {"size": true})
		fly.size = card.size
		fly.position = card.global_position - mat.global_position
		Juice._ignore_mouse(fly)
		mat.add_child(fly)
	card.modulate.a = 0
	var from := mat._scroll.scroll_vertical
	_deck_list(mat._scroll.position.y)
	mat.inventory.flush()  # its row may be far down
	var row: Control = mat.inv_cards.get(n)
	if row == null:  # not a card of the list's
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
	tw.tween_property(fly, "scale", Vector2.ONE * row.size.y / fly.size.y, t)  # onto the row's picture
	tw.tween_property(fly, "modulate:a", 0.0, t * 0.3).set_delay(t * 0.7)  # turning into its small card as it lands
	tw.tween_property(row, "modulate:a", 1.0, t * 0.25).set_delay(t * 0.65)
	var spot := DisplayMatScreen.find_cmp(mat.body, "choice:spot")
	if spot:
		tw.tween_property(spot, "modulate:a", 0.0, t * 0.6)
	tw.chain().tween_callback(func():
		fly.queue_free()
		if is_instance_valid(row):
			row.modulate.a = 1)
