## The Quark Meter along the top of every screen once the mat has been
## checked (#quarkTopBar, topbar.css): the hub's wood, mirrored, with a brass
## bottom edge, holding the meter line for the current mat; Settings' gear sits at its right end.
class_name QuarkTopBar
extends Control

const H := 46.0
const SCENE := "res://ui/components/quark_top_bar.tscn"  # its wood (HubWood, flipped)


static func make() -> QuarkTopBar:
	return Tok.make(SCENE)


func _ready() -> void:
	var qm := QuarkMeter.new()
	qm.position = Vector2(14, 8)
	qm.size = Vector2(size.x - 14 - 8 - StationScreen.GEAR_ROOM, qm.custom_minimum_size.y)
	add_child(qm)
	for c in qm.get_children():  # measured apart from the drawer's own meter
		if c.has_meta("cmp"):
			c.set_meta("cmp", "qtop:" + c.get_meta("cmp"))
	var m := Game.meter()  # between checks: the check's own score
	qm.show_score(m[0], m[1])
