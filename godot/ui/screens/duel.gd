## Duel Mode's screen (the rules: Duel): the robot's display, the river of 5 shared cards in the middle, the
## player's display under it, on Draft & Craft's wooden hub (HubBar.DUEL): To-Do List, Items, Pass,
## Break Down, Merge. The first two are Classic's own (TodoTray, ItemsScreen), showing the duel (RefTree.duel): the goals and
## their parts; the inventory, the missed items to craft, every item to pin. It lies over the run like a menu (App.hold_run), which it never touches: the game
## is kept in Progress.prefs.duel, so one left goes on when the mode is picked again.
## The layout is ui/screens/duel.tscn; _lay_out() fits it to the screen, _redraw() fills it.
class_name DuelScreen
extends Control

signal changed  # a step was made: what's open draws itself again

const SCENE := "res://ui/screens/duel.tscn"
const PAD := 7.0  # a display's padding, its border in it
const GAP := 5.0  # between slots
const CARD := 1.4  # a slot's height to its width
const RIVER_CARD := 1.62  # a river card's
const RIVER_GAP := 8.0
const TOP := 46.0  # the scores' line
const MORE := 3  # merges listed besides those that lead to a goal
const CHIPS := 36.0
const FOOT := HubBar.H + 24  # the hub, and its raised middle button
const THINK := 0.9  # the robot, before each step
const NEED := 20.0  # an element a river card still needs
const FLY := 0.3  # a card from the river to a display
const WHO := ["You", "Robot"]

var game: Dictionary
var nodes := [{}, {}]  # each display's cards: {name: node}
var _river := []  # its 5 cards on screen (null: none left)
var _breaking := false  # the player picks the card to break down
var _panel: Control  # the To-Do List or Items, over the displays
var _open := ""  # which: its hub button
var _whose := Duel.YOU  # the side they show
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
	$Close.gui_input.connect(func(ev): if Tap.tap(ev):  # Android's Back comes here too
		if _panel:
			close_panel()
		else:
			_leave())
	tree_exiting.connect(close_panel)
	$Hub.duel = true
	$Hub.pressed.connect(_hub)
	for m in [$RobotMat, $YouMat]:
		m.add_theme_stylebox_override("panel", Tok.box(Color("#cda874"), 14, 2, Color("#a67c4a")))
	resized.connect(_redraw)
	var kept = Progress.prefs.get("duel")
	game = kept if kept is Dictionary and kept.has("decks") and not Duel.done(kept) else Duel.fresh()
	$RobotHead/Goal.gui_input.connect(func(ev): if Tap.tap(ev) and game.offer.is_empty(): open("jobs", Duel.ROBOT))
	_changed()
	if game.offer.is_empty():
		ConfirmDialog.ask.call_deferred(App.current, "Go on with the duel you left?", func(): pass, {"title": "Duel Mode", "yes_text": "Keep Playing", "no_text": "New Duel", "on_no": restart})
	else:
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


## Opens the player's To-Do List ("jobs") or Items ("inv"), or the robot's list.
func open(what: String, who := Duel.YOU) -> void:
	close_panel()
	RefTree.duel = self
	_open = what
	_whose = who
	TodoTray.detail = game.sides[who].cap
	_panel = TodoTray.make() if what == "jobs" else ItemsScreen.make()
	add_child(_panel)
	move_child(_panel, $Hub.get_index())
	if what == "jobs":
		Juice.slide_in(_panel, Vector2(-size.x * 0.6, 0))
	_sync_hub()


func close_panel() -> void:
	if _panel == null:
		return
	_panel.process_mode = PROCESS_MODE_DISABLED  # its rows still to build aren't the run's
	_panel.queue_free()
	_panel.hide()
	_panel = null
	_open = ""
	RefTree.duel = null
	TodoTray.detail = ""
	if is_inside_tree():
		_sync_hub()


# ---- what the To-Do List and Items ask (RefTree.duel)

## The side they show as a run: what it has, the elements it carries.
func shown() -> Dictionary:
	var side: Dictionary = game.sides[_whose]
	var held: Dictionary = side.mana.duplicate()
	held.erase("wild")
	return side.merged({"items": side.had + ([side.cap] if side.capped else []), "elements": held, "emptyElements": side.mana.wild}, true)


func goals() -> Array:
	var side: Dictionary = game.sides[_whose]
	return [side.cap, side.pin].filter(func(n): return n != "")


func list_title() -> String:
	return "To-Do List" if _whose == Duel.YOU else "The Robot's"


func can_pin() -> bool:
	return _whose == Duel.YOU and game.sides[_whose].pin == ""


func can_unpin(name: String) -> bool:
	return _whose == Duel.YOU and name == game.sides[_whose].pin


## The one item beside the capstone: another takes its place, again takes it off.
func pin(name: String) -> void:
	var side: Dictionary = game.sides[Duel.YOU]
	if name == side.cap or side.had.has(name):
		Sfx.play("unpick")
		return
	side.pin = "" if side.pin == name else name
	Sfx.play("pick")
	_changed()


## Is this item in the duel? The other capstones aren't.
func lists(name: String) -> bool:
	var card = Catalog.mat_card(name)
	return card != null and (not Mat.is_capstone(card) or name == game.sides[_whose].cap)


## The player's, the most points first.
func inventory() -> Array:
	return Util.stable_sort(game.sides[Duel.YOU].had, func(a, b): return int(Catalog.mat_card(b).points - Catalog.mat_card(a).points))


func missed() -> Array:
	return Duel.missed(game, Duel.YOU)


func can_craft_now() -> bool:
	return my_turn() and Duel.can_break(game)


## A missed item on its Crafting Bench: its price and Craft, the goal it's for on its picture.
func bench(name: String, w: float) -> Control:
	var wood := ItemsScreen.bench_wood(w)
	wood.set_meta("cmp", "missed:" + name)
	var row := ShopRow.make(Catalog.entry(name).merged({"reqs": []}, true), w - 28, func(n, _at):
		close_panel()
		craft(n), Callable())
	row.price = DraftPay.counted(Duel.price(name))
	row.blocked = not can_craft_now()
	row.position = Vector2(14, 9)
	row.mouse_filter = MOUSE_FILTER_PASS
	wood.add_child(row)
	var want := Duel.wants(game.sides[Duel.YOU])
	if want.has(name):
		var mark := MergeList.goal_mark(want[name][1], 26)
		mark.position = Vector2(8, 6)
		wood.add_child(mark)
	return wood


# ----

## The hub's buttons (a greyed one's tap comes too).
func _hub(id: String) -> void:
	if $Hub.off.get(id) or id == "home" and $Hub.greyed:
		return
	match id:
		"jobs", "inv":
			if _open == id:
				close_panel()
			else:
				open(id)
		"market":
			_breaking = not _breaking
			_redraw()
		"codex":
			_choose()
		"home":
			if _panel:
				close_panel()
			elif game.over:
				_go_on()
			else:
				Duel.pass_turn(game)
				_changed()


func _sync_hub() -> void:
	var up := _panel != null
	var mine := my_turn() and not up
	$Hub.greyed = not (mine or up or game.over)
	$Hub.show_state("close" if up else ("begin" if Duel.done(game) else "next") if game.over else "pass", {_open: true, "market": _breaking}, {}, false, false,
		{"market": not (mine and Duel.can_break(game)), "codex": not (mine and Duel.choices(Duel.on(game)).any(func(r): return r.fits))})
	$Hub.spotlight("codex", mine and Duel.can_finish(Duel.on(game)))  # the capstone waits in its list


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
	changed.emit()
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
	while w > 200 and TOP + 2 * (CHIPS + _mat_h(w)) + _river_h(w) + 12 + FOOT > size.y:
		w -= 4
	var x := (size.x - w) / 2
	var h := _mat_h(w)
	_put($RobotChips, Rect2(6, TOP, size.x - 12, CHIPS))
	_put($RobotMat, Rect2(x, TOP + CHIPS, w, h))
	var foot := size.y - FOOT - CHIPS
	_put($YouChips, Rect2(6, foot, size.x - 12, CHIPS))
	_put($YouMat, Rect2(x, foot - h, w, h))
	var top := TOP + CHIPS + h
	_put($River, Rect2(x, (top + foot - h - _river_h(w)) / 2, w, _river_h(w)))
	_put($End, $River.get_rect())
	$Close.position = Vector2(size.x - 6 - $Close.size.x, 6)
	$Deck.position = $Close.position - Vector2($Deck.size.x + 2, 0)
	var k := minf(1.0, ($Deck.position.x - 8) / ($RobotHead.get_combined_minimum_size().x + 10 + $YouHead.get_combined_minimum_size().x + 6))  # long scores: all of it smaller
	for head: Control in [$RobotHead, $YouHead]:
		head.scale = Vector2.ONE * k
	_put($RobotHead, Rect2(8, 6 + 19 * (1 - k), 0, 38))
	_put($YouHead, Rect2(8 + ($RobotHead.size.x + 10) * k, 6 + 19 * (1 - k), 0, 38))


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
