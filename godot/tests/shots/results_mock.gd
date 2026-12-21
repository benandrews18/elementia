## Results screen mock-ups (not the game's: sample data). Shot with
##   shot.tscn -- --screen res://tests/shots/results_mock.gd --mock A:classic --out x.png
## Layout A (the best display is the hero; the user picked it, 2026-12-19).
## Modes: classic, draft, race, mission.
extends Control

const INK := Color("#3b2412")
const NOTE := Color("#7a5a3a")
const LINE := Color("#c9a24a")
const MAT := Color("#122e3c")
const QUARK := Color("#7b3fc4")  # the Quarks number: the one coloured stat

var mode := "classic"
var open_deck := ""  # "you" / "ghost": that deck's window open (a tap on CARDS / the ghost's side)
var inner := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var list := OS.get_cmdline_user_args()
	var i := list.find("--mock")
	if i >= 0:
		var m: PackedStringArray = list[i + 1].split(":")
		mode = m[1]
	var o := list.find("--open")
	if o >= 0:
		open_deck = list[o + 1]
	await get_tree().process_frame
	_build()


func _build() -> void:
	var bg := TextureRect.new()
	bg.texture = load("res://assets/banners/observatory.webp")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bg)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(dim)
	var w := minf(420, size.x - 20)
	inner = w - 2 * 26
	var win: ParchmentWindow = Tok.make("res://ui/pieces/parchment_window.tscn")
	win.title = _data().title
	add_child(win)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	body.position = Vector2(26, 62)
	body.custom_minimum_size.x = inner
	win.add_child(body)
	var d := _data()
	if d.has("stars"):
		body.add_child(_stars(d.stars))
	if d.has("vs"):
		body.add_child(_versus(d.vs))
	if d.has("capstone"):
		body.add_child(_capstone(d.capstone))
	body.add_child(_display(true))
	body.add_child(_icon_row())
	body.add_child(_stats())
	if mode != "mission":
		body.add_child(_trophies())
	body.add_child(_buttons())
	await get_tree().process_frame
	var h := body.size.y + 62 + 26
	win.size = Vector2(w, h)
	win.position = Vector2((size.x - w) / 2, (size.y - h) / 2)
	if open_deck != "":
		_deck_window("Your Deck" if open_deck == "you" else "Sunny Koala's Deck", _deck(open_deck == "you"))




## Sample final decks.
func _deck(mine: bool) -> Array:
	var tier: Dictionary = Data.t("ITEM_TIER")
	var all: Array = tier.keys().filter(func(n): return tier[n] != "CREATION")
	return all.slice(0, 18) if mine else all.slice(20, 34)


## A deck: every card, 3 a row with names, most points first, on parchment; the X closes it.
func _deck_window(title: String, cards: Array) -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(dim)
	var w := minf(420, size.x - 20)
	var iw := w - 2 * 22
	var win: ParchmentWindow = Tok.make("res://ui/pieces/parchment_window.tscn")
	win.title = title
	add_child(win)
	var count := Tok.label("%d cards" % cards.size(), 12, NOTE, 900)
	count.position = Vector2(22, 50)
	win.add_child(count)
	var pts: Dictionary = Data.t("ITEM_POINTS")
	cards = cards.duplicate()
	cards.sort_custom(func(a, b): return pts.get(a, 0) > pts.get(b, 0))
	var gap := 8.0
	var cw := floorf((iw - 2 * gap) / 3)
	var ch := cw * 1.05
	for i in cards.size():
		var c := ItemCard.make(cards[i], {})
		c.size = Vector2(cw, ch)
		c.position = Vector2(22 + (i % 3) * (cw + gap), 74 + (i / 3) * (ch + gap))
		win.add_child(c)
	var h := 74 + ceilf(cards.size() / 3.0) * (ch + gap) + 20
	win.size = Vector2(w, h)
	win.position = Vector2((size.x - w) / 2, (size.y - h) / 2)
	var close := TextureRect.new()
	close.texture = load("res://assets/ui/btn_close.webp")
	close.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	close.size = Vector2(38, 38)
	close.position = Vector2(w - 30, -8)
	win.add_child(close)


## Sample runs, one per mode.
func _data() -> Dictionary:
	var caps: Array = Data.t("CAPSTONES")
	var badges: Array = Data.t("BADGE_BY_ID").keys()
	var tier: Dictionary = Data.t("ITEM_TIER")
	var mid: Array = tier.keys().filter(func(n): return tier[n] == "COMPONENT")
	var low: Array = tier.keys().filter(func(n): return tier[n] == "MATERIAL")
	var cards: Array = [caps[2]] + mid.slice(0, 2) + low.slice(0, 3)
	match mode:
		"draft":  # the capstone isn't on the board: its own section on top
			return {"title": "You Won!", "capstone": caps[2], "cards": cards.slice(1), "best": "2,150",
				"row": ["badges", badges.slice(0, 7)], "row_title": "BADGES",
				"stats": [["QUARKS", "5,600"], ["CARDS", "18"], ["TURNS", "21"]],
				"go": "New Game", "other": "Main Menu"}
		"race":
			return {"title": "You Won!", "capstone": caps[2], "cards": cards.slice(1), "best": "1,500",
				"vs": [[caps[2], "You", "1,500"], [caps[5], "Sunny Koala", "1,320"]],
				"row": ["badges", badges.slice(3, 8)], "row_title": "BADGES",
				"stats": [["ROUNDS", "11"], ["CARDS", "14"]],
				"go": "Rematch", "other": "Main Menu"}
		"mission":
			return {"title": "Mission Complete!", "stars": 3, "cards": cards.slice(1, 5), "best": "640",
				"row": ["items", mid.slice(0, 3)], "row_title": "GOAL",
				"stats": [["TURNS", "5"], ["QUARKS", "640"], ["CARDS", "9"]],
				"go": "Next Mission", "other": "Missions"}
	return {"title": "Run Complete!", "cards": cards, "best": "2,150",
		"row": ["items", caps.slice(0, 3)], "row_title": "CAPSTONES",
		"stats": [["QUARKS", "5,600"], ["ITEMS", "42"], ["ITEM SCORE", "1,130"], ["CAPSTONES", "3/8"]],
		"go": "New Game", "other": "Main Menu"}


## A mission's stars, big.
func _stars(n: int) -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in n:
		row.add_child(Tok.icon("⭐", 44))
	return row


## Draft & Craft's one capstone: its own card, named (no title: the user, 2026-12-19).
func _capstone(n: String) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(inner, 100)
	var c := ItemCard.make(n, {"wide": true})
	c.size = Vector2(136, 100)
	c.position = Vector2((inner - 136) / 2, 0)
	holder.add_child(c)
	col.add_child(holder)
	return col


## The best display: its cards on the mat's dark cloth, its score on a gold chip.
func _display(big: bool) -> Control:
	var d := _data()
	var cards: Array = d.cards
	var gap := 6.0
	# A: two rows like the mat (the capstone and 2 on top, the rest under); B: one row.
	var rows: Array = [cards.slice(0, 3), cards.slice(3)] if big and cards.size() > 4 else [cards]
	var per := 0.0
	for r in rows:
		per = maxf(per, r.size() + (0.5 if Data.t("CAPSTONES").has(r[0]) else 0.0))
	var cw := minf(floorf((inner - 20 - gap * (ceilf(per) - 1)) / per), 80.0)  # capped: the window keeps its margin
	var ch := cw * (1.15 if big else 1.2)
	var box := Panel.new()
	box.add_theme_stylebox_override("panel", Tok.box(MAT, 12, 2, LINE))
	box.custom_minimum_size = Vector2(inner, rows.size() * (ch + gap) + 32)
	var head := Tok.label("BEST DISPLAY", 11, Color("#f6dd9c"), 900)
	head.position = Vector2(10, 4)
	box.add_child(head)
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", Tok.box(Color("#f6dd9c"), 999, 1.5, LINE))
	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 3)
	crow.add_child(Tok.icon("⚛️", 16))
	crow.add_child(Tok.label(d.best, 14, INK, 900))
	chip.add_child(crow)
	box.add_child(chip)
	chip.position = Vector2(inner - 92, 3)
	for ri in rows.size():
		var r: Array = rows[ri]
		var rw := 0.0
		for n in r:
			rw += cw * (1.5 if Data.t("CAPSTONES").has(n) else 1.0) + gap
		var x := (inner - rw + gap) / 2
		for n: String in r:
			var wide: bool = Data.t("CAPSTONES").has(n)
			var c := ItemCard.make(n, {"in_grid": false, "no_name": true, "wide": wide})
			c.size = Vector2(cw * (1.5 if wide else 1.0), ch)
			c.position = Vector2(x, 26 + ri * (ch + gap))
			box.add_child(c)
			x += c.size.x + gap
	return box


## Badges (Draft & Craft, races), capstones made (Classic) or the goal's items (missions): round icons, no names.
func _icon_row() -> Control:
	var d := _data()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.add_child(_section_title(d.row_title, "%d" % d.row[1].size()))
	var row := HFlowContainer.new()  # 5 big badges a row
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 4)
	for id in d.row[1]:
		if d.row[0] == "badges":
			row.add_child(BadgeView.make(id, 52))
		else:
			row.add_child(_round_icon(id, 46))
	col.add_child(row)
	return col


func _deck_pic(px: float) -> TextureRect:
	var t := TextureRect.new()  # the challenge's deck button (display_mat.tscn "Deck")
	t.texture = load("res://assets/icons/v2/card_deck.png")
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(px, px)
	t.size_flags_vertical = SIZE_SHRINK_CENTER
	return t


## An item in a round gold rim (Classic's capstones row).
func _round_icon(n: String, px: float) -> Control:
	var r := ItemCard.round_rim(px)
	r.custom_minimum_size = Vector2(px, px)
	var ic := Tok.icon(Data.t("ITEM_EMOJI").get(n, ""), px * 0.6)
	ic.position = Vector2(px * 0.2, px * 0.2)
	r.add_child(ic)
	return r


## A race's top line: each side's capstone, name and score; "VS." between.
func _versus(sides: Array) -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	for i in 2:
		if i == 1:
			var vs := Tok.label("VS.", 18, NOTE, 900)
			vs.size_flags_vertical = SIZE_SHRINK_CENTER
			row.add_child(vs)
		var side: Array = sides[i]
		var ic := _round_icon(side[0], 46)
		ic.size_flags_vertical = SIZE_SHRINK_CENTER
		row.add_child(ic)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", -4)
		col.add_child(Tok.label(side[1], 15, INK, 900))
		var sc := HBoxContainer.new()
		sc.add_theme_constant_override("separation", 4)
		sc.add_child(Tok.label(side[2], 22, QUARK if i == 0 else NOTE, 900))
		if i == 1:  # tapped: the ghost's final deck
			sc.add_child(_deck_pic(20))
		col.add_child(sc)
		row.add_child(col)
	return row


func _section_title(t: String, right := "") -> Control:
	var h := HBoxContainer.new()
	var l := Tok.label(t, 11, NOTE, 900)
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(l)
	if right != "":
		h.add_child(Tok.label(right, 11, NOTE, 900))
	return h


## The stat strip: a tiny label over a big number, thin gold lines between.
func _stats() -> Control:
	var st: Array = _data().stats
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
		var num := Tok.label(st[i][1], 26, QUARK if st[i][0] == "QUARKS" else INK, 900)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var v: Control = num
		cell.add_child(t)
		if st[i][0] == "CARDS":  # tapped: the final deck
			var hb := HBoxContainer.new()
			hb.alignment = BoxContainer.ALIGNMENT_CENTER
			hb.add_theme_constant_override("separation", 4)
			hb.add_child(_deck_pic(22))
			hb.add_child(v)
			v = hb
		cell.add_child(v)
		row.add_child(cell)
	return row


func _trophies() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.add_child(_section_title("NEW TROPHIES", "2"))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for t in Trophies.all().slice(0, 2):
		var tile := TrophyTile.make()
		tile.fill(t, {"n": 1})
		row.add_child(tile)
	col.add_child(row)
	return col


## Green pill (the one go action), brown wood (the other), the round Collection button.
func _buttons() -> Control:
	var d := _data()
	var row := Control.new()
	row.custom_minimum_size = Vector2(inner, 56)
	var book := ItemCard.round_rim(52)
	book.size = Vector2(52, 52)
	var bi := Tok.icon("📖", 30)
	bi.position = Vector2(11, 11)
	book.add_child(bi)
	var other: GlossButton = Tok.make("res://ui/pieces/gloss_button.tscn")
	other.text = d.other
	var go: Control = Tok.make("res://ui/pieces/pill_button.tscn")
	go.get_node("Text").text = d.go
	var bw := (inner - 52 - 16) / 2
	book.position = Vector2(0, 2)
	other.position = Vector2(60, 5)
	other.size = Vector2(bw, 46)
	go.position = Vector2(60 + bw + 8, 5)
	go.size = Vector2(bw, 46)
	for c in [book, other, go]:
		row.add_child(c)
	return row
