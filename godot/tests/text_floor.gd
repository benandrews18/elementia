## The minimum text size (step 20d, the user 2026-11-26: 11 px; 12 was the first ask,
## then 11): every visible text drawn smaller than MIN on screen (its font
## size times its scale, so a shrunk card counts) -> "size  text  path".
extends RefCounted

const MIN := 11.0


static func small(root: Node) -> Array:
	var out := []
	_walk(root, out)
	return out


static func _walk(n: Node, out: Array) -> void:
	if n is CanvasItem and not n.visible:
		return
	if (n is Label or n is RichTextLabel or n is Button or n is LineEdit) and n.get("text") and n.is_visible_in_tree() and n.modulate.a > 0.05:
		var key := "normal_font_size" if n is RichTextLabel else "font_size"
		var px: float = n.get_theme_font_size(key) * absf(n.get_global_transform_with_canvas().get_scale().y)
		var r: Rect2 = n.get_global_rect()
		if px < MIN - 0.25 and r.size.x > 0 and r.end.y > 0 and r.position.y < 844 and r.end.x > 0 and r.position.x < 390:
			out.append("%.1f  %s  %s" % [px, String(n.text).replace("\n", " ").left(30), n.get_path()])
	for c in n.get_children():
		_walk(c, out)


## The UI rules a script can see (CLAUDE.md "UI rules", 2026-12-18), for a
## report, not a failure: "emoji  text  path" (a character the font lacks,
## drawn by the phone's own font: an emoji or symbol, not the game's image) and "no_x  title  path" (a parchment window with no ✕).
static func lint(root: Node) -> Array:
	var out := []
	_lint(root, out)
	return out


static func _lint(n: Node, out: Array) -> void:
	if n is CanvasItem and not n.visible:
		return
	if (n is Label or n is RichTextLabel or n is Button) and n.get("text") and n.is_visible_in_tree():
		var f: Font = n.get_theme_font("normal_font" if n is RichTextLabel else "font")
		for ch in String(n.text):
			var u := ch.unicode_at(0)
			if u >= 0x2190 and u != 0xFE0F and u != 0x200D and not (f and f.has_char(u)):
				out.append("emoji  %s  %s" % [String(n.text).replace("\n", " ").left(30), n.get_path()])
				break
	if n.scene_file_path.ends_with("parchment_window.tscn") and n.get_parent():
		var x: Node = n.get_parent().find_child("Close", true, false)
		if x == null or not (x as CanvasItem).is_visible_in_tree():
			out.append("no_x  %s  %s" % [n.get("title"), n.get_path()])
	for c in n.get_children():
		_lint(c, out)
