## Developer chat (debug builds only: App loads it when OS.is_debug_build(); every
## export skips dev/*). F1: the frame is captured, then a small modal window with its
## thumbnail and a note; Send (or Enter) saves <repo>/.devnotes/<time>.png + .json for
## Claude's /devnotes; Esc or the X closes it. The window is exclusive, so no tap or
## key reaches the game while it is open.
extends Node

const KEEP_ERRORS := 20

var _shot: Image
var _win: Window
var _note: LineEdit
var _errors: Array[String] = []
var _lock := Mutex.new()


class _ErrLog extends Logger:  # the recent errors and warnings, for the note
	var chat

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		var kind: String = ["ERROR", "WARNING", "SCRIPT ERROR", "SHADER ERROR"][clampi(error_type, 0, 3)]
		if is_instance_valid(chat):  # its App freed (the screens' batch makes many)
			chat._add_error("%s: %s (%s:%d %s)" % [kind, rationale if rationale != "" else code, file, line, function])

	func _log_message(_message: String, _error: bool) -> void:
		pass


func _ready() -> void:
	var lg := _ErrLog.new()
	lg.chat = self
	OS.add_logger(lg)


func _add_error(line: String) -> void:  # any thread
	_lock.lock()
	_errors.append(line)
	if _errors.size() > KEEP_ERRORS:
		_errors.pop_front()
	_lock.unlock()


func _input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_F1 and _win == null:
		get_viewport().set_input_as_handled()
		_open()


func _open() -> void:
	_shot = get_viewport().get_texture().get_image()  # before the window exists: it isn't in the picture
	_win = Window.new()
	_win.title = "Dev note"
	_win.transient = true
	_win.exclusive = true  # modal: the game gets no input
	_win.wrap_controls = true
	_win.close_requested.connect(_close)
	_win.window_input.connect(func(e: InputEvent) -> void:
		if e.is_action_pressed("ui_cancel"):
			_close())
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	var thumb := TextureRect.new()
	var small := _shot.duplicate() as Image
	var k: float = 240.0 / small.get_height()
	small.resize(maxi(1, int(small.get_width() * k)), 240)
	thumb.texture = ImageTexture.create_from_image(small)
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	box.add_child(thumb)
	_note = LineEdit.new()
	_note.placeholder_text = "What's wrong?"
	_note.custom_minimum_size.x = 320
	_note.text_submitted.connect(func(_t: String) -> void: _send())
	box.add_child(_note)
	var send := Button.new()
	send.text = "Send"
	send.pressed.connect(_send)
	box.add_child(send)
	_win.add_child(box)
	add_child(_win)
	_win.popup_centered()
	_note.grab_focus.call_deferred()


func _close() -> void:
	if _win != null:
		_win.queue_free()
		_win = null


func _send() -> void:
	if _note.text.strip_edges() == "":
		return
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	var dir := ProjectSettings.globalize_path("res://").path_join("../.devnotes").simplify_path()
	DirAccess.make_dir_recursive_absolute(dir)
	var png := dir.path_join(stamp + ".png")
	_shot.save_png(png)
	_lock.lock()
	var errs := _errors.duplicate()
	_lock.unlock()
	var app = App.current
	var st: Dictionary = Game.state
	var note := {
		"note": _note.text.strip_edges(),
		"time": stamp,
		"screenshot": png,
		"screen": app._screen_name if app != null else "",
		"panel": app.panel if app != null else "",
		"mode": str(st.get("mode", "")),
		"turn": st.get("visits"),
		"draft_phase": str(st.get("draft", {}).get("phase", "")) if st.get("draft") is Dictionary else "",
		"errors": errs,
		"status": "new",
		"state": st,  # the whole run: paste {"state": ...} into the Dev Panel's Snapshots to load this moment
	}
	var f := FileAccess.open(dir.path_join(stamp + ".json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(note, "  "))
	f.close()
	_close()
