## Draft & Craft: what was found on the way along the map (the user,
## 2026-12-13): the nodes' cards (DraftPath.prize()) fanned out as a pack's
## are at the start, their elements or "?" in a little window under them. All
## the nodes passed at once in one window (the user, 2026-12-17). A gift:
## nothing to choose, Nice and it all flies into the Inventory.
class_name CardPrize
extends Control

const DISC := 62.0  # an element in the window

var cards: Array = []
var suits: Array = []  # or elements, theirs already: "?" or a suit each
var _levels: Array = []  # each card's level once taken
var _up: Array = []  # each card: in the deck before (a level up)
var _then: Callable
var _things: Array = []  # what flies
var _taken := false


## Every node's cards waiting, and `suits` (elements or "?", paid already):
## taken now, shown in one window; then `then`.
static func run(app: App, then := Callable(), suits := []) -> void:
	var w := CardPrize.new()
	w.suits = suits.duplicate()
	while not DraftPath.prize(Game.state).is_empty():
		var p := DraftPath.prize(Game.state)
		for n in p.cards.filter(func(n): return Draft.can_take(Game.state, n)):
			w.cards.append(n)
			w._levels.append(Draft.next_level(Game.state, n, p))
			w._up.append(Game.state.items.has(n))
		w.suits += Game.draft_do(DraftPath.take_prize).map(func(g): return g.sym)  # all gold already: elements instead
	if w.cards.is_empty() and w.suits.is_empty():
		w.free()
		if then.is_valid():
			then.call()
		return
	w._then = then
	w._open(app)


## A node's elements or "?" (DraftPath.new_nodes()), paid already, as suits.
static func node_suits(node: Dictionary) -> Array:
	var out := []
	out.resize(int(node.n))
	out.fill("?" if node.k == "unknown" else node.suit)
	return out


func _open(app: App) -> void:
	size = app.size
	set_meta("cmp", "draft:prize")
	Game.ctx.prize = true  # taken already: the mat's choices wait for Nice
	app.add_child(self)
	app.sync_hub()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	Sfx.play("chime")
	resized.connect(_build)
	_build()
	if not Juice.on():
		return
	modulate.a = 0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.2)
	for i in _things.size():  # one after another
		var c: Control = _things[i]
		c.scale = Vector2.ZERO
		c.create_tween().tween_property(c, "scale", Vector2.ONE, 0.4).set_delay(0.15 + i * 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _build() -> void:
	if _taken:
		return
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_things.clear()
	var dim := ColorRect.new()
	dim.color = Color(4 / 255.0, 6 / 255.0, 10 / 255.0, 0.8 if suits.is_empty() else 0.55)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	dim.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(dim)
	var nice := RoundButton.make("Nice")
	nice.name = "Close"  # Android's Back presses it
	nice.set_meta("cmp", "prize:nice")
	nice.pressed.connect(_take)
	var y := _fan() if not cards.is_empty() else -1.0
	if not suits.is_empty():
		y = _window(y)
	nice.position = Vector2((size.x - nice.size.x) / 2, y)
	add_child(nice)
	for c: Control in _things:
		c.pivot_offset = c.size / 2
		Juice._ignore_mouse(c)


## The elements in a parchment window, centred or at top. Returns the button's top: on its bottom edge.
func _window(top := -1.0) -> float:
	var px := DISC * Tok.up(1.35)
	var gap := 12.0
	var w := minf(340 * Tok.up(1.2), size.x - 40)
	var per := maxi(1, int((w - 40 + gap) / (px + gap)))  # rows inside the box, never past it (the user, 2026-12-17)
	var rows := ceili(suits.size() / float(per)) if not suits.is_empty() else 1
	var win: ParchmentWindow = Tok.make("res://ui/pieces/parchment_window.tscn")
	win.title = "You Found:" if cards.is_empty() else "Elements"
	win.size = Vector2(w, 72 + rows * px + (rows - 1) * gap + 22 + RoundButton.D / 2 + 22)
	win.position = ((size - Vector2(0, HubBar.H) - win.size) / 2).round()
	if top >= 0:
		win.position.y = minf(top, size.y - HubBar.H - win.size.y - 10)
	win.set_meta("cmp", "prize:found")
	add_child(win)
	for i in suits.size():
		var su: String = suits[i]
		var row := i / per
		var in_row := mini(per, suits.size() - row * per)
		var c: Control = LockInReward.unknown_square(px) if su == "?" else Tok.icon("suitdisc:" + su, px)
		c.position = Vector2((size.x - in_row * px - (in_row - 1) * gap) / 2 + (i % per) * (px + gap), win.position.y + 76 + row * (px + gap))
		c.size = Vector2(px, px)
		add_child(c)
		_things.append(c)
	return win.position.y + win.size.y - RoundButton.D / 2 - 10  # the frame draws 10px inside its box


## The cards fanned out, as DraftScreen.reveal()'s. Returns the button's top, under them.
func _fan() -> float:
	var n := cards.size()
	var mid_y := size.y * (0.42 if suits.is_empty() else 0.3)  # the elements' window under them
	var w := minf(170.0 * Tok.up(1.35), (size.x - 56) / (1 + 0.7 * (n - 1)))
	var mid := (n - 1) / 2.0
	var h := 0.0
	for i in n:
		var level: int = _levels[i]
		var c := CardPop.side_card(cards[i], w)
		var card: Panel = c.get_node("Card")
		if level > 0:  # silver or gold, as it will be
			var face: StyleBoxFlat = card.get_theme_stylebox("panel").duplicate()
			face.bg_color = ItemCard.LEVELS[level]
			card.add_theme_stylebox_override("panel", face)
			card.get_node("Pts/Num").text = str(int(Mat.card(Game.state, cards[i], level).points))
		var hold := Control.new()  # its own size: what turns and flies
		hold.size = c.size * c.scale
		h = hold.size.y
		hold.position = Vector2(size.x / 2 + (i - mid) * w * 0.7 - w / 2, mid_y - h / 2 + pow(i - mid, 2) * 10)
		hold.rotation = deg_to_rad((i - mid) * 6)
		hold.set_meta("cmp", "prize:" + cards[i])
		hold.add_child(c)
		if _up[i]:
			var up := ItemCard.up_tag(level)
			up.position = Vector2((w - up.size.x) / 2, -11)
			hold.add_child(up)
		add_child(hold)
		_things.append(hold)
	var t := Tok.label("You Found:", 30, Tok.GLOW, 900)
	t.add_theme_color_override("font_shadow_color", Color.BLACK)
	t.add_theme_constant_override("shadow_offset_y", 3)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.size = Vector2(size.x, 40)
	t.position = Vector2(0, mid_y - h / 2 - 76)
	add_child(t)
	return mid_y + h / 2 + (24.0 if not suits.is_empty() else 46.0)


func _take() -> void:
	if _taken:
		return
	_taken = true
	Game.ctx.erase("prize")
	Juice.buzz()
	Sfx.play("coin")
	for c in get_children():
		if not c in _things:
			c.create_tween().tween_property(c, "modulate:a", 0.0, 0.22)
	Juice.to_inventory(_things, func():
		queue_free()
		if _then.is_valid():
			_then.call())
