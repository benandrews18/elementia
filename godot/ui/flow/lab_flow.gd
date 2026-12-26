## The Combo Lab, and the Challenge Tests played in it. The real run waits
## meanwhile.
class_name LabFlow
extends Node

@onready var app: App = get_parent()
const LAB_BAR := 40.0  # Combo Lab's exit bar
var _real: Array = []  # Combo Lab: the real run and its context, put back on exit
var _aside: Array = []  # the run's windows, out of sight and still meanwhile
var _lab: Array = []  # a Challenge Test: the lab's run and context, put back when it ends


## Combo Lab (the title screen): a sandbox mat. The real run
## is put aside and a throwaway one takes its place: every item owned (but
## a capstone's unlocks this player has never seen), visit 20 so the Quark
## Meter has room, never saved. The mat fills the screen under "✕ Exit Combo
## Lab"; the hub, the screen and the floating buttons are hidden.
## From a run (the Inventory's button; the user, 2026-11-23): that run's
## items, its mat and its visit instead, free to try combos on; the run's
## own mat stays locked in between checks.
func open_combo_lab(from_run := false) -> void:
	_real = [Game.state, Game.ctx]
	var seen := {}
	for n in Progress.seen_capstones() + Game.state.get("items", []):
		seen[n] = true
	var unlocked: Dictionary = Data.t("UNLOCKED_BY")
	var lab := Game.fresh_state()
	lab.items = Data.t("CORE_ITEM_NAMES").filter(func(n): return not unlocked.has(n) or seen.has(unlocked[n]))
	lab.bingoCenterChosen = true
	lab.visits = 20
	if from_run:
		lab.capRun = {} if DraftCaps.cap(Game.state) == "" else {"cap": DraftCaps.cap(Game.state)}
		lab.capsOn = Mat.caps_owned(Game.state).filter(func(n): return n == DraftCaps.cap(Game.state))  # its button on, to try it
		lab.grow = Util.get_or(Game.state, "grow", {})
		lab.ups = Util.get_or(Game.state, "ups", {})
		lab.items = Game.state.items.duplicate()
		lab.mat = Game.state.mat.duplicate()
		lab.visits = Game.state.visits
		if Draft.on(Game.state):
			lab.demoStage = Game.state.demoStage
		lab.checkRound = Game.state.get("checkRound")  # the mat's size on a growth check (Mat.stage)
		lab.matChecked = Game.state.get("matChecked", false)
	Game.state = lab
	Game.ctx = Game.fresh_ctx()
	Game.ctx.comboLab = true
	Game.ctx.labFromRun = from_run  # no top bar: the mat's Exit goes back to the Inventory (the user, 2026-11-27)
	_aside = app.get_children().slice(app.hub.get_index() + 1).filter(func(c): return c is Control and c.visible and not c.is_queued_for_deletion() and not App._is_fx(c))
	for w in _aside:
		w.hide()
		w.process_mode = PROCESS_MODE_DISABLED
	app.hub.visible = false
	app.dev_shown(false)  # the Dev Panel would replace the lab's run and save it over the real one
	app.open_panel("drawer")
	if is_instance_valid(app.screen):
		app.screen.visible = false
	if from_run:
		return
	var bar := Tok.make("res://ui/pieces/lab_bar.tscn") as Control
	bar.name = "LabBar"
	bar.size = Vector2(app.size.x, LAB_BAR)
	bar.gui_input.connect(func(ev): if Tap.tap(ev): close_combo_lab())
	app.add_child(bar)
	var exit_text: Label = bar.get_node("Text")  # to the left: the Challenge Test button on the right
	exit_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	exit_text.offset_left = 16
	var test := Tok.label("Challenge Test", 12, Tok.CARD_INK, 900)
	test.name = "Test"
	test.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	test.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	test.add_theme_stylebox_override("normal", Tok.box(Tok.GOLD, 12, 0, Color.BLACK, 3, 2, Color(0, 0, 0, 0.35)))
	test.size = Vector2(124, 28)
	test.position = Vector2(app.size.x - 130, (LAB_BAR - 28) / 2)
	test.mouse_filter = Control.MOUSE_FILTER_STOP
	test.gui_input.connect(func(ev): if Tap.tap(ev):
		if _lab.is_empty():
			_challenge_pick()
		else:
			end_challenge_test())
	bar.add_child(test)


## A run's lab, Exit: back to that run's Inventory.
func exit_run_lab() -> void:
	close_combo_lab()
	app.open_panel("drawer")


func close_combo_lab() -> void:
	if _real.is_empty():
		return
	var from_run: bool = Game.ctx.get("labFromRun") == true
	Game.state = _real[0]
	Game.ctx = _real[1]
	_real = []
	_lab = []
	app.hub.visible = true
	app.dev_shown(true)
	var bar := app.get_node_or_null("LabBar")
	if bar:
		bar.name = "LabBarGone"  # a lab opened again this frame gets the name (its Test button is found by it)
		bar.queue_free()
	app.close_panel(false)  # the lab's mat
	if not from_run:  # opened from the title screen: back to it
		app.show_welcome()
	app.close_panel()  # a run left in a challenge: its hand again
	for w in _aside:
		if is_instance_valid(w):
			w.process_mode = PROCESS_MODE_PAUSABLE
			w.show()
	_aside = []
	if is_instance_valid(app.screen):
		app.screen.visible = true
	Game.state_changed.emit()


## The Challenge Test (the user, 2026-11-22): card playing at a check, tried
## in the Combo Lab before real checks use it. Pick a check round; a copy of
## the real run (its items, the mat as far as it fits) plays that check with
## a hand. Nothing is saved; Lock In shows the reward, then back to the lab.
func _challenge_pick() -> void:
	var d := ParchDialog.open(app, "res://ui/windows/mat/challenge_test.tscn")
	var grid: Control = d.get_node("Window/Content/Rounds")
	var every := int(Data.t("MAT_CHECK_EVERY"))
	for r in range(every, int(Data.t("RUN_COMPLETE_VISIT")) + 1, every):  # the regular game's checks (40 is freeplay's cap)
		var b: Control = Tok.make("res://ui/pieces/pill_button.tscn")
		b.get_node("Text").text = str(r)
		b.custom_minimum_size = Vector2(62, 46)
		b.name = "R%d" % r
		b.gui_input.connect(func(ev): if Tap.tap(ev):
			d.close()
			start_challenge_test(r))
		grid.add_child(b)


func start_challenge_test(round: int) -> void:
	if _real.is_empty():
		return
	_lab = [Game.state, Game.ctx]
	var s: Dictionary = _real[0].duplicate(true)
	s.visits = round
	s.matChecked = round > int(Data.t("MAT_CHECK_EVERY"))
	s.checkRound = round
	s.order = null
	s.ended = false
	s.runComplete = false
	s.finalCheckPending = false
	s.quickSavedMat = null
	s.wholeDeck = true
	Game.state = s
	Game.ctx = Game.fresh_ctx()
	Game.ctx.comboLab = true
	Game.place_mat_cards(s.mat.duplicate())  # what fits this round's mat
	Game.state.hand = Hand.deal(s)
	Game.ctx.challengeTest = round
	_test_label("End Test")
	app.hub.visible = true  # the hand's buttons
	app.open_panel("drawer")
	Game.start_check_order()
	OrderInfo.open(app)


func end_challenge_test() -> void:
	if _lab.is_empty():
		return
	Game.state = _lab[0]
	Game.ctx = _lab[1]
	_lab = []
	_test_label("Challenge Test")
	app.hub.visible = false
	app.open_panel("drawer")
	Game.state_changed.emit()


func _test_label(text: String) -> void:
	var t := app.get_node_or_null("LabBar/Test") as Label
	if t:
		t.text = text


## The test's Lock In: the real count, the reward this round would give,
## then back to the lab.
func challenge_lock_in() -> void:
	var total: float = Game.mat_score().total
	var reward := Game.reward_of(Orders.reward_for(total, int(Game.ctx.challengeTest)))
	app.check_flow._count_then(func():
		var dlg := LockInReward.make()
		dlg.dice = reward.dice
		dlg.unknown = reward.unknown
		dlg.quarks = total
		dlg.tiers = Orders.tiers(int(Game.ctx.challengeTest))
		dlg.sc = Game.mat_score()
		dlg.size = app.size
		dlg.on_done = end_challenge_test
		app.add_child(dlg))
