@tool
class_name LibraryItem
extends RefCounted
## Something that can be chosen from a palette: a scene, a plant, a road or a finish.

var label := ""
var category := ""
## The scene to place, or "" when the item is a resource.
var path := ""
var content: Resource
## Buildings go into their own layer, and the land is levelled under them.
var is_building := false


static func from_resource(resource: Resource) -> LibraryItem:
	var item := LibraryItem.new()
	item.label = resource.get("label")
	item.content = resource
	return item


## Where the item is stored. It names the thumbnail too.
func file() -> String:
	return path if content == null else content.resource_path


## A node that shows the item, for its thumbnail.
func make_model() -> Node3D:
	if content is PlantKind:
		return content.scene.instantiate()
	if content is Finish:
		var builder := SolidBuilder.new()
		builder.add_face(content, Vector3(-2.0, -2.0, 0.0), Vector3.RIGHT * 4.0, Vector3.UP * 4.0)
		var swatch := MeshInstance3D.new()
		swatch.mesh = builder.commit()
		return swatch
	if content is RoadStyle:
		var road := MapRoad.new()
		road.style = content
		road.curve = Curve3D.new()
		road.curve.add_point(Vector3(0.0, 0.0, 8.0))
		road.curve.add_point(Vector3(0.0, 0.0, -8.0))
		return road
	return load(path).instantiate()
