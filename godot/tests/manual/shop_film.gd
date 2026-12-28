## The Station Shop's changes of screen as film strips: a picture every 50 ms after each tap, side by side.
##   G --path godot --position -20000,-20000 --fixed-fps 60 --disable-vsync --quit-after 20000 res://tests/manual/shop_film.tscn -- --out C:/x/dir
extends Control

const EVERY := 3  # frames between two pictures
const PICS := 14
const W := 180

var app: App
var out := ""


func _ready() -> void:
	Progress.autosave = false
	ItemCard.shine = false
	OS.low_processor_usage_mode = false
	get_window().size = Vector2i(390, 844)
	out = load("res://tests/shots/shot.gd")._args().out
	Game.load_snapshot(JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/station_visit7.json")))
	var screen: Control = load("res://tests/shots/shot_states.gd").new()
	screen.state = "draft_shop"
	add_child(screen)
	screen.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	await _wait(90)
	app = App.current
	var s := Game.state
	s.elements = {"organic": 9.0, "reactive": 9.0, "earth": 9.0, "metal": 9.0}
	s.checkLog.append({"v": s.visits, "q": 500.0})  # Continue counts the last challenge on the map
	for n in ["Glass", "Furnace", "Clock", "Tree", "Water"]:
		if not s.items.has(n):
			s.items.append(n)
	_mat()._redraw()
	await _wait(40)
	var badge: String = s.draft.shop.badges[0]
	await _film("01_badge_tapped", _tap.bind("shop:badge:" + badge))
	await _film("02_badges_back", _tap.bind("shop:back"))
	await _film("03_badge_again", _tap.bind("shop:badge:" + badge))
	await _film("04_badge_bought", app.on_hub.bind("home"), 26)
	var pack: String = s.draft.opts[0].name
	await _film("05_pack_picked", _tap.bind("choice:" + pack), 5)
	await _film("06_pack_opened", func():
		app.on_hub("home")
		await _pay(), 22)
	var takes: Array = s.draft.opts.filter(func(n): return Draft.can_take(s, n))
	await _film("07_card_picked", _tap.bind("choice:" + takes[0]), 6)
	await _film("08_card_taken", app.on_hub.bind("home"), 26)
	await _film("09_sell_open", _tap.bind("shop:sell"))
	_mat().draft.pick_sale(MatChoice.deck_cards().filter(func(c): return not Mat.is_capstone(c))[0].name)
	await _wait(5)
	await _film("10_sold", app.on_hub.bind("home"), 46)
	await _film("11_craft_open", _tap.bind("shop:craft"))
	await _film("12_crafted", func():
		app.on_hub("home")
		await _pay(), 20)
	await _film("13_craft_back", _tap.bind("shop:back"))
	var part: String = s.draft.shop.shelf.filter(func(n): return n != "")[0]
	await _film("14_part_picked", _tap.bind("choice:" + part), 6)
	await _film("15_part_bought", func():
		app.on_hub("home")
		await _pay(), 18)
	await _film("16_continue", app.on_hub.bind("market"), 26)
	get_tree().quit()


func _mat() -> DisplayMatScreen:
	return app.panel_node


func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _tap(cmp: String) -> void:
	var of: Array = App.current.find_children("*", "Control", true, false).filter(func(n): return n.get_meta("cmp", "") == cmp and not n.is_queued_for_deletion())
	if of.is_empty():
		print("not there: ", cmp)
		return
	var c: Control = of[0]
	Tap._down = null
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	c.gui_input.emit(ev)


## A price of any colour: its window, paid.
func _pay() -> void:
	await _wait(2)
	for d in app.get_children():
		if d is CapConfirm and not d.is_queued_for_deletion():
			d.pressed.emit("Activate")


func _film(title: String, act: Callable, pics := PICS) -> void:
	print("%s  phase %s" % [title, Draft.phase(Game.state)])
	var strip := Image.create(pics * (W + 4), int(W * 844 / 390.0), false, Image.FORMAT_RGB8)
	act.call()
	for i in pics:
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(W, strip.get_height(), Image.INTERPOLATE_BILINEAR)
		strip.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(i * (W + 4), 0))
		await _wait(EVERY)
	strip.save_png(out.path_join(title + ".png"))
	await _wait(60)
