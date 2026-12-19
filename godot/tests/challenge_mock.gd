## Challenge window mock-ups (not the game's yet: the user's generated picture, 2026-12-19, rebuilt).
##   shot.tscn -- --screen res://tests/challenge_mock.gd --mock 0 --out x.png   (0, 1, 2: two windows each)
## One layout for every challenge: its own badge top left over the banner (its name), the X top right,
## one short line, an example on the mat's tan felt (real cards; a tag on a card the rule touches, a tick or
## a cross for the whole), the effect's pill (request green, restriction orange, rule purple), OK and Reroll.
extends Control

const FELT := Color("#cda874")
const FELT_LINE := Color("#a67c4a")
const KIND_COLOR := {"request": Color("#2e9a52"), "restriction": Color("#e0782a"), "rule": Color("#8a5ce0")}
const SHOWN := [["rainbow", "drought"], ["lowBranches", "doubleDrought"], ["grandTour", "caveIn"]]
const NAMES := {"rainbow": "Rainbow", "drought": "Drought", "lowBranches": "Low Branches", "doubleDrought": "Double Drought",
	"grandTour": "Grand Tour", "caveIn": "Cave-In"}
const LINES := {"rainbow": "Play cards of all 4 colors.", "drought": "No Organic cards.", "lowBranches": "Tier 3 cards score half.",
	"doubleDrought": "No Organic or Metal cards.", "grandTour": "Play cards from 5 stations.", "caveIn": "2 mat slots are blocked."}

var page := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var list := OS.get_cmdline_user_args()
	var i := list.find("--mock")
	if i >= 0:
		page = int(list[i + 1])
	await get_tree().process_frame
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
	var y := 40.0
	for id in SHOWN[page]:
		y = _window(id, y) + 40


func _cards(pred: Callable, n: int, taken := []) -> Array:
	var out := []
	for c in Data.t("MAT_CARDS"):
		if out.size() < n and pred.call(c) and not taken.has(c.name) and not out.any(func(o): return o.station == c.station and n > 3):
			out.append(c)
	return out


## The example: [cards, tags {name: text}, whole: "ok" / "bad" / ""].
func _example(id: String) -> Array:
	var t1 := func(c): return c.pips.size() == 1 and not c.tier in ["CREATION", "CAPSTONE"]
	match id:
		"rainbow":
			var cs := []
			for su in ["organic", "reactive", "earth", "metal"]:
				cs += _cards(func(c): return t1.call(c) and c.pips[0] == su, 1)
			return [cs, {}, "ok"]
		"drought":
			var cs := _cards(func(c): return t1.call(c) and not c.pips.has("organic"), 3)
			return [cs, {}, "ok"]
		"doubleDrought":
			var cs := _cards(func(c): return t1.call(c) and not c.pips.has("organic") and not c.pips.has("metal"), 3)
			var bad := _cards(func(c): return t1.call(c) and c.pips.has("metal"), 1)
			return [cs + bad, {bad[0].name: "✗"}, "bad"]
		"lowBranches":
			var hi := _cards(func(c): return c.tier == "CREATION", 2)
			var lo := _cards(t1, 2)
			return [lo + hi, {hi[0].name: "½", hi[1].name: "½"}, ""]
		"grandTour":
			return [_cards(t1, 5), {}, "ok"]
		"caveIn":
			return [_cards(t1, 2), {}, "blocked"]
	return [[], {}, ""]


func _window(id: String, y: float) -> float:
	var kind: String = Orders.KINDS[id][0]
	var w := 350.0
	var inner := w - 2 * 30
	var ex := _example(id)
	var n: int = ex[0].size() + (2 if ex[2] == "blocked" else 0)
	var cw := minf(64, (inner - 20 - 6 * (n - 1) - 30) / n)
	var ch := cw * 1.4
	var win: ParchmentWindow = Tok.make("res://ui/pieces/parchment_window.tscn")
	win.fit_title = true
	win.size = Vector2(w, 70 + 26 + 10 + ch + 24 + 12 + 30 + RoundButton.D / 2 + 14)
	win.position = Vector2((size.x - w) / 2, y)
	win.title = NAMES[id]
	add_child(win)
	var badge := Tok.icon("chal:" + id, 74)
	badge.position = Vector2(-14, -22)
	win.add_child(badge)
	var x := TextureRect.new()
	x.texture = load("res://assets/ui/btn_close.webp")
	x.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	x.size = Vector2(36, 36)
	x.position = Vector2(w - 30, -12)
	win.add_child(x)
	var line := Tok.label(LINES[id], 16, Tok.PARCH_INK, 800)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.position = Vector2(20, 68)
	line.size = Vector2(w - 40, 24)
	win.add_child(line)
	var felt := Panel.new()
	felt.add_theme_stylebox_override("panel", Tok.box(FELT, 12, 2, FELT_LINE))
	felt.position = Vector2(30, 100)
	felt.size = Vector2(inner, ch + 24)
	win.add_child(felt)
	var cx := 10.0
	for c in ex[0]:
		var card := ItemCard.make(c.name)
		card.size = Vector2(cw, ch)
		card.position = Vector2(cx, 12)
		felt.add_child(card)
		if ex[1].has(c.name):
			var tag := Tok.label(ex[1][c.name], 15, Color.WHITE, 900)
			tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			tag.add_theme_stylebox_override("normal", Tok.box(Tok.BAD if ex[1][c.name] == "✗" else KIND_COLOR.rule, 11, 2, Color.WHITE))
			tag.size = Vector2(24, 22)
			tag.position = Vector2(cx + cw - 16, 2)
			felt.add_child(tag)
		cx += cw + 6
	if ex[2] == "blocked":
		for i in 2:
			var slot := Panel.new()
			slot.add_theme_stylebox_override("panel", Tok.box(Color(0.25, 0.18, 0.1, 0.55), 8, 2, Color(0, 0, 0, 0.3)))
			slot.position = Vector2(cx, 12)
			slot.size = Vector2(cw, ch)
			felt.add_child(slot)
			var rock := Tok.icon("chal:caveIn", cw * 0.7)
			rock.position = Vector2(cx + cw * 0.15, 12 + ch / 2 - cw * 0.35)
			rock.modulate.a = 0.8
			felt.add_child(rock)
			cx += cw + 6
	if ex[2] in ["ok", "bad"]:
		var mark: Control = Tok.tick(Color.WHITE, 30, Tok.OK) if ex[2] == "ok" else TextureRect.new()
		if ex[2] == "bad":
			mark.texture = load("res://assets/ui/btn_close.webp")
			mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			mark.size = Vector2(32, 32)
		mark.position = Vector2(inner - 22, ch + 24 - 26)
		felt.add_child(mark)
	var pill_text: String = {"request": "×1.5 Quarks", "restriction": "Broken: −25% Quarks", "rule": "Changes the scoring"}[kind]
	var pill := Tok.label(pill_text, 15, Color.WHITE, 900)
	pill.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pill.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pill.add_theme_stylebox_override("normal", Tok.box(KIND_COLOR[kind], 15, 2.5, Tok.GOLD, 4, 2, Color(0, 0, 0, 0.3)))
	pill.size = Vector2(200, 30)
	pill.position = Vector2((w - 200) / 2, 100 + ch + 24 + 12)
	win.add_child(pill)
	var ok := RoundButton.make("OK", Color("#1f7a45"), RoundButton.D)
	ok.position = Vector2((w - RoundButton.D) / 2, win.size.y - RoundButton.D / 2 - 10)
	win.add_child(ok)
	var sw := OrderInfo.reroll_button(LockInReward.unknown_square(OrderInfo.SWAP_D * 0.3))
	sw.position = Vector2(w / 2 + RoundButton.D / 2 + 8, win.size.y - OrderInfo.SWAP_D / 2 - 14)
	win.add_child(sw)
	return y + win.size.y + RoundButton.D / 2
