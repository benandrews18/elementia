## Work spread over the next frames, a few ms in each, in the order it was
## added: the rows of a long list past the first screenful, pictures loaded
## ahead. A child of what it fills, so it stops when that goes.
class_name Staged
extends Node

const MS := 5.0  # a frame's share

var _steps: Array[Callable] = []
var _at := 0


func add(step: Callable) -> void:
	_steps.append(step)
	set_process(true)


func clear() -> void:
	_steps.clear()
	_at = 0


func busy() -> bool:
	return _at < _steps.size()


## All of it now (something needs the rest).
func flush() -> void:
	_run(INF)


func _process(_d: float) -> void:
	_run(MS)


func _run(ms: float) -> void:
	var from := Time.get_ticks_usec()
	while busy() and (Time.get_ticks_usec() - from) / 1000.0 < ms:
		_at += 1
		_steps[_at - 1].call()
	if not busy():
		clear()
		set_process(false)
