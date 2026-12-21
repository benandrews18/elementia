## By hand only (needs the internet; not in check.py): a ghost sent to the ghost service and
## fetched back by its code.  G --headless --path godot --quit-after 3000 res://tests/manual/ghost_live.tscn
## The ghost it leaves: delete with `npx wrangler kv key delete --binding GHOSTS --remote CODE` in ghost_server/.
extends Node

var _code := ""
var _ok := false


func _ready() -> void:
	var g := {"nick": "Brave Otter", "cap": "Coral Reef", "seed": 42, "v": DraftRace.FORMAT, "stations": [1], "deck": ["Glass"], "rounds": [{"m": ["Glass"], "q": 12.0}]}
	GhostCodes.upload(self, g, _sent)


func _sent(code: String) -> void:
	_code = code
	print("ghost_live: code %s" % code)
	if code.length() != GhostCodes.LENGTH:
		print("ghost_live: FAIL upload")
		return
	GhostCodes.download(self, code, _back)


func _back(back: Dictionary, reached: bool) -> void:
	_ok = reached and back.get("nick") == "Brave Otter" and back.get("seed") == 42 and back.rounds[0].m == ["Glass"] and back.code == _code
	GhostCodes.download(self, "ZZZZZZ", _none)


func _none(none: Dictionary, reached: bool) -> void:
	print("ghost_live: %s" % ("PASS" if _ok and none.is_empty() and reached else "FAIL"))
