class_name HutAudio
extends Node
## The hut's sounds: the fire, the wind outside, and wood knocking on wood as
## you choose.

const LEVELS := {flick = -8.0, take = -5.0, back = -8.0, door = -3.0}

var _shots := {}


func _ready() -> void:
	for key: String in LEVELS:
		_player(key, Sounds.shot(key), LEVELS[key])
	_player("fire", Sounds.loop("fire"), -11.0).play()
	_player("wind", Sounds.loop("wind"), -27.0).play()


func _player(key: String, s: AudioStream, level: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = level
	p.bus = &"Sound"
	add_child(p)
	_shots[key] = p
	return p


func play(key: String) -> void:
	var p: AudioStreamPlayer = _shots[key]
	p.pitch_scale = randf_range(0.94, 1.06)
	p.play()


## The gale comes in as the door opens.
func open_door() -> void:
	play("door")
	create_tween().tween_property(_shots.wind, "volume_db", -9.0, 0.7)
