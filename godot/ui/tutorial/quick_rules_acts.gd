## What Quick Rules' steps do on the screen: a step's `act` words, "word:first:second",
## each a function here (do_<word>). The steps: quick_rules.tscn; QuickRules runs them.
class_name QuickRulesActs
extends RefCounted

var rules: QuickRules


func _init(of: QuickRules) -> void:
	rules = of


## One `act` word, done.
func act(words: String) -> void:
	var w := words.split(":")
	call("do_" + w[0], w[1] if w.size() > 1 else "", w[2] if w.size() > 2 else "")


## A station bounces onto the bare map.
func do_station(arg: String, _two: String) -> void:
	Game.ctx.qr.stations.append(arg)
	Game.state_changed.emit()
	var map := rules._map()
	if map:
		map.bounce_in(arg)


## The map's station card, down to its elements ("": none)
func do_mapcard(arg: String, _two: String) -> void:
	Game.ctx.qr.card = arg
	Game.state_changed.emit()


## The hub rises in, only its middle button.
func do_hub(_arg: String, _two: String) -> void:
	var hub := rules._app.hub
	for id in rules.SIDES:
		hub.button(id).visible = false
	hub.visible = true
	var strip := rules.get_node_or_null("Floor")
	if strip:
		strip.queue_free()
	if Juice.on():
		hub.position.y = HubBar.H + 40
		hub.create_tween().tween_property(hub, "position:y", 0.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A side button rises into place.
func do_slide(arg: String, _two: String) -> void:
	var hub := rules._app.hub
	var b := hub.button(arg)
	b.visible = true
	if Juice.on():
		var y := b.position.y
		b.position.y = y + HubBar.SIDE_H + 20
		b.create_tween().tween_property(b, "position:y", y, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func do_market(_arg: String, _two: String) -> void:
	rules._app.open_panel("market")


## An item's big card (no pin, Info or ✕ in Quick Rules)
func do_card(arg: String, _two: String) -> void:
	if not is_instance_valid(rules._pop):
		rules._pop = CardPop.open(rules._app, arg)
		for n in ["Actions", "Close"]:
			rules._pop.get_node(n).visible = false
	else:
		rules._pop.show_item(arg)


## Three cards side by side, shown with the words (_show_trio)
func do_trio(arg: String, _two: String) -> void:
	rules._trio = arg.split(",")


func do_nocard(_arg: String, _two: String) -> void:
	if is_instance_valid(rules._pop):
		rules._pop.queue_free()


## The Inventory (the Display Mat drawer)
func do_inventory(_arg: String, _two: String) -> void:
	rules._app.open_panel("drawer")


## The starting items fly up into the Inventory, one after another.
func do_items(_arg: String, _two: String) -> void:
	Game.state.items = Array(rules.items)
	Game._changed()
	rules._rise_items.call_deferred()


## A challenge: the hand dealt in.
func do_deal(_arg: String, _two: String) -> void:
	var s := Game.state
	s.visits = rules.check_round
	s.checkRound = rules.check_round
	s.demoStage = rules.mat_stage
	s.elements = rules.elements.duplicate()
	s.mat = []
	s.matPlays = []
	s.hand = {"deck": Array(rules.deck_cards), "hand": Array(rules.hand_cards), "discards": [], "fresh": [], "tosses": int(Data.t("HAND_DISCARDS"))}
	Game.ctx.challengeTest = rules.check_round
	HandView.deal(0.2)
	rules._app.open_panel("drawer")


## Cards raised in the hand.
func do_pick(arg: String, _two: String) -> void:
	var mat := rules._app.hand_mat()
	if mat:
		mat.picks = Array(arg.split(","))
		mat._redraw()


## Cards picked and played onto the mat.
func do_play(arg: String, _two: String) -> void:
	var mat := rules._app.hand_mat()
	if mat:
		mat.picks = Array(arg.split(","))
		mat.hand.hand_play()


## Cards picked, then discarded.
func do_discard(arg: String, _two: String) -> void:
	var mat := rules._app.hand_mat()
	if mat:
		mat.picks = Array(arg.split(","))
		mat._redraw()
		await rules.get_tree().create_timer(0.8, false).timeout
		if is_instance_valid(mat) and rules.running():
			mat.hand.hand_discard()


## "demomat:Wire,Battery": these on the mat for a look at its combos ("": cleared)
func do_demomat(arg: String, _two: String) -> void:
	Game.state.mat = Array(arg.split(",", false))
	Game._changed()


## The mat's page: "elements" (Draw's) or "mat".
func do_view(arg: String, _two: String) -> void:
	var mat := rules._app.hand_mat()
	if mat and arg == "elements":  # Draw's tray
		if not is_instance_valid(mat.draw_tray):
			ConvertTray.toggle_draw(mat)
	elif mat:
		mat.view = arg
		mat._redraw()


## "draw:O:Egg": an element spent on a card of its suit.
func do_draw(arg: String, two: String) -> void:
	var h = Game.check_hand()
	var mat := rules._app.hand_mat()
	if h != null and mat:
		Hand.suit_draw(h, Game.state, arg, two)
		if is_instance_valid(mat.draw_tray):
			ConvertTray.toggle_draw(mat)
		Game._changed()


## The Market tray's list to a spot.
func do_scroll(arg: String, _two: String) -> void:
	var t := rules._find(arg)
	var tray := rules._app.panel_node as MarketTray
	if t and tray:
		tray.get_node("Bg/Scroll").ensure_control_visible(t)


## The first station, fresh: nothing held or crafted (its whole shop to try)
func do_visit(arg: String, _two: String) -> void:
	for c in rules._app.get_children():
		if c is LockInReward:
			c.queue_free()
	rules._app.close_panel(false)
	var s := Game.state
	s.items = []
	s.elements = {}
	s.mat = []
	s.matPlays = []
	s.erase("hand")
	s.erase("demoStage")
	s.visits = 0
	Game.ctx.erase("challengeTest")
	Game.ctx.qr.face = ""
	rules._visit(arg)


func do_travel(arg: String, _two: String) -> void:
	rules._visit(arg)


## "roll:Si,O,C": these come up (the steps craft from them)
func do_roll(arg: String, _two: String) -> void:
	var s := Game.state
	var dice := Catalog.sorted_dice(Catalog.station(Game.ctx.current))
	var out := []
	for sym in arg.split(","):
		s.elements[sym] = Catalog.count(s, sym) + 1
		out.append({"face": maxi(1, dice.find(sym) + 1), "sym": sym})
	s.rolledHere = true
	s.lastRoll = out
	var pop := RollPopup.make()
	pop.roll = out
	pop.size = rules._app.size
	rules._app.add_child(pop)
	rules._app.sync_hub()  # Home reads Gather
	pop.tree_exited.connect(func(): if App.current and App.current.is_inside_tree(): App.current.sync_hub())


func do_gather(_arg: String, _two: String) -> void:
	for c in rules._app.get_children():
		if c is RollPopup:
			c.collect()


## A shop card's row on the Crafting Bench.
func do_bench(arg: String, _two: String) -> void:
	rules._app.open_card(arg)


func do_craft(arg: String, _two: String) -> void:
	Game.craft(arg, Game.suggest_suit_picks(arg))


func do_pin(arg: String, _two: String) -> void:
	Game.toggle_pin(arg)


func do_todo(_arg: String, _two: String) -> void:
	rules._app.open_panel("todo")


## The To-Do List's details panel.
func do_detail(arg: String, _two: String) -> void:
	TodoTray.detail = arg
	if rules._app.panel_node is TodoTray:
		rules._app.panel_node._redraw()


func do_close(_arg: String, _two: String) -> void:
	rules._app.close_panel(false)


func do_map(_arg: String, _two: String) -> void:
	rules._app.close_panel(false)
	Game.go_map()


## What leaving the station found bounces in, its paths growing out to them.
func do_reveal(_arg: String, _two: String) -> void:
	var run: Dictionary = Game.ctx.qr
	var fresh: Array = Catalog.found_stations(Game.state).keys().filter(func(st): return not run.stations.has(st))
	run.stations.append_array(fresh)
	run.paths = true
	var map := rules._map()
	if map:
		for st in fresh:
			map._pending[st] = true
		map._redraw()
		map._reveal(fresh)


## The 🔍 tracker button slides in from the left.
func do_floats(_arg: String, _two: String) -> void:
	Game.ctx.qr.floats = true
	rules._app.sync_floats()
	rules._slide_in(rules._app.floats.get_children(), Vector2(-120, 0))


## The tracker's tray.
func do_pins(_arg: String, _two: String) -> void:
	rules._app.open_panel("pins")


## Tracked from the tracker's tray: it flies to the pill.
func do_track(arg: String, _two: String) -> void:
	var chip := rules._find("pins:chip:" + arg)
	var from := chip.get_global_rect() if chip else Rect2()
	Game.ctx.qr.track = true
	Game.track(arg)
	rules._app.close_panel(false)
	if from.has_area():
		rules._app.fly_to_tracker(arg, from)


## A station tapped on the map: its full card.
func do_select(arg: String, _two: String) -> void:
	Game.ctx.selectedMapStation = arg
	Game.state_changed.emit()


## The Convert button slides in from the right.
func do_convert(_arg: String, _two: String) -> void:
	Game.ctx.qr.convert = true
	Game.state_changed.emit()
	rules._slide_in(Tutorial.find_all("convert") + Tutorial.find_all("suits") + [rules._lift("convert")], Vector2(160, 0))


## "cvopen:Ca:Limestone": the Convert tray on Ca, the card's bench on top.
func do_cvopen(arg: String, two: String) -> void:
	rules._app.open_convert(arg, two)


## "cvload:C:Ca": what's converted, into what.
func do_cvload(arg: String, two: String) -> void:
	var tray := rules._app.panel_node as ConvertTray
	if tray:
		tray.from = arg
		tray.to = two
		tray._redraw()


func do_cvgo(_arg: String, _two: String) -> void:
	var tray := rules._app.panel_node as ConvertTray
	if tray:
		tray.do_convert()


## The turn clock drops into its corner.
func do_clock(_arg: String, _two: String) -> void:
	Game.ctx.qr.clock = true
	Game.state_changed.emit()
	rules._slide_in(Tutorial.find_all("clock"), Vector2(0, -160))
