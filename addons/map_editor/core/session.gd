@tool
class_name MapSession
extends Node
## What the dock and all tools share: the open scene, the chosen tool, undo, and the preview.

signal scene_opened
signal tool_changed(tool: MapTool)
signal hint_changed(text: String)

const PLANTS_FOLDER := "plants"

var root: Node3D
## The open scene as a map, or null when something else is open, such as a single building.
var map: GameMap
var tool: MapTool
var undo: EditorUndoRedoManager
var picker := ScenePicker.new()
var preview: MapPreview
var land_editor: LandEditor

var _is_pressed := false
var _hidden: Array[Node3D] = []
var _pointer := MapPointer.new()
var _boxes: Dictionary[Node3D, AABB] = {}
var _boxes_version := 0


func setup(undo_manager: EditorUndoRedoManager) -> void:
	undo = undo_manager
	land_editor = LandEditor.new()
	land_editor.session = self
	add_child(land_editor)


func _process(delta: float) -> void:
	if tool and _is_pressed:
		tool.held(_pointer, delta)


func _exit_tree() -> void:
	_remove_preview()


func open_scene(scene_root: Node) -> void:
	choose_tool(null)
	_remove_preview()
	picker.forget()
	PieceEnds.forget()
	_boxes.clear()
	root = scene_root as Node3D
	map = scene_root as GameMap
	if map:
		land_editor.connect_land(map.land)
	scene_opened.emit()


func choose_tool(next: MapTool) -> void:
	if tool:
		tool.exit()
	_is_pressed = false
	show_hidden()
	if is_instance_valid(preview):
		preview.clear()
	tool = next if root else null
	if tool:
		_make_preview()
		tool.enter()
		if map:
			# The arrows of a selected node would be in the way.
			EditorInterface.get_selection().clear()
	tool_changed.emit(tool)
	update_hint()


func update_hint() -> void:
	hint_changed.emit(tool.hint() if tool else "")


## Returns true when the tool used the event, so that Godot does not act on it too.
func handle_input(camera: Camera3D, event: InputEvent) -> bool:
	if tool == null or root == null:
		return false
	if event is InputEventKey:
		return _handle_key(event)
	if not event is InputEventMouse:
		return false
	# Right and middle buttons move the camera, and Alt orbits it on some layouts.
	if event.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE) or event.alt_pressed:
		return false
	_aim(camera, event)
	if event is InputEventMouseMotion:
		tool.moved(_pointer)
		return _is_pressed
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_is_pressed = true
			tool.pressed(_pointer)
		elif _is_pressed:
			_is_pressed = false
			tool.released(_pointer)
		update_hint()
		return true
	return false


func _handle_key(event: InputEventKey) -> bool:
	if not event.pressed or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		return false
	if event.ctrl_pressed or event.meta_pressed or event.alt_pressed:
		return false
	if event.keycode == KEY_ESCAPE:
		if not tool.cancel():
			choose_tool(null)
		return true
	var used := tool.key(event.keycode)
	if used:
		tool.moved(_pointer)
		update_hint()
	return used


func _aim(camera: Camera3D, event: InputEventMouse) -> void:
	# At half resolution the picture is smaller than the area the mouse moves in.
	var view := camera.get_viewport() as SubViewport
	var place := event.position
	var container := view.get_parent() as Control
	if container and container.size.x > 0.0:
		place *= Vector2(view.size) / container.size
	_pointer.from = camera.project_ray_origin(place)
	_pointer.direction = camera.project_ray_normal(place)
	_pointer.ctrl = event.ctrl_pressed or event.meta_pressed
	_pointer.shift = event.shift_pressed
	picker.pick(_pointer, root.get_world_3d(), land(), tool.ignored_nodes())


func land() -> Terrain3D:
	return map.land if map else null


## The node that new things go into: a layer of the map, or the selected node of any other scene.
func layer(layer_name: String) -> Node3D:
	if map:
		return map.get_node(layer_name)
	for node in EditorInterface.get_selection().get_selected_nodes():
		if node is Node3D and node.scene_file_path.is_empty() and root.is_ancestor_of(node):
			return node
	return root


# Undo

func begin(action: String) -> void:
	undo.create_action(action, UndoRedo.MERGE_DISABLE, root)


func commit() -> void:
	undo.commit_action()


## Adds a node as part of the current action. `place` is where it goes, in world space.
func add_node(parent: Node, node: Node, place: Variant = null) -> void:
	if place != null and node is Node3D:
		# A parent that is new itself lies at the origin of its layer.
		var parent_place := (parent as Node3D).global_transform if parent.is_inside_tree() else Transform3D.IDENTITY
		node.transform = parent_place.affine_inverse() * (place as Transform3D)
	undo.add_do_method(parent, &"add_child", node, true)
	undo.add_do_method(self, &"own", node)
	undo.add_do_reference(node)
	undo.add_undo_method(parent, &"remove_child", node)


func remove_node(node: Node) -> void:
	var parent := node.get_parent()
	undo.add_do_method(parent, &"remove_child", node)
	undo.add_undo_method(parent, &"add_child", node, true)
	undo.add_undo_method(parent, &"move_child", node, node.get_index())
	undo.add_undo_method(self, &"own", node)
	undo.add_undo_reference(node)


func change(object: Object, property: StringName, value: Variant) -> void:
	undo.add_do_property(object, property, value)
	undo.add_undo_property(object, property, object.get(property))


## Calls a method both after doing and after undoing the current action.
func call_after(object: Object, method: StringName) -> void:
	undo.add_do_method(object, method)
	undo.add_undo_method(object, method)


## Makes a node part of the scene, so that it shows in the Scene dock and is saved.
## The inside of an instanced scene stays the business of that scene.
func own(node: Node) -> void:
	node.owner = root
	if node.scene_file_path.is_empty():
		for child in node.get_children():
			own(child)


# Plants

## The layer for a kind of plant. Makes it when the map does not have it yet.
func plant_layer(kind: PlantKind) -> PlantLayer:
	for existing in plant_layers():
		if existing.kind == kind:
			return existing
	var fresh := PlantLayer.new()
	fresh.name = kind.label.to_pascal_case()
	fresh.kind = kind
	fresh.placements = PlantPlacements.new()
	map.plants.add_child(fresh, true)
	own(fresh)
	return fresh


## Writes the plants of every open map beside its scene, just before the scenes are saved.
func save_plants() -> void:
	for scene_root in EditorInterface.get_open_scene_roots():
		if not scene_root is GameMap or scene_root.scene_file_path.is_empty():
			continue
		var folder := scene_root.scene_file_path.get_base_dir().path_join(PLANTS_FOLDER)
		for layer: PlantLayer in scene_root.find_child("Plants", false).find_children("*", "PlantLayer", false, false):
			if not layer.has_unsaved_changes:
				continue
			DirAccess.make_dir_recursive_absolute(folder)
			var path := folder.path_join(layer.name.to_snake_case() + ".res")
			ResourceSaver.save(layer.placements, path, ResourceSaver.FLAG_COMPRESS)
			layer.placements.take_over_path(path)
			layer.has_unsaved_changes = false


func plant_layers() -> Array[PlantLayer]:
	var layers: Array[PlantLayer] = []
	layers.assign(map.plants.find_children("*", "PlantLayer", false, false))
	return layers


## Clears a circle and remembers it, so that nothing grows there again by itself.
func clear_circle(layer: PlantLayer, chunks: Array[Vector2i], at: Vector3, radius: float) -> void:
	var placements := layer.placements
	for chunk in chunks:
		placements.filter_chunk(chunk, func(plant: Vector3, _by_hand: bool) -> bool:
			return Vector2(plant.x - at.x, plant.z - at.z).length() > radius)
	for circle in placements.clearings:
		if absf(circle.z - radius) < 0.1 and Vector2(circle.x - at.x, circle.y - at.z).length() < radius * 0.3:
			return
	placements.clearings.append(Vector3(at.x, at.z, radius))


## Puts plants back on the land after its shape changed.
func settle_plants(area: AABB) -> void:
	var chunks := PlantPlacements.chunks_around(
		area.get_center().x, area.get_center().z, maxf(area.size.x, area.size.z) / 2.0)
	for layer in plant_layers():
		layer.settle(land(), chunks)


## Removes the plants inside a box, as part of the current action.
func clear_plants_under_box(box: AABB, place: Transform3D) -> void:
	var to_box := place.affine_inverse()
	var flat := Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(PlantLayer.CLEAR_MARGIN)
	_clear_plants(place * box, func(plant: Vector3) -> bool:
		var local := to_box * plant
		return flat.has_point(Vector2(local.x, local.z)))


func clear_plants_under_road(road: MapRoad) -> void:
	var points := PackedVector3Array()
	for section in road.placed_sections():
		points.append(section.origin)
	var area := AABB(points[0], Vector3.ZERO)
	for point in points:
		area = area.expand(point)
	var reach := road.reach() + PlantLayer.CLEAR_MARGIN
	_clear_plants(area.grow(reach), func(plant: Vector3) -> bool:
		var nearest := LandEditor.nearest_on_line(points, plant)
		return Vector2(plant.x - nearest.x, plant.z - nearest.z).length() < reach)


func _clear_plants(area: AABB, is_inside: Callable) -> void:
	var edit := PlantEdit.new()
	var middle := area.get_center()
	for layer in plant_layers():
		var chunks := PlantPlacements.chunks_around(middle.x, middle.z, maxf(area.size.x, area.size.z) / 2.0)
		edit.remember(layer, chunks)
		for chunk in chunks:
			layer.placements.filter_chunk(chunk, func(plant: Vector3, _by_hand: bool) -> bool:
				return not is_inside.call(plant))
	edit.add_to(undo)


## Boxes around everything that plants should not grow through.
func built_places() -> Array[AABB]:
	var places: Array[AABB] = []
	# Of the tunnels, only the concrete around a manhole comes up to the land.
	var parts := map.buildings.get_children() + map.tunnels.find_children("*", "MapSlab", false, false)
	for part: Node3D in parts:
		places.append(part.global_transform * box_of(part))
	for road: MapRoad in map.roads.find_children("*", "MapRoad", true, false):
		# One box around a bend would keep half the forest away, so roads count piece by piece.
		for section in road.placed_sections():
			places.append(AABB(section.origin, Vector3.ZERO).grow(road.reach()))
	return places


# Pieces

## The placed piece a mesh belongs to: the outermost thing below a layer that the scene itself owns.
func piece_at(node: Node) -> Node3D:
	while node and node != root:
		if node.owner == root and node is Node3D and _is_piece(node):
			return node
		node = node.get_parent()
	return null


## The box around a placed piece, in its own space. Measuring a big building takes as long as drawing
## a frame, so boxes are kept until something in the scene changes.
func box_of(piece: Node3D) -> AABB:
	var version := undo.get_history_undo_redo(undo.get_object_history_id(root)).get_version()
	if version != _boxes_version:
		_boxes.clear()
		_boxes_version = version
	if not _boxes.has(piece):
		_boxes[piece] = MeshBounds.of(piece)
	return _boxes[piece]


func _is_piece(node: Node) -> bool:
	return not node.scene_file_path.is_empty() or node is Solid or node is MapRoad


# Hiding things while a tool needs to see past them

## Hides a node until show_hidden(). The scene is saved as if it was never hidden.
func hide_for_now(node: Node3D) -> void:
	if node.visible:
		node.visible = false
		_hidden.append(node)


func show_hidden() -> void:
	for node in _hidden:
		if is_instance_valid(node):
			node.visible = true
	_hidden.clear()


func _make_preview() -> void:
	if not is_instance_valid(preview):
		preview = MapPreview.new()
		preview.name = "MapPreview"
	if preview.get_parent() == null:
		root.add_child(preview, false, Node.INTERNAL_MODE_BACK)


func _remove_preview() -> void:
	if is_instance_valid(preview):
		preview.queue_free()
	preview = null
