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
	var y := _window()
	nice.position = Vector2((size.x - nice.size.x) / 2, y)
	add_child(nice)
	for c: Control in _things:
		c.pivot_offset = c.size / 2


## One parchment window, "You Found:", for everything found at once (the user, 2026-12-19: one look, several
## nodes' finds together): the cards in rows of up to 3, then the elements. Returns Nice's top, on its bottom edge.
func _window() -> float:
	var w := minf(340 * Tok.up(1.2), size.x - 40)
	var gap := 12.0
	var per_c := mini(3, cards.size())
	var cw := 0.0
	var holds: Array = []
	var ch := 0.0
	if per_c > 0:
		cw = minf((150.0 if per_c == 1 else 118.0 if per_c == 2 else 92.0) * Tok.up(1.25), (w - 40 - gap * (per_c - 1)) / per_c)
		for i in cards.size():
			var level: int = _levels[i]
			var c := CardPop.side_card(cards[i], cw)
			var card: Panel = c.get_node("Card")
			if level > 0:  # silver or gold, as it will be
				var face: StyleBoxFlat = card.get_theme_stylebox("panel").duplicate()
				face.bg_color = ItemCard.LEVELS[level]
				card.add_theme_stylebox_override("panel", face)
				card.get_node("Pts/Num").text = str(int(Mat.card(Game.state, cards[i], level).points))
			var hold := Control.new()  # its own size: what flies
			hold.size = c.size * c.scale
			ch = hold.size.y
			hold.set_meta("cmp", "prize:" + cards[i])
			hold.add_child(c)
			if _up[i]:
				var up := ItemCard.up_tag(level)
				up.position = Vector2((cw - up.size.x) / 2, -11)
				hold.add_child(up)
			holds.append(hold)
	var crows := ceili(cards.size() / float(per_c)) if per_c > 0 else 0
	var px := DISC * Tok.up(1.35)
	var per := maxi(1, int((w - 40 + gap) / (px + gap)))  # rows inside the box, never past it (the user, 2026-12-17)
	var rows := ceili(suits.size() / float(per)) if not suits.is_empty() else 0
	var cards_h := crows * ch + maxf(0, crows - 1) * gap + (16.0 if crows > 0 else 0.0)  # room for the up tags
	var elems_h := rows * px + maxf(0, rows - 1) * gap
	var both := gap if crows > 0 and rows > 0 else 0.0
	var win: ParchmentWindow = Tok.make("res://ui/pieces/parchment_window.tscn")
	win.title = "You Found:"
	win.size = Vector2(w, 72 + cards_h + both + elems_h + 22 + RoundButton.D / 2 + 22)
	win.position = ((size - Vector2(0, HubBar.H) - win.size) / 2).round()
	win.position.y = maxf(10, win.position.y)
	win.set_meta("cmp", "prize:found")
	add_child(win)
	var y := win.position.y + 72 + (16.0 if crows > 0 else 0.0)
	for i in holds.size():
		var row := i / per_c
		var in_row := mini(per_c, cards.size() - row * per_c)
		var hold: Control = holds[i]
		hold.position = Vector2((size.x - in_row * cw - (in_row - 1) * gap) / 2 + (i % per_c) * (cw + gap), y + row * (ch + gap))
		add_child(hold)
		_things.append(hold)
	y += cards_h - (16.0 if crows > 0 else 0.0) + both
	for i in suits.size():
		var su: String = suits[i]
		var row := i / per
		var in_row := mini(per, suits.size() - row * per)
		var c: Control = LockInReward.unknown_square(px) if su == "?" else Tok.icon("suitdisc:" + su, px)
		c.position = Vector2((size.x - in_row * px - (in_row - 1) * gap) / 2 + (i % per) * (px + gap), y + row * (px + gap))
		c.size = Vector2(px, px)
		add_child(c)
		_things.append(c)
	return win.position.y + win.size.y - RoundButton.D / 2 - 10  # the frame draws 10px inside its box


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
