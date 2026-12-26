## One-off: every capstone's ability boxes hold their text (the user, 2026-12-20).
extends Node

func _ready() -> void:
	await get_tree().process_frame
	var root := Control.new()
	root.size = Vector2(390, 844)
	add_child(root)
	var bad := []
	var rows := []
	for mode in ["classic", "draft"]:
		for cap in Data.t("DRAFT_CAPS").keys():
			for kind in ["always", "button"] + (["goal"] if mode == "draft" else []):
				rows.append([mode, cap, kind])
	for row in rows:
		var cap: String = row[1]
		var kind: String = row[2]
		if row[0] == "draft" and not Draft.on(Game.state):
			Game.start_draft()
		elif row[0] == "classic":
			Game.state.mode = "classic"
		if kind == "goal" or DraftCaps.kinds(Game.state, cap).has(kind):  # Classic's Robot has one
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
