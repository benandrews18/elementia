## The bottom hub: a wooden bar with a brass top edge, two
## framed buttons each side (To-Do List, Inventory | Market, Items) and the
## raised Home circle in the middle, whose face says what it does now
## (Roll, Shop, Travel, Lock In, End, Map, Close; see App.home_face()).
## Emits pressed(id): "jobs", "inv", "home", "market", "codex".
class_name HubBar
extends Control

signal pressed(id: String)

## The layout is ui/components/hub_bar.tscn: the wood, the four framed side
## buttons (their icons and labels) and the Home circle; this places them
## across the width and shows the state (lit, badges, Home's face).
const SCENE := "res://ui/components/hub_bar.tscn"
const H := 65.0  # the bar itself; buttons rise above it
const SIDE_H := 75.2
const HOME := 96.0  # bigger than its room: over its neighbours, past the screen's bottom (the user, 2026-11-26)
const BACK_IN := 7.0  # BACKS inside the brass frame
const HOME_ROOM := 76.0  # the gap the side buttons leave it
const SIDES := [["jobs", "Jobs"], ["inv", "Inv"], ["market", "Market"], ["codex", "Codex"]]  # id, node
## In a check with cards (hand): Inventory is Discard, Market is Draw (the
## user, 2026-11-28): id -> [assets/ui icon, label, cmp].
const HAND := {"inv": ["cards_scatter.png", "Discard", "hand:discard"], "market": ["card.png", "Draw", "hand:draw"]}

## Draft & Craft always: Map, Discard, Home, Draw, Items (the user, 2026-12-13);
## between challenges Discard is the Inventory, Draw greyed.
const BOARD := {"jobs": ["icon_map.webp", "Map", "draft:map"], "market": HAND.market}
## At a Station Shop (shop) Draw is Continue, on to the map (the user, 2026-12-28); greyed on the shop's own screens.
const SHOP := {"market": ["⬅️", "Continue", "shop:continue"]}  # the arrow, turned round

## On the shop's own screens (back) Discard's place is Back, to the shop (the user, 2026-12-28).
const SHOP_BACK := {"inv": ["⬅️", "Back", "shop:back"]}

## Duel Mode's (DuelScreen has a hub of its own).
const DUEL := {"jobs": ["↩️", "Restart", "duel:new"], "market": ["suitdisc:any", "Break Down", "duel:break"], "codex": ["🧩", "Merge", "duel:merge"]}

## The colour behind a side button's icon, by its cmp (the user, 2026-12-13).
const BACKS := {"hand:draw": Color("#2668d8"), "hand:discard": Color("#c93434"), "shop:continue": Color("#1f7a45"), "shop:back": Color("#35566b"),
	"duel:new": Color("#35566b"), "duel:break": Color("#c93434"), "duel:merge": Color("#1f7a45")}

## A side button's own sound, a little like what it opens (the user,
## 2026-12-13), by its cmp; the rest (Discard, a greyed one): a plain button's.
const SOUNDS := {"hub:jobs": "hub_list", "hub:inv": "hub_bag", "hub:market": "hub_market", "hub:codex": "hub_book", "draft:map": "hub_map", "hand:draw": "hub_draw"}

## Home's faces: id -> [emoji, label, colour ("" = flat, inert)].
@export var faces := {
	"roll": ["🎲", "Roll", "#3fb46c"], "shop": ["🛒", "Shop", "#122e3c"], "start": ["🛒", "Start", "#1f7a45"], "travel": ["🥾", "Travel", "#3aa9a0"],
	"lockin": ["🔒", "Lock In", "#8a5ce0"], "final": ["🏁", "End", "#e2b25a"], "map": ["🗺️", "Map", "#4d7cf2"],
	"close": ["⬅️", "Close", ""], "play": ["ui:play", "Play", "#1fb85a"], "hand": ["ui:play", "Back", "#1f7a45"],
	"pass": ["ui:pass", "Pass", "#35566b"], "pass_lit": ["ui:pass", "Pass", "#8a5ce0"],  # Play with nothing picked; lit: nothing left to fill the mat with
	 "gather": ["🧺", "Gather", "#3fb46c"], "wait": ["ui:play", "Next", ""],  # wait: the activities on the mat, inert
	"craft": ["🛠️", "Craft", "#8a5ce0"], "upgrade": ["🛠️", "Upgrade", "#8a5ce0"], "buy": ["🛒", "Buy", "#8a5ce0"], "open": ["🎁", "Open", "#8a5ce0"], "choose": ["🃏", "Choose", "#8a5ce0"], "add": ["🃏", "Take", "#8a5ce0"], "visit": ["🗺️", "Go", "#8a5ce0"], "begin": ["ui:play", "Start", "#1fb85a"], "next": ["ui:play", "Next", "#1f7a45"], "sell": ["🃏", "Sell", "#8a5ce0"], "done": ["✅", "Done", "#1f7a45"],  # Draft & Craft
}
@export var frame: Texture2D
@export var active_frame: Texture2D  # a lit side button (its panel is open)
@export var label_color := Color.WHITE
@export var active_label_color := Color("#ffe08a")

var face := "map"
var shop_glyph := ""  # the Shop face's icon: the station you're at (else its 🛒)
var greyed := false  # Home tapped and busy (the Lock-In count): grey, its tap ignored
var muted := false  # Play with nothing to play: its colour faded (the user, 2026-11-23)
var active := {}  # id -> true for a lit side button (its panel is open)
var badges := {}  # id -> text of its red badge ("!")
var via_air := false  # Travel by helicopter (off the paths): 🚁 instead of 🥾
var board := false  # Draft & Craft: BOARD's faces (app.sync_hub() sets it before show_state())
var shop := false  # at a Station Shop: SHOP's, set as board is
var back := false  # on one of its own screens: SHOP_BACK's too
var duel := false  # Duel Mode: DUEL's faces
var crafting := ""  # what the Craft face makes: Home is its "craft:<item>" to the tutorials
var hand := false  # a check with cards (CheckFlow._hand_tap() takes some taps)
var off := {}  # id -> true for a greyed side button (its tap still comes, the screen says why)

static var _ball: Shader


static func make() -> HubBar:
	return Tok.make(SCENE)


var _own := {}  # id -> [icon, label, cmp] as the scene has them (put back after a check)


func _ready() -> void:
	for s in SIDES:
		var b: Control = get_node(s[1])
		b.gui_input.connect(_tap.bind(s[0]))
		_own[s[0]] = [b.get_node("Icon").texture, b.get_node("Label").text, b.get_meta("cmp")]
	$Home.gui_input.connect(_tap.bind("home"))
	resized.connect(_build)
	_build()


## A button by id ("home", or a side one: inv, jobs, market, codex), e.g. for
## a tip's spotlight.
func button(id: String) -> Control:
	if id == "home":
		return $Home
	for s in SIDES:
		if s[0] == id:
			return get_node(s[1])
	return null


## Where a side button's centre is (in this bar's coordinates), e.g. for
## things flying into the Inventory.
func button_center(id: String) -> Vector2:
	var b := button(id)
	return get_global_transform().affine_inverse() * b.get_global_rect().get_center()  # the button itself (the hub fills the App: App coordinates)


## The same, in screen coordinates (for global_position).
func button_global_center(id: String) -> Vector2:
	return button(id).get_global_rect().get_center()


## introInvLit: a side button lit and drawn above everything (a window's dim
## included), glowing gold, while things fly into it; off puts it back.
func spotlight(id: String, on: bool) -> void:
	var b: Frame9 = button(id)
	b.z_index = 1 if on else 0
	b.texture = active_frame if on or active.get(id) else frame
	b.get_node("Label").add_theme_color_override("font_color", active_label_color if on or active.get(id) else label_color)
	var glow := b.get_node_or_null("Glow")
	if on and glow == null:
		glow = Panel.new()
		glow.name = "Glow"
		glow.show_behind_parent = true
		glow.mouse_filter = MOUSE_FILTER_IGNORE
		glow.add_theme_stylebox_override("panel", Tok.box(Color(1, 0.84, 0.47, 0.35), 14, 0, Color.BLACK, 14, 0, Color(1, 0.84, 0.47, 0.8)))
		glow.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		b.add_child(glow)
	elif not on and glow:
		glow.queue_free()


## A quick bounce as something lands in a button.
func punch(id: String) -> void:
	if Juice.calm():
		return
	var b := button(id)
	b.pivot_offset = b.size / 2
	var tw := Juice._tween(b, "scale")  # several landing close together: the bounce again
	b.scale = Vector2.ONE
	tw.tween_property(b, "scale", Vector2(1.32, 1.32), 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(b, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_SINE)


## Shows a new state: face, lit buttons, badges (and a check with cards:
## some greyed).
func show_state(new_face: String, new_active: Dictionary, new_badges: Dictionary, air := false, hand_on := false, new_off := {}) -> void:
	face = new_face
	active = new_active
	badges = new_badges
	via_air = air
	hand = hand_on
	off = new_off
	_build()


func _build() -> void:
	var top := size.y - H
	$Wood.position = Vector2(0, top)
	$Wood.size = Vector2(size.x, H)
	# Side buttons share what the Home circle leaves, 2px margins each side.
	var side_w := (size.x - (HOME_ROOM + 8)) / 4 - 4
	for i in 4:
		var x := 2.0 + i * (side_w + 4) + (HOME_ROOM + 8 if i >= 2 else 0.0)
		_side_button(SIDES[i][0], get_node(SIDES[i][1]), Rect2(x, top - 16.2, side_w, SIDE_H))
	_home_button(Vector2((size.x - HOME) / 2, top - 27.1))  # its label level with the side buttons'


func _side_button(id: String, b: Frame9, r: Rect2) -> void:
	b.texture = active_frame if active.get(id) else frame
	b.position = r.position
	b.size = r.size
	b.modulate = Color(0.6, 0.6, 0.6, 0.75) if off.get(id) else Color.WHITE
	var ic: TextureRect = b.get_node("Icon")
	var faces_now: Dictionary = DUEL if duel else HAND.merged(BOARD if board else {}) if hand else BOARD.merged(SHOP if shop else {}, true).merged(SHOP_BACK if back else {}, true) if board else {}
	var swap: bool = faces_now.has(id)
	ic.texture = _own[id][0] if not swap else load("res://assets/ui/" + faces_now[id][0]) if faces_now[id][0].contains(".") else Data.icon(faces_now[id][0])
	b.get_node("Label").text = faces_now[id][1] if swap else _own[id][1]
	b.set_meta("cmp", faces_now[id][2] if swap else _own[id][2])
	ic.flip_h = b.get_meta("cmp") == "shop:continue"
	if SOUNDS.has(b.get_meta("cmp")) and not off.get(id):
		b.set_meta("quiet", true)  # not a plain button's too (Juice)
	else:
		b.remove_meta("quiet")
	var back := b.get_node_or_null("Back") as Panel
	if back == null:
		back = Panel.new()
		back.name = "Back"
		back.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(back)
		b.move_child(back, 0)
	back.visible = BACKS.has(b.get_meta("cmp"))
	if back.visible:
		back.add_theme_stylebox_override("panel", Tok.box(BACKS[b.get_meta("cmp")], 5))
		back.position = Vector2.ONE * BACK_IN
		back.size = r.size - Vector2.ONE * 2 * BACK_IN
	var plus := ic.get_node_or_null("Plus")
	if plus:
		plus.free()
	if b.get_meta("cmp") == "hand:draw":  # Draw: a card with a gold "+"
		plus = Tok.label("+", 26, Tok.GOLD, 900)
		plus.name = "Plus"
		plus.add_theme_color_override("font_outline_color", Tok.PARCH_INK)
		plus.add_theme_constant_override("outline_size", 6)
		plus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		plus.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		plus.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		plus.mouse_filter = MOUSE_FILTER_IGNORE
		ic.add_child(plus)
	var tex := ic.texture
	ic.size = Vector2(42.0 * tex.get_width() / tex.get_height(), 42)
	ic.position = Vector2((r.size.x - ic.size.x) / 2, 9)
	b.get_node("Label").add_theme_color_override("font_color", active_label_color if active.get(id) else label_color)
	for c in b.get_children():
		if c.has_meta("badge"):
			c.queue_free()
	if badges.has(id):
		var bd := _badge(badges[id], Vector2(r.size.x / 2 + 22 - 17, 2))
		bd.set_meta("badge", true)
		b.add_child(bd)


func _home_button(at: Vector2) -> void:
	var f: Array = faces.get(face, faces.map)
	var b: Control = $Home
	b.position = at
	b.set_meta("cmp", "craft:" + crafting if face in ["craft", "upgrade"] and crafting != "" else "hub:home")
	$Home/Flat.visible = f[2] == ""  # Close: flat pale blue-grey, deliberately inert
	$Home/Ball.visible = f[2] != ""
	if f[2] != "":
		var c := Color("#8e8e8e") if greyed else Color("#5d6662") if muted else Color(f[2])  # muted: plainly grey, its face faded (the user, 2026-12-10)
		if _ball == null:
			_ball = load("res://ui/theme/ball.gdshader")
		var m := ShaderMaterial.new()
		m.shader = _ball
		m.set_shader_parameter("light", c.lerp(Color.WHITE, 0.45))
		m.set_shader_parameter("base", c)
		m.set_shader_parameter("dark", c.lerp(Color.BLACK, 0.25))
		$Home/Ball.material = m
	var glyph: String = "🚁" if face == "travel" and via_air else shop_glyph if face in ["shop", "start"] and shop_glyph != "" else f[0]
	var tex := Data.icon(glyph)
	$Home/Icon.texture = tex
	$Home/Icon.visible = tex != null
	$Home/Glyph.visible = tex == null  # shortcut: no Noto image yet for this face's emoji; the font's (desktop only)
	$Home/Glyph.text = glyph
	$Home/Icon.modulate.a = 0.45 if muted and f[2] != "" else 1.0
	$Home/Label.modulate.a = 0.55 if muted and f[2] != "" else 1.0
	var light_label := face in ["craft", "upgrade", "buy", "open", "choose", "add", "visit", "next", "sell", "done", "shop", "map", "travel", "play", "pass", "pass_lit", "hand", "start"]  # white on a black shadow (Travel too, and Play on its dark green: the user, 2026-11-26)
	var l: Label = $Home/Label
	l.text = f[1]
	l.add_theme_color_override("font_color", Color.WHITE if light_label else Color.BLACK)
	l.add_theme_color_override("font_shadow_color", Color.BLACK if light_label else Color.TRANSPARENT)


func _label(text: String, px: float, color: Color, shadow := true) -> Label:
	var l := Tok.label(text, px, color, 800)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if shadow:
		l.add_theme_color_override("font_shadow_color", Color.BLACK)
		l.add_theme_constant_override("shadow_offset_y", 1)
	return l


## The red "!" bubble.
static func _badge(text: String, at: Vector2) -> Control:
	var l := Tok.label(text, 10, Color.WHITE, 800)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_stylebox_override("normal", Tok.box(Tok.BAD, 8.5, 2, Tok.CARD))
	l.position = at - Vector2(2, 2)
	l.size = Vector2(17 + 4, 17 + 4)
	return l


func _tap(ev: InputEvent, id: String) -> void:
	if Tap.tap(ev):
		var b := button(id)
		if b.has_meta("quiet"):
			var sound: String = SOUNDS[b.get_meta("cmp")]
			Sfx.play(sound)
		pressed.emit(id)
