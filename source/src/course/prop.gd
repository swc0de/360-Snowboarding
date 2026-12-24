class_name Prop
extends RefCounted
## One thing standing on the slope, built upright in its own space: +X across
## the piste, +Z back uphill, the origin on the snow. It knows where the snow
## lies all round it, so that nothing hovers, and settles into the hill when it
## is done: shade in its lower parts, a soft shadow and a skirt of snow at its foot.

const T := SlopePaint.Tile
const DUSK := Color(0.34, 0.40, 0.54)      ## What the contact shader darkens towards.

var view: CourseView
var xf: Transform3D
var k: SlopeKit                 ## What can be seen from afar.
var fine: SlopeKit              ## Small parts, only drawn close by.
var near: SlopeKit              ## The smallest, drawn only from a few houses off.
var far: SlopeKit               ## A cheap stand-in for `fine`, drawn only where `fine` is not.
var tier := "fine"              ## Which of CourseView.TIERS `fine` belongs to: fine, house or people.
var fine_drift := false         ## The skirt of snow counts as a small part too.
var rng: RandomNumberGenerator  ## For looks only. Never for where things stand.
var soil := 0.9                 ## Metres up from the snow over which the shade fades.
var damp := 0.42                ## How dark it is at the foot.
var tone := Color.WHITE         ## Light reaching this spot, against open daylight.
var _world := {}                ## Kits built in the hill's own space, by material.
var _g := GroundSample.new()
var _back: Transform3D


func _init(owner: CourseView, at: Transform3D, dice := 1) -> void:
	view = owner
	xf = at
	_back = at.affine_inverse()
	k = SlopeKit.new(dice)
	fine = SlopeKit.new(dice + 71)
	far = SlopeKit.new(dice + 72)
	near = SlopeKit.new(dice + 73)
	rng = k.rng
	tone = view.light_at(xf.origin.x, xf.origin.z, Vector3.UP)


## Height of the snow under a point, in this thing's own space.
func snow_y(x: float, z: float) -> float:
	var p := xf * Vector3(x, 0, z)
	view.field.sample(p.x, p.z, _g)
	return _g.height - xf.origin.y


## A point on the snow, or `up` metres over it.
func on_snow(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, snow_y(x, z) + up, z)


## The lowest and highest snow under an oblong.
func span_y(hx: float, hz: float) -> Vector2:
	var out := Vector2(INF, -INF)
	for x: float in [-1.0, 0.0, 1.0]:
		for z: float in [-1.0, 0.0, 1.0]:
			var y := snow_y(x * hx, z * hz)
			out = Vector2(minf(out.x, y), maxf(out.y, y))
	return out


## Snow drifted up against a round foot.
func mound(x: float, z: float, r: float, high := 0.22, wide := 0.7, n := 7, squash := 1.0, dark := 0.55) -> void:
	var ring := PackedVector2Array()
	var turn := rng.randf()
	for i in n:
		var a := TAU * (i + turn) / n
		ring.append(Vector2(x + cos(a) * r, z + sin(a) * r * squash))
	drift(ring, high, wide, dark)


## The same round an oblong foot, `hx` by `hz` from its middle.
func skirt(x: float, z: float, hx: float, hz: float, high := 0.35, wide := 1.0, dark := 0.6, every := 2.2) -> void:
	var ring := PackedVector2Array()
	var c := [Vector2(hx, -hz), Vector2(hx, hz), Vector2(-hx, hz), Vector2(-hx, -hz)]
	for i in 4:
		var a: Vector2 = c[i]
		var b: Vector2 = c[(i + 1) % 4]
		var n := maxi(roundi(a.distance_to(b) / every), 1)
		for j in n:
			ring.append(Vector2(x, z) + a.lerp(b, float(j) / n))
	drift(ring, high, wide, dark)


## Snow piled against any outline, given clockwise from above, and the soft
## shadow beyond it. The outer edge runs into the hill and is lit as the hill is.
func drift(ring: PackedVector2Array, high: float, wide: float, dark := 0.55) -> void:
	var n := ring.size()
	var out := PackedVector2Array()
	for i in n:
		var d := (ring[(i + 1) % n] - ring[posmod(i - 1, n)]).normalized()
		out.append(Vector2(d.y, -d.x))
	var mid := Vector2.ZERO
	for q in ring:
		mid += q / n
	if (ring[0] - mid).dot(out[0]) < 0.0:
		for i in n:
			out[i] = -out[i]
	var flip := _back.basis
	snow_y(mid.x, mid.y)
	if _g.normal.y < 0.70:       # a rock wall: no snow would stay there
		high = 0.0
		dark *= 0.6
	if high > 0.0:
		var k := fine if fine_drift else self.k
		k.tile(T.SNOW)
		var first := k.verts.size()
		for i in n + 1:
			var j := i % n
			for lane in 3:
				var reach: float = [-0.06, 0.42, 1.0][lane] * wide * (rng.randf_range(0.8, 1.2) if lane == 1 else 1.0)
				var q := ring[j] + out[j] * reach
				var y := snow_y(q.x, q.y)
				var lift: float = [1.0, 0.42, 0.0][lane] * high
				var c := view.snow_light(_g, xf * Vector3(q.x, 0, q.y)) * ([0.74, 1.04, 1.06][lane] as float)
				# As dark at its edge as the shadow it runs out into.
				c *= Color.WHITE.lerp(DUSK, dark * 0.14 * [0.0, 0.5, 1.0][lane])
				var v := k.vert(Vector3(q.x, y + lift - (0.05 if lane == 2 else 0.0), q.y), c, Vector2(i % 2, lane * 0.5))
				# Lit as snow of its own shape, and left alone by `settle`: it is the ground here.
				k.fixed[v] = (flip * _g.normal + Vector3(out[j].x, 0, out[j].y) * ([0.5, 0.8, 0.0][lane] as float) * high / wide).normalized()
			if i == n:      # the ring closes on itself exactly
				for lane in 3:
					k.verts[k.verts.size() - 3 + lane] = k.verts[first + lane]
		for i in n:
			for lane in 2:
				var a := first + i * 3 + lane
				k.tri(a, a + 1, a + 4)
				k.tri(a, a + 4, a + 3)
		k._face_up(first, Vector3.UP)
	if dark > 0.0:
		if high > 0.0:
			shadow(ring, out, wide * 0.62, wide * 1.7 + 0.25, dark * 0.30)
		else:
			shadow(ring, out, -0.1, wide * 1.5 + 0.25, dark)


## The dark patch round a foot. Laid on the snow by a shader of its own.
func shadow(ring: PackedVector2Array, out: PackedVector2Array, from: float, to: float, dark: float) -> void:
	var kit := ground("contact")
	var first := kit.verts.size()
	var n := ring.size()
	for i in n:
		for lane in 2:
			var q := ring[i] + out[i] * (to if lane == 1 else from)
			var p := xf * on_snow(q.x, q.y, 0.03)
			kit.vert(p, Color(1, 1, 1, dark if lane == 0 else 0.0))
	for i in n:
		var a := first + i * 2
		var b := first + ((i + 1) % n) * 2
		kit.tri(a, a + 1, b + 1)
		kit.tri(a, b + 1, b)
	kit._face_up(first, Vector3.UP)


## Settles what has been built into the hill and hands it over to be drawn.
func done() -> void:
	view.field.sample(xf.origin.x, xf.origin.z, _g)
	var n := _back.basis * _g.normal
	var slope := Vector2(-n.x / n.y, -n.z / n.y)
	for part: Array in [["kit", k], ["kit_near", near], ["kit_" + tier, fine], ["kit_far" if tier == "fine" else "kit_%s_far" % tier, far]]:
		if part[1].verts.size() and not (part[0] == "kit" and k == fine):
			view.hand(part[0], xf.origin, [self, part[1], slope])
	for mat: String in _world:
		view.hand(mat, xf.origin, [null, _world[mat]])


## A kit in the hill's own space, for what is not made of the common sheet.
func ground(mat: String) -> SlopeKit:
	if not _world.has(mat):
		_world[mat] = SlopeKit.new(3)
	return _world[mat]


## Shade at the foot. Runs on a worker thread, once everything stands.
func settle(kit: SlopeKit, slope: Vector2) -> void:
	var verts := kit.verts
	var uvs := kit.uvs
	var colors := kit.colors
	var fixed := kit.fixed
	for i in verts.size():
		var uv := uvs[i]
		# Lamps are lamps, and snow that has drifted up already matches the hill.
		if uv.x > 0.75 and uv.y > 0.75 or fixed.has(i):
			continue
		var v := verts[i]
		var up := v.y - v.x * slope.x - v.z * slope.y
		var c := colors[i] * tone
		if up < soil and not (uv.x > 0.75 and uv.y < 0.25):
			c *= lerpf(1.0 - damp, 1.0, smoothstep(-0.1, soil, up))
		colors[i] = c
	kit.colors = colors
