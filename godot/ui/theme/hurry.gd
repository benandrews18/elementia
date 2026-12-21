## A long show (the Lock-In count, the doors, the dice, a galactic reveal) that
## a tap hurries: everything runs FAST times as quick until the show ends, so
## nothing in it is skipped. Hurry.on(show) as it starts; it ends with that
## node, or free it sooner. Settings opened over it: back to normal speed.
class_name Hurry
extends Node

const FAST := 5.0
static var _by: Hurry  # the one that sped things up (one at a time)


static func on(show: Node) -> Hurry:
	var h := Hurry.new()
	show.add_child(h)
	return h


func _input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed and _by == null:
		_by = self
		Engine.time_scale *= FAST


func _notification(what: int) -> void:
	if what in [NOTIFICATION_PAUSED, NOTIFICATION_EXIT_TREE] and _by == self:
		_by = null
		Engine.time_scale /= FAST
