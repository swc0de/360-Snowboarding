class_name RiderModel
extends Node3D
## A segmented low-poly rider posed entirely in code from the physics state.
## Local space: -Z is the board's nose, +Y up, origin on the snow under the board.

const THIGH := 0.40
const SHIN := 0.40
const UPPER_ARM := 0.27
const FOREARM := 0.27
const STANCE_Z := 0.27

## Cobalt shell with bone sleeves, charcoal trousers, burnt-orange trim.
const DEFAULT_LOOK := {
	jacket = Color(0.09, 0.24, 0.66), sleeve = Color(0.86, 0.85, 0.80), stripe = Color(0.93, 0.40, 0.07),
	pants = Color(0.21, 0.22, 0.27), glove = Color(0.11, 0.11, 0.14), boot = Color(0.78, 0.78, 0.76),
	skin = Color(0.87, 0.64, 0.50), hat = Color(0.17, 0.18, 0.24), hair = Color(0.30, 0.18, 0.11),
	goggles = Color(0.80, 0.42, 0.12), deck = Color(0.10, 0.10, 0.13), deck_accent = Color(0.93, 0.40, 0.07),
	base = Color(0.07, 0.07, 0.09),
}

var triangle_count := 0
var build := Vector3.ONE    ## Overall proportions, across the board, up and along it.

var _rig := Node3D.new()
var _parts := {}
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
	_build(look)


# --- Posing -----------------------------------------------------------------

## Compress the legs, scaled 0 to 1. Called on touchdown.
func absorb(amount: float) -> void:
	_land = maxf(_land, amount)


## Turns the rider into a pale see-through copy, for the ghost.
func make_ghost() -> void:
	for m: ShaderMaterial in _mats.values():
		m.shader = load("res://src/shaders/ghost.gdshader")
	for part: Node3D in _parts.values():
		for m: Node in part.find_children("*", "MeshInstance3D", true, false) + ([part] if part is MeshInstance3D else []):
			if (m as MeshInstance3D).material_override == shadow_mat:
				(m as MeshInstance3D).visible = false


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
	var hip_y := lerpf(0.76, 0.42, crouch)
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
	_place("torso", hip, torso)

	# Head looks where the rider is going, whatever the body does.
	var neck := chest + torso * Vector3(0.01, 0.07, 0)
	var look := Basis(Vector3.UP, side * PI * 0.5 - side * 0.12 - _edge * 0.22 * side)
	look = look * Basis(Vector3.BACK, -0.10 - 0.22 * _air - 0.1 * _low)
	_place("head", neck, look)

	for s: int in [-1, 1]:
		var foot := gear * Vector3(0.0, 0.055, STANCE_Z * s)
		var toe := gear.basis * Basis(Vector3.UP, -0.22 * s)
		_place("boot%d" % s, foot, toe)
		var ankle := foot + gear.basis * Vector3(-0.02, 0.17, 0)
		var socket := hip + Vector3(0, -0.02, 0.10 * s)
		_limb("thigh%d" % s, "shin%d" % s, socket, ankle, Vector3(1.0, 0.1, 0.55 * s), THIGH, SHIN)

		# Arms. `ahead` is the hand nearer the direction of travel.
		var ahead := s == -side
		var shoulder := chest + torso * Vector3(0.0, -0.03, 0.20 * s)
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

func _add(part: String, kit: MeshKit, sheet: String) -> void:
	var m := MeshInstance3D.new()
	m.mesh = kit.build()
	m.material_override = _mats[sheet]
	_rig.add_child(m)
	_parts[part] = m
	# The same mesh again, flattened onto the snow by the shadow shader.
	var cast := MeshInstance3D.new()
	cast.mesh = m.mesh
	cast.material_override = shadow_mat
	cast.extra_cull_margin = 60.0
	m.add_child(cast)
	triangle_count += kit.triangles()


func _build(c: Dictionary) -> void:
	var sheets := RiderTextures.make(c)
	for key: String in sheets:
		_mats[key] = Materials.textured(sheets[key], 0.8)
	var w := Color.WHITE
	var dim := Color(0.72, 0.72, 0.80)   # baked shade where parts tuck under others
	_add("board", _board(c), "board")

	var hips := MeshKit.new()
	hips.loft([
		[Vector3(0, 0.10, 0), 0.115, 0.145, dim],
		[Vector3(0, 0.00, 0), 0.142, 0.178, w],
		[Vector3(0, -0.12, 0), 0.115, 0.160, dim],
	], 8, false, true)
	_add("hips", hips, "hips")

	# Loose jacket: natural shoulders, blouson hem, stand-up collar.
	var t := MeshKit.new()
	t.loft([
		[Vector3(0.015, 0.555, 0), 0.072, 0.070, dim],
		[Vector3(0.01, 0.495, 0), 0.082, 0.088, w],
		[Vector3(0, 0.455, 0), 0.105, 0.185, w],
		[Vector3(0, 0.37, 0), 0.135, 0.222, w],
		[Vector3(0.01, 0.23, 0), 0.142, 0.205, w],
		[Vector3(0.0, 0.05, 0), 0.158, 0.200, w],
		[Vector3(-0.01, -0.07, 0), 0.150, 0.188, dim],
	], 9)
	_add("torso", t, "torso")

	_add("head", _head(c), "head")

	for s: int in [-1, 1]:
		var boot := MeshKit.new()
		boot.loft([
			[Vector3(-0.02, 0.24, 0), 0.075, 0.066, w],
			[Vector3(-0.01, 0.10, 0), 0.080, 0.066, w],
			[Vector3(0.025, 0.055, 0), 0.142, 0.068, w],
			[Vector3(0.025, 0.0, 0), 0.148, 0.074, w],
		], 6, true, false)
		boot.uv_rect = RiderTextures.PLAIN
		boot.box(Vector3(0.05, 0.095, 0), Vector3(0.10, 0.03, 0.155), c.glove)
		boot.box(Vector3(-0.10, 0.12, 0), Vector3(0.035, 0.17, 0.11), c.glove)
		_add("boot%d" % s, boot, "boot")

		# Baggy trousers that bunch over the boot.
		var thigh := MeshKit.new()
		thigh.loft([
			[Vector3(0, 0.05, 0), 0.105, 0.105, dim],
			[Vector3(0, -0.14, 0), 0.112, 0.106, w],
			[Vector3(0.008, -0.31, 0), 0.098, 0.094, w],
			[Vector3(0.012, -THIGH - 0.03, 0), 0.090, 0.088, w],
		], 6, false, false)
		_add("thigh%d" % s, thigh, "thigh")
		var shin := MeshKit.new()
		shin.loft([
			[Vector3(0.008, 0.05, 0), 0.086, 0.086, w],
			[Vector3(0, -0.08, 0), 0.098, 0.092, w],
			[Vector3(-0.01, -0.24, 0), 0.106, 0.102, w],
			[Vector3(0, -SHIN + 0.05, 0), 0.122, 0.112, w],
			[Vector3(0.01, -SHIN - 0.01, 0), 0.112, 0.100, dim],
		], 6, false, true)
		_add("shin%d" % s, shin, "shin")

		var arm := MeshKit.new()
		arm.loft([
			[Vector3(0, 0.065, 0), 0.055, 0.055, w],
			[Vector3(0, 0.01, 0), 0.088, 0.086, w],
			[Vector3(0, -0.13, 0), 0.078, 0.076, w],
			[Vector3(0, -UPPER_ARM - 0.02, 0), 0.068, 0.068, w],
		], 6, true, false)
		_add("arm%d" % s, arm, "arm")
		var fore := MeshKit.new()
		fore.uv_rect = Rect2(0, 0, 1, 0.49)
		fore.loft([
			[Vector3(0, 0.03, 0), 0.067, 0.067, w],
			[Vector3(0, -0.12, 0), 0.068, 0.068, w],
			[Vector3(0, -0.20, 0), 0.056, 0.056, w],
		], 6, false, false)
		# Gauntlet cuff, then a gloved hand curled a little inwards.
		fore.uv_rect = Rect2(0, 0.51, 1, 0.46)
		fore.loft([
			[Vector3(0, -0.175, 0), 0.066, 0.068, w],
			[Vector3(0, -0.235, 0), 0.052, 0.056, w],
			[Vector3(0.005, -0.295, 0), 0.036, 0.058, w],
			[Vector3(0.022, -0.365, 0), 0.026, 0.044, w],
		], 6)
		fore.uv_rect = Rect2(0.1, 0.72, 0.1, 0.05)
		fore.box(Vector3(0.038, -0.275, 0.034), Vector3(0.032, 0.075, 0.032), w, Basis(Vector3.BACK, 0.5))
		_add("fore%d" % s, fore, "fore")


## Head faces +X. Natural size, painted face, beanie with goggles pushed up.
func _head(c: Dictionary) -> MeshKit:
	var k := MeshKit.new()
	var w := Color.WHITE
	k.uv_rect = Rect2(0, 0, 1, 0.59)
	k.loft([
		[Vector3(0.0, 0.235, 0), 0.096, 0.078, w],
		[Vector3(0.002, 0.165, 0), 0.103, 0.081, w],
		[Vector3(0.006, 0.105, 0), 0.099, 0.079, w],
		[Vector3(0.016, 0.055, 0), 0.090, 0.066, w],
		[Vector3(0.030, 0.012, 0), 0.066, 0.040, w],
	], 12, false, true)
	# Give the front half three quarters of the texture's width.
	for i in k.uvs.size():
		var u := k.uvs[i].x
		var m := minf(u, 1.0 - u)
		m = m * 1.5 if m < 0.25 else 0.375 + (m - 0.25) * 0.5
		k.uvs[i].x = m if u <= 0.5 else 1.0 - m
	# Nose wedge, sampled from the painted bridge.
	var tip := Vector3(0.128, 0.098, 0)
	for z: float in [-1.0, 1.0]:
		k.uv_rect = Rect2(0.005, 0.23, 0.0, 0.0) if z < 0.0 else Rect2(0.03, 0.27, 0.0, 0.0)
		var shade := w if z < 0.0 else Color(0.84, 0.80, 0.78)
		var a := k.vert(Vector3(0.102, 0.145, 0), shade)
		var b := k.vert(tip, shade)
		var d := k.vert(Vector3(0.095, 0.090, 0.018 * z), shade)
		if z < 0.0:
			k.tri(a, b, d)
		else:
			k.tri(a, d, b)
	# Neck.
	k.uv_rect = Rect2(0.10, 0.42, 0.0, 0.0)
	k.loft([
		[Vector3(-0.012, 0.07, 0), 0.052, 0.050, Color(0.72, 0.66, 0.64)],
		[Vector3(-0.015, -0.05, 0), 0.056, 0.056, Color(0.55, 0.50, 0.50)],
	], 6, false, false)
	_headgear(k, c)
	return k


## What tells riders apart at a distance: beanie, helmet, bobble hat with two
## bunches, or a headband with a long plait.
func _headgear(k: MeshKit, c: Dictionary) -> void:
	var w := Color.WHITE
	var kind: String = c.get("head", "beanie")
	var fat := 1.0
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
			[Vector3(-0.022, 0.318, 0), 0.028, 0.026, w],
			[Vector3(-0.012, 0.296, 0), 0.074, 0.064, w],
			[Vector3(-0.002, 0.240, 0), 0.106, 0.090, w],
			[Vector3(0.0, 0.165, 0), 0.113, 0.093, w],
		], 10, true, true)
	var hair := (c.hair as Color).lightened(0.10)
	if kind == "bobble":
		k.uv_rect = RiderTextures.PLAIN
		k.loft([[Vector3(-0.024, 0.405, 0), 0.012, 0.012, (c.sleeve as Color).lightened(0.4)], [Vector3(-0.024, 0.362, 0), 0.050, 0.050, c.stripe],
			[Vector3(-0.024, 0.316, 0), 0.014, 0.014, c.stripe]], 5, false, false)
		for z: float in [-1.0, 1.0]:
			k.loft([[Vector3(-0.030, 0.150, 0.088 * z), 0.022, 0.022, hair], [Vector3(-0.036, 0.055, 0.112 * z), 0.036, 0.034, hair],
				[Vector3(-0.030, -0.060, 0.118 * z), 0.008, 0.008, hair.darkened(0.3)]], 4, false, false)
	elif kind == "band":
		k.uv_rect = RiderTextures.PLAIN
		k.loft([[Vector3(-0.108, 0.190, 0), 0.030, 0.034, hair], [Vector3(-0.150, 0.070, 0), 0.036, 0.040, hair.darkened(0.12)],
			[Vector3(-0.168, -0.080, 0), 0.030, 0.032, hair], [Vector3(-0.176, -0.180, 0), 0.007, 0.007, hair.darkened(0.3)]], 5, false, false)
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
func _board(c: Dictionary) -> MeshKit:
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
