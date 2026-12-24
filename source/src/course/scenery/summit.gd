class_name Summit
extends RefCounted
## The White Room's few solid things, and what the wind has done to them.

const T := SlopePaint.Tile


## The way the wind blows, level, in a prop's own space.
static func _wind(p: Prop) -> Vector3:
	var w: Vector3 = p.view.course.look.wind
	return (p.xf.basis.transposed() * Vector3(w.x, 0, w.z)).normalized()


## Rime: ice feathers that grow out into the wind from whatever stands in it.
static func _rime(k: SlopeKit, a: Vector3, b: Vector3, r: float, into: Vector3, size: float, n: int) -> void:
	k.tile(T.SNOW)
	var along := (b - a).normalized()
	var side := along.cross(into).normalized() * r * 1.12
	var first := k.verts.size()
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		var out := size * k.rng.randf_range(0.35, 1.1) * (0.3 if i == 0 or i == n else 1.0)
		k.vert(p + side, SlopeKit.grey(0.90), Vector2(i % 2, 0))
		k.vert(p + into * (r + out) + along * k.rng.randf_range(-0.3, 0.3) * size, Color(1.06, 1.08, 1.12), Vector2(i % 2, 0.5))
		k.vert(p - side, SlopeKit.grey(0.90), Vector2(i % 2, 1))
	for i in n:
		for q in 2:
			var v := first + i * 3 + q
			k.tri(v, v + 1, v + 4)
			k.tri(v, v + 4, v + 3)
	k._face_up(first, into)


## Snow the wind has laid round something: scoured thin along its flanks, a bank
## before it, a long tail behind. `inner` gives the radius it meets the thing at,
## by height; `clear` how far it may reach in a direction, so the piste stays free.
static func _windrow(p: Prop, at: Vector2, r: float, high: float, reach: float, n: int, inner := Callable(), clear := Callable()) -> void:
	const ROWS := 5
	var k := p.k.tile(T.SNOW)
	var w := _wind(p)
	var first := k.verts.size()
	for i in n + 1:
		var a := TAU * (i % n) / n
		var d := Vector3(sin(a), 0, cos(a))
		var c := d.dot(w)
		var wave := 0.88 + 0.12 * sin(a * 3.0 + at.x) + 0.08 * sin(a * 7.0)
		var h := high * wave * (0.24 + 0.76 * smoothstep(0.05, 0.95, c) + 0.42 * smoothstep(0.35, 1.0, -c))
		var far := reach * wave * (0.22 + 0.78 * pow(maxf(c, 0.0), 1.6) + 0.36 * smoothstep(0.2, 1.0, -c))
		if clear.is_valid():
			var room: float = clear.call(d)
			h *= clampf(room / 3.0, 0.12, 1.0)
			far = minf(far, room)
		var root := p.snow_y(at.x + d.x * r, at.y + d.z * r) + h
		var from: float = inner.call(root) if inner.is_valid() else r * 0.8
		for j in ROWS:
			var t := float(j) / (ROWS - 1)
			var reached := lerpf(from, r + far, pow(t, 1.25))
			var q := Vector2(at.x + d.x * reached, at.y + d.z * reached)
			var y := p.snow_y(q.x, q.y)
			var lie := h * pow(1.0 - t, 2.0)
			if j == 0:
				y = root - lie
			k.vert(Vector3(q.x, y + lie - (0.06 if j == ROWS - 1 else 0.0), q.y), p.view.snow_light(p._g, p.xf * Vector3(q.x, 0, q.y)) * lerpf(0.93, 1.0, t), Vector2(i % 2, j % 2))
			k.fixed[k.verts.size() - 1] = p._back.basis * p._g.normal
	for i in n:
		for j in ROWS - 1:
			var v := first + i * ROWS + j
			k.tri(v, v + 1, v + ROWS + 1)
			k.tri(v, v + ROWS + 1, v + ROWS)
	k._face_up(first, Vector3.UP)
	# Lit by its own shape, but for the edge, which is lit as the hill is.
	for i in n + 1:
		for j in ROWS - 1:
			var v := first + i * ROWS + j
			var l := first + posmod(i - 1, n) * ROWS + j
			var m := first + (i + 1) % n * ROWS + j
			var normal := (k.verts[v + 1] - k.verts[v]).cross(k.verts[m] - k.verts[l]).normalized()
			k.fixed[v] = normal if normal.y > 0.0 else -normal


# --- The observatory ------------------------------------------------------------------

## The landmark: an observatory the snow has half swallowed. The slit is open
## and somebody has left the light on. A round wall of concrete carries a rail;
## on that turns a dome of metal sheets, riveted along their seams, and in the
## dome a shutter has been run back up over the top.
static func dome(view: CourseView, s: float, u: float) -> void:
	const R := 15.0
	const SHELL := 14.7
	const RAIL := 2.4         # height of the rail the dome turns on
	const SLOT := 2.6         # half the width of the opening
	const N := 26
	var p := view.prop(s, u, 0.0, 1000)
	var k := p.k
	var rng := p.rng
	var wind := _wind(p)
	p.soil = 1.8
	p.tone = Color.WHITE
	var open := Vector3(-0.68, 0, 0.733).normalized()      # up the piste, at whoever comes down it
	var right := Vector3.UP.cross(open)
	var hub := Vector3.UP * RAIL
	var dir := func(a: float) -> Vector3: return open.rotated(Vector3.UP, a)

	# The wall: cast bays between pilasters, wind-frosted.
	var bays := 32
	for i in bays:
		var a0 := TAU * i / bays
		var a1 := TAU * (i + 1) / bays
		var d0: Vector3 = dir.call(a0)
		var d1: Vector3 = dir.call(a1)
		var rime := smoothstep(-0.2, 0.9, -(d0 + d1).normalized().dot(wind))
		var c := SlopeKit.grey(rng.randf_range(0.98, 1.14)).lerp(Color(1.42, 1.50, 1.62), 0.55 * rime)
		k.tile(T.CONCRETE)
		for y: Vector2 in [Vector2(1.95, -2.6), Vector2(-2.6, -7.4)]:
			k.face(d0 * R + Vector3.UP * y.x, d1 * R + Vector3.UP * y.x, d1 * R + Vector3.UP * y.y, d0 * R + Vector3.UP * y.y, c)
		if i % 4 == 0:
			k.bar(d0 * (R + 0.05) + Vector3.DOWN * 7.4, d0 * (R + 0.05) + Vector3.UP * 1.95, 0.7, 0.42, SlopeKit.grey(1.0), d0, 0, 4.0)
		# Cornice, ledge, and the dark gap the wheels run in.
		var rows := [[14.50, 2.75, 0.35], [14.95, 2.42, 0.5], [15.42, 2.40, 1.25], [15.42, 1.98, 1.05], [15.0, 1.90, 0.6]]
		for j in rows.size() - 1:
			var q0: Array = rows[j]
			var q1: Array = rows[j + 1]
			k.tile(T.STEEL if j == 0 else T.CONCRETE)
			k.face(d0 * (q0[0] as float) + Vector3.UP * (q0[1] as float), d1 * (q0[0] as float) + Vector3.UP * (q0[1] as float), d1 * (q1[0] as float) + Vector3.UP * (q1[1] as float), d0 * (q1[0] as float) + Vector3.UP * (q1[1] as float), SlopeKit.grey((q0[2] + q1[2]) * 0.5))
		if rng.randf() < 0.85:
			k.ridge(d0 * 15.2 + Vector3.UP * 2.40, d1 * 15.2 + Vector3.UP * 2.40, 0.24, rng.randf_range(0.16, 0.34), 2)
		p.fine.icicles(d0 * 15.38 + Vector3.UP * 1.98, d1 * 15.38 + Vector3.UP * 1.98, 4, 1.0)

	# The dome. The columns run from one side of the slit round to the other, so
	# they pinch together towards the top just as the sheets of a real one do.
	var rows := [0.0, 0.17, 0.34, 0.51, 0.68, 0.85, 1.02, 1.19, acos(SLOT / SHELL)]
	var at := func(i: int, e: float, r: float) -> Vector3:
		var edge := asin(minf(SLOT / (SHELL * cos(e)), 1.0))
		var d: Vector3 = dir.call(lerpf(edge, TAU - edge, float(i) / N))
		return hub + d * cos(e) * r + Vector3.UP * sin(e) * r
	for i in N:
		for j in rows.size() - 1:
			var q: Array[Vector3] = [at.call(i, rows[j + 1], SHELL), at.call(i + 1, rows[j + 1], SHELL), at.call(i + 1, rows[j], SHELL), at.call(i, rows[j], SHELL)]
			var own := rng.randf_range(0.90, 1.05)
			var first := k.tile(T.STEEL if (i * 7 + j * 3) % 5 == 0 else T.PAINT, 0.5 * (i % 2), 0.5 * (j % 2), 0.5 * (i % 2) + 0.5, 0.5 * (j % 2) + 0.5).verts.size()
			for n in 4:
				var out := (q[n] - hub).normalized()
				var frost := clampf(0.75 * -out.dot(wind) + 0.25 + 0.35 * sin(q[n].x * 0.9 + q[n].z * 1.3) * cos(q[n].y * 0.8), 0.0, 1.0)
				var c := (Color(1.06, 1.13, 1.22) * own * lerpf(0.86, 1.0, float(j) / 7.0)).lerp(Color(1.42, 1.46, 1.52), 0.85 * frost)
				k.vert(q[n], c, [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)][n])
			k.tri(first, first + 1, first + 2)
			k.tri(first, first + 2, first + 3)
			# The seams, lapped and riveted.
			if i > 0 and j < 6:
				var a: Vector3 = at.call(i, rows[j], SHELL + 0.05)
				var b: Vector3 = at.call(i, rows[j + 1], SHELL + 0.05)
				k.tile(T.STEEL).bar(a, b, 0.20, 0.10, Color(0.70, 0.76, 0.86), (a - hub).normalized(), 0, 9.0)
				for m in 5:
					p.fine.stud(a.lerp(b, (m + 0.5) / 5.0) + (a - hub).normalized() * 0.05, (a - hub).normalized(), 0.07, Color(0.55, 0.60, 0.68))
			if j in [1, 3, 5]:
				p.fine.tile(T.STEEL).bar(q[3] + (q[3] - hub) * 0.003, q[2] + (q[2] - hub) * 0.003, 0.16, 0.10, Color(0.66, 0.72, 0.82), (q[3] - hub).normalized(), 0, 9.0)
	# Snow on its crown, let down in tongues.
	var cap := k.tile(T.SNOW).verts.size()
	for i in N + 1:
		var low := 0.80 + 0.13 * sin(i * 1.7) + 0.09 * sin(i * 0.6 + 2.0) + 0.22 * maxf(-(at.call(i, 0.9, 1.0) - hub).dot(wind), 0.0)
		for j in 4:
			var e := lerpf(low, 1.39, j / 3.0)
			k.vert(at.call(i, e, SHELL + [0.02, 0.24, 0.34, 0.36][j]), SlopeKit.grey([0.90, 1.0, 1.02, 1.03][j]), Vector2(i % 2, j % 2))
	for i in N:
		for j in 3:
			var v := cap + i * 4 + j
			k.tri(v, v + 1, v + 5)
			k.tri(v, v + 5, v + 4)
	var top := k.vert(hub + Vector3.UP * (SHELL + 0.35), Color.WHITE, Vector2(0.5, 0.5))
	for i in N:
		k.tri(cap + i * 4 + 3, top, cap + i * 4 + 7)
	k._face_up(cap, Vector3.UP)

	# The arches either side of the slit, and the shutter run back between them.
	var bow := sqrt(SHELL * SHELL - SLOT * SLOT)
	var arch := func(g: float, r: float, x: float) -> Vector3: return hub + open * cos(g) * r + Vector3.UP * sin(g) * r + right * x
	for x: float in [-1.0, 1.0]:
		for i in 14:
			var g0 := 2.55 * i / 14.0
			var g1 := 2.55 * (i + 1) / 14.0
			var up: Vector3 = arch.call((g0 + g1) * 0.5, 1.0, 0.0) - hub
			k.tile(T.PAINT).bar(arch.call(g0, bow + 0.10, (SLOT + 0.10) * x), arch.call(g1, bow + 0.10, (SLOT + 0.10) * x), 0.46, 0.62, Color(1.02, 0.36, 0.25), up, 0, 9.0)
			p.fine.tile(T.STEEL).bar(arch.call(g0, bow + 0.46, (SLOT + 0.10) * x), arch.call(g1, bow + 0.46, (SLOT + 0.10) * x), 0.12, 0.12, SlopeKit.grey(0.8), up, 0, 9.0)
			if i in [4, 5, 6]:
				k.ridge(arch.call(g0, bow + 0.42, (SLOT + 0.10) * x), arch.call(g1, bow + 0.42, (SLOT + 0.10) * x), 0.22, 0.22, 1)
	for i in 6:
		var g0 := lerpf(1.45, 2.50, i / 6.0)
		var g1 := lerpf(1.45, 2.50, (i + 1) / 6.0)
		var w := SLOT + 0.35
		k.tile(T.PAINT).face(arch.call(g1, bow + 0.66, w), arch.call(g1, bow + 0.66, -w), arch.call(g0, bow + 0.66, -w), arch.call(g0, bow + 0.66, w), Color(0.92, 1.0, 1.08))
		k.tile(T.STEEL).bar(arch.call(g0, bow + 0.62, -w), arch.call(g0, bow + 0.62, w), 0.18, 0.30, Color(0.62, 0.68, 0.78), arch.call(g0, 1.0, 0.0) - hub, 3, 9.0)
		if i < 3:
			k.blanket(arch.call(g1, bow + 0.64, -w), arch.call(g1, 0.0, w) - arch.call(g1, 0.0, -w), arch.call(g0, bow + 0.64, -w) - arch.call(g1, bow + 0.64, -w), 0.26, 3, 1, 0.05)

	# Inside: warm plaster, a floor, the instrument on its fork.
	for i in 16:
		for j in 6:
			var a0 := lerpf(0.30, TAU - 0.30, i / 16.0)
			var a1 := lerpf(0.30, TAU - 0.30, (i + 1) / 16.0)
			var e0 := 1.5 * j / 6.0
			var e1 := 1.5 * (j + 1) / 6.0
			var q := func(a: float, e: float) -> Vector3: return hub + ((dir.call(a) as Vector3) * cos(e) + Vector3.UP * sin(e)) * (SHELL - 0.35)
			var glow := lerpf(1.0, 0.50, j / 5.0) * (0.90 if i % 2 else 1.0)
			k.tile(T.LIGHT, 0.4, 0.4, 0.6, 0.6).face(q.call(a1, e1), q.call(a0, e1), q.call(a0, e0), q.call(a1, e0), Color(1.0, 0.76, 0.42) * glow)
	var floor_first := k.tile(T.LIGHT, 0.4, 0.4, 0.6, 0.6).vert(hub + Vector3.DOWN * 0.1, Color(0.62, 0.42, 0.22), Vector2(0.5, 0.5))
	for i in 16:
		k.vert(hub + Vector3.DOWN * 0.1 + (dir.call(TAU * i / 16.0) as Vector3) * 14.6, Color(0.50, 0.33, 0.17), Vector2(0.5, 0.5))
	for i in 16:
		k.tri(floor_first, floor_first + 1 + i, floor_first + 1 + (i + 1) % 16)
	k._face_up(floor_first, Vector3.UP)
	_telescope(p, hub + Vector3.UP * 3.2 + open * 1.5, (open * 0.80 + Vector3.UP * 0.60).normalized(), right, hub.y)

	# The door, in from the piste, under a slab that keeps the snow off it.
	var out := Vector3(-1, 0, 0.10).normalized()
	var way := Vector3.UP.cross(out)
	var sill := out * (R + 0.02)
	sill.y = maxf(p.snow_y(sill.x - way.x * 0.6, sill.z - way.z * 0.6), p.snow_y(sill.x + way.x * 0.6, sill.z + way.z * 0.6)) + 0.10
	k.tile(T.PAINT).bar(sill, sill + Vector3.UP * 2.1, 1.15, 0.12, Color(1.02, 0.40, 0.26), out, 0, 9.0)
	for x: float in [-0.68, 0.68]:
		k.tile(T.CONCRETE).bar(sill + way * x + Vector3.DOWN * 0.8, sill + way * x + Vector3.UP * 2.25, 0.24, 0.46, SlopeKit.grey(1.25), out, 0)
	k.bar(sill + way * -0.95 + Vector3.UP * 2.33 + out * 0.25, sill + way * 0.95 + Vector3.UP * 2.33 + out * 0.25, 1.0, 0.18, SlopeKit.grey(1.2))
	k.blanket(sill - way * 0.92 + Vector3.UP * 2.40 - out * 0.1, way * 1.84, out * 0.80, 0.34, 3, 1, 0.08)
	k.tile(T.CONCRETE).bar(sill - way * 0.8 + Vector3.DOWN * 0.10 + out * 0.1, sill + way * 0.8 + Vector3.DOWN * 0.10 + out * 0.1, 0.44, 0.20, SlopeKit.grey(1.2))
	k.tile(T.LIGHT, 0.4, 0.4, 0.6, 0.6).crate(sill + Vector3.UP * 2.12 + out * 0.2, Vector3(0.18, 0.12, 0.30), Color(1.15, 0.85, 0.48), Basis.IDENTITY, 9.0)
	p.fine.tile(T.GLASS).bar(sill + Vector3.UP * 1.35 + out * 0.03, sill + Vector3.UP * 1.80 + out * 0.03, 0.42, 0.10, SlopeKit.grey(1.2), out, 0, 9.0)
	p.fine.tile(T.STEEL).rod(sill + way * 0.42 + Vector3.UP * 0.85 + out * 0.14, sill + way * 0.42 + Vector3.UP * 1.25 + out * 0.14, 0.03, 0.03, 4, SlopeKit.grey(1.0))
	for y: float in [0.35, 1.75]:
		p.fine.tile(T.STEEL).bar(sill - way * 0.55 + Vector3.UP * y + out * 0.07, sill - way * 0.25 + Vector3.UP * y + out * 0.07, 0.07, 0.03, SlopeKit.grey(0.5))
	# Two narrow windows, set deep.
	for a: float in [-0.42, 0.40]:
		var d := out.rotated(Vector3.UP, a)
		var r := Vector3.UP.cross(d)
		var c := d * (R + 0.02) + Vector3.UP * 0.55
		k.tile(T.CONCRETE).bar(c + Vector3.DOWN * 1.0, c + Vector3.UP * 1.0, 1.0, 0.16, SlopeKit.grey(1.25), d, 3)
		k.tile(T.LIGHT, 0.4, 0.4, 0.6, 0.6).bar(c + Vector3.DOWN * 0.8, c + Vector3.UP * 0.8, 0.62, 0.20, Color(1.0, 0.74, 0.40), d, 0, 9.0)
		k.tile(T.STEEL).bar(c + Vector3.DOWN * 0.8, c + Vector3.UP * 0.8, 0.07, 0.26, SlopeKit.grey(0.4), d, 0)
		p.fine.bar(c - r * 0.3, c + r * 0.3, 0.26, 0.06, SlopeKit.grey(0.4))
		k.ridge(c - r * 0.5 + d * 0.12 + Vector3.DOWN * 0.98, c + r * 0.5 + d * 0.12 + Vector3.DOWN * 0.98, 0.14, 0.18, 3)

	# The drifts. They must leave the piste as it was.
	var edge := CourseDef.key_at(view.course.width_keys, s) + 0.8
	_windrow(p, Vector2.ZERO, R, 4.6, 13.0, 40,
		func(y: float) -> float: return R - 0.3 if y < RAIL else sqrt(maxf(SHELL * SHELL - pow(y - RAIL, 2.0), 1.0)) - 0.4,
		func(d: Vector3) -> float: return maxf((edge - u) / d.x - R, 0.35) if d.x < -0.25 else 20.0)
	p.done()
	LiftLine.halo(view, p.xf * (hub + open * 13.5 + Vector3.UP * 4.5), Color(0.55, 0.36, 0.16), 5.0)
	view.field.add_obstacle(p.xf.origin.x, p.xf.origin.z, R + 0.3)


## A big reflector: mirror cell, open truss, top ring, slung in a fork on a pier.
static func _telescope(p: Prop, pivot: Vector3, aim: Vector3, right: Vector3, floor_y: float) -> void:
	var k := p.k
	var up := right.cross(aim).normalized()
	var white := Color(0.98, 0.96, 0.92)
	k.tile(T.PAINT).tube([pivot - aim * 3.0, pivot - aim * 2.8, pivot - aim * 1.2, pivot - aim * 1.2, pivot + aim * 0.9], [1.25, 1.55, 1.55, 1.42, 1.42], 12, white, T.PAINT)
	k.tile(T.STEEL).tube([pivot + aim * 0.7, pivot + aim * 1.0], [1.56], 12, Color(0.45, 0.52, 0.66), T.STEEL)
	for d: float in [6.6, 7.5]:
		k.tile(T.PAINT).tube([pivot + aim * d, pivot + aim * (d + 0.28)], [1.45], 12, Color(0.42, 0.52, 0.70), T.PAINT)
	for i in 8:
		var a := TAU * i / 8.0
		var b := TAU * (i + (1 if i % 2 else -1)) / 8.0
		k.tile(T.STEEL).rod(pivot + aim * 0.9 + (right * cos(a) + up * sin(a)) * 1.42, pivot + aim * 6.7 + (right * cos(b) + up * sin(b)) * 1.40, 0.075, 0.075, 4, SlopeKit.grey(0.50))
	k.tile(T.TREAD).tube([pivot + aim * 6.9, pivot + aim * 7.9], [0.45], 8, SlopeKit.grey(0.9), T.TREAD)
	for x: float in [-1.0, 1.0]:
		k.tile(T.PAINT).bar(Vector3(0, floor_y + 0.6, 0) + right * 1.95 * x, pivot + right * 1.95 * x, 0.55, 1.3, Color(0.36, 0.46, 0.64), aim)
		k.tile(T.STEEL).rod(pivot + right * 1.4 * x, pivot + right * 2.4 * x, 0.42, 0.42, 9, SlopeKit.grey(0.8), T.STEEL)
	k.tile(T.CONCRETE).rod(Vector3(0, floor_y - 0.2, 0), Vector3(0, floor_y + 0.8, 0), 2.6, 2.4, 10, SlopeKit.grey(0.9), T.CONCRETE)
	p.fine.tile(T.PAINT).tube([pivot + up * 1.75 - aim * 1.6, pivot + up * 1.75 + aim * 1.4], [0.17], 6, white, T.TREAD)


# --- Out on the ridge ----------------------------------------------------------------

## Storm lamps on tall poles: the way down, when nothing else can be seen.
static func beacons(view: CourseView) -> void:
	var course := view.course
	var s := 60.0
	var n := 0
	while s < course.finish_s:
		var side := 1.0 if n % 2 else -1.0
		var u := (CourseDef.key_at(course.width_keys, s) + 1.8) * side
		if not course.on_trail(s, u, 3.0):
			var p := view.prop(s, u, 0.0, n)
			var k := p.k
			var at := p.xf.origin
			var into := -_wind(p)
			var dark := SlopeKit.grey(0.46)
			p.soil = 0.6
			k.tile(T.STEEL).rod(Vector3(0, -0.6, 0), Vector3(0, 4.2, 0), 0.085, 0.06, 6, dark)
			k.tile(T.PAINT).rod(Vector3(0, 2.5, 0), Vector3(0, 3.1, 0), 0.10, 0.10, 6, Color(1.25, 0.46, 0.10))
			p.fine.tile(T.STEEL).rod(Vector3(0, 1.0, 0), Vector3(0, 1.12, 0), 0.12, 0.12, 6, SlopeKit.grey(0.7))
			# Storm lantern: dish, glass, four bars, a hat.
			k.tile(T.STEEL).tube([Vector3(0, 4.15, 0), Vector3(0, 4.30, 0), Vector3(0, 4.34, 0)], [0.08, 0.30, 0.30], 6, dark, T.STEEL)
			k.tile(T.LIGHT, 0.4, 0.4, 0.6, 0.6).tube([Vector3(0, 4.34, 0), Vector3(0, 4.60, 0), Vector3(0, 4.84, 0)], [0.19, 0.24, 0.17], 6, Color(1.25, 0.78, 0.26))
			k.tile(T.STEEL).loft([[Vector3(0, 5.14, 0), 0.05, 0.05, dark], [Vector3(0, 5.02, 0), 0.16, 0.16, dark * 1.2], [Vector3(0, 4.84, 0), 0.36, 0.36, dark * 1.2], [Vector3(0, 4.80, 0), 0.34, 0.34, dark * 0.6]], 6, true, true)
			for i in 4:
				var d := Vector3(cos(i * PI * 0.5 + 0.4), 0, sin(i * PI * 0.5 + 0.4)) * 0.27
				k.tile(T.STEEL).rod(Vector3(0, 4.32, 0) + d, Vector3(0, 4.84, 0) + d, 0.018, 0.018, 3, dark)
			_rime(k, Vector3(0, 0.5, 0), Vector3(0, 4.2, 0), 0.085, into, 0.42, 11)
			_rime(k, Vector3(0, 4.84, 0) + into * 0.22, Vector3(0, 5.12, 0), 0.16, into, 0.30, 2)
			_windrow(p, Vector2.ZERO, 0.14, 0.40, 1.5, 8)
			p.done()
			LiftLine.halo(view, at + Vector3.UP * 4.6, Color(0.60, 0.30, 0.08), 1.4)
			view.field.add_obstacle(at.x, at.z, 0.25)
		n += 1
		s += 45.0


## A few teeth of rock standing out of the snow, plastered white to windward.
static func crag(view: CourseView, s: float, u: float) -> void:
	var p := view.prop(s, u, 0.0, int(s))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(s)
	var own := p.rng
	var into := -_wind(p)
	var grain := own.randf_range(-0.5, 0.9)
	p.soil = 2.2
	for i in 3:
		var at := Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-4, 4))
		var tall := rng.randf_range(6.0, 13.0)
		var lean := Vector3(rng.randf_range(-2, 2), 0, rng.randf_range(-2, 2))
		rng.randf()
		_tooth(p, at, tall, lean, grain, into)
		var q := p.xf * at
		view.field.add_obstacle(q.x, q.z, 3.0)
		_windrow(p, Vector2(at.x, at.z), 3.1, 1.7, 5.5, 14)
	p.done()


## One tooth: slabs of slate stood on edge, broken off at different heights. `grain`
## is the way they all lie, the same through the whole crag.
static func _tooth(p: Prop, at: Vector3, tall: float, lean: Vector3, grain: float, into: Vector3) -> void:
	const SLABS := 5
	var k := p.k
	var rock := p.ground("strata")
	var rng := p.rng
	var across := Vector3(cos(grain), 0, sin(grain))      # through the slabs
	var along := Vector3(-across.z, 0, across.x)
	var tip := lean / tall * 0.8 + across * 0.16
	var off := -2.7
	var crown := rng.randi_range(1, 3)
	for n in SLABS:
		var thick := rng.randf_range(0.75, 1.35)
		var mid := off + thick * 0.5
		off += thick * 0.96
		var high := tall * (1.0 if n == crown else rng.randf_range(0.34, 0.80) / (1.0 + 0.25 * absf(n - crown)))
		var wide := 3.2 * sqrt(maxf(1.0 - pow(mid / 3.7, 2.0), 0.15)) * rng.randf_range(0.85, 1.1)
		var peak := rng.randf_range(-0.35, 0.35)
		# Up one side, over the broken top and down the other: (along, up).
		var edge: Array[Vector2] = [
			Vector2(-wide, -3.0), Vector2(-wide * rng.randf_range(0.80, 0.98), high * rng.randf_range(0.18, 0.34)),
			Vector2(-wide * rng.randf_range(0.48, 0.70), high * rng.randf_range(0.42, 0.62)), Vector2(-wide * rng.randf_range(0.18, 0.36) + peak * wide * 0.4, high * rng.randf_range(0.74, 0.92)),
			Vector2(peak * wide * 0.5, high), Vector2(wide * rng.randf_range(0.16, 0.30) + peak * wide * 0.4, high * rng.randf_range(0.80, 0.95)),
			Vector2(wide * rng.randf_range(0.42, 0.66), high * rng.randf_range(0.46, 0.66)), Vector2(wide * rng.randf_range(0.78, 0.96), high * rng.randf_range(0.16, 0.36)), Vector2(wide, -3.0)]
		var place := func(q: Vector2, deep: float) -> Vector3:
			return at + along * q.x + across * (mid + deep * thick * lerpf(0.5, 0.36, clampf(q.y / high, 0.0, 1.0))) + tip * q.y + Vector3.UP * (q.y + p.snow_y(at.x, at.z))
		var tint := Color(1.18, 1.22, 1.34) * rng.randf_range(0.82, 1.12)
		var shade := func(q: Vector2) -> Color: return tint * lerpf(0.58, 1.0, smoothstep(-0.4, 3.0, q.y))
		# The two broad faces.
		for face: float in [-1.0, 1.0]:
			var first := rock.verts.size()
			for q in edge:
				rock.vert(p.xf * (place.call(q, face) as Vector3), shade.call(q), Vector2(q.y * 0.052 + n * 0.31, q.x * 0.052 + n * 0.17))
			for i in 4:      # strips straight across, so the texture stays put
				var j := 8 - i
				rock.tri(first + i, first + i + 1, first + j)
				if i < 3:
					rock.tri(first + i + 1, first + j - 1, first + j)
			rock._face_up(first, p.xf.basis * across * face)
			# Snow the wind has packed on to it, low down, with a ragged upper edge.
			if (across * face).dot(into) > 0.15:
				var f := k.tile(T.SNOW).verts.size()
				for i in 6:
					var x := lerpf(-0.86, 0.86, i / 5.0) * wide
					var top := high * rng.randf_range(0.10, 0.46) * (1.0 - absf(i - 2.5) * 0.16)
					for y: float in [top, top * 0.45, -1.0]:
						k.vert((place.call(Vector2(x * (1.0 - 0.5 * maxf(y, 0.0) / high), y), face) as Vector3) + across * face * (0.03 if y == top else 0.30), SlopeKit.grey(0.92 if y == top else 1.0), Vector2(i % 2, 0.0 if y == top else 0.8))
				for i in 5:
					for m in 2:
						var v := f + i * 3 + m
						k.tri(v, v + 1, v + 4)
						k.tri(v, v + 4, v + 3)
				k._face_up(f, across * face)
		# The edges, with snow where one is level enough to hold it.
		for i in 8:
			var a := edge[i]
			var b := edge[i + 1]
			var out := (along * -(b.y - a.y) + Vector3.UP * (b.x - a.x)).normalized()
			var first := rock.verts.size()
			for q: Array in [[a, -1.0], [b, -1.0], [b, 1.0], [a, 1.0]]:
				rock.vert(p.xf * (place.call(q[0], q[1]) as Vector3), (shade.call(q[0]) as Color) * 0.90, Vector2((q[0] as Vector2).y * 0.052 + n * 0.31, (q[1] as float) * thick * 0.07 + i * 0.13))
			rock.tri(first, first + 1, first + 2)
			rock.tri(first, first + 2, first + 3)
			rock._face_up(first, p.xf.basis * out)
			if out.y > 0.36 and i > 0 and i < 7:
				k.ridge((place.call(a.lerp(b, 0.06), 0.0) as Vector3) + Vector3.UP * 0.02, (place.call(b.lerp(a, 0.06), 0.0) as Vector3) + Vector3.UP * 0.02, thick * 0.40, 0.16 + 0.22 * out.y, 2)


## Piles of stones the old route was marked with, most of each under the snow.
static func cairns(view: CourseView) -> void:
	var course := view.course
	var n := 0
	var s := 84.0
	while s < course.finish_s - 20.0:
		var side := -1.0 if n % 3 == 1 else 1.0
		var u := (CourseDef.key_at(course.width_keys, s) + 5.0 + 2.0 * (n % 2)) * side
		n += 1
		if not course.on_trail(s, u, 5.0) and absf(s - WhiteRoom.DOME_S) > 34.0:
			var p := view.prop(s, u, 0.0, 300 + n)
			var rng := p.rng
			p.soil = 0.5
			var y := -0.10
			for row: Array in [[5, 0.62, 0.50], [4, 0.40, 0.42], [3, 0.22, 0.33], [1, 0.0, 0.32]]:
				if row[0] == 1 and n % 3 == 0:       # some have lost their tops
					break
				for i in row[0]:
					var a: float = TAU * (i + 0.5 * row[0] + rng.randf_range(-0.1, 0.1)) / row[0]
					p.k.stone(Vector3(cos(a) * row[1], y + row[2] * 0.62, sin(a) * row[1]), Vector3(row[2] * rng.randf_range(0.95, 1.25), row[2] * 0.62, row[2] * rng.randf_range(0.85, 1.1)), 5, 0.9 if row[0] < 3 else 0.4, T.MOSS, SlopeKit.grey(rng.randf_range(1.0, 1.35)), -0.95)
				y += row[2] * 1.05
			if n % 2:
				var top := Vector3(rng.randf_range(-0.2, 0.2), 2.5, rng.randf_range(-0.2, 0.2))
				p.k.tile(T.PLANK).rod(Vector3(0, 0.2, 0), top, 0.045, 0.035, 5, Color(0.80, 0.76, 0.72), T.GRAIN)
				_rime(p.k, Vector3(0, 1.0, 0).lerp(top, 0.1), top, 0.045, -_wind(p), 0.20, 5)
			_windrow(p, Vector2.ZERO, 1.0, 0.75, 3.6, 11)
			p.done()
			view.solid(p.xf.origin, 0.95)
		s += 118.0


## A weather station: a guyed lattice mast with cups, vane and a lamp, and the
## louvred box that keeps the thermometers. Nobody has read them for some time.
static func mast(view: CourseView, s: float, u: float) -> void:
	const HIGH := 8.5
	var p := view.prop(s, u, 0.0, int(s))
	var k := p.k
	var into := -_wind(p)
	var zinc := SlopeKit.grey(0.85)
	k.tile(T.CONCRETE).crate(Vector3(0, 0.0, 0), Vector3(0.9, 0.7, 0.9), SlopeKit.grey(1.0), Basis.IDENTITY, 9.0)
	k.truss(Vector3(0, 0.3, 0), Vector3(0, HIGH, 0), 0.40, 0.40, 12, 0.03, zinc)
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		var foot := p.on_snow(cos(a) * 3.4, sin(a) * 3.4)
		k.tile(T.STEEL).rod(Vector3(0, HIGH * 0.78, 0), foot + Vector3.UP * 0.15, 0.016, 0.016, 3, SlopeKit.grey(0.5))
		k.rod(foot + Vector3.DOWN * 0.3, foot + Vector3(cos(a) * 0.1, 0.30, sin(a) * 0.1), 0.04, 0.04, 4, SlopeKit.grey(0.6))
		_rime(p.fine, Vector3(0, HIGH * 0.78, 0).lerp(foot, 0.08), Vector3(0, HIGH * 0.78, 0).lerp(foot, 0.75), 0.016, into, 0.13, 9)
	# Boom: cups at one end, vane at the other.
	var arm := into.cross(Vector3.UP).normalized()
	var top := Vector3(0, HIGH + 0.15, 0)
	k.tile(T.STEEL).rod(top - arm * 1.3, top + arm * 1.3, 0.035, 0.035, 5, zinc)
	k.rod(top, top + Vector3.UP * 1.1, 0.03, 0.015, 4, zinc)
	var cups := top + arm * 1.3 + Vector3.UP * 0.42
	k.rod(cups + Vector3.DOWN * 0.42, cups, 0.03, 0.03, 4, zinc)
	for i in 3:
		var d := Vector3(cos(TAU * i / 3.0), 0, sin(TAU * i / 3.0))
		var t := Vector3.UP.cross(d)
		k.tile(T.STEEL).rod(cups, cups + d * 0.36, 0.015, 0.015, 3, zinc)
		k.tile(T.PAINT).tube([cups + d * 0.36 - t * 0.12, cups + d * 0.36 - t * 0.04, cups + d * 0.36 + t * 0.08], [0.03, 0.11, 0.14], 6, SlopeKit.grey(0.25), T.TREAD)
	var vane := top - arm * 1.3 + Vector3.UP * 0.35
	k.tile(T.STEEL).rod(vane + Vector3.DOWN * 0.35, vane, 0.03, 0.03, 4, zinc)
	k.rod(vane + into * 0.45, vane - into * 0.55, 0.02, 0.02, 4, zinc)
	k.tile(T.PAINT).leaf(vane - into * 0.30 + Vector3.UP * 0.20, vane - into * 0.72 + Vector3.UP * 0.26, vane - into * 0.72 + Vector3.DOWN * 0.26, vane - into * 0.30 + Vector3.DOWN * 0.20, 1, 1, Color(1.2, 0.34, 0.16))
	k.tile(T.LIGHT, 0.4, 0.4, 0.6, 0.6).crate(Vector3(0, HIGH + 0.12, 0), Vector3(0.18, 0.18, 0.18), Color(1.2, 0.22, 0.14), Basis.IDENTITY, 9.0)
	# A battery box and the panel that ought to charge it.
	k.tile(T.PAINT).crate(Vector3(0, 1.9, 0) - into * 0.36, Vector3(0.55, 0.65, 0.30), Color(0.72, 0.78, 0.80), Basis.looking_at(into), 9.0)
	k.tile(T.GLASS).leaf(Vector3(-0.42, 3.75, 0.30), Vector3(0.42, 3.75, 0.30), Vector3(0.42, 3.1, 0.62), Vector3(-0.42, 3.1, 0.62), 1, 1, Color(0.7, 0.8, 1.3))
	_rime(k, Vector3(0, 0.8, 0), Vector3(0, HIGH, 0), 0.22, into, 0.46, 16)
	_rime(k, top - arm * 1.2, top + arm * 1.2, 0.035, into, 0.26, 7)
	# The screen, on its own legs a few steps off.
	var o := p.on_snow(-arm.x * 2.0, -arm.z * 2.0)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k.tile(T.PLANK).bar(o + Vector3(0.34 * x, -0.5, 0.30 * z), o + Vector3(0.28 * x, 1.05, 0.24 * z), 0.07, 0.07, SlopeKit.grey(1.35), Vector3.BACK, 0)
	k.tile(T.PAINT).crate(o + Vector3.UP * 1.42, Vector3(0.70, 0.70, 0.60), SlopeKit.grey(0.72), Basis.IDENTITY, 9.0)
	for i in 6:
		var y := 1.12 + i * 0.115
		for x: float in [-1.0, 1.0]:
			p.fine.tile(T.PAINT).bar(o + Vector3(-0.33, y, 0.32 * x), o + Vector3(0.33, y, 0.32 * x), 0.05, 0.06, SlopeKit.grey(1.10), Vector3.UP, 0)
			p.fine.bar(o + Vector3(0.37 * x, y, -0.28), o + Vector3(0.37 * x, y, 0.28), 0.05, 0.06, SlopeKit.grey(1.04), Vector3.UP, 0)
	for x: float in [-1.0, 1.0]:
		k.tile(T.PAINT).bar(o + Vector3(0.36 * x, 1.05, -0.32), o + Vector3(0.36 * x, 1.78, -0.32), 0.07, 0.07, SlopeKit.grey(1.1))
		k.bar(o + Vector3(0.36 * x, 1.05, 0.32), o + Vector3(0.36 * x, 1.78, 0.32), 0.07, 0.07, SlopeKit.grey(1.1))
	k.crate(o + Vector3.UP * 1.81, Vector3(0.92, 0.07, 0.82), SlopeKit.grey(1.1), Basis.IDENTITY, 9.0)
	k.blanket(o + Vector3(-0.44, 1.84, -0.39), Vector3(0.88, 0, 0), Vector3(0, 0, 0.78), 0.26, 2, 2, 0.08)
	_windrow(p, Vector2(o.x, o.z), 0.42, 0.5, 2.2, 9)
	_windrow(p, Vector2.ZERO, 0.55, 0.7, 3.0, 11)
	p.done()
	view.solid(p.xf.origin, 0.6)
	view.solid(p.xf * o, 0.55)
