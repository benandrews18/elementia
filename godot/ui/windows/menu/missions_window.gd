## The missions (core/missions.gd): a row each with its goal and stars; a tap
## starts it. Those still to come are locked; closing it goes back to the
## mode pick. The layout is ui/windows/menu/missions_window.tscn.
class_name MissionsWindow
extends ParchDialog

const SCENE := "res://ui/windows/menu/missions_window.tscn"
const INK := Color("#3b2412")
const INK2 := Color("#5e4026")

@export var top_room := 40.0  # kept free above the window when the list is long


static func show_on(on: App) -> MissionsWindow:
	var w := ParchDialog.open(on, SCENE) as MissionsWindow
	w.closed.connect(func(): ModePick.ask(on, on.run_flow.mode_picked))
	return w


func _ready() -> void:
	var can := Progress.open_missions()
	for m in Progress.missions():
		$Window/Content/Scroll/Rows.add_child(_row(m, can.has(m)))
	super()


func _row(m: Dictionary, can: bool) -> Control:
	var row := PanelContainer.new()
	var sb := Tok.box(Color("#fffaf0"), 12, 2, Color("#8a6a48"))
	sb.set_content_margin_all(10)
	row.add_theme_stylebox_override("panel", sb)
	row.set_meta("cmp", "mission:" + m.id)
	row.modulate.a = 1.0 if can else 0.5
	var line := HBoxContainer.new()
	row.add_child(line)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 2)
	line.add_child(text)
	text.add_child(Tok.label(m.name, 17, INK, 900))
	var goal := RichTextLabel.new()
	goal.bbcode_enabled = true
	goal.fit_content = true
	goal.scroll_active = false
	goal.add_theme_font_override("normal_font", Tok.font(700))
	goal.add_theme_font_size_override("normal_font_size", 14)
	goal.add_theme_color_override("default_color", INK2)
	goal.text = ParchDialog.emojify("%s in %d turns" % [Missions.goal(m), Missions.limit(m)], 18)
	text.add_child(goal)
	var n := Progress.mission_stars(m.id)
	if can:
		for i in 3:
			var st := Tok.star(Color("#f5b400") if i < n else Color("#dccba8"), 20)
			st.size_flags_vertical = SIZE_SHRINK_CENTER
			line.add_child(st)
	else:
		var lock := Tok.icon("🔒", 24)
		lock.size_flags_vertical = SIZE_SHRINK_CENTER
		line.add_child(lock)
	Juice._ignore_mouse(row)
	row.mouse_filter = MOUSE_FILTER_PASS  # drags scroll the list
	if can:
		row.gui_input.connect(func(ev): if Tap.tap(ev): _pick(m.id))
	return row


func _pick(id: String) -> void:
	queue_free()  # not close(): that goes back to the mode pick
	App.current.run_flow.start_mission(id)


## The list takes what's left of the screen above the hub, and scrolls.
func _layout() -> void:
	var scroll: ScrollContainer = $Window/Content/Scroll
	var room: float = size.y - top_room - HubBar.H - $Window/Content.position.y - bottom_pad
	scroll.custom_minimum_size.y = minf($Window/Content/Scroll/Rows.get_combined_minimum_size().y, room)
	super()
