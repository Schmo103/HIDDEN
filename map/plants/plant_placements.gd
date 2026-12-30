@tool
class_name PlantPlacements
extends Resource
## Where the plants of one PlantLayer stand. Thousands of plants are too many for nodes, so this is
## saved as a binary file beside the map, like the land. Change it with the Plants tool.

## Square metres of plants are drawn, hidden and edited together.
const CHUNK_SIZE := 32.0
## Numbers for each plant: x, y, z, turn, size, and 1 if it was planted by hand.
const STRIDE := 6

@export_storage var chunks: Dictionary[Vector2i, PackedFloat32Array] = {}
## Circles (x, z, radius) cleared by hand. Growing by rules leaves them empty.
@export_storage var clearings := PackedVector3Array()


static func chunk_at(x: float, z: float) -> Vector2i:
	return Vector2i(floori(x / CHUNK_SIZE), floori(z / CHUNK_SIZE))


static func chunks_around(x: float, z: float, radius: float) -> Array[Vector2i]:
	var first := chunk_at(x - radius, z - radius)
	var last := chunk_at(x + radius, z + radius)
	var found: Array[Vector2i] = []
	for chunk_x in range(first.x, last.x + 1):
		for chunk_z in range(first.y, last.y + 1):
			found.append(Vector2i(chunk_x, chunk_z))
	return found


func count() -> int:
	var total := 0
	for chunk in chunks:
		total += chunks[chunk].size()
	return floori(total / float(STRIDE))


func add(at: Vector3, turn: float, size: float, by_hand: bool) -> void:
	var chunk := chunk_at(at.x, at.z)
	var plants := chunks.get(chunk, PackedFloat32Array()) as PackedFloat32Array
	plants.append_array([at.x, at.y, at.z, turn, size, 1.0 if by_hand else 0.0])
	chunks[chunk] = plants


func has_plant_near(x: float, z: float, distance: float) -> bool:
	for chunk in chunks_around(x, z, distance):
		var plants := chunks.get(chunk, PackedFloat32Array()) as PackedFloat32Array
		for i in range(0, plants.size(), STRIDE):
			if Vector2(plants[i] - x, plants[i + 2] - z).length_squared() < distance * distance:
				return true
	return false


## Keeps only the plants for which `keeps` returns true. It gets the place of the plant and whether
## it was planted by hand.
func filter_chunk(chunk: Vector2i, keeps: Callable) -> void:
	var plants := chunks.get(chunk, PackedFloat32Array()) as PackedFloat32Array
	var kept := PackedFloat32Array()
	for i in range(0, plants.size(), STRIDE):
		if keeps.call(Vector3(plants[i], plants[i + 1], plants[i + 2]), plants[i + 5] > 0.5):
			kept.append_array(plants.slice(i, i + STRIDE))
	if kept.is_empty():
		chunks.erase(chunk)
	else:
		chunks[chunk] = kept


func is_cleared(x: float, z: float) -> bool:
	for circle in clearings:
		if Vector2(circle.x - x, circle.y - z).length_squared() < circle.z * circle.z:
			return true
	return false
