class_name RiderAudio
extends Node
## Mixes the board and the wind from the physics state.

var _loops := {}
var _shots := {}
var share := 1.0            ## Quieter when two riders are heard at once.
static var _made := {}      ## Streams are generated once per launch.


func _ready() -> void:
	_loop("carve", func() -> AudioStream: return Synth.noise_loop(1.3, 0.16, 0.62, 0.75, 0.010, 1))
	_loop("powder", func() -> AudioStream: return Synth.noise_loop(1.7, 0.03, 0.20, 0.35, 0.002, 2))
	_loop("ice", func() -> AudioStream: return Synth.ice_loop())
	_loop("glide", func() -> AudioStream: return Synth.noise_loop(1.1, 0.05, 0.34, 0.25, 0.004, 3))
	_loop("wind", func() -> AudioStream: return Synth.noise_loop(2.6, 0.012, 0.075, 0.55, 0.0006, 4))
	_loop("rival", func() -> AudioStream: return Synth.noise_loop(1.5, 0.12, 0.50, 0.6, 0.008, 5))
	_shot("land", func() -> AudioStream: return Synth.thud(0.45, 120.0, 16.0, 0.9, 0.25))
	_shot("jump", func() -> AudioStream: return Synth.thud(0.22, 210.0, 22.0, 1.1, 0.5))
	_shot("crash", func() -> AudioStream: return Synth.thud(0.9, 95.0, 7.0, 1.8, 0.16))
	_shot("bump", func() -> AudioStream: return Synth.thud(0.25, 260.0, 30.0, 0.7, 0.6))
	_shot("grab", func() -> AudioStream: return Synth.thud(0.13, 420.0, 40.0, 1.6, 0.35))
	_shot("score", func() -> AudioStream: return Synth.blip(1175.0, 0.28))
	_shot("beep", func() -> AudioStream: return Synth.blip(440.0, 0.22))
	_shot("go", func() -> AudioStream: return Synth.blip(880.0, 0.55))


func _loop(key: String, make: Callable) -> void:
	var p := AudioStreamPlayer.new()
	if not _made.has(key):
		_made[key] = make.call()
	p.stream = _made[key]
	p.volume_db = -80.0
	p.bus = &"Sound"
	add_child(p)
	p.play()
	_loops[key] = p


func _shot(key: String, make: Callable) -> void:
	var p := AudioStreamPlayer.new()
	if not _made.has(key):
		_made[key] = make.call()
	p.stream = _made[key]
	p.max_polyphony = 3
	p.bus = &"Sound"
	add_child(p)
	_shots[key] = p


func play(key: String, volume := 1.0, pitch := 1.0) -> void:
	var p: AudioStreamPlayer = _shots[key]
	p.volume_db = linear_to_db(clampf(volume * share, 0.001, 1.0)) - 4.0
	p.pitch_scale = pitch * randf_range(0.95, 1.05)
	p.play()


func _mix(key: String, level: float, pitch: float, dt: float) -> void:
	var p: AudioStreamPlayer = _loops[key]
	var now := db_to_linear(p.volume_db)
	p.volume_db = linear_to_db(maxf(lerpf(now, level * share, 1.0 - exp(-16.0 * dt)), 0.0001))
	p.pitch_scale = clampf(pitch, 0.4, 2.5)


func update(r: RiderPhysics, dt: float) -> void:
	var pace := clampf(r.speed / 38.0, 0.0, 1.2)
	var on := 0.0 if r.state == RiderPhysics.State.AIR else minf(r.speed / 4.0, 1.0)
	var ice := r.ground.ice
	var powder := r.ground.powder
	var hard := (1.0 - ice) * (1.0 - powder)
	var bite := clampf(absf(r.edge) * 0.35 + r.spray * 0.8, 0.0, 1.0)
	_mix("glide", on * hard * (0.10 + 0.20 * pace), 0.7 + 0.6 * pace, dt)
	_mix("carve", on * hard * bite * (0.25 + 0.55 * pace), 0.65 + 0.35 * pace + 0.30 * r.spray, dt)
	_mix("powder", on * powder * (0.22 + 0.45 * bite + 0.2 * pace), 0.75 + 0.5 * pace, dt)
	_mix("ice", on * ice * (0.10 + 0.35 * bite + 0.1 * pace), 0.7 + 0.4 * pace + 0.25 * absf(sin(r.slip)), dt)
	var air := 0.10 if r.state == RiderPhysics.State.AIR else 0.0
	# A spin chops the wind, once for every half turn.
	var whirl := clampf(absf(r.spin_rate) / 9.0, 0.0, 1.0) if air > 0.0 else 0.0
	var chop := whirl * absf(sin(r.spin_total))
	_mix("wind", 0.03 + 0.62 * pace * pace + air + 0.45 * chop, 0.6 + 0.75 * pace + 0.5 * chop, dt)


## The nearest rival's board, so one coming up behind is heard before it is seen.
func update_rival(r: RiderPhysics, distance: float, dt: float) -> void:
	var near := 0.0
	var pitch := 0.8
	if r:
		var on := 0.0 if r.state == RiderPhysics.State.AIR else minf(r.speed / 8.0, 1.0)
		near = on * (0.14 + 0.5 * r.spray) * clampf(1.0 - distance / 16.0, 0.0, 1.0)
		pitch = 0.75 + r.speed / 60.0 + 0.2 * r.spray
	_mix("rival", near, pitch, dt)


func silence() -> void:
	for key: String in _loops:
		(_loops[key] as AudioStreamPlayer).volume_db = -80.0
