## Challenge window mock-ups (not the game's yet: the user's generated picture, 2026-12-19, rebuilt).
##   shot.tscn -- --screen res://tests/shots/challenge_mock.gd --mock 0 --out x.png   (0, 1, 2: two windows each)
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


const S := 58.0  # an example's piece


## The example, only what the challenge is about (the user, 2026-12-19): suit discs, station icons, or a
## plain card (picture and points); what's not allowed crossed out. [pieces, whole: "ok" / ""].
func _example(id: String) -> Array:
	match id:
		"rainbow":
			return [["organic", "reactive", "earth", "metal"].map(func(su): return _icon("suitdisc:" + su)), "ok"]
		"drought":
			return [[_icon("suitdisc:organic", true)], ""]
		"doubleDrought":
			return [[_icon("suitdisc:organic", true), _icon("suitdisc:metal", true)], ""]
		"lowBranches":
			var c: Dictionary = Data.t("MAT_CARDS").filter(func(c): return c.tier == "CREATION")[0]
			return [[_plain(c, "½")], ""]
		"grandTour":
			return [Data.t("STATION_BY_NAME").keys().slice(0, 5).map(func(st): return _icon(Catalog.station(st).emoji, false, 42.0)), "ok"]
		"caveIn":
			var out := []
			for i in 4:
				out.append(_slot(i >= 2))
			return [out, ""]
	return [[], ""]


func _icon(key: String, banned := false, px := S) -> Control:
	var c := Control.new()
	c.size = Vector2(px, px)
	var ic := Tok.icon(key, px * 0.86)
	ic.position = Vector2(px * 0.07, px * 0.07)
	c.add_child(ic)
	if banned:  # not allowed: the no-entry sign over it
		var no := Tok.icon("🚫", px)
		c.add_child(no)
	return c


## A plain card: its picture and points, nothing else; a tag for what the rule does to it.
func _plain(card: Dictionary, tag: String) -> Control:
	var c := Panel.new()
	c.add_theme_stylebox_override("panel", Tok.box(Tok.PARCHMENT, 8, 2, Color("#2a1f14")))
	c.size = Vector2(S, S * 1.3)
	var ic := Tok.icon(card.emoji, S * 0.7)
	ic.position = Vector2(S * 0.15, S * 0.12)
	c.add_child(ic)
	var pts := Tok.label("%d" % int(card.points), 13, Tok.PARCH_INK, 900)
	pts.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pts.position = Vector2(0, S * 0.9)
	pts.size = Vector2(S, 18)
	c.add_child(pts)
	var t := Tok.label(tag, 15, Color.WHITE, 900)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.add_theme_stylebox_override("normal", Tok.box(KIND_COLOR.rule, 12, 2, Color.WHITE))
	t.size = Vector2(26, 24)
	t.position = Vector2(S - 16, -8)
	c.add_child(t)
	return c


## A mat slot, open or blocked.
func _slot(blocked: bool) -> Control:
	var c := Panel.new()
	c.add_theme_stylebox_override("panel", Tok.box(Color(0.25, 0.18, 0.1, 0.55) if blocked else Color(1, 1, 1, 0.25), 8, 2, Color(0, 0, 0, 0.3)))
	c.size = Vector2(S * 0.8, S * 1.1)
	if blocked:
		var rock := Tok.icon("🚫", S * 0.6)
		rock.position = Vector2(S * 0.1, S * 0.25)
		c.add_child(rock)
	return c


func _window(id: String, y: float) -> float:
	var kind: String = Orders.KINDS[id][0]
	var w := 350.0
	var inner := w - 2 * 30
	var ex := _example(id)
	var pieces: Array = ex[0]
	var fh := 0.0
	for pc: Control in pieces:
		fh = maxf(fh, pc.size.y)
	fh += 24
	var win: ParchmentWindow = Tok.make("res://ui/pieces/parchment_window.tscn")
	win.fit_title = true
	win.size = Vector2(w, 70 + 26 + 10 + fh + 12 + 30 + RoundButton.D / 2 + 14)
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
	felt.size = Vector2(inner, fh)
	win.add_child(felt)
	var gap := 10.0
	var total := pieces.reduce(func(a, pc): return a + pc.size.x + gap, -gap) as float
	var cx := (inner - total) / 2
	for pc: Control in pieces:
		pc.position = Vector2(cx, (fh - pc.size.y) / 2)
		felt.add_child(pc)
		cx += pc.size.x + gap
	if ex[1] == "ok":
		var mark: Control = Tok.tick(Color.WHITE, 30, Tok.OK)
		mark.position = Vector2(inner - 22, fh - 26)
		felt.add_child(mark)
	var ch := fh - 24
	var pill_text: String = {"request": "×1.5 Quarks", "restriction": "Broken: −25% Quarks", "rule": "Changes the scoring"}[kind]
	var pill := Tok.label(pill_text, 15, Color.WHITE, 900)
	pill.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pill.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pill.add_theme_stylebox_override("normal", Tok.box(KIND_COLOR[kind], 15, 2.5, Tok.GOLD, 4, 2, Color(0, 0, 0, 0.3)))
	pill.size = Vector2(200, 30)
	pill.position = Vector2((w - 200) / 2, 100 + fh + 12)
	win.add_child(pill)
	var ok := RoundButton.make("OK", Color("#1f7a45"), RoundButton.D)
	ok.position = Vector2((w - RoundButton.D) / 2, win.size.y - RoundButton.D / 2 - 10)
	win.add_child(ok)
	var sw := OrderInfo.reroll_button(LockInReward.unknown_square(OrderInfo.SWAP_D * 0.3))
	sw.position = Vector2(w / 2 + RoundButton.D / 2 + 8, win.size.y - OrderInfo.SWAP_D / 2 - 14)
	win.add_child(sw)
	return y + win.size.y + RoundButton.D / 2
