@tool
class_name RoadStyle
extends Resource
## The measurements and finishes of a road.

@export var label := ""
@export_range(2.0, 30.0, 0.1, "suffix:m") var width := 8.0
## 0 for a road without pavements.
@export_range(0.0, 10.0, 0.1, "suffix:m") var pavement_width := 3.5
@export_range(0.0, 0.5, 0.01, "suffix:m") var kerb_height := 0.15
@export var surface: Finish
@export var pavement: Finish
## Leave empty for a road without painted lines.
@export var lines: Finish
