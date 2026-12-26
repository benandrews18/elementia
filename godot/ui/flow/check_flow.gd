## A challenge, from its intro and the hand dealt to the Lock-In count and the
## medal.
class_name CheckFlow
extends Node

@onready var app: App = get_parent()
var _empty_says: Array = []  # Professor Mouse's lines at an empty first check, still to come
var _empty_for: Variant = null  # the check hand they're about


## The Convert tray opened from a check with cards.
func _check_convert() -> bool:
	return app.panel == "convert" and Game.check_hand() != null


## In a check with cards the hub's middle button is Play (or Pass), Inventory is
## Discard and Market is Draw (the user, 2026-11-28), the To-Do List is
## Draft & Craft's map, else greyed (2026-12-13); Codex as usual. True if handled.
func _hand_tap(mat: DisplayMatScreen, id: String) -> bool:
	if id != "market" and is_instance_valid(mat.draw_tray):  # another button: Draw's tray goes
		ConvertTray.toggle_draw(mat)
	match id:
		"home":
			if mat.browsing:
				mat.browse(false)
			else:
				mat.hand.hand_play()  # a coroutine: never inside a ternary (Godot stops it there)
		"market": ConvertTray.toggle_draw(mat)  # Draw: its tray of elements (the user, 2026-12-15)
		"inv": mat.hand.hand_discard()  # Discard
		"jobs":
			if Draft.on(Game.state) and not mat.playing:
				DraftBoard.show_on(app)
		_:
			return false
	return true


## Lock In (under the mat, or the mat full after a play): the check's count,
## then on.
func hand_lock_in() -> void:
	var mat := app.hand_mat()
	if mat == null or mat.playing:
		return
	if QuickRules.running():
		QuickRules.current.lock_in()
	elif Game.ctx.get("challengeTest"):
		app.lab_flow.challenge_lock_in()
	elif Draft.on(Game.state):
		app.draft_flow._draft_lock_in()
	elif Game.state.get("finalCheckPending"):
		_final_lock_in()
	else:
		_lock_in()


## A check ending itself (nothing more fits). The run's first check with
## no item cards at all (the user, 2026-11-27): Professor Mouse says so
## first (two messages, Next), then the Lock In as usual.
func auto_lock_in() -> void:
	var h = Game.check_hand()
	if not _empty_says.is_empty():
		if is_same(_empty_for, h) and app.has_node("EmptyCheckBlock"):
			return  # Mouse is already saying it
		_empty_says = []  # left over from a check that's gone
		if app.mouse.next_step.is_connected(_empty_next):
			app.mouse.next_step.disconnect(_empty_next)
	var mat := app.hand_mat()
	if mat == null or mat.playing:
		return  # already counting (Pass came first)
	if h == null or app.tutorial.running() or Game.state.get("matChecked") or Game.state.get("finalCheckPending") or Game.ctx.get("challengeTest") or Draft.on(Game.state) \
			or not (h.hand.is_empty() and h.deck.is_empty()) or not Util.get_or(Game.state, "items", []).is_empty():  # truly nothing crafted yet (the user, 2026-11-27)
		hand_lock_in()
		return
	var block := Control.new()  # the game waits under him
	block.name = "EmptyCheckBlock"
	block.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	app.add_child(block)
	var turn := Orders.check_round(Game.state) + int(Data.t("MAT_CHECK_EVERY"))
	_empty_says = [["reacting_astonished", "Looks like you haven't crafted any items yet!"],
		["props_clipboard_checklist", "Try to craft some before the next Display Mat Challenge on turn %d! {🕒}" % turn]]
	_empty_for = h
	app.mouse.coaching = true
	app.mouse.next_step.connect(_empty_next)
	_empty_next(true)


func _empty_next(first := false) -> void:
	if not first:
		_empty_says.pop_front()
	if not _empty_says.is_empty():
		var k := 3 - _empty_says.size()
		app.mouse.show_tip(_empty_says[0][0], _empty_says[0][1], "bottom-left", null, 17, -1.0, "%d/2" % k)
		return
	app.mouse.next_step.disconnect(_empty_next)
	app.mouse.end_coach()
	var block := app.get_node_or_null("EmptyCheckBlock")
	if block:
		block.queue_free()
	hand_lock_in()


## Lock In: the count, the Bonus Dice window, then the station. A mat that misses the breakpoint on a turn
## that can end the run asks first, and ends it.
func _lock_in() -> void:
	if Game.lock_in_ends_run():
		ConfirmDialog.ask(app, "Your mat doesn't have enough points to continue!
If you lock-in now your run ends here.
Are you sure?", func():
			app.close_panel(false)
			Game.confirm_lock_in())
		return
	var reward := Game.reward_of(Orders.reward_for(Game.mat_score().total, Orders.check_round(Game.state)))
	var tiers := Orders.tiers(Orders.check_round(Game.state))
	_count_then(func():
		if not await app.draft_flow.capstone_pays():
			return
		var dlg := LockInReward.make()
		dlg.dice = reward.dice
		dlg.unknown = reward.unknown
		dlg.quarks = Game.mat_score().total
		dlg.tiers = tiers
		dlg.sc = Game.mat_score()
		dlg.size = app.size
		dlg.on_done = func():
			app.close_panel(false)
			Game.confirm_lock_in()
		app.add_child(dlg))


## Under the shutter: the mat-expansion reveal on a growth turn, then this
## check's challenge (or `then`).
func _check_intro(then := _challenge) -> void:
	var mat := app.panel_node as DisplayMatScreen
	var r := MatExpand.fresh_rect(mat) if mat else Rect2()
	if r.size == Vector2.ZERO:
		then.call()
		return
	var grows := mat.view == "mat"  # the growing shows on the mat page, not the elements page
	if grows:
		mat.show_stage(Mat.stage(Game.state) - 1)  # under the shutter: the mat as it was
	var s := Game.state
	while is_inside_tree() and app.get_children().any(func(c): return c is Shutter and not c.is_queued_for_deletion()):  # once the doors have parted
		await get_tree().process_frame
	if not is_inside_tree() or not is_same(Game.state, s):  # the run was left meanwhile
		return
	var mx := MatExpand.new()
	if grows and is_instance_valid(mat):
		mx.pages = mat.grow(MatExpand.GROW)
	mx.hole = r
	mx.on_done = then
	mx.size = app.size
	app.add_child(mx)


func _challenge() -> void:
	var s := Game.state
	var o = Orders.current(s)
	if o == null or int(o.round) != int(s.visits):
		_deal_hand()
		return
	if not s.get("sawOrderTip") and not Progress.tip_hidden("orderTip") and not app.tutorial.running():
		s.sawOrderTip = true
		Progress.save_all()
		MatRules.order_tip(app).closed.connect(func(): OrderInfo.open(app).tree_exiting.connect(_deal_hand, CONNECT_ONE_SHOT))
		return
	OrderInfo.open(app).tree_exiting.connect(_deal_hand, CONNECT_ONE_SHOT)


## Too many cards for a deck: the player picks its cards, then the hand is dealt (nothing if it is already).
func ask_deck() -> void:
	if Game._in_check() and Game.state.get("hand") == null and Hand.must_choose(Game.state) and not app.get_children().any(func(c): return c is DeckPick):
		DeckPick.ask(app).closed.connect(func():
			Game.deal_hand()
			_deal_hand())


## The held hand flies in (the challenge window closed, or there was none).
func _deal_hand() -> void:
	if Game._in_check() and Game.state.get("hand") == null:
		ask_deck.call_deferred()  # the window before it is only just leaving: no child added meanwhile
		return
	if HandView.deal_at >= 0:
		return
	while is_inside_tree() and (get_tree().paused or app.get_children().any(func(c): return (c is Shutter or c is OrderInfo) and not c.is_queued_for_deletion())):  # seen being dealt (the user, 2026-12-17)
		await get_tree().process_frame
	if HandView.deal_at >= 0:
		return
	HandView.deal(0.15)
	var mat := app.hand_mat()
	if mat:
		mat._redraw()


## The final score: opens the mat if it's closed; then the count and Run
## Complete.
func _final_lock_in() -> void:
	if app.panel != "drawer":
		app.open_panel("drawer")
		return
	_count_then(func():  # the medal first (the user, 2026-11-29), then the final score as usual
		if not await app.draft_flow.capstone_pays():
			return
		_medal(func():
			Game.confirm_final_lock_in()
			app.close_panel()))


## The Grand Exhibition's medal, after its count.
func _medal(on_done: Callable) -> void:
	var dlg := LockInReward.make()
	dlg.sc = Game.mat_score()
	dlg.quarks = dlg.sc.total
	dlg.medal = Orders.medal(dlg.quarks)
	dlg.tiers = Orders.tiers(Orders.check_round(Game.state))
	dlg.size = app.size
	dlg.on_done = on_done
	app.add_child(dlg)


## Plays the drawer's Lock-In count with input blocked (and Home can't
## score twice), then runs then_do.
func _count_then(then_do: Callable) -> void:
	var mat := app.panel_node as DisplayMatScreen
	if mat == null or mat.playing:
		return
	var block := Control.new()
	block.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	app.add_child(block)
	app.hub.greyed = true  # the Lock-In button greys: no second tap while it counts
	app.hub._build()
	var held := [block]  # emptied once unblocked: a lambda capturing a freed node errors when called again
	var unblock := func():  # also when the mat goes mid-count (its count never finishes then)
		if not held.is_empty() and is_instance_valid(held[0]):
			held[0].queue_free()
			app.hub.greyed = false
			app.hub._build()
		held.clear()
	mat.tree_exiting.connect(unblock)
	mat.count.play_lock_in(func():
		unblock.call()
		Juice.buzz(true)  # the count's end: a key moment
		then_do.call())
