class_name Volcano
extends RefCounted
## What stands on Blackvent: old lava in all its shapes, the warm ground, and the
## things people left behind who came to listen to it.

const T := SlopePaint.Tile
const LAVA := Color(1.55, 1.52, 1.58)
const EMBER := Color(1.0, 0.30, 0.06)


# --- Steam ---------------------------------------------------------------------

## Steam rising from points in the hill's own space. Each is [where, metres it
## rises, metres it spreads, how thick, how many puffs].
static func steam(view: CourseView, vents: Array, tint := Color(0.80, 0.79, 0.80)) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var count := 0
	for v: Array in vents:
		count += v[4]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quad
	mm.instance_count = count
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var i := 0
	var box := AABB(vents[0][0], Vector3.ZERO)
	for v: Array in vents:
		for n: int in v[4]:
			var at: Vector3 = v[0] + Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12)) * (v[2] as float)
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
			mm.set_instance_color(i, Color(v[1] / 40.0, v[2] / 10.0, v[3], float(n) / v[4]))
			box = box.expand(at + Vector3(v[1], v[1] + v[2], v[1]) * 0.9).expand(at - Vector3(v[1] * 0.4, 1, v[1] * 0.4))
			i += 1
	var mat := Materials.shader_tex("steam", null)
	mat.set_shader_parameter("puff", Textures.get_tex("puff"))
	var w: Vector3 = view.course.look.get("wind", Vector3(0.8, 0, 0.4))
	mat.set_shader_parameter("drift", Vector3(w.x, 0, w.z) * 0.22)
	mat.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	mat.render_priority = 2
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.custom_aabb = box
	node.visibility_range_end = view._seen_to(box)
	view.add_child(node)


# --- The landmark ----------------------------------------------------------------

## The great arch: all that is left of the roof of a lava tube, high over the
## piste. A second rib behind it has fallen in, and its stump still stands. Deep
## in its cracks it has not gone cold.
static func arch(view: CourseView, s: float) -> void:
	var p := view.prop(s, 0.0, 0.0, 61)
	var rng := p.rng
	const N := 30
	const M := 12
	p.tone = Color.WHITE
	# The middle of the rib, from one foot over to the other. It sags to the left,
	# where the roof has begun to go.
	var spine := func(t: float) -> Vector3:
		var a := lerpf(-0.16, PI + 0.16, t)
		return Vector3(-cos(a) * 28.0, sin(a) * 25.5 - 1.5 + 2.6 * sin(a * 2.0 + 0.4) * sin(a) + 0.7 * sin(a * 9.0), 1.8 * sin(a * 3.0))
	var rows: Array[PackedVector3Array] = []
	for i in N + 1:
		var t := float(i) / N
		var c: Vector3 = spine.call(t)
		var along := ((spine.call(t + 0.01) as Vector3) - (spine.call(t - 0.01) as Vector3)).normalized()
		var out := Vector3(0, 0, 1).cross(along).normalized()
		var foot := pow(absf(t * 2.0 - 1.0), 2.2)
		var deep := lerpf(3.5, 7.0, foot) * (1.0 + 0.16 * sin(t * 23.0) + 0.10 * sin(t * 51.0 + 1.0)) * (1.0 - 0.30 * exp(-pow((t - 0.60) / 0.07, 2.0)))
		var wide := lerpf(5.2, 8.8, foot) * (1.0 + 0.14 * sin(t * 31.0 + 2.0)) * (1.0 - 0.34 * exp(-pow((t - 0.60) / 0.08, 2.0)))
		var ring := PackedVector3Array()
		for j in M:
			var a := TAU * j / M
			var r := 1.0 + rng.randf_range(-0.19, 0.20) + (0.26 if (i + j * 2) % 7 == 0 else 0.0)
			# Its underside is smoother: that is where the lava ran.
			if sin(a) < -0.3:
				r = 0.90 + rng.randf_range(-0.05, 0.05)
			ring.append(c + out * sin(a) * deep * r * -1.0 + Vector3(0, 0, cos(a) * wide * r))
		rows.append(ring)
	var before := p.ground("basalt").verts.size()
	skin_arch(p, rows)
	var rock := p.ground("basalt")
	# The underside lies in shade, warmed a little from below by nothing but the cracks.
	var back := p.xf.affine_inverse()
	for i in range(before, rock.verts.size()):
		var q := back * rock.verts[i]
		var over := 1.0 - smoothstep(-2.5, 2.5, _above(q, spine))
		rock.colors[i] *= lerpf(1.0, 0.50, over)
	# Cracks, up both legs and over the crown.
	for q: Array in [[0.06, 0.20, 0.8], [0.17, 0.33, 11.3], [0.42, 0.55, 0.3], [0.76, 0.93, 0.4], [0.68, 0.79, 11.2], [0.08, 0.24, 5.6], [0.74, 0.92, 5.4]]:
		_crack(p, rows, q[0], q[1], q[2])
	_stump(p, -1.0, 13.0)
	_stump(p, 1.0, -13.0)
	# What fell, heaped against the feet.
	for side: float in [-1.0, 1.0]:
		for i in 11:
			var x := side * rng.randf_range(23.0, 34.0)
			var z := rng.randf_range(-16.0, 11.0)
			var big := rng.randf_range(0.8, 2.3)
			Rockwork.block(p, "basalt", p.on_snow(x, z, big * 0.30), Vector3(big, big * 0.8, big), 5, LAVA, 0.66, 0.06, Basis(Vector3.UP, rng.randf() * TAU))
			view.solid(p.xf * Vector3(x, 0, z), big * 0.9)
		p.fine.icicles(Vector3(side * 15.5, 15.6, -2.4), Vector3(side * 8.0, 19.6, -2.0), 12, 1.7)
	for z: float in [-3.5, 0.0, 3.5]:
		for side: float in [-1.0, 1.0]:
			view.solid(p.xf * Vector3(side * 28.0, 0, z), 6.4)
	p.done()
	var out := []
	for q: Array in [[-23.5, 9.0, 5.5, 15.0, 6.5, 0.42], [-26.0, 5.0, -5.0, 14.0, 6.0, 0.40], [22.6, 11.0, 5.0, 15.0, 6.0, 0.42], [27.0, 4.0, 6.0, 12.0, 6.0, 0.38], [-13.5, 19.5, 3.4, 11.0, 5.0, 0.32], [15.5, 18.0, -3.6, 11.0, 5.0, 0.32], [33.0, 1.0, 2.0, 14.0, 7.0, 0.36], [-34.0, 1.0, 1.0, 14.0, 7.0, 0.36]]:
		out.append([p.xf * Vector3(q[0], q[1], q[2]), q[3], q[4], q[5], 7])
	steam(view, out, Color(0.70, 0.67, 0.67))


static func _above(q: Vector3, spine: Callable) -> float:
	var c := Vector2(q.x / 28.0, (q.y + 1.5) / 24.5)
	return (c.length() - 1.0) * 26.0


static func skin_arch(p: Prop, rows: Array[PackedVector3Array]) -> void:
	Rockwork.skin(p, "basalt", rows, true, LAVA, 0.048, 0.62, Vector3.ZERO, -6.0)


## A crack in the skin of the arch, running from one end `t0` to `t1` along it at
## column `at`. Its lips stand up like a wound; the glow lies between, far down.
static func _crack(p: Prop, rows: Array[PackedVector3Array], t0: float, t1: float, at: float) -> void:
	var rng := p.rng
	var m := rows[0].size()
	var n := maxi(roundi((t1 - t0) * 52.0), 5)
	var line := PackedVector3Array()
	var outs := PackedVector3Array()
	var on := func(i: float, j: float) -> Vector3:
		var a := clampi(floori(i), 0, rows.size() - 2)
		var b := posmod(floori(j), m)
		var r0 := rows[a][b].lerp(rows[a][(b + 1) % m], j - floorf(j))
		var r1 := rows[a + 1][b].lerp(rows[a + 1][(b + 1) % m], j - floorf(j))
		return r0.lerp(r1, i - a)
	var j := at
	for i in n + 1:
		var t := lerpf(t0, t1, float(i) / n) * (rows.size() - 1)
		j += rng.randf_range(-0.34, 0.34)
		var q: Vector3 = on.call(t, j)
		var mid := Vector3.ZERO
		for v in rows[clampi(roundi(t), 0, rows.size() - 1)]:
			mid += v / m
		line.append(q)
		outs.append((q - mid).normalized())
	var rock := p.ground("basalt")
	for i in n:
		var ends := []
		for e in 2:
			var q := line[i + e]
			var o := outs[i + e]
			var along := (line[mini(i + e + 1, n)] - line[maxi(i + e - 1, 0)]).normalized()
			var side := along.cross(o).normalized()
			var pinch := sin(PI * clampf((i + e) / float(n), 0.0, 1.0))
			var gap := (0.07 + 0.21 * pinch) * (1.0 + 0.4 * sin((i + e) * 2.1))
			ends.append([q + o * 0.10, side, o, gap, 0.30 + 0.55 * pinch])
		for w: float in [-1.0, 1.0]:
			var pts := []
			for e in 2:
				var f: Array = ends[e]
				pts.append([f[0] + f[1] * w * f[3] * 0.4, f[0] + f[1] * w * f[3] * 1.5 + f[2] * f[4], f[0] + f[1] * w * (f[3] + 1.25) - f[2] * 0.35])
			for lane in 2:
				var a: Vector3 = pts[0][lane]
				var b: Vector3 = pts[1][lane]
				var c: Vector3 = pts[1][lane + 1]
				var d: Vector3 = pts[0][lane + 1]
				var want: Vector3 = ends[0][2] + (ends[0][1] as Vector3) * w * (-0.8 if lane == 0 else 0.8)
				var hot := [Color(3.2, 0.72, 0.20), Color(0.95, 0.78, 0.74)] if lane == 0 else [LAVA * 1.02, LAVA * 0.85]
				var first := rock.verts.size()
				for v: Array in [[a, hot[0]], [b, hot[0]], [c, hot[1]], [d, hot[1]]]:
					var g: Vector3 = v[0]
					rock.vert(p.xf * g, v[1], Vector2(g.x + g.z, -g.y) * 0.16)
				if (c - a).cross(b - a).dot(want) > 0.0:
					rock.tri(first, first + 1, first + 2)
					rock.tri(first, first + 2, first + 3)
				else:
					rock.tri(first, first + 2, first + 1)
					rock.tri(first, first + 3, first + 2)
		# The glow itself: narrow, and dull except at its heart.
		p.k.tile(T.LIGHT, 0.4, 0.4, 0.6, 0.6)
		var first := p.k.verts.size()
		for e in 2:
			var f: Array = ends[e]
			var heat := (0.28 + 0.36 * sin(PI * (i + e) / float(n))) * (0.75 + 0.25 * sin((i + e) * 1.7))
			for w: float in [-0.62, 0.0, 0.62]:
				p.k.vert(f[0] + f[1] * w * f[3], (EMBER if w != 0.0 else Color(1.0, 0.52, 0.14)) * heat * (0.55 if w != 0.0 else 1.0), Vector2(0.5, 0.5))
		for w in 2:
			p.k.tri(first + w, first + w + 1, first + w + 4)
			p.k.tri(first + w, first + w + 4, first + w + 3)
		p.k._face_up(first, ends[0][2])


## The stump of the rib that fell, behind the arch. Its broken end shows layer on
## layer of old flows round a core that is still dull red.
static func _stump(p: Prop, side: float, away: float) -> void:
	var rng := p.rng
	const M := 9
	var end := 0.30 if side < 0.0 else 0.17
	var rows: Array[PackedVector3Array] = []
	var last := Vector3.ZERO
	var way := Vector3.ZERO
	for i in 9:
		var a := lerpf(-0.14, end * PI, i / 8.0)
		var c := Vector3(side * cos(a) * 30.5, sin(a) * 25.0 - 1.5, away + 1.5 * sin(a * 2.0))
		way = (Vector3(-side * sin(a) * 30.5, cos(a) * 25.0, 0)).normalized()
		var out := Vector3(0, 0, 1).cross(way).normalized()
		var fat := lerpf(5.0, 3.0, i / 8.0)
		var ring := PackedVector3Array()
		for j in M:
			var g := TAU * j / M
			var r := fat * rng.randf_range(0.82, 1.16)
			ring.append(c + out * sin(g) * r + Vector3(0, 0, cos(g) * r * 0.9) + (way * rng.randf_range(-1.3, 1.5) if i == 8 else Vector3.ZERO))
		rows.append(ring)
		last = c
	Rockwork.skin(p, "basalt", rows, true, LAVA * 0.92, 0.048, 0.62, Vector3.ZERO, -6.0)
	var rock := p.ground("basalt")
	var hub := last - way * 0.9
	for j in M:
		var a := rows[8][j]
		var b := rows[8][(j + 1) % M]
		var a1 := a.lerp(hub, 0.55) - way * 0.5
		var b1 := b.lerp(hub, 0.55) - way * 0.5
		for t: Array in [[a, b, b1, 0.95, 0.95, 0.6], [a, b1, a1, 0.95, 0.6, 0.6], [a1, b1, hub, 0.7, 0.7, 2.0]]:
			var flip: bool = ((t[2] as Vector3) - t[0]).cross((t[1] as Vector3) - t[0]).dot(way) < 0.0
			var first := rock.verts.size()
			for n in 3:
				var q: Vector3 = t[n]
				var v: float = t[3 + n]
				rock.vert(p.xf * q, Color(v * 1.9, v * 0.62, v * 0.35) if v > 1.5 else LAVA * v, Vector2(q.x, q.z) * 0.12)
			if flip:
				rock.tri(first, first + 2, first + 1)
			else:
				rock.tri(first, first + 1, first + 2)
	for z: float in [away - 3.0, away + 3.0]:
		p.view.solid(p.xf * Vector3(side * 30.5, 0, z), 4.6)


# --- Lava -----------------------------------------------------------------------

## Rough lava: a heap of clinker, all points and edges.
static func clinker(view: CourseView, s: float, u: float, big: float, dice: int) -> void:
	var p := view.prop(s, u, 0.0, dice)
	var rng := p.rng
	p.damp = 0.2
	var n := 2 if big < 1.0 else 3
	for i in n:
		var a := rng.randf() * TAU
		var off := Vector2(cos(a), sin(a)) * big * (0.0 if i == 0 else 0.85)
		var size := big * (1.0 if i == 0 else rng.randf_range(0.45, 0.7))
		var at := p.on_snow(off.x, off.y, size * 0.22)
		if i == 0 or rng.randf() < 0.5:
			Rockwork.block(p, "basalt", at, Vector3(size, size * rng.randf_range(0.65, 1.0), size * 0.9), 4, LAVA, 0.68, 0.16, Basis(Vector3.UP, rng.randf() * TAU))
		else:
			Rockwork.spike(p, "basalt", at - Vector3.UP * size * 0.4, at + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(1.2, 2.0), rng.randf_range(-0.5, 0.5)) * size, size * 0.7, 5, LAVA)
	p.mound(0, 0, big * 0.85, 0.30, 0.9, 9, 1.0, 0.5)
	p.done()
	view.solid(p.xf.origin, big * 0.95)


## A horn of lava, leaning the way it was pushed.
static func horn(view: CourseView, s: float, u: float, tall: float, lean: float, dice: int) -> void:
	var p := view.prop(s, u, 0.0, dice)
	var rng := p.rng
	var r := tall * 0.30
	Rockwork.spike(p, "basalt", p.on_snow(0, 0, -0.8), Vector3(lean * tall, tall, rng.randf_range(-0.3, 0.3) * tall), r, 7, LAVA)
	for i in 3:
		var a := rng.randf() * TAU
		var q := p.on_snow(cos(a) * r * 1.3, sin(a) * r * 1.3, -0.4)
		Rockwork.spike(p, "basalt", q, q + Vector3(lean * tall * 0.5 + rng.randf_range(-0.3, 0.3), tall * rng.randf_range(0.30, 0.62), rng.randf_range(-0.4, 0.4)), r * 0.62, 5, LAVA)
	p.mound(0, 0, r * 1.7, 0.45, 1.3, 10, 1.0, 0.6)
	p.done()
	view.solid(p.xf.origin, r * 1.8)


## Ropy lava: a skin that wrinkled into coils as the melt dragged it along, lobe
## upon lobe, swept clean of snow on its crests.
static func ropes(view: CourseView, s: float, u: float, big: float, dice: int) -> void:
	var p := view.prop(s, u, 0.0, dice)
	var rng := p.rng
	var k := p.k
	for lobe in 3:
		var x0 := (lobe - 1) * big * 0.75 + rng.randf_range(-0.2, 0.2)
		var z0 := [-0.35, 0.3, -0.1][lobe] * big as float
		var wide := big * rng.randf_range(0.55, 0.72)
		for i in 7:
			var back := i * 0.20 * big * 0.62
			var pts := []
			var r := 0.10 * big * (1.15 - i * 0.05) * rng.randf_range(0.85, 1.15)
			for j in 9:
				var t := lerpf(-1.0, 1.0, j / 8.0)
				var x := x0 + t * wide * (1.0 - i * 0.05)
				var z := z0 - (1.0 - t * t) * big * 0.55 + back + rng.randf_range(-0.03, 0.03) * big
				pts.append(p.on_snow(x, z, (0.10 + 0.16 * sin(PI * minf((i + 1) / 5.0, 1.0)) * (1.0 - 0.7 * t * t)) * big))
			var c := Color(0.52, 0.50, 0.53) * rng.randf_range(0.75, 1.15)
			k.tile(T.STONE).tube(pts, [r], 5, c, -1, rng.randf())
			if i % 3 == 2 and rng.randf() < 0.8:
				k.ridge((pts[2] as Vector3) + Vector3.UP * r * 0.85, (pts[5] as Vector3) + Vector3.UP * r * 0.85, r * 0.8, 0.07, 3)
	p.skirt(0, 0, big * 1.15, big * 0.6, 0.12, 0.7, 0.5)
	p.done()
	view.solid(p.xf * Vector3(-big * 0.6, 0, 0), big * 0.7)
	view.solid(p.xf * Vector3(big * 0.6, 0, 0), big * 0.7)


## Basalt columns: a wall of six-sided pillars, `long` metres of it across the
## slope or along it, stepping up from front to back. Some have come away.
static func columns(view: CourseView, s: float, u: float, turn: float, long: float, deep: int, tall: float, dice: int) -> void:
	var p := view.prop(s, u, turn, dice)
	var rng := p.rng
	var stone := p.ground("hexed")
	const R := 0.62
	var n := roundi(long / (R * 1.732))
	var lean := Vector3(rng.randf_range(-0.05, 0.05), 0, -0.05)
	for row in deep:
		for i in n:
			var x := (i - (n - 1) * 0.5) * R * 1.732 + (R * 0.866 if row % 2 else 0.0)
			var z := -row * R * 1.5
			var side := absf(x) / (long * 0.5)
			var high := tall * lerpf(0.42, 1.0, float(row + 1) / deep) * (1.0 - 0.55 * side * side) * rng.randf_range(0.78, 1.10)
			if row == 0 and rng.randf() < 0.25:
				high *= 0.35
			_pillar(p, stone, p.on_snow(x, z, -0.7), Vector3.UP + lean, high + 0.7, R * 0.985, rng, row == deep - 1)
	# Lengths that have fallen, at the foot.
	for i in maxi(n / 3, 2):
		var at := p.on_snow(rng.randf_range(-0.5, 0.5) * long, rng.randf_range(1.2, 2.6), R * 0.55)
		var way := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.05, 0.25), rng.randf_range(-0.5, 0.5)).normalized()
		_pillar(p, stone, at, way, rng.randf_range(1.0, 2.4), R * 0.9, rng, false)
	p.skirt(0, -deep * R * 0.75, long * 0.5, deep * R * 0.8, 0.5, 1.4, 0.6)
	p.done()
	var c := 0
	while c * 1.8 <= long:
		view.solid(p.xf * Vector3(-long * 0.5 + c * 1.8, 0, -deep * R * 0.7), maxf(deep * R * 0.85, 1.1))
		c += 1


static func _pillar(p: Prop, stone: SlopeKit, foot: Vector3, up: Vector3, long: float, r: float, rng: RandomNumberGenerator, back: bool) -> void:
	up = up.normalized()
	var x := up.cross(Vector3.BACK if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(up)
	var own := LAVA * p.tone * rng.randf_range(0.80, 1.18)
	var from := rng.randf()
	var top := foot + up * long
	for i in 6:
		var a := TAU * (i + 0.5) / 6.0
		var b := TAU * (i + 1.5) / 6.0
		var d0 := (x * cos(a) + z * sin(a)) * r
		var d1 := (x * cos(b) + z * sin(b)) * r
		if back and (d0 + d1).z < -0.5 * r and up.y > 0.9:
			continue
		var first := stone.verts.size()
		for q: Array in [[top + d0, 0.0, 0.0, 1.0], [top + d1, 1.0, 0.0, 1.0], [foot + d1, 1.0, 1.0, 0.5], [foot + d0, 0.0, 1.0, 0.5]]:
			stone.vert(p.xf * (q[0] as Vector3), own * (q[3] as float), Vector2(q[1], from + q[2] * long / 8.0))
		stone.tri(first, first + 2, first + 1)
		stone.tri(first, first + 3, first + 2)
		# Its cap: snow where it is level, bare where it broke at a slant.
	var snowy := up.y > 0.9
	var kit := p.k if snowy else stone
	if snowy:
		kit.tile(T.SNOW)
	var hub := top + up * (0.16 if snowy else 0.0)
	var first := kit.verts.size()
	kit.vert(hub if snowy else p.xf * hub, Color.WHITE if snowy else own, Vector2(0.5, 0.5))
	for i in 6:
		var a := TAU * (i + 0.5) / 6.0
		var q := top + (x * cos(a) + z * sin(a)) * r * 0.99 + up * (0.05 if snowy else 0.0)
		kit.vert(q if snowy else p.xf * q, SlopeKit.grey(0.90) if snowy else own, Vector2(0.5 + 0.5 * cos(a), 0.5 + 0.5 * sin(a)))
	for i in 6:
		kit.tri(first, first + 1 + i, first + 1 + (i + 1) % 6)
	kit._face_up(first, up if snowy else p.xf.basis * up)


# --- Warm ground -------------------------------------------------------------------

## A steam vent: a low chimney it has built itself out of what the steam carried,
## crusted with sulphur, on ground too warm for snow. Returns what `steam` wants.
static func vent(view: CourseView, s: float, u: float, big: float, dice: int) -> Array:
	var p := view.prop(s, u, 0.0, dice)
	var rng := p.rng
	var k := p.k
	const N := 11
	var bump := []
	for j in N:
		bump.append(rng.randf_range(0.84, 1.18))
	var rows: Array[PackedVector3Array] = []
	for i in 5:
		var r: float = [2.6, 1.75, 1.05, 0.55, 0.34][i] * big
		var h: float = [-0.12, 0.10, 0.42, 0.98, 0.86][i] * big
		var ring := PackedVector3Array()
		for j in N:
			var a := TAU * j / N
			var q := Vector2(cos(a), sin(a)) * r * (bump[j] as float) * rng.randf_range(0.92, 1.08)
			ring.append(p.on_snow(q.x, q.y, h * (rng.randf_range(0.88, 1.12) if i else 1.0)))
		rows.append(ring)
	# Wet black gravel at the edge, then crust: yellow, orange where it is hottest.
	var tint := [Color(0.42, 0.38, 0.36), Color(0.70, 0.60, 0.42), Color(1.55, 1.32, 0.55), Color(1.95, 1.62, 0.46), Color(0.16, 0.12, 0.10)]
	for i in 4:
		for j in N:
			var first := k.verts.size()
			k.tile(T.MOSS)
			for q: Array in [[i, j, 0, 0], [i, (j + 1) % N, 1, 0], [i + 1, (j + 1) % N, 1, 1], [i + 1, j, 0, 1]]:
				var c: Color = tint[q[0]]
				if q[0] in [1, 2] and _odd(q[1], q[0]) > 0.55:
					c = Color(1.25, 1.18, 1.05)      # bleached
				k.vert(rows[q[0]][q[1]], c * rng.randf_range(0.86, 1.12), Vector2(q[2], q[3]))
			k.tri(first, first + 1, first + 2)
			k.tri(first, first + 2, first + 3)
			k._face_up(first, Vector3.UP if i < 3 else -Vector3(rows[3][j].x, -0.3, rows[3][j].z))
	# The throat.
	var throat := k.tile(T.TREAD, 0.1, 0.45, 0.2, 0.5).verts.size()
	k.vert(p.on_snow(0, 0, 0.45 * big), SlopeKit.grey(0.25), Vector2(0.5, 0.5))
	for j in N:
		k.vert(rows[4][j], SlopeKit.grey(0.35), Vector2(0.5, 0.5))
	for j in N:
		k.tri(throat, throat + 1 + j, throat + 1 + (j + 1) % N)
	k._face_up(throat, Vector3.UP)
	# Needles of sulphur round the lip, and stones thrown clear.
	for i in 16:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.42, 1.15) * big
		var q := p.on_snow(cos(a) * r, sin(a) * r, (0.9 - 0.62 * (r / big - 0.42)) * big)
		p.fine.tile(T.MOSS).rod(q - Vector3.UP * 0.1, q + Vector3(cos(a) * 0.16, rng.randf_range(0.10, 0.30), sin(a) * 0.16) * big, 0.05 * big, 0.008, 4, Color(2.3, 1.9, 0.50) * rng.randf_range(0.8, 1.1))
	for i in 5:
		var a := rng.randf() * TAU
		var r := rng.randf_range(1.9, 3.2) * big
		k.stone(p.on_snow(cos(a) * r, sin(a) * r, 0.05), Vector3.ONE * rng.randf_range(0.14, 0.34) * big, 3, 0.4, T.STONE, Color(0.55, 0.50, 0.50))
	p.soil = 0.3
	p.damp = 0.15
	p.done()
	view.solid(p.xf.origin, 1.7 * big)
	return [p.xf * p.on_snow(0, 0, 0.75 * big), 13.0 * big + 3.0, 5.6 * big, 0.80, 12]


static func _odd(a: int, b: int) -> float:
	return Textures._hash(a, b, 63)


## Meltwater held in basins it has walled in for itself, one spilling to the next,
## with ice reaching in from their rims.
static func pools(view: CourseView, s: float, u: float, big: float, dice: int) -> Array:
	var p := view.prop(s, u, 0.0, dice)
	var rng := p.rng
	var k := p.k
	var out := []
	const N := 14
	var at := Vector2.ZERO
	for n in 3:
		var r := big * [1.0, 0.78, 0.60][n] as float
		var ring: Array[Vector2] = []
		for j in N:
			var a := TAU * j / N
			ring.append(at + Vector2(cos(a), sin(a)) * r * rng.randf_range(0.86, 1.12))
		var level := -INF
		for q in ring:
			level = maxf(level, p.snow_y(q.x, q.y))
		level += 0.06
		# The dam: pale mineral, streaked where it runs over.
		for j in N:
			var a := ring[j]
			var b := ring[(j + 1) % N]
			var oa := (a - at).normalized()
			var ob := (b - at).normalized()
			var rim := level + 0.16
			for lane: Array in [[a - oa * 0.05, rim - 0.20, a + oa * 0.10, rim, 0.75], [a + oa * 0.10, rim, a + oa * 0.42, rim - 0.06, 1.25], [a + oa * 0.42, rim - 0.06, a + oa * 0.95, INF, 1.0]]:
				var a1: Vector2 = lane[0]
				var a2: Vector2 = lane[2]
				var off1 := a1 - a
				var off2 := a2 - a
				var b1 := b + ob * off1.dot(oa)
				var b2 := b + ob * off2.dot(oa)
				var low := func(q: Vector2) -> float: return p.snow_y(q.x, q.y) - 0.15 if lane[3] == INF else lane[3]
				var first := k.tile(T.CONCRETE).verts.size()
				var c := Color(1.30, 1.20, 1.02).lerp(Color(1.12, 1.30, 1.42), 0.35 + 0.35 * sin(j * 1.9 + n)) * (lane[4] as float) * rng.randf_range(0.92, 1.05)
				k.vert(Vector3(a1.x, lane[1], a1.y), c, Vector2(0, 0))
				k.vert(Vector3(b1.x, lane[1], b1.y), c, Vector2(1, 0))
				k.vert(Vector3(b2.x, low.call(b2), b2.y), c * 0.82, Vector2(1, 1))
				k.vert(Vector3(a2.x, low.call(a2), a2.y), c * 0.82, Vector2(0, 1))
				k.tri(first, first + 1, first + 2)
				k.tri(first, first + 2, first + 3)
				k._face_up(first, Vector3(oa.x, 0.6, oa.y) * (-1.0 if lane[4] == 0.75 else 1.0) + Vector3.UP * 0.3)
		# Water: black in the middle, where it is deep and too warm to freeze.
		var hub := k.tile(T.GLASS, 0.40, 0.55, 0.62, 0.78).verts.size()
		k.vert(Vector3(at.x, level, at.y), Color(0.30, 0.62, 0.66), Vector2(0.5, 0.5))
		for j in N:
			var q := at + (ring[j] - at) * 0.62
			k.vert(Vector3(q.x, level, q.y), Color(0.55, 1.05, 1.02), Vector2(0.5 + 0.5 * cos(j * 0.45), 0.5 + 0.5 * sin(j * 0.45)))
		for j in N:
			k.tri(hub, hub + 1 + j, hub + 1 + (j + 1) % N)
		k._face_up(hub, Vector3.UP)
		# Ice round the edge of it.
		var ice := k.tile(T.ICE).verts.size()
		for j in N:
			var q := at + (ring[j] - at) * rng.randf_range(0.50, 0.72)
			k.vert(Vector3(ring[j].x, level + 0.035, ring[j].y), Color(1.02, 1.08, 1.12), Vector2(j % 2, 0))
			k.vert(Vector3(q.x, level + 0.03, q.y), Color(0.72, 0.92, 1.0), Vector2(j % 2, 1))
		for j in N:
			var a := ice + j * 2
			var b := ice + (j + 1) % N * 2
			k.tri(a, b, b + 1)
			k.tri(a, b + 1, a + 1)
		k._face_up(ice, Vector3.UP)
		var mouth := Vector3(at.x, level - 0.12, at.y - r * 1.02)
		p.fine.icicles(mouth + Vector3(-r * 0.6, 0, 0.1), mouth + Vector3(r * 0.6, 0, 0.1), 7, 0.6)
		view.solid(p.xf * Vector3(at.x, 0, at.y), r * 1.12)
		out.append([p.xf * Vector3(at.x, level, at.y), 7.0, r * 2.2, 0.42, 6])
		at += Vector2(rng.randf_range(-0.7, 0.7), -1.0) * (r + big * [0.86, 0.66, 0.5][n] as float) * 0.98
	p.soil = 0.2
	p.damp = 0.1
	p.done()
	return out


## A tree the hot gas killed standing: bark gone, limbs burnt to stubs, one side
## of it silver and the other still black.
static func dead_tree(view: CourseView, s: float, u: float, tall: float, dice: int) -> void:
	var p := view.prop(s, u, float(dice) * 1.7, dice)
	var rng := p.rng
	var k := p.k
	var lean := Vector3(rng.randf_range(-0.14, 0.14), 0, rng.randf_range(-0.14, 0.14))
	var pts := []
	var radii := []
	var tints := []
	for i in 6:
		var t := i / 5.0
		pts.append(p.on_snow(0, 0, -0.5) + Vector3(lean.x * t * tall + rng.randf_range(-0.07, 0.07), t * (tall + 0.5), lean.z * t * tall + rng.randf_range(-0.07, 0.07)))
		radii.append(tall * lerpf(0.050, 0.014, pow(t, 0.8)))
		tints.append(Color(0.30, 0.28, 0.29).lerp(Color(1.10, 1.05, 1.02), smoothstep(0.35, 0.9, t) * rng.randf_range(0.5, 1.0)))
	k.tile(T.BARK).tube(pts, radii, 6, Color.WHITE, T.GRAIN, 0.0, tints)
	k.tile(T.BARK).rod(pts[5], (pts[5] as Vector3) + Vector3(0.10, 0.5, 0.05), radii[5] * 0.9, 0.01, 4, tints[5])      # the split top
	for i in 9:
		var t := rng.randf_range(0.28, 0.94)
		var at: Vector3 = (pts[0] as Vector3).lerp(pts[5], t)
		at = (pts[floori(t * 5.0)] as Vector3).lerp(pts[mini(floori(t * 5.0) + 1, 5)], fposmod(t * 5.0, 1.0))
		var a := i * 2.4 + rng.randf_range(-0.5, 0.5)
		var long := tall * rng.randf_range(0.10, 0.34) * (1.15 - t * 0.7)
		var way := Vector3(cos(a), rng.randf_range(-0.15, 0.40), sin(a)).normalized()
		var r := tall * 0.012 * (1.4 - t)
		var c := Color(0.34, 0.31, 0.31).lerp(Color(1.0, 0.96, 0.94), rng.randf())
		var mid := at + way * long * 0.55
		var tip := mid + (way + Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.5, 0.2), rng.randf_range(-0.4, 0.4))) * long * 0.45
		k.tile(T.BARK).tube([at, mid, tip], [r, r * 0.7, r * 0.2], 4, c)
		if long > tall * 0.16:
			p.fine.tile(T.BARK).rod(mid, mid + (way.rotated(Vector3.UP, 0.9) + Vector3.UP * 0.2) * long * 0.35, r * 0.5, r * 0.1, 3, c)
			p.fine.ridge(at + Vector3.UP * r, mid + Vector3.UP * r * 0.8, r * 0.9, 0.06, 2)
	for i in 4:
		var a := TAU * i / 4.0 + rng.randf()
		k.tile(T.BARK).rod(p.on_snow(0, 0, 0.18), p.on_snow(cos(a) * tall * 0.13, sin(a) * tall * 0.13, -0.12), radii[0] * 0.75, radii[0] * 0.25, 4, Color(0.34, 0.31, 0.31))
	p.mound(0, 0, radii[0], 0.28, 0.8, 7)
	p.done()
	view.solid(p.xf.origin, maxf(radii[0] * 1.4, 0.25))


# --- What people left -----------------------------------------------------------------

## A dark blue solar panel on its frame.
static func _panel(p: Prop, at: Vector3, face: Vector3, wide: float, high: float) -> void:
	var x := Vector3.UP.cross(face).normalized()
	var y := face.cross(x)
	var q := func(a: float, b: float, d: float) -> Vector3: return at + x * wide * a + y * high * b + face * d
	p.k.tile(T.GLASS, 0.3, 0.05, 0.5, 0.3)
	for i in 3:
		for j in 2:
			var x0 := lerpf(-0.48, 0.48, i / 3.0) + 0.008
			var x1 := lerpf(-0.48, 0.48, (i + 1) / 3.0) - 0.008
			var y0 := lerpf(-0.48, 0.48, j / 2.0) + 0.01
			var y1 := lerpf(-0.48, 0.48, (j + 1) / 2.0) - 0.01
			p.k.face(q.call(x0, y1, 0.03), q.call(x1, y1, 0.03), q.call(x1, y0, 0.03), q.call(x0, y0, 0.03), Color(0.55, 0.75, 1.35))
	p.k.tile(T.STEEL).crate(at, Vector3(wide, high, 0.05), SlopeKit.grey(1.05), Basis(x, y, face), 9.0)
	p.k.ridge(q.call(-0.48, 0.5, 0.0), q.call(0.48, 0.5, 0.0), 0.05, 0.10, 3)


## An instrument mast: a guyed tripod with a wind vane, spinning cups, a screened
## thermometer and a box that writes it all down.
static func mast(view: CourseView, s: float, u: float, dice: int) -> void:
	var p := view.prop(s, u, 0.4, dice)
	var k := p.k
	var rng := p.rng
	const TOP := 6.4
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		var foot := p.on_snow(cos(a) * 1.05, sin(a) * 1.05, -0.35)
		k.tile(T.STEEL).rod(foot, Vector3(0, 1.75, 0), 0.034, 0.030, 5, SlopeKit.grey(0.85))
		p.fine.tile(T.STEEL).rod(foot.lerp(Vector3(0, 1.75, 0), 0.35), Vector3(0, 0.55, 0), 0.018, 0.018, 4, SlopeKit.grey(0.7))
		p.mound(foot.x, foot.z, 0.08, 0.14, 0.4, 5)
		# Guys, frosted, to iron pins.
		var pin := p.on_snow(cos(a + 1.05) * 3.4, sin(a + 1.05) * 3.4, 0.05)
		p.fine.tile(T.STEEL).rod(pin, Vector3(0, TOP * 0.80, 0), 0.010, 0.010, 3, SlopeKit.grey(1.1))
		p.fine.rod(pin - Vector3.UP * 0.3, pin + Vector3.UP * 0.12, 0.025, 0.025, 4, SlopeKit.grey(0.6))
	for i in 6:
		var y := 0.4 + i
		k.tile(T.PAINT).rod(Vector3(0, y, 0), Vector3(0, y + 1.0, 0), 0.052, 0.050, 6, Color(1.0, 0.30, 0.16) if i % 2 else Color(1.0, 1.0, 0.98))
	k.tile(T.STEEL).bar(Vector3(-0.85, TOP - 0.45, 0), Vector3(0.85, TOP - 0.45, 0), 0.045, 0.045, SlopeKit.grey(0.9))
	# Cups at one end, vane at the other.
	var hub := Vector3(-0.82, TOP - 0.08, 0)
	k.rod(hub - Vector3.UP * 0.35, hub, 0.02, 0.02, 4, SlopeKit.grey(0.8))
	for i in 3:
		var a := TAU * i / 3.0 + 0.3
		var tip := hub + Vector3(cos(a), 0, sin(a)) * 0.24
		k.tile(T.STEEL).rod(hub, tip, 0.010, 0.010, 3, SlopeKit.grey(0.7))
		k.tile(T.TREAD).loft([[tip + Vector3.UP * 0.07, 0.05, 0.05, SlopeKit.grey(0.9)], [tip, 0.085, 0.085, SlopeKit.grey(0.9)], [tip - Vector3.UP * 0.08, 0.03, 0.03, SlopeKit.grey(0.9)]], 6)
	var vane := Vector3(0.82, TOP - 0.05, 0)
	k.tile(T.STEEL).rod(vane - Vector3.UP * 0.4, vane, 0.02, 0.02, 4, SlopeKit.grey(0.8))
	k.rod(vane + Vector3(0, 0, -0.35), vane + Vector3(0.06, 0, 0.35), 0.018, 0.018, 4, SlopeKit.grey(0.9))
	k.tile(T.PAINT).leaf(vane + Vector3(0.04, 0.16, 0.16), vane + Vector3(0.08, 0.20, 0.46), vane + Vector3(0.08, -0.14, 0.46), vane + Vector3(0.04, -0.10, 0.16), 1, 1, Color(1.0, 0.42, 0.10))
	# The thermometer's screen: a stack of white saucers.
	for i in 6:
		var at := Vector3(0.42, 2.45 + i * 0.075, 0.0)
		k.tile(T.PAINT).loft([[at + Vector3.UP * 0.045, 0.07, 0.07, Color.WHITE], [at, 0.15, 0.15, SlopeKit.grey(0.86)]], 8, true, true)
	k.tile(T.STEEL).bar(Vector3(0, 2.62, 0), Vector3(0.40, 2.62, 0), 0.03, 0.03, SlopeKit.grey(0.8))
	_panel(p, Vector3(0, 3.35, 0.22), Vector3(-0.35, 0.55, 0.76).normalized(), 0.95, 0.62)
	k.tile(T.PAINT).crate(Vector3(0, 1.35, 0.16), Vector3(0.44, 0.56, 0.24), Color(0.90, 0.92, 0.90), Basis.IDENTITY, 9.0)
	p.fine.tile(T.PAINT).crate(Vector3(0, 1.40, 0.285), Vector3(0.20, 0.12, 0.01), Color(1.0, 0.72, 0.10), Basis.IDENTITY, 9.0)
	k.blanket(Vector3(-0.22, 1.63, 0.04), Vector3(0.44, 0, 0), Vector3(0, 0, 0.24), 0.12, 1, 1, 0.04)
	p.fine.icicles(Vector3(-0.8, TOP - 0.47, 0), Vector3(0.8, TOP - 0.47, 0), 9, 0.30)
	p.fine.tile(T.TREAD).tube([Vector3(0.05, 1.1, 0.1), p.on_snow(0.6, 0.7, 0.04), p.on_snow(1.6, 1.0, 0.03), p.on_snow(3.0, 0.4, -0.05)], [0.018], 3, SlopeKit.grey(0.7))
	rng.randf()
	p.done()
	view.solid(p.xf.origin, 0.9)


## The seismic station: a concrete vault let into the ground with its hatch
## chained, an aerial, a panel, batteries in a drum, and a cable run on stakes to
## a sensor under its bell.
static func seismic(view: CourseView, s: float, u: float, dice: int) -> void:
	var p := view.prop(s, u, 0.0, dice)
	var k := p.k
	var rng := p.rng
	var low := p.span_y(1.5, 1.3).x
	k.tile(T.CONCRETE).crate(Vector3(0, (0.95 + low - 0.5) * 0.5, 0), Vector3(2.8, 0.95 - low + 0.5, 2.3), SlopeKit.grey(1.12), Basis.IDENTITY, 1.6, 2)
	k.crate(Vector3(0, 1.02, 0), Vector3(3.05, 0.16, 2.55), SlopeKit.grey(1.25), Basis.IDENTITY, 1.6)
	# The hatch: ribbed steel, a wheel to open it, chain and lock.
	var tilt := Basis(Vector3.RIGHT, 0.0)
	k.tile(T.PAINT).crate(Vector3(-0.35, 1.17, 0.25), Vector3(1.25, 0.14, 1.25), Color(0.98, 0.62, 0.12), tilt, 9.0)
	for i in 4:
		p.fine.tile(T.PAINT).bar(Vector3(-0.90 + i * 0.36, 1.26, -0.32), Vector3(-0.90 + i * 0.36, 1.26, 0.82), 0.06, 0.05, Color(0.85, 0.50, 0.10))
	for i in 10:
		var a := TAU * i / 10.0
		var b := TAU * (i + 1) / 10.0
		p.fine.tile(T.STEEL).rod(Vector3(-0.35 + cos(a) * 0.24, 1.40, 0.25 + sin(a) * 0.24), Vector3(-0.35 + cos(b) * 0.24, 1.40, 0.25 + sin(b) * 0.24), 0.022, 0.022, 4, SlopeKit.grey(0.7))
	k.blanket(Vector3(0.30, 1.10, -1.2), Vector3(1.15, 0, 0), Vector3(0, 0, 2.35), 0.34, 2, 3, 0.12)
	k.blanket(Vector3(-1.45, 1.10, -1.2), Vector3(1.9, 0, 0), Vector3(0, 0, 0.75), 0.26, 3, 1, 0.10)
	p.fine.icicles(Vector3(-1.45, 0.94, 1.28), Vector3(1.45, 0.94, 1.28), 14, 0.5)
	# Aerial and panel on a pole behind.
	k.tile(T.STEEL).rod(Vector3(1.15, 0.9, -0.9), Vector3(1.15, 5.2, -0.9), 0.05, 0.04, 6, SlopeKit.grey(0.9))
	k.rod(Vector3(0.3, 4.9, -0.9), Vector3(2.0, 4.9, -0.9), 0.022, 0.022, 4, SlopeKit.grey(0.95))
	for i in 7:
		var x := 0.35 + i * 0.27
		k.rod(Vector3(x, 4.9, -0.9 - 0.42 + i * 0.03), Vector3(x, 4.9, -0.9 + 0.42 - i * 0.03), 0.012, 0.012, 3, SlopeKit.grey(1.0))
	_panel(p, Vector3(1.15, 3.6, -0.70), Vector3(-0.45, 0.50, 0.74).normalized(), 1.35, 0.90)
	# Battery drum, strapped to the wall.
	var drum := p.on_snow(-1.95, 0.35, -0.2)
	k.tile(T.PAINT).loft([[drum + Vector3.UP * 1.12, 0.31, 0.31, Color(0.18, 0.36, 0.62)], [drum + Vector3.UP * 0.75, 0.31, 0.31, Color(0.20, 0.40, 0.68)], [drum + Vector3.UP * 0.72, 0.335, 0.335, Color(0.16, 0.32, 0.56)], [drum + Vector3.UP * 0.68, 0.31, 0.31, Color(0.20, 0.40, 0.68)], [drum, 0.31, 0.31, Color(0.22, 0.30, 0.42)]], 10)
	k.tile(T.SNOW).loft([[drum + Vector3.UP * 1.36, 0.06, 0.06, Color.WHITE], [drum + Vector3.UP * 1.26, 0.24, 0.24, Color.WHITE], [drum + Vector3.UP * 1.11, 0.33, 0.33, SlopeKit.grey(0.85)]], 8, true, false)
	# The sensor out by itself, its cable on stakes.
	var bell := p.on_snow(-4.6, 1.9)
	k.tile(T.STEEL).loft([[bell + Vector3.UP * 0.62, 0.08, 0.08, SlopeKit.grey(1.1)], [bell + Vector3.UP * 0.50, 0.30, 0.30, SlopeKit.grey(1.1)], [bell - Vector3.UP * 0.1, 0.40, 0.40, SlopeKit.grey(0.8)]], 9)
	var last := Vector3(-1.4, 0.8, 0.8)
	for i in 4:
		var at := p.on_snow(lerpf(-1.9, -4.4, i / 3.0), lerpf(1.1, 1.9, i / 3.0))
		p.fine.tile(T.PLANK).bar(at - Vector3.UP * 0.4, at + Vector3.UP * 0.55, 0.05, 0.05, Color(1.4, 0.9, 0.5), Vector3.BACK)
		p.fine.tile(T.TREAD).tube([last, last.lerp(at + Vector3.UP * 0.5, 0.5) - Vector3.UP * 0.12, at + Vector3.UP * 0.5], [0.016], 3, SlopeKit.grey(0.6))
		last = at + Vector3.UP * 0.5
	p.mound(bell.x, bell.z, 0.36, 0.22, 0.6, 7)
	p.mound(drum.x, drum.z, 0.31, 0.24, 0.6, 7)
	p.skirt(0, 0, 1.45, 1.2, 0.55, 1.3)
	rng.randf()
	p.done()
	view.solid(p.xf.origin, 1.9)
	view.solid(p.xf * bell, 0.4)


## A gas warning on two pipes, one of them bent.
static func warning(view: CourseView, s: float, u: float, turn: float, dice: int) -> void:
	var p := view.prop(s, u, turn, dice)
	var k := p.k
	var lean := p.rng.randf_range(-0.07, 0.07)
	var tilt := Basis(Vector3.BACK, lean)
	var board := SlopeKit.new()
	var at := Vector3(0, 1.95, 0.06)
	var q := func(x: float, y: float, z: float) -> Vector3: return at + tilt * Vector3(x, y, z)
	board.face(q.call(-0.72, 0.72, 0.03), q.call(0.72, 0.72, 0.03), q.call(0.72, -0.72, 0.03), q.call(-0.72, -0.72, 0.03), p.tone)
	p.ground("gas").append(board, p.xf)
	k.tile(T.STEEL).crate(at, Vector3(1.48, 1.48, 0.05), SlopeKit.grey(0.75), tilt, 9.0)
	for x: float in [-0.5, 0.5]:
		k.tile(T.STEEL).tube([p.on_snow(x, -0.02, -0.5), Vector3(x + 0.02, 1.1, -0.02), q.call(x, 0.80, -0.06)], [0.04], 5, Color(0.92, 0.80, 0.66))
		p.mound(x, -0.02, 0.05, 0.16, 0.45, 6)
		for y: float in [-0.5, 0.5]:
			p.fine.stud(q.call(x, y, 0.035), Vector3.BACK, 0.035)
	k.ridge(q.call(-0.74, 0.74, 0.0), q.call(0.74, 0.74, 0.0), 0.05, 0.12, 4)
	p.fine.icicles(q.call(-0.65, -0.74, 0.02), q.call(0.65, -0.74, 0.02), 5, 0.24)
	p.done()
	view.solid(p.xf.origin, 0.55)


## A rope along the edge of a drop, on ash poles, hung with scraps of flag.
static func rope(view: CourseView, from: float, to: float, side: float, out: float) -> void:
	var at := from
	var n := 0
	var last: Vector3
	var dice := RandomNumberGenerator.new()
	dice.seed = int(from) + int(side) * 3 + 11
	while at <= to:
		var u := (CourseDef.key_at(view.course.width_keys, at) + out + 0.3 * sin(at * 0.2)) * side
		var p := view.prop(at, u, 0.0, n + int(from))
		var k := p.k
		var lean := Vector3(dice.randf_range(-0.12, 0.12), 0, dice.randf_range(-0.12, 0.12))
		k.tile(T.BARK).rod(p.on_snow(0, 0, -0.5), Vector3(0, 1.36, 0) + lean, 0.05, 0.04, 5, Color(1.25, 1.10, 0.95), T.GRAIN)
		k.tile(T.PAINT).rod(Vector3(0, 1.10, 0) + lean * 0.8, Vector3(0, 1.30, 0) + lean * 0.96, 0.056, 0.053, 5, Color(1.0, 0.40, 0.08))
		Trackside._cap(p.fine, Vector3(0, 1.36, 0) + lean, 0.05, 0.10)
		p.mound(0, 0, 0.05, 0.18, 0.5, 6)
		var tie := p.xf * (Vector3(0, 1.18, 0) + lean * 0.86)
		if n > 0:
			var a := p._back * last
			var b := p._back * tie
			var sag := dice.randf_range(0.14, 0.42)
			var pts := []
			for i in 6:
				var t := i / 5.0
				pts.append(a.lerp(b, t) - Vector3.UP * sag * 4.0 * t * (1.0 - t))
			k.tile(T.ROPE).tube(pts, [0.026], 4, Color(1.15, 1.1, 1.0))
			for i in 3:
				var h: Vector3 = (pts[i + 1] as Vector3).lerp(pts[i + 2], 0.4)
				var way: Vector3 = ((pts[i + 2] as Vector3) - pts[i + 1]).normalized()
				var c := [Color(1.0, 0.42, 0.08), Color(0.98, 0.85, 0.12)][(n + i) % 2] as Color
				p.fine.tile(T.CLOTH).leaf(h - way * 0.13, h + way * 0.13, h + way * 0.03 + Vector3(0.05, -0.34, 0.03), h - way * 0.03 + Vector3(0.05, -0.34, 0.03), 1, 1, c)
		last = tie
		p.done()
		view.solid(p.xf.origin, 0.15)
		at += 5.0
		n += 1


## A research hut on steel legs: insulated panels with rounded eaves, sun-bleached
## orange, a porthole, a porch with a grating, a stovepipe and a flag of old tape.
static func hut(view: CourseView, s: float, u: float, turn: float, lit: bool, dice: int) -> Vector3:
	var p := view.prop(s, u, turn, dice)
	var k := p.k
	var rng := p.rng
	const HX := 1.75
	const HZ := 3.3
	var lie := p.span_y(HX, HZ)
	var y0 := lie.y + 0.55
	var paint := Color(1.02, 0.44, 0.14) if dice % 2 else Color(0.86, 0.90, 0.92)
	# The section, clockwise from the left foot as seen from +Z.
	var sect: Array[Vector2] = [Vector2(-HX + 0.18, 0), Vector2(-HX, 0.22), Vector2(-HX, 1.75), Vector2(-HX + 0.28, 2.28), Vector2(-0.85, 2.58), Vector2(0.85, 2.58), Vector2(HX - 0.28, 2.28), Vector2(HX, 1.75), Vector2(HX, 0.22), Vector2(HX - 0.18, 0)]
	const PANELS := 5
	for i in PANELS:
		var z0 := lerpf(HZ, -HZ, float(i) / PANELS)
		var z1 := lerpf(HZ, -HZ, float(i + 1) / PANELS)
		var c := paint * rng.randf_range(0.88, 1.06)
		for j in sect.size() - 1:
			var a := sect[j]
			var b := sect[j + 1]
			var first := k.tile(T.PAINT, 0, 0, 1, 1).verts.size()
			var low := lerpf(0.78, 1.0, smoothstep(0.0, 1.2, (a.y + b.y) * 0.5))
			k.face(Vector3(b.x, y0 + b.y, z0 - 0.02), Vector3(b.x, y0 + b.y, z1 + 0.02), Vector3(a.x, y0 + a.y, z1 + 0.02), Vector3(a.x, y0 + a.y, z0 - 0.02), c * low)
			k._face_up(first, Vector3(a.x + b.x, a.y + b.y - 2.4, 0))
			# Aluminium strips over the joints.
			if i > 0:
				p.fine.tile(T.STEEL).bar(Vector3(a.x, y0 + a.y, z0) * Vector3(1.012, 1, 1), Vector3(b.x, y0 + b.y, z0) * Vector3(1.012, 1, 1), 0.10, 0.05, SlopeKit.grey(0.95), Vector3(a.x + b.x, a.y + b.y - 2.4, 0).normalized(), 0, 9.0)
	k.tile(T.STEEL).face(Vector3(-HX + 0.18, y0, -HZ), Vector3(HX - 0.18, y0, -HZ), Vector3(HX - 0.18, y0, HZ), Vector3(-HX + 0.18, y0, HZ), SlopeKit.grey(0.35))
	k._face_up(k.verts.size() - 4, Vector3.DOWN)
	for z: float in [HZ, -HZ]:
		var first := k.tile(T.PAINT).verts.size()
		k.vert(Vector3(0, y0 + 1.2, z), paint * 0.95, Vector2(0.5, 0.5))
		for q in sect:
			k.vert(Vector3(q.x, y0 + q.y, z), paint * 0.86, Vector2(0.5 + q.x * 0.28, 1.0 - q.y / 2.6))
		for j in sect.size():
			k.tri(first, first + 1 + j, first + 1 + (j + 1) % sect.size())
		k._face_up(first, Vector3(0, 0, z))
		for j in sect.size() - 1:
			k.tile(T.STEEL).bar(Vector3(sect[j].x, y0 + sect[j].y, z), Vector3(sect[j + 1].x, y0 + sect[j + 1].y, z), 0.12, 0.10, SlopeKit.grey(0.9), Vector3(0, 0, signf(z)), 0, 9.0)
	# Legs, cross-braced, on timber pads.
	for z: float in [-HZ * 0.72, HZ * 0.72]:
		for x: float in [-1.25, 1.25]:
			var foot := p.on_snow(x, z, -0.5)
			k.tile(T.STEEL).rod(foot, Vector3(x, y0, z), 0.07, 0.07, 6, SlopeKit.grey(0.75))
			p.mound(x, z, 0.10, 0.22, 0.5, 6)
		p.fine.tile(T.STEEL).rod(p.on_snow(-1.25, z, 0.1), Vector3(1.25, y0 - 0.05, z), 0.022, 0.022, 4, SlopeKit.grey(0.6))
		p.fine.tile(T.STEEL).rod(p.on_snow(1.25, z, 0.1), Vector3(-1.25, y0 - 0.05, z), 0.022, 0.022, 4, SlopeKit.grey(0.6))
	k.tile(T.STEEL).bar(Vector3(-1.25, y0 - 0.08, -HZ), Vector3(-1.25, y0 - 0.08, HZ), 0.14, 0.16, SlopeKit.grey(0.55))
	k.bar(Vector3(1.25, y0 - 0.08, -HZ), Vector3(1.25, y0 - 0.08, HZ), 0.14, 0.16, SlopeKit.grey(0.55))
	# The door end faces up the hill, with a porch of open grating and steps.
	Trackside._door(k, p.fine, Vector3(-0.45, y0 + 0.06, HZ + 0.06), Vector3.RIGHT, Vector3.BACK, 0.40, Color(0.36, 0.44, 0.56))
	Trackside.window(k, p.fine, Vector3(0.78, y0 + 1.45, HZ + 0.05), Vector3.RIGHT, Vector3.BACK, 0.34, 0.34, lit, Color(0.92, 0.94, 0.96))
	for side: float in [-1.0, 1.0]:
		for z: float in [-1.6, 0.6]:
			Trackside.window(k, p.fine, Vector3((HX + 0.02) * side, y0 + 1.30, z), Vector3(0, 0, -side), Vector3(side, 0, 0), 0.46, 0.34, lit and z > 0.0, Color(0.92, 0.94, 0.96))
	for i in 8:
		p.fine.tile(T.STEEL).bar(Vector3(-1.15, y0 - 0.02, HZ + 0.12 + i * 0.13), Vector3(0.35, y0 - 0.02, HZ + 0.12 + i * 0.13), 0.05, 0.06, SlopeKit.grey(0.7))
	for x: float in [-1.15, 0.35]:
		k.tile(T.STEEL).bar(Vector3(x, y0 - 0.05, HZ), Vector3(x, y0 - 0.05, HZ + 1.15), 0.06, 0.12, SlopeKit.grey(0.6))
		k.rod(p.on_snow(x, HZ + 1.1, -0.3), Vector3(x, y0 + 1.0, HZ + 1.1), 0.03, 0.03, 4, SlopeKit.grey(0.7))
		k.rod(Vector3(x, y0 + 0.98, HZ + 0.05), Vector3(x, y0 + 0.98, HZ + 1.1), 0.026, 0.026, 4, SlopeKit.grey(0.8))
	for i in 3:
		var y := lerpf(y0 - 0.05, p.snow_y(0.95, HZ + 0.6), (i + 0.6) / 3.0)
		k.tile(T.STEEL).crate(Vector3(0.52 + i * 0.27, y, HZ + 0.62), Vector3(0.28, 0.04, 0.9), SlopeKit.grey(0.8), Basis.IDENTITY, 9.0)
	k.blanket(Vector3(-0.95, y0 + 2.52, -HZ + 0.05), Vector3(1.9, 0, 0), Vector3(0, 0, HZ * 2.0 - 0.1), 0.42, 3, 5, 0.22)
	p.fine.icicles(Vector3(-HX + 0.12, y0 + 2.20, -HZ), Vector3(-HX + 0.12, y0 + 2.20, HZ), 18, 0.55)
	p.fine.icicles(Vector3(HX - 0.12, y0 + 2.20, -HZ), Vector3(HX - 0.12, y0 + 2.20, HZ), 18, 0.55)
	# Stovepipe with a hat.
	var pipe := Vector3(1.0, y0 + 2.3, -1.7)
	k.tile(T.RUST).rod(pipe, pipe + Vector3.UP * 1.5, 0.09, 0.09, 7, SlopeKit.grey(0.9))
	k.loft([[pipe + Vector3.UP * 1.82, 0.02, 0.02, SlopeKit.grey(0.8)], [pipe + Vector3.UP * 1.62, 0.20, 0.20, SlopeKit.grey(0.7)]], 7, true, true)
	p.done()
	for z: float in [-2.2, 0.0, 2.4]:
		view.solid(p.xf * Vector3(0, 0, z), 2.0)
	return p.xf * (pipe + Vector3.UP * 1.7)


## A tunnel tent of canvas over steel hoops. The weather has had the far half of
## it: hoops bent, canvas down inside.
static func tunnel(view: CourseView, s: float, u: float, turn: float, dice: int) -> void:
	var p := view.prop(s, u, turn, dice)
	var k := p.k
	var rng := p.rng
	const HOOPS := 8
	const R := 2.5
	const M := 9
	var rows: Array[PackedVector3Array] = []
	for i in HOOPS:
		var z := 4.6 - i * 1.32
		var gone := smoothstep(3.6, 6.4, i)
		var base := p.snow_y(0, z) - 0.25
		var ring := PackedVector3Array()
		for j in M:
			var a := PI * j / (M - 1)
			var r := R * (1.0 - 0.10 * gone)
			var y := sin(a) * r * (1.0 - 0.62 * gone * sin(a))
			ring.append(Vector3(-cos(a) * r + 0.7 * gone * sin(a), base + y, z + 0.3 * gone * sin(a * 3.0)))
		rows.append(ring)
		for j in M - 1:
			k.tile(T.STEEL if gone < 0.5 else T.RUST).rod(ring[j] * Vector3(1.01, 1, 1) + Vector3.UP * 0.03, ring[j + 1] * Vector3(1.01, 1, 1) + Vector3.UP * 0.03, 0.035, 0.035, 4, SlopeKit.grey(0.85))
	var olive := Color(0.60, 0.62, 0.46)
	for i in HOOPS - 1:
		for j in M - 1:
			if i >= 4 and (i * 5 + j * 3) % 4 == 0:
				continue            # torn out
			var a := rows[i][j]
			var b := rows[i][j + 1]
			var c := rows[i + 1][j + 1]
			var d := rows[i + 1][j]
			var mid := Vector3.UP * -0.07
			var col := olive * rng.randf_range(0.86, 1.08) * lerpf(0.8, 1.0, sin(PI * j / (M - 1.0)))
			k.tile(T.CLOTH).leaf(a, b, c + mid, d + mid, 1, 1, col, 0.45)
	# Snow on its back, and drifted in through the holes.
	for i in 4:
		var a := rows[i][3] + Vector3.UP * 0.05
		var b := rows[i][5] + Vector3.UP * 0.05
		k.blanket(a, b - a, rows[i + 1][3] - rows[i][3], 0.22, 2, 1, 0.05)
	# The near end: laced canvas with a door flap tied back.
	var front := rows[0]
	var hub := k.tile(T.CLOTH).verts.size()
	k.vert(Vector3(0.9, front[0].y + 1.2, front[0].z), olive * 0.8, Vector2(0.5, 0.5))
	for j in M:
		k.vert(front[j], olive * 0.75, Vector2(0.5 - 0.5 * cos(PI * j / (M - 1.0)), 1.0 - sin(PI * j / (M - 1.0))))
	for j in M - 1:
		if j != 1 and j != 0:
			k.tri(hub, hub + 1 + j, hub + 2 + j)
	k._face_up(hub, Vector3.BACK)
	p.skirt(0, 0.0, R, 4.7, 0.6, 1.3, 0.6)
	p.done()
	for z: float in [-3.0, 0.0, 3.0]:
		view.solid(p.xf * Vector3(0, 0, z), 2.6)


## The snow vehicle that did not make it: a cabin on four tracked pontoons, nose
## down in a hole the warm ground opened under it.
static func snowcat(view: CourseView, s: float, u: float, turn: float, dice: int) -> void:
	var p := view.prop(s, u, turn, dice)
	var k := p.k
	var rng := p.rng
	var body := SlopeKit.new(dice)
	var trim := SlopeKit.new(dice + 1)
	var paint := Color(0.98, 0.50, 0.12)
	var fade := Color(0.95, 0.72, 0.52)
	# Cabin: a box with sloped screen and rounded roof. It faces -Z.
	var prof: Array[Vector2] = [Vector2(2.5, 0.75), Vector2(2.5, 2.15), Vector2(2.2, 2.42), Vector2(-0.95, 2.42), Vector2(-1.45, 1.62), Vector2(-2.75, 1.48), Vector2(-2.85, 0.80), Vector2(-2.6, 0.62)]
	for i in prof.size():
		var a := prof[i]
		var b := prof[(i + 1) % prof.size()]
		var glass := i == 3
		var first := body.tile(T.PAINT).verts.size()
		body.plate(Vector3(-1.05, a.y, a.x), Vector3(1.05, a.y, a.x), Vector3(1.05, b.y, b.x), Vector3(-1.05, b.y, b.x), 2, 1, paint.lerp(fade, 0.6 if b.y > 2.0 else 0.25))
		body._face_up(first, Vector3(0, (a.y + b.y) * 0.5 - 1.4, (a.x + b.x) * 0.35))
		if glass:
			for x: float in [-0.5, 0.5]:
				var w0 := Vector3(x, a.y, a.x).lerp(Vector3(x, b.y, b.x), 0.14)
				var w1 := Vector3(x, a.y, a.x).lerp(Vector3(x, b.y, b.x), 0.90)
				var out := Vector3(0, 0.03, -0.045)
				first = body.tile(T.GLASS if x > 0.0 else T.TREAD, 0, 0, 1, 1).verts.size()
				body.face(w0 + out + Vector3(0.42, 0, 0), w0 + out - Vector3(0.42, 0, 0), w1 + out - Vector3(0.42, 0, 0), w1 + out + Vector3(0.42, 0, 0), SlopeKit.grey(1.1 if x > 0.0 else 0.35))
				body._face_up(first, Vector3(0, 0.4, -1))
	for side: float in [-1.0, 1.0]:
		var first := body.tile(T.PAINT).verts.size()
		body.vert(Vector3(1.05 * side, 1.35, 0.2), paint, Vector2(0.5, 0.5))
		for q in prof:
			body.vert(Vector3(1.05 * side, q.y, q.x), paint.lerp(fade, 0.35) * (0.8 if q.y < 1.0 else 1.0), Vector2(0.5 + q.x * 0.17, 1.0 - (q.y - 0.6) / 1.9))
		for i in prof.size():
			body.tri(first, first + 1 + i, first + 1 + (i + 1) % prof.size())
		body._face_up(first, Vector3(side, 0, 0))
		for w: Array in [[-0.55, 0.52], [0.62, 0.50], [1.75, 0.46]]:
			var c := Vector3(1.07 * side, 1.86, w[0])
			first = body.tile(T.GLASS).verts.size()
			body.face(c + Vector3(0, 0.30, -w[1]), c + Vector3(0, 0.30, w[1]), c + Vector3(0, -0.27, w[1]), c + Vector3(0, -0.27, -w[1]), SlopeKit.grey(1.0))
			body._face_up(first, Vector3(side, 0, 0))
			for e: Array in [[Vector3(0, 0.31, 0), 1.0], [Vector3(0, -0.28, 0), 1.0]]:
				trim.tile(T.TREAD).bar(c + e[0] - Vector3(0, 0, w[1]), c + e[0] + Vector3(0, 0, w[1]), 0.05, 0.05, SlopeKit.grey(0.8))
		# Rust from every seam, a stripe, and a door left open on one side.
		trim.tile(T.PAINT).bar(Vector3(1.07 * side, 1.40, -1.4), Vector3(1.07 * side, 1.40, 2.45), 0.02, 0.14, Color(0.95, 0.95, 0.92))
		for i in 5:
			var z := -2.3 + i * 1.1
			trim.tile(T.RUST).face(Vector3(1.075 * side, 0.98 + 0.12 * (i % 2), z - 0.05), Vector3(1.075 * side, 0.98, z + 0.10), Vector3(1.075 * side, 0.66, z + 0.07), Vector3(1.075 * side, 0.66, z - 0.02), SlopeKit.grey(1.0))
			trim._face_up(trim.verts.size() - 4, Vector3(side, 0, 0))
	# Four pontoons: a belt round three wheels, on an axle. One has come off.
	var pods: Array[Array] = [[-1.55, -1.75, 0.0], [1.55, -1.75, 0.10], [-1.55, 1.55, -0.06], [1.55, 1.55, 0.0]]
	for i in 4:
		var one := SlopeKit.new(dice + 5 + i)
		_pontoon(one)
		var q: Array = pods[i]
		var at := Transform3D(Basis(Vector3.RIGHT, q[2]), Vector3(q[0], 0.36, q[1]))
		if i == 1:
			continue
		body.append(one, at)
		body.tile(T.STEEL).rod(Vector3(q[0], 0.55, q[1]), Vector3(q[0] * 0.55, 0.78, q[1]), 0.08, 0.08, 6, SlopeKit.grey(0.5))
	# Roof rack with a jerrican and a rolled tarp, a searchlight.
	for x: float in [-0.85, 0.85]:
		trim.tile(T.STEEL).rod(Vector3(x, 2.62, -0.6), Vector3(x, 2.62, 2.1), 0.025, 0.025, 4, SlopeKit.grey(0.7))
		for z: float in [-0.6, 0.7, 2.1]:
			trim.rod(Vector3(x, 2.40, z), Vector3(x, 2.62, z), 0.02, 0.02, 4, SlopeKit.grey(0.7))
	body.tile(T.CLOTH).rod(Vector3(-0.8, 2.60, 1.5), Vector3(0.75, 2.62, 1.55), 0.17, 0.15, 7, Color(0.36, 0.42, 0.36), T.CLOTH)
	body.tile(T.STEEL).loft([[Vector3(0.6, 2.80, -0.7), 0.14, 0.14, SlopeKit.grey(0.9)], [Vector3(0.6, 2.5, -0.7), 0.10, 0.10, SlopeKit.grey(0.6)]], 7)
	body.blanket(Vector3(-0.98, 2.42, -0.7), Vector3(1.96, 0, 0), Vector3(0, 0, 1.9), 0.30, 3, 3, 0.12)
	body.blanket(Vector3(-0.95, 1.52, -2.6), Vector3(1.9, 0, 0), Vector3(0, 0, 0.95), 0.26, 3, 1, 0.08)
	var fall := atan2(p.snow_y(0, 2.0) - p.snow_y(0, -2.0), 4.0)
	var pose := Transform3D(Basis(Vector3.RIGHT, -fall - 0.20) * Basis(Vector3.BACK, 0.15), Vector3(0, p.snow_y(0, 0) - 0.10, 0))
	k.append(body, pose)
	p.fine.append(trim, pose)
	var loose := SlopeKit.new(dice + 9)
	_pontoon(loose)
	k.append(loose, Transform3D(Basis(Vector3.UP, 0.9) * Basis(Vector3.BACK, 1.25), p.on_snow(3.3, -2.2, 0.30)))
	p.mound(3.3, -2.2, 0.7, 0.3, 0.8, 8)
	# Snow it has ploughed up under its nose, and drifts along its flanks.
	p.skirt(0, 0, 1.95, 2.9, 0.55, 1.3, 0.65)
	for i in 5:
		var x := rng.randf_range(-1.8, 1.8)
		k.stone(p.on_snow(x, -3.2 - rng.randf() * 0.7, 0.15), Vector3(0.6, 0.45, 0.5) * rng.randf_range(0.7, 1.2), 3, 1.0, T.SNOW)
	p.done()
	view.solid(p.xf * Vector3(0, 0, -1.5), 2.2)
	view.solid(p.xf * Vector3(0, 0, 1.4), 2.2)
	view.solid(p.xf * Vector3(3.3, 0, -2.2), 0.9)


static func _pontoon(k: SlopeKit) -> void:
	var path: Array[Vector2] = [Vector2(-1.15, 0.02), Vector2(-1.28, -0.12), Vector2(-0.95, -0.36), Vector2(0.95, -0.36), Vector2(1.28, -0.12), Vector2(1.15, 0.02), Vector2(0.0, 0.42)]
	for i in path.size():
		var a := path[i]
		var b := path[(i + 1) % path.size()]
		var first := k.tile(T.TREAD).verts.size()
		k.plate(Vector3(-0.36, a.y, a.x), Vector3(0.36, a.y, a.x), Vector3(0.36, b.y, b.x), Vector3(-0.36, b.y, b.x), 1, 2, SlopeKit.grey(1.25))
		k._face_up(first, Vector3(0, a.y + b.y + 0.1, (a.x + b.x) * 0.4))
	for side: float in [-1.0, 1.0]:
		var first := k.tile(T.RUST).verts.size()
		k.vert(Vector3(0.33 * side, 0.0, 0), SlopeKit.grey(0.7), Vector2(0.5, 0.5))
		for q in path:
			k.vert(Vector3(0.33 * side, q.y * 0.9, q.x * 0.95), SlopeKit.grey(0.55), Vector2(0.5 + q.x * 0.4, 0.5 - q.y))
		for i in path.size():
			k.tri(first, first + 1 + i, first + 1 + (i + 1) % path.size())
		k._face_up(first, Vector3(side, 0, 0))
		for z: float in [-0.92, -0.3, 0.3, 0.92]:
			var c := Vector3(0.36 * side, -0.14, z)
			var hub := k.tile(T.STEEL).verts.size()
			k.vert(c + Vector3(0.05 * side, 0, 0), SlopeKit.grey(0.6), Vector2(0.5, 0.5))
			for j in 7:
				k.vert(c + Vector3(0, cos(TAU * j / 7.0), sin(TAU * j / 7.0)) * 0.19, SlopeKit.grey(0.34), Vector2(0.5, 0.1))
			for j in 7:
				k.tri(hub, hub + 1 + j, hub + 1 + (j + 1) % 7)
			k._face_up(hub, Vector3(side, 0, 0))
