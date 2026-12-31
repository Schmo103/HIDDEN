class_name SoundDef
extends Resource
## One sound of the game: its recordings, how loud it is and how far it carries.
##
## Every audio file in `folder` is a variation of it. Drop another one in and it joins the others.
## Play one with Sounds.play(), or put a LoopingSound in a scene.

const FILE_TYPES: PackedStringArray = ["wav", "ogg", "mp3"]

## Every audio file in here is one of its variations.
@export_dir var folder := ""

@export_group("Loudness")
@export_range(-60.0, 6.0, 0.5, "suffix:dB") var volume_db := 0.0
## Every play is up to this much louder or quieter.
@export_range(0.0, 8.0, 0.1, "suffix:dB") var volume_jitter_db := 1.5
## Every play gets a pitch between these two. 1 is the recording as it is.
@export_range(0.5, 2.0, 0.01) var pitch_min := 0.96
@export_range(0.5, 2.0, 0.01) var pitch_max := 1.04

@export_group("Distance")
## Players hear nothing of it beyond this.
@export_range(1.0, 300.0, 0.5, "suffix:m") var range_m := 20.0
## How far away something that hunts by ear notices it. 0 for sounds that give nobody away.
@export_range(0.0, 300.0, 0.5, "suffix:m") var noise_m := 0.0

var _clips: Array[AudioStream] = []
var _last_clip: AudioStream


## One of the recordings, but never the same one twice in a row. Null when the folder is empty.
func pick() -> AudioStream:
	var choices := clips()
	if choices.size() > 1:
		choices = choices.filter(func(clip: AudioStream) -> bool: return clip != _last_clip)
	_last_clip = null if choices.is_empty() else choices.pick_random()
	return _last_clip


## All recordings. They are loaded the first time that somebody asks for them.
func clips() -> Array[AudioStream]:
	if _clips.is_empty() and folder:
		for file in ResourceLoader.list_directory(folder):
			if file.get_extension() in FILE_TYPES:
				_clips.append(load(folder.path_join(file)))
	return _clips


func random_volume_db() -> float:
	return volume_db + randf_range(-volume_jitter_db, volume_jitter_db)


func random_pitch() -> float:
	return randf_range(pitch_min, pitch_max)
