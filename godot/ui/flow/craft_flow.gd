## What a craft shows: the elements spent, the new card, a capstone's
## celebration and the items it opens up.
class_name CraftFlow
extends Node

@onready var app: App = get_parent()


## After a craft (autoCardPop(), celebrate()): a capstone gets its card under
## a "Capstone complete!" banner with confetti, then the items it unlocks;
## anything else a small card that pops up and flies into the Inventory.
func _on_crafted(name: String) -> void:
	if Game.ctx.get("comboLab") or not is_inside_tree():
		return
	Juice.buzz()
	# flyIngredientsAndReveal(): the elements spent (the recipe's, not its
	# catalysts, and the suit cost paid) rise onto the new card and pop, the
	# card waiting for them; the kept items peek up from behind the hub.
	var e: Dictionary = Catalog.entry(name)
	var spent := []
	for r in e.reqs:
		if r.kind == "element" and not r.catalyst:
			spent.append(r.name)
	for sym in Game.last_tax:
		for k in int(Game.last_tax[sym]):
			spent.append(sym)
	var pop_at := Juice.spend_pop_at(spent.size())
	if e.tier == "CAPSTONE":
		_celebrate(name)
	else:
		_craft_peek(name, maxf(0.5, pop_at + (Juice.cfg.spend_pop if pop_at > 0 else 0.0)))
	var centre := app.size / 2 - Vector2(0, HubBar.H / 2)
	Juice.craft_spend(app, spent, centre)
	var broken: Array = Game.ctx.get("broken", []) if Game.state.get("mode") == "hard" else []
	var kept: Array = Catalog.needs_of(e.reqs).items.map(func(r): return r.name).filter(func(n): return not broken.has(n))
	var down := Juice.craft_keep(app, kept, app.hub, pop_at)
	var after := maxf(0.5, pop_at + Juice.cfg.spend_pop) + 0.45  # the new card has flown into the Inventory
	for i in broken.size():  # Hard Mode: a part used up breaks in the middle of the screen
		Juice.shatter(app, broken[i], app.hub, after + i * 1.0)
	if down > 0:
		app.hub.create_tween().tween_interval(down).finished.connect(app.hub.punch.bind("inv"))


## The small card: pops in at the middle, a moment's look, then flies into
## the Inventory button (which bounces). A tap first opens the full card.
func _craft_peek(name: String, wait := 0.5) -> void:
	var k := Tok.up(1.5)
	var card := ItemCard.make(name, {"k": k})
	card.size = Vector2(110, 110 * 1.4) * k
	card.pivot_offset = card.size / 2
	card.position = (app.size - card.size) / 2 - Vector2(0, HubBar.H / 2)
	card.scale = Vector2(0.6, 0.6)
	card.modulate.a = 0.0
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.set_meta("peek", true)
	app.add_child(card)
	var to := app.hub.button_center("inv") - card.size / 2
	var tw := card.create_tween()
	tw.tween_property(card, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(card, "modulate:a", 1.0, 0.12)
	var pop := maxf(0.0, wait - Juice.cfg.spend_pop) if wait > 0.5 else 0.0  # as the spent elements pop, or at once
	card.create_tween().tween_callback(Sfx.play.bind("craft")).set_delay(pop)
	tw.tween_interval(wait)  # the spent elements pop on it first
	tw.tween_callback(func(): card.mouse_filter = Control.MOUSE_FILTER_IGNORE)
	tw.tween_property(card, "position", to, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(card, "scale", Vector2(0.15, 0.15), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(card, "modulate:a", 0.4, 0.45)
	tw.tween_callback(func():
		card.queue_free()
		Sfx.play("plink")
		app.hub.punch("inv"))
	card.gui_input.connect(func(ev): if Tap.tap(ev) and card.mouse_filter == Control.MOUSE_FILTER_STOP:
		tw.kill()
		card.queue_free()
		app.show_card(name))


## celebrate(): the capstone's card, "Capstone complete!" and how many of the
## eight, confetti; once it's closed, the items it opened up.
func _celebrate(name: String) -> CardPop:
	var tiers: Dictionary = Data.t("ITEM_TIER")
	var caps: Array = tiers.keys().filter(func(n): return tiers[n] == "CAPSTONE")
	var p := CardPop.open(app, name)
	p.show_celebration(caps.filter(func(n): return Catalog.owns(Game.state, n)).size(), caps.size())
	Sfx.play("fanfare")
	_confetti()
	p.tree_exited.connect(func(): if is_inside_tree(): _unlock_reveal(name))
	return p


## queueUnlockReveal(): "New Items Unlocked!" once the screen is clear; not in Draft & Craft (the user, 2026-12-13).
func _unlock_reveal(cap: String) -> void:
	var unlocked: Dictionary = Data.t("UNLOCKED_BY")
	var names: Array = unlocked.keys().filter(func(n): return unlocked[n] == cap)
	names = names.filter(func(n): return not Catalog.hidden(Game.state, n))
	if names.is_empty() or Game.state.get("ended") or Draft.on(Game.state):
		return
	var s := Game.state
	while app.window_open() or app.market_playing or (app.panel_node is DisplayMatScreen and app.panel_node.playing):
		await get_tree().create_timer(0.4).timeout
		if not is_inside_tree() or not is_same(Game.state, s):
			return
	if not Catalog.owns(Game.state, cap):  # that run's over
		return
	UnlockReveal.show_on(app, cap, names)


## fireConfetti(): 70 bits of coloured paper falling and spinning.
func _confetti() -> void:
	var colors := ["#2e9e5b", "#d9432b", "#b7791f", "#3b7fc4", "#a16a34", "#e2b25a"]
	for i in 70:
		var p := Panel.new()
		var round_bit := randf() < 0.35
		p.add_theme_stylebox_override("panel", Tok.box(Color(colors[randi() % colors.size()]), 5 if round_bit else 0))
		p.size = Vector2(9, 9) if round_bit else Vector2(8, 14)
		p.pivot_offset = p.size / 2
		p.position = Vector2(randf() * app.size.x, -app.size.y * (0.12 + randf() * 0.2))
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.set_meta("fx", true)
		app.add_child(p)
		var t := 1.9 + randf() * 1.6
		var tw := p.create_tween()
		tw.tween_interval(randf() * 0.5)
		tw.tween_property(p, "position:y", app.size.y * 1.05, t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(p, "rotation_degrees", randf_range(-540, 540), t)
		tw.tween_callback(p.queue_free)


## A Craft tap: crafts at once, or, for an item with a suit cost, opens the
## balloon to choose which elements pay it (pointing at the button).
func craft_tap(name: String, button: Rect2) -> void:
	if Draft.on(Game.state):  # nothing crafted there (no shops)
		return
	if Game.suit_cost_need(name).is_empty():
		Game.craft(name)
		return
	var b := SuitSpend.make()
	b.item = name
	b.anchor = app.local_rect(button)
	b.size = app.size
	app.add_child(b)
