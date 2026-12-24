class_name Gorge
extends RefCounted
## Glassthroat's ice, and the beds of rock it hangs from.

const T := SlopePaint.Tile
const DEEP := Color(0.52, 0.78, 1.0)       ## Ice seen into, between two columns.
const PALE := Color(1.10, 1.14, 1.16)


## The landmark: a natural bridge of rock over the gorge, and a waterfall frozen
## as it came over it. The run goes through the gap, under a fringe of icicles.
static func great_falls(view: CourseView, s: float) -> void:
	var xf := view.frame(s, 0)
	var p := Prop.new(view, xf, 21)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var under := _arch(p, rng)
	var ice := SlopeKit.new(22)
	for face: float in [1.0, -1.0]:
		var out := Vector3(0, 0, face)
		for side: float in [-1.0, 1.0]:
			# Columns that reached the ground, run together, thinner up the walls.
			for i in 9:
				var x := (12.1 + i * 1.85 + rng.randf_range(-0.35, 0.35)) * side
				var z := face * rng.randf_range(0.5, 1.9)
				var fat := rng.randf_range(1.0, 1.7) * (1.0 - i * 0.045)
				if i == 0:
					fat = 1.15
				var foot := p.snow_y(x, z) - 0.6
				var top: float = under.call(x) + 1.2
				if top - foot < 3.0:
					continue
				var pts: Array[Vector3] = []
				var radii: Array[float] = []
				for j in 8:
					var t := j / 7.0
					pts.append(Vector3(x * lerpf(0.97, 1.0, t) + rng.randf_range(-0.12, 0.12), lerpf(top, foot, t), z))
					radii.append(fat * [1.25, 0.95, 0.80, 0.74, 0.80, 0.86, 0.98, 1.18][j] * (rng.randf_range(0.84, 1.20) if i else 1.0))
				_column(ice, pts, radii, 7, out, rng)
			# A later curtain in front that never got there.
			for i in 7:
				var x := (13.4 + i * 2.0 + rng.randf_range(-0.5, 0.5)) * side
				var top: float = under.call(x) + 0.8
				var tip := maxf(lerpf(top, p.snow_y(x, face * 2.6), rng.randf_range(0.30, 0.78)), 6.0)
				_hanging(ice, Vector3(x, top, face * rng.randf_range(2.3, 3.1)), tip, rng.randf_range(0.6, 1.05), out, rng)
		# The fringe over the gap.
		for i in 17:
			var x := (i - 8) * 1.36 + rng.randf_range(-0.3, 0.3)
			var tip := 15.6 - 3.6 * pow(absf(x) / 11.0, 2.0) + rng.randf_range(-1.9, 2.4)
			_hanging(ice, Vector3(x, under.call(x) + 1.0, face * rng.randf_range(0.4, 2.2)), tip, rng.randf_range(0.75, 1.25), out, rng)
	view.place(ice, Materials.textured(Textures.get_tex("icefall"), 0.42), xf)
	# Where it struck: a mound of frozen splash, lump upon lump.
	for side: float in [-1.0, 1.0]:
		for q: Array in [[15.0, 0.0, 4.4, 3.4], [13.2, 2.8, 2.7, 1.7], [13.4, -2.9, 2.8, 1.8], [16.2, 3.4, 3.0, 3.0], [16.6, -3.2, 3.0, 3.0], [12.1, 0.8, 1.7, 1.2]]:
			_lump(p, Vector2(q[0] * side, q[1]), q[2], q[3], p.snow_y(12.4 * side, q[1]) + (absf(q[0]) - 12.4) * 0.22)
		p.fine.icicles(Vector3(12.0 * side, 4.2, 2.6), Vector3(20.0 * side, 9.5, 2.6), 16, 1.8)
	p.shadow(PackedVector2Array([Vector2(-11, -3), Vector2(-11, 3), Vector2(11, 3), Vector2(11, -3)]), PackedVector2Array([Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)]), 0.0, 2.0, 0.0)
	p.soil = 0.4
	p.damp = 0.2
	p.done()
	for side: float in [-1.0, 1.0]:
		for z: float in [-2.0, 0.6]:
			var q := xf * Vector3(12.0 * side, 0, z)
			view.field.add_obstacle(q.x, q.z, 1.7)


## One column of ice through `pts`. It is palest where it bulges towards you and
## blue down its sides, where it runs into the next.
static func _column(k: SlopeKit, pts: Array[Vector3], radii: Array[float], sides: int, out: Vector3, rng: RandomNumberGenerator) -> void:
	var first := k.verts.size()
	var from := rng.randf()
	var white := rng.randf_range(0.86, 1.06)
	k.uv_rect = Rect2(0, 0, 1, 1)
	for i in pts.size():
		var glint := white * (1.12 if rng.randf() < 0.3 else rng.randf_range(0.88, 1.0))
		for j in sides + 1:
			var a := TAU * j / sides
			var dir := Vector3(cos(a), 0, sin(a))
			var c := DEEP.lerp(PALE, smoothstep(-0.15, 0.75, dir.dot(out))) * glint
			k.vert(pts[i] + dir * radii[i], c, Vector2(from + 0.42 * j / sides, -pts[i].y / 11.0 + from))
		k._seams.append_array([first + i * (sides + 1), first + i * (sides + 1) + sides])
	for i in pts.size() - 1:
		for j in sides:
			var a := first + i * (sides + 1) + j
			k._quad(a, a + sides + 1, a + sides + 2, a + 1)


## One that hangs free, down to a point or three.
static func _hanging(k: SlopeKit, top: Vector3, tip: float, fat: float, out: Vector3, rng: RandomNumberGenerator) -> void:
	var pts: Array[Vector3] = []
	var radii: Array[float] = []
	var lean := Vector3(rng.randf_range(-0.25, 0.25), 0, rng.randf_range(-0.15, 0.15))
	for j in 7:
		var t := j / 6.0
		pts.append(Vector3(top.x, lerpf(top.y, tip, t), top.z) + lean * t)
		radii.append(fat * [1.30, 1.0, 0.92, 0.74, 0.52, 0.27, 0.02][j] * (rng.randf_range(0.82, 1.18) if j < 6 else 1.0))
	_column(k, pts, radii, 6, out, rng)
	for i in rng.randi_range(1, 3):
		var a := rng.randf() * TAU
		var t := rng.randf_range(0.35, 0.62)
		var at: Vector3 = pts[0].lerp(pts[6], t) + Vector3(cos(a), 0, sin(a)) * fat * 0.55
		var small: Array[Vector3] = [at + Vector3.UP * 0.8, at + Vector3.DOWN * 0.5, at + Vector3.DOWN * rng.randf_range(1.4, 3.0)]
		small[2].y = maxf(small[2].y, tip)
		var thin: Array[float] = [0.16, 0.26, 0.01]
		_column(k, small, thin, 4, out, rng)


## A dome of frozen spray.
## `level` keeps it flat across, let into the slope instead of climbing it.
static func _lump(p: Prop, at: Vector2, r: float, high: float, level := INF) -> void:
	var k := p.k
	k.tile(T.ICE)
	var first := k.verts.size()
	const N := 11
	var bump := []
	for j in N:
		bump.append(p.rng.randf_range(0.86, 1.14))
	for i in 5:
		var t := i / 4.0
		for j in N:
			var a := TAU * (j + 0.5 * (i % 2)) / N
			var reach: float = r * sin(t * PI * 0.5) * (bump[j] as float) * (0.92 if i == 4 else p.rng.randf_range(0.92, 1.08))
			var q := at + Vector2(cos(a), sin(a)) * reach
			var y := (p.snow_y(q.x, q.y) if level == INF else minf(level, p.snow_y(q.x, q.y))) + high * (cos(t * PI * 0.5) * p.rng.randf_range(0.88, 1.08)) - (0.25 if i == 4 else 0.0)
			k.vert(Vector3(q.x, y, q.y), PALE.lerp(DEEP, 0.55 * t * t) * p.rng.randf_range(0.95, 1.16), Vector2(j % 2, i % 2))
	for i in 4:
		for j in N:
			var a := first + i * N + j
			var b := first + i * N + (j + 1) % N
			k.tri(a, b, b + N)
			k.tri(a, b + N, a + N)
	k._face_up(first, Vector3.UP)


## The rock bridge, bed on bed, its ends let into both walls. Gives back how high
## its underside is at any point across.
static func _arch(p: Prop, rng: RandomNumberGenerator) -> Callable:
	const REACH := 38.0
	const BEDS := 5
	const N := 24
	var ends := [p.snow_y(-REACH, 0) - 1.5, p.snow_y(REACH, 0) - 1.5]
	var middle := func(x: float) -> float:
		return lerpf(28.4 - 0.7 * cos(x * 0.11), ends[0 if x < 0.0 else 1], smoothstep(20.0, REACH, absf(x)))
	var half := func(x: float) -> float:
		return 3.0 + 2.6 * pow(absf(x) / REACH, 1.6)
	var under := func(x: float) -> float:
		return middle.call(x) - half.call(x)
	var rock := p.ground("strata")
	var jut := [[], []]
	var step := [0.74, 1.10, 0.86, 1.18, 0.80]
	for f in 2:
		for i in N + 1:
			var row := []
			for b in BEDS:
				row.append((3.7 + 1.6 * pow(absf(i * 2.0 / N - 1.0), 2.0)) * (step[(b + f) % BEDS] as float) + rng.randf_range(-0.35, 0.35))
			jut[f].append(row)
	var tone := p.tone
	var stone := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, shade: float) -> void:
		var first := rock.verts.size()
		for q: Vector3 in [a, b, c, d]:
			rock.vert(p.xf * q, Color(1.18, 1.18, 1.2) * tone * shade, Vector2(q.x * 0.045, -q.y * 0.075 + q.z * 0.05))
		rock.tri(first, first + 1, first + 2)
		rock.tri(first, first + 2, first + 3)
	for i in N:
		var x0 := lerpf(-REACH, REACH, float(i) / N)
		var x1 := lerpf(-REACH, REACH, float(i + 1) / N)
		var hi := [middle.call(x0) + half.call(x0), middle.call(x1) + half.call(x1)]
		var lo := [under.call(x0), under.call(x1)]
		for f in 2:
			var s := 1.0 if f == 0 else -1.0
			for b in BEDS:
				var y := [lerpf(hi[0], lo[0], b / float(BEDS)), lerpf(hi[1], lo[1], b / float(BEDS)), lerpf(hi[0], lo[0], (b + 1) / float(BEDS)), lerpf(hi[1], lo[1], (b + 1) / float(BEDS))]
				var z0: float = jut[f][i][b] * s
				var z1: float = jut[f][i + 1][b] * s
				var a := Vector3(x0, y[0], z0)
				var c := Vector3(x1, y[1], z1)
				var d := Vector3(x1, y[3], z1 * 0.97)
				var e := Vector3(x0, y[2], z0 * 0.97)
				if f == 0:
					stone.call(a, c, d, e, rng.randf_range(0.84, 1.06))
				else:
					stone.call(c, a, e, d, rng.randf_range(0.84, 1.06))
				if b == 0:
					continue
				# The step from the bed above: a ledge with snow on, or a dark overhang.
				var u0: float = jut[f][i][b - 1] * s * 0.97
				var u1: float = jut[f][i + 1][b - 1] * s * 0.97
				if absf(z0) + absf(z1) > absf(u0) + absf(u1):
					if rng.randf() < 0.38:       # blown bare
						stone.call(Vector3(x0, y[0], u0), Vector3(x1, y[1], u1), Vector3(x1, y[1], z1), Vector3(x0, y[0], z0), 1.1) if f == 0 else stone.call(Vector3(x1, y[1], u1), Vector3(x0, y[0], u0), Vector3(x0, y[0], z0), Vector3(x1, y[1], z1), 1.1)
						continue
					var q := p.k.verts.size()
					p.k.tile(T.SNOW)
					for v: Array in [[Vector3(x0, y[0] + 0.34, u0), 1.0], [Vector3(x1, y[1] + 0.34, u1), 1.0], [Vector3(x1, y[1] + 0.12, z1 * 1.02), 0.92], [Vector3(x0, y[0] + 0.12, z0 * 1.02), 0.92]]:
						p.k.vert(v[0], SlopeKit.grey(v[1]), Vector2((q / 4) % 2, 0.0))
					p.k.tri(q, q + 1, q + 2)
					p.k.tri(q, q + 2, q + 3)
					p.k._face_up(q, Vector3.UP)
					if absf(z0) - absf(u0) > 0.5 and i % 2 == 0:
						p.k.icicles(Vector3(x0, y[0], z0 * 1.01), Vector3(x1, y[1], z1 * 1.01), 5, 1.6)
				elif f == 0:
					stone.call(Vector3(x0, y[0], z0), Vector3(x1, y[1], z1), Vector3(x1, y[1], u1), Vector3(x0, y[0], u0), 0.45)
				else:
					stone.call(Vector3(x1, y[1], z1), Vector3(x0, y[0], z0), Vector3(x0, y[0], u0), Vector3(x1, y[1], u1), 0.45)
		var last := BEDS - 1
		stone.call(Vector3(x0, lo[0], jut[0][i][last] * 0.97), Vector3(x1, lo[1], jut[0][i + 1][last] * 0.97), Vector3(x1, lo[1], -jut[1][i + 1][last] * 0.97), Vector3(x0, lo[0], -jut[1][i][last] * 0.97), 0.42)
		p.k.blanket(Vector3(x0 - 0.05, minf(hi[0], hi[1]) - 0.05, -jut[1][i][0] + 0.1), Vector3(x1 - x0 + 0.1, hi[1] - hi[0], 0), Vector3(0, 0, jut[0][i][0] + jut[1][i][0] - 0.2), 0.85, 1, 2, 0.12)
	return under


## A smaller fall frozen to one wall: it follows the rock down, bulging where the
## beds do, and spreads out at the foot.
static func wall_falls(view: CourseView, s: float, side: float) -> void:
	var edge := CourseDef.key_at(view.course.width_keys, s)
	var kit := SlopeKit.new(int(s))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(s)
	var g := GroundSample.new()
	const MAIN := 11
	for i in MAIN + 7:
		var over := i >= MAIN       # a second flow, over the first
		var across := (i - MAIN * 0.5 + 0.5) * 1.35 if not over else rng.randf_range(-4.6, 4.6)
		var rim := absf(across) / 7.4
		var high := 19.5 - 6.5 * rim * rim + rng.randf_range(-1.0, 0.8)
		var low := 3.7 + 3.2 * rim * rim * rng.randf() + rng.randf_range(0.0, 0.5)
		if over:
			high = rng.randf_range(10.0, 17.0)
			low = high - rng.randf_range(4.0, 8.5)
		var fat := rng.randf_range(0.75, 1.2) * (1.0 - 0.35 * rim) * (0.72 if over else 1.0)
		var pts: Array[Vector3] = []
		var radii: Array[float] = []
		var out := Vector3.ZERO
		var sway := rng.randf() * TAU
		for j in 9:
			var t := j / 8.0
			var q := view.frame(s + across * lerpf(0.86, 1.10, t) + 0.25 * sin(sway + t * 7.0), (edge + lerpf(high, low, t)) * side).origin
			view.field.sample(q.x, q.z, g)
			out = Vector3(g.normal.x, 0, g.normal.z).normalized()
			pts.append(q + g.normal * (0.55 if over else 0.05) * sin(PI * clampf(t * 1.1, 0.0, 1.0)))
			radii.append(maxf(fat * [0.15, 0.55, 0.85, 0.90, 0.80, 0.95, 0.90, 1.10, 1.25 if not over else 0.05][j] * rng.randf_range(0.80, 1.22), 0.03))
		_column(kit, pts, radii, 6, out, rng)
		if over or rng.randf() < 0.5:
			for n in 2:
				var j := rng.randi_range(3, 6)
				var at := pts[j] + out * radii[j] * 0.8
				var small: Array[Vector3] = [at + Vector3.UP * 0.5, at + Vector3.DOWN * 0.3, at + Vector3.DOWN * rng.randf_range(0.9, 1.8)]
				var thin: Array[float] = [0.10, 0.17, 0.01]
				_column(kit, small, thin, 4, out, rng)
	view.place(kit, Materials.textured(Textures.get_tex("icefall"), 0.40), Transform3D.IDENTITY)
	var p := view.prop(s, (edge + 3.9) * side, 0.0, int(s) + 1)
	for i in 6:
		_lump(p, Vector2(rng.randf_range(-0.2, 1.4) * side, -6.0 + i * 2.4 + rng.randf_range(-0.5, 0.5)), rng.randf_range(1.0, 1.7), rng.randf_range(0.5, 0.95))
	p.done()


## Beds of harder rock standing out of the walls, high over the riding: a flat
## top with snow lying on it, a broken face, and shade and icicles underneath.
static func outcrops(view: CourseView, from: float, to: float) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 4096
	for side: float in [-1.0, 1.0]:
		var s := from + (9.0 if side > 0.0 else 0.0)
		while s < to:
			var long := dice.randf_range(9.0, 19.0)
			var d := dice.randf_range(10.5, 13.5)
			var edge := CourseDef.key_at(view.course.width_keys, s)
			var clear := absf(s - Glassthroat.FALLS_S) > 24.0 and absf(s - 480.0) > 14.0
			for at: float in [s - long * 0.5, s, s + long * 0.5]:
				clear = clear and not view.course.on_trail(at, (edge + d) * side, 7.0)
			for at: float in [270.0, 430.0, 610.0, 790.0, 1310.0]:
				clear = clear and absf(s - at) > 11.0 + long * 0.5
			if clear:
				_outcrop(view, s, side, d, long, dice.randi_range(2, 4), dice)
			s += long + dice.randf_range(3.0, 16.0)


static func _outcrop(view: CourseView, s: float, side: float, d: float, long: float, beds: int, dice: RandomNumberGenerator) -> void:
	var p := view.prop(s, (CourseDef.key_at(view.course.width_keys, s) + d) * side, 0.0, int(s) + 5)
	var rock := p.ground("strata")
	var snow := p.k
	var n := maxi(roundi(long / 1.9), 5)
	var back := p.xf.affine_inverse()
	var wall := func(at: float, off: float) -> Vector3:
		return back * view.frame(at, (CourseDef.key_at(view.course.width_keys, at) + off) * side).origin
	var off := d
	var solid := []
	for b in beds:
		var high := dice.randf_range(0.8, 1.7)
		var out := dice.randf_range(0.9, 2.1) * (1.0 if b % 2 else 0.7)
		var shift := dice.randf_range(-0.16, 0.16) * long
		var size := long * dice.randf_range(0.62, 1.0)
		var tops: Array[Vector3] = []
		var feet: Array[Vector3] = []
		var backs: Array[Vector3] = []
		var roots: Array[Vector3] = []
		for i in n + 1:
			var t := float(i) / n
			var at := s + shift + (t - 0.5) * size
			# Blocks have come away, so the face goes in and out in steps.
			var stand := out * minf(1.0, 3.2 * minf(t, 1.0 - t)) * (dice.randf_range(0.55, 1.0) if i % 2 else 1.0) - 0.25
			var root: Vector3 = wall.call(at, off)
			var toward := ((wall.call(at, off - 1.0) as Vector3) - root) * Vector3(1, 0, 1)
			var front := root + toward.normalized() * stand
			var y := root.y + 0.10 * sin(at)
			feet.append(Vector3(front.x, y, front.z) - toward.normalized() * 0.15)
			tops.append(Vector3(front.x, y + high * dice.randf_range(0.92, 1.05), front.z))
			backs.append(Vector3(root.x, y + high, root.z) - toward.normalized() * (high * 0.75 + 0.8))
			roots.append(Vector3(root.x, y, root.z) - toward.normalized() * 0.7)
			if i % 3 == 1 and stand > 0.5 and b < 2:
				solid.append(root + toward.normalized() * stand * 0.35)
		for i in n:
			var shade := dice.randf_range(0.82, 1.08)
			var u0 := i * size / n * 0.045 + b * 0.31
			var u1 := (i + 1) * size / n * 0.045 + b * 0.31
			var put := func(q: Array, uv: Array, c: Array) -> void:
				var first := rock.verts.size()
				for j in 4:
					rock.vert(p.xf * (q[j] as Vector3), Color(1.12, 1.12, 1.14) * p.tone * (c[j] as float), uv[j])
				rock.tri(first, first + 1, first + 2)
				rock.tri(first, first + 2, first + 3)
			var v := b * 0.37 + 0.02
			var face := [tops[i], tops[i + 1], feet[i + 1], feet[i]]
			var below := [feet[i], feet[i + 1], roots[i + 1], roots[i]]
			if side > 0.0:
				face = [tops[i + 1], tops[i], feet[i], feet[i + 1]]
				below = [feet[i + 1], feet[i], roots[i], roots[i + 1]]
			put.call(face, [Vector2(u0, v), Vector2(u1, v), Vector2(u1, v + high * 0.075), Vector2(u0, v + high * 0.075)], [shade * 1.1, shade * 1.1, shade * 0.78, shade * 0.78])
			put.call(below, [Vector2(u0, v), Vector2(u1, v), Vector2(u1, v + 0.1), Vector2(u0, v + 0.1)], [0.5, 0.5, 0.3, 0.3])
			var q := snow.verts.size()
			snow.tile(T.SNOW)
			var up := Vector3.UP * dice.randf_range(0.18, 0.34)
			var lip := (tops[i] - backs[i]).normalized() * 0.10
			for one: Array in [[backs[i] + up * 1.6, 1.0], [backs[i + 1] + up * 1.6, 1.0], [tops[i] + up, 1.0], [tops[i + 1] + up, 1.0], [tops[i] + lip, 0.72], [tops[i + 1] + lip, 0.72]]:
				snow.vert(one[0], SlopeKit.grey(one[1]), Vector2((snow.verts.size() - q) % 2, (snow.verts.size() - q) / 2 * 0.45))
			for e: int in [0, 2]:
				snow.tri(q + e, q + e + 1, q + e + 3)
				snow.tri(q + e, q + e + 3, q + e + 2)
			snow._face_up(q, Vector3.UP)
			if dice.randf() < 0.35:
				p.fine.icicles(feet[i] + Vector3.DOWN * 0.02, feet[i + 1] + Vector3.DOWN * 0.02, 5, 1.1)
		off += high * 0.62
	p.soil = -100.0
	p.done()
	for q: Vector3 in solid:
		view.solid(p.xf * q, 1.0)


## A thick piece of river ice, `pts` its outline, set at `xf`.
static func _slab(k: SlopeKit, xf: Transform3D, pts: Array[Vector2], thick: float, white: float) -> void:
	k.tile(T.ICE)
	var n := pts.size()
	for f: float in [0.5, -0.5]:
		var mid := k.vert(xf * Vector3(0, 0, thick * f), Color(1.55, 1.62, 1.66) * white, Vector2(0.5, 0.5))
		for q in pts:
			k.vert(xf * Vector3(q.x, q.y, thick * f), Color(1.38, 1.50, 1.58) * white, Vector2(0.5, 0.5) + q * 0.35)
		for i in n:
			if f > 0.0:
				k.tri(mid, mid + 1 + (i + 1) % n, mid + 1 + i)
			else:
				k.tri(mid, mid + 1 + i, mid + 1 + (i + 1) % n)
	for i in n:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		var first := k.verts.size()
		for q: Array in [[a, 0.5, 0.0], [b, 0.5, 1.0], [b, -0.5, 1.0], [a, -0.5, 0.0]]:
			k.vert(xf * Vector3(q[0].x, q[0].y, thick * (q[1] as float)), Color(0.72, 1.12, 1.36) * white, Vector2(q[2], 0.35 + (q[1] as float) * 0.3))
		k.tri(first, first + 1, first + 2)
		k.tri(first, first + 2, first + 3)


static func _outline(rng: RandomNumberGenerator, wide: float, tall: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var n := rng.randi_range(5, 6)
	for i in n:
		var a := TAU * (i + rng.randf_range(-0.22, 0.22)) / n
		out.append(Vector2(cos(a) * wide, sin(a) * tall) * rng.randf_range(0.82, 1.12))
	return out


## Plates of river ice, broken and heaved up on end along the edges.
static func shards(view: CourseView, from: float, to: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var s := from
	while s < to:
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var u := (CourseDef.key_at(view.course.width_keys, s) + rng.randf_range(0.6, 2.4)) * side
		if not view.course.on_trail(s, u, 4.0) and absf(s - Glassthroat.FALLS_S) > 14.0:
			var xf := view.frame(s, u)
			var p := Prop.new(view, xf, int(s))
			var own := p.rng
			for i in 3:
				var lean := Vector3(rng.randf_range(-0.6, 0.6) - side * 0.3, 0, rng.randf_range(-0.6, 0.6))
				var foot := Vector3(rng.randf_range(-0.7, 0.7), -0.3, rng.randf_range(-0.7, 0.7)) * 0.55
				var tall := rng.randf_range(0.9, 2.6)
				rng.randf()
				rng.randf()
				# Its long edge down in the snow, its face turned any way.
				var up := (Vector3.UP + lean * 0.75).normalized()
				var turn := own.randf() * TAU
				var x := up.cross(Vector3(cos(turn), 0, sin(turn))).normalized()
				var high := tall * 0.36 + 0.22
				var wide := own.randf_range(0.42, 0.66)
				foot.y = p.snow_y(foot.x, foot.z)
				_slab(p.k, Transform3D(Basis(x, up, x.cross(up)), foot + up * high * 0.72), _outline(own, wide, high), own.randf_range(0.15, 0.26), own.randf_range(0.9, 1.08))
				if up.y > 0.8:
					p.fine.ridge(foot + up * high * 1.60 - x * wide * 0.4, foot + up * high * 1.60 + x * wide * 0.4, 0.10, 0.10, 2)
			for i in 4:       # crumbs
				var a := own.randf() * TAU
				var q := p.on_snow(cos(a) * own.randf_range(0.7, 1.3), sin(a) * own.randf_range(0.7, 1.3), 0.05)
				_slab(p.fine, Transform3D(Basis(Vector3(own.randf(), 1, own.randf()).normalized(), own.randf() * TAU) * Basis(Vector3.RIGHT, PI * 0.5 + own.randf_range(-0.5, 0.5)), q), _outline(own, 0.18, 0.15), 0.12, 1.0)
			p.mound(0, 0, 0.55, 0.26, 0.8, 9)
			p.soil = 0.5
			p.done()
			view.field.add_obstacle(xf.origin.x, xf.origin.z, 0.7)
		s += rng.randf_range(12.0, 30.0)


## Where the river ice has pushed up against its banks: a low broken crust, half
## buried. No higher than a boot, so there is nothing to hit.
static func pressure_ridge(view: CourseView, from: float, to: float) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = int(from)
	for side: float in [-1.0, 1.0]:
		var s := from
		while s < to:
			var u := (CourseDef.key_at(view.course.width_keys, s) + 1.5 + 0.8 * sin(s * 0.17)) * side
			if not view.course.on_trail(s, u, 4.0):
				var p := view.prop(s, u, 0.0, int(s) + 2)
				for i in dice.randi_range(3, 6):
					var z := dice.randf_range(-2.6, 2.6)
					var x := dice.randf_range(-0.5, 0.5)
					var tilt := Basis(Vector3.UP, dice.randf_range(-0.5, 0.5)) * Basis(Vector3.BACK, dice.randf_range(0.15, 0.55) * (1.0 if dice.randf() < 0.5 else -1.0)) * Basis(Vector3.RIGHT, -PI * 0.5)
					_slab(p.fine, Transform3D(tilt, p.on_snow(x, z, 0.02)), _outline(dice, dice.randf_range(0.35, 0.65), dice.randf_range(0.4, 0.8)), 0.13, dice.randf_range(0.9, 1.1))
				p.done()
			s += dice.randf_range(4.0, 11.0)
