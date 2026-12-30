## The game's frame: the current screen (map / station), the panel open over
## it (the drawer with the Display Mat), and the hub bar on top of
## everything. Decides the Home button's face and what tapping it does.
## This file, top to bottom:
##   setup, the dev overlay, sync() (the screen follows Game.ctx.screen)
##   Back and windows: back(), window_open, clear_windows
##   opening things: tutorials, cards, Items, Settings, tips, Convert
##   panels over the screen: open_panel, close_panel
##   the hub bar: home_face, pins, the tracked pill, sync_floats, sync_hub
##   moving: rolling, travel, go_map, dips and fades
##   on_hub: what each hub button does
class_name App
extends Control

const EDGE := 6.0  # the 🔍 and ⚛️ corner buttons' gap to the screen's side (the user, 2026-11-26: room for the tracked pill)

var panel := ""  # "", "drawer" (the Display Mat), "convert", "market" or "todo"
var squares_card := ""  # the card _squares is for (a new run or a load starts afresh)
var market_playing := false
var market_plays := 0  # how often the Market's moment has played (tests read it)
var screen: Control
var _screen_name := ""
var panel_node: Control
var _items: ItemsScreen  # the Items screen once opened: hidden when closed, its rows kept (building and freeing ~100 was a stutter)
var _under: Control  # the Display Mat kept open under the Convert tray (back to it on close)
@onready var hub: HubBar = $Hub
@onready var floats: Control = $Floats  # the 🔍 button and the tracked pill, under the hub, over the panels
@onready var mouse: MouseTip = $MouseLayer/Mouse  # Professor Mouse, on a layer above everything
@onready var tutorial: Tutorial = $Tutorial  # the first-play tutorial (its steps: ui/tutorial/tutorial.tscn)
@onready var hints: Hints = $Hints  # later plays' 💡 hints (ui/tutorial/hints.tscn)
## A new game's opening (until its first visit) and Quick Rules: a Settings
## gear on a layer over everything, always tappable (the user, 2026-11-28);
## Settings opened over Quick Rules goes on that layer too (_top).
var opening := false
@onready var _top: Control = $TopLayer/Top
@onready var run_flow: RunFlow = $RunFlow  # a run's start and end
@onready var craft_flow: CraftFlow = $CraftFlow  # what a craft shows
@onready var market_flow: MarketFlow = $MarketFlow  # the Market's own moment
@onready var check_flow: CheckFlow = $CheckFlow  # a challenge, from its intro to its medal
@onready var draft_flow: DraftFlow = $DraftFlow  # Draft & Craft's steps
@onready var lab_flow: LabFlow = $LabFlow  # the Combo Lab and Challenge Tests
var _gear: Control
const LAB_TOP := 52.0  # where the lab's mat starts, under it
static var current: App  # the running app, for screens that need it (crafting)


# ---- setup and sync

## The layers are ui/app.tscn: the corner buttons, the hub, Professor Mouse (over
## the windows), the top layer (over Quick Rules). The screens and windows are
## added to them while playing.
static func make() -> App:
	return Tok.make("res://ui/app.tscn")


func _enter_tree() -> void:
	current = self


func _ready() -> void:
	hub.pressed.connect(on_hub)
	_gear = StationScreen.gear_button(size.x)
	_gear.set_meta("cmp", "settings:top")
	_gear.visible = false
	_top.add_child(_gear)
	# Input reaches the last child first: the tutorial stays last, so it sees
	# every tap before a window that closes on "the next press anywhere".
	child_entered_tree.connect(func(n): if n != tutorial and is_instance_valid(tutorial): move_child.call_deferred(tutorial, -1))
	child_entered_tree.connect(_entered)
	_top.child_entered_tree.connect(_entered)
	_resume_run.call_deferred()
	Game.state_changed.connect(sync)
	if OS.is_debug_build() and ResourceLoader.exists("res://dev/dev_chat.gd"):  # F1 dev notes: never in an export (dev/* excluded)
		add_child(load("res://dev/dev_chat.gd").new())
	Game.crafted.connect(craft_flow._on_crafted)
	resized.connect(sync_floats)  # they sit on the bottom edge
	sync()
	sync_dev()


func _exit_tree() -> void:
	get_tree().paused = false


## The run stands still while a menu is up: the title screen, Settings and
## every window opened from them (group "menu"). The tree is paused: the App and
## its menus go on (PROCESS_MODE_ALWAYS), all the rest of its children stop
## (PAUSABLE: app.tscn, _entered()). A timer of the run's own is
## create_timer(t, false), or it goes on meanwhile.
func hold_run(menu: Control) -> void:
	menu.process_mode = PROCESS_MODE_ALWAYS
	menu.add_to_group("menu")
	menu.tree_exited.connect(_sync_hold)
	menu.visibility_changed.connect(_sync_hold)  # hidden under Quick Rules
	_sync_hold()


func _sync_hold() -> void:
	if not is_inside_tree():
		return
	var was := get_tree().paused
	get_tree().paused = get_tree().get_nodes_in_group("menu").any(func(m): return m.is_visible_in_tree() and not m.is_queued_for_deletion())
	if was and not get_tree().paused:
		_resume_run.call_deferred()


## What opens while the run is held is a menu's; the rest is the run's.
func _entered(n: Node) -> void:
	if n.process_mode != PROCESS_MODE_INHERIT:
		return
	if not get_tree().paused:
		n.process_mode = PROCESS_MODE_PAUSABLE
	elif n is Control:
		hold_run(n)
	else:
		n.process_mode = PROCESS_MODE_ALWAYS


## The menus closed (or a start without them): what changed meanwhile shows
## now, and a run just loaded goes on where it was saved.
var _loaded := true
func _resume_run() -> void:
	if not is_inside_tree() or get_tree().paused or Game.ctx.get("comboLab") or Game.ctx.get("demo"):
		return
	sync()
	if not _loaded:
		return
	_loaded = false
	tutorial.resume()  # a run saved mid-tutorial
	if Draft.on(Game.state):
		draft_flow._draft_resume()
	elif Game.state.get("finalCheckPending"):
		_final_check()
	elif Game.state.get("checkFor") != null and not Game.state.get("ended"):
		_travel(Game.state.checkFor)


## Developer mode (prefs.devMode): the 🛠 button and its Dev Panel, on a
## layer above everything (they're used over the end screens too).
func sync_dev() -> void:
	var layer := get_node_or_null("Dev")
	if Progress.prefs.get("devMode") != true:
		if layer:
			layer.queue_free()
			layer.name = "DevGone"
		return
	if layer:
		return
	layer = CanvasLayer.new()
	layer.name = "Dev"
	layer.layer = 3
	layer.process_mode = PROCESS_MODE_ALWAYS
	add_child(layer)
	var panel := DevPanel.make()
	panel.visible = false
	var fab := Button.new()  # .dev-fab
	fab.name = "Fab"
	fab.icon = Data.icon("🛠")
	fab.expand_icon = true
	fab.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var box := Tok.box(Tok.WOOD_DARK, 21, 2, Tok.GOLD)
	box.set_content_margin_all(9)
	for st in ["normal", "hover", "pressed", "focus"]:
		fab.add_theme_stylebox_override(st, box)
	fab.anchor_top = 0.42  # follows the screen's height (a CanvasLayer's controls anchor to the window)
	fab.anchor_bottom = 0.42
	fab.offset_left = 6
	fab.offset_right = 48
	fab.offset_bottom = 42
	fab.pressed.connect(func():
		panel.visible = not panel.visible
		panel.place(size))
	layer.add_child(fab)
	layer.add_child(panel)


## The screen follows Game.ctx.screen; the hub follows everything.
func sync() -> void:
	var want: String = "draft" if Draft.on(Game.state) else Game.ctx.screen if Game.ctx.get("current") or Game.ctx.screen == "map" else "map"
	var arrived := false
	if want != _screen_name:
		var from := _screen_name
		_screen_name = want
		if from != "":
			dip()
		if is_instance_valid(screen):
			screen.queue_free()
		screen = DraftScreen.make() if want == "draft" else StationScreen.make() if want == "station" else MapScreen.make()
		screen.process_mode = PROCESS_MODE_PAUSABLE
		add_child(screen)
		move_child(screen, 0)
		# Station transitions (step 26): arriving plays in; leaving for the map, a quick fade.
		if screen is StationScreen:
			StationScreen.list_mode = false  # every arrival in the card view (the user, 2026-11-26)
		if from in ["map", "draft"] and screen is StationScreen:
			screen.arrive()
			arrived = true
	if is_instance_valid(screen):
		screen.visible = not screen_covered()  # not drawn under an opaque panel
		if screen.visible and screen.stale:
			screen._redraw()
	sync_hub()
	sync_floats()
	if arrived:  # the tracked pill bounces as the 🔍 marks pop on
		for p in floats.get_children():
			if p.get_meta("cmp", "") == "tracked":
				p.pivot_offset = p.size / 2
				var tw := p.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tw.tween_property(p, "scale", Vector2(1.15, 1.15), 0.17).set_delay(StationScreen.ARRIVE_MARKS)
				tw.tween_property(p, "scale", Vector2.ONE, 0.17)
	if not is_inside_tree() or get_tree().paused:  # nothing opens over a menu: again once it closes (_resume_run)
		return
	market_flow._market_check()
	run_flow._maybe_end()
	run_flow._modes_news.call_deferred()
	_collection_found.call_deferred()


## Puts a shop card's row on the station's Crafting Bench (screenshots, tests).
func open_card(name: String) -> void:
	if screen is StationScreen:
		screen.select(name)


## Collections complete on the mat that were never found: their window, once
## nothing else is on screen (not during a Lock-In or the Market's moment).
func _collection_found() -> void:
	if Game.state.get("mode") in [null, "mission"] or Game.ctx.get("lockInCommitted") or market_playing or Game.ctx.get("comboLab") or Game.ctx.get("demo"):
		return
	if window_open():
		return  # something's open; the next change tries again
	var cols := Progress.undiscovered_on_mat()
	if not cols.is_empty():
		CollectionFound.show_on(self, cols)


# ---- Back and windows

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:  # Android's Back (quit_on_go_back is off)
		back()


func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("ui_cancel"):  # Escape
		back()


## Back / Escape: what tapping out of the top thing does, never a quit. The
## Dev Panel; else the top window's Close, else its backdrop (each window's
## own rules; one with neither opens Settings, the way out); else
## the open panel. Nothing open: nothing.
func back() -> void:
	if QuickRules.running():
		QuickRules.current.ask_leave()
		return
	if tutorial.running() and not tutorial.steps[tutorial.i].free:
		return  # the step needs what Back would close
	var dev := get_node_or_null("Dev")
	for p in dev.get_children() if dev else []:
		if p is DevPanel and p.visible:
			p.hide()
			return
	var wins := get_children().slice(hub.get_index() + 1).filter(func(c): return c is Control and c.visible and not c.is_queued_for_deletion())
	if not wins.is_empty():
		var w: Control = wins.back()
		var t: Control = w if w.name == "LabBar" else w.find_child("Close", true, false)
		if t == null:
			t = w.find_child("Dim", true, false)
		if t:
			_tap(t)
		elif not w is SettingsWindow:  # a step with no way to close: Settings, the way out (the user, 2026-12-16)
			open_settings()
		return
	if panel != "":
		close_panel()


## A tap on n, as a finger would.
static func _tap(n: Control) -> void:
	if n is BaseButton:
		n.pressed.emit()
		return
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.global_position = n.get_global_rect().get_center()
	Tap._down = null
	n.gui_input.emit(ev)


## A window open over the screen (anything added after the hub).
func window_open() -> bool:
	return get_children().slice(hub.get_index() + 1).any(func(c): return c is Control and not c.is_queued_for_deletion() and not _is_fx(c))


## A passing effect over the screen (confetti, a craft's flying cards and
## sparks, a played card's flight, a window on its way out), not a window: nothing waits for it
## (the user, 2026-11-28: the unlocks waited out the capstone's confetti).
static func _is_fx(c: Node) -> bool:
	return c.has_meta("fx") or c.has_meta("craft_fx") or c.has_meta("flying") or c.has_meta("leaving")


# ---- opening screens and windows

## The Periodic Table and the 16 Elements (Tutorial Messages): two
## windows, Next through them.
func show_elements() -> void:
	var intro := ParchDialog.open(self, "res://ui/windows/menu/tut_intro.tscn")
	intro.pressed.connect(func(b): if b == "Next":
		intro.close()
		var els := ParchDialog.open(self, TutElements.SCENE)
		els.pressed.connect(func(b2): if b2 == "Next": els.close()))


## How to Play (Settings): the first-play tutorial again, in a new game
## (this run goes into History).
## How to Play (the Play menu, Settings): Quick Rules again, on its own
## practice game; back where you were at its end.
func replay_tutorial() -> void:
	QuickRules.begin(self, Callable())


## The Inventory's "?" (the user, 2026-11-28): Quick Rules' Inventory and
## challenge steps; ✕ leaves any time; back to the Inventory after.
func inventory_rules() -> void:
	var was := panel
	ConfirmDialog.ask(self, "See the Inventory & Display tutorial?", func():  # asks first (the user, 2026-11-28)
		QuickRules.begin(self, func(): if was == "drawer": open_panel("drawer"), true))


func dev_shown(on: bool) -> void:
	var dev := get_node_or_null("Dev") as CanvasLayer
	if dev:
		dev.visible = on


## The run over for good (New Game, the end screen's Main Menu): into
## History, then a fresh state is saved, so Play starts a new run.
func end_run() -> void:
	leave_quick_rules()
	if tutorial.running():  # a tutorial left unfinished ends with its run
		tutorial.finish()
	clear_windows()
	_loaded = false
	Progress.record_history()
	Game.state = Game.fresh_state()  # before close_panel(): an ended run would reopen its end screen
	Game.ctx = Game.fresh_ctx()
	Progress.prefs.pinnedItems = []
	close_panel()
	Game._changed()


## Everything the old run had on screen goes with it (the user, 2026-12-16:
## its menus stayed over the next game and finishing them restarted the old
## mode). Their "when I close" hooks are cut first, so nothing of the old
## run carries on into the new one.
func clear_windows() -> void:
	for c in get_children().slice(hub.get_index() + 1) + _top.get_children():
		if not c is Control or c == _gear or c.is_queued_for_deletion():
			continue
		for sig in ["tree_exiting", "tree_exited"]:
			for con in c.get_signal_connection_list(sig):
				c.disconnect(sig, con.callable)
		c.queue_free()
		c.hide()  # what's in it no longer holds the run
	_sync_hold()
	mouse.hide_tip()
	market_playing = false


## The title screen over everything (launch, Settings' Home, the end
## screen's Main Menu); the run underneath is untouched.
func show_welcome() -> void:
	opening = false
	if not get_children().any(func(c): return c is WelcomeScreen and not c.is_queued_for_deletion()):  # Home from Settings opened over it
		hold_run(WelcomeScreen.show_on(self))


## An item's card, big (a tap on an item anywhere: CardPop).
func show_card(name: String) -> void:
	if Catalog.entry(name) == null or RefTree.duel:  # the full card is the run's
		return
	for c in get_children():
		if c is CardPop and is_instance_valid(c._bench) and not c.is_queued_for_deletion():  # a part tapped on its bench
			c.drill(name)
			return
	CardPop.open(self, name)


## The Items screen.
func open_items() -> void:
	open_panel("codex")


## Settings (the gear); page "rules" or "tuts" opens that window instead.
func open_settings(page := "") -> void:
	match page:
		"rules": ParchDialog.open(self, GameRules.SCENE)
		"tuts": ParchDialog.open(self, TutorialMessages.SCENE)
		_: hold_run(SettingsWindow.show_on(_top if QuickRules.running() else self))


func _process(_d: float) -> void:
	_top.position = global_position  # the App sits under a phone's notch
	_top.size = size
	_gear.position.x = size.x - StationScreen.GEAR_ROOM
	if opening and screen is StationScreen and not QuickRules.running():  # the first station: its own gear from here
		opening = false
	_gear.visible = (QuickRules.running() or opening or _gear_covered()) \
		and _top.get_child_count() == 1 and not get_children().any(func(c): return c is SettingsWindow or c is WelcomeScreen)


## A window with no ✕ over the screen (gathering, the mat rules, a curtain):
## the screen's own gear is under it, so Settings stays a tap away on the top
## layer (the user, 2026-12-16: no way out mid-run).
func _gear_covered() -> bool:
	var wins := get_children().slice(hub.get_index() + 1).filter(func(c): return c is Control and c.visible and not c.is_queued_for_deletion() and not _is_fx(c))
	return not wins.is_empty() and wins.back().name != "LabBar" and wins.back().find_child("Close", true, false) == null  # the lab's bar has its own gear


## Settings' Home, Reset and How to Play over Quick Rules: it ends first
## (its own "then" skipped).
func leave_quick_rules() -> void:
	if QuickRules.running():
		QuickRules.current.then = Callable()
		QuickRules.current.finish()


## A rules or tip window by name (mat_rules, mat_rules2, order, unknown).
func show_tip(name: String) -> void:
	match name:
		"mat_rules", "mat_rules2", "mat_rules3":  # 2, 3: straight to Quark Combos / Combo Multiplier (screenshots)
			var m := MatRules.show_on(self)
			if name == "mat_rules2":
				m._page(2, m.combos_title)
			elif name == "mat_rules3":
				m._page(3, m.multiplier_title)
		"order": MatRules.order_tip(self)
		"unknown": ParchDialog.open(self, UnknownTip.SCENE)


## An element's card (a tap on an element anywhere: ElementCard).
func show_element_card(sym: String) -> void:
	ElementCard.open(self, sym)


## The Convert tray with to_sym already picked as what to convert into;
## item: the card it's missing from (its bench rides on the tray).
func open_convert(to_sym: String, item := "") -> void:
	open_panel("convert")
	panel_node.to = to_sym
	panel_node.bench_item = "" if Draft.on(Game.state) else item  # its Crafting Bench on top of the tray (Draft & Craft buys cards, never crafts)
	panel_node._redraw()


# ---- panels

## Opens a panel over the screen ("drawer": the Display Mat).
func open_panel(name: String) -> void:
	if name == "convert" and panel == "drawer" and is_instance_valid(panel_node):
		_under = panel_node  # Convert opens over the mat (the user: not back to the map)
		panel_node = null
		panel = ""
	else:
		close_panel(false)
	if name in ["convert", "todo"]:  # from a full card's Crafting Bench: not under that card
		for c in get_children().filter(func(n): return n is CardPop):
			c.queue_free()
	if name == "drawer":
		Game.deal_hand(true)  # a check's mat: its hand, the first time
	if name in ["drawer", "codex"]:  # full screen: faded, never cut (the trays slide)
		dip()
	panel = name
	if name == "codex" and is_instance_valid(_items):
		panel_node = _items
		_items.reopen()
	elif name in ["drawer", "convert", "market", "todo", "codex", "pins"]:
		panel_node = {"drawer": DisplayMatScreen, "convert": ConvertTray, "market": MarketTray, "todo": TodoTray, "codex": ItemsScreen, "pins": PinsTray}[name].make()
		panel_node.process_mode = PROCESS_MODE_PAUSABLE
		add_child(panel_node)
		if name == "codex":
			_items = panel_node
		move_child(panel_node, floats.get_index())  # under the 🔍 button and the hub
		if name in ["convert", "market", "todo", "pins"]:  # the trays slide in from their own sides (the user, 2026-11-23)
			Juice.slide_in(panel_node, _tray_side(name))
	sync()


## Where a tray comes from and goes back to (none: just below its place).
func _tray_side(name: String) -> Vector2:
	return {"todo": Vector2(-size.x * 0.6, 0), "market": Vector2(0, -size.y * 0.4)}.get(name, Vector2.ZERO)


## While a challenge is played, whatever closes is back on its hand, never the
## map (the user, 2026-12-04), unless another panel is opening or it's over: back = false.
func close_panel(back := true) -> void:
	var stay := back and (Game.check_hand() != null or draft_flow._draft_mat())
	if stay and panel == "drawer":
		return
	if panel in ["drawer", "codex"] and (back or not is_instance_valid(_under)):
		dip()
	if is_instance_valid(_items) and panel_node == _items:
		_items.hide()
	elif is_instance_valid(panel_node):
		if panel == "drawer":
			panel_node.queue_free()
		else:
			Juice.slide_out(panel_node, _tray_side(panel))
	panel_node = null
	panel = ""
	if is_instance_valid(_under):
		if back:  # Convert closed: the mat under it again
			panel_node = _under
			_under = null
			panel = "drawer"
			sync()
			return
		_under.queue_free()
	_under = null
	if stay:
		open_panel("drawer")
		return
	if Game.state.get("ended"):  # e.g. after "Review my collection": the end screen again (New Game)
		Game.ctx.endShown = ""
	sync()


# ---- the hub bar, pins and the tracked pill

## What Home does right now.
func home_face() -> String:
	var s := Game.state
	var c := Game.ctx
	var sel = c.get("selectedMapStation")
	for n in get_children():
		if n is RollPopup and not n.collecting and not n.is_queued_for_deletion():
			return "gather" if n.page == null else "wait"  # the roll's chips wait: Gather collects them; on the mat they go by themselves
	if hand_mat():
		return "play"
	if Draft.on(s):
		if panel == "drawer" and Draft.phase(s) in ["pick", "shop", "badges", "galactic", "cards", "sell", "craft", "upgrade", "map", "ready"] and (panel_node as DisplayMatScreen).draft.choosing():  # the choice on the mat (the user, 2026-12-03)
			return {"pick": "open", "shop": "open" if panel_node.draft.pack_picked() else "buy", "badges": "buy" if panel_node.draft.buys_badge() else "add", "galactic": "add", "cards": "add", "craft": "craft", "upgrade": "upgrade", "sell": "done" if panel_node.draft.sale.is_empty() else "sell"}.get(Draft.phase(s), "next")
		if c.get("deckReview") and panel == "":  # the opening's deck: Start
			return "begin"
		return "close" if panel != "" else {"start": "visit", "packs": "open", "pick": "choose", "shop": "choose", "badges": "choose", "galactic": "choose", "cards": "choose", "stations": "choose", "sell": "choose", "craft": "choose", "upgrade": "choose"}.get(Draft.phase(s), "play")
	if c.get("awaitingStart"):  # the opening: Start, even over a tray (the user, 2026-11-26)
		return "start"
	if s.get("finalCheckPending") and (panel == "" or panel == "drawer"):
		return "final"
	if panel == "drawer" and c.screen == "map" and sel and can_travel_to(sel) and c.get("travelPromptFor") == sel:
		return "lockin"
	if panel == "market":  # the tray reads Map (tapping it closes the tray)
		return "map"
	if panel != "":
		return "close"
	if bench_row() != null:
		return "craft"
	if c.current and not s.get("rolledHere"):
		return "roll"
	if c.screen == "map" and sel and sel == s.get("lastStation"):
		return "shop"
	if c.screen == "map" and sel and can_travel_to(sel):
		return "travel"
	if c.screen == "map" and not sel and s.get("lastStation"):
		return "shop"
	return "map"


## The item on the Crafting Bench over the hub, the station's or its full card's: the hub's middle button
## crafts it (the user, 2026-12-28). null: none.
func bench_row() -> ShopRow:
	if panel != "" or not is_instance_valid(screen) or not screen is StationScreen:
		return null
	var pops := get_children().filter(func(c): return c is CardPop and not c.is_queued_for_deletion())
	return pops[-1].bench_row() if not pops.is_empty() else screen.bench_row()


## The hub on a bench's item: greyed until it can be made.
func _hub_bench() -> void:
	var row := bench_row()
	hub.crafting = row.entry.name if row else ""
	if row and home_face() == "craft":
		hub.muted = not row.can


const CRAFT_HOLD := 700  # ms: Home is Map or Roll again once it's made, a second tap in a hurry isn't theirs
var _craft_tap := -CRAFT_HOLD


## Every 📌 tap: pins or unpins (Game.toggle_pin). A new pin that isn't
## tracked asks "Track it now?" until "Don't ask again" is ticked, which
## sets Game Rules' "Auto-track on pin" to the answer (the user, 2026-11-26).
## Once tracked, the item flies from `from` to the pill.
## A screen rect (get_global_rect) in the App's own coordinates: on a phone
## the App sits below the notch (main.gd), so the two differ.
func local_rect(r: Rect2) -> Rect2:
	return Rect2(r.position - global_position, r.size)


static func pin(name: String, from := Rect2()) -> void:
	if RefTree.duel:
		RefTree.duel.pin(name)
		return
	var was := Progress.is_pinned(name)
	Game.toggle_pin(name)
	if was or current == null:
		return
	var app := current
	var fly := func(): if from.has_area() and Game.ctx.get("tracked") == name: app.fly_to_tracker(name, from)
	if Game.ctx.get("tracked") == name or Progress.prefs.get("pinAsked") == true:
		fly.call()
		return
	var dlg := []  # the window, for its tick box once answered
	var answer := func(yes: bool):
		if dlg[0].checked:
			Progress.prefs.pinAsked = true
			Progress.prefs.autoTrackOnPin = yes
		if yes:
			Game.track(name)
			fly.call()
		else:
			Progress.save_all()
	dlg.append(ConfirmDialog.ask(app, "{%s} %s is {📌} pinned to your list!
Do you want to {🔍} track this item now?" % [Catalog.entry(name).emoji, name],
		func(): answer.call(true), {"title": "Track it?", "yes_text": "Track it", "no_text": "Not now",
		"check_text": "Don't ask again", "on_no": func(): answer.call(false)}))


## The opening's locked Start: a line above it saying why (the user,
## 2026-11-26: Start only once something is tracked).
func _start_lock(on: bool) -> void:
	var lock := get_node_or_null("StartLock")
	if not on:
		if lock:
			lock.queue_free()
			lock.name = "StartLockGone"
		return
	if lock:
		return
	var p := Panel.new()
	p.name = "StartLock"
	p.add_theme_stylebox_override("panel", Tok.box(Color(0, 0, 0, 0.72), 14))
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.set_meta("cmp", "start:lock")
	var l := Tok.label("Track an item to start", 15, Color.WHITE, 800)
	var tw := Tok.font(800).get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	var bt := Panel.new()  # the parts' round 🔍 Track button, to look for (the user, 2026-11-27)
	bt.add_theme_stylebox_override("panel", Tok.box(Color(1, 1, 1, 0.12), 15, 2, Tok.GOLD))
	bt.mouse_filter = MOUSE_FILTER_IGNORE
	bt.size = Vector2(30, 30)
	bt.position = Vector2(6, 5)
	var ic := Tok.icon("🔍", 15)
	ic.position = Vector2(7.5, 7.5)
	bt.add_child(ic)
	p.add_child(bt)
	p.size = Vector2(tw + 58, 40)
	l.position = Vector2(44, 9)
	p.add_child(l)
	p.position = Vector2((size.x - p.size.x) / 2, size.y - HubBar.H - 14 - 58 - 12 - p.size.y)  # over the 🔍 / ⚛️ row
	p.pivot_offset = p.size / 2
	add_child(p)
	move_child(p, hub.get_index())  # under the hub: a line, not a window (the tutorial and Back look above the hub for those)


## Not where you are, reachable (a path, or a Helicopter), run not over.
func can_travel_to(name) -> bool:
	var s := Game.state
	return name != null and name != s.get("lastStation") and not s.get("ended") \
		and (Catalog.flies(s) or Catalog.is_map_connected(s.get("lastStation"), name))


## The 🔍 button (opens the pins tray) once anything is pinned,
## "!" when nothing is tracked; the tracked pill beside it (a tap: its card).
## On the map and the station, with no panel open but the pins tray.
func sync_floats() -> void:
	for c in floats.get_children():
		c.queue_free()
	if panel == "convert":  # its button over the tray: a tap closes it again
		StationScreen.corner_buttons(floats, false, true, false)  # no suit strip over the tray (the user, 2026-11-26)
		return
	if Progress.prefs.pinnedItems.is_empty() or Draft.on(Game.state) or not panel in ["", "pins"] or Game.ctx.get("comboLab") or (Game.ctx.get("qr") != null and not Game.ctx.qr.get("floats")):
		return
	var y := size.y - HubBar.H - 14 - 58
	var t = Game.ctx.get("tracked")
	var e = Catalog.entry(t) if t else null
	if e != null and bench_row() == null:  # the bench's element bar is in its place
		# The station card's pill (the user, 2026-11-26): one size for every name, the thin gold edge.
		var px0 := EDGE + 58 - 12
		var pill := MapScreen.tracked_pill(e, (size.x - 272 if Tok.wide() else size.x / 2 + 40) - px0)  # clear of the suit strip
		pill.position = Vector2(px0, y + (58 - pill.size.y) / 2)
		pill.mouse_filter = MOUSE_FILTER_STOP
		pill.set_meta("cmp", "tracked")
		var item: String = t
		pill.gui_input.connect(func(ev): if Tap.tap(ev): CardPop.open(self, item).show_tracking())
		floats.add_child(pill)
	if panel == "pins":  # .floatbtn.active: a green glow ring
		var ring := Panel.new()
		ring.add_theme_stylebox_override("panel", Tok.box(Color(0, 0, 0, 0), 32, 3, Tok.OK, 14, 0, Tok.OK))
		ring.position = Vector2(EDGE, y)
		ring.size = Vector2(58, 58)
		ring.mouse_filter = MOUSE_FILTER_IGNORE
		floats.add_child(ring)
	var b := TextureRect.new()
	b.texture = load("res://assets/ui/btn_search.webp")
	b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	b.position = Vector2(EDGE, y)
	b.size = Vector2(58, 58)
	b.set_meta("cmp", "pins")
	b.gui_input.connect(func(ev): if Tap.tap(ev):
		if panel == "pins":
			close_panel()
		else:
			open_panel("pins"))
	if t == null:
		b.add_child(HubBar._badge("!", Vector2(58 + 7 - 24, -7)))
	floats.add_child(b)


## The item's icon, in a gold-ringed circle, hops up from
## `from` and flies into the tracked pill (0.72s), then the pill pulses.
func fly_to_tracker(name: String, from: Rect2) -> void:
	var pills := floats.get_children().filter(func(c): return c.get_meta("cmp", "") == "tracked" and not c.is_queued_for_deletion())
	var e = Catalog.entry(name)
	if pills.is_empty() or e == null:
		return
	var pill: Control = pills[0]
	var icon: Control = pill.get_node("Icon")
	icon.modulate.a = 0  # shown again as the circle lands
	var d := clampf(from.size.y, 36, 60)
	var c := Panel.new()
	c.add_theme_stylebox_override("panel", Tok.box(Tok.CARD, d / 2, 2.5, Tok.GOLD, 16, 6, Color(0, 0, 0, 0.4)))
	c.size = Vector2(d, d)
	c.pivot_offset = c.size / 2
	c.mouse_filter = MOUSE_FILTER_IGNORE
	var ic := Tok.icon(e.emoji, d * 0.58)
	ic.position = (c.size - ic.size) / 2
	c.add_child(ic)
	var start := from.get_center() - global_position - c.size / 2
	var target := pill.position + icon.position + icon.size / 2 - c.size / 2
	var dv := target - start
	c.position = start
	c.scale = Vector2(0.6, 0.6)
	c.modulate.a = 0
	add_child(c)
	var end := 34.0 / d
	var tw := c.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(c, "position", start + Vector2(dv.x * 0.1, dv.y * 0.1 - 30), 0.18)
	tw.parallel().tween_property(c, "scale", Vector2(1.1, 1.1), 0.18)
	tw.parallel().tween_property(c, "modulate:a", 1.0, 0.18)
	tw.tween_property(c, "position", target, 0.47)
	tw.parallel().tween_property(c, "scale", Vector2(end, end), 0.47)
	tw.tween_property(c, "scale", Vector2(end, end) * 0.6, 0.07)
	tw.parallel().tween_property(c, "modulate:a", 0.0, 0.07)
	tw.tween_callback(func():
		c.queue_free()
		Sfx.play("plink")
		if is_instance_valid(pill):
			icon.modulate.a = 1
			pill.pivot_offset = pill.size / 2
			var p := pill.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			p.tween_property(pill, "scale", Vector2(1.15, 1.15), 0.17)
			p.tween_property(pill, "scale", Vector2.ONE, 0.17))


func sync_hub() -> void:
	var s := Game.state
	var sel = Game.ctx.get("selectedMapStation")
	var badges := {}
	var mission: bool = s.get("mode") == "mission"  # no Market
	if not mission and not (s.get("marketVisited") and not s.get("marketUnseen")):
		badges.market = "!"
	var here = s.get("lastStation")
	hub.shop_glyph = Catalog.station(here).emoji if here else ""  # Shop shows where you are (the user)
	var mat := hand_mat()
	hub.muted = false
	hub.board = Draft.on(s)
	hub.shop = Draft.on(s) and (Draft.phase(s) == "shop" or MatChoice.from_shop())
	hub.back = Draft.on(s) and panel == "drawer" and MatChoice.from_shop()
	hub.crafting = ""
	if mat:  # a check with cards: Play in the middle (muted until picked cards fit), with none picked Pass (the user, 2026-12-13)
		hub.greyed = mat.playing
		var passes := mat.hand.can_pass()
		hub.muted = not mat.browsing and not passes and not mat.hand.can_play()
		var h: Dictionary = Game.check_hand()
		var draws := Hand.draws_left(h, Game.state)  # Discard and Draw on the hub (the user, 2026-11-28), counts on their badges
		var counts := {"inv": str(int(h.tosses)), "market": str(int(draws))}
		var off := {"inv": h.tosses <= 0 or mat.picks.is_empty(), "market": draws <= 0, "jobs": not Draft.on(s)}  # no To-Do List in a challenge
		if Draft.on(s):  # once each: lit till used, a count only past 1 (Low Tide) (the user, 2026-12-20)
			counts = {"inv": str(int(h.tosses))} if int(h.tosses) > 1 else {}
			off.inv = h.tosses <= 0
			off.market = Hand.pulls(h, s) <= 0
		hub.show_state("hand" if mat.browsing else "play" if not passes else "pass_lit" if MatHand.pass_hint(h) else "pass", {"market": is_instance_valid(mat.draw_tray)}, counts, false, true, off)
		return
	if check_flow._check_convert():  # Close goes back to the hand
		hub.greyed = false
		hub.show_state("close", {}, {}, false, true, {"jobs": true, "inv": true, "market": true, "codex": true})
		return
	if hub.hand:  # out of a check with cards: Draw's grey goes with it
		hub.greyed = false
	if Game.ctx.get("qr") != null:  # Quick Rules: its own face ("": the real one), nothing lit but what's open
		hub.muted = false
		_start_lock(false)
		var face: String = Game.ctx.qr.face if Game.ctx.qr.face != "" else home_face()
		_hub_bench()
		hub.show_state("map" if panel == "market" else face, {"market": panel == "market", "inv": panel == "drawer", "jobs": panel == "todo"}, {})
		return
	if Draft.on(s):  # the To-Do List is its map; Draw waits for a challenge
		hub.muted = panel == "drawer" and (panel_node as DisplayMatScreen).draft.choosing() and not panel_node.draft.chosen() \
			or panel == "" and Draft.phase(s) == "start" and screen is DraftScreen and screen.choice == ""
		_start_lock(false)
		if Draft.phase(s) in ["craft", "upgrade"] and panel == "drawer":
			hub.crafting = panel_node.choice
		hub.show_state(home_face(), {"inv": panel == "drawer" and not hub.back, "codex": panel == "codex"}, {}, false, false, {"market": not (hub.shop and panel == "drawer" and (panel_node as DisplayMatScreen).draft.shopping())})
		return
	hub.muted = home_face() == "start" and Game.ctx.get("tracked") == null
	_start_lock(hub.muted)
	_hub_bench()
	hub.show_state(home_face(), {"inv": panel == "drawer", "market": panel == "market", "jobs": panel == "todo", "codex": panel == "codex"}, badges,
		sel != null and not Catalog.is_map_connected(s.get("lastStation"), sel), false, {"market": true} if mission else {})


# ---- moving: rolling, travel, fades

## The Display Mat while a check is played with cards (else null).
func hand_mat() -> DisplayMatScreen:
	return panel_node as DisplayMatScreen if panel == "drawer" and Game.check_hand() != null else null


## The Display Mat covers the map or station under it: that screen skips
## its redraws while it's open (every change in a check redrew it unseen)
## and catches up when it closes (sync()).
func screen_covered() -> bool:
	return panel in ["drawer", "codex"]  # both opaque, full screen


## The visit's roll, then the dice pop-up over everything (Collect sends
## the elements into the Inventory button).
func _roll() -> void:
	var out: Array = Game.do_roll()
	if out.is_empty():
		return
	var pop := RollPopup.make()
	pop.roll = out
	if Game.state.get("matChecked"):  # the dice past the usual roll are the Quark score's bonus (do_roll() adds them last)
		pop.bonus = maxi(0, out.size() - int(Data.t("TAKE")))
	pop.fly_to = hub.button_center("inv")
	pop.size = size
	add_child(pop)
	sync_hub()  # Home reads Gather
	pop.tree_exited.connect(func(): if is_inside_tree(): sync_hub())


## Travel: on a board-check turn the shutter, then the mat opens for the
## Lock-In (Home becomes Lock In); tapping Travel again just reopens the mat.
## Otherwise a quiet check sets this trip's dice and off you go.
## A run's first check opens the Display Mat rules first, and its first
## challenge the challenges tip (step 25: each until hidden; not in the
## tutorial, which says it all).
func _travel(dest: String) -> void:
	if Catalog.is_mat_check_visit(Game.state):
		if Game.ctx.get("travelPromptFor") == dest:
			open_panel("drawer")
			check_flow.ask_deck()
			return
		Game.ctx.travelPromptFor = dest
		Game.state.checkFor = dest  # saved: Continue comes back to the challenge (Game.resume())
		Game.start_check_order()
		Shutter.play(self, "Display Mat Challenge!", OrderInfo.shutter_line(Orders.current(Game.state)), func():
			HandView.hold()  # dealt in once the challenge is closed (the user, 2026-11-23): _challenge()
			open_panel("drawer")
			if not Game.state.get("sawMatRules") and not Progress.tip_hidden("matRules") and not tutorial.running():
				Game.state.sawMatRules = true
				Progress.save_all()
				MatRules.show_on(self).closed.connect(check_flow._check_intro)
			else:
				check_flow._check_intro())
	else:
		Sfx.play("travel")
		Game.quiet_check()
		Game.go_station(dest)


## Back on the map after turn 24's shopping: the "Final Score!" shutter and
## the mat.
func go_map(sure := false) -> void:
	var m := Missions.of(Game.state)
	if not sure and not m.is_empty() and not Game.state.ended and int(Game.state.visits) >= Missions.limit(m):
		ConfirmDialog.ask(self, "This is your last turn.\nLeave now and the mission ends!", go_map.bind(true), {"title": "Last Turn", "yes_text": "Leave", "no_text": "Stay"})
		return
	Game.go_map()
	if Game.state.get("finalCheckPending"):
		_final_check()


func _final_check() -> void:
	if Game.state.get("hand") != null:  # already dealt: a saved run
		open_panel("drawer")
		return
	Shutter.play(self, "Final Score!", OrderInfo.shutter_line(Orders.current(Game.state)), func():
		open_panel("drawer")
		check_flow._challenge())


## A full-screen change is never a hard cut (the user, 2026-12-19): the last frame drawn stays over
## the new screen, dims, then the dark lifts off it. Nothing waits: taps go to the new screen.
## Once a frame (a panel closing as the screen changes: one dip).
func dip() -> void:
	if not Juice.on() or not is_inside_tree() or DisplayServer.get_name() == "headless" or Engine.get_process_frames() == _dip_frame \
			or Engine.get_frames_drawn() == 0:  # the launch: nothing on screen to fade from
		return
	_dip_frame = Engine.get_process_frames()
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		return
	var layer := CanvasLayer.new()
	layer.layer = 90  # over every window
	var old := TextureRect.new()
	old.texture = ImageTexture.create_from_image(img)
	old.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	old.stretch_mode = TextureRect.STRETCH_SCALE
	old.expand_mode = TextureRect.EXPAND_IGNORE_SIZE  # the image is in device pixels: kept at its size, a phone's showed zoomed in
	old.mouse_filter = MOUSE_FILTER_IGNORE
	var dark := ColorRect.new()
	dark.color = Color(0.02, 0.03, 0.05, 0.0)
	dark.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	dark.mouse_filter = MOUSE_FILTER_IGNORE
	layer.add_child(old)
	layer.add_child(dark)
	layer.set_meta("cmp", "dip")
	layer.process_mode = PROCESS_MODE_ALWAYS  # it lifts off a menu too
	add_child(layer)
	var tw := layer.create_tween()
	tw.tween_property(dark, "color:a", 0.9, DIP_OUT)
	tw.tween_callback(old.hide)
	tw.tween_property(dark, "color:a", 0.0, DIP_IN)
	tw.tween_callback(layer.queue_free)

const DIP_OUT := 0.12
const DIP_IN := 0.18
var _dip_frame := -1



# ---- the hub's buttons

func on_hub(id: String) -> void:
	if id == "home" and Time.get_ticks_msec() - _craft_tap < CRAFT_HOLD and not tutorial.running():  # its next step is the Map
		return
	var mat_h := hand_mat()
	if mat_h and check_flow._hand_tap(mat_h, id):
		return
	if check_flow._check_convert():
		if id == "home":
			close_panel()
		return
	if id == "inv" and hub.back and panel == "drawer":
		(panel_node as DisplayMatScreen).draft.go_back()
		return
	if Draft.on(Game.state) and (id in ["jobs", "market"] or id == "home" and not home_face() in ["close", "gather", "wait"]):
		if id == "home" and panel == "drawer" and (panel_node as DisplayMatScreen).draft.choosing():
			panel_node.draft.take_choice()
		elif id == "home":
			draft_flow._draft_home()
		elif id == "jobs":
			DraftBoard.show_on(self)
		elif panel == "drawer":  # Continue, at a Station Shop
			panel_node.draft.leave_shop()
		return
	if id == "market" and Game.state.get("mode") == "mission":
		return
	match id:
		"inv":
			if panel == "drawer" and (Game._in_check() or draft_flow._draft_mat()):  # a challenge before its hand is dealt: stays open too
				return
			if panel == "drawer":
				close_panel()
			else:
				open_panel("drawer")
		"jobs":
			if panel == "todo":
				close_panel()
			else:
				open_panel("todo")
		"codex":
			if panel == "codex":
				close_panel()
			else:
				open_panel("codex")
		"market":  # visiting the Market clears its "!"
			if panel == "market":
				close_panel()
			else:
				var fresh: bool = not Game.state.get("marketVisited") or Game.state.get("marketUnseen")
				Game.state.marketVisited = true
				Game.state.marketUnseen = false
				open_panel("market")  # its sync clears the hub's "!"
				if fresh:  # saved without redrawing every screen (that built the tray twice: step 23's lag)
					Progress.save_all()
		"home":
			match home_face():
				"close":
					if panel == "drawer" and draft_flow._draft_mat() and Draft.phase(Game.state) in ["map", "ready"]:
						draft_flow._draft_next()  # the mat can't close here: on to the board, never a dead Close
					else:
						close_panel()
				"craft":
					var row := bench_row()
					if row.can:
						_craft_tap = Time.get_ticks_msec()
					row.craft()
				"roll":
					_roll()
				"gather":
					for p in get_children():
						if p is RollPopup:
							p.collect()
				"map":
					if panel == "market":
						close_panel()
					else:
						go_map()
				"shop":  # back into the station you're at, free (no visit spent)
					Game.ctx.screen = "station"
					Game.ctx.current = Game.state.lastStation
					Game.ctx.selectedMapStation = null
					Game.state_changed.emit()
				"travel":
					_travel(Game.ctx.selectedMapStation)
				"start":
					if Game.ctx.get("tracked") == null:  # locked: the line above says why; the To-Do List is where to track
						# its details panel open on the chosen capstone (the user, 2026-11-27)
						var caps: Array = Progress.prefs.pinnedItems.filter(func(n): return Data.t("ITEM_TIER").get(n, "") == "CAPSTONE")
						if not caps.is_empty():
							TodoTray.detail = caps[0]
							TodoTray.expanded["refroot/" + caps[0]] = true
						if panel != "todo":
							open_panel("todo")
						elif panel_node is TodoTray:
							panel_node._redraw()
						var lock := get_node_or_null("StartLock")
						if lock:  # a little shake
							var tw: Tween = lock.create_tween()
							for dx in [8.0, -8.0, 5.0, 0.0]:
								tw.tween_property(lock, "position:x", (size.x - lock.size.x) / 2 + dx, 0.06)
						return
					close_panel()
					Game.begin()
				"lockin":
					check_flow._lock_in()
				"final":
					check_flow._final_lock_in()
