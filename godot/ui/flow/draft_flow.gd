## Draft & Craft's steps: the hub's middle button, packs, cards, rival stations.
class_name DraftFlow
extends Node

@onready var app: App = get_parent()
var _ahead := {}  # the next stations' displays (DraftStations.displays()), worked out while the player chooses a card
var _ahead_run: Dictionary  # the run they're for
var _later := Staged.new()
var _warmed := false


func _ready() -> void:
	add_child(_later)


## The run's windows and cards read ahead, one a frame, on a still screen:
## each one's first use was a stutter in its animation (review 2026-12-14).
func warm() -> void:
	if _warmed:
		return
	_warmed = true
	var ahead := Staged.new()
	add_child(ahead)
	for path in [ItemCard.SCENE, CardPop.SCENE, DisplayMatScreen.SCENE, DraftBoard.SCENE, OrderInfo.SCENE, LockInReward.SCENE, RollPopup.SCENE, BadgeView.SCENE]:
		ahead.add(Tok.warm.bind(path))
	for id in Data.t("BADGE_BY_ID"):
		ahead.add(Data.icon.bind("badge:" + id))
	for item in Data.t("ITEM_EMOJI"):  # every card can turn up in a pack
		ahead.add(Data.icon.bind(Data.t("ITEM_EMOJI")[item]))


## A station comes next: its displays worked out over the next frames, once the choices are in.
func _stations_ahead() -> void:
	_later.clear()
	_ahead = {}
	if not DraftPath.station_coming(Game.state):
		return
	_ahead_run = Game.state
	_later.add(func():
		if not is_same(_ahead_run, Game.state):  # another run since
			return
		_ahead = DraftStations.displays(Game.state)
		for d: StationDisplay in _ahead.values():
			for i in StationDisplay.TRIES * 10:
				_later.add(d.step))


## The score goes on the board, with what's ready of the next stations.
func _advance() -> void:
	_later.clear()
	Game.draft_do(Draft.advance, [_ahead if is_same(_ahead_run, Game.state) else {}])
	_ahead = {}


## Draft & Craft's Home, on its own screen.
func _draft_home() -> void:
	match Draft.phase(Game.state):
		"start": (app._screen as DraftScreen).begin()
		"packs": draft_pack()
		"ready":
			var gift: Array = Game.draft_do(Draft.welcome)
			if not gift.is_empty():  # the opening: its station's elements, then straight to its challenge (the user, 2026-12-11)
				_gather(gift, _draft_home, DraftStations.rival(Game.state, int(Game.state.visits)).station)
				return
			Game.start_draft_check()
			var foe = DraftStations.rival(Game.state, int(Game.state.visits))
			var final := Draft.grand(Game.state)
			var line := OrderInfo.shutter_line(Orders.current(Game.state))
			if foe != null:
				line = "Beat %s's display!" % Draft.short(foe.station)
			var grew := MatExpand.due(Game.state)  # the bigger mat shown first, empty
			var sh := Shutter.play(app, "Station Challenge!" if foe != null else "Display Mat Challenge!", line, func():
				HandView.hold()
				app.open_panel("drawer")
				if foe == null:
					app.check_flow._check_intro()
				elif grew:
					app.check_flow._check_intro(func():
						_set_rival(foe)
						_station_display())
				else:
					_set_rival(foe), "THE FINALE" if final else "")
			if foe != null and not grew:
				sh.tree_exited.connect(_station_display, CONNECT_DEFERRED)  # its window: not while the app is busy
		"check", "pick", "badges", "galactic", "cards", "stations", "sell", "map":  # back to it (the app was closed in between)
			app.open_panel("drawer")
			_catch_up()


func _set_rival(foe: Dictionary) -> void:
	if app.panel_node is DisplayMatScreen:
		app.panel_node.rival = foe
		app.panel_node._redraw()


## A station's challenge (the user, 2026-12-10): its window first; then a
## "<Station>'s Turn" banner drops over the combo row and shoots back up; its
## cards come in and are counted; then it clears the mat for the player's.
func _station_display() -> void:
	if not (is_inside_tree() and app.panel_node is DisplayMatScreen and not app.panel_node.rival.is_empty()):
		return
	var station: String = app.panel_node.rival.station
	var turn := func():
		_turn_banner(station, func():
			if is_inside_tree() and app.panel_node is DisplayMatScreen:
				app.check_flow._count_then(func():
					if is_inside_tree() and app.panel_node is DisplayMatScreen:
						app.panel_node.count.rival_out(func():
							app.check_flow._deal_hand()
							app.sync_hub())))
	if app.panel_node.rival.get("read"):  # chosen on the board, its challenge with it
		turn.call()
	else:
		OrderInfo.open(app).tree_exiting.connect(turn, CONNECT_DEFERRED)  # not while the app removes the window
	app.sync_hub()  # grey till the player's turn


## The banner: the station's icon and "<Station>'s Turn", down over the combo
## row, a beat, back up; then `done`.
func _turn_banner(station: String, done: Callable) -> void:
	var mat := app.panel_node as DisplayMatScreen
	if mat == null:
		done.call()
		return
	var y := app.local_rect(mat.get_global_rect()).position.y + mat.top + QuarkMeter.H + 3
	var bar := Panel.new()
	bar.add_theme_stylebox_override("panel", Tok.box(Tok.station_color(station).darkened(0.2), 12, 3, Tok.GOLD, 8, 2, Color(0, 0, 0, 0.5)))
	bar.size = Vector2(app.size.x - 16, 56)
	bar.set_meta("cmp", "draft:turn")
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	var ic := Tok.icon(Catalog.station(station).emoji, 40)
	var turn := "%s's Turn" % Draft.short(station)
	var l := Tok.label(turn, Tok.fit_px(turn, Tok.font(900), 26, bar.size.x - 74), Tok.GLOW, 900)  # Old Growth Forest is long
	l.add_theme_color_override("font_shadow_color", Color.BLACK)
	l.add_theme_constant_override("shadow_offset_y", 2)
	bar.add_child(ic)
	bar.add_child(l)
	app.add_child(bar)  # first: a label measured out of the tree comes out too wide, and off the middle
	l.size = l.get_minimum_size()
	var x := (bar.size.x - 40 - 10 - l.size.x) / 2
	ic.position = Vector2(x, 8)
	l.position = Vector2(x + 50, (bar.size.y - l.size.y) / 2)
	var at := Vector2(8, y)
	if not Juice.on():
		bar.position = at
		bar.queue_free()
		done.call()
		return
	bar.position = Vector2(8, -bar.size.y - 10)
	var tw := bar.create_tween()
	tw.tween_property(bar, "position", at, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.9)
	tw.tween_property(bar, "position:y", -bar.size.y - 10, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		bar.queue_free()
		done.call())


## Draft & Craft is on the mat all along, but for its start and first packs.
func _draft_mat() -> bool:
	return Draft.on(Game.state) and not Game.state.get("ended") and not Game.ctx.get("comboLab") and (Draft.waiting(Game.state) or Draft.phase(Game.state) in ["check", "pick", "badges", "galactic", "cards", "sell"])


## A saved run: straight back to the mat.
func _draft_resume() -> void:
	if _draft_mat() and app.panel == "":
		app.open_panel("drawer")
		_catch_up()


## What a saved run still has to take before the mat's choices, in the order
## it comes: the elements to gather, a node's cards, the next station, the score on the board.
func _catch_up() -> void:
	if not is_inside_tree() or not Draft.waiting(Game.state):
		return
	var then := func():
		if Draft.waiting(Game.state):
			_catch_up()
		else:
			_draft_next()
	if not DraftPay.gathering(Game.state).is_empty():
		_gather([], then)
	elif not DraftPath.prize(Game.state).is_empty():
		CardPrize.run(app, then)
	elif Draft.phase(Game.state) == "map":
		_draft_next()
	else:
		DraftBoard.show_on(app, {}, then)


## Straight on to the next challenge when nothing else is to choose (the user, 2026-12-03).
func _draft_next() -> void:
	if is_inside_tree() and Draft.phase(Game.state) == "map":  # the rewards all taken: the score on the board first (the user, 2026-12-13)
		if app.panel_node is DisplayMatScreen:
			app.panel_node.playing = true
		DraftBoard.show_on(app, _to_pour(_advance), _draft_next)
	elif is_inside_tree() and Draft.phase(Game.state) == "ready":
		if app.panel_node is DisplayMatScreen:
			app.panel_node.playing = true  # as it is until the curtain covers it
		_draft_home()
	elif _draft_mat() and Draft.phase(Game.state) != "check" and app.panel_node is DisplayMatScreen:  # the card's in the deck and there's more to choose: a station, cards to sell
		app.panel_node.playing = false
		app.panel_node._redraw()
		app.sync_hub()


## A starting pack opened: its cards.
func draft_pack(i := 0) -> void:
	var got: Array = Game.draft_do(DraftPacks.open_start_pack, [i])
	if not got.is_empty():
		Juice.buzz()
		if app._screen is DraftScreen:  # fanned out, then into the deck's list (the user, 2026-12-10)
			var s := Game.state
			app._screen.reveal(got, func(): if is_same(Game.state, s): _draft_next.call_deferred())
		else:
			UnlockReveal.show_on(app, "", got, "Card Pack!").tree_exited.connect(func(): _draft_next.call_deferred())


## A capstone taken: its card and confetti; a card chosen on the mat flies
## to the deck itself. Then on.
func draft_got(name: String, flies := true) -> void:
	Juice.buzz()
	if Data.t("ITEM_TIER").get(name) == "CAPSTONE":
		app.craft_flow._celebrate(name).tree_exited.connect(_draft_next, CONNECT_DEFERRED)  # its card put away first
		return
	if flies:
		app.craft_flow._craft_peek(name)
	var s := Game.state
	create_tween().tween_callback(func(): if is_same(Game.state, s): _draft_next()).set_delay(1.8)  # once it's in the deck


## Pass: a badge passed on, its station's cards are next; else on.
func draft_skip() -> void:
	if Draft.phase(Game.state) == "badges":
		if app.panel_node is DisplayMatScreen:
			app.panel_node.swap_out = ""
		Game.draft_do(DraftStations.choose_badge, [""])
		if Draft.phase(Game.state) in ["ready", "map"]:  # a Comet's, refused
			_draft_next()
		return
	Game.draft_do(DraftPacks.skip)
	_draft_next()


## Its Lock In: the count, the reward, its elements to gather; the choices
## follow on the mat, then the board. A miss (or
## the last challenge) ends the run; stopping early on a miss asks first.
func _draft_lock_in(sure := false) -> void:
	var s := Game.state
	var total: float = Game.mat_score().total
	var tier := Orders.reward_for(total, int(s.visits))
	var final := Draft.grand(s)
	if tier == 0 and not final and not sure and not Hand.mat_full(s.hand, s):
		ConfirmDialog.ask(app, "Your mat doesn't beat this challenge yet!
Lock in now and you get no rewards.
Are you sure?", _draft_lock_in.bind(true))
		return
	app.check_flow._count_then(func():
		if final:
			app.check_flow._medal(func():
				app.close_panel(false)
				Game.finish_draft_check())
			return
		if tier == 0 and int(s.draft.n) < Draft.CAP:  # a miss: no rewards, on to the board (the user, 2026-12-16)
			if app.panel_node is DisplayMatScreen:
				app.panel_node.rival = {}
				app.panel_node._show_toast("No rewards this time")
			Game.finish_draft_check()
			_draft_next()
			return
		if tier == 0:
			app.close_panel(false)
			Game.finish_draft_check()
			return
		var dlg := LockInReward.make()
		var foe = DraftStations.rival(s, int(s.visits))
		dlg.fanfare = foe != null  # a station beaten
		if foe != null:
			dlg.success = foe.station
		dlg.dice = Draft.dice(tier, foe != null)
		dlg.why_dice = "%s Quarks: +%d element" + ("" if dlg.dice == 1 else "s")
		dlg.unknown = Game.reward_of(tier).unknown and foe == null
		dlg.quarks = total
		dlg.tiers = Orders.tiers(int(s.visits))
		dlg.sc = Game.mat_score()
		dlg.size = app.size
		dlg.on_done = func():
			if foe != null and app.panel_node is DisplayMatScreen:
				app.panel_node.rival = {}
			_draft_gather(dlg)
		app.add_child(dlg))


## Nice: a station to gather from, then its elements roll, all in the same
## window; then the choices; only then the score pours into the board
## (_draft_next; the user, 2026-12-13).
func _draft_gather(dlg: LockInReward) -> void:
	Game.ctx.gathering = true  # the mat's choices wait for it
	if app.panel_node is DisplayMatScreen:
		app.panel_node.playing = false  # counted: the mat stays open here, so it redraws again
	var got: Array = Game.finish_draft_check()
	if dlg.unknown:
		got.append({"face": 1, "sym": "?"})
	var then := func():
		Game.ctx.erase("gathering")
		if Draft.phase(Game.state) in ["ready", "map"]:
			_draft_next()
		else:
			Game.state_changed.emit()
			var s := Game.state
			create_tween().tween_callback(func(): if is_same(Game.state, s): _stations_ahead()).set_delay(1.0)  # the choices fly in first
	_gather(got, then, "", dlg)


## What the board pours in (DraftBoard.score): the run before and after `step`,
## (Draft.advance), and the nodes it passed.
func _to_pour(step: Callable) -> Dictionary:
	var s := Game.state
	var late := DraftPath.unmapped(s)  # its score is counted already, a station's stop too
	var q: float = s.checkLog[-1].q if late else Game.mat_score().total
	var p := {"from": DraftPath.board_at(s), "was": Draft.quarks(s) - (q if late else 0.0), "q": q, "tiers": Orders.tiers(int(s.checkLog[-1].v if late else s.visits))}
	var beaten := DraftPath.beaten_stations(s).size() - int(DraftPath.stop_unmapped(s))
	var nodes: Array = s.draft.get("nodes", [])
	var left := range(nodes.size()).filter(func(i): return not nodes[i].get("got"))
	step.call()
	p.nodes = left.filter(func(i): return nodes[i].get("got"))
	p.beat = beaten if DraftPath.beaten_stations(s).size() > beaten else -1
	p.to = DraftPath.board_at(s)
	p.due = DraftPath.station_due(s) or Draft.grand(s)
	return p


## The gathering window, with a station's name on it if given, or in the
## reward's own window; first the stations to choose from if a challenge's
## elements wait (roll: what comes with them); then `then`.
func _gather(roll: Array, then: Callable, station := "", reward: LockInReward = null) -> void:
	var pop := RollPopup.make()
	pop.roll = roll
	pop.station = station
	pop.reward = reward
	var g := DraftPay.gathering(Game.state)
	if not g.is_empty():
		var offer := DraftPay.offer(Game.state)
		pop.offer = offer.map(func(o): return o[0])
		pop.actions = offer.map(func(o): return o[1])
		pop.each = g.has("acts")
		pop.more = int(g.n) * (offer.size() if pop.each else 1)
		pop.on_pick = func(st: String, i: int) -> Array: return Game.draft_do(DraftPay.gather, [st, offer[i][2]])
		if reward != null and app.panel_node is DisplayMatScreen and is_instance_valid(app.panel_node._page):
			pop.page = app.panel_node._page  # on the mat, no window (the user, 2026-12-16)
			pop.reward = null
	pop.fly_to = app.hub.button_center("inv")
	pop.size = app.size
	pop.done.connect(then)
	app.add_child(pop)
	app.sync_hub()
	pop.tree_exited.connect(func(): if is_inside_tree(): app.sync_hub())
