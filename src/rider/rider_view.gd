class_name RiderView
extends Node3D
## Draws one rider: body, shadow, spray and trail, smoothed between physics steps.

const FAR := 260.0       ## Beyond this a rival is only a dot in the mist.

var rider: RiderPhysics
var model: RiderModel
var fx := SnowFx.new()
var at := Vector3.ZERO   ## Where the rider is drawn this frame.
var _was_at := Vector3.ZERO
var _was_basis := Basis.IDENTITY
var _clock := 0.0


func _init(r: RiderPhysics, who: Dictionary, leading := true) -> void:
	rider = r
	model = RiderModel.new(who.look)
	model.build = who.build
	if not leading:
		fx.puffs = 240
		fx.trail = 260
	add_child(model)
	add_child(fx)
	fx.setup(r.field)
	fx.shadow_mat = model.shadow_mat
	r.landed.connect(func(_q: int, impact: float) -> void:
		model.absorb(clampf(impact / 12.0, 0.0, 1.0))
		if impact > 2.5:
			fx.burst(rider, rider.pos, clampf(impact / 14.0, 0.1, 1.0), _clock))
	r.crashed.connect(func(_i: float) -> void:
		model.start_tumble(rider)
		fx.burst(rider, rider.pos, 1.0, _clock))


func reset() -> void:
	fx.clear()
	store()
	at = rider.pos
	model.transform = Transform3D(_was_basis, at)
	model.stand()


## Call before each physics step.
func store() -> void:
	_was_at = rider.pos
	_was_basis = _facing()


func _facing() -> Basis:
	var f := rider.fwd * rider.stance
	return Basis(f.cross(rider.up), rider.up, -f).orthonormalized()


func draw(t: float, dt: float, now: float, lean: float, eyes: Array[Vector3]) -> void:
	_clock = now
	at = _was_at.lerp(rider.pos, t)
	visible = eyes.any(func(eye: Vector3) -> bool: return eye.distance_squared_to(at) < FAR * FAR)
	if not visible:
		return
	model.transform = Transform3D(Basis(Quaternion(_was_basis).slerp(Quaternion(_facing()), t)), at)
	model.pose(rider, lean if rider.state == RiderPhysics.State.AIR else 0.0, dt)
	fx.update(rider, at, dt, now)
