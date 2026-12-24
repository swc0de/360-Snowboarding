class_name ChaseCamera
extends Camera3D
## Low chase view. Swings round a beat late, pulls back and widens with speed,
## and takes landings on the chin.

var field: TerrainField
var wide := 1.0      ## Below 1 for a short, wide split-screen picture.
var _lens := 62.0

var _yaw := 0.0
var _pitch := 0.0
var _dist := 5.0
var _height := 2.0
var _target := Vector3.ZERO
var _roll := 0.0
var _rise := 0.0     ## Height above the snow, smoothed: keeps the landing shadow in view.
var _shake := 0.0
var _dip := 0.0
var _dip_v := 0.0
var _time := 0.0


func _init() -> void:
	near = 0.15
	far = 900.0
	fov = 62.0
	keep_aspect = Camera3D.KEEP_HEIGHT


func snap(p: RiderPhysics, at: Vector3) -> void:
	_yaw = _yaw_of(p.fwd)
	_pitch = _slope_pitch(p)
	_target = at
	_shake = 0.0
	_dip = 0.0
	_dip_v = 0.0
	_roll = 0.0
	_rise = 0.0
	follow(p, at, 1.0)


func kick(impact: float) -> void:
	_shake = maxf(_shake, clampf((impact - 2.0) / 14.0, 0.0, 1.0))
	_dip_v -= clampf(impact * 0.32, 0.0, 5.0)


func follow(p: RiderPhysics, at: Vector3, dt: float) -> void:
	_time += dt
	var pace := clampf(p.speed / 38.0, 0.0, 1.0)
	var flat := Vector3(p.vel.x, 0, p.vel.z)
	# Follow travel, with a little of the board, so a slide shows its angle.
	var heading := _yaw_of(p.fwd)
	if flat.length() > 2.0:
		heading = _yaw_of(flat) + angle_difference(_yaw_of(flat), heading) * (0.3 if p.state == RiderPhysics.State.GROUND else 0.0)
	_yaw += angle_difference(_yaw, heading) * _k(lerpf(3.6, 5.2, pace), dt)
	_pitch = lerpf(_pitch, _slope_pitch(p), _k(2.6, dt))

	var air := 1.0 if p.state == RiderPhysics.State.AIR else 0.0
	var up := clampf(at.y - field.height(at.x, at.z), 0.0, 7.0) if field else 0.0
	_rise = lerpf(_rise, up * air, _k(4.0, dt))
	_dist = lerpf(_dist, lerpf(3.0, 3.7, pace) + 0.5 * air + 0.20 * _rise, _k(2.5, dt))
	_height = lerpf(_height, lerpf(1.35, 1.5, pace) + 0.3 * air + 0.30 * _rise - 0.25 * p.low, _k(3.0, dt))
	_target = at + (_target - at) * (1.0 - _k(16.0, dt))
	_lens = lerpf(_lens, lerpf(56.0, 80.0, pace * pace * 0.4 + pace * 0.6) + 2.0 * p.low * pace, _k(3.0, dt))
	fov = _lens * wide
	_roll = lerpf(_roll, -p.edge * 0.15 * pace, _k(4.0, dt))

	# A sprung dip on landing, plus a short rattle.
	_dip_v += (-_dip * 130.0 - _dip_v * 15.0) * minf(dt, 0.03)
	_dip += _dip_v * minf(dt, 0.03)
	_shake = move_toward(_shake, 0.0, dt * 2.4)
	var rattle := _shake * _shake * 0.22 + pace * pace * 0.006 * (1.0 - air) * (1.0 + 2.0 * p.ground.ice)
	var jitter := Vector3(sin(_time * 71.0) + sin(_time * 43.0), sin(_time * 83.0) + sin(_time * 37.0), 0.0) * rattle

	var back := Vector3(sin(_yaw), 0, cos(_yaw))
	var eye := _target + back * _dist * cos(_pitch) + Vector3.UP * (_height + _dist * sin(_pitch) * 0.85 + _dip)
	if field:
		eye.y = maxf(eye.y, field.height(eye.x, eye.z) + 0.75)
	var aim := _target + Vector3.UP * (0.95 + _dip * 0.5 - 0.40 * _rise) - back * 2.5 * cos(_pitch) + Vector3.DOWN * 2.5 * sin(_pitch)
	look_at_from_position(eye, aim, Vector3.UP)
	rotate_object_local(Vector3.BACK, _roll + jitter.x * 0.2)
	global_position += global_basis * jitter


static func _k(rate: float, dt: float) -> float:
	return 1.0 - exp(-rate * dt)


static func _yaw_of(v: Vector3) -> float:
	return atan2(-v.x, -v.z)


## Downhill angle of travel, damped so jumps tilt the view without diving it.
func _slope_pitch(p: RiderPhysics) -> float:
	if p.speed < 1.0:
		return clampf(asin(clampf(-p.fwd.y, -1.0, 1.0)), -0.2, 0.6)
	var down := asin(clampf(-p.vel.y / p.speed, -1.0, 1.0))
	return clampf(down, -0.12, 0.62)
