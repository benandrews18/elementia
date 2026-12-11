## Draft & Craft's steps: the hub's middle button, packs, cards, rival stations.
class_name DraftFlow
extends Node

@onready var app: App = get_parent()


## Draft & Craft's Home, on its own screen.
func _draft_home() -> void:
	match Draft.phase(Game.state):
		"start": (app._screen as DraftScreen).begin()
		"packs": draft_pack()
		"ready":
			Game.start_draft_check()
			var foe = Draft.rival(Game.state, int(Game.state.visits))
			var final := int(Game.state.draft.n) == Draft.FINAL
			var line := OrderInfo.shutter_line(Orders.current(Game.state))
			if foe != null:
				line = "Beat %s's display!" % Draft.short(foe.station)
			var sh := Shutter.play(app, "Station Challenge!" if foe != null else "Display Mat Challenge!", line, func():
				HandView.hold()
				app.open_panel("drawer")
				if foe == null:
					app.check_flow._challenge()
				else:
					app.panel_node.rival = foe
					app.panel_node._redraw(), "THE FINALE" if final else "")
			if foe != null:
				sh.tree_exited.connect(_station_display)
		"check", "pick", "badges", "galactic", "cards", "stations": app.open_panel("drawer")  # back to it (the app was closed in between)


## The station shows its display and counts it (the user, 2026-12-04); then
## the window says so, and it clears the mat for the player's.
func _station_display() -> void:
	if is_inside_tree() and app.panel_node is DisplayMatScreen and not app.panel_node.rival.is_empty():
		app.check_flow._count_then(func():
			OrderInfo.open(app).tree_exiting.connect(func():
				if is_inside_tree() and app.panel_node is DisplayMatScreen:
					app.panel_node.count.rival_out(func():
						app.check_flow._deal_hand()
						app.sync_hub()))
			app.sync_hub())  # grey till the player's turn


## Draft & Craft is on the mat all along, but for its start and first packs.
func _draft_mat() -> bool:
	return Draft.on(Game.state) and not Game.state.get("ended") and not Game.ctx.get("comboLab") and Draft.phase(Game.state) in ["check", "pick", "badges", "galactic", "cards", "stations"]


## A saved run: straight back to the mat.
func _draft_resume() -> void:
	if _draft_mat() and app.panel == "":
		app.open_panel("drawer")


## Straight on to the next challenge when nothing else is to choose (the user, 2026-12-03).
func _draft_next() -> void:
	if is_inside_tree() and Draft.phase(Game.state) == "ready":
		if app.panel_node is DisplayMatScreen:
			app.panel_node.playing = true  # as it is until the curtain covers it
		_draft_home()
	elif Draft.phase(Game.state) == "stations" and app.panel_node is DisplayMatScreen:  # the card's in the deck: now a station
		app.panel_node.playing = false
		app.panel_node._redraw()
		app.sync_hub()
	elif _draft_mat() and app.panel == "":  # the starting capstone's badges (Fruit Cake): on the mat
		app.open_panel("drawer")


## A starting pack opened: its cards.
func draft_pack(i := 0) -> void:
	var got: Array = Game.draft_do(Draft.open_start_pack, [i])
	if not got.is_empty():
		Juice.buzz()
		if app._screen is DraftScreen:  # fanned out, then into the deck's list (the user, 2026-12-10)
			app._screen.reveal(got, func(): _draft_next.call_deferred())
		else:
			UnlockReveal.show_on(app, "", got, "Card Pack!").tree_exited.connect(func(): _draft_next.call_deferred())


## A capstone built: its card and confetti; a card chosen on the mat flies
## to the deck itself.
func draft_got(name: String, flies := true) -> void:
	Juice.buzz()
	if Data.t("ITEM_TIER").get(name) == "CAPSTONE":
		app.craft_flow._celebrate(name)
	elif flies:
		app.craft_flow._craft_peek(name)
	create_tween().tween_callback(_draft_next).set_delay(1.8)  # a chosen card: once it's in the deck (a capstone built: nothing)


## No card taken: its element flies to the deck, then on.
func draft_skip() -> void:
	var pop := RollPopup.make()
	pop.roll = Game.draft_do(Draft.skip)
	if pop.roll.is_empty():  # a galactic pack skipped: nothing to roll
		pop.free()
		_draft_next()
		return
	if app.panel_node is DisplayMatScreen:
		app.panel_node.choice = ""
		app.panel_node.playing = true  # as it is till the next challenge's curtain
	pop.fly_to = app.hub.button_center("inv")
	pop.size = app.size
	pop.done.connect(_draft_next)
	app.add_child(pop)
	app.sync_hub()


## Its Lock In: the count, the reward, then the elements to gather; the
## choices follow on the mat. A miss (or
## the last challenge) ends the run; stopping early on a miss asks first.
func _draft_lock_in(sure := false) -> void:
	var s := Game.state
	var total: float = Game.mat_score().total
	var tier := Orders.reward_for(total, int(s.visits))
	var final := int(s.draft.n) == Draft.FINAL
	if tier == 0 and not final and not sure and not Hand.mat_full(s.hand, s):
		ConfirmDialog.ask(app, "Your mat doesn't have enough points to continue!
If you lock-in now your run ends here.
Are you sure?", _draft_lock_in.bind(true))
		return
	app.check_flow._count_then(func():
		if final:
			app.check_flow._medal(func():
				app.close_panel(false)
				Game.finish_draft_check())
			return
		if tier == 0:
			app.close_panel(false)
			Game.finish_draft_check()
			return
		var dlg := LockInReward.make()
		var foe = Draft.rival(s, int(s.visits))
		if foe != null:
			dlg.success = "%s\nChallenge Success!" % Draft.short(foe.station)
		dlg.why_dice = "%s Quarks: +%d elements"
		dlg.dice = Draft.dice(tier, foe != null)
		dlg.unknown = Game.reward_of(tier).unknown and foe == null
		dlg.quarks = total
		dlg.tiers = Orders.tiers(int(s.visits))
		dlg.sc = Game.mat_score()
		dlg.size = app.size
		dlg.on_done = _draft_gather if foe == null else func():  # its elements, then its badges and display's cards
			if app.panel_node is DisplayMatScreen:
				app.panel_node.rival = {}
			_draft_gather()
		app.add_child(dlg))


func _draft_gather() -> void:
	Game.ctx.gathering = true  # the mat's choices wait for it
	if app.panel_node is DisplayMatScreen:
		app.panel_node.playing = false  # counted: the mat stays open here, so it redraws again
	var pop := RollPopup.make()
	pop.roll = Game.finish_draft_check()
	if pop.roll.is_empty():
		pop.free()
		return
	pop.fly_to = app.hub.button_center("inv")
	pop.size = app.size
	pop.done.connect(func():
		Game.ctx.erase("gathering")
		if Draft.phase(Game.state) == "ready":
			_draft_next()
		else:
			Game.state_changed.emit())
	app.add_child(pop)
	app.sync_hub()
	pop.tree_exited.connect(func(): if is_inside_tree(): app.sync_hub())
