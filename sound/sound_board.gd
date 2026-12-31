extends Control
## A list of every sound in sound/library/ with a button to hear it. Run this scene with F6.
## Change a sound in the Inspector, save it and run this again to hear the difference.

const LIBRARY := "res://sound/library"
const COLUMNS := 4

@export var group_theme: StringName = &"HeaderLarge"

@onready var _groups: Container = %Groups
@onready var _playing: Label = %Playing
@onready var _voice: AudioStreamPlayer = %Voice


func _ready() -> void:
	for group in ResourceLoader.list_directory(LIBRARY):
		_add_group(group.trim_suffix("/"))
	%Stop.pressed.connect(_voice.stop)


func _add_group(group: String) -> void:
	var title := Label.new()
	title.text = group.capitalize()
	title.theme_type_variation = group_theme
	_groups.add_child(title)
	var buttons := GridContainer.new()
	buttons.columns = COLUMNS
	_groups.add_child(buttons)
	for file in ResourceLoader.list_directory(LIBRARY.path_join(group)):
		if file.get_extension() == "tres":
			buttons.add_child(_make_button(load(LIBRARY.path_join(group).path_join(file)), file.get_basename()))


func _make_button(sound: SoundDef, title: String) -> Button:
	var button := Button.new()
	button.text = "%s  (%d)" % [title.capitalize(), sound.clips().size()]
	button.tooltip_text = sound.folder
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.x = 220.0
	button.pressed.connect(_play.bind(sound))
	return button


func _play(sound: SoundDef) -> void:
	_voice.stream = sound.pick()
	_voice.volume_db = sound.random_volume_db()
	_voice.pitch_scale = sound.random_pitch()
	_voice.play()
	_playing.text = _voice.stream.resource_path.get_file()
