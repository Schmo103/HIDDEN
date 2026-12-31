class_name CarryingSounds
extends Node
## Picking up, putting away, rummaging and throwing.

@export var take: SoundDef
@export var put_away: SoundDef
@export var throw: SoundDef

@export_group("Bag")
@export var open_bag: SoundDef
@export var close_bag: SoundDef
## Without a bag there are only pockets to look through.
@export var pockets: SoundDef

const HAND := Vector3(0.0, -0.25, -0.35)

var _player: Player


func listen_to(player: Player) -> void:
	_player = player
	player.inventory.taken.connect(func(_item: ItemData, _count: int) -> void: _play(take))
	player.inventory.dropped.connect(func() -> void: _play(take))
	player.inventory.rearranged.connect(func() -> void: _play(put_away))
	player.hands.thrown.connect(func() -> void: _play(throw))
	player.inventory_screen.opened.connect(_on_screen.bind(open_bag))
	player.inventory_screen.closed.connect(_on_screen.bind(close_bag))


func _on_screen(bag_sound: SoundDef) -> void:
	_play(bag_sound if _player.inventory.worn_bag() else pockets)


func _play(sound: SoundDef) -> void:
	Sounds.play(sound, _player.camera.to_global(HAND), _player)
