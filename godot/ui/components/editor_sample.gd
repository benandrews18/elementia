## Shows a scene in the Godot editor only: what the game puts there itself,
## to see a screen as it looks. Never in the game, never saved with the scene.
@tool
extends Control

@export var sample: PackedScene


func _ready() -> void:
	if Engine.is_editor_hint():
		add_child(sample.instantiate())
	else:
		queue_free()
