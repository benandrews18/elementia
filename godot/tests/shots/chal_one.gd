## One challenge's window over a dark screen, for its picture (the challenge windows' review, 2026-12-19):
##   shot.tscn -- --save <a mat save> --screen res://tests/shots/chal_one.gd --chal drought --out x.png
extends Control


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var list := OS.get_cmdline_user_args()
	var id: String = list[list.find("--chal") + 1]
	var bg := ColorRect.new()
	bg.color = Color("#0e2430")
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bg)
	await get_tree().process_frame
	var s := Game.state
	var p = null
	match id:
		"stationWeek", "closedStation", "trendShift": p = "The Ocean"
		"suitSet", "drought": p = "organic"
		"doubleDrought": p = "organic|metal"
	if Orders.is_rule({"id": id}):
		p = Orders.home(id)
	s.order = {"id": id, "p": p, "round": int(s.get("visits", 9)), "of": "earth|metal" if id == "keepOffGrass" else "metal"}
	OrderInfo.open(self)
