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
	if DraftRace.on(Game.state) or not DraftPath.station_coming(Game.state):  # a race's stations show the ghost's display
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
		"start": (app.screen as DraftScreen).begin()
		"packs": draft_pack()
		"ready":
			if not DraftPath.prize(Game.state).is_empty() or app.get_children().any(func(c): return c is CardPrize and not c.is_queued_for_deletion()):  # one thing at a time
				if not app.get_children().any(func(c): return c is CardPrize):
					CardPrize.run(app, _draft_next)
				return
			if Game.draft_do(Draft.welcome):
				_opening_gift()
				return
			Game.ctx.erase("deckReview")  # its Start
			Game.start_draft_check()
			var foe = DraftStations.rival(Game.state, int(Game.state.visits))
			var line := OrderInfo.shutter_line(Orders.current(Game.state))
			if foe != null:
				line = "Beat %s's display!" % foe.get("nick", Draft.short(foe.station))
			var grew := MatExpand.due(Game.state)  # the bigger mat shown first, empty
			var sh := Shutter.play(app, "Station Challenge!" if foe != null else "Display Mat Challenge!", line, func():
				HandView.hold()
				app.open_panel("drawer")
				if foe == null:
					app.check_flow._check_intro()
				elif grew:
					app.check_flow._check_intro(_station_display))
			if foe != null and not grew:
				sh.tree_exited.connect(_station_display, CONNECT_DEFERRED)  # its window: not while the app is busy
		"check", "pick", "shop", "badges", "galactic", "cards", "stations", "sell", "craft", "upgrade", "map":  # back to it (the app was closed in between)
			app.open_panel("drawer")
			_catch_up()


func _set_rival(foe: Dictionary) -> void:
	if app.panel_node is DisplayMatScreen:
		app.panel_node.rival = foe
		app.panel_node._redraw()


## A station's challenge: its window first, then the player's hand at once; the station's
## display comes after, in the showdown (Showdown; the user, 2026-12-16).
func _station_display() -> void:
	var foe = DraftStations.rival(Game.state, int(Game.state.visits))
	if not (is_inside_tree() and app.panel_node is DisplayMatScreen and foe != null):
		return
	var deal := func():
		if is_inside_tree() and app.panel_node is DisplayMatScreen:
			app.panel_node.playing = false
			app.panel_node._redraw()
			app.check_flow._deal_hand()
			app.sync_hub()
	OrderInfo.open(app).tree_exiting.connect(deal, CONNECT_DEFERRED | CONNECT_ONE_SHOT)  # always first after the doors, then to its icon (the user, 2026-12-17)
	app.sync_hub()


## Draft & Craft is on the mat all along, but for its start and first packs.
func _draft_mat() -> bool:
	return Draft.on(Game.state) and not Game.state.get("ended") and not Game.ctx.get("comboLab") and (Draft.waiting(Game.state) or Draft.phase(Game.state) in ["check", "pick", "shop", "badges", "galactic", "cards", "sell", "craft", "upgrade"])


## A saved run (App._resume_run()): straight back to where it was.
func _draft_resume() -> void:
	var s := Game.state
	if s.get("ended"):
		return
	if DraftPay.gathering(s).get("gift"):  # closed during the opening
		_opening_gift()
	elif _draft_mat():
		if app.panel == "":
			app.open_panel("drawer")
		_catch_up()
	elif Draft.phase(s) == "ready" and Util.get_or(s, "checkLog", []).is_empty():
		_deck_review()
	elif Draft.phase(s) == "ready":  # its next challenge, curtain and all
		_draft_home()


## The opening: 1 of each element in a window, then the whole deck with Start (the user, 2026-12-18).
func _opening_gift() -> void:
	Game.ctx.gift = true
	_gather([], func():
		Game.ctx.erase("gift")
		_deck_review())


func _deck_review() -> void:
	Game.ctx.deckReview = true
	Game.state_changed.emit()
	app.sync_hub()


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
var _waiting := false  # a next step waiting its turn: one at a time


## After a station, everything in one order, each waiting its turn (the user,
## 2026-12-17: windows piled up): the next step only once nothing is showing.
func _draft_next() -> void:
	if _waiting:
		return
	_waiting = true
	var s := Game.state
	while is_inside_tree() and (get_tree().paused or Game.ctx.get("comboLab") or is_same(Game.state, s) and _showing()):  # a menu, the Combo Lab, a window being read
		await get_tree().process_frame
	_waiting = false
	if not is_same(Game.state, s):  # the run was left meanwhile
		return
	if is_inside_tree() and Draft.phase(Game.state) == "map":  # the rewards all taken: the score on the board first (the user, 2026-12-13)
		if app.panel_node is DisplayMatScreen:
			app.panel_node.playing = true
		DraftBoard.show_on(app, _to_pour(_advance), _draft_next)
	elif is_inside_tree() and Draft.phase(Game.state) == "ready":
		if Game.ctx.get("deckReview") or Game.ctx.get("gift"):
			return  # the opening's gift and deck: only its Start goes on
		if app.panel_node is DisplayMatScreen:
			app.panel_node.playing = true  # as it is until the curtain covers it
		_draft_home()
	elif _draft_mat() and Draft.phase(Game.state) != "check" and app.panel_node is DisplayMatScreen:  # the card's in the deck and there's more to choose: a station, cards to sell
		app.panel_node.playing = false
		app.panel_node._redraw()
		app.sync_hub()


## A window, reveal or transition on screen (not a passing effect): the next waits.
func _showing() -> bool:
	return app.get_children().any(func(c): return not c.is_queued_for_deletion() and not App._is_fx(c) and (
		c is CardPrize or c is GalacticReveal or c is LockInReward or c is UnlockReveal or c is OrderInfo
		or c is Shutter or c is MatExpand or c is Showdown or c is DraftBoard or c is CardPick))


## A starting pack opened: its cards.
func draft_pack(i := 0) -> void:
	var got: Array = Game.draft_do(DraftPacks.open_start_pack, [i])
	if not got.is_empty():
		Juice.buzz()
		if app.screen is DraftScreen:  # fanned out, then into the deck's list (the user, 2026-12-10)
			var s := Game.state
			app.screen.reveal(got, func(): if is_same(Game.state, s): _draft_next.call_deferred())
		else:
			UnlockReveal.show_on(app, "", got, "Card Pack!").tree_exited.connect(func(): _draft_next.call_deferred())


## A capstone taken: its card and confetti; a card chosen on the mat flies
## to the deck itself. Then on.
func draft_got(name: String, flies := true) -> void:
	Juice.buzz()
	if Data.t("ITEM_TIER").get(name) == "CAPSTONE":
		app.craft_flow._celebrate(name).tree_exited.connect(_draft_next, CONNECT_DEFERRED | CONNECT_ONE_SHOT)  # its card put away first
		return
	if flies:
		app.craft_flow._craft_peek(name)
	var s := Game.state
	create_tween().tween_callback(func(): if is_same(Game.state, s): _draft_next()).set_delay(0.9 if DraftShop.on(s) else 1.8)  # once it's in the deck; more to buy: sooner


## Pass: no badge, card or effect; from the packs or the shop itself: done buying.
func draft_skip() -> void:
	if Draft.phase(Game.state) == "badges":
		if app.panel_node is DisplayMatScreen:
			app.panel_node.swap_out = ""
		Game.draft_do(DraftStations.choose_badge, [""])
		if Draft.phase(Game.state) in ["ready", "map"]:  # a Comet's, refused
			_draft_next()
		return
	if not Game.draft_do(DraftShop.leave):
		Game.draft_do(DraftPacks.skip)
	_draft_next()


## Its Lock In: the count (a station's: the showdown), the reward, its elements to gather; the
## choices follow on the mat, then the board. A miss: nothing, on to the board; the
## finish or the last challenge ends the run. Stopping early on a miss asks first.
func _draft_lock_in(sure := false) -> void:
	var s := Game.state
	var total: float = Game.mat_score().total
	var tier := Orders.reward_for(total, int(s.visits))
	var final := Draft.ends(s, total, 1)  # the run ends at this count: no rewards, the board, the results
	if tier == 0 and not final and not sure and not Hand.mat_full(s.hand, s):
		ConfirmDialog.ask(app, "Your mat doesn't beat this challenge yet!
Lock in now and you get no rewards.
Are you sure?", _draft_lock_in.bind(true))
		return
	var station = DraftStations.rival(s, int(s.visits))
	if station == null:  # a Ghost Race's: a showdown every round (MECHANICS.md "F12")
		station = DraftRace.foe(s)
	var counted := func():
		if Game.draft_do(DraftCaps.turn_gold) and app.panel_node is DisplayMatScreen:
			await _gold_show(app.panel_node)
			if not is_same(Game.state, s):
				return
		if not await capstone_pays():
			return
		if final:
			_end_run()
			return
		if tier == 0:  # a miss: no rewards, on to the board (the user, 2026-12-16); a station's: 1 activity, then its shop
			if app.panel_node is DisplayMatScreen:
				app.panel_node.rival = {}
			Game.finish_draft_check()
			if DraftPay.gathering(s).is_empty():
				if app.panel_node is DisplayMatScreen:
					app.panel_node.show_toast("No rewards this time")
				_draft_next()
			else:
				Game.ctx.gathering = true
				if app.panel_node is DisplayMatScreen:
					app.panel_node.playing = false
				_gather([], _gathered, "", null, true)  # on the mat at the foot, as a beaten one's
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
		app.add_child(dlg)
	if station != null and app.panel_node is DisplayMatScreen:  # both displays counted at once (the user, 2026-12-16)
		Showdown.play(app, station, func(_won: bool): counted.call())
	else:
		app.check_flow._count_then(counted)


## What the capstone in use gives as soon as the display is counted, in every mode: Metropolis' rent,
## Homestead's points. False if the run was left meanwhile.
func capstone_pays() -> bool:
	var s := Game.state
	var rent := DraftCaps.rent(s)
	if not rent.is_empty() and app.panel_node is DisplayMatScreen:
		Game._changed()
		await _rent_show(app.panel_node, rent)
		if not is_same(Game.state, s):  # left to the title during the animation
			return false
	var grown := DraftCaps.grow(s)
	if not grown.is_empty() and app.panel_node is DisplayMatScreen:
		Game._changed()
		await _grow_show(app.panel_node, grown)
	return is_same(Game.state, s)


## The capstone turns gold: its recipe's cards bounce, then its icon on the mat's edge, now gold, with fireworks.
func _gold_show(mat: DisplayMatScreen) -> void:
	if not Juice.on():
		return
	for n in DraftCaps.goal(DraftCaps.cap(Game.state)):
		MatCount.bounce(mat.mat_nodes.get(n), 1.2)
	await get_tree().create_timer(0.35, false).timeout
	if not is_instance_valid(mat):
		return
	Sfx.play("fanfare")
	Juice.buzz(true)
	var chip = mat.chip_nodes.get("cap:" + DraftCaps.cap(Game.state))
	if is_instance_valid(chip):
		MatCount.bounce(chip, 1.8)
		Juice.firework(app, app.local_rect(chip.get_global_rect()).get_center())
	var l := Tok.label("Gold %s!" % DraftCaps.cap(Game.state), 30, Tok.GLOW, 900)
	l.add_theme_color_override("font_outline_color", Color("#5c3a06"))
	l.add_theme_constant_override("outline_size", 9)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(app.size.x, 44)
	l.position.y = app.size.y * 0.3
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_meta("cmp", "gold:say")
	app.add_child(l)
	Hurry.on(l)
	Juice.pop(l, 0.0, 0.6)
	await get_tree().create_timer(1.2, false).timeout
	if is_instance_valid(l):
		l.queue_free()


## Rent shown: each building on the mat pops, its elements fly from it to their
## counters on the strip, which bounce as they land.
func _rent_show(mat: DisplayMatScreen, rent: Array) -> void:
	if not Juice.on():
		return
	const PX := 30.0
	var i := 0
	for r in rent:
		var card: Control = mat.mat_nodes.get(r[0])
		if not is_instance_valid(card):
			continue
		MatCount.bounce(card, 1.2)
		var from := card.get_global_rect().get_center()
		for su in r[1]:
			var ring: Control = mat.buttons.suit_ring(su) if Draft.on(Game.state) else mat.buttons.elements_tab()
			var ic: Control = Tok.icon("suitdisc:" + su, PX) if Draft.on(Game.state) else ConvertTray.box(su, PX, "")
			ic.set_meta("flying", true)
			app.add_child(ic)
			ic.global_position = from - Vector2(PX, PX) / 2
			var to := (ring.get_global_rect().get_center() if ring else from) - Vector2(PX, PX) / 2
			var tw := ic.create_tween()
			tw.tween_interval(0.12 + i * 0.08)
			tw.tween_property(ic, "global_position", to, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			tw.tween_callback(func():
				Sfx.play("plink", i)
				if is_instance_valid(ring):
					MatCount.bounce(ring, 1.4)
				ic.queue_free())
			i += 1
		await get_tree().create_timer(0.2, false).timeout
		if not is_instance_valid(mat):  # the mat closed mid-animation
			return
	await get_tree().create_timer(0.6, false).timeout


## Love and Care shown: every card's points circle on the mat bounces once, 1 more.
func _grow_show(mat: DisplayMatScreen, grown: Array) -> void:
	if not Juice.on():
		return
	Sfx.play("plink")
	for n in grown:
		var card = mat.mat_nodes.get(n)
		if not (card is ItemCard and is_instance_valid(card)):
			continue
		var num: Label = card.get_node_or_null("Badge/Num")
		if num and num.text.is_valid_int():
			num.text = str(int(num.text) + DraftCaps.grows_by(Game.state) * (2 if card.opts.get("complete") else 1))
		MatCount.bounce(card.get_node_or_null("Badge"), 1.5)
	await get_tree().create_timer(0.6, false).timeout


## The run's last count (the user, 2026-12-19): the mat closes, the board fills, then the
## results over it (RunFlow._show_end()).
func _end_run() -> void:
	Game.ctx.endShown = "ended"  # not before the board's pour
	app.close_panel(false)  # before the count: on an ended run it clears endShown, and the results opened twice (the user, 2026-12-20)
	var p := _to_pour(func(): Game.finish_draft_check())
	p.nodes = []  # nothing to collect any more
	p.end = true
	DraftBoard.show_on(app, p, func(): app.run_flow._show_end(false))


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
	_gather(got, _gathered, "", dlg)


## The gathering window closed: what's left of it, or on to the choices.
func _gathered() -> void:
	Game.ctx.erase("gathering")
	if not DraftPay.gathering(Game.state).is_empty():  # some left untapped: offered again, never stuck
		_catch_up()
	elif not DraftPath.prize(Game.state).is_empty():  # Metal Detector's
		CardPrize.run(app, _gathered)
	elif Draft.phase(Game.state) in ["ready", "map"]:
		_draft_next()
	else:
		Game.state_changed.emit()
		var s := Game.state
		create_tween().tween_callback(func(): if is_same(Game.state, s): _stations_ahead()).set_delay(1.0)  # the choices fly in first


## What the board pours in (DraftBoard.score): the run before and after `step`,
## (Draft.advance), and the nodes it passed.
func _to_pour(step: Callable) -> Dictionary:
	var s := Game.state
	var late := DraftPath.unmapped(s)  # its score is counted already, a station's stop too
	var q: float = s.checkLog[-1].q if late else Game.mat_score().total
	var p := {"from": DraftPath.board_at(s), "was": Draft.quarks(s) - (q if late else 0.0), "q": q, "tiers": Orders.tiers(int(s.checkLog[-1].v if late else s.visits))}
	var solo := DraftPath.solo_board(s)
	if solo:  # from where the bar stood: a station's node, the score past it faded
		p.from = minf(DraftPath.free_at(p.was), DraftPath.reach(s))
	var beaten := DraftPath.beaten_stations(s).size() - int(DraftPath.stop_unmapped(s))
	var nodes: Array = s.draft.get("nodes", [])
	var left := range(nodes.size()).filter(func(i): return not nodes[i].get("got"))
	step.call()
	p.nodes = left.filter(func(i): return nodes[i].get("got"))
	p.beat = beaten if DraftPath.beaten_stations(s).size() > beaten else -1
	p.to = DraftPath.board_at(s)
	if solo and DraftPath.solo_board(s):  # one fill: the run's total, the solid part held at the next station
		p.free = maxf(DraftPath.free_at(p.was + q), DraftPath.reach(s) if s.draft.get("won") else 0.0)  # the finish: the whole path
		p.to = minf(p.free, DraftPath.reach(s))
	p.due = DraftPath.station_due(s) or Draft.grand(s) or s.get("ended") and s.draft.get("won") == true
	return p


## The gathering window, with a station's name on it if given, or in the
## reward's own window; first the stations to choose from if a challenge's
## elements wait (roll: what comes with them); then `then`.
func _gather(roll: Array, then: Callable, station := "", reward: LockInReward = null, on_mat := false) -> void:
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
		if g.get("gift"):  # the opening's: one big tap, the Convert button's picture
			pop.actions = [["Gather Elements", "act:quark"]]
			pop.heading = "Tap to Gather Elements!"
		pop.more = int(g.n) * (offer.size() if pop.each else 1)
		pop.on_pick = func(st: String, i: int) -> Array: return Game.draft_do(DraftPay.gather, [st, offer[i][2]])
		if (reward != null or on_mat) and app.panel_node is DisplayMatScreen and is_instance_valid(app.panel_node.page):
			app.panel_node.playing = false
			app.panel_node._redraw()  # its page full size first (_page_room)
			pop.page = app.panel_node.page  # on the mat, no window (the user, 2026-12-16)
			pop.reward = null
	pop.fly_to = app.hub.button_center("inv")
	pop.size = app.size
	pop.done.connect(then)
	app.add_child(pop)
	app.sync_hub()
	pop.tree_exited.connect(func(): if is_inside_tree(): app.sync_hub())
