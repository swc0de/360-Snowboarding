class_name RiderModel
extends Node3D
## A segmented low-poly rider posed entirely in code from the physics state.
## Local space: -Z is the board's nose, +Y up, origin on the snow under the board.

const THIGH := 0.40
const SHIN := 0.40
const UPPER_ARM := 0.27
const FOREARM := 0.27
const STANCE_Z := 0.27

## Bold original outfit: tangerine shell, teal yoke, navy trousers.
const DEFAULT_LOOK := {
	jacket = Color(1.0, 0.42, 0.06), yoke = Color(0.04, 0.58, 0.60), stripe = Color(1.0, 0.90, 0.25),
	pants = Color(0.14, 0.17, 0.42), glove = Color(0.10, 0.10, 0.16), boot = Color(0.86, 0.86, 0.92),
	skin = Color(0.86, 0.60, 0.44), hat = Color(0.04, 0.58, 0.60), hat_band = Color(1.0, 0.90, 0.25),
	hair = Color(0.32, 0.14, 0.10), goggles = Color(0.98, 0.60, 0.12),
	deck = Color(0.92, 0.14, 0.42), deck_accent = Color(1.0, 0.88, 0.20), base = Color(0.10, 0.12, 0.30),
}

var triangle_count := 0

var _rig := Node3D.new()
var _parts := {}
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


func _init(look: Dictionary = DEFAULT_LOOK) -> void:
	add_child(_rig)
	_build(look)


# --- Posing -----------------------------------------------------------------

## Compress the legs, scaled 0 to 1. Called on touchdown.
func absorb(amount: float) -> void:
	_land = maxf(_land, amount)


func start_tumble() -> void:
	_tumble = 0.0
	_down = 1.0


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

	# Joints are worked out for a regular stance facing +X, then `side` picks
	# which end of the board counts as the front.
	var crouch := clampf(_low * 0.85 + (_load - 1.0) * 0.16 + _land * 0.75 + _brake * 0.3 + absf(_edge) * 0.22, -0.12, 1.15)
	crouch = lerpf(crouch, 0.42 + _low * 0.5, _air)
	var hip_y := lerpf(0.83, 0.42, crouch)
	var hip := Vector3(-0.05 - 0.17 * crouch, hip_y, 0.04 * side)
	hip.z += _lean * -0.10 * side * _air
	if skid != 0.0:
		hip.x -= 0.10 * _brake
	var bend := lerpf(0.22, 0.95, crouch) + 0.12 * _brake
	var chest_yaw := (0.45 + _spin * 0.5) * side
	var torso := Basis(Vector3.UP, chest_yaw) * Basis(Vector3.BACK, -bend)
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
		var foot := Vector3(0.0, 0.055, STANCE_Z * s)
		var toe := Basis(Vector3.UP, -0.22 * s)
		_place("boot%d" % s, foot, toe)
		var ankle := foot + Vector3(-0.02, 0.17, 0)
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
		var flap := maxf(_wobble, _down)
		hand += Vector3(sin(_time * 17.0 + s), sin(_time * 14.0 + s * 2.0) * 1.3, cos(_time * 15.0 + s)) * 0.22 * flap
		_limb("arm%d" % s, "fore%d" % s, shoulder, hand, Vector3(-0.7, -0.7, 0.5 * s), UPPER_ARM, FOREARM)
	_place("board", Vector3.ZERO, Basis(Vector3.BACK, -_edge * 0.16 * (1.0 - _air)))


## Cartwheel, then slide to rest on one side, then get up.
func _tumble_xf(p: RiderPhysics, dt: float) -> Transform3D:
	var rate := clampf(p.speed * 0.85, 0.0, 12.0) if p.state == RiderPhysics.State.CRASH else 0.0
	_tumble += rate * dt
	var rest := roundf(_tumble / TAU) * TAU + 0.0
	if rate < 5.0:
		_tumble = lerpf(_tumble, rest, 1.0 - exp(-4.0 * dt))
	var laid := smoothstep(0.0, 1.0, _down)
	var spin := Basis(Vector3.RIGHT, -_tumble) * Basis(Vector3.BACK, 1.25 * laid * sin(minf(p.crash_time * 3.0, PI * 0.5)))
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

func _add(part: String, kit: MeshKit) -> void:
	var m := MeshInstance3D.new()
	m.mesh = kit.build()
	m.material_override = Materials.prop(0.0, 0.8)
	_rig.add_child(m)
	_parts[part] = m
	triangle_count += kit.triangles()


func _build(c: Dictionary) -> void:
	_add("board", _board(c))

	var hips := MeshKit.new()
	hips.loft([
		[Vector3(0, 0.10, 0), 0.120, 0.150, c.pants],
		[Vector3(0, 0.00, 0), 0.165, 0.195, c.pants],
		[Vector3(0, -0.10, 0), 0.120, 0.165, (c.pants as Color).darkened(0.2)],
	], 8)
	_add("hips", hips)

	# Oversized shell: flared hem, stripe, contrasting yoke and high collar.
	var t := MeshKit.new()
	t.loft([
		[Vector3(0.02, 0.535, 0), 0.085, 0.090, c.yoke],
		[Vector3(0, 0.485, 0), 0.115, 0.165, c.yoke],
		[Vector3(0, 0.42, 0), 0.165, 0.250, c.yoke],
		[Vector3(0.01, 0.325, 0), 0.190, 0.262, c.yoke],
		[Vector3(0.01, 0.324, 0), 0.191, 0.263, c.stripe],
		[Vector3(0.01, 0.275, 0), 0.192, 0.258, c.stripe],
		[Vector3(0.01, 0.274, 0), 0.192, 0.258, c.jacket],
		[Vector3(0.0, 0.10, 0), 0.185, 0.235, c.jacket],
		[Vector3(-0.01, -0.07, 0), 0.232, 0.275, (c.jacket as Color).darkened(0.12)],
	], 8)
	# Chest number panel and pocket flaps, so the front reads at a distance.
	t.box(Vector3(0.198, 0.17, 0.0), Vector3(0.02, 0.13, 0.17), Color(0.97, 0.97, 1.0), Basis(Vector3.RIGHT, 0.2))
	for z: float in [-0.13, 0.13]:
		t.box(Vector3(0.195, 0.0, z), Vector3(0.03, 0.06, 0.11), (c.jacket as Color).darkened(0.3))
	_add("torso", t)

	_add("head", _head(c))

	for s: int in [-1, 1]:
		var boot := MeshKit.new()
		boot.loft([
			[Vector3(-0.02, 0.24, 0), 0.085, 0.075, c.boot],
			[Vector3(-0.01, 0.10, 0), 0.090, 0.075, c.boot],
			[Vector3(0.025, 0.055, 0), 0.150, 0.080, (c.boot as Color).darkened(0.1)],
			[Vector3(0.025, 0.0, 0), 0.155, 0.085, (c.boot as Color).darkened(0.55)],
		], 6, true, false, 0.5)
		boot.box(Vector3(0.05, 0.095, 0), Vector3(0.10, 0.03, 0.17), c.stripe)
		boot.box(Vector3(-0.10, 0.12, 0), Vector3(0.035, 0.17, 0.12), c.glove)
		_add("boot%d" % s, boot)

		var pants: Color = c.pants
		var thigh := MeshKit.new()
		thigh.loft([
			[Vector3(0, 0.04, 0), 0.115, 0.115, pants],
			[Vector3(0, -0.18, 0), 0.112, 0.108, pants],
			[Vector3(0, -THIGH - 0.02, 0), 0.095, 0.092, pants],
		], 6)
		_add("thigh%d" % s, thigh)
		var shin := MeshKit.new()
		shin.loft([
			[Vector3(0, 0.05, 0), 0.092, 0.090, pants],
			[Vector3(0, -0.04, 0), 0.100, 0.096, pants.lightened(0.10)],
			[Vector3(0, -0.24, 0), 0.105, 0.105, pants],
			[Vector3(0, -SHIN + 0.02, 0), 0.128, 0.122, pants.darkened(0.15)],
		], 6)
		shin.box(Vector3(0.092, -0.02, 0), Vector3(0.05, 0.12, 0.11), c.stripe)
		_add("shin%d" % s, shin)

		var arm := MeshKit.new()
		arm.loft([
			[Vector3(0, 0.07, 0), 0.075, 0.075, c.yoke],
			[Vector3(0, 0.0, 0), 0.098, 0.098, c.yoke],
			[Vector3(0, -0.13, 0), 0.092, 0.092, c.yoke],
			[Vector3(0, -0.131, 0), 0.092, 0.092, c.jacket],
			[Vector3(0, -UPPER_ARM - 0.02, 0), 0.082, 0.082, c.jacket],
		], 6)
		_add("arm%d" % s, arm)
		var fore := MeshKit.new()
		fore.loft([
			[Vector3(0, 0.03, 0), 0.080, 0.080, c.jacket],
			[Vector3(0, -0.17, 0), 0.084, 0.084, c.jacket],
			[Vector3(0, -0.171, 0), 0.090, 0.090, c.stripe],
			[Vector3(0, -0.215, 0), 0.090, 0.090, c.stripe],
		], 6)
		# Mitten hands, deliberately large.
		fore.loft([
			[Vector3(0, -0.20, 0), 0.062, 0.070, c.glove],
			[Vector3(0, -0.27, 0), 0.066, 0.094, c.glove],
			[Vector3(0.01, -0.36, 0), 0.050, 0.070, c.glove],
		], 6)
		fore.box(Vector3(0.05, -0.265, 0.04), Vector3(0.05, 0.09, 0.05), c.glove, Basis(Vector3.BACK, 0.5))
		_add("fore%d" % s, fore)


## Head faces +X. Beanie, goggles and a loose ponytail.
func _head(c: Dictionary) -> MeshKit:
	var k := MeshKit.new()
	k.loft([
		[Vector3(0.0, 0.26, 0), 0.128, 0.120, c.skin],
		[Vector3(0.01, 0.16, 0), 0.135, 0.122, c.skin],
		[Vector3(0.02, 0.07, 0), 0.112, 0.098, c.skin],
		[Vector3(0.02, 0.01, 0), 0.066, 0.062, (c.skin as Color).darkened(0.18)],
	], 8, false, true)
	for i in k.verts.size():
		if k.verts[i].x < 0.02:
			k.colors[i] = c.hair
	k.box(Vector3(0.150, 0.135, 0), Vector3(0.04, 0.05, 0.035), c.skin)
	k.loft([
		[Vector3(-0.03, 0.405, 0), 0.040, 0.040, c.hat],
		[Vector3(-0.02, 0.375, 0), 0.105, 0.105, c.hat],
		[Vector3(0, 0.30, 0), 0.150, 0.145, c.hat],
		[Vector3(0, 0.299, 0), 0.158, 0.152, c.hat_band],
		[Vector3(0, 0.235, 0), 0.158, 0.152, c.hat_band],
	], 8, true, true)
	k.loft([
		[Vector3(-0.04, 0.47, 0), 0.03, 0.03, c.hat_band],
		[Vector3(-0.04, 0.435, 0), 0.055, 0.055, c.hat_band],
		[Vector3(-0.04, 0.395, 0), 0.03, 0.03, c.hat_band],
	], 5, true, false)
	# Goggles wrap round the brow, strap behind.
	k.box(Vector3(0.128, 0.195, 0), Vector3(0.055, 0.085, 0.20), Color(0.12, 0.12, 0.20))
	k.box(Vector3(0.152, 0.197, 0), Vector3(0.03, 0.055, 0.165), c.goggles)
	for z: float in [-0.125, 0.125]:
		k.box(Vector3(0.02, 0.20, z), Vector3(0.20, 0.035, 0.02), Color(0.12, 0.12, 0.20))
	k.loft([
		[Vector3(-0.13, 0.21, 0), 0.040, 0.050, c.hair],
		[Vector3(-0.19, 0.10, 0), 0.050, 0.060, c.hair],
		[Vector3(-0.21, -0.06, 0), 0.015, 0.02, c.hair],
	], 5)
	return k


## Twin-tip deck with raised ends, painted topsheet and dark base.
func _board(c: Dictionary) -> MeshKit:
	var k := MeshKit.new()
	# z, half width, lift
	var st := [[-0.80, 0.050, 0.110], [-0.755, 0.105, 0.080], [-0.66, 0.140, 0.032], [-0.52, 0.145, 0.004], [-0.18, 0.128, 0.0],
		[0.18, 0.128, 0.0], [0.52, 0.145, 0.004], [0.66, 0.140, 0.032], [0.755, 0.105, 0.080], [0.80, 0.050, 0.110]]
	var thick := 0.024
	for i in st.size() - 1:
		var a: Array = st[i]
		var b: Array = st[i + 1]
		var la := Vector3(-a[1], a[2] + thick, a[0])
		var ra := Vector3(a[1], a[2] + thick, a[0])
		var lb := Vector3(-b[1], b[2] + thick, b[0])
		var rb := Vector3(b[1], b[2] + thick, b[0])
		var dn := Vector3(0, -thick, 0)
		# Slanted two-colour graphic: the seam crosses the deck diagonally.
		var fa := clampf(0.5 + float(a[0]) * 0.75, 0.0, 1.0)
		var fb := clampf(0.5 + float(b[0]) * 0.75, 0.0, 1.0)
		var ma := la.lerp(ra, fa)
		var mb := lb.lerp(rb, fb)
		k.face(la, ma, mb, lb, c.deck)
		k.face(ma, ra, rb, mb, c.deck_accent)
		k.face(ra + dn, la + dn, lb + dn, rb + dn, c.base)
		k.face(la + dn, la, lb, lb + dn, c.base)
		k.face(ra, ra + dn, rb + dn, rb, c.base)
	k.face(Vector3(0.05, 0.134, -0.80), Vector3(-0.05, 0.134, -0.80), Vector3(-0.05, 0.11, -0.80), Vector3(0.05, 0.11, -0.80), c.base)
	k.face(Vector3(-0.05, 0.134, 0.80), Vector3(0.05, 0.134, 0.80), Vector3(0.05, 0.11, 0.80), Vector3(-0.05, 0.11, 0.80), c.base)
	return k
