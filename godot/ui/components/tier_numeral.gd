## A pack's tier as a serifed Roman numeral, drawn (the user, 2026-12-10:
## Nunito's I is a plain bar): bars across its top and foot, stems between;
## IV's V in strokes.
class_name TierNumeral
extends Control

var tier := 1
var color := Color.WHITE
var shadow := false  # a black copy under it, as the titles' text has


static func make(t: int, h: float, c: Color, shade := false) -> TierNumeral:
	var n := TierNumeral.new()
	n.tier = t
	n.color = c
	n.shadow = shade
	n.mouse_filter = MOUSE_FILTER_IGNORE
	n.custom_minimum_size = Vector2(h * [0.5, 0.8, 1.1, 1.2][clampi(t, 1, 4) - 1], h)
	n.size = n.custom_minimum_size
	return n


## A title with the numeral in it: `l` keeps its place and look, its words
## either side of the numeral (before, after).
static func in_title(l: Label, before: String, t: int, after: String) -> void:
	for c in l.get_children():
		c.free()
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 0)
	row.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	row.mouse_filter = MOUSE_FILTER_IGNORE
	var px := l.get_theme_font_size("font_size")
	for w in [before + " ", after]:
		var part: Label = l.duplicate(0)
		part.text = w
		part.set_anchors_preset(PRESET_TOP_LEFT)
		part.size_flags_vertical = SIZE_SHRINK_CENTER
		row.add_child(part)
	var num := make(t, px * 0.72, l.get_theme_color("font_color"), l.get_theme_color("font_shadow_color").a > 0)
	num.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(num)
	row.move_child(num, 1)
	if after != "" and not after.begins_with("!"):
		(row.get_child(2) as Label).text = " " + after
	l.text = ""
	l.add_child(row)


func _draw() -> void:
	if shadow:
		_glyph(Vector2(0, maxf(2, size.y * 0.1)), Color.BLACK)
	_glyph(Vector2.ZERO, color)


func _glyph(at: Vector2, c: Color) -> void:
	var h := size.y
	var w := size.x
	var stem := h * 0.17
	var bar := h * 0.13
	var stems := mini(tier, 3) if tier < 4 else 1
	if tier == 4:  # I, then V
		draw_rect(Rect2(at + Vector2(0, 0), Vector2(h * 0.46, bar)), c)
		draw_rect(Rect2(at + Vector2(h * 0.46 * 0.5 - stem / 2, 0), Vector2(stem, h)), c)
		draw_rect(Rect2(at + Vector2(0, h - bar), Vector2(h * 0.46, bar)), c)
		var v0 := h * 0.5
		var vw := w - v0
		draw_rect(Rect2(at + Vector2(v0, 0), Vector2(vw * 0.42, bar)), c)
		draw_rect(Rect2(at + Vector2(v0 + vw * 0.62, 0), Vector2(vw * 0.38, bar)), c)
		var tip := at + Vector2(v0 + vw * 0.52, h)
		draw_colored_polygon(PackedVector2Array([at + Vector2(v0 + vw * 0.08, 0), at + Vector2(v0 + vw * 0.08 + stem * 1.1, 0), tip + Vector2(stem * 0.35, 0), tip - Vector2(stem * 0.35, 0)]), c)
		draw_colored_polygon(PackedVector2Array([at + Vector2(v0 + vw * 0.86, 0), at + Vector2(v0 + vw * 0.86 + stem * 0.6, 0), tip + Vector2(stem * 0.2, 0), tip]), c)
		return
	draw_rect(Rect2(at, Vector2(w, bar)), c)  # the serifs: one bar across the top, one across the foot
	draw_rect(Rect2(at + Vector2(0, h - bar), Vector2(w, bar)), c)
	var gap := (w - h * 0.12 * 2 - stems * stem) / maxf(1, stems - 1) if stems > 1 else 0.0
	var x0 := h * 0.12 if stems > 1 else (w - stem) / 2
	for i in stems:
		draw_rect(Rect2(at + Vector2(x0 + i * (stem + gap), 0), Vector2(stem, h)), c)
