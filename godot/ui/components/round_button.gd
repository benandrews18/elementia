## A round button like the hub's middle one, a little smaller (the user,
## 2026-12-10): a glossy ball in the clock rim, its word on it. Sits on the
## middle of a window's bottom edge (Nice, Open, Skip and Gather, Take).
class_name RoundButton
extends Button

const D := 78.0  # the hub's Home is 96

var color := Color("#1f7a45"):
	set(c):
		color = c
		_paint()


static func make(word: String, c := Color("#1f7a45"), d := D) -> RoundButton:
	var b := RoundButton.new()
	b.text = word
	b.color = c
	b.size = Vector2(d, d)
	b._fit()
	return b


func _init() -> void:
	flat = true
	focus_mode = FOCUS_NONE
	clip_text = false
	add_theme_font_size_override("font_size", 15)
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		add_theme_color_override(st, Color.WHITE)
	add_theme_color_override("font_outline_color", Color.BLACK)
	add_theme_constant_override("outline_size", 5)
	var ball := ColorRect.new()
	ball.name = "Ball"
	ball.material = ShaderMaterial.new()
	ball.material.shader = preload("res://ui/theme/ball.gdshader")
	var rim := TextureRect.new()
	rim.name = "Rim"
	rim.texture = preload("res://assets/ui/clock_rim.webp")
	rim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	for n in [ball, rim]:
		n.mouse_filter = MOUSE_FILTER_IGNORE
		n.show_behind_parent = true
		add_child(n)
	resized.connect(_fit)
	_paint()


func _ready() -> void:
	_fit()  # placed in a scene, its size came before resized was connected


func _fit() -> void:
	$Ball.size = size
	$Rim.position = Vector2(-5, -5) * size.x / 96
	$Rim.size = size - 2 * $Rim.position
	pivot_offset = size / 2


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAW and has_node("Ball"):
		_paint()


func _paint() -> void:
	if not has_node("Ball"):
		return
	var c := Color("#5d6662") if disabled else color  # faded till something's picked (the user, 2026-12-10)
	modulate.a = 0.6 if disabled else 1.0
	var m: ShaderMaterial = $Ball.material
	m.set_shader_parameter("light", c.lerp(Color.WHITE, 0.45))
	m.set_shader_parameter("base", c)
	m.set_shader_parameter("dark", c.lerp(Color.BLACK, 0.25))
