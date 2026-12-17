## The Market's own moment: a square made, its "?" paid.
class_name MarketFlow
extends Node

@onready var app: App = get_parent()
var _squares := []  # Market squares owned when last looked (a new one plays the sequence)


## runBingoSequence(): a craft that owns a new Market square or finishes a
## row. A finished row opens the Market, bounces the row, and pays its "?"
## (Row complete!); a square alone does that the first time ever, bounces in
## the tray when it's open (crafted from it), and otherwise puts "!" on the
## Market button.
## shortcut: no toast for a square (the HTML game's "Marketplace item done").
func _market_check() -> void:
	var s := Game.state
	if app.market_playing or s.get("bingoCard") == null or Game.ctx.get("demo"):  # Quick Rules' items owned at once: no Market moment
		return
	var card: Array = s.bingoCard
	var owned := range(card.size()).filter(func(i): return Catalog.owns(s, card[i]))
	var lines: Array = Util.get_or(s, "pendingBingoClears", []).duplicate()  # a load can bring some
	if str(card) != app._squares_card:  # a new run or a loaded one: what's owned is the starting point
		app._squares_card = str(card)
		_squares = owned
	var fresh := owned.filter(func(i): return not _squares.has(i))
	_squares = owned
	if lines.is_empty() and fresh.is_empty():
		return
	if s.get("sawMarketSquareTray") and app.panel != "market":
		s.marketUnseen = true  # with the tray open (crafted from it) it bounces there instead
		if lines.is_empty():
			Game._changed.call_deferred()
		else:  # each square pays a "?" (the user, 2026-11-26): its window, without the tray
			_market_reward.call_deferred(lines.size())
		return
	s.sawMarketSquareTray = true
	_market_sequence.call_deferred(fresh, lines)


func _market_sequence(fresh: Array, lines: Array) -> void:
	var run := Game.state  # a run left meanwhile: stop (its windows are gone)
	app.market_playing = true
	app.market_plays += 1
	var opened := app.panel != "market"
	if opened:
		app.open_panel("market")
	var block := Control.new()
	block.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	app.add_child(block)
	var tray := app.panel_node as MarketTray
	await get_tree().create_timer(0.45 if opened else 0.15).timeout  # the tray's slide-in first
	# The tray can close or be rebuilt during the waits: bounce only while
	# it's there, so the sequence always ends (its block and market_playing
	# would otherwise stay, freezing taps).
	for i in fresh:
		if is_instance_valid(tray):
			MatCount.bounce(tray.cells.get(i))
		await get_tree().create_timer(0.32).timeout
	block.queue_free()
	if not lines.is_empty():
		var rw := RowReward.make(lines.size(), func(): pass)
		rw.size = app.size
		app.add_child(rw)
		await rw.tree_exited  # until Nice
		app.market_playing = false
		if not is_same(Game.state, run):
			return
		Game.collect_market_rewards()
	else:
		app.market_playing = false
	if opened:
		await get_tree().create_timer(1.6).timeout
		if not is_same(Game.state, run):
			return
		if is_instance_valid(tray) and app.panel_node == tray:  # the tray this opened (not one the player reopened since)
			app.close_panel()
	app.run_flow._maybe_end()


## A Market square made away from the tray (after the run's first): the
## "?" it pays, on Nice; the tray stays shut (the Market button has its "!").
func _market_reward(n: int) -> void:
	app.market_playing = true
	var rw := RowReward.make(n, func(): pass)
	rw.size = app.size
	app.add_child(rw)
	await rw.tree_exited  # until Nice
	app.market_playing = false
	Game.collect_market_rewards()
	app.run_flow._maybe_end()
