## One-off: every capstone's ability boxes hold their text (the user, 2026-12-20).
extends Node

func _ready() -> void:
	await get_tree().process_frame
	var root := Control.new()
	root.size = Vector2(390, 844)
	add_child(root)
	var bad := []
	for cap in Data.t("DRAFT_CAPS").keys():
		for kind in ["always", "button", "goal"]:
			var p: Control = Ability._goal_box(cap, 250.0) if kind == "goal" else Ability._box_one(cap, kind, 250.0)
			root.add_child(p)
			await get_tree().process_frame
			await get_tree().process_frame
			for r in p.find_children("*", "RichTextLabel", true, false):
				var bottom: float = r.position.y + r.get_content_height()
				if bottom > p.size.y - 4:
					bad.append("%s %s" % [cap, kind])
			p.queue_free()
	print("ability_fit: ", "PASS" if bad.is_empty() else "FAIL " + str(bad))
	get_tree().quit()
