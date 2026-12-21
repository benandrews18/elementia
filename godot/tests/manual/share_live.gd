## By hand only (needs the internet): History's Share over the paused title screen, a run uploaded for a code.
##   G --headless --path godot --quit-after 3000 res://tests/manual/share_live.tscn
## The run it leaves: delete with `npx wrangler kv key delete --binding GHOSTS --remote run:CODE` in ghost_server/.
extends Node


func _ready() -> void:
	Progress.autosave = false
	var app: App = load("res://ui/app.tscn").instantiate()
	add_child(app)
	await get_tree().process_frame
	Progress.history = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/trophies_history.json")).history
	app.show_welcome()
	HistoryWindow.show_on(app)
	print("share_live: paused %s" % get_tree().paused)
	var w := GhostCode.share_runs(app, [Progress.history[0]])
	for i in 100:
		await get_tree().create_timer(0.1).timeout
		if not w._busy:
			break
	print("share_live: %s code %s, line %s" % ["PASS" if Progress.history[0].get("code", "").length() == 6 else "FAIL", Progress.history[0].get("code"), w._line.text])
	get_tree().quit()
