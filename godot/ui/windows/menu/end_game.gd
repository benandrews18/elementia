## The end of a run, every mode: one
## parchment window, the title on its banner; on top a race's VS line, Draft &
## Craft's capstone or a mission's stars; the run's BEST DISPLAY; the icon row
## (capstones made, badges or the mission's goal); the stats (a small label over
## a big number, Quarks the one in purple; CARDS and the ghost's score open the
## decks); the trophies won; the buttons: the round Collection, brown, green.
## Also the Run Complete moment at turn 24 (Continue in Overtime). The cards deal
## in, the Quarks count up and the badges pop: nothing waits for it.
class_name EndGame
extends Control

const INK := Color("#3b2412")
const NOTE := Color("#7a5a3a")
const LINE := Color("#c9a24a")
const MAT := Color("#cda874")  # the Display Mat's tan felt (the user, 2026-12-19; was the dark cloth)
const QUARK := Color("#7b3fc4")  # the Quarks number: the one coloured stat
const CARD_MAX := 80.0  # a display card's width at most: the window keeps its margin
const BOOK := 52.0

const SCENE := "res://ui/windows/menu/end_game.tscn"
const DECK_LIST := "res://ui/windows/menu/deck_list.tscn"

## The trophy section's title with one trophy, and with none but Stars (⭐).
@export var one_trophy_title := "New Trophy"
@export var stars_title := "Stars Earned"

var _completing := false
var inner := 0.0
var _late: Array[Callable] = []  # the motions, once the window is laid out


static func make() -> EndGame:
	return Tok.make(SCENE)


static func title_text() -> String:
	var s := Game.state
	if not Missions.of(s).is_empty():
		return "Mission Complete!" if int(s.get("missionStars", 0)) > 0 else "So Close!"
	if DraftRace.on(s):  # a Ghost Race (MECHANICS.md "F12")
		var g := DraftRace.ghost_of(s)
		return {"won": "You Won!", "lost": "%s Won!" % g.nick, "tie": "It's a Tie!"}.get(s.draft.race.get("result", ""), "Game Over")
	if Draft.on(s):
		return "You Win!"  # a solo run's end, at the finish or its last challenge (the user, 2026-12-20; was "Game Over" short of it)
	if s.get("runComplete") and not s.ended:
		return "Run Complete!"
	if s.get("craftedEverything"):
		return "Every Item Crafted!"
	if s.get("reachedHardLimit"):
		return "You Reached the End!"
	return "Overtime Over" if s.get("runComplete") else "Game Over"


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var s := Game.state
	_completing = s.get("runComplete") == true and not s.ended
	var w := minf(420, size.x - 20)
	inner = w - 2 * 26
	var won: Array = Progress.award_trophies()
	Sfx.play("fanfare" if _completing or not won.is_empty() else "pop_in")
	var body: VBoxContainer = $Window/Scroll/Body
	body.custom_minimum_size.x = inner
	var m := Missions.of(s)
	var g := DraftRace.ghost_of(s)
	if not m.is_empty() and int(s.get("missionStars", 0)) > 0:
		body.add_child(_stars(int(s.missionStars)))
	if not g.is_empty():
		body.add_child(_versus(s, g))
	if Draft.on(s) and str(s.draft.get("cap", "")) != "":  # not on the board: its own card
		body.add_child(_capstone(str(s.draft.cap)))
	var best := _best_display(s)
	if not best.cards.is_empty():
		body.add_child(_display(best))
	var row := _icon_row(s, m)
	if row != null:
		body.add_child(row)
	body.add_child(_stats(s, m))
	var tro := _trophies(won, int(Util.get_or(s, "starsEarned", 0)) if _completing else 0)
	if tro != null:
		body.add_child(tro)
	var foot := _foot(s, m, g)
	var box: ParchmentWindow = $Window
	var scroll: ScrollContainer = $Window/Scroll
	box.title = title_text()
	await get_tree().process_frame  # wrapped and flowed rows know their height now
	var top := 62.0 + box.extra_height
	var h := minf(top + body.size.y + 14 + foot.size.y + 24, size.y - 40)
	box.size = Vector2(w, h)
	box.position = Vector2((size.x - w) / 2, (size.y - h) / 2)
	scroll.position = Vector2(26, top)
	scroll.size = Vector2(inner, h - top - 14 - foot.size.y - 24)
	foot.position = Vector2(26, h - 24 - foot.size.y)
	box.queue_redraw()
	for f in _late:
		f.call()


## The run's best-scoring display: the check log's best entry with its cards
## (every lock-in and challenge keeps them); a score mission: the mat as it is.
## Draft & Craft: its capstone left out (shown on its own).
static func _best_display(s: Dictionary) -> Dictionary:
	var m := Missions.of(s)
	if m.has("score"):
		return {"cards": s.mat.duplicate(), "q": Mat.score(Mat.on_mat(s), s, {}).total}
	var best := {"cards": [], "q": 0.0}
	for e in Util.get_or(s, "checkLog", []):
		if e is Dictionary and e.get("m") is Array and not e.m.is_empty() and float(e.get("q", 0)) > float(best.q):
			best = {"cards": e.m.duplicate(), "q": float(e.q)}
	if Draft.on(s):
		best.cards = best.cards.filter(func(n): return n != s.draft.get("cap"))
	best.cards = best.cards.filter(func(n): return Mat.card(s, n) != null)
	return best


## A mission's stars, big.
func _stars(n: int) -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in n:
		var st := Tok.icon("⭐", 44)
		_pop(st, 0.1 + i * 0.12)
		row.add_child(st)
	return row


## A race's top line: each side's capstone, name and Quarks; a tap on the ghost's side: its deck.
func _versus(s: Dictionary, g: Dictionary) -> Control:
	var k: int = s.draft.rounds.size()
	var sides := [[str(s.draft.get("cap", "")), "You", Draft.quarks(s)], [str(g.get("cap", "")), str(g.nick), DraftRace.ghost_quarks(g, k)]]
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	for i in 2:
		if i == 1:
			var vs := Tok.label("VS.", 18, NOTE, 900)
			vs.size_flags_vertical = SIZE_SHRINK_CENTER
			row.add_child(vs)
		var side := HBoxContainer.new()
		side.add_theme_constant_override("separation", 6)
		if Data.t("ITEM_TIER").has(sides[i][0]):
			var ic := _round_icon(sides[i][0], 46)
			ic.size_flags_vertical = SIZE_SHRINK_CENTER
			side.add_child(ic)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", -4)
		col.add_child(Tok.label(sides[i][1], 15, INK, 900))
		var sc := HBoxContainer.new()
		sc.add_theme_constant_override("separation", 4)
		sc.add_child(Tok.label(Util.thousands(Util.js_round(sides[i][2])), 22, QUARK if i == 0 else NOTE, 900))
		if i == 1:
			sc.add_child(_deck_pic(20))
			var deck: Array = g.get("deck", []).filter(func(n): return n is String and Data.t("ITEM_TIER").has(n))
			side.mouse_filter = MOUSE_FILTER_STOP
			side.set_meta("cmp", "end:ghostdeck")
			side.gui_input.connect(func(ev): if Tap.tap(ev): _open_deck("%s's Deck" % g.nick, deck))
		col.add_child(sc)
		side.add_child(col)
		row.add_child(side)
	return row


## Draft & Craft's one capstone: its own card, named.
func _capstone(n: String) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(inner, 100)
	var c := ItemCard.make(n, {"wide": true})
	c.size = Vector2(136, 100)
	c.position = Vector2((inner - 136) / 2, 0)
	holder.add_child(c)
	_pop(c, 0.05)
	return holder


## The best display as it lay on the mat (Mat.pack): the big cards, the tier 1 cards stacked in a
## place; its score on a gold chip, a Classic run's capstones by the title (beside the mat there too).
func _display(best: Dictionary) -> Control:
	var s := Game.state
	var cards: Array = best.cards.map(func(n): return Mat.card(s, n))
	var mods := Mat.mods(s)
	mods.erase("caved")
	var laid := Mat.pack(cards, 3, mods)
	for corner in [1, 2, 3]:  # an extra place it had then (a badge since replaced, Metropolis' button)
		if not laid.overflow.is_empty():
			laid = Mat.pack(cards, 3, mods.merged({"corner": corner}, true))
	var slots: Array = laid.slot + laid.overflow.map(func(c): return {"stack": [{"card": c}]} if Mat.is_tier1(c) else {"card": c})
	var used := range(slots.size()).filter(func(i): return slots[i].has("card") or slots[i].has("stack"))
	var across: int = laid.L.cols
	var cols: int = used.reduce(func(m, i): return maxi(m, i % across + 1), 1)
	var rows: int = used.reduce(func(m, i): return maxi(m, i / across + 1), 0)
	var gap := 6.0
	var cw := minf(floorf((inner - 20 - gap * (cols - 1)) / cols), CARD_MAX)
	var ch := floorf(cw * 1.4)  # the mat's cards' shape
	var box := Panel.new()
	box.add_theme_stylebox_override("panel", Tok.box(MAT, 12, 2, Color("#a67c4a")))
	box.custom_minimum_size = Vector2(inner, rows * (ch + gap) + 32)
	box.set_meta("cmp", "end:display")
	var head := Tok.label("BEST DISPLAY", 11, INK, 900)
	head.position = Vector2(10, 4)
	box.add_child(head)
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", Tok.box(Color("#f6dd9c"), 999, 1.5, LINE))
	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 3)
	crow.add_child(Tok.icon("⚛️", 16))
	crow.add_child(Tok.label(Util.thousands(Util.js_round(best.q)), 14, INK, 900))
	chip.add_child(crow)
	box.add_child(chip)
	_late.append(func(): chip.position = Vector2(inner - chip.size.x - 8, 3))
	var at := 94.0
	for c in cards.filter(Mat.is_capstone):
		var cap := _round_icon(c.name, 22)
		cap.size = Vector2(22, 22)
		cap.position = Vector2(at, 2)
		box.add_child(cap)
		at += 26
	var x0 := (inner - cols * cw - (cols - 1) * gap) / 2
	var k := 0
	for i in used:
		var pos := Vector2(x0 + i % across * (cw + gap), 26 + i / across * (ch + gap))
		var stack: Array = slots[i].get("stack", [])
		var per: int = laid.L.perSlot
		var mh := (ch - (per - 1) * 2) / per
		for j in maxi(1, stack.size()):
			var mini: bool = j < stack.size()
			var c := ItemCard.make(stack[j].card.name if mini else slots[i].card.name, {"in_grid": false, "no_name": true, "mini": mini})
			c.size = Vector2(cw, mh if mini else ch)
			c.position = pos + Vector2(0, j * (mh + 2))
			box.add_child(c)
			_pop(c, 0.15 + k * 0.05)  # dealt in, one after another
			k += 1
	return box


## Badges (Draft & Craft, races), capstones made (Classic) or the goal's items (missions); none: no row.
func _icon_row(s: Dictionary, m: Dictionary) -> Control:
	var title := "CAPSTONES"
	var ids: Array = Trophies.run_caps(s)
	if Draft.on(s):
		title = "BADGES"
		ids = Badges.held(s).filter(func(id): return Data.t("BADGE_BY_ID").has(id))
	elif not m.is_empty():
		title = "GOAL"
		ids = m.get("craft", [])
	if ids.is_empty():
		return null
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.add_child(_section_title(title, str(ids.size())))
	var row := HFlowContainer.new()  # 5 big badges a row
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 4)
	for i in ids.size():
		var ic: Control = BadgeView.make(ids[i], 52) if title == "BADGES" else _round_icon(ids[i], 46)
		row.add_child(ic)
		_pop(ic, 0.45 + i * 0.07)
	col.add_child(row)
	return col


## The stats: a small label over a big number, gold lines between.
func _stats(s: Dictionary, m: Dictionary) -> Control:
	var st: Array
	var q: float = Draft.quarks(s) if Draft.on(s) else Util.get_or(s, "bestMatScore", 0)
	if not m.is_empty():
		st = [["TURNS", int(s.visits)], ["ITEMS", s.items.size()]]
		if m.has("score"):
			st.append(["QUARKS", Mat.score(Mat.on_mat(s), s, {}).total])
	elif DraftRace.on(s):
		st = [["TURNS", s.draft.rounds.size()], ["CARDS", Mat.deck_size(s)]]
	elif Draft.on(s):
		st = [["QUARKS", q], ["CARDS", Mat.deck_size(s)], ["TURNS", int(s.draft.get("n", 0))]]
	else:
		var pts: Dictionary = Data.t("ITEM_POINTS")
		var item_score := 0.0
		for n in s.items:
			item_score += pts.get(n, 0)
		st = [["QUARKS", q], ["ITEMS", s.items.size()], ["ITEM SCORE", item_score]]  # no Capstones x/8: the icon row says it (the user, 2026-12-19)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	for i in st.size():
		if i > 0:
			var sep := ColorRect.new()
			sep.color = LINE
			sep.custom_minimum_size = Vector2(1.5, 44)
			row.add_child(sep)
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = SIZE_EXPAND_FILL
		cell.add_theme_constant_override("separation", -2)
		var t := Tok.label(st[i][0], 11, NOTE, 900)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(t)
		var val = st[i][1]
		var num := Tok.label(val if val is String else Util.thousands(Util.js_round(val)), 26, QUARK if st[i][0] == "QUARKS" else INK, 900)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num.set_meta("cmp", "end:" + st[i][0].to_lower())
		var v: Control = num
		if st[i][0] == "QUARKS" and not val is String:
			_count_up(num, float(val))
		if st[i][0] == "CARDS" and Draft.on(s):  # a tap: the final deck
			var hb := HBoxContainer.new()
			hb.alignment = BoxContainer.ALIGNMENT_CENTER
			hb.add_theme_constant_override("separation", 4)
			hb.add_child(_deck_pic(22))
			hb.add_child(num)
			v = hb
			cell.mouse_filter = MOUSE_FILTER_STOP
			cell.set_meta("cmp", "end:deck")
			var deck: Array = s.items.map(func(n): return DraftRace.real_name(s, n)).filter(func(n): return Data.t("ITEM_TIER").has(n))
			cell.gui_input.connect(func(ev): if Tap.tap(ev): _open_deck("Your Deck", deck))
		cell.add_child(v)
		row.add_child(cell)
	return row


## New Trophies (the tiles), with the run's Stars as a pill at the right of the
## title; just the Stars when no trophy was won; none: no section.
func _trophies(won: Array, stars: int) -> Control:
	if won.is_empty() and stars <= 0:
		return null
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	var head := _section_title((stars_title if won.is_empty() else one_trophy_title if won.size() == 1 else "New Trophies").to_upper())
	if stars > 0:
		var pill := PanelContainer.new()
		pill.add_theme_stylebox_override("panel", Tok.box(Color("#f6dd9c"), 999, 1.5, LINE))
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 3)
		r.add_child(Tok.label("+%d" % stars, 13, INK, 900))
		var star := Tok.star(Tok.STAR_DEEP, 13)  # drawn: Nunito has no ★
		star.size_flags_vertical = SIZE_SHRINK_CENTER
		r.add_child(star)
		pill.add_child(r)
		head.add_child(pill)
	col.add_child(head)
	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", 6)
	for t in won:  # as in the Trophies window: a tap says more
		var tile := TrophyTile.make()
		tile.fill(t, Progress.trophies[t.id])
		var tid: String = t.id
		tile.gui_input.connect(func(ev): if Tap.tap(ev): TrophyDetail.show_on(get_parent(), tid))
		row.add_child(tile)
	if not won.is_empty():
		col.add_child(row)
	return col


## The buttons: the round Collection, then brown (the other choice) and green (the go).
func _foot(s: Dictionary, m: Dictionary, g: Dictionary) -> Control:
	var foot: Control = $Window/Foot
	var other: GlossButton = $Window/Foot/Other
	var go: Control = $Window/Foot/Go
	var app := App.current
	var leave := func(f: Callable): return func():
		queue_free()
		f.call()
	var to_menu := func():  # the run ends: Play starts a new one (the user, 2026-11-26)
		app.end_run()
		app.show_welcome()
	var new_game := func(): app.run_flow.new_game()
	var pairs: Array  # [brown text, its call, green text, its call]
	if not m.is_empty():
		var again := func(): app.run_flow.start_mission(m.id)
		var to_list := func():
			app.end_run()
			app.run_flow._start_mode("mission")
		var all: Array = Data.t("MISSIONS")
		var i: int = all.map(func(x): return x.id).find(m.id)
		if int(s.get("missionStars", 0)) <= 0:
			pairs = ["Missions", to_list, "Try Again", again]
		elif i + 1 < all.size():
			var nid: String = all[i + 1].id
			pairs = ["Missions", to_list, "Next Mission", func(): app.run_flow.start_mission(nid)]
		else:
			pairs = ["Try Again", again, "Missions", to_list]
	elif _completing:
		pairs = ["Main Menu", to_menu, "Continue", func(): pass]  # Continue: on into Overtime
	elif not g.is_empty():  # the same ghost again (MECHANICS.md "F12")
		pairs = ["Main Menu", to_menu, "Rematch", func(): app.run_flow.race(g)]
	else:
		pairs = ["Main Menu", to_menu, "New Game", new_game]
	other.text = pairs[0]
	go.get_node("Text").text = pairs[2]
	go.name = pairs[2].replace(" ", "")  # tests and taps find it by its word
	other.gui_input.connect(func(ev): if Tap.tap(ev): leave.call(pairs[1]).call())
	go.gui_input.connect(func(ev): if Tap.tap(ev): leave.call(pairs[3]).call())
	var book := RoundButton.make("", Color("#f1d9a0"), BOOK)  # as the title screen's dock
	book.name = "Collection"
	book.custom_minimum_size = Vector2(BOOK, BOOK)
	var pic := Tok.icon("📖", BOOK * 0.62)
	pic.position = Vector2(BOOK, BOOK) * 0.19
	book.add_child(pic)
	book.pressed.connect(leave.call(func(): app.open_panel("drawer")))
	foot.add_child(book)
	var bw := (inner - BOOK - 16) / 2
	book.position = Vector2(0, 2)
	other.position = Vector2(BOOK + 8, 5)
	other.size = Vector2(bw, 46)
	go.position = Vector2(BOOK + 16 + bw, 5)
	go.size = Vector2(bw, 46)
	foot.size = Vector2(inner, 56)
	return foot


## A deck's window: every card 3 a row, the capstone, then most points first; the X closes it.
func _open_deck(title: String, cards: Array) -> void:
	var d := ParchDialog.open(get_parent(), DECK_LIST)
	d.get_node("Window").title = title
	var pts: Dictionary = Data.t("ITEM_POINTS")
	var list := cards.duplicate()
	var cap := func(n): return Data.t("ITEM_TIER").get(n) == "CAPSTONE"
	list.sort_custom(func(a, b): return cap.call(a) if cap.call(a) != cap.call(b) else pts.get(a, 0) > pts.get(b, 0))
	d.get_node("Window/Content/Count").text = "%d cards" % list.filter(func(n): return not cap.call(n)).size()
	var cw := floorf((minf(d.max_width, d.size.x - d.side_margin * 2) - 44 - 16) / 3)
	var grid: GridContainer = d.get_node("Window/Content/Scroll/Grid")
	for n in list:
		var c := ItemCard.make(n, {})
		c.custom_minimum_size = Vector2(cw, cw * 1.05)
		grid.add_child(c)
	var rows := ceilf(list.size() / 3.0)
	d.get_node("Window/Content/Scroll").custom_minimum_size = Vector2(cw * 3 + 16, minf(rows * (cw * 1.05 + 8), d.size.y - 260))


func _deck_pic(px: float) -> TextureRect:
	var t := TextureRect.new()  # the challenge's deck button (display_mat.tscn "Deck")
	t.texture = load("res://assets/icons/v2/card_deck.png")
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(px, px)
	t.size_flags_vertical = SIZE_SHRINK_CENTER
	t.mouse_filter = MOUSE_FILTER_IGNORE
	return t


## An item in a round gold rim (the capstones row, the VS line).
func _round_icon(n: String, px: float) -> Control:
	var r := ItemCard.round_rim(px)
	r.custom_minimum_size = Vector2(px, px)
	r.mouse_filter = MOUSE_FILTER_IGNORE
	var ic := Tok.icon(Data.t("ITEM_EMOJI").get(n, ""), px * 0.6)
	ic.position = Vector2(px * 0.2, px * 0.2)
	r.add_child(ic)
	return r


func _section_title(t: String, right := "") -> HBoxContainer:
	var h := HBoxContainer.new()
	var l := Tok.label(t, 11, NOTE, 900)
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(l)
	if right != "":
		h.add_child(Tok.label(right, 11, NOTE, 900))
	return h


## Pops in after `delay` (quick, from the middle); taps go through meanwhile.
func _pop(c: Control, delay: float) -> void:
	c.scale = Vector2.ZERO
	_late.append(func():
		c.pivot_offset = c.size / 2
		var tw := c.create_tween()
		tw.tween_interval(delay)
		tw.tween_property(c, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))


## The number counts up from 0.
func _count_up(l: Label, to: float) -> void:
	l.text = "0"
	_late.append(func():
		l.create_tween().tween_method(func(v: float): l.text = Util.thousands(Util.js_round(v)), 0.0, to, 0.7).set_delay(0.2))
