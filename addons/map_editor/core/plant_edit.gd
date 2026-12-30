@tool
class_name PlantEdit
extends RefCounted
## One undoable change to the plants of a map. Say which chunks will change, change them, then save.

var _before: Dictionary[PlantLayer, Dictionary] = {}
var _clearings: Dictionary[PlantLayer, PackedVector3Array] = {}


## Remembers chunks as they are now. Call it before changing them. Asking twice does no harm.
func remember(layer: PlantLayer, chunks: Array[Vector2i]) -> void:
	if not _before.has(layer):
		var none: Dictionary[Vector2i, PackedFloat32Array] = {}
		_before[layer] = none
		_clearings[layer] = layer.placements.clearings.duplicate()
	for chunk in chunks:
		if not _before[layer].has(chunk):
			_before[layer][chunk] = (layer.placements.chunks.get(chunk, PackedFloat32Array()) as PackedFloat32Array).duplicate()


## Adds the change to the open undo step of the session.
func add_to(undo: EditorUndoRedoManager) -> void:
	for layer in _before:
		var after: Dictionary[Vector2i, PackedFloat32Array] = {}
		for chunk: Vector2i in _before[layer]:
			after[chunk] = (layer.placements.chunks.get(chunk, PackedFloat32Array()) as PackedFloat32Array).duplicate()
		undo.add_do_method(layer, &"set_chunks", after, layer.placements.clearings.duplicate())
		undo.add_undo_method(layer, &"set_chunks", _before[layer], _clearings[layer])


func is_empty() -> bool:
	return _before.is_empty()
