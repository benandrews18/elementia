## Tutorial Messages: every tip window, to read again; a row
## closes this and shows its window. ✕ goes back to Settings. The layout is
## ui/windows/menu/tutorial_messages.tscn.
class_name TutorialMessages
extends ParchDialog

const SCENE := "res://ui/windows/menu/tutorial_messages.tscn"


func _ready() -> void:
	super()
	pressed.connect(_on_pressed)


func _on_pressed(button: String) -> void:
	var app := App.current
	super.close()
	match button:
		"HowToPlay":  # Quick Rules again, as in Settings
			app.leave_quick_rules()
			app.replay_tutorial()
		"PinTip": PinTip.open(app, func(): pass)
		"BoardChecks": MatRules.show_on(app)
		"Challenges": MatRules.order_tip(app)
		"Unknown": ParchDialog.open(app, UnknownTip.SCENE)
		"Elements": app.show_elements()


## The X: back to Settings.
func close() -> void:
	super()
	SettingsWindow.show_on(App.current)
