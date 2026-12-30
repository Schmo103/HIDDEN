@tool
class_name MapTool
extends RefCounted
## Base of the tools. Only one is in use at a time, and it gets the mouse and the keys of the 3D view.

var session: MapSession


func _init(in_session: MapSession) -> void:
	session = in_session


## One or two short lines that say what the mouse and keys do now.
func hint() -> String:
	return ""


func enter() -> void:
	pass


func exit() -> void:
	pass


## The mouse moved, with or without the button held.
func moved(_pointer: MapPointer) -> void:
	pass


func pressed(_pointer: MapPointer) -> void:
	pass


## Every frame while the button is held.
func held(_pointer: MapPointer, _delta: float) -> void:
	pass


func released(_pointer: MapPointer) -> void:
	pass


## Returns true when the key means something to this tool.
func key(_keycode: Key) -> bool:
	return false


## Esc was pressed. Returns false when there is nothing to stop, which puts the tool away.
func cancel() -> bool:
	return false


## Things the mouse looks through.
func ignored_nodes() -> Array[Node]:
	var ignored: Array[Node] = []
	if is_instance_valid(session.preview):
		ignored.append(session.preview)
	return ignored
