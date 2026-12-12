## The game's sounds (the user, 2026-12-10), an autoload: Sfx.play("tap").
## What each one is lives in data/sounds.json; the files in assets/sounds/
## (tools/make_sounds.py). One pool of players on the SFX bus, a limiter on
## Master, per-sound cooldowns (twelve bounces aren't twelve clicks) and a
## little random pitch. The Sound switch (Game Rules) mutes it all.
extends Node

const POOL := 16  # a craft's pickups never cut its fanfare short
const STEPS := [0, 2, 4, 7, 9]  # C major pentatonic: a count's notes climb it, Balatro-like

var _table := {}
var _streams := {}
var _last := {}
var _take := {}  # each sound's last file
var _rng := RandomNumberGenerator.new()  # its own: the dice use the global one (Rng)
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_table = JSON.parse_string(FileAccess.get_file_as_string("res://data/sounds.json"))
	_table.erase("_about")
	if AudioServer.get_bus_index("SFX") < 0:
		# Not add_bus(): on the web it puts the new bus before Master, which cuts Master off the speakers (all silent).
		AudioServer.bus_count += 1
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, "SFX")
		AudioServer.set_bus_send(i, "Master")
		AudioServer.set_bus_volume_db(i, 8)  # every sound's loudness at once; sounds.json balances them
		AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())  # never clips, however many at once
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_players.append(p)


func on() -> bool:
	return Progress.prefs.get("sound", true) != false


## Plays a sound; step > 0: that many notes up the scale (the count's beats,
## things landing one after another).
func play(sound: String, step := 0) -> void:
	var d: Dictionary = _table.get(sound, {})
	if d.is_empty() or not on():
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last.get(sound, -9.0)) < float(d.get("cooldown", 0.05)):
		return
	_last[sound] = now
	var p := _players[_next]
	_next = (_next + 1) % POOL
	var n: int = d.files.size()
	var take := _rng.randi() % n
	if n > 1 and take == _take.get(sound, -1):  # never the same one twice running
		take = (take + 1) % n
	_take[sound] = take
	p.stream = _stream(d.files[take])
	if p.stream == null:
		return
	var semis: int = STEPS[step % STEPS.size()] + 12 * (step / STEPS.size())
	var wob: float = d.get("pitch", 0.0)
	p.pitch_scale = pow(2.0, mini(semis, 24) / 12.0) * (1.0 + _rng.randf_range(-wob, wob))
	p.volume_db = float(d.get("db", -10)) + (_rng.randf_range(-1, 1) if wob > 0 else 0.0)
	p.play()


func _stream(f: String) -> AudioStream:
	if not _streams.has(f):
		var path := "res://assets/sounds/%s.wav" % f
		if not ResourceLoader.exists(path):
			path = path.get_basename() + ".ogg"
		_streams[f] = load(path) if ResourceLoader.exists(path) else null
	return _streams[f]
