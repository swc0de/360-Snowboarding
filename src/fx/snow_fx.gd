class_name SnowFx
extends Node3D
## Everything snow does around one rider: spray, landing bursts, the carved
## trail and the soft shadow. Pools are fixed in size and never reallocate.

const PUFFS := 720
const TRAIL := 700
const TRAIL_STEP := 0.45

var field: TerrainField

var _spray := MultiMesh.new()
var _next := 0
var _owed := 0.0
var _trail := MultiMesh.new()
var _trail_next := 0
var _last := Vector3.INF
var _wide := 0.3
var _bias := 0.0
var _shadow := MeshInstance3D.new()
var _shadow_mat: ShaderMaterial
var _g := GroundSample.new()


func setup(terrain: TerrainField) -> void:
	field = terrain
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_spray.transform_format = MultiMesh.TRANSFORM_3D
	_spray.use_custom_data = true
	_spray.mesh = quad
	_spray.instance_count = PUFFS
	var mat := Materials.shader("spray")
	mat.set_shader_parameter("puff", Textures.get_tex("puff"))
	_add(_spray, mat, 3)

	var strip := MeshKit.new()
	strip.face(Vector3(-0.5, 0, -0.5), Vector3(0.5, 0, -0.5), Vector3(0.5, 0, 0.5), Vector3(-0.5, 0, 0.5), Color.WHITE)
	_trail.transform_format = MultiMesh.TRANSFORM_3D
	_trail.use_custom_data = true
	_trail.mesh = strip.build()
	_trail.instance_count = TRAIL
	_add(_trail, Materials.shader("trail"), 1)
	clear()

	_shadow_mat = Materials.shader("shadow")
	_shadow_mat.set_shader_parameter("puff", Textures.get_tex("puff"))
	_shadow_mat.render_priority = 2
	_shadow.mesh = strip.build()
	_shadow.material_override = _shadow_mat
	add_child(_shadow)


func _add(mm: MultiMesh, mat: ShaderMaterial, order: int) -> void:
	mat.render_priority = order
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.custom_aabb = AABB(Vector3.ONE * -1e5, Vector3.ONE * 2e5)
	add_child(n)


func clear() -> void:
	var gone := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
	for i in TRAIL:
		_trail.set_instance_transform(i, gone)
	for i in PUFFS:
		_spray.set_instance_transform(i, gone)
		_spray.set_instance_custom_data(i, Color(-100, 1, 0, 0))
	_last = Vector3.INF


func _puff(at: Vector3, v: Vector3, size: float, life: float, now: float, opacity: float, gravity := 9.0, drag := 1.6) -> void:
	_spray.set_instance_transform(_next, Transform3D(Basis(v, Vector3(size, gravity, drag), Vector3.ZERO), at))
	_spray.set_instance_custom_data(_next, Color(now, life, randf(), opacity))
	_next = (_next + 1) % PUFFS


func burst(p: RiderPhysics, at: Vector3, strength: float, now: float) -> void:
	var right := p.fwd.cross(p.up)
	for i in int(lerpf(8.0, 60.0, strength)):
		var a := randf() * TAU
		var out := p.fwd * cos(a) + right * sin(a) * 1.5
		var v := p.vel * randf_range(0.25, 0.65) + out * randf_range(1.0, 5.5) * strength + p.up * randf_range(0.8, 5.0) * strength
		_puff(at + out * 0.4 + p.up * 0.1, v, randf_range(0.16, 0.42), randf_range(0.4, 1.0), now, 0.95)


## Call once per drawn frame.
func update(p: RiderPhysics, at: Vector3, dt: float, now: float) -> void:
	var riding := p.state == RiderPhysics.State.GROUND
	var right := p.fwd.cross(p.up)
	if p.state != RiderPhysics.State.AIR and p.spray > 0.02 and p.speed > 1.5:
		var powder := p.ground.powder
		_owed += p.spray * lerpf(210.0, 260.0, powder) * dt
		# Snow leaves from the working edge, towards the outside of the turn.
		var out := -signf(p.edge) if absf(p.edge) > 0.08 else 0.0
		while _owed >= 1.0:
			_owed -= 1.0
			var along := randf_range(-0.7, 0.45)
			var side := out if out != 0.0 and randf() > 0.15 * (1.0 + powder) else signf(randf() - 0.5)
			var from := at + p.fwd * along + right * side * 0.13 + p.up * 0.05
			var throw := (1.2 + 5.5 * p.spray) * randf_range(0.4, 1.0)
			var v := p.vel * randf_range(0.35, 0.72) + right * side * throw + p.up * randf_range(0.6, 1.4 + 3.6 * p.spray)
			var size := randf_range(0.10, 0.22) + 0.24 * p.spray + 0.10 * powder
			_puff(from - p.vel * randf() * dt, v, size, randf_range(0.30, 0.55 + 0.5 * p.spray), now, 0.55 + 0.4 * p.spray)

	if riding and p.speed > 0.5:
		_lay_trail(p, at, right)
	else:
		_last = Vector3.INF

	# Kept nearly underneath, not where the sun would throw it: it is the landing guide.
	field.sample(at.x, at.z, _g)
	var up := clampf(at.y - _g.height, 0.0, 30.0)
	var sun: Vector3 = field.course.look.sun_dir
	var drift := Vector3(-sun.x, 0, -sun.z).normalized()
	var sx := at.x + drift.x * (0.28 + up * 0.10)
	var sz := at.z + drift.z * (0.28 + up * 0.10)
	field.sample(sx, sz, _g)
	var ahead := (drift - _g.normal * drift.dot(_g.normal)).normalized()
	var wide := 1.35 + up * 0.10
	_shadow.global_transform = Transform3D(Basis(ahead.cross(_g.normal) * -wide, _g.normal, -ahead * wide * 1.9), Vector3(sx, _g.height + 0.04, sz))
	_shadow_mat.set_shader_parameter("strength", 0.72 / (1.0 + up * 0.13))


func _lay_trail(p: RiderPhysics, at: Vector3, right: Vector3) -> void:
	var here := at + p.up * 0.015
	if _last == Vector3.INF:
		_last = here
		return
	var seg := here - _last
	if seg.length() < TRAIL_STEP:
		return
	if seg.length() < 6.0:
		var e := absf(p.edge)
		# A clean carve cuts a pencil line; a slide sweeps a broad smear.
		var slide := clampf(absf(sin(p.slip)) * 1.6 + p.braking * 0.9, 0.0, 1.0)
		var wide := lerpf(0.34, 0.15, clampf(e * 1.6, 0.0, 1.0)) + 1.2 * slide + 0.16 * p.ground.powder
		# Ease width and offset by distance, so the groove never steps.
		var ease_in := 1.0 - exp(-seg.length() * 0.45)
		_wide = lerpf(_wide, wide, ease_in)
		_bias = lerpf(_bias, 0.10 * signf(p.edge) * minf(e * 2.0, 1.0), ease_in)
		var travel := seg.normalized()
		var across := p.up.cross(-travel).normalized()
		var mid := (here + _last) * 0.5 + across * _bias
		_trail.set_instance_transform(_trail_next, Transform3D(Basis(across * _wide, p.up, -seg), mid))
		var deep := (0.40 + 0.5 * e + 0.35 * p.ground.powder) * (1.0 - 0.55 * p.ground.ice)
		_trail.set_instance_custom_data(_trail_next, Color(clampf(deep, 0.0, 1.0), 0, 0, 0))
		_trail_next = (_trail_next + 1) % TRAIL
	_last = here
