class_name HoldBar
extends ProgressBar
## Fills up while a key is held down for something that takes a while. One thing at a time.

signal started(sound: SoundDef)
signal stopped

var _seconds := 0.0
var _held_seconds := 0.0
var _on_done := Callable()


func _ready() -> void:
	hide()


func _process(delta: float) -> void:
	if _on_done.is_null():
		return
	_held_seconds += delta
	value = _held_seconds / _seconds
	if _held_seconds >= _seconds:
		var on_done := _on_done
		stop(on_done)
		on_done.call()


## Calls `on_done` once this many seconds have passed, or at once for 0.
## `sound` is what the work sounds like meanwhile.
func start(seconds: float, on_done: Callable, sound: SoundDef = null) -> void:
	if seconds <= 0.0:
		on_done.call()
		return
	_seconds = seconds
	_on_done = on_done
	_held_seconds = 0.0
	value = 0.0
	show()
	started.emit(sound)


## Gives up on what start() was asked to do. Leaves it alone when it is busy with something else.
func stop(on_done: Callable) -> void:
	if _on_done == on_done:
		_on_done = Callable()
		hide()
		stopped.emit()


func is_busy() -> bool:
	return visible
