class_name SolidBuilder
extends RefCounted
## Collects flat rectangles into one mesh, with a surface for each finish. Edges are drawn a little
## darker, which is the painted shading that the building kit has too.

const EDGE_SHADE := 0.74
## How far the shading reaches in from an edge.
const EDGE_WIDTH := 0.45

var _surfaces: Dictionary[Finish, SurfaceTool] = {}


## Adds a rectangle that starts at `corner` and spans `right` and `up`. It faces right x up.
## `texture_corner` is the place of `corner` on the finish, in metres.
## `shade_bottom` and `shade_top` say how dark those two edges are.
func add_face(
		finish: Finish, corner: Vector3, right: Vector3, up: Vector3, texture_corner := Vector2.ZERO,
		shade_bottom := 1.0, shade_top := 1.0, fit_height := 0.0) -> void:
	if finish == null or right.is_zero_approx() or up.is_zero_approx():
		return
	var surface := _surface(finish)
	var tile := finish.tile_size
	if finish.fits_wall_height and fit_height > 0.0:
		tile.y = fit_height
	var normal := right.cross(up).normalized()
	var points: Array[Vector2] = [Vector2.ZERO, Vector2(0, 1), Vector2(1, 1), Vector2.ZERO, Vector2(1, 1), Vector2(1, 0)]
	for point in points:
		var shade := lerpf(shade_bottom, shade_top, point.y)
		surface.set_normal(normal)
		surface.set_color(Color(finish.tint * shade, 1.0))
		surface.set_uv(Vector2(
			(texture_corner.x + right.length() * point.x) / tile.x,
			1.0 - (texture_corner.y + up.length() * point.y) / tile.y))
		surface.add_vertex(corner + right * point.x + up * point.y)


## Adds one triangle, given clockwise as seen from its front.
func add_triangle(finish: Finish, a: Vector3, b: Vector3, c: Vector3) -> void:
	if finish == null:
		return
	var surface := _surface(finish)
	var normal := (c - a).cross(b - a).normalized()
	var along := (c - a).normalized()
	for point: Vector3 in [a, b, c]:
		surface.set_normal(normal)
		surface.set_color(finish.tint)
		surface.set_uv(Vector2((point - a).dot(along), -(point - a).dot(normal.cross(along))) / finish.tile_size)
		surface.add_vertex(point)


## Joins two cross-sections of something long, like a road. `left` and `right` are points across it
## and above it, and `along` is how far along it the first section lies.
func add_strip(
		finish: Finish, from: Transform3D, to: Transform3D, left: Vector2, right: Vector2, along: float) -> void:
	if finish == null:
		return
	var surface := _surface(finish)
	var corners: Array[Vector3] = [
		from * Vector3(left.x, left.y, 0.0), to * Vector3(left.x, left.y, 0.0),
		to * Vector3(right.x, right.y, 0.0), from * Vector3(right.x, right.y, 0.0),
	]
	var normal := (corners[3] - corners[0]).cross(corners[1] - corners[0]).normalized()
	var across := left.distance_to(right)
	var length := from.origin.distance_to(to.origin)
	var places: Array[Vector2] = [
		Vector2(left.x, along), Vector2(left.x, along + length),
		Vector2(left.x + across, along + length), Vector2(left.x + across, along),
	]
	for i: int in [0, 1, 2, 0, 2, 3]:
		surface.set_normal(normal)
		surface.set_color(finish.tint)
		surface.set_uv(places[i] / finish.tile_size)
		surface.add_vertex(corners[i])


## Adds a wall face from height `bottom` to `top`, shaded towards the floor and the ceiling.
func add_wall_face(
		finish: Finish, corner: Vector3, right: Vector3, bottom: float, top: float,
		wall_height: float, texture_x: float) -> void:
	var edge := minf(EDGE_WIDTH, wall_height / 2.0)
	var heights: Array[float] = [bottom]
	for height: float in [edge, wall_height - edge]:
		if height > bottom + 0.001 and height < top - 0.001:
			heights.append(height)
	heights.append(top)
	for i in heights.size() - 1:
		add_face(
			finish, corner + Vector3.UP * heights[i], right, Vector3.UP * (heights[i + 1] - heights[i]),
			Vector2(texture_x, heights[i]), _shade(heights[i], wall_height, edge),
			_shade(heights[i + 1], wall_height, edge), wall_height)


## Adds the six sides of a box.
func add_box(finish: Finish, box: AABB) -> void:
	var a := box.position
	var x := Vector3.RIGHT * box.size.x
	var y := Vector3.UP * box.size.y
	var z := Vector3.BACK * box.size.z
	add_face(finish, a + z, x, y, Vector2(a.x, a.y))
	add_face(finish, a + x, -x, y, Vector2(a.x, a.y))
	add_face(finish, a + x + z, -z, y, Vector2(a.z, a.y))
	add_face(finish, a, z, y, Vector2(a.z, a.y))
	add_face(finish, a + y + z, x, -z, Vector2(a.x, a.z))
	add_face(finish, a, x, z, Vector2(a.x, a.z))


func commit() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for finish in _surfaces:
		var surface := _surfaces[finish]
		surface.index()
		surface.generate_tangents()
		surface.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, finish.material)
	return mesh


## Cuts the rectangles in `holes` out of `area` and returns what is left as rectangles.
static func cut(area: Rect2, holes: Array[Rect2]) -> Array[Rect2]:
	var edges: Array[float] = [area.position.x, area.end.x]
	for hole in holes:
		for x: float in [hole.position.x, hole.end.x]:
			if x > area.position.x and x < area.end.x:
				edges.append(x)
	edges.sort()

	var parts: Array[Rect2] = []
	for i in edges.size() - 1:
		var strip := Rect2(edges[i], area.position.y, edges[i + 1] - edges[i], area.size.y)
		if strip.size.x < 0.001:
			continue
		for part in _cut_strip(strip, holes):
			parts.append(part)
	return parts


static func _cut_strip(strip: Rect2, holes: Array[Rect2]) -> Array[Rect2]:
	var middle := strip.get_center().x
	var here := holes.filter(func(hole: Rect2) -> bool:
		return hole.position.x < middle and hole.end.x > middle)
	here.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.y < b.position.y)
	var parts: Array[Rect2] = []
	var y := strip.position.y
	for hole: Rect2 in here:
		if hole.position.y > y + 0.001:
			parts.append(Rect2(strip.position.x, y, strip.size.x, minf(hole.position.y, strip.end.y) - y))
		y = maxf(y, hole.end.y)
	if y < strip.end.y - 0.001:
		parts.append(Rect2(strip.position.x, y, strip.size.x, strip.end.y - y))
	return parts


func _surface(finish: Finish) -> SurfaceTool:
	if not _surfaces.has(finish):
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		_surfaces[finish] = surface
	return _surfaces[finish]


func _shade(height: float, wall_height: float, edge: float) -> float:
	var distance := minf(height, wall_height - height)
	return lerpf(EDGE_SHADE, 1.0, clampf(distance / edge, 0.0, 1.0))
