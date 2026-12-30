## Duel Mode's screen (the rules: Duel): the player's goals (the capstone and the pinned item, their parts ticked off) along
## the top, the robot's display under them, the river of 5 shared cards in the middle, the
## player's display under it, on Draft & Craft's wooden hub (HubBar.DUEL): Restart, Inventory, Pass,
## Break Down, Merge. It lies over the run like a menu (App.hold_run), which it never touches: the game
## is kept in Progress.prefs.duel, so one left goes on when the mode is picked again.
## The layout is ui/screens/duel.tscn; _lay_out() fits it to the screen, _redraw() fills it.
class_name DuelScreen
extends Control

const SCENE := "res://ui/screens/duel.tscn"
const PAD := 7.0  # a display's padding, its border in it
const GAP := 5.0  # between slots
const CARD := 1.4  # a slot's height to its width
const RIVER_CARD := 1.62  # a river card's
const RIVER_GAP := 8.0
const TOP := 46.0  # the scores' line
const GOALS := 34.0  # the goals' line
const PART := 25.0  # a goal's part on it
const MORE := 3  # merges listed besides those that lead to a goal
const CHIPS := 36.0
const FOOT := HubBar.H + 24  # the hub, and its raised middle button
const SIDE := 18.0  # beside the inventory's rows, as the deck's list
const THINK := 0.9  # the robot, before each step
const NEED := 20.0  # an element a river card still needs
const FLY := 0.3  # a card from the river to a display
const WHO := ["You", "Robot"]

var game: Dictionary
var nodes := [{}, {}]  # each display's cards: {name: node}
var _river := []  # its 5 cards on screen (null: none left)
var _breaking := false  # the player picks the card to break down
var _later := Staged.new()  # the inventory's rows past the first few
var _think: Tween  # the robot's next step
var _scores := [-1, -1]


## Goes on with the game left, or starts one.
static func show_on(app: App) -> DuelScreen:
	var d: DuelScreen = Tok.make(SCENE)
	d.size = app.size
	app.dip()
	app.add_child(d)
	app.hold_run(d)
	return d


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	$RobotHead/Icon.texture = Data.icon("🤖")
	$Close.gui_input.connect(func(ev): if Tap.tap(ev): _leave())
	$Hub.duel = true
	$Hub.pressed.connect(_hub)
	add_child(_later)
	for m in [$RobotMat, $YouMat]:
		m.add_theme_stylebox_override("panel", Tok.box(Color("#cda874"), 14, 2, Color("#a67c4a")))
	resized.connect(_redraw)
	var kept = Progress.prefs.get("duel")
	game = kept if kept is Dictionary and kept.has("decks") and not Duel.done(kept) else Duel.fresh()
	$RobotHead/Goal.gui_input.connect(func(ev): if Tap.tap(ev) and game.offer.is_empty(): _show_goal(Duel.ROBOT, game.sides[Duel.ROBOT].cap))
	_changed()
	_offer.call_deferred()


func restart() -> void:
	game = Duel.fresh()
	_scores = [-1, -1]
	_changed()
	_offer()


## The capstones to choose from, before anything else.
func _offer() -> void:
	if game.offer.is_empty() or not is_inside_tree():
		return
	MergeList.ask(App.current, game.offer.map(func(n): return {"name": n, "items": Duel.parts(n), "fits": true}), func(r):
		Duel.choose(game, r.name)
		Sfx.play("pick")
		_changed()
		_say_age(), {"title": "Your Capstone", "must": true})


## A new age: its number over the river for a moment.
func _say_age() -> void:
	if not Juice.on():
		return
	var l := Tok.label("Age %d" % game.age, 40, Color.WHITE, 900)
	l.add_theme_color_override("font_outline_color", Color("#0b2a40"))
	l.add_theme_constant_override("outline_size", 12)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_put(l, $River.get_rect())
	l.z_index = 20
	add_child(l)
	Juice.pop(l, 0.0, 0.5)
	var tw := l.create_tween()
	tw.tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.7)
	tw.tween_callback(l.queue_free)


## A goal's parts; the player's own can be crafted there, the pinned one changed.
func _show_goal(who: int, goal: String) -> void:
	var d := DuelGoal.show_on(App.current, game, who, goal, func(n): if my_turn(): craft(n))
	d.pressed.connect(func(b): if b == "Change":
		d.close()
		_pin())


## The tier 3 items to pick one from, as the deck's list, the most points first.
func _pin() -> void:
	var side: Dictionary = game.sides[Duel.YOU]
	var d := ParchDialog.open(App.current, EndGame.DECK_LIST)
	d.get_node("Window").title = "Pin an Item"
	d.get_node("Window/Content/Count").visible = false
	var cards: Array = Data.t("MAT_CARDS").filter(func(m): return m.tier == Duel.TIERS[-1] and not side.had.has(m.name))
	cards.sort_custom(func(a, b): return a.points > b.points)
	var w := floorf((minf(d.max_width, d.size.x - d.side_margin * 2) - 44 - 16) / 3)
	var grid: GridContainer = d.get_node("Window/Content/Scroll/Grid")
	var later := Staged.new()
	d.add_child(later)
	for m in cards:
		var slot := Control.new()
		slot.custom_minimum_size = Vector2(w, w * 1.05)
		slot.mouse_filter = MOUSE_FILTER_PASS  # a drag scrolls the list
		slot.set_meta("cmp", "pin:" + m.name)
		slot.gui_input.connect(func(ev): if Tap.tap(ev):
			side.pin = m.name
			d.close()
			Sfx.play("pick")
			_changed())
		grid.add_child(slot)
		later.add(func():
			var card := ItemCard.make(m.name, {"level": 0})
			card.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
			Juice._ignore_mouse(card)
			slot.add_child(card))
	d.get_node("Window/Content/Scroll").custom_minimum_size = Vector2(w * 3 + 16, d.size.y * 0.6)


## The hub's buttons (a greyed one's tap comes too).
func _hub(id: String) -> void:
	if $Hub.off.get(id) or id == "home" and $Hub.greyed:
		return
	match id:
		"jobs":
			ConfirmDialog.ask(App.current, "Start a new duel?", restart)
		"inv":
			_show_bag(not $Bag.visible)
		"market":
			_breaking = not _breaking
			_redraw()
		"codex":
			_choose()
		"home":
			if $Bag.visible:
				_show_bag(false)
			elif game.over:
				_go_on()
			else:
				Duel.pass_turn(game)
				_changed()


## The player's inventory over the displays, in the rows of Draft & Craft's deck, the most points first.
func _show_bag(on: bool) -> void:
	$Bag.visible = on
	_sync_hub()
	_later.clear()
	_clear($Bag/Scroll/List)
	if not on:
		return
	var side: Dictionary = game.sides[Duel.YOU]
	$Bag/Head.text = "Your Inventory  %d" % side.had.size()
	$Bag/Scroll.scroll_vertical = 0
	var step := StationScreen.WIDE_ROW_H + 6
	var names := Util.stable_sort(side.had, func(a, b): return int(Catalog.mat_card(b).points - Catalog.mat_card(a).points))
	var at := [0.0]  # the next row's top: Planet's is taller
	$Bag/Scroll/List.custom_minimum_size = Vector2(size.x, names.size() * step + 40)
	for i in names.size():
		var build := func():
			var row := StationScreen.wide_row(names[i], size.x - 2 * SIDE, false, true, side)
			Juice._ignore_mouse(row)
			row.position = Vector2(SIDE, at[0])
			row.set_meta("cmp", "had:" + names[i])
			$Bag/Scroll/List.add_child(row)
			at[0] += row.size.y + 6
			$Bag/Scroll/List.custom_minimum_size.y = at[0] + (names.size() - i - 1) * step + 40
		if i * step < size.y:
			build.call()
		else:
			_later.add(build)


func _sync_hub() -> void:
	var bag: bool = $Bag.visible
	var mine := my_turn() and not bag
	$Hub.greyed = not (mine or bag or game.over)
	$Hub.show_state("close" if bag else ("begin" if Duel.done(game) else "next") if game.over else "pass", {"inv": bag, "market": _breaking}, {}, false, false,
		{"market": not (mine and Duel.can_break(game)), "codex": not (mine and Duel.choices(Duel.on(game)).any(func(r): return r.fits))})


## From the end of an age: the next one, or a new duel.
func _go_on() -> void:
	if Duel.done(game):
		restart()
		return
	Duel.next_age(game)
	_scores = [-1, -1]
	_changed()
	_say_age()


func _leave() -> void:
	App.current.dip()
	App.current.show_welcome()
	queue_free()
	hide()


func my_turn() -> bool:
	return not game.over and game.offer.is_empty() and int(game.turn) == Duel.YOU


## After every step: kept, drawn, and the robot's turn (or that of a player who can do nothing) goes on by itself.
func _changed() -> void:
	_breaking = false
	Progress.prefs.duel = game
	Progress.save_all()
	_redraw()
	if _think:
		_think.kill()
	if not game.over and game.offer.is_empty() and (int(game.turn) == Duel.ROBOT or not Duel.can_act(game)):
		_think = create_tween()
		_think.tween_callback(_auto).set_delay(THINK)


func _auto() -> void:
	var step := Duel.robot_step(game) if int(game.turn) == Duel.ROBOT else {}
	if step.has("merge"):
		merge(step.merge)
	elif step.has("take"):
		take(step.take)
	elif step.has("craft"):
		craft(step.craft)
	elif step.has("break"):
		break_down(step.break)
	else:
		Duel.pass_turn(game)
		_changed()


## The player on takes the river's i-th card: it flies onto their display, the next one turns up.
func take(i: int) -> void:
	var who := int(game.turn)
	var name := Duel.card(game, i)
	var from: Rect2 = _river[i].get_global_rect()
	if not Duel.take(game, i):
		return
	_changed()
	Sfx.play("pick")
	Juice.buzz()
	if not Juice.on():
		return
	var c: Control = nodes[who][name]
	var to := c.position
	c.z_index = 10
	c.pivot_offset = Vector2.ZERO
	c.position = c.get_parent().get_global_transform().affine_inverse() * from.position
	c.scale = Vector2.ONE * from.size.x / c.size.x
	var tw := c.create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "position", to, FLY)
	tw.tween_property(c, "scale", Vector2.ONE, FLY)
	tw.chain().tween_callback(func(): c.z_index = 0)
	if _river[i]:
		Juice.pop(_river[i], FLY * 0.5, 0.7)


## The player on breaks the river's i-th card down: a wild element bursts out of it to their others.
func break_down(i: int) -> void:
	var who := int(game.turn)
	var from: Vector2 = _river[i].get_global_rect().get_center()
	if not Duel.break_down(game, i):
		return
	_changed()
	Sfx.play("pick")
	Juice.buzz()
	if not Juice.on():
		return
	var to := Vector2.ZERO  # the "?" of their stock
	for ring: Control in get_node(WHO[who] + "Chips").find_children("*", "Control", true, false):
		if ring.get_meta("cmp", "") == "suits:ring:?":
			to = ring.get_global_rect().get_center()
	_fly(element("?", NEED * 1.6), from, to)
	if _river[i]:
		Juice.pop(_river[i], FLY * 0.5, 0.7)


## A picture flies from one middle to another (global).
func _fly(pic: Control, from: Vector2, to: Vector2, secs := FLY) -> void:
	pic.top_level = true
	pic.z_index = 20
	add_child(pic)
	pic.global_position = from - pic.size / 2
	var tw := pic.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(pic, "global_position", to - pic.size / 2, secs)
	tw.tween_callback(pic.queue_free)


## Where a player's inventory is.
func _bag(who: int) -> Rect2:
	return $Hub.button("inv").get_global_rect() if who == Duel.YOU else $RobotHead/Icon.get_global_rect()


## The player on crafts an item of an earlier age: it goes into their inventory.
func craft(name: String) -> void:
	var who := int(game.turn)
	if not Duel.craft(game, name):
		return
	_changed()
	Sfx.play("craft")
	Juice.buzz()
	if Juice.on():
		_fly(Tok.icon(Data.t("ITEM_EMOJI")[name], 56), $River.get_global_rect().get_center(), _bag(who).get_center(), 0.5)


## The player on merges parts into this item, or finishes their capstone: it flies to their stars.
func merge(name: String) -> void:
	var who := int(game.turn)
	if name == game.sides[who].cap:
		if not Duel.merge(game, name):
			return
		_changed()
		Sfx.play("craft")
		Juice.buzz()
		if Juice.on():
			var wins: Control = get_node(WHO[who] + "Head/Wins")
			_fly(Tok.icon(Data.t("ITEM_EMOJI")[name], 72), $River.get_global_rect().get_center(), wins.get_global_rect().get_center(), 0.6)
			Juice.pop(wins, 0.6)
		return
	var row: Array = DraftMerge.options(Duel.on(game)).filter(func(r): return r.name == name)
	if row.is_empty():
		return
	var parts: Array = row[0].items
	var bag := _bag(who)
	var from := parts.map(func(n): return nodes[who][n].get_global_rect() if nodes[who].has(n) else bag)
	if not Duel.merge(game, name):
		return
	_changed()
	Sfx.play("craft")
	Juice.buzz()
	MatMerge.join(parts, from, nodes[who][name], true)


func _choose() -> void:
	if my_turn():
		var all := Duel.choices(Duel.on(game))
		MergeList.ask(App.current, all, func(r): if my_turn(): merge(r.name), {"most": all.filter(func(r): return r.has("goal")).size() + MORE})


# ---- drawing

## The displays as wide as the screen, or less where it isn't tall enough; the river gets the room left.
func _lay_out() -> void:
	var w := size.x - 12
	while w > 200 and TOP + GOALS + 2 * (CHIPS + _mat_h(w)) + _river_h(w) + 12 + FOOT > size.y:
		w -= 4
	var x := (size.x - w) / 2
	var h := _mat_h(w)
	_put($Goals, Rect2(6, TOP, size.x - 12, GOALS))
	_put($RobotChips, Rect2(6, TOP + GOALS, size.x - 12, CHIPS))
	_put($RobotMat, Rect2(x, TOP + GOALS + CHIPS, w, h))
	var foot := size.y - FOOT - CHIPS
	_put($YouChips, Rect2(6, foot, size.x - 12, CHIPS))
	_put($YouMat, Rect2(x, foot - h, w, h))
	var top := TOP + GOALS + CHIPS + h
	_put($River, Rect2(x, (top + foot - h - _river_h(w)) / 2, w, _river_h(w)))
	_put($End, $River.get_rect())
	$Close.position = Vector2(size.x - 6 - $Close.size.x, 6)
	$Deck.position = $Close.position - Vector2($Deck.size.x + 2, 0)
	var k := minf(1.0, ($Deck.position.x - 8) / ($RobotHead.get_combined_minimum_size().x + 10 + $YouHead.get_combined_minimum_size().x + 6))  # long scores: all of it smaller
	for head: Control in [$RobotHead, $YouHead]:
		head.scale = Vector2.ONE * k
	_put($RobotHead, Rect2(8, 6 + 19 * (1 - k), 0, 38))
	_put($YouHead, Rect2(8 + ($RobotHead.size.x + 10) * k, 6 + 19 * (1 - k), 0, 38))
	_put($Bag, Rect2(0, 0, size.x, size.y - HubBar.H))


static func _put(c: Control, r: Rect2) -> void:
	c.position = r.position
	c.size = r.size


func _mat_h(w: float) -> float:
	return 2 * PAD + 2 * _col(w) * CARD + GAP


func _col(w: float) -> float:
	return (w - 2 * PAD - 3 * GAP) / 4


func _river_h(w: float) -> float:
	return (w - 4 * RIVER_GAP) / 5 * RIVER_CARD + 14  # the gain's pill under it


func _redraw() -> void:
	_lay_out()
	for who in 2:
		_head(who)
	_lay_out()  # the second score stands beside the first
	for who in 2:
		_side(who)
	_goals()
	_draw_river()
	$Deck/Count.text = str(game.deck.size())
	_sync_hub()
	$River.visible = not game.over
	$End.visible = game.over
	if game.over:
		var all := Duel.done(game)
		var who := Duel.champion(game) if all else Duel.winner(game)
		$End/Won.text = "It's a tie!" if who < 0 else ("You win!" if who == Duel.YOU else "The robot wins!") if all else "Age %d is yours!" % game.age if who == Duel.YOU else "Age %d is the robot's!" % game.age


## Emptied for the next drawing; a node may be in the middle of its own tap: freed after it.
static func _clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()


## A player's score, lit in their turn, their stars, and the robot's capstone with how many of its parts it has.
func _head(who: int) -> void:
	var head: Control = get_node(WHO[who] + "Head")
	var on: bool = game.over or int(game.turn) == who
	var total := int(Duel.score(game.sides[who]).total)
	var score: Label = head.get_node("Score")
	var pill := Tok.box(Tok.GOLD_SOFT, 999, 2.5 if on else 1.5, Tok.GOLD)
	pill.content_margin_left = 10
	pill.content_margin_right = 10
	score.add_theme_stylebox_override("normal", pill)
	score.add_theme_color_override("font_color", Tok.GOLD)
	score.text = Util.thousands(total)
	head.modulate.a = 1.0 if on else 0.6
	if _scores[who] >= 0 and _scores[who] != total and Juice.on():
		Juice.pop(score, 0.0, 0.7)
	_scores[who] = total
	var wins: Control = head.get_node("Wins")
	_clear(wins)
	var star := Tok.star(Tok.STAR_GOLD if int(game.stars[who]) > 0 else Color(1, 1, 1, 0.25), 18)
	star.position = Vector2(0, 10)
	wins.add_child(star)
	var n := Tok.label(str(int(game.stars[who])), 14, Color.WHITE, 900)
	n.position = Vector2(19, 9)
	wins.add_child(n)
	if who == Duel.YOU:
		return
	var goal: Control = head.get_node("Goal")
	_clear(goal)
	var cap: String = game.sides[who].cap
	if cap != "":
		var pic := Tok.icon(Data.t("ITEM_EMOJI")[cap], 26)
		pic.position = Vector2(0, 6)
		goal.add_child(pic)
		if game.sides[who].capped:
			goal.add_child(_ticked(Vector2(17, 18)))
		else:
			goal.add_child(StationScreen.count_bubble(Duel.parts(cap).filter(func(p): return game.sides[who].had.has(p)).size(), Vector2(17, 0), 0.9))


static func _ticked(at: Vector2) -> Control:
	var t := Tok.tick(Color.WHITE, 14, Tok.OK)
	t.position = at
	return t


## The player's goals: the capstone and its parts, then the pinned item and its own, or the pin.
func _goals() -> void:
	_clear($Goals)
	var side: Dictionary = game.sides[Duel.YOU]
	if side.cap == "":
		return
	var goals := [side.cap] + ([side.pin] if side.pin != "" else [])
	var n: int = goals.reduce(func(a, g): return a + (0 if g == side.cap and side.capped else Duel.parts(g).size()), 0)
	var part := minf(PART, ($Goals.size.x - goals.size() * 44 - (0.0 if side.pin != "" else 40.0)) / maxf(1, n))
	var x := 0.0
	for g in goals:
		var box := Panel.new()
		var ready: bool = g == side.cap and my_turn() and Duel.can_finish(side)
		box.add_theme_stylebox_override("panel", Tok.box(Tok.GOLD_BRIGHT if ready else Color("#0f2733"), 10, 1.5, Tok.GOLD))
		box.position = Vector2(x, 0)
		box.set_meta("cmp", "goals:cap" if g == side.cap else "goals:pin")
		var pic := Tok.icon(Data.t("ITEM_EMOJI")[g], 28)
		pic.position = Vector2(4, 2)
		box.add_child(pic)
		var at := 36.0
		if g == side.cap and side.capped:
			box.add_child(_ticked(Vector2(22, 17)))
		else:
			for p in Duel.parts(g):
				var ic := Tok.icon(Data.t("ITEM_EMOJI")[p], part - 3)
				ic.position = Vector2(at, (GOALS - 2 - ic.size.y) / 2)
				box.add_child(ic)
				if side.had.has(p):
					box.add_child(_ticked(ic.position + ic.size - Vector2(12, 11)))
				else:
					ic.modulate.a = 0.4
				at += part
		box.size = Vector2(at + 2, GOALS - 2)
		Juice._ignore_mouse(box)
		box.mouse_filter = MOUSE_FILTER_STOP
		box.gui_input.connect(func(ev): if Tap.tap(ev):
			if ready:
				merge(g)
			else:
				_show_goal(Duel.YOU, g))
		$Goals.add_child(box)
		x += box.size.x + 6
	if side.pin == "":
		var pin := MatChips._icon_circle("📌", Color("#0f2733"), Tok.GOLD, 1.5)
		pin.scale = Vector2.ONE * (GOALS - 4) / pin.size.x
		pin.position = Vector2(x, 1)
		Juice._ignore_mouse(pin)
		pin.mouse_filter = MOUSE_FILTER_STOP
		Tok.grow_hit(pin, 6)
		pin.set_meta("cmp", "goals:add")
		pin.gui_input.connect(func(ev): if Tap.tap(ev): _pin())
		$Goals.add_child(pin)


func _side(who: int) -> void:
	var side: Dictionary = game.sides[who]
	var active: bool = not game.over and int(game.turn) == who
	var sc := Duel.score(side)
	_chips(get_node(WHO[who] + "Chips"), sc, Duel.mana(side))
	var page: Panel = get_node(WHO[who] + "Mat")
	_clear(page)
	var empties := _cards(who, side, sc, page)
	if who == Duel.YOU and active:
		if Duel.choices(side).any(func(r): return r.fits):
			MatMerge.spots(page, empties, _choose)


## The elements a side has, as Draft & Craft shows them under its display, and the combos on this one, in one row.
func _chips(row: Control, sc: Dictionary, mana: Dictionary) -> void:
	_clear(row)
	var held := mana.merged({"?": mana.wild})
	var stock := StationScreen.suit_pill(Vector2(row.size.x, CHIPS / 2), func(): pass, held)
	Juice._ignore_mouse(stock)
	row.add_child(stock)
	var chips := MatChips.combo_chips(sc, false).filter(func(c): return not c.has_meta("cap"))
	var fit := MatChips.row_fit(chips, stock.position.x, 6.0)
	var x := 0.0
	for c: Control in chips:
		if fit.k < 1.0:
			c = MatChips._bigger(c, fit.k)
			MatChips.floor_counts(c, 1.0)
		c.position = Vector2(x, 2)
		c.size = c.custom_minimum_size
		Juice._ignore_mouse(c)
		row.add_child(c)
		x += c.size.x + fit.gap * fit.k


## A display's slots and cards; returns the open spots.
func _cards(who: int, side: Dictionary, sc: Dictionary, page: Control) -> Array:
	nodes[who] = {}
	var cards := Mat.on_mat(side)
	var pack := Mat.pack(cards, Duel.STAGE, Mat.mods(side))
	var col := _col(page.size.x)
	var row := col * CARD
	var half := (row - 2) / 2
	var in_combo := MatChips.combo_members(cards, sc)
	var suits: Array = sc.combos.suit.map(func(g): return g.name)
	var stations: Array = sc.combos.station.map(func(g): return g.name)
	var empties := []
	var add := func(c: Dictionary, mini: bool, r: Rect2) -> void:
		var b := BandCard.of(c.name, {"plain": true, "mini": mini, "complete": sc.completeNames.has(c.name), "x": sc.get("mergeX", 2) if sc.get("merged", []).has(c.name) else 2,
			"lit_suits": suits, "lit_stations": stations, "combo": in_combo.has(c.name)})
		b.position = r.position
		b.size = r.size
		b.mouse_filter = MOUSE_FILTER_IGNORE
		page.add_child(b)
		nodes[who][c.name] = b
	for i in pack.slot.size():
		var sl: Dictionary = pack.slot[i]
		var at := Vector2(PAD + i % int(pack.L.cols) * (col + GAP), PAD + i / int(pack.L.cols) * (row + GAP))
		var whole := Rect2(at, Vector2(col, row if sl.kind == "full" else half))
		if sl.has("card"):
			add.call(sl.card, false, whole)
		elif sl.has("stack"):
			for k in 1 if sl.kind == "top" else int(pack.L.perSlot):
				var r := Rect2(at + Vector2(0, k * (half + 2)), Vector2(col, half))
				if k < sl.stack.size():
					add.call(sl.stack[k].card, true, r)
				else:
					empties.append(r)
		else:
			empties.append(whole)
	for r in empties:
		page.add_child(DisplayMatScreen.dashed(r, 10))
	return empties


## The 5 shared cards; on the player's turn (breaking one down: all of them lit, the "?" of a wild element on each): the elements it still needs, the "?" it would spend, a 🧩 on
## one that makes something new to merge. Always: a goal's picture on what it still wants.
func _draw_river() -> void:
	_clear($River)
	_river = []
	var w: float = ($River.size.x - 4 * RIVER_GAP) / 5
	var side: Dictionary = game.sides[Duel.YOU]
	var wants := Duel.wants(side)
	for i in Duel.RIVER:
		var name := Duel.card(game, i)
		_river.append(null)
		if name == "":
			continue
		var at := Vector2(i * (w + RIVER_GAP), 0)
		var b := BandCard.of(name, {"hand": true, "plain": true})
		b.position = at
		b.size = Vector2(w, w * RIVER_CARD)
		b.set_meta("cmp", "river:%d" % i)
		$River.add_child(b)
		_river[i] = b
		if wants.has(name):
			var goal := MergeList.goal_mark(wants[name][1], 26)
			goal.position = Vector2(-5, b.size.y - 38)
			goal.set_meta("cmp", "river:goal")
			b.add_child(goal)
		if not my_turn():
			b.modulate = Color(0.72, 0.72, 0.72)
			continue
		var foot := at + Vector2(w / 2, w * RIVER_CARD)
		if _breaking:
			b.gui_input.connect(func(ev): if Tap.tap(ev) and my_turn(): break_down(i))
			_discs(["?"], foot, "river:break")
			continue
		if not Duel.can_take(side, name):  # its elements are missing (they show), no room for it, or it's there already
			b.modulate = Color(0.5, 0.5, 0.5)
			_discs(Duel.missing(side, name), foot, "river:needs")
			continue
		b.gui_input.connect(func(ev): if Tap.tap(ev) and my_turn(): take(i))
		_discs(Duel.missing(side, name).map(func(_su): return "?"), foot, "river:spends")
		if Duel.opens(side, name):
			var mark := MatChips._icon_circle("🧩", Tok.PARCHMENT, Tok.GOLD, 2)
			mark.position = Vector2(w - mark.size.x + 5, b.size.y - mark.size.y - 12)
			mark.set_meta("cmp", "river:merges")
			Juice._ignore_mouse(mark)
			b.add_child(mark)


## Elements in a row over a river card's foot, `mid` its middle.
func _discs(suits: Array, mid: Vector2, cmp: String) -> void:
	for i in suits.size():
		var ic := element(suits[i], NEED)
		ic.position = mid + Vector2((i - suits.size() / 2.0) * (NEED + 1), -NEED * 0.6)
		ic.set_meta("cmp", cmp)
		$River.add_child(ic)


## An element's ring, as in the stock ("?": a wild one), px wide.
static func element(su: String, px: float) -> Control:
	var ring := StationScreen.unknown_ring(px) if su == "?" else StationScreen.suit_ring(su, px)
	Juice._ignore_mouse(ring)
	return ring
