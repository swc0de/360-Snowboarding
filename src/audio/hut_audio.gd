class_name HutAudio
extends Node
## The hut's sounds: the fire, the wind outside, and wood knocking on wood as
## you choose.

static var _made := {}
var _shots := {}


func _ready() -> void:
	_player("fire", func() -> AudioStream: return Synth.fire_loop(), -11.0).play()
	_player("wind", func() -> AudioStream: return Synth.noise_loop(2.6, 0.012, 0.075, 0.55, 0.0006, 4), -27.0).play()
	_player("flick", func() -> AudioStream: return Synth.thud(0.10, 520.0, 34.0, 0.9, 0.45), -9.0)
	_player("take", func() -> AudioStream: return Synth.thud(0.28, 170.0, 20.0, 0.8, 0.35), -5.0)
	_player("ring", func() -> AudioStream: return Synth.blip(1175.0, 0.25), -14.0)
	_player("back", func() -> AudioStream: return Synth.thud(0.16, 300.0, 26.0, 0.7, 0.30), -9.0)
	_player("door", func() -> AudioStream: return Synth.thud(0.60, 95.0, 9.0, 1.5, 0.16), -4.0)


func _player(key: String, make: Callable, level: float) -> AudioStreamPlayer:
	if not _made.has(key):
		_made[key] = make.call()
	var p := AudioStreamPlayer.new()
	p.stream = _made[key]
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
