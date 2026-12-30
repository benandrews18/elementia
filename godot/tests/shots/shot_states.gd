## Every screen and window in a fixed state, by name, for the before/after
## check of M5.5 (tools/shot_diff.py shoots the whole list in one Godot run,
## tests/shots/shot_batch.gd). One state alone:
##   G --path godot res://tests/shots/shot.tscn -- --screen res://tests/shots/shot_states.gd --state market --save tests/fixtures/station_visit7.json --out x.png --wait 0.8
## Animations are left to settle (--wait); nothing random is shown.
extends Control

const STATES := ["map", "map_card", "station", "bench", "bench_long", "bench_short", "drawer", "drawer_elements", "drawer_selected", "drawer_list", "drawer_mini", "station_list",
	"convert", "picker", "unknown", "market", "explain", "suit_counts", "market_craft", "row_reward", "todo", "todo_list", "todo_quest", "todo_tools", "pin_ask", "confirm", "reward",
	"order", "medal_gold", "medal_none", "end_over", "end_done", "capstone", "capstone_confirm", "start_todo", "start_locked", "start_ready", "celebrate", "unlock", "pin_tip",
	"suit_spend", "expand", "reward_open", "roll",
	"order_restrict", "order_grand", "order_rainbow", "order_tour", "order_thread", "station_fold",
	"mode_pick", "duel", "duel_robot", "duel_break", "duel_end", "duel_list", "duel_inventory", "duel_pick", "duel_goal", "duel_todo", "duel_pin", "modes_open", "race_list", "race_showdown", "race_board", "race_won", "race_share", "run_share", "run_either", "race_enter", "race_name", "missions", "mission_map", "mission_mat", "mission_won", "draft_start", "draft_start_open", "draft_start_city", "draft_caps_tab", "draft_eco", "draft_packs", "draft_open", "draft_hand", "draft_merge", "draft_merged", "draft_merge_list", "draft_metro", "draft_cave", "draft_fx", "draft_deck", "draft_deck_list", "draft_capstone", "draft_capstone_ask", "draft_capstone_full", "draft_capstone_card", "draft_capstone_on", "draft_press", "draft_core", "draft_core_empty", "draft_core_full", "draft_core_two", "draft_pay", "draft_parts", "draft_parts_full", "draft_gold", "draft_gold_full", "draft_picks", "draft_boosters", "draft_cards", "draft_short", "draft_won_cards", "draft_skip", "draft_stations", "draft_gives", "draft_gives_late", "draft_sell", "draft_shop", "draft_shop_pick", "draft_shop_part", "draft_craft", "draft_craft_up", "draft_sell_none", "draft_badges", "draft_swap", "draft_swap_ask", "draft_tools", "draft_kit", "draft_chart", "draft_galactic", "draft_rival", "draft_rule", "draft_station", "draft_showdown", "draft_showdown_big", "draft_goal", "draft_beaten", "draft_gather", "draft_gather_station", "draft_gather_lost", "draft_reward", "draft_gift", "draft_opening_deck", "draft_board", "draft_pour", "draft_reached", "draft_banked", "draft_finish", "draft_nodes", "draft_prize", "draft_prize_one", "draft_found", "draft_items", "draft_card_t1", "draft_card_mix", "draft_card_planet", "draft_suit", "draft_convert", "draft_unknown", "hard_book", "hard_crafted", "hard_station", "hard_card", "hard_inv", "card_pop", "card_bench", "card_pop_cap", "card_pop_metro", "card_pop_back", "element_card", "items", "items_open", "items_search",
	"settings", "game_rules", "tutorial_messages", "mat_rules", "mat_rules2", "mat_rules3", "order_tip", "unknown_tip",
	"welcome", "welcome_new", "quick_elements", "quick_market", "quick_caps", "quick_salmon", "quick_hand", "quick_reward", "quick_draw", "quick_play", "quick_early", "quick_details", "quick_explore", "quick_pool", "quick_finds", "quick_convert", "quick_clock", "quick_inv", "trophies", "trophy_detail", "history", "history_open",
	"pins", "tracked_card", "tracked_map", "tracked_say", "tracked_station", "map_ocean", "station_early", "station_mine", "clock_info",
	"mouse_bl", "mouse_tl", "mouse_c", "mouse_br", "hint_badge", "hint_open", "tut_intro", "tut_elements", "tut_coach",
	"layouts", "coll_run", "coll_menu", "clue_box", "clue_card", "combo_lab", "lab_bench", "lab_mat", "challenge_pick", "mat_caps", "mat_caps5", "classic_deck", "classic_cap", "classic_cap_ask", "classic_core_ask", "classic_cap_on", "challenge_hand", "hand_preview_full", "hand_flood", "hand_full", "viewer_big", "hand_picks", "challenge_elements", "combo_info", "play_together", "together_all", "made_new", "made_many", "made_known", "hand_preview", "hand_inventory", "convert_bench", "keep_fan", "element_pick", "hand_combo", "hand_glow", "mat_big", "mat_cave", "mat_grand", "chips_full",
	"dev_tools", "dev_jump", "dev_inv", "dev_snaps", "history_dev"]


var state := ""  # set by tests/shots/shot_batch.gd; else from --state
var busy := false  # still getting there: tests/shots/shot_batch.gd waits


func _ready() -> void:
	if state == "":
		state = load("res://tests/shots/shot.gd")._args().get("state", "map")
	Progress.prefs.pinnedItems = ["Metropolis", "Plastic"]
	Progress.prefs.hiddenTips = []
	Progress.prefs.hints = false  # no 💡 hints (the hint_* states show one)
	var app := App.make()
	add_child(app)
	app.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	await get_tree().process_frame
	if Game.ctx.get("travelPromptFor") != null:  # a fixture saved mid-check: its hand dealt the same every time
		Rng.feed(range(60).map(func(i): return fmod(i * 0.37, 1.0)))
		Game.deal_hand()
	match state:
		"map", "station":
			pass
		"station_fold":  # crafted items folded into the header's bar
			Game.state.collapseCraftedItems = true
			Game.state_changed.emit()
		"map_card":
			Game.ctx.selectedMapStation = "The Ocean"
			Game.state_changed.emit()
		"bench":
			app.open_card("Glass")
		"bench_long":  # 16 elements
			app.open_card("Planet")
		"bench_short":  # parts missing, a cost of 2
			app.open_card("Skyscraper")
		"card_bench":  # a shop item's full card: the Crafting Bench below
			app.show_card("Glass")
		"drawer":
			app.open_panel("drawer")
		"drawer_elements":
			app.open_panel("drawer")
			app.panel_node.view = "elements"
			app.panel_node._redraw()
		"drawer_selected":
			app.open_panel("drawer")
			app.panel_node.selected = Game.state.items[0]
			app.panel_node._redraw()
		"station_list":  # the station shop's 📋 view: rows across the screen, Glass on the Crafting Bench
			StationScreen.list_mode = true
			app.screen.open_card = "Glass"
			app.screen._redraw()
		"drawer_mini":  # the mat minimised (the fold button): its icons in a row, how full it is
			DisplayMatScreen.collapsed = true
			DisplayMatScreen.list_mode = true
			app.open_panel("drawer")
		"drawer_list":  # the 📋 view: the compact list, the selected card on the right
			DisplayMatScreen.list_mode = true
			app.open_panel("drawer")
			app.panel_node.selected = Game.state.items[0]
			app.panel_node._redraw()
		"convert":
			Game.state.emptyElements = 1
			app.open_panel("convert")
			app.panel_node.from = "S"
			app.panel_node.to = "Fe"
			app.panel_node._redraw()
		"picker":
			app.open_panel("convert")
			app.panel_node._pick("to")
		"unknown":
			Game.state.emptyElements = 1
			UnknownPick.open(app)
		"market":
			app.on_hub("market")
		"suit_counts":  # the suit counter's ring tapped: the suit, its elements, how many of each you hold
			await get_tree().process_frame
			for c in _all(app):
				if c is Control and str(c.get_meta("cmp", "")) == "suits:ring:reactive":
					SuitSpend.show_suit("reactive", c, true)
					break
		"explain":  # a tapped suit icon: its balloon (the suit over its elements; Convert's chosen S)
			Game.state.emptyElements = 1
			app.open_panel("convert")
			app.panel_node.from = "S"
			app.panel_node.to = "Fe"
			app.panel_node._redraw()
			await get_tree().process_frame
			var badge: Control = null
			for c in _all(app.panel_node):
				if c is Panel and c.get_signal_connection_list("gui_input").size() > 2 and c.size == Vector2(24, 24):
					badge = c
					break
			if badge:
				SuitSpend.show_suit(Data.t("ELEMENT_SUIT")["S"], badge)
		"market_craft":
			app.on_hub("market")
			MarketCraft.open(app, "Plastic")
		"row_reward":
			app.on_hub("market")
			var r := RowReward.make(1, func(): pass)
			r.size = app.size
			app.add_child(r)
		"todo":
			TodoTray.hint_open = true
			TodoTray.expanded = {"refroot/Plastic": true}
			app.on_hub("jobs")
			app.panel_node._open_hint_paths()
			app.panel_node._redraw()
		"start_todo", "start_locked", "start_ready":  # the opening: the To-Do List over the bare map; Start locked, then ready
			Game.start_run("Robot")
			Game.start_on_map()
			if state == "start_todo":
				TodoTray.detail = "Robot"
				app.open_panel("todo")
			elif state == "start_ready":
				Game.track("Magnet")
		"todo_list":  # the list alone, the details panel closed
			TodoTray.detail = ""
			Game.ctx.tracked = null
			Progress.prefs.pinnedItems = ["Metropolis", "Plastic", "Glass", "Robot"]
			app.open_panel("todo")
		"todo_quest", "pin_ask":  # a part of Metropolis tracked: its quest leads, open down to it; Plastic folded. A new pin asks.
			TodoTray.hint_open = false
			TodoTray.expanded = {}
			TodoTray.detail = ""
			if state == "pin_ask":
				Progress.prefs.pinAsked = false
				Progress.prefs.pinnedItems = ["Metropolis"]
				App.pin("Glass")
			else:
				Game.track("Glass")
				app.on_hub("jobs")
				app.panel_node._show("Metropolis")  # the details panel opens on a tap only
		"todo_tools":  # the details panel: made at several stations (a line each); its elements just their symbols
			TodoTray.detail = ""
			Progress.prefs.pinnedItems = ["Tools"]
			app.open_panel("todo")
			app.panel_node._show("Tools")
		"confirm":
			ConfirmDialog.ask(app, "Reset the Display Mat to your last locked-in layout?", func(): pass)
		"reward":  # a check with combos on the mat: their icons under the meter (the user, 2026-11-29)
			_combo_mat(app, 12)
			var d := LockInReward.make()
			d.dice = 3
			d.unknown = true
			d.quarks = 1234
			d.tiers = {"one": 300, "two": 600, "three": 900, "four": 1200}
			d.sc = Game.mat_score()
			d.size = app.size
			d.on_done = func(): pass
			app.add_child(d)
		"medal_gold", "medal_none":  # the final count's medal window (the user, 2026-11-29); none below Bronze
			_combo_mat(app, 24)
			Game.state.order = {"id": "grand", "p": null, "round": Game.state.visits}
			var d := LockInReward.make()
			d.quarks = 31250 if state == "medal_gold" else 7400
			d.sc = Game.mat_score()
			d.medal = Orders.medal(d.quarks)
			d.tiers = {"one": 1, "two": 2, "three": 3, "four": 4}
			d.size = app.size
			d.on_done = func(): pass
			app.add_child(d)
		"order":
			OrderInfo.open(app)
		"order_restrict", "order_grand":  # a restriction that wraps (two suits), and the last round's
			var su: Array = Data.t("ELEMENT_SUIT_LABEL").keys()
			Game.state.order = {"id": "doubleDrought", "p": su[0] + "|" + su[1], "round": Game.state.visits} if state == "order_restrict" 				else {"id": "grand", "p": null, "round": Game.state.visits}
			OrderInfo.open(app)
		"order_rainbow", "order_tour", "order_thread":  # the requests added 2026-11-26; Cards Sharing a Part's trees
			Game.state.order = {"id": {"order_rainbow": "rainbow", "order_tour": "grandTour", "order_thread": "commonThread"}[state], "p": null, "round": Game.state.visits}
			OrderInfo.open(app)
		"end_over", "end_done":
			if state == "end_over":
				Game.state.ended = true
			else:
				Game.state.runComplete = true
				Game.state.starsEarned = 7
			Game.ctx.endShown = "ended" if state == "end_over" else "complete"  # no confetti
			Game.state.checkLog[-1].m = ["Log Cabin", "Diamond", "Fossil", "Steel", "Furnace", "Aluminum Alloy", "Clay", "Clock", "Stainless Steel", "Bone"]  # the best lock-in's cards (this save is from before they were kept)
			var e := EndGame.make()
			e.size = app.size
			app.add_child(e)
		"celebrate":  # a capstone just crafted (no confetti: nothing random)
			Game.state.items.append("Metropolis")
			CardPop.open(app, "Metropolis").show_celebration(1, 8)
		"unlock":  # the items a capstone opened up, all popped in
			var by: Dictionary = Data.t("UNLOCKED_BY")
			UnlockReveal.show_on(app, "Metropolis", by.keys().filter(func(n): return by[n] == "Metropolis"))
		"craft_peek":  # the small card after a craft, before it flies (--wait under 0.7)
			app.craft_flow._craft_peek("Glass")
		"capstone", "capstone_confirm":
			var c := CapstoneChoice.make()
			c.size = app.size
			app.add_child(c)
			if state == "capstone_confirm":
				c._confirm("Metropolis")  # the wide picture (the user, 2026-11-26)
		"pin_tip":
			TodoTray.expanded = {"refroot/Robot": true}
			Progress.prefs.pinnedItems = ["Robot"]
			app.open_panel("todo")
			PinTip.open(app, func(): pass)
		"suit_spend":  # Craft on the bench: the picker points at the row's suit badges
			app.open_card("Skyscraper")
			await get_tree().process_frame
			var row := (app.screen as StationScreen).find_tagged("row:Skyscraper") as ShopRow
			app.craft_flow.craft_tap("Skyscraper", row._tax_anchor(row.get_node("Craft")) if row else Rect2(240, 600, 60, 35))
		"expand":  # the mat grown from 1.5 rows to 2 (the reveal as played)
			app.open_panel("drawer")
			await get_tree().process_frame
			var mat: DisplayMatScreen = app.panel_node
			mat.show_stage(2)
			var mx := MatExpand.new()
			mx.pages = mat.grow(MatExpand.GROW)
			var cols: int = Mat.layout(Mat.on_mat(Game.state), 3).cols
			for i in mat.slot_rects:
				if i >= cols:
					mx.hole = mat.slot_rects[i] if mx.hole.size == Vector2.ZERO else mx.hole.merge(mat.slot_rects[i])
			mx.on_done = func(): pass
			mx.size = app.size
			app.add_child(mx)
		"reward_open":  # no dice, both "?" lines open
			var d := LockInReward.make()
			d.unknown = true
			d.quarks = 1234
			d.tiers = {"one": 1500, "two": 2000, "three": 2500, "four": 3000}
			d.size = app.size
			d.on_done = func(): pass
			app.add_child(d)
			d.get_node("Window/Why").visible = true
			d.get_node("Window/Hint").visible = true
			d._layout()
		"roll":  # 5 dice, already revealed (the tweens run to their end); the last 2 the check's bonus
			var pop := RollPopup.make()
			pop.roll = [{"face": 3, "sym": "C"}, {"face": 5, "sym": "O"}, {"face": 1, "sym": "Fe"}, {"face": 6, "sym": "Si"}, {"face": 2, "sym": "Mg"}]
			pop.bonus = 2
			pop.size = app.size
			app.add_child(pop)
			app.sync_hub()  # Home reads Gather
			for t in get_tree().get_processed_tweens():
				t.custom_step(10)
		"modes_open":
			ModesOpen.show_on(app)
		"mode_pick":
			ModePick.ask(app, func(_m): pass)
		"duel", "duel_robot", "duel_break", "duel_end", "duel_list", "duel_inventory", "duel_pick", "duel_goal", "duel_todo", "duel_pin":  # some turns in: the player's (its merges listed), the robot's; over
			seed(5)
			Progress.prefs.erase("duel")
			var duel := DuelScreen.show_on(app)
			var g := duel.game
			if state == "duel_pick":
				return
			Duel.choose(g, "Robot")
			g.sides[1].cap = "Coral Reef"
			if state != "duel_end":
				Duel.next_age(g)
				g.turn = Duel.YOU
				g.sides[1].mana = {"wild": 2, "metal": 3, "earth": 3, "organic": 3, "reactive": 3}
			while not g.over and (state == "duel_end" or g.sides[0].mat.size() < 5 or int(g.turn) != Duel.YOU):
				var step := Duel.robot_step(g)
				if step.has("merge") and (state == "duel_end" or int(g.turn) == Duel.ROBOT):
					Duel.merge(g, step.merge)
				elif step.has("merge"):  # the player's left to merge
					break
				elif step.has("take"):
					Duel.take(g, step.take)
				elif step.has("craft"):
					Duel.craft(g, step.craft)
				elif step.has("break"):
					Duel.break_down(g, step.break)
				else:
					Duel.pass_turn(g)
			if state in ["duel", "duel_list", "duel_break", "duel_inventory", "duel_goal", "duel_todo", "duel_pin"]:  # Glass merged; Clock and more to merge, Tools would make a Wheel
				var me: Dictionary = g.sides[0]
				me.merge({"mat": ["Sand", "Limestone", "Tree", "Wire", "Battery"], "matPlays": [["Sand"]]}, true)
				DraftMerge.merge(me, "Glass")
				g.river = ["Engine", "Microchip", "Tree", "Compass", "Cow"]
				g.turn = Duel.YOU
				g.over = false
				me.had = ["Glass", "Sand", "Limestone", "Tree", "Wire", "Battery", "Brass", "Magnet", "Water", "Trumpet", "Soil", "Cloud", "Furnace", "Sugar", "Plastic", "Steel", "Natural Gas"]
				me.pin = "Museum"
				me.mana = {"wild": 1, "metal": 2, "earth": 1}
			duel._breaking = state == "duel_break"
			if state == "duel_robot":
				g.turn = Duel.ROBOT
			duel._redraw()
			if state == "duel_list":
				duel._choose()
			if state == "duel_inventory":
				ItemsScreen.crafted = true
				duel.open("inv")
			if state == "duel_goal":
				TodoTray.expanded = {"ref/Robot/Computer": true}
				duel.open("jobs")
			if state == "duel_todo":
				duel.open("jobs")
				duel._panel._show("Robot")
			if state == "duel_pin":
				ItemsScreen.crafted = false
				duel.open("inv")
		"race_list", "race_showdown", "race_board", "race_won", "race_share", "run_share", "run_either", "race_enter", "race_name":  # a Ghost Race: the ghosts; racing one; its finish
			Rng.feed(range(600).map(func(i): return fmod(i * 0.37 + 0.011 * i, 1.0)))
			var marks: Array = Data.t("BADGE_BY_ID").keys().slice(0, 2)
			var g := {"nick": "Sunny Koala", "cap": "Robot", "seed": 77, "v": DraftRace.FORMAT, "stations": [1, 3], "n": 12, "quarks": 1440.0, "deck": ["Robot", "Glass", "Solar Panel", "Battery", "Microchip", "Magnet", "Light Bulb"],
				"rounds": range(12).map(func(i): return {"m": ["Glass", "Solar Panel", "Battery", "Microchip"], "q": 120.0, "b": marks, "u": {"Glass": 1}, "a": i * 0.5})}
			if state == "race_share":
				GhostCode.share(app, g.merged({"code": "K7QM2P"}))
				return
			if state == "run_share":
				GhostCode.share_runs(app, [{"code": "K7QM2P"}])
				return
			if state == "run_either":
				GhostCode.share_either(app, {"ghost": g})
				return
			if state == "race_enter":
				var e := GhostCode.enter(app, func(_g): pass)
				for k in "K7Q":
					e._key(k)
				return
			if state == "race_name":
				seed(3)
				GhostCode.pick_name(app, func(_n): pass)
				return
			if state == "race_list":
				Progress.ghosts = [g]
				GhostCodes._built = [g.merged({"nick": "Brave Otter", "cap": "Coral Reef", "n": 19, "quarks": 2210.0, "builtin": true}, true)]
				HistoryWindow.show_ghosts(app)
				return
			Game.start_draft(g)
			Draft.begin(Game.state, Game.state.draft.opts[0])
			Game.state.draft.nodes = []
			while Draft.phase(Game.state) == "packs":
				Game.draft_do(DraftPacks.open_start_pack)
			Draft.welcome(Game.state)
			while not DraftPay.gathering(Game.state).is_empty():
				DraftPay.gather(Game.state, DraftPay.gathering(Game.state).opts[0])
			if state == "race_showdown":  # the ghost's round 1 against the player's
				Game.start_draft_check()
				HandView.deal_at = 0.0
				app.open_panel("drawer")
				await get_tree().process_frame
				Game.state.mat = Game.state.items.filter(func(n): return Data.t("ITEM_TIER")[n] != "CAPSTONE").slice(0, 4)
				app.panel_node.playing = false
				app.panel_node._redraw()
				Showdown.play(app, DraftStations.rival(Game.state, int(Game.state.visits)), func(_w): pass)
				await get_tree().create_timer(2.6).timeout
				app.get_child(-1).process_mode = PROCESS_MODE_DISABLED
				return
			if state == "race_board":  # 5 rounds in, a station's round lost to the ghost: its stop ringed blue
				var gs := Game.state
				gs.checkLog = range(5).map(func(i): return {"v": Draft.round_of(i + 1), "q": 140.0})
				gs.draft.rounds = range(5).map(func(i): return {"m": [], "q": 140.0})
				gs.draft.merge({"n": 6, "stop": 1}, true)
				Draft.set_round(gs)
				Draft.note(gs, "station", "The City")
				DraftPath.next_leg(gs)
				gs.draft.phase = "ready"
				DraftBoard.show_on(app, {})
				return
			if state == "race_won":
				Game.state.draft.rounds.resize(11)
				Game.state.checkLog = [{"v": 0, "q": 1500.0}]
				Game.state.ended = true
				Game.state.draft.won = true
				Game.state.draft.race.result = "won"
				Game.state_changed.emit()
				busy = true
				await get_tree().create_timer(2.5).timeout
				busy = false
				return
		"missions":
			Progress.prefs.missions = {"idea": 3, "apple": 2, "show": 1}
			app.run_flow._start_mode("mission")
		"mission_map":
			Game.start_mission("apple")
			Game.go_map()
			await get_tree().process_frame
			await get_tree().process_frame
			var turn: Control = app.screen.find_child("Dynamic", false).get_children().filter(func(c): return c.get_meta("cmp", "") == "clock")[0]
			app.screen._say(turn, Missions.goal(Missions.of(Game.state)) + "!")
		"mission_mat":
			Game.start_mission("show")
			Game.place_mat_cards(Game.state.items)
			app.open_panel("drawer")
		"mission_won":
			Game.start_mission("coast")
			Game.state.missionStars = 2
			Game.state.visits = 7
			Game.state.ended = true
			Game.state_changed.emit()
			busy = true
			await get_tree().create_timer(2.5).timeout
			busy = false
		"draft_start", "draft_start_open", "draft_start_city", "draft_caps_tab", "draft_eco", "draft_packs", "draft_open", "draft_hand", "draft_merge", "draft_merged", "draft_merge_list", "draft_metro", "draft_cave", "draft_fx", "draft_deck", "draft_deck_list", "draft_capstone", "draft_capstone_ask", "draft_capstone_full", "draft_capstone_card", "draft_capstone_on", "draft_press", "draft_core", "draft_core_empty", "draft_core_full", "draft_core_two", "draft_pay", "draft_parts", "draft_parts_full", "draft_gold", "draft_gold_full", "draft_picks", "draft_boosters", "draft_cards", "draft_short", "draft_won_cards", "draft_skip", "draft_stations", "draft_gives", "draft_gives_late", "draft_sell", "draft_shop", "draft_shop_pick", "draft_shop_part", "draft_craft", "draft_craft_up", "draft_sell_none", "draft_badges", "draft_swap", "draft_swap_ask", "draft_tools", "draft_kit", "draft_chart", "draft_galactic", "draft_rival", "draft_rule", "draft_station", "draft_showdown", "draft_showdown_big", "draft_goal", "draft_beaten", "draft_gather", "draft_gather_station", "draft_gather_lost", "draft_reward", "draft_gift", "draft_opening_deck", "draft_board", "draft_pour", "draft_reached", "draft_banked", "draft_finish", "draft_nodes", "draft_prize", "draft_prize_one", "draft_found", "draft_items", "draft_card_t1", "draft_card_mix", "draft_card_planet", "draft_suit", "draft_convert", "draft_unknown":
			Rng.feed(range(600).map(func(i): return fmod(i * 0.37 + 0.011 * i, 1.0)))
			Game.start_draft()
			if state == "draft_start_city":  # Metropolis' buildings under it
				Game.state.draft.opts = ["Metropolis", "Robot", "Coral Reef"]
			if state == "draft_start_open":  # none picked, the longest recipe among them
				Game.state.draft.opts = ["Fruit Cake", "Robot", "Coral Reef"]
				app.screen._redraw()
				return
			if state.begins_with("draft_start"):
				app.screen.choice = Game.state.draft.opts[0]
				app.sync_hub()
				app.screen._redraw()
				return
			if state == "draft_eco":
				Game.state.draft.opts[0] = "Ecosystem"
			if state in ["draft_press", "draft_core", "draft_core_empty", "draft_core_two", "draft_core_full"]:  # Space Station's button: 1 of 3 cards to play
				Game.state.draft.opts[0] = "Space Station"
			if state.begins_with("draft_parts") or state.begins_with("draft_gold"):
				Game.state.draft.opts[0] = "Robot"
			Draft.begin(Game.state, Game.state.draft.opts[0])
			Game.state.draft.nodes = []  # no node's cards first
			if state == "draft_open":
				app.draft_flow.draft_pack()
			if not state in ["draft_packs", "draft_open"]:
				while Draft.phase(Game.state) == "packs":
					Game.draft_do(DraftPacks.open_start_pack)
				if state == "draft_gift":  # the opening: its station's elements
					app.draft_flow._draft_home()
					return
				if state == "draft_opening_deck":  # then the deck, Start
					Draft.welcome(Game.state)
					DraftPay.gather(Game.state, DraftPay.gathering(Game.state).opts[0])
					Game.ctx.deckReview = true
					Game.state_changed.emit()
					app.sync_hub()
					return
				Draft.welcome(Game.state)
				while not DraftPay.gathering(Game.state).is_empty():  # the opening's gift
					DraftPay.gather(Game.state, DraftPay.gathering(Game.state).opts[0])
			var want: String = {"draft_boosters": "pick", "draft_pay": "pick", "draft_cards": "cards", "draft_short": "pick", "draft_won_cards": "cards", "draft_skip": "cards", "draft_stations": "stations", "draft_gives": "stations", "draft_gives_late": "stations", "draft_sell": "sell", "draft_shop": "shop", "draft_shop_pick": "shop", "draft_shop_part": "shop", "draft_craft": "craft", "draft_craft_up": "upgrade", "draft_sell_none": "sell", "draft_badges": "badges", "draft_swap": "badges", "draft_swap_ask": "badges", "draft_chart": "pick", "draft_galactic": "pick"}.get(state, "")
			if state == "draft_chart":  # Star Chart and Seed Tray: the packs' 4 cards seen
				Game.state.draft.badges = ["star_chart", "seed_tray"]
			if want in ["craft", "upgrade"]:  # parts of several items; one of them owned already
				for n in ["Glass", "Plastic", "Dough", "Apple", "Furnace", "Clock", "Fiberglass", "Tree", "Water", "Sugar"]:
					if not Game.state.items.has(n):
						Game.state.items.append(n)
			if want == "sell":  # a deck with cards to spare, a silver and a gold one among them
				for n in ["Glass", "Solar Panel", "Battery", "Microchip", "Light Bulb", "Magnet"]:
					if not Game.state.items.has(n):
						Game.state.items.append(n)
				Game.state.ups = {"Solar Panel": 2, "Glass": 1}
			var to: int = 3 if state in ["draft_badges", "draft_swap", "draft_swap_ask"] else 1 if want in ["sell", "shop", "craft", "upgrade"] or state == "draft_won_cards" else 0 if want == "" and not state in ["draft_rival", "draft_rule", "draft_station", "draft_showdown", "draft_showdown_big", "draft_goal", "draft_beaten"] else 2
			for i in to:
				Game.start_draft_check()
				Game.state.hand = null
				if Game.state.draft.has("leg"):  # a station reached at once
					Game.state.draft.leg.to = 0.0
				Draft.finish(Game.state, 4)
				Game.state.draft.erase("gather")
				while Draft.phase(Game.state) != "ready" and not (i == to - 1 and Draft.phase(Game.state) == want):
					match Draft.phase(Game.state):
						"badges": Game.draft_do(DraftStations.choose_badge, [""])
						"pick": Game.draft_do(DraftPacks.choose_pack, [Game.state.draft.opts.filter(func(p): return p.kind != "galactic")[0].name]) if i == to - 1 and want == "cards" else Game.draft_do(DraftShop.leave)
						"cards": Game.draft_do(DraftPacks.skip)
						"shop": Game.draft_do(DraftShop.open_craft if i == to - 1 and want == "craft" else DraftShop.open_upgrade if i == to - 1 and want == "upgrade" else DraftShop.open_sale if i == to - 1 and want == "sell" else DraftShop.open_badges if i == to - 1 and want == "badges" else DraftShop.leave)
						"map": Game.draft_do(Draft.advance)
						"stations": Game.draft_do(DraftStations.choose_station, [Game.state.draft.opts[1]])
			if state == "draft_rule":  # a station's rule (at 9 and 12): Deep Mine's, its slots blocked
				Game.state.draft.rival.merge({"station": "Deep Mine", "order": {"id": "caveIn", "p": "Deep Mine", "round": int(Game.state.visits)}}, true)
			if state in ["draft_rival", "draft_rule", "draft_station"]:  # the station's display, counted; with its window
				Game.start_draft_check()
				HandView.hold()
				app.open_panel("drawer")
				app.panel_node.rival = DraftStations.rival(Game.state, int(Game.state.visits))
				app.panel_node._redraw()
				for c in app.panel_node.mat_nodes.values() + app.panel_node.chip_nodes.values():
					c.modulate.a = 1.0
				app.panel_node.playing = true
				app.panel_node.tally.show_score(app.panel_node.rival.score, Orders.tiers(int(Game.state.visits)))
				if state in ["draft_rival", "draft_rule"]:
					OrderInfo.open(app)
				if state == "draft_station":  # its count done: "Score to Beat" over the combo icons
					app.panel_node.count._to_beat(app.panel_node.rival.score)
					await get_tree().create_timer(0.5).timeout
			if state.begins_with("draft_showdown"):  # the player's display locked in: both counted at once; _big: late, big displays, badges
				Game.start_draft_check()
				HandView.deal_at = 0.0
				app.open_panel("drawer")
				await get_tree().process_frame
				var big := state == "draft_showdown_big"
				if big:
					Game.state.items += Data.t("ITEM_TIER").keys().filter(func(n): return Data.t("ITEM_TIER")[n] == "T2").slice(0, 6)
					Game.state.draft.badges = ["star_chart", "seed_tray"]
					Game.state.demoStage = 3  # the biggest display: two rows
				Game.state.mat = Game.state.items.filter(func(n): return Data.t("ITEM_TIER")[n] != "CAPSTONE").slice(0, 8 if big else 4)
				app.panel_node.playing = false
				app.panel_node._redraw()
				var foe: Dictionary = DraftStations.rival(Game.state, int(Game.state.visits))
				if big:
					foe = foe.duplicate(true)
					foe.cards += Data.t("ITEM_TIER").keys().filter(func(n): return Data.t("ITEM_TIER")[n] == "T2").slice(6, 10)
				Showdown.play(app, foe, func(_w): pass)
				await get_tree().create_timer(2.6).timeout
				app.get_child(-1).process_mode = PROCESS_MODE_DISABLED
			if state == "draft_goal":  # then the player's turn: one breakpoint
				Game.start_draft_check()
				HandView.deal_at = 0.0
				app.open_panel("drawer")
			elif state == "draft_beaten":  # won: its display's cards next
				Game.start_draft_check()
				app.open_panel("drawer")
				var won := LockInReward.make()
				won.success = Game.state.draft.rival.station
				won.quarks = 90
				won.tiers = Orders.tiers(int(Game.state.visits))
				won.sc = Game.mat_score()
				won.size = app.size
				app.add_child(won)
			elif state == "draft_gather_lost":  # a station lost to: its 1 activity, no reward window (the user, 2026-12-20)
				Game.start_draft_check()
				Game.ctx.gathering = true
				app.open_panel("drawer")
				Game.state.draft.gather = {"n": 2, "opts": ["Greenhouse"], "acts": [0]}
				Game.state.draft.buyer = "Greenhouse"
				Game.state.erase("hand")
				app.draft_flow._gather([], func(): pass, "", null, true)
			elif state in ["draft_gather", "draft_gather_station"]:  # Nice tapped: the stations to gather from; the one beaten
				Game.start_draft_check()
				Game.ctx.gathering = true  # as DraftFlow._draft_gather: the mat at the foot
				app.open_panel("drawer")
				Game.state.draft.gather = {"n": 3, "opts": ["Old Growth Forest", "The Power Plant", "The Observatory"]} if state == "draft_gather" else {"n": 2, "opts": ["Greenhouse"], "acts": [0, 1]}
				if state == "draft_gather_station":
					Game.state.draft.buyer = "Greenhouse"
				var win := LockInReward.make()
				win.dice = 6
				win.quarks = 900
				win.tiers = Orders.tiers(int(Game.state.visits))
				win.sc = Game.mat_score()
				win.size = app.size
				win.on_done = func(): app.draft_flow._gather([], func(): pass, "", win)
				app.add_child(win)
				Game.state.erase("hand")
				win._done()
			elif state == "draft_reward":  # the activities with a "?" to come (it flies in with the one tapped)
				Game.start_draft_check()
				app.open_panel("drawer")
				Game.state.draft.gather = {"n": 3, "opts": ["Old Growth Forest", "The Power Plant", "The Observatory"]}
				var got := LockInReward.make()
				got.dice = 6
				got.unknown = true
				got.quarks = 900
				got.tiers = Orders.tiers(int(Game.state.visits))
				got.sc = Game.mat_score()
				got.size = app.size
				got.on_done = func(): app.draft_flow._gather([{"face": 1, "sym": "?"}], func(): pass, "", got)
				app.add_child(got)
				Game.state.erase("hand")  # as finish_draft_check leaves it
				got._done()
			elif state in ["draft_hand", "draft_metro", "draft_cave"]:
				if state == "draft_cave":  # Cave-In on a 4-slot display: 2 rock cards (the user, 2026-12-20: none showed)
					Game.state.draft.rival = {"station": "Deep Mine", "cards": [], "score": 100.0, "round": int(Game.state.visits), "order": {"id": "caveIn", "p": "Deep Mine", "round": int(Game.state.visits)}}
				Game.start_draft_check()
				app.open_panel("drawer")
				if state == "draft_metro":  # Metropolis's button pressed: its extra slot (the user, 2026-12-20)
					Game.state.capsOn = ["Metropolis"]
					if not Game.state.items.has("Metropolis"): Game.state.items.append("Metropolis")
					app.panel_node._redraw()
			elif state.begins_with("draft_parts") or state.begins_with("draft_gold"):  # the capstone's set: some of it held, its cards marked; all on the display, gold
				var need: Array = DraftCaps.goal("Robot")
				var part: Array = need if state.begins_with("draft_gold") else need.slice(0, 4)
				for n in part:
					if not Game.state.items.has(n):
						Game.state.items.append(n)
				Game.start_draft_check()
				app.open_panel("drawer")
				Game.state.hand.hand = part.slice(2) + ["Glass"] if part.size() < need.size() else ["Glass", "Water"]
				Game.state.mat = part.slice(0, 2) if part.size() < need.size() else part.duplicate()
				Game.state.demoStage = 3
				if part.size() == need.size():
					DraftCaps.turn_gold(Game.state)
					Game.state.capsOn = ["Robot"]
				app.panel_node._redraw()
				if state.ends_with("_full"):
					app.show_card("Robot")
			elif state in ["draft_deck", "draft_deck_list"]:  # the deck's count tapped: where each card is (hand, discard, mat); its card view and list view
				DisplayMatScreen.list_mode = state == "draft_deck_list"
				Game.start_draft_check()
				app.open_panel("drawer")
				await get_tree().process_frame
				var hd: Dictionary = Game.check_hand()
				Hand.play(hd, Game.state, [hd.hand[0]])
				hd.discards.append(hd.hand[0])
				hd.hand.remove_at(0)
				app.panel_node.browse(true)
			elif state.begins_with("draft_merge"):  # Merge Mode: 3 items to merge into, one with no room; Clock merged, its undo
				Game.state.draft.merges = []
				Game.start_draft_check()
				app.open_panel("drawer")
				Game.state.demoStage = 3
				Game.state.hand.hand = ["Water", "Magnet", "Concrete"]
				Game.state.mat = ["Glass", "Wire", "Battery", "Tree", "Tools", "Soil"]
				Game.state.matPlays = [Game.state.mat.duplicate()]
				if state == "draft_merged":
					DraftMerge.merge(Game.state, "Clock")
				app.panel_node._redraw()
				if state == "draft_merge_list":
					app.panel_node.merge._choose()
			elif state == "draft_fx":  # an Echoed card (counts twice; Metalized has no icon since 2026-12-18): its icon in the hand; picked, in the viewer; tapped, what it does
				Game.start_draft_check()
				app.open_panel("drawer")
				await get_tree().process_frame
				var nm: String = Game.check_hand().hand[0]
				Draft.note(Game.state, "echo", nm)
				Game.state.marks = {nm: "echo"}
				app.panel_node.picks = [nm]
				app.panel_node._redraw()
				await get_tree().process_frame
				var fb: FxBadge = app.find_children("*", "FxBadge", true, false).filter(func(b): return b.mouse_filter == Control.MOUSE_FILTER_STOP)[0]
				fb.explain()
			elif state == "draft_eco":  # Ecosystem's button pressed, 3 Forest cards discarded: the combo with them
				Game.state.items += ["Tree", "Deer", "Canoe", "Clay", "Sand"].filter(func(n): return not Game.state.items.has(n))
				Game.start_draft_check()
				app.open_panel("drawer")
				var eh: Dictionary = Game.check_hand()
				eh.discards = ["Sand", "Clay", "Canoe"]
				for pile in [eh.hand, eh.deck]:
					for n in ["Tree", "Deer"] + eh.discards:
						pile.erase(n)
				Game.state.mat = ["Tree", "Deer"]
				Game.state.capsOn = ["Ecosystem"]
				Game.state.draft.badges = ["spare_battery", "constellation", "ice_cream", "bedrock"]
				app.panel_node._redraw()
			elif state == "draft_caps_tab":  # the run's capstone, one big card
				Game.start_draft_check()
				app.open_panel("drawer")
				app.panel_node.view = "caps"
				app.panel_node._redraw()
			elif state.begins_with("draft_capstone") or state in ["draft_press", "draft_core", "draft_core_empty", "draft_core_two", "draft_core_full"]:  # its button, 1 suit short; pressed, its card; landed on its icon
				Game.start_draft_check()
				app.open_panel("drawer")
				var nm := DraftPay.button_cap(Game.state)
				var cost: Array = Data.t("ITEM_SUIT_COST_TABLE")[nm]
				Game.state.elements = {}
				var short := state in ["draft_capstone", "draft_capstone_ask", "draft_capstone_full"]
				if nm == "Space Station":
					cost = ["metal", "organic", "reactive"]
				for su in cost.slice(1) if short else cost:
					Game.state.elements[su] = Catalog.count(Game.state, su) + 1.0
				app.panel_node._redraw()
				if state == "draft_capstone_ask":  # its window: Activate and the missing suit faded
					app.panel_node.buttons._capstone_tap(nm)
				if state == "draft_capstone_full":  # its full card, both abilities under it
					app.show_card(nm)
				if state in ["draft_core", "draft_core_empty", "draft_core_two", "draft_core_full"]:  # the Core's 3 elements being chosen
					Game.state.elements = {"metal": 2.0, "organic": 1.0, "reactive": 4.0}
					Game.state.emptyElements = 1
					app.panel_node._redraw()
					app.panel_node.buttons._capstone_tap(nm)
					var cw: CapConfirm = app.get_children().filter(func(c): return c is CapConfirm)[-1]
					for su in {"draft_core": ["metal"], "draft_core_empty": [], "draft_core_two": ["reactive", "reactive", "reactive"]}.get(state, ["metal", "earth", "reactive"]):
						cw._mix(cw.mix + [su])
				elif not short:
					app.panel_node.activate(nm, null, {"metal": 1, "organic": 1, "reactive": 1})
			elif state in ["draft_items", "draft_card_t1", "draft_card_mix", "draft_card_planet", "draft_suit", "draft_convert", "draft_unknown"]:  # no single elements anywhere (the user, 2026-12-12)
				Game.start_draft_check()
				Game.state.emptyElements = 1
				Game.state.elements = {"metal": 4.0, "organic": 2.0, "earth": 1.0}
				app.open_panel("drawer")
				match state:
					"draft_items": app.open_items()
					"draft_card_t1": app.show_card("Water")
					"draft_card_mix": app.show_card("Solar Panel")
					"draft_card_planet": app.show_card("Planet")
					"draft_suit": SuitSpend.show_suit("reactive", app.hub.button("home"))
					"draft_convert": app.open_convert("earth")
					"draft_unknown": app.show_tip("unknown")
			elif state == "draft_tools":  # badges held: Corner Lot's slot, the ones to use on the Elements page
				Game.state.draft.badges = ["corner_lot", "telescope", "wishing_star", "second_helping"]
				Game.start_draft_check()
				app.open_panel("drawer")
				app.panel_node.view = "elements"
				app.panel_node._redraw()
			elif state == "draft_kit":  # 9 badges: on the page's top edge from the right, and the Badges tab
				Game.state.draft.badges = Data.t("BADGES").slice(0, 9).map(func(b): return b.id)
				Game.start_draft_check()
				app.open_panel("drawer")
				app.panel_node.view = "badges"
				app.panel_node._redraw()
			elif state == "draft_picks":  # the meter lights what the picked cards would earn
				Game.start_draft_check()
				app.open_panel("drawer")
				var big: Array = Game.check_hand().hand.duplicate()
				big.sort_custom(func(a, b): return Catalog.mat_card(a).points > Catalog.mat_card(b).points)
				app.panel_node.picks = big.slice(0, 3)
				Game.state.emptyElements = 1  # a "?" pays too
				Game.state.elements = {"earth": 2.0, "reactive": 1.0}
				app.panel_node._redraw()
			elif state in ["draft_boosters", "draft_pay", "draft_cards", "draft_short", "draft_won_cards", "draft_skip", "draft_sell", "draft_shop", "draft_shop_pick", "draft_shop_part", "draft_craft", "draft_craft_up", "draft_sell_none", "draft_badges", "draft_swap", "draft_swap_ask", "draft_chart", "draft_galactic"]:
				if state == "draft_boosters":  # a galactic pack and Tier IV's among them
					Game.state.draft.opts[0] = DraftGalactic.GALACTIC.duplicate()
					Game.state.draft.opts[1] = DraftPacks.TOP.duplicate()
				if state == "draft_galactic":  # its 2 effects
					Game.state.draft.opts[0] = DraftGalactic.GALACTIC.duplicate()
					DraftPacks.choose_pack(Game.state, "Galactic Pack")
					Game.state.draft.opts = ["electrify", "overgrow", "mercury"]
				if state == "draft_cards":  # one to upgrade, and a gold one
					Game.state.draft.opts[0] = Game.state.items[2]  # [0]: a capstone
					Game.state.draft.opts[2] = Game.state.items[1]
					Game.state.ups = {Game.state.items[1]: 2}
				if state in ["draft_shop", "draft_shop_pick", "draft_shop_part"]:
					Game.state.elements = {"earth": 2.0, "reactive": 1.0}
				if state in ["draft_shop_pick", "draft_shop_part"]:  # later on: 3 packs, Tier IV's among them, one badge bought already
					Game.state.draft.n = 8
					Game.state.draft.badges = ["sprout", "bedrock", "live_wire", "layers"]
					Game.state.elements = {"organic": 12.0, "earth": 3.0, "metal": 10.0, "reactive": 3.0}
					DraftShop.stock(Game.state, Game.state.draft.shop.station)
					Game.state.draft.shop.packs[1] = DraftPacks.TOP.duplicate()
					Game.state.draft.shop.badges.pop_back()
					Game.state.items.append_array(["Rubber", "Clock"].filter(func(n): return not Game.state.items.has(n)))  # owned, on the shelf: ticked, Upgrade
					DraftShop.back(Game.state)
				if state == "draft_pay":
					Game.state.draft.n = 2
					Game.state.elements = {"metal": 2.0, "organic": 1.0, "reactive": 4.0}
					Game.state.emptyElements = 1
				if state == "draft_short":  # the picked pack costs more than there is
					Game.state.elements = {}
					Game.state.emptyElements = 0
				if state == "draft_skip":  # later on: 3 elements to reroll
					Game.state.draft.n = 8
				if state in ["draft_swap", "draft_swap_ask"]:  # 4 badges held: the one a new one replaces, tapped (red, an X)
					Game.state.draft.badges = ["overload", "bedrock", "botanical_beach", "full_bloom"]
					Game.state.draft.opts = ["mulch", "family_recipe", "recharge"] if state == "draft_swap" else ["tall_tree", "city_hall", "metal_detector"]
					Game.state.elements = {"organic": 12.0, "earth": 3.0, "metal": 10.0, "reactive": 3.0}
				app.open_panel("drawer")
				if want in ["craft", "upgrade"]:
					app.sync_hub()
					return
				if want == "sell":
					for n in ["Glass", "Solar Panel", "Battery"] if state == "draft_sell" else []:
						app.panel_node.draft.pick_sale(n)
					return
				app.panel_node.choice = Game.state.draft.shop.shelf[4] if state == "draft_shop_part" else "" if state in ["draft_skip", "draft_shop"] else Game.state.draft.opts[1] if not state in ["draft_boosters", "draft_pay", "draft_chart", "draft_short", "draft_shop_pick"] else Game.state.draft.opts[1].name  # draft_skip: nothing picked, Pass and Reroll
				if state == "draft_swap":
					app.panel_node.swap_out = "bedrock"
				app.sync_hub()
				app.panel_node._redraw()
				if state == "draft_pay":  # which element pays for a tier I pack
					app.panel_node.draft._chosen()
			elif state == "draft_stations":  # the next stop reached: chosen on the board, its challenge above
				app.open_panel("drawer")
				app.draft_flow._catch_up()
			elif state in ["draft_gives", "draft_gives_late"]:  # one of them tapped: what it can give
				if state == "draft_gives_late":
					Game.state.draft.n = 16
					Draft.set_round(Game.state)
				var gs: String = "Old Growth Forest" if state == "draft_gives" else "The City"
				Game.state.draft.rivals[gs] = StationDisplay.new(Game.state, gs).best()
				app.open_panel("drawer")
				var sg := StationGives.show_on(app, gs)
				if state == "draft_gives_late":  # a badge tapped
					await get_tree().create_timer(0.5).timeout
					Explain.show_at(sg.get_node("Window/Content/Badges").get_child(3), Data.t("BADGE_BY_ID")["high_rise"].text)
			elif state in ["draft_board", "draft_pour", "draft_reached", "draft_banked", "draft_finish", "draft_nodes"]:  # the board as it is; a score on its way in; a station reached
				var ds: Dictionary = Game.state
				ds.draft.log = [{"n": 1, "k": "capstone", "got": "Robot"}] + ["Deep Mine", "The Bakery", "The Ocean"].map(func(st): return {"n": 2, "k": "station", "got": st})
				ds.draft.merge({"stop": 3, "n": 12, "leg": {"from": 4200.0, "to": 5600.0}}, true)
				ds.checkLog = [{"v": 300, "q": 4200.0}, {"v": 333, "q": 560.0}]
				Draft.set_round(ds)
				app.open_panel("drawer")
				var pour := {"from": 3.4, "to": 4.0 if state == "draft_reached" else 3.8, "was": 4760.0, "q": 840.0, "tiers": Orders.tiers(Draft.round_of(11)), "due": state == "draft_reached"}
				if state == "draft_finish":  # the path filled at the count: the run's end, the results over the board (the user, 2026-12-19)
					ds.checkLog.append({"v": 357, "q": 840.0, "m": ds.items.slice(0, 5)})  # the results' best display
					ds.draft.badges = Data.t("BADGE_BY_ID").keys().slice(0, 4)
					ds.draft.log += ["The City", "Greenhouse", "The Observatory"].map(func(st): return {"n": 2, "k": "station", "got": st})
					ds.draft.merge({"stop": 6, "n": 15, "won": true}, true)
					ds.ended = true
					Game.ctx.endShown = "ended"
					app.close_panel(false)
					pour.merge({"from": 6.4, "to": 7.0, "due": true, "wait": true, "end": true}, true)
				if state == "draft_banked":  # a score far past the stop it waits at: faded ahead (the user, 2026-12-20)
					pour.merge({"to": 4.0, "q": 20000.0, "due": true, "wait": true}, true)
					ds.checkLog.append({"v": 336, "q": 20000.0})
				if state == "draft_reached":
					ds.checkLog.append({"v": 336, "q": 840.0}); ds.draft.merge({"phase": "stations", "opts": ["The City", "Greenhouse", "The Bakery"], "order": {"id": "eclipse", "p": "The Observatory", "of": "metal", "round": 0}}, true)  # then the stations to choose from
				ds.draft.nodes = []  # every kind, the same each time
				for k in 4:
					ds.draft.nodes += [{"k": "elements", "suit": ["metal", "organic", "earth", "reactive"][k], "n": 2 + k / 2}, {"k": "up"}, {"k": "unknown", "n": 1}, {"k": "card"}]
				for k in 7:
					ds.draft.nodes[k].got = true
				if state == "draft_nodes":  # two just passed
					ds.draft.nodes[7].got = true
					pour.merge({"nodes": [6, 7], "wait": true})  # held open
				var bd := DraftBoard.show_on(app, {} if state == "draft_board" else pour, func(): app.run_flow._show_end(false))
				if state in ["draft_reached", "draft_banked", "draft_finish", "draft_nodes"]:
					bd._finish()
				if state == "draft_finish":
					bd._tap()
			elif state in ["draft_prize", "draft_prize_one"]:  # a node's cards: an older save's pack; a single one
				app.open_panel("drawer")
				var one: bool = state == "draft_prize_one"
				Game.state.draft.nodes = [{"k": "card", "got": true}]
				var of := ["Solar Panel"] if one else ["Glass", "Battery", "Wire"]
				Game.state.draft.prize = {"node": 0, "cards": of, "from": {"kind": "suit", "name": "earth"}, "shine": {of[0]: 2}}
				CardPrize.run(app)
			elif state == "draft_found":  # several nodes' elements at once: rows inside the box
				app.open_panel("drawer")
				CardPrize.run(app, Callable(), ["organic", "organic", "organic", "metal", "metal", "metal", "earth", "earth", "?"])
			Game.state_changed.emit()
		"hard_book", "hard_crafted":  # Hard Mode's My Recipes: the broken ones, Crafted Items under them (unfolded)
			ItemsScreen.crafted = state == "hard_crafted"
			Game.state.mode = "hard"
			for n in ["Glass", "Microchip"]:
				Game.state.items.erase(n)
				Game.state.visitLog[0].items.append(n)
			app.open_items()
		"hard_station", "hard_card", "hard_inv":  # Hard Mode: the uses left in a shield (2 left; the last one red)
			Game.state.mode = "hard"
			var owned: Array = Game.state.items.filter(func(n): return Catalog.mat_card(n) != null)
			Game.state.itemUses = {owned[0]: 1, owned[1]: 2}
			Game.state_changed.emit()
			if state == "hard_card":  # the last use: a big red 1 (the user, 2026-11-29)
				app.show_card(owned[1])
			elif state == "hard_inv":
				DisplayMatScreen.list_mode = true  # the Inventory as it opens
				DisplayMatScreen.collapsed = true
				app.open_panel("drawer")
			else:  # a Crafting Bench whose parts are worn: the shields under them
				for e in Data.t("ENTRIES"):
					var parts: Array = Catalog.needs_of(e.reqs).items.map(func(i): return i.name)
					if e.station == Game.ctx.current and parts.size() >= 2 and parts.all(func(n): return Catalog.owns(Game.state, n)):
						Game.state.itemUses = {parts[0]: 1, parts[1]: 2}
						app.open_card(e.name)
						break
		"card_pop_metro":  # Metropolis's wide art, twice as wide (ItemCard.BIG_ART)
			app.show_card("Metropolis")
		"card_pop", "card_pop_cap":  # an item's card; a capstone's (landscape, with its rule)
			app.show_card("Bridge" if state == "card_pop" else "Robot")
		"card_pop_back":  # drilled into a component: Back shows where from
			app.show_card("Bridge")
			var pop: CardPop = app.get_children().back()
			pop._back.append(pop.entry)
			pop.show_item("Steel", true)
		"element_card":
			app.show_element_card("Fe")
		"items", "items_open", "items_search":  # the Items screen; Bridge's breakdown open; searching "steel"
			ItemsScreen.query = "steel" if state == "items_search" else ""
			if state == "items_open":
				TodoTray.expanded["refroot/Apple Pie"] = true
			app.open_items()
		"settings", "game_rules", "tutorial_messages":
			Progress.prefs.hints = true  # Game Rules' Tutorial tips switch shows on
			app.open_settings({"settings": "", "game_rules": "rules", "tutorial_messages": "tuts"}[state])
		"trophies", "trophy_detail", "history", "history_open":  # with tests/fixtures/trophies_history.json
			var fx: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/trophies_history.json"))
			Progress.trophies = fx.trophies
			Progress.history = fx.history
			if state.begins_with("trophies") or state == "trophy_detail":
				TrophiesWindow.show_on(app)
				if state == "trophy_detail":
					TrophyDetail.show_on(app, "first-run")
			else:
				var hw := HistoryWindow.show_on(app)
				if state == "history_open":
					hw._open[0] = true
					hw._build()
		"dev_tools":  # Settings' Dev Tools, Developer mode on
			Progress.prefs.devMode = true
			app.sync_dev()
			ParchDialog.open(app, DevTools.SCENE)
		"dev_jump", "dev_inv", "dev_snaps":  # the Dev Panel's tabs (no snapshots kept)
			Dev.snap_path = "user://_shot_no_snaps.json"
			Progress.prefs.devMode = true
			app.sync_dev()
			var dp: DevPanel = app.get_node("Dev").get_child(1)
			dp.tab = {"dev_jump": "jump", "dev_inv": "inv", "dev_snaps": "snaps"}[state]
			dp.visible = true
			dp.place(app.size)
		"history_dev":  # Developer mode: History's Runs / Dev runs tabs, Dev runs open (none yet)
			Progress.prefs.devMode = true
			HistoryWindow.dev_tab = true
			HistoryWindow.show_on(app)
			HistoryWindow.dev_tab = false
		"tracked_map", "tracked_station":  # Metropolis tracked: the map's badges and card (The City), the shop's badges
			Game.ctx.tracked = "Metropolis"
			if state == "tracked_map":
				Game.ctx.selectedMapStation = "The City"
			Game.state_changed.emit()
		"tracked_say":  # Metropolis tracked: a tapped 🔍 on the map says what it means
			Game.ctx.tracked = "Metropolis"
			Game.ctx.screen = "map"
			Game.ctx.selectedMapStation = null
			Game.state_changed.emit()
			await get_tree().process_frame
			var gs: Array = app.screen.get_node("Area/Badges").get_children().filter(func(c): return c is TextureRect)
			if not gs.is_empty():
				app.screen._say(gs[-1], "Components for {%s} are here!" % Catalog.entry("Metropolis").emoji)
			await get_tree().create_timer(0.4).timeout
		"clock_info":  # the turn clock's window
			ClockInfo.show_on(app)
		"station_mine":  # Deep Mine's shop: Aluminum Alloy and Stainless Steel's names on two lines
			Game.ctx.current = "Deep Mine"
			Game.ctx.screen = "station"
			Game.state_changed.emit()
		"station_early":  # before the first mat check: no Quark bar, the header from the very top
			Game.state.matChecked = false
			Game.state_changed.emit()
		"map_ocean":  # at the Ocean (YOU ARE HERE off to its right, clear of the hub), Metropolis tracked (its badges over the stations)
			Game.state.lastStation = "The Ocean"
			Game.ctx.tracked = "Metropolis"
			Game.ctx.selectedMapStation = null
			Game.state_changed.emit()
		"mouse_bl", "mouse_tl", "mouse_c", "mouse_br":  # Professor Mouse in each corner (the HTML's tips)
			await get_tree().process_frame
			match state:
				"mouse_bl": app.mouse.show_tip(3, "Tap [b]Roll[/b] to get elements!", "bottom-left", app.hub.button("home"), 14)
				"mouse_tl": app.mouse.show_tip(7, "Tap a green card, then [b]Craft[/b]!", "top-left", app.screen.find_tagged("st:craft:"))
				"mouse_c": app.mouse.show_tip(5, "Convert Elements! [b]3:1[/b]", "center", app.hub.button("home"))
				"mouse_br": app.mouse.show_tip(7, "Your tracked item needs this one!", "bottom-right")
		"hint_badge", "hint_open":  # a 💡 hint (Hints) out; tapped: Mouse says it, Don't show again
			Progress.prefs.hints = true
			for i in 60:
				if app.hints._badge != null:
					break
				await get_tree().process_frame
			await get_tree().create_timer(0.6).timeout  # its fade-in
			if state == "hint_open" and app.hints._badge != null:
				app.hints._open()
		"tut_intro", "tut_elements":  # Tutorial Messages' The 16 Elements: its two windows
			app.show_elements()
			if state != "tut_intro":
				app.get_children().filter(func(c): return c is ParchDialog)[0].pressed.emit("Next")
		"tut_coach":  # the first-play tutorial's Roll step: Mouse docked away from it, Skip under him
			await get_tree().process_frame
			app.mouse.coach(3, "Every visit you roll the station's dice. Tap [b]Roll[/b]!", app.hub.button("home"), false, false)
		"layouts", "coll_run", "coll_menu", "clue_box", "clue_card":  # from tests/fixtures/collections_prefs.json
			Mat.collections_on = true
			Progress.prefs.merge(JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/collections_prefs.json")), true)
			match state:
				"layouts":  # the Combo Lab's (the run's mat is locked in)
					Game.ctx.travelPromptFor = null
					app.lab_flow.open_combo_lab(true)
					LayoutsWindow.show_on(app)
				"coll_run":
					app.open_panel("drawer")
					if Game.check_hand() != null:  # it shows with the deck's list
						app.panel_node.browse(true)
					CollectionsWindow.from_button(DisplayMatScreen.find_cmp(app.panel_node.body, "hand:collections").get_global_rect())
				"coll_menu":
					CollectionsWindow.show_on(app, true)
				"clue_box", "clue_card":  # a gift (a clue to Deep Mine Complete: Clay known, Steel new)
					var c: Dictionary = Mat.collections().filter(func(x): return x.id == "deep-mine-complete")[0]
					var co := ClueOpen.show_on(app, [{"c": c, "item": "Steel", "known": ["Clay", "Steel"], "discovered": false}])
					if state == "clue_card":
						co._card()
		"pins", "tracked_card":  # Metropolis tracked: the pins tray open; its card from the pill
			Game.ctx.tracked = "Metropolis"
			if state == "pins":
				app.open_panel("pins")
			else:
				app.show_card("Metropolis")
				(app.get_children().filter(func(c): return c is CardPop)[0] as CardPop).show_tracking()
		"combo_lab":  # the sandbox mat over the real run
			app.lab_flow.open_combo_lab()
		"lab_bench":  # a lab tap: the card on the mat and on the Crafting Bench
			app.lab_flow.open_combo_lab()
			var it: String = Game.state.items.filter(func(n): return Catalog.mat_card(n) != null and not Mat.is_capstone(Catalog.mat_card(n)))[0]
			app.panel_node.selected = it
			Game.toggle_mat_card(it)
		"lab_mat":  # the lab's mat: Cruise Ship and Planet (their suit stacks inside the card), no names; Homestead switched off
			app.lab_flow.open_combo_lab()
			for n in ["Cruise Ship", "Planet", "Steel", "Car"]:
				if not Game.state.items.has(n):
					Game.state.items.append(n)
				Game.toggle_mat_card(n)
			Game.toggle_mat_card("Homestead")
		"mat_caps", "mat_caps5":  # the Capstones tab: two picked; mat_caps5: others picked
			app.lab_flow.open_combo_lab()
			if state == "mat_caps5":
				for n in ["Homestead", "Robot", "Metropolis"]:
					Game.toggle_mat_card(n)
			var matc := app.panel_node as DisplayMatScreen
			matc.view = "caps"
			matc._redraw()
		"classic_deck", "classic_cap", "classic_cap_ask", "classic_core_ask", "classic_cap_on":  # a challenge: the 20 cards chosen; the capstone's button, its window, pressed
			var plain: Array = Data.t("ITEM_TIER").keys().filter(func(n): return Catalog.mat_card(n) != null and not Mat.is_capstone(Catalog.mat_card(n)))
			var nm := "Space Station" if state == "classic_core_ask" else "Homestead" if state == "classic_cap_on" else "Metropolis"
			Game.state.mode = "classic"
			Game.state.visits = 12
			Game.state.order = null
			Game.state.bingoCard = null  # no Market moment for the cards just given
			Game.state.items = plain.slice(4, 30) + [nm]
			Game.state.visitLog = range(12).map(func(i): return {"items": plain.slice(4, 7) + plain.slice(26, 28) if i == 11 else []})
			Game.state.capRun = {"cap": nm}
			Game.state.elements = {}
			for sym in Data.t("CLASSIC_ELEMENTS"):
				Game.state.elements[sym] = 2
			Game.ctx.travelPromptFor = "The Ocean"
			if state == "classic_deck":
				DeckPick.ask(app)
				return
			Rng.feed(range(60).map(func(i): return fmod(i * 0.37, 1.0)))
			Game.state.hand = null
			Game.deal_hand()
			app.close_panel(false)
			app.open_panel("drawer")
			if state.ends_with("_ask"):
				app.panel_node.buttons._capstone_tap(nm)
			elif state == "classic_cap_on":
				Hand.play(Game.state.hand, Game.state, Game.state.hand.hand.slice(0, 2))
				DraftPay.activate(Game.state, nm)
				app.panel_node._redraw()
		"challenge_pick":  # the lab's Challenge Test: pick a check round
			app.lab_flow.open_combo_lab()
			app.lab_flow._challenge_pick()
		"challenge_hand":  # the test at round 12: the hand fanned, a card lifted (Rng fed: the same every time)
			app.lab_flow.open_combo_lab()
			Rng.feed(range(60).map(func(i): return fmod(i * 0.37, 1.0)))
			app.lab_flow.start_challenge_test(12)
			for c in app.get_children():
				if c is OrderInfo:
					c.queue_free()
			Hand.play(Game.state.hand, Game.state, Game.state.hand.hand.slice(0, 2))  # something on the cleared mat
			var mat := app.panel_node as DisplayMatScreen
			mat._redraw()
			mat.hand._lift(Game.state.hand.hand[2])
		"hand_flood":  # the Flood rule: its wave cards in the hand, one picked (it can't be played)
			app.lab_flow.open_combo_lab()
			Rng.feed(range(60).map(func(i): return fmod(i * 0.37, 1.0)))
			app.lab_flow.start_challenge_test(12)
			for c in app.get_children():
				if c is OrderInfo:
					c.queue_free()
			Game.state.order = {"id": "flood", "p": "The Ocean", "round": int(Game.state.visits)}
			Game.state.hand = Hand.deal(Game.state)
			var mat := app.panel_node as DisplayMatScreen
			mat.picks = ["Flood"]
			mat._redraw()
		"combo_info":  # the test's mat: a combo chip tapped lists the cards making it
			app.lab_flow.open_combo_lab()
			Rng.feed(range(60).map(func(i): return fmod(i * 0.37, 1.0)))
			app.lab_flow.start_challenge_test(12)
			for c in app.get_children():
				if c is OrderInfo:
					c.queue_free()
			var by := {}  # the mat clears at a check: a station's three cards, laid in one play
			for n in Game.state.items:
				var mc = Catalog.mat_card(n)
				if mc != null and not Mat.is_capstone(mc):
					for st in mc.stations:
						by[st] = by.get(st, []) + [n]
			for st in by:
				if by[st].size() >= 3:
					Game.state.mat = by[st].slice(0, 3)
					Game.state.matPlays = [by[st].slice(0, 3)]
					for k in ["hand", "deck"]:
						Game.state.hand[k] = Game.state.hand[k].filter(func(n): return not Game.state.mat.has(n))
					break
			Game._changed()
			var mat2 := app.panel_node as DisplayMatScreen
			var combos: Array = mat2.chip_nodes.keys().filter(func(k): return k != "order")
			if not combos.is_empty():
				ComboInfo.open_for(app, combos[0])
		"together_all":  # the play's own combos window, every kind of line
			app.lab_flow.open_combo_lab()
			app.lab_flow.start_challenge_test(12)
			for c in app.get_children():
				if c is OrderInfo:
					c.queue_free()
			var st0: String = Data.t("DATA").stations[0].name
			var su0: String = Data.t("ELEMENT_SUIT_LABEL").keys()[0]
			(app.panel_node as DisplayMatScreen).hand._together_banner({"combos": [{"kind": "station", "name": st0, "k": 4},
				{"kind": "component", "name": "Steel", "k": 3}, {"kind": "suit", "name": su0, "k": 10}],
				"complete": ["Bridge"], "cols": [Mat.collections(true)[0]]})
			await get_tree().create_timer(1.0).timeout
		"made_new", "made_many", "made_known":  # the recipes and station sets a play completed
			app.lab_flow.open_combo_lab()
			app.lab_flow.start_challenge_test(12)
			for c in app.get_children():
				if c is OrderInfo:
					c.queue_free()
			var on: Array = {"made_new": ["Tree", "Water", "Tools"], "made_known": ["Tree", "Water", "Sugar"], "made_many": ["Glass", "Wire", "Battery", "Light Bulb", "Tree", "Tools", "Water", "Dough", "Apple", "Furnace", "Clock"]}[state].map(func(n): return Catalog.mat_card(n))
			var cols := Mat.recipes_in(on, Mat.score(on, {"visits": 12, "items": []}, {}))
			if state == "made_new":
				cols += Mat.collections(true).filter(func(c): return c.id == "old-growth-complete")
			Progress.prefs.everUnlockedMatCollections = []
			CollectionFound.show_on(app, cols)
			await get_tree().create_timer(0.7 if state == "made_known" else 2.0).timeout
		"play_together", "hand_preview":  # a station's three cards picked: the preview's combo and score (hand_preview); Play: they land, their own combo over the mat
			app.lab_flow.open_combo_lab()
			Rng.feed(range(60).map(func(i): return fmod(i * 0.37, 1.0)))
			app.lab_flow.start_challenge_test(12)
			for c in app.get_children():
				if c is OrderInfo:
					c.queue_free()
			var by2 := {}
			for n in Game.state.items:
				var mc = Catalog.mat_card(n)
				if mc != null and not Mat.is_capstone(mc):
					for st in mc.stations:
						by2[st] = by2.get(st, []) + [n]
			for st in by2:
				if by2[st].size() >= 3:
					Game.state.hand.hand = by2[st].slice(0, 3) + Game.state.hand.hand.filter(func(n): return not by2[st].slice(0, 3).has(n)).slice(0, 4)
					break
			var mat4 := app.panel_node as DisplayMatScreen
			mat4.picks = Game.state.hand.hand.slice(0, 3)
			mat4._redraw()
			if state == "play_together":
				Juice.cfg.play_shares.assign([0.0, 0.0, 0.0])  # the strongest landing, held mid-way
				PlayShow._rng.seed = 1
				mat4.hand.hand_play()
				await get_tree().create_timer(0.55).timeout
				get_tree().paused = true
		"mat_grand":  # the final check: one bar to the Grand Exhibition's target, no dice
			app.lab_flow.open_combo_lab()
			Rng.feed(range(60).map(func(i): return fmod(i * 0.37, 1.0)))
			app.lab_flow.start_challenge_test(int(Data.t("RUN_COMPLETE_VISIT")))
			for c in app.get_children():
				if c is OrderInfo:
					c.queue_free()
		"hand_combo", "hand_glow", "mat_big", "mat_cave":  # a check: a station combo on the mat (gold borders), one card picked (big, in the fan)
			app.lab_flow.open_combo_lab()
			Rng.feed(range(60).map(func(i): return fmod(i * 0.37, 1.0)))
			app.lab_flow.start_challenge_test(12)
			for c in app.get_children():
				if c is OrderInfo:
					c.queue_free()
			var by3 := {}
			for n in Game.state.items:
				var mc = Catalog.mat_card(n)
				if mc != null and not Mat.is_capstone(mc):
					for st in mc.stations:
						by3[st] = by3.get(st, []) + [n]
			var trio: Array = []
			for st in by3:
				if by3[st].size() >= 3:
					trio = by3[st].slice(0, 3)
					break
			var col3 = null
			for col in Mat.collections(true):
				if col.items.size() <= 3 and col.items.all(func(n): return not trio.has(n) and not Mat.is_capstone(Catalog.mat_card(n))):
					col3 = col
					break
			for n in col3.items:  # owned, so it can be in the hand
				if not Game.state.items.has(n):
					Game.state.items.append(n)
			Game.state.mat = trio
			Game.state.matPlays = [trio]
			var hd: Dictionary = Game.state.hand
			var keep: Array = hd.hand.filter(func(n): return not trio.has(n) and not col3.items.has(n))
			hd.hand = col3.items + keep.slice(0, 7 - col3.items.size())
			var mat6 := app.panel_node as DisplayMatScreen
			mat6.picks = [hd.hand[0]]
			mat6._redraw()
			if state == "hand_glow":  # picked cards that share the mat's live combos: their icons glow
				Game.state.mat = ["Car", "Bicycle", "Battery", "Light Bulb", "Clock", "Wire"]
				Game.state.items = Game.state.mat + ["Computer", "Microchip", "Tree", "Cloud", "Solar Panel"]
				Game.state.matPlays = []
				hd.hand = ["Computer", "Tree", "Solar Panel", "Cloud", "Microchip"]
				mat6.picks = []
				mat6._redraw()
				mat6.hand._lift("Computer")
				mat6.hand._lift("Solar Panel")
			if state == "mat_cave":  # Cave-In: its blocked slots as rock cards
				Game.state.order = {"id": "caveIn", "p": "Deep Mine", "round": int(Game.state.visits)}
				mat6.picks = []
				mat6._redraw()
			if state == "mat_big":  # a mat card tapped: big over its place
				mat6.picks = []
				mat6._redraw()
				mat6.enlarge(trio[1])
		"chips_full":  # a check whose mat makes a pile of combos: the chip row closes up on one line (the user, 2026-11-29)
			app.lab_flow.open_combo_lab()
			Rng.feed(range(60).map(func(i): return fmod(i * 0.37, 1.0)))
			app.lab_flow.start_challenge_test(24)
			for c in app.get_children():
				if c is OrderInfo:
					c.queue_free()
			var pile: Array = Game.state.items.filter(func(n): return Catalog.mat_card(n) != null and not Mat.is_capstone(Catalog.mat_card(n))).slice(0, 26)
			Game.state.mat = pile
			Game.state.matPlays = [pile]
			var dm := app.panel_node as DisplayMatScreen
			dm._redraw()
			# More combos than any test run makes: the row's own chips swapped for every station (some 2-digit counts): a full row on a phone after the challenge.
			for k in dm.chip_nodes.keys().filter(func(k): return not k.begins_with("cap:") and k != "order"):
				dm.chip_nodes[k].free()
			var many: Array = []
			var sts: Array = Data.t("STATION_TRACKER_ORDER")
			for i in 12:  # as many as fit at full size
				many.append(MatChips._counted(MatChips._icon_circle(Catalog.station(sts[i % 8]).emoji, Tok.station_color(sts[i % 8]), Color.TRANSPARENT, 0, true), 3 + i * 2))
			dm.place_chips(many, Vector2(dm.side, dm._qm.position.y + dm._qm.size.y + 4), dm.size.x - 2 * dm.side)
		"hand_preview_full":  # cards picked on a full display: as many combos as the pop-out over the mat gets
			app.lab_flow.open_combo_lab()
			Rng.feed(range(60).map(func(i): return fmod(i * 0.37, 1.0)))
			app.lab_flow.start_challenge_test(12)
			for c in app.get_children():
				if c is OrderInfo:
					c.queue_free()
			var big: Array = Data.t("CORE_ITEM_NAMES").filter(func(n): return Data.t("ITEM_TIER")[n] == "CREATION")
			for n in big.filter(func(x): return not Game.state.items.has(x)):
				Game.state.items.append(n)
			Game.state.mat = big.slice(0, 2)
			Game.check_hand().hand = big.slice(2, 9)
			var pm := app.panel_node as DisplayMatScreen
			pm.picks = big.slice(2, 4)
			pm._redraw()
		"hand_inventory":  # a check: the deck's count tapped, the whole Inventory to plan with
			app.lab_flow.open_combo_lab()
			Rng.feed(range(60).map(func(i): return fmod(i * 0.37, 1.0)))
			app.lab_flow.start_challenge_test(12)
			for c in app.get_children():
				if c is OrderInfo:
					c.queue_free()
			var mat5 := app.panel_node as DisplayMatScreen
			mat5.browse(true)
		"convert_bench":  # a card's missing element tapped: Convert, the card's Crafting Bench on top
			var withel = StationScreen.shop_entries(Game.ctx.current).filter(func(e): return not Catalog.owns(Game.state, e.name) and e.reqs.any(func(r): return r.kind == "element"))
			if not withel.is_empty():
				var sym: String = withel[0].reqs.filter(func(r): return r.kind == "element")[0].name
				Game.state.elements.erase(sym)  # short of one element
				Game.state.elements["C" if sym != "C" else "O"] = 4  # something to convert from
				Game.state_changed.emit()
				app.open_convert(sym, withel[0].name)
			await get_tree().create_timer(0.5).timeout
		"keep_fan":  # a craft's kept component cards peeking up from behind the hub, fanned
			Juice.craft_keep(app, ["Water", "Steel", "Glass", "Clay"], app.hub, 2.0)
			await get_tree().create_timer(0.75).timeout
		"hand_full", "viewer_big":  # the most a hand holds, the mat fully grown; viewer_big: Cruise Ship picked, its many suits and stations in the viewer
			app.lab_flow.open_combo_lab()
			Rng.feed(range(60).map(func(i): return fmod(i * 0.37, 1.0)))
			app.lab_flow.start_challenge_test(20)
			for c in app.get_children():
				if c is OrderInfo:
					c.queue_free()
			var mat10 := app.panel_node as DisplayMatScreen
			Game.state.hand.hand = ["Soil", "Rubber", "Tree", "Cloud", "Plastic", "Computer", "Stainless Steel", "Clock", "Bridge", "Robot"]
			Game.state.mat = ["Fiberglass", "Building", "Car", "Glass", "Magnet"]
			if state == "viewer_big":
				Game.state.hand.hand[4] = "Cruise Ship"
				Game.state.hand.hand[1] = "Wind Turbine" if Catalog.entry("Wind Turbine") else "Turbine Blade"
			mat10._redraw()
			mat10.hand._lift("Cruise Ship" if state == "viewer_big" else "Plastic")
		"hand_picks":  # two hand cards picked: raised and ticked, Play in full colour
			app.lab_flow.open_combo_lab()
			Rng.feed(range(60).map(func(i): return fmod(i * 0.37, 1.0)))
			app.lab_flow.start_challenge_test(12)
			for c in app.get_children():
				if c is OrderInfo:
					c.queue_free()
			var mat3 := app.panel_node as DisplayMatScreen
			Game.state.hand.hand = ["Soil", "Rubber", "Tree", "Cloud", "Plastic"]  # a fixed hand (the lab's run here can be thin)
			mat3._redraw()
			mat3.hand._lift("Cloud")
			mat3.hand._lift("Rubber")
		"element_pick":  # an element tapped in a check: its suit's deck cards to pick from
			app.lab_flow.open_combo_lab()
			Rng.feed(range(60).map(func(i): return fmod(i * 0.37, 1.0)))
			app.lab_flow.start_challenge_test(12)
			for c in app.get_children():
				if c is OrderInfo:
					c.queue_free()
			var h: Dictionary = Game.state.hand
			h.deck = ["Soil", "Rubber", "Tree", "Cloud", "Plastic", "Wire"]  # a fixed deck (the lab's run here is thin)
			var su: String = Catalog.mat_card("Tree").pips[0]
			var sy: String = Data.t("SUIT_CORE_ELEMENTS")[su][0]
			Game.state.elements = {sy: 2}
			CardPick.show_on(app, sy)
		"challenge_elements":  # Draw's tray over the hand: a tap spends one on a card of its suit
			app.lab_flow.open_combo_lab()
			Rng.feed(range(60).map(func(i): return fmod(i * 0.37, 1.0)))
			app.lab_flow.start_challenge_test(12)
			for c in app.get_children():
				if c is OrderInfo:
					c.queue_free()
			Game.state.elements = {"H": 2, "O": 4, "Fe": 1}
			Game.state.emptyElements = 1
			Game._changed()
			ConvertTray.toggle_draw(app.panel_node as DisplayMatScreen)
		"welcome", "welcome_new":  # the title screen: a saved run on Continue; no save (Play)
			if state == "welcome_new":
				Game.state.visits = 0
			app.show_welcome()
		"quick_elements", "quick_market", "quick_caps", "quick_salmon", "quick_hand", "quick_reward", "quick_draw", "quick_play", "quick_early", "quick_details", "quick_explore", "quick_pool", "quick_finds", "quick_convert", "quick_clock":  # Quick Rules at a step
			busy = true
			var q := QuickRules.begin(app, Callable())
			await get_tree().process_frame
			for k in {"quick_elements": 3, "quick_market": 10, "quick_caps": 12, "quick_salmon": 18, "quick_hand": 26, "quick_reward": 31, "quick_draw": 29, "quick_play": 30, "quick_early": 38, "quick_details": 42, "quick_explore": 43,
				"quick_pool": 34, "quick_finds": 48, "quick_convert": 59, "quick_clock": 63}[state]:
				for w in 400:  # a step waiting on the mat or the reward
					if q._card.visible:
						break
					await get_tree().process_frame
				q._card.pressed.emit("Next")
				await get_tree().process_frame
			for w in 400:
				if q._card.visible:
					break
				await get_tree().process_frame
			busy = false
		"quick_inv":  # the Inventory's "?": its Quick Rules section, the items arrived
			busy = true
			app.open_panel("drawer")
			app.inventory_rules()
			for d in app.get_children().filter(func(c): return c is ConfirmDialog):  # Yes
				d.on_yes.call()
				d.free()
			await get_tree().process_frame
			QuickRules.current._card.pressed.emit("Next")
			for w in 120:  # the items rise in
				await get_tree().process_frame
			busy = false
		"mat_rules", "mat_rules2", "mat_rules3", "order_tip", "unknown_tip":
			app.show_tip({"mat_rules": "mat_rules", "mat_rules2": "mat_rules2", "mat_rules3": "mat_rules3", "order_tip": "order", "unknown_tip": "unknown"}[state])


static func _all(n: Node) -> Array:
	var a := [n]
	for c in n.get_children():
		a.append_array(_all(c))
	return a


## A challenge test at round r, its mat 10 cards that make combos (no OrderInfo).
func _combo_mat(app: App, r: int) -> void:
	app.lab_flow.open_combo_lab()
	Rng.feed(range(60).map(func(i): return fmod(i * 0.37, 1.0)))
	app.lab_flow.start_challenge_test(r)
	for c in app.get_children():
		if c is OrderInfo:
			c.queue_free()
	var pile: Array = Game.state.items.filter(func(n): return Catalog.mat_card(n) != null and not Mat.is_capstone(Catalog.mat_card(n))).slice(0, 10)
	Game.state.mat = pile
	Game.state.matPlays = [pile]
	(app.panel_node as DisplayMatScreen)._redraw()
