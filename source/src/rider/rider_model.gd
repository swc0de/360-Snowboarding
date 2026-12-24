class_name RiderModel
extends Node3D
## A low-poly rider posed entirely in code from the physics state. Arms, legs and
## jacket are skinned over two bones each, so knees, elbows and waist bend as one
## piece. Head, boots and board are rigid.
## Local space: -Z is the board's nose, +Y up, origin on the snow under the board.

const THIGH := 0.42
const SHIN := 0.42
const UPPER_ARM := 0.28
const FOREARM := 0.27
const STANCE_Z := 0.27

## Outfit of the default rider. `cut` is the jacket's pattern, `sleeves` the
## colour of each arm (left, right), `beard` 0 to 1 how much is painted on.
const DEFAULT_LOOK := {
	cut = "slash", jacket = Color(0.06, 0.20, 0.62), panel = Color(0.07, 0.07, 0.09), trim = Color(0.80, 0.09, 0.08),
	sleeves = [Color(0.06, 0.20, 0.62), Color(0.80, 0.09, 0.08)], cuff = Color(0.07, 0.07, 0.09),
	pants = Color(0.09, 0.09, 0.12), pants_panel = Color(0.06, 0.20, 0.62), stripe = Color(0.80, 0.09, 0.08), number = 7,
	glove = Color(0.10, 0.10, 0.12), boot = Color(0.13, 0.13, 0.16), boot_trim = Color(0.80, 0.09, 0.08),
	skin = Color(0.90, 0.68, 0.55), hat = Color(0.07, 0.15, 0.48), hat_trim = Color(0.80, 0.09, 0.08), hair = Color(0.33, 0.21, 0.12),
	beard = 0.35, tache = 0.0, goggles = Color(0.85, 0.42, 0.10), deck = Color(0.10, 0.10, 0.13), deck_accent = Color(0.93, 0.40, 0.07),
	base = Color(0.07, 0.07, 0.09),
}

var triangle_count := 0
var build := Vector3.ONE    ## Overall proportions, across the board, up and along it.

var _rig := Node3D.new()
var _parts := {}
var _bones := {}     # Name to bone, for the parts that are skinned.
var _skeleton := Skeleton3D.new()
var _mats := {}
var shadow_mat := Materials.shader("shadow")
var _edge := 0.0     # In board space, so it survives a switch of stance.
var _low := 0.0
var _load := 1.0
var _air := 0.0
var _brake := 0.0
var _wobble := 0.0
var _lean := 0.0
var _spin := 0.0
var _land := 0.0
var _time := 0.0
var _tumble := 0.0
var _down := 0.0
var _throw := 1.0    # Which way a caught edge throws the rider, in board space.
var _wind := 0.0
var _grab := {}      # Last grab, kept while the hand lets go.
var _hold := 0.0


func _init(look: Dictionary = DEFAULT_LOOK) -> void:
	add_child(_rig)
	_rig.add_child(_skeleton)
	_build(look)


# --- Posing -----------------------------------------------------------------

## Compress the legs, scaled 0 to 1. Called on touchdown.
func absorb(amount: float) -> void:
	_land = maxf(_land, amount)


## Turns the rider into a pale see-through copy, for the ghost.
func make_ghost() -> void:
	relight("ghost")


## Draws the rider with another shader, without the shadow cast on snow.
## Returns the materials.
func relight(shader: String) -> Array:
	for m: ShaderMaterial in _mats.values():
		m.shader = load("res://src/shaders/%s.gdshader" % shader)
	for part: Node3D in _parts.values():
		for m: Node in part.find_children("*", "MeshInstance3D", true, false) + ([part] if part is MeshInstance3D else []):
			if (m as MeshInstance3D).material_override == shadow_mat:
				(m as MeshInstance3D).visible = false
	return _mats.values()


func start_tumble(p: RiderPhysics) -> void:
	_tumble = 0.0
	_down = 1.0
	_throw = 1.0 if p.vel.dot(p.fwd.cross(p.up)) * p.stance >= 0.0 else -1.0


func stand() -> void:
	_tumble = 0.0
	_down = 0.0


func pose(p: RiderPhysics, lean: float, dt: float) -> void:
	_time += dt
	var k := func(rate: float) -> float: return 1.0 - exp(-rate * dt)
	var side := p.stance
	_edge = lerpf(_edge, p.edge * side, k.call(14.0))
	_low = lerpf(_low, p.low, k.call(12.0))
	_load = lerpf(_load, p.load, k.call(10.0))
	_brake = lerpf(_brake, p.braking, k.call(12.0))
	_air = lerpf(_air, 1.0 if p.state == RiderPhysics.State.AIR else 0.0, k.call(9.0))
	_wobble = lerpf(_wobble, clampf(p.wobble * 1.5, 0.0, 1.0), k.call(8.0))
	_lean = lerpf(_lean, lean, k.call(8.0))
	_spin = lerpf(_spin, p.spin_rate / 3.0, k.call(8.0))
	_land = maxf(_land - dt * 2.6, 0.0)
	_wind = lerpf(_wind, p.wind if p.state == RiderPhysics.State.GROUND else 0.0, k.call(12.0))
	if p.grab != "":
		_grab = Grabs.LIST[p.grab]
	_hold = move_toward(_hold, smoothstep(0.0, 1.0, p.grab_reach), dt * 9.0)
	var hold := _hold if not _grab.is_empty() else 0.0
	var crashed := p.state == RiderPhysics.State.CRASH
	_down = move_toward(_down, 1.0 if crashed else 0.0, dt * (6.0 if crashed else 2.2))

	# Whole-body lean into the turn. The board tips further than the hips.
	var speed_lean := clampf(p.speed / 20.0, 0.35, 1.0)
	var roll := -_edge * lerpf(0.62, 0.78, _low) * speed_lean * (1.0 - _air)
	roll += sin(_time * 13.0) * 0.16 * _wobble
	# Braking throws the board across the hill.
	var skid := _brake * 1.25 * (1.0 - _air) * (1.0 if _edge <= 0.05 else -1.0)
	_rig.transform = Transform3D(Basis(Vector3.UP, skid) * Basis(Vector3.BACK, roll), Vector3(0, absf(sin(roll)) * 0.13 + 0.03, 0))
	if _down > 0.0:
		_rig.transform = _tumble_xf(p, dt) * _rig.transform
	_rig.transform = _rig.transform * Transform3D(Basis.from_scale(build), Vector3.ZERO)

	# Joints are worked out for a regular stance facing +X, then `side` picks
	# which end of the board counts as the front.
	var crouch := clampf(_low * 0.85 + (_load - 1.0) * 0.16 + _land * 0.75 + _brake * 0.3 + absf(_edge) * 0.22, -0.12, 1.15)
	crouch = lerpf(crouch, 0.42 + _low * 0.5, _air)
	var hip_y := lerpf(0.80, 0.43, crouch)
	if hold > 0.0:
		hip_y = lerpf(hip_y, 0.42 + _grab.lift * 0.45, hold)
	var hip := Vector3(-0.05 - 0.17 * crouch, hip_y, 0.04 * side)
	hip.z += _lean * -0.10 * side * _air
	if skid != 0.0:
		hip.x -= 0.10 * _brake
	var bend := lerpf(0.22, 0.95, crouch) + 0.12 * _brake
	# Shoulders wind up against the coming spin, then lead it.
	var chest_yaw := 0.45 * side - clampf(_spin, -1.5, 1.5) * 0.30 + _wind * 0.85
	var tilt := 0.0
	var gear := Transform3D.IDENTITY     # Feet and board, pulled about by a grab.
	if hold > 0.0:
		bend = lerpf(bend, _grab.bend, hold)
		chest_yaw += _grab.twist * side * hold
		tilt = -_grab.side * side * hold
		gear = Transform3D(Basis(Vector3.BACK, _grab.tip * hold), Vector3(-_grab.back, _grab.lift, 0) * hold)
	var torso := Basis(Vector3.RIGHT, tilt) * Basis(Vector3.UP, chest_yaw) * Basis(Vector3.BACK, -bend)
	torso = Basis(Vector3.BACK, -roll * 0.30) * torso   # shoulders stay nearer level
	var chest := hip + torso * Vector3(0, 0.44, 0)
	_place("hips", hip, Basis(Vector3.UP, chest_yaw * 0.4) * Basis(Vector3.BACK, -bend * 0.35))
	_place("seat", hip, Basis(Vector3.UP, chest_yaw * 0.4) * Basis(Vector3.BACK, -bend * 0.35))
	_place("torso", hip, torso)

	# Head looks where the rider is going, whatever the body does.
	var neck := chest + torso * Vector3(0.015, 0.105, 0)
	var look := Basis(Vector3.UP, side * PI * 0.5 - side * 0.12 - _edge * 0.22 * side)
	look = look * Basis(Vector3.BACK, -0.10 - 0.22 * _air - 0.1 * _low)
	_place("head", neck, look)

	for s: int in [-1, 1]:
		var foot := gear * Vector3(0.0, 0.055, STANCE_Z * s)
		var toe := gear.basis * Basis(Vector3.UP, -0.22 * s)
		_place("boot%d" % s, foot, toe)
		var ankle := foot + gear.basis * Vector3(-0.02, 0.17, 0)
		var socket := hip + Vector3(0, -0.02, 0.095 * s)
		_limb("thigh%d" % s, "shin%d" % s, socket, ankle, Vector3(1.0, 0.1, 0.55 * s), THIGH, SHIN)

		# Arms. `ahead` is the hand nearer the direction of travel.
		var ahead := s == -side
		var shoulder := chest + torso * Vector3(-0.005, -0.035, 0.205 * s)
		var hand := Vector3(0.20, hip_y + 0.30, 0.56 * s) if ahead else Vector3(0.05, hip_y + 0.24, 0.52 * s)
		hand = hand.lerp(Vector3(0.36, hip_y + 0.22, 0.34 * s) if ahead else Vector3(-0.22, hip_y + 0.34, 0.50 * s), _low)
		# Into a turn the inside arm reaches for the snow and the other lifts.
		hand += Vector3(_edge * 0.18, -absf(_edge) * (0.16 if ahead else -0.12), 0)
		hand = hand.lerp(Vector3(0.12, hip_y + 0.52, 0.60 * s), _air * (0.75 - 0.5 * _low))
		hand.y += _brake * 0.15
		hand = Basis(Vector3.UP, _wind * 0.75) * hand
		# Arms come in to spin fast.
		hand = hand.lerp(Vector3(0.24, hip_y + 0.34, 0.24 * s), clampf(absf(_spin) - 0.6, 0.0, 1.0) * 0.8 * _air)
		if hold > 0.0:
			if (_grab.hand == Grabs.FRONT) == ahead:
				hand = hand.lerp(gear * Vector3(_grab.at.x, _grab.at.y, _grab.at.z * -side), hold)
			else:
				hand = hand.lerp(chest + Vector3(-0.10, 0.34, 0.42 * s), hold * 0.9)
		var flap := maxf(_wobble, _down)
		hand += Vector3(sin(_time * 17.0 + s), sin(_time * 14.0 + s * 2.0) * 1.3, cos(_time * 15.0 + s)) * 0.22 * flap
		_limb("arm%d" % s, "fore%d" % s, shoulder, hand, Vector3(-0.7, -0.7, 0.5 * s), UPPER_ARM, FOREARM)
	_place("board", gear.origin, gear.basis * Basis(Vector3.BACK, -_edge * 0.16 * (1.0 - _air)))


## Off the board: standing or sitting about, facing +X with the right hand at +Z.
## `kind` is one of IDLES, `eye` the direction to look in, `greet` 0 to 1 raises
## a hand. With `carry` the board stands on its tail under one arm.
const IDLES := {
	hips = {hip = Vector3(0, 0.975, 0.02), bend = 0.02, yaw = 0.10, feet = [Vector3(0.05, 0, -0.17), Vector3(-0.03, 0, 0.15)],
		hands = [Vector3(0.07, 1.04, -0.235), Vector3(0.07, 1.04, 0.255)], poles = [Vector3(-0.5, 0.1, -1.0), Vector3(-0.5, 0.1, 1.0)]},
	crossed = {hip = Vector3(-0.02, 0.965, 0), bend = -0.03, yaw = -0.12, feet = [Vector3(-0.02, 0, -0.20), Vector3(0.05, 0, 0.20)],
		hands = [Vector3(0.235, 1.215, 0.06), Vector3(0.215, 1.265, -0.05)], poles = [Vector3(0.1, -1.0, -0.8), Vector3(0.1, -1.0, 0.8)]},
	sit = {hip = Vector3(-0.04, 0.545, 0), bend = 0.42, yaw = 0.08, feet = [Vector3(0.44, 0, -0.20), Vector3(0.34, 0, 0.22)],
		hands = [Vector3(0.42, 0.70, -0.10), Vector3(0.40, 0.67, 0.14)], poles = [Vector3(-0.2, -0.3, -1.0), Vector3(-0.2, -0.3, 1.0)]},
	mug = {hip = Vector3(0, 0.970, -0.03), bend = 0.03, yaw = -0.15, feet = [Vector3(-0.02, 0, -0.14), Vector3(0.08, 0, 0.16)],
		hands = [Vector3(0.03, 0.93, -0.27), Vector3(0.265, 1.22, 0.13)], poles = [Vector3(-1.0, 0, -0.5), Vector3(-0.3, -1.0, 0.5)]},
	carry = {hip = Vector3(0, 0.970, -0.02), bend = 0.0, yaw = 0.06, feet = [Vector3(0.05, 0, -0.17), Vector3(-0.02, 0, 0.14)],
		hands = [Vector3(0.07, 1.04, -0.235), Vector3(0.10, 1.16, 0.35)], poles = [Vector3(-0.5, 0.1, -1.0), Vector3(-0.8, -0.2, 0.7)]},
}

func idle(kind: String, eye: Vector3, greet: float, now: float) -> void:
	var q: Dictionary = IDLES[kind]
	var carry := kind == "carry"
	var breath := sin(now * 1.7)
	var sway := sin(now * 0.55) * 0.012
	_rig.transform = Transform3D(Basis.from_scale(build), Vector3.ZERO)
	var hip: Vector3 = q.hip + Vector3(0, breath * 0.003, sway if kind != "sit" else 0.0)
	var torso := Basis(Vector3.UP, q.yaw + sway) * Basis(Vector3.BACK, -(q.bend + breath * 0.012 - greet * 0.05))
	var chest := hip + torso * Vector3(0, 0.44, 0)
	_place("hips", hip, Basis(Vector3.UP, q.yaw * 0.4))
	_place("seat", hip, Basis(Vector3.UP, q.yaw * 0.4) * Basis(Vector3.BACK, -q.bend * 0.3))
	_place("torso", hip, torso)
	var turn := clampf(atan2(-eye.z, eye.x), -1.15, 1.15)
	var nod := clampf(eye.y * 0.8, -0.35, 0.3) - 0.10 * sin(greet * PI)
	_place("head", chest + torso * Vector3(0.015, 0.105, 0), Basis(Vector3.UP, turn) * Basis(Vector3.BACK, nod + breath * 0.01))
	for i in 2:
		var s := i * 2 - 1
		var foot: Vector3 = q.feet[i]
		_place("boot%d" % s, foot, Basis(Vector3.UP, -0.24 * s))
		_limb("thigh%d" % s, "shin%d" % s, hip + Vector3(0, -0.02, 0.095 * s), foot + Vector3(-0.02, 0.17, 0), Vector3(1.0, 0.1, 0.35 * s), THIGH, SHIN)
		var hand: Vector3 = q.hands[i] + Vector3(0, breath * 0.004, sway)
		var pole: Vector3 = q.poles[i]
		var up := -1 if carry or kind == "mug" else 1    # the free hand
		if s == up and greet > 0.0:
			var wave := chest + Vector3(0.16, 0.36, (0.34 + 0.07 * sin(now * 11.0)) * s)
			var k := smoothstep(0.0, 1.0, minf(greet * 2.5, 1.0))
			hand = hand.lerp(wave, k)
			pole = pole.lerp(Vector3(-0.2, -0.8, 0.8 * s), k)
		_limb("arm%d" % s, "fore%d" % s, chest + torso * Vector3(-0.005, -0.035, 0.205 * s), hand, pole, UPPER_ARM, FOREARM)
	(_parts.board as Node3D).visible = carry
	if carry:
		_place("board", Vector3(-0.03, 0.90 / build.y, 0.40), Basis(Vector3.UP, 0.15) * Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0)))


## The board alone, for the rack.
static func board_only(look: Dictionary) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = _board(look).build()
	out.material_override = Materials.shader_tex("hut", RiderTextures.board(look))
	return out


## Thrown according to how the fall began, then laid out on one side, then up.
func _tumble_xf(p: RiderPhysics, dt: float) -> Transform3D:
	var crashed := p.state == RiderPhysics.State.CRASH
	var rate := clampf(p.speed * 0.85, 0.0, 12.0) if crashed else 0.0
	var rolls := p.fall == RiderPhysics.Fall.NOSE or p.fall == RiderPhysics.Fall.EDGE
	_tumble += rate * (1.0 if rolls else 0.45) * dt
	if rate < 5.0:
		_tumble = lerpf(_tumble, roundf(_tumble / TAU) * TAU, 1.0 - exp(-4.0 * dt))
	var laid := smoothstep(0.0, 1.0, _down)
	var over := 1.25 * laid * sin(minf(p.crash_time * 3.0, PI * 0.5))
	var spin: Basis
	match p.fall:
		RiderPhysics.Fall.NOSE:    # head first over the front of the board
			spin = Basis(Vector3.RIGHT, -_tumble * p.stance) * Basis(Vector3.BACK, over)
		RiderPhysics.Fall.EDGE:    # flipped sideways over the edge that caught
			spin = Basis(Vector3.BACK, -_tumble * _throw - over * _throw)
		RiderPhysics.Fall.TAIL:    # down on the back, turning slowly as it slides
			spin = Basis(Vector3.UP, _tumble) * Basis(Vector3.BACK, over * 1.1)
		_:                         # bounced off something, onto the front
			spin = Basis(Vector3.UP, -_tumble * 1.0) * Basis(Vector3.BACK, -over * 1.1)
	var pivot := Vector3(0, 0.55, 0)
	return Transform3D(spin, pivot * lerpf(1.0, 0.75, laid) - spin * pivot)


func _place(part: String, at: Vector3, basis: Basis) -> void:
	if _bones.has(part):
		_skeleton.set_bone_pose_position(_bones[part], at)
		_skeleton.set_bone_pose_rotation(_bones[part], basis.get_rotation_quaternion())
	else:
		(_parts[part] as Node3D).transform = Transform3D(basis, at)


## Two-bone reach from a to b, elbow or knee pointing towards `pole`.
func _limb(upper: String, lower: String, a: Vector3, b: Vector3, pole: Vector3, l1: float, l2: float) -> void:
	var to := b - a
	var d := clampf(to.length(), absf(l1 - l2) + 0.02, l1 + l2 - 0.004)
	var axis := to.normalized()
	b = a + axis * d
	var cos_a := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	var out := (pole - axis * pole.dot(axis)).normalized()
	var joint := a + axis * (l1 * cos_a) + out * (l1 * sqrt(1.0 - cos_a * cos_a))
	_bone(upper, a, joint, out)
	_bone(lower, joint, b, out)


func _bone(part: String, from: Vector3, to: Vector3, front: Vector3) -> void:
	var y := (from - to).normalized()
	var z := front.cross(y).normalized()
	_place(part, from, Basis(y.cross(z), y, z))


# --- Geometry ---------------------------------------------------------------

func _add(part: String, kit: MeshKit, sheet: String, over: Array = []) -> void:
	var m := MeshInstance3D.new()
	m.mesh = kit.build()
	m.material_override = _mats[sheet]
	# The same mesh again, flattened onto the snow by the shadow shader.
	var cast := MeshInstance3D.new()
	cast.mesh = m.mesh
	cast.material_override = shadow_mat
	cast.extra_cull_margin = 60.0
	if over.is_empty():
		_rig.add_child(m)
	else:
		# Skinned: `over` holds two bones and how far down the mesh the second starts.
		_skeleton.add_child(m)
		var skin := Skin.new()
		for i in 2:
			var bone := _skeleton.get_bone_count()
			_skeleton.add_bone(over[i])
			_bones[over[i]] = bone
			skin.add_bind(bone, Transform3D(Basis.IDENTITY, Vector3(0, over[2] * i, 0)))
		m.skin = skin
		m.extra_cull_margin = 2.0
		cast.skin = skin
		m.skeleton = NodePath("..")
		cast.skeleton = NodePath("../..")
	m.add_child(cast)
	_parts[part] = m
	triangle_count += kit.triangles()


func _build(c: Dictionary) -> void:
	var sheets := RiderTextures.make(c)
	for key: String in sheets:
		_mats[key] = Materials.textured(sheets[key], 0.8)
	var w := Color.WHITE
	var dim := Color(0.70, 0.70, 0.78)   # baked shade where parts tuck under others
	_add("board", _board(c), "board")

	# Jacket from the collar to a gathered hem. The chest is deepest at the
	# front, the back flat, and the waist follows the hips.
	var t := MeshKit.new()
	t.body([
		[Vector3(0.020, 0.605, 0), 0.066, 0.066, 0.068, dim, 1.0],
		[Vector3(0.012, 0.535, 0), 0.076, 0.082, 0.086, w, 1.0],
		[Vector3(0.002, 0.500, 0), 0.090, 0.104, 0.150, w, 1.0],
		[Vector3(0, 0.445, 0), 0.112, 0.122, 0.208, w, 1.0],
		[Vector3(0, 0.345, 0), 0.150, 0.126, 0.216, w, 1.0],
		[Vector3(0, 0.220, 0), 0.138, 0.118, 0.188, w, 1.0],
		[Vector3(0, 0.090, 0), 0.128, 0.116, 0.168, w, 0.6],
		[Vector3(0, -0.015, 0), 0.146, 0.146, 0.186, w, 0.2],
		[Vector3(0, -0.075, 0), 0.128, 0.134, 0.168, dim, 0.0],
	], 10, 0.82)
	_add("jacket", t, "torso", ["torso", "hips", 0.0])

	# Seat of the trousers, tucked up under the jacket.
	var seat := MeshKit.new()
	seat.loft([
		[Vector3(-0.005, 0.02, 0), 0.128, 0.165, dim],
		[Vector3(-0.010, -0.080, 0), 0.128, 0.165, w],
		[Vector3(-0.005, -0.155, 0), 0.080, 0.105, dim],
	], 6, false, true)
	_add("seat", seat, "hips")

	_add("head", _head(c), "head")

	for s: int in [-1, 1]:
		_add("boot%d" % s, _boot(), "boot")

		# Whole leg: heavy thigh, padded knee, calf behind the shin, loose cuff.
		var leg := MeshKit.new()
		leg.body([
			[Vector3(-0.005, 0.070, 0), 0.098, 0.122, 0.100, dim, 1.0],
			[Vector3(0, -0.130, 0), 0.108, 0.104, 0.102, w, 1.0],
			[Vector3(0, -0.335, 0), 0.082, 0.074, 0.080, w, 0.88],
			[Vector3(0, -0.420, 0), 0.090, 0.060, 0.080, Color(1.08, 1.08, 1.08), 0.5],
			[Vector3(0, -0.500, 0), 0.070, 0.074, 0.074, w, 0.12],
			[Vector3(0, -0.600, 0), 0.068, 0.098, 0.082, w, 0.0],
			[Vector3(0.005, -0.780, 0), 0.096, 0.104, 0.092, w, 0.0],
			[Vector3(0.005, -0.835, 0), 0.080, 0.090, 0.080, dim, 0.0],
		], 8, 0.88, false)
		_add("leg%d" % s, leg, "leg", ["thigh%d" % s, "shin%d" % s, THIGH])

		# Whole arm. +X is the elbow, so triceps are in front of biceps here.
		var arm := MeshKit.new()
		arm.uv_rect = Rect2(0, 0.03, 1, 0.67)
		arm.body([
			[Vector3(0, 0.070, 0), 0.040, 0.040, 0.040, w, 1.0],
			[Vector3(0, 0.030, 0), 0.082, 0.080, 0.080, w, 1.0],
			[Vector3(0, -0.060, 0), 0.086, 0.084, 0.080, w, 1.0],
			[Vector3(0, -0.215, 0), 0.066, 0.064, 0.064, w, 0.88],
			[Vector3(0, -0.280, 0), 0.070, 0.052, 0.062, w, 0.5],
			[Vector3(0, -0.350, 0), 0.064, 0.066, 0.064, w, 0.10],
			[Vector3(0, -0.480, 0), 0.050, 0.052, 0.050, w, 0.0],
		], 7, 0.9)
		# Gauntlet, then a gloved hand curled a little inwards.
		var at := Vector3(0, -UPPER_ARM, 0)
		arm.uv_rect = Rect2(0, 0.72, 1, 0.26)
		arm.body([
			[at + Vector3(0, -0.170, 0), 0.066, 0.066, 0.066, w, 0.0],
			[at + Vector3(0, -0.232, 0), 0.046, 0.046, 0.052, w, 0.0],
			[at + Vector3(0.004, -0.290, 0), 0.034, 0.036, 0.058, w, 0.0],
			[at + Vector3(0.020, -0.368, 0), 0.026, 0.024, 0.046, w, 0.0],
		], 6, 0.9, true, true)
		arm.uv_rect = Rect2(0.2, 0.86, 0.05, 0.02)
		arm.box(at + Vector3(0.036, -0.275, 0.034), Vector3(0.030, 0.075, 0.030), w, Basis(Vector3.BACK, 0.5))
		arm.follow(1)
		_add("arm%d" % s, arm, "arm%d" % s, ["arm%d" % s, "fore%d" % s, UPPER_ARM])


## Soft snowboard boot in its binding: tall cuff, instep, round toe, thick sole.
func _boot() -> MeshKit:
	var k := MeshKit.new()
	var w := Color.WHITE
	k.uv_rect = Rect2(0, 0, 1, 0.84)
	k.body([
		[Vector3(-0.02, 0.250, 0), 0.080, 0.080, 0.070, w, 1.0],
		[Vector3(-0.02, 0.135, 0), 0.090, 0.078, 0.066, w, 1.0],
		[Vector3(0.0, 0.080, 0), 0.142, 0.100, 0.070, w, 1.0],
		[Vector3(0.0, 0.028, 0), 0.172, 0.108, 0.076, w, 1.0],
		[Vector3(0.0, 0.0, 0), 0.164, 0.104, 0.072, w, 1.0],
	], 6, 0.85, false)
	k.bones.clear()
	k.weights.clear()
	k.uv_rect = RiderTextures.PLAIN
	var strap := Color(0.12, 0.12, 0.14)
	# Two straps over the foot and a low plate behind the heel.
	k.box(Vector3(0.075, 0.092, 0), Vector3(0.042, 0.040, 0.158), strap, Basis(Vector3.BACK, -0.5))
	k.box(Vector3(-0.112, 0.110, 0), Vector3(0.018, 0.170, 0.100), strap, Basis(Vector3.BACK, 0.10))
	return k


## Head faces +X. Natural size: square jaw, level brow, painted face.
func _head(c: Dictionary) -> MeshKit:
	var k := MeshKit.new()
	var w := Color.WHITE
	k.uv_rect = Rect2(0, 0, 1, 0.59)
	k.body([
		[Vector3(0.0, 0.235, 0), 0.098, 0.104, 0.080, w, 1.0],
		[Vector3(0.0, 0.158, 0), 0.107, 0.104, 0.083, w, 1.0],
		[Vector3(0.0, 0.128, 0), 0.098, 0.100, 0.082, w, 1.0],
		[Vector3(0.0, 0.072, 0), 0.100, 0.084, 0.074, w, 1.0],
		[Vector3(0.0, 0.030, 0), 0.097, 0.056, 0.062, w, 1.0],
		[Vector3(0.012, 0.004, 0), 0.074, 0.040, 0.040, Color(0.80, 0.76, 0.74), 1.0],
	], 12, 0.88, false, true)
	k.bones.clear()
	k.weights.clear()
	# Give the front half three quarters of the texture's width.
	for i in k.uvs.size():
		var u := k.uvs[i].x
		var m := minf(u, 1.0 - u)
		m = m * 1.5 if m < 0.25 else 0.375 + (m - 0.25) * 0.5
		k.uvs[i].x = m if u <= 0.5 else 1.0 - m
	# Nose wedge, sampled from the painted bridge.
	var tip := Vector3(0.132, 0.092, 0)
	for z: float in [-1.0, 1.0]:
		k.uv_rect = Rect2(0.005, 0.23, 0.0, 0.0) if z < 0.0 else Rect2(0.03, 0.27, 0.0, 0.0)
		var shade := w if z < 0.0 else Color(0.84, 0.80, 0.78)
		var a := k.vert(Vector3(0.099, 0.146, 0), shade)
		var b := k.vert(tip, shade)
		var d := k.vert(Vector3(0.094, 0.082, 0.021 * z), shade)
		if z < 0.0:
			k.tri(a, b, d)
		else:
			k.tri(a, d, b)
	# Ears, sampled from the cheek.
	if c.get("head", "beanie") != "helmet":
		k.uv_rect = Rect2(0.10, 0.36, 0.0, 0.0)
		for z: float in [-1.0, 1.0]:
			var i := k.vert(Vector3(0.016, 0.108, 0.080 * z), Color(0.80, 0.70, 0.68))
			k.vert(Vector3(-0.004, 0.158, 0.084 * z), w)
			k.vert(Vector3(-0.030, 0.142, 0.096 * z), w)
			k.vert(Vector3(-0.014, 0.100, 0.086 * z), w)
			for q: Array in [[0, 1, 2], [0, 2, 3]]:
				k.tri(i + q[0], i + q[1 if z < 0.0 else 2], i + q[2 if z < 0.0 else 1])
	# A thick neck, running down into the collar.
	k.uv_rect = Rect2(0.10, 0.42, 0.0, 0.0)
	k.loft([
		[Vector3(-0.012, 0.075, 0), 0.060, 0.058, Color(0.74, 0.68, 0.66)],
		[Vector3(-0.004, -0.060, 0), 0.050, 0.050, Color(0.55, 0.50, 0.50)],
	], 6, false, false)
	_headgear(k, c)
	return k


## What tells riders apart at a distance: beanie, helmet, bobble hat, or a
## headband over short hair.
func _headgear(k: MeshKit, c: Dictionary) -> void:
	var w := Color.WHITE
	var kind: String = c.get("head", "beanie")
	var fat := 1.0
	var flat := 0.026 if kind == "band" else 0.0    # hair lies lower than wool
	k.uv_rect = Rect2(0, 0.60, 1, 0.26)
	if kind == "helmet":
		fat = 1.20
		k.loft([
			[Vector3(-0.018, 0.342, 0), 0.058, 0.054, w],
			[Vector3(-0.014, 0.305, 0), 0.108, 0.098, w],
			[Vector3(-0.012, 0.235, 0), 0.134, 0.116, w],
			[Vector3(-0.014, 0.160, 0), 0.132, 0.114, w],
		], 10, true, true)
		# Hard ear covers.
		k.uv_rect = Rect2(0.3, 0.84, 0.05, 0.02)
		for z: float in [-1.0, 1.0]:
			k.box(Vector3(-0.012, 0.115, 0.092 * z), Vector3(0.085, 0.11, 0.035), w)
	else:
		k.loft([
			[Vector3(-0.022, 0.318 - flat, 0), 0.028, 0.026, w],
			[Vector3(-0.012, 0.296 - flat, 0), 0.074, 0.064, w],
			[Vector3(-0.002, 0.240 - flat * 0.3, 0), 0.106, 0.090, w],
			[Vector3(0.0, 0.165, 0), 0.113, 0.093, w],
		], 10, true, true)
	if kind == "bobble":
		k.uv_rect = RiderTextures.PLAIN
		k.loft([[Vector3(-0.024, 0.405, 0), 0.012, 0.012, c.hat_trim], [Vector3(-0.024, 0.362, 0), 0.050, 0.050, c.hat_trim],
			[Vector3(-0.024, 0.316, 0), 0.014, 0.014, (c.hat_trim as Color).darkened(0.3)]], 5, false, false)
	elif kind == "band":
		return    # goggles stay in the pocket
	# Goggles pushed up on the hat.
	for i in 4:
		var a0 := deg_to_rad(-56.0 + i * 28.0)
		var a1 := a0 + deg_to_rad(28.0)
		var p := func(a: float, y: float, r: float) -> Vector3: return Vector3(cos(a) * (0.108 * fat + r), y, sin(a) * (0.090 * fat + r))
		k.uv_rect = Rect2(0.36 * (3 - i) / 4.0, 0.885, 0.09, 0.105)
		k.face(p.call(a1, 0.262, 0.020), p.call(a0, 0.262, 0.020), p.call(a0, 0.212, 0.026), p.call(a1, 0.212, 0.026), w)
		k.uv_rect = RiderTextures.PLAIN
		var rim := Color(0.09, 0.09, 0.11)
		k.face(p.call(a0, 0.262, 0.020), p.call(a1, 0.262, 0.020), p.call(a1, 0.272, -0.012), p.call(a0, 0.272, -0.012), rim)
		k.face(p.call(a1, 0.212, 0.026), p.call(a0, 0.212, 0.026), p.call(a0, 0.202, -0.004), p.call(a1, 0.202, -0.004), rim)


## Twin-tip deck with raised ends, painted topsheet and dark base.
static func _board(c: Dictionary) -> MeshKit:
	var k := MeshKit.new()
	# z, half width, lift
	var st := [[-0.80, 0.050, 0.110], [-0.755, 0.105, 0.080], [-0.66, 0.140, 0.032], [-0.52, 0.145, 0.004], [-0.18, 0.128, 0.0],
		[0.18, 0.128, 0.0], [0.52, 0.145, 0.004], [0.66, 0.140, 0.032], [0.755, 0.105, 0.080], [0.80, 0.050, 0.110]]
	# Nose is at -Z. x: length, y: width, z: how much of the width the tail keeps.
	var shape: Vector3 = c.get("shape", Vector3.ONE)
	for q: Array in st:
		q[1] *= shape.y * (lerpf(1.0, shape.z, smoothstep(0.1, 0.7, q[0])))
		q[0] *= shape.x
	var end: float = st[-1][0]
	var thick := 0.024
	var dn := Vector3(0, -thick, 0)
	for i in st.size() - 1:
		var a: Array = st[i]
		var b: Array = st[i + 1]
		var la := Vector3(-a[1], a[2] + thick, a[0])
		var ra := Vector3(a[1], a[2] + thick, a[0])
		var lb := Vector3(-b[1], b[2] + thick, b[0])
		var rb := Vector3(b[1], b[2] + thick, b[0])
		k.uv_rect = Rect2(0, 0, 1, 1)
		var top := k.verts.size()
		k.face(la, ra, rb, lb, Color.WHITE)
		for q in range(top, top + 4):
			k.uvs[q] = Vector2(0.5 + k.verts[q].x / 0.31, 0.5 + k.verts[q].z / (1.64 * shape.x))
		k.uv_rect = RiderTextures.PLAIN
		k.face(ra + dn, la + dn, lb + dn, rb + dn, c.base)
		k.face(la + dn, la, lb, lb + dn, c.base)
		k.face(ra, ra + dn, rb + dn, rb, c.base)
	k.face(Vector3(0.05, 0.134, -end), Vector3(-0.05, 0.134, -end), Vector3(-0.05, 0.11, -end), Vector3(0.05, 0.11, -end), c.base)
	k.face(Vector3(-0.05, 0.134, end), Vector3(0.05, 0.134, end), Vector3(0.05, 0.11, end), Vector3(-0.05, 0.11, end), c.base)
	return k
