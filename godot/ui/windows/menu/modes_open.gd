## "New Game Modes!": told once, when they open (Progress.modes_open(), shown by
## RunFlow._modes_news()): the modes New Game now offers, a picture and a name each.
## The layout is ui/windows/menu/modes_open.tscn.
class_name ModesOpen
extends ParchDialog

const SCENE := "res://ui/windows/menu/modes_open.tscn"


static func show_on(on: Control) -> ModesOpen:
	return ParchDialog.open(on, SCENE) as ModesOpen


func _ready() -> void:
	Progress.modes_seen()
	var i := 0
	for m in ModePick.MODES:
		if m[0] == "classic":
			continue
		var box := VBoxContainer.new()
		box.size_flags_horizontal = SIZE_EXPAND_FILL
		box.mouse_filter = MOUSE_FILTER_IGNORE
		var pic := Tok.icon(m[1], 52)
		pic.size_flags_horizontal = SIZE_SHRINK_CENTER
		box.add_child(pic)
		var l := Tok.label(m[2], 15, Tok.PARCH_TEXT, 800)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(l)
		$Window/Content/Modes.add_child(box)
		if Juice.on():  # they pop on one after another
			pic.pivot_offset = Vector2(26, 26)
			pic.scale = Vector2.ZERO
			pic.create_tween().tween_property(pic, "scale", Vector2.ONE, 0.35).set_delay(0.2 + i * 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		i += 1
	super()
	Sfx.play("chime")
