@tool
class_name PlantKind
extends Resource
## One kind of plant or rock, and the rules for where it grows by itself.
## Save new ones in the kinds folder and the map editor offers them.

@export var label := ""
## Its meshes and collision shapes are taken from this scene.
@export var scene: PackedScene
@export_range(0.2, 50.0, 0.1, "suffix:m") var spacing := 4.0
@export var smallest := 0.8
@export var largest := 1.25
## Nothing of this kind is drawn further away than this.
@export_range(10.0, 2000.0, 5.0, "suffix:m") var view_distance := 300.0
@export var casts_shadows := true

@export_group("Growing by rules")
@export_range(0.0, 90.0, 1.0, "suffix:°") var steepest_slope := 35.0
@export_range(-500.0, 1000.0, 1.0, "suffix:m") var lowest := -500.0
@export_range(-500.0, 1000.0, 1.0, "suffix:m") var highest := 1000.0
## 0 spreads it evenly. 1 grows it only in thick patches with clearings between them.
@export_range(0.0, 1.0, 0.05) var patchiness := 0.5
@export_range(5.0, 500.0, 5.0, "suffix:m") var patch_size := 60.0
