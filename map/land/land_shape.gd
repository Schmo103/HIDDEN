@tool
class_name LandShape
extends Resource
## Rules that shape a whole land from a seed: a flat middle to build on, hills, and a ring of
## mountains. The same settings always give the same land, with or without the editor.

@export var random_seed := 1
## Height of the mountains along the edge. 0 leaves the edge open.
@export_range(0.0, 400.0, 1.0, "suffix:m") var mountain_height := 90.0
@export_range(0.0, 100.0, 0.5, "suffix:m") var hill_height := 6.0
## Distance from one hill to the next.
@export_range(20.0, 1000.0, 5.0, "suffix:m") var hill_size := 180.0
## Part of the land around the middle that stays flat.
@export_range(0.0, 1.0, 0.01) var flat_middle := 0.35

const MOUNTAIN_FOOT := 0.55
## Roughness on the slopes, as a part of their height.
const RIDGE_PART := 0.35


## Fills a square land, `size` metres wide, around the origin.
func apply_to(land: Terrain3D, size: int) -> void:
	var heights := PackedFloat32Array()
	heights.resize(size * size)
	var hills := _noise(random_seed, 1.0 / hill_size, FastNoiseLite.FRACTAL_FBM)
	var ridges := _noise(random_seed + 1, 1.0 / 140.0, FastNoiseLite.FRACTAL_RIDGED)
	var rows: Array[PackedFloat32Array] = []
	rows.resize(size)
	# Every row is made by one thread, which writes only its own slot.
	var make_row := func(row: int) -> void:
		var line := PackedFloat32Array()
		line.resize(size)
		for column in size:
			line[column] = _height_at(Vector2(column, row) - Vector2.ONE * size / 2.0, size / 2.0, hills, ridges)
		rows[row] = line
	var task := WorkerThreadPool.add_group_task(make_row, size)
	WorkerThreadPool.wait_for_group_task_completion(task)

	heights.clear()
	for row in rows:
		heights.append_array(row)
	var picture := Image.create_from_data(size, size, false, Image.FORMAT_RF, heights.to_byte_array())
	var images: Array[Image] = [picture, null, null]
	land.data.import_images(images, Vector3(-size / 2.0, 0.0, -size / 2.0), 0.0, 1.0)


func _height_at(place: Vector2, half_size: float, hills: FastNoiseLite, ridges: FastNoiseLite) -> float:
	var distance := place.length() / half_size
	var wildness := smoothstep(flat_middle, flat_middle + 0.3, distance)
	var height := (hills.get_noise_2dv(place) * 0.5 + 0.5) * hill_height * wildness
	var climb := smoothstep(MOUNTAIN_FOOT, 1.05, distance)
	var ridge := ridges.get_noise_2dv(place) * 0.5 + 0.5
	return height + climb * mountain_height * (1.0 - RIDGE_PART + RIDGE_PART * 2.0 * ridge)


func _noise(from_seed: int, frequency: float, fractal: FastNoiseLite.FractalType) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = from_seed
	noise.frequency = frequency
	noise.fractal_type = fractal
	noise.fractal_octaves = 4
	return noise
