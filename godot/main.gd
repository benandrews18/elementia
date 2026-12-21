## Startup: the app with the player's saved run under the title screen
## (every launch opens on it, like the HTML game; Play -> Continue / New
## Game). On a phone the app sits inside the safe area (clear of the notch
## and the gesture bar), the strips around it in dark wood.
extends Control

@onready var _app: App = $App


func _enter_tree() -> void:  # before the App's _ready
	if OS.get_cmdline_user_args().has("--fixed"):  # tools/view.py's window
		var px := get_window().size
		get_window().unresizable = true
		get_window().size = px  # the new border had grown it
		get_window().move_to_center()
	# A desktop browser (the user, 2026-11-27): the phone's shape, scaled to
	# the window's height, wood bars at the sides, never stretched wide.
	# Phones and tablets (touch) fill their screen as before.
	if OS.has_feature("web") and not DisplayServer.is_touchscreen_available():
		get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
		RenderingServer.set_default_clear_color(Color("#1a120b"))
	Progress.load_all()


func _ready() -> void:
	_fit_safe_area()
	get_viewport().size_changed.connect(_fit_safe_area)
	_app.show_welcome()  # at once: the saved run waits under it (App.hold_run)
	_warm_up()


## The biggest screens and every item picture loaded behind the title screen,
## a few a frame: loading them made each screen's first opening a stutter.
func _warm_up() -> void:
	var ahead := Staged.new()
	ahead.process_mode = PROCESS_MODE_ALWAYS  # the title screen pauses the run
	add_child(ahead)
	for path in [ItemCard.SCENE, RefRow.SCENE, ItemsScreen.SCENE, DisplayMatScreen.SCENE, StationScreen.SCENE, MapScreen.SCENE, CardPop.SCENE, DraftBoard.SCENE, RollPopup.SCENE]:
		ahead.add(Tok.warm.bind(path))
	for key in Data.icons:
		ahead.add(Data.icon.bind(key))


func _fit_safe_area() -> void:
	var w := get_window()
	var inset := safe_insets(DisplayServer.get_display_safe_area(), w.position, w.size, get_viewport_rect().size)
	_app.offset_top = inset.x
	_app.offset_bottom = -inset.y


## How far the top and bottom bars must move in (design pixels): the parts
## of the window outside the screen's safe area (a notch, a gesture bar).
## Desktop and web: the whole window is safe, so (0, 0).
static func safe_insets(safe: Rect2i, win_pos: Vector2i, win_size: Vector2i, view: Vector2) -> Vector2:
	if safe.size.y <= 0 or win_size.y <= 0:
		return Vector2.ZERO
	var k := view.y / win_size.y  # window pixels -> design pixels
	var top := maxi(0, safe.position.y - win_pos.y)
	var bottom := maxi(0, (win_pos.y + win_size.y) - safe.end.y)
	return Vector2(top, bottom) * k
