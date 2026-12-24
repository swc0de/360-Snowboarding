class_name School
extends RefCounted
## The Proving Ground's practice area, roped off beside the first straight: a
## rope tow, a row of cones, a short course of flags and the instructor's hut.
## None of it reaches the piste.

const T := SlopePaint.Tile
const WOOD := Trackside.WOOD
const SIDE := -1.0


static func build(view: CourseView) -> void:
	hut(view, 64.0, 27.5)
	tow(view, [[52.0, 34.0], [84.0, 33.5], [116.0, 33.0]])
	for i in 9:
		cone(view, 80.0 + i * 4.6, 24.9 + CourseDef.key_at(view.course.width_keys, 80.0 + i * 4.6) * 0.045 + (0.9 if i % 2 else 0.0), i)
	for i in 6:
		flag(view, 82.0 + i * 6.8, 29.2 + (1.5 if i % 2 else -1.0), i)
	# A lesson, listening or not.
	for q: Array in [[75.0, 27.6, 3, 1.80, -2.6], [77.2, 26.6, 7, 1.42, 0.2], [77.8, 28.0, 10, 1.36, 0.5], [77.0, 29.3, 13, 1.50, 0.9]]:
		var xf := view.frame(q[0], (q[1] as float) * SIDE)
		xf.basis = xf.basis * Basis(Vector3.UP, q[4])
		People.stand(view, xf, q[2] % People.COUNT, q[3] / 1.80, false)
		view.solid(xf.origin, 0.3)


## Soft plastic, so nothing that needs to be solid. Some have been run over.
static func cone(view: CourseView, s: float, u: float, n: int) -> void:
	var p := view.prop(s, u * SIDE, 0.0, 500 + n)
	var orange := Color(1.35, 0.44, 0.08)
	var white := SlopeKit.grey(1.15)
	p.soil = 0.12
	var first := p.k.tile(T.PAINT, 0.3, 0.3, 0.6, 0.6).verts.size()
	p.k.crate(Vector3(0, 0.02, 0), Vector3(0.46, 0.05, 0.46), orange * 0.8, Basis.IDENTITY, 9.0, 2)
	p.k.loft([[Vector3(0, 0.74, 0), 0.035, 0.035, orange], [Vector3(0, 0.56, 0), 0.072, 0.072, orange], [Vector3(0, 0.555, 0), 0.075, 0.075, white],
		[Vector3(0, 0.36, 0), 0.115, 0.115, white], [Vector3(0, 0.355, 0), 0.118, 0.118, orange], [Vector3(0, 0.04, 0), 0.18, 0.18, orange * 0.9]], 8, true, false)
	var down := n % 5 == 3
	var tip := Basis(Vector3.UP, n * 1.9) * Basis(Vector3.BACK, 1.36 if down else p.rng.randf_range(-0.10, 0.10))
	p.k.pose(first, Transform3D(tip, Vector3(0, p.snow_y(0, 0) + (0.17 if down else -0.02), 0)))
	if not down:
		p.mound(0, 0, 0.24, 0.07, 0.30, 7, 1.0, 0.5)
	p.done()


## A practice gate: a whippy pole with a triangle of cloth.
static func flag(view: CourseView, s: float, u: float, n: int) -> void:
	var p := view.prop(s, u * SIDE, 0.0, 540 + n)
	var col := Color(1.15, 0.22, 0.18) if n % 2 else Color(0.20, 0.44, 1.10)
	var lean := Vector3(p.rng.randf_range(-0.10, 0.10), 0, p.rng.randf_range(-0.08, 0.08))
	var top := lean + Vector3.UP * 1.85
	p.soil = 0.3
	p.k.tile(T.PAINT).tube([Vector3(0, -0.3, 0), lean * 0.4 + Vector3.UP * 0.9, top], [0.024, 0.021, 0.017], 5, SlopeKit.grey(1.05))
	p.k.tile(T.PAINT).tube([Vector3(0, 0.02, 0), Vector3(0, 0.20, 0)], [0.05, 0.035], 5, SlopeKit.grey(0.35))
	p.k.tile(T.CLOTH)
	const N := 4
	for face: float in [1.0, -1.0]:
		var first := p.k.verts.size()
		for i in N + 1:
			var t := float(i) / N
			var half := 0.23 * (1.0 - t) + 0.012
			var w := 0.07 * sin(t * 5.0 + n) * t
			for y: float in [half, -half]:
				p.k.vert(top + Vector3(t * 0.62, y - 0.24 - 0.10 * t * t, w + 0.006 * face), col * (0.92 + 0.22 * cos(t * 5.0 + n)), Vector2(t, 0.5 - y))
		for i in N:
			var q := first + i * 2
			p.k.tri(q, q + 2, q + 3)
			p.k.tri(q, q + 3, q + 1)
		p.k._face_up(first, Vector3.BACK * face)
	p.mound(0, 0, 0.06, 0.09, 0.30, 6)
	p.done()


## The rope tow: steel posts with an arm to each side and a wheel at each end
## of it, the rope going up on one side and down on the other, plates hung on it.
static func tow(view: CourseView, at: Array) -> void:
	const HIGH := 4.6
	const REACH := 0.85
	var tops: Array[Vector3] = []
	var steel := Color(0.40, 0.62, 0.52)
	for i in at.size():
		var p := view.prop(at[i][0], (at[i][1] as float) * SIDE, 0.0, 560 + i)
		var k := p.k
		k.tile(T.CONCRETE).crate(Vector3(0, p.snow_y(0, 0) - 0.05, 0), Vector3(0.85, 0.7, 0.85), SlopeKit.grey(1.05), Basis.IDENTITY, 9.0)
		k.tile(T.PAINT).tube([Vector3(0, 0.2, 0), Vector3(0, HIGH, 0)], [0.15, 0.11], 7, steel, T.STEEL)
		k.tile(T.STEEL).tube([Vector3(0, 0.30, 0), Vector3(0, 0.35, 0)], [0.25], 7, SlopeKit.grey(0.6), T.STEEL)
		for n in 4:
			p.fine.stud(Vector3(cos(n * PI * 0.5 + 0.4) * 0.20, 0.36, sin(n * PI * 0.5 + 0.4) * 0.20), Vector3.UP, 0.035)
		k.tile(T.PAINT).bar(Vector3(-REACH - 0.1, HIGH - 0.10, 0), Vector3(REACH + 0.1, HIGH - 0.10, 0), 0.11, 0.15, steel)
		for x: float in [-1.0, 1.0]:
			k.bar(Vector3(0, HIGH - 0.75, 0), Vector3(REACH * 0.75 * x, HIGH - 0.16, 0), 0.06, 0.08, steel * 0.9, Vector3.UP, 0)
			var c := Vector3(REACH * x, HIGH + 0.10, 0)
			k.tile(T.TREAD).tube([c - Vector3.RIGHT * 0.06, c, c + Vector3.RIGHT * 0.06], [0.24, 0.19, 0.24], 10, SlopeKit.grey(0.9), T.STEEL)
			p.fine.tile(T.STEEL).bar(Vector3(REACH * x + 0.10, HIGH - 0.1, 0), c + Vector3(0.10, 0.04, 0), 0.03, 0.09, SlopeKit.grey(0.6), Vector3.BACK)
		k.ridge(Vector3(-REACH * 0.7, HIGH - 0.02, 0), Vector3(REACH * 0.7, HIGH - 0.02, 0), 0.075, 0.12, 4)
		# Padding for beginners, strapped on.
		k.tile(T.CLOTH).tube([Vector3(0, 0.42, 0), Vector3(0, 0.48, 0), Vector3(0, 1.85, 0), Vector3(0, 1.92, 0)], [0.20, 0.30, 0.30, 0.20], 8, Color(1.25, 0.92, 0.16), T.CLOTH)
		for y: float in [0.75, 1.55]:
			p.fine.tile(T.TREAD, 0.1, 0.1, 0.3, 0.3).tube([Vector3(0, y, 0), Vector3(0, y + 0.07, 0)], [0.31], 8, SlopeKit.grey(0.6))
		p.mound(0, 0, 0.5, 0.24, 0.8, 9)
		if i in [0, at.size() - 1]:      # the rope turns here, round a wheel lying flat, off a stayed post
			var way := 1.0 if i == 0 else -1.0
			var hub := Vector3(0, HIGH + 0.12, 0.75 * way)
			k.tile(T.STEEL).tube([hub + Vector3.DOWN * 0.07, hub, hub + Vector3.UP * 0.07], [REACH, REACH - 0.07, REACH], 14, SlopeKit.grey(0.75))
			for n in 3:
				var d := Vector3(cos(n * PI / 3.0), 0, sin(n * PI / 3.0)) * (REACH - 0.05)
				k.tile(T.STEEL).bar(hub - d, hub + d, 0.07, 0.05, steel, Vector3.UP, 0)
			k.tile(T.PAINT).bar(Vector3(0, HIGH - 0.12, 0), hub + Vector3.DOWN * 0.24, 0.12, 0.14, steel)
			k.tile(T.STEEL).rod(hub + Vector3.DOWN * 0.3, hub + Vector3.UP * 0.14, 0.09, 0.09, 6, SlopeKit.grey(0.6), T.STEEL)
			var foot := p.on_snow(0, 3.2 * way, 0.1)
			k.tile(T.STEEL).rod(Vector3(0, HIGH - 0.3, 0.1 * way), foot, 0.018, 0.018, 3, SlopeKit.grey(0.5))
			k.tile(T.CONCRETE).crate(foot + Vector3.DOWN * 0.1, Vector3(0.45, 0.4, 0.45), SlopeKit.grey(1.0), Basis.IDENTITY, 9.0)
			p.mound(foot.x, foot.z, 0.28, 0.12, 0.4, 7)
		if i == 0:      # the motor, in its box at the foot
			var o := p.on_snow(1.15, 0.9)
			k.tile(T.PAINT).crate(o + Vector3.UP * 0.42, Vector3(0.75, 1.1, 0.95), steel * 1.1, Basis.IDENTITY, 9.0)
			p.fine.tile(T.TREAD, 0.1, 0.45, 0.2, 0.5).crate(o + Vector3(0.38, 0.6, 0), Vector3(0.03, 0.3, 0.6), SlopeKit.grey(0.4), Basis.IDENTITY, 9.0)
			p.fine.tile(T.PAINT).crate(o + Vector3(0.39, 0.86, 0.3), Vector3(0.05, 0.10, 0.10), Color(1.3, 0.14, 0.10), Basis.IDENTITY, 9.0)
			k.blanket(o + Vector3(-0.38, 0.97, -0.48), Vector3(0.76, 0, 0), Vector3(0, 0, 0.96), 0.2, 2, 2, 0.08)
			p.mound(o.x, o.z, 0.6, 0.2, 0.6, 8)
			view.solid(p.xf * o, 0.6)
		p.done()
		view.solid(p.xf.origin, 0.45)
		tops.append(p.xf.origin + Vector3.UP * (HIGH + 0.34))
	# The rope and what hangs from it.
	for i in tops.size() - 1:
		var across := (tops[i + 1] - tops[i]).cross(Vector3.UP).normalized() * REACH
		for side: float in [-1.0, 1.0]:
			var p := Prop.new(view, Transform3D(Basis.IDENTITY, tops[i].lerp(tops[i + 1], 0.5)), 580 + i)
			p.soil = -100.0
			var pts := []
			var hang := func(t: float) -> Vector3: return tops[i].lerp(tops[i + 1], t) + across * side + Vector3.DOWN * sin(t * PI) * 0.75 - p.xf.origin
			for j in 9:
				pts.append(hang.call(j / 8.0))
			p.k.tile(T.STEEL).tube(pts, [0.022], 3, SlopeKit.grey(0.35))
			for j in 4:
				var q: Vector3 = hang.call((j + 0.3 + 0.4 * (0.5 + 0.5 * side)) / 4.0)
				var end := q + Vector3(0.05, -1.75, 0.10)
				p.k.tile(T.STEEL).crate(q + Vector3.DOWN * 0.05, Vector3(0.09, 0.16, 0.16), SlopeKit.grey(0.6), Basis.IDENTITY, 9.0)
				p.k.rod(q + Vector3.DOWN * 0.1, end, 0.016, 0.016, 3, SlopeKit.grey(0.75))
				p.k.tile(T.PAINT, 0.3, 0.3, 0.6, 0.6).tube([end + Vector3.UP * 0.02, end, end + Vector3.DOWN * 0.05], [0.05, 0.19, 0.17], 8, Color(0.16, 0.16, 0.18), T.PAINT)
			p.done()


## The instructor's hut: boards on a frame, set on sleepers, a counter window to
## the piste, boards leaning outside and a stove going.
static func hut(view: CourseView, s: float, u: float) -> void:
	const HX := 1.55
	const HZ := 2.05
	const HIGH := 2.45
	var p := view.prop(s, u * SIDE, 0.0, 77)
	var k := p.k
	var rng := p.rng
	var low := p.span_y(HX, HZ)
	var floor_y := maxf(low.x + 0.35, minf(low.y - 0.25, p.snow_y(HX + 0.6, 0.0) + 0.45))
	var red := Color(1.05, 0.40, 0.30)
	# Sleepers stacked crosswise under each corner, down to the snow.
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var y := floor_y - 0.10
			var n := 0
			while y > p.snow_y(x * (HX - 0.2), z * (HZ - 0.3)) - 0.25:
				var c := Vector3(x * (HX - 0.25), y, z * (HZ - 0.35))
				k.tile(T.PLANK).crate(c, Vector3(0.75, 0.19, 0.24) if n % 2 else Vector3(0.24, 0.19, 0.75), SlopeKit.grey(rng.randf_range(0.55, 0.75)), Basis.IDENTITY, 9.0)
				y -= 0.19
				n += 1
	k.tile(T.PLANK).crate(Vector3(0, floor_y - 0.02, 0), Vector3(HX * 2.0 + 0.1, 0.16, HZ * 2.0 + 0.1), WOOD * 0.6)
	# Walls: upright boards with a batten over every joint, white corner boards.
	for wall in 4:
		var out: Vector3 = [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD][wall]
		var right := Vector3.UP.cross(out)
		var half := HZ if wall < 2 else HX
		var face := out * (HX if wall < 2 else HZ)
		var n := 8 if wall < 2 else 6
		for i in n:
			var a := face + right * lerpf(-half, half, float(i) / n)
			var b := face + right * lerpf(-half, half, float(i + 1) / n)
			var part := rng.randf_range(0.0, 0.55)
			var first := k.tile(T.PLANK, 0, part, 1, part + 0.4).verts.size()
			var c := red * rng.randf_range(0.84, 1.08)
			var up := Vector3.UP * (floor_y + HIGH)
			for q: Array in [[a + up, Vector2(1, 0), 0.86], [b + up, Vector2(1, 1), 0.86], [b + Vector3.UP * floor_y, Vector2(0, 1), 0.92], [a + Vector3.UP * floor_y, Vector2(0, 0), 0.92]]:
				k.vert(q[0], c * (q[2] as float), q[1])
			k.tri(first, first + 1, first + 2)
			k.tri(first, first + 2, first + 3)
			if i > 0:
				p.fine.tile(T.PLANK).bar(a + out * 0.015 + Vector3.UP * floor_y, a + out * 0.015 + up, 0.055, 0.035, c * 0.9, out, 0)
		for x: float in [-1.0, 1.0]:
			k.tile(T.PLANK).bar(face + right * half * x + Vector3.UP * (floor_y - 0.06), face + right * half * x + Vector3.UP * (floor_y + HIGH), 0.17, 0.09, SlopeKit.grey(1.55), out, 0)
	var eave := floor_y + HIGH
	const RISE := 0.95
	for z: float in [1.0, -1.0]:
		var first := k.tile(T.PLANK).verts.size()
		var c := red * 0.92
		k.vert(Vector3(0, eave + RISE, HZ * z), c * 0.8, Vector2(0.5, 0))
		k.vert(Vector3(HX, eave - 0.02, HZ * z), c, Vector2(1, 1))
		k.vert(Vector3(-HX, eave - 0.02, HZ * z), c, Vector2(0, 1))
		k.tri(first, first + 1, first + 2)
		k._face_up(first, Vector3.BACK * z)
	Trackside.roof(p, Vector3(0, eave, 0), HX, HZ, RISE, 0.42, 0.42, 7, WOOD, 3)
	var front := Vector3(HX + 0.11, floor_y, 0)
	# To the piste (+X): the hatch with its counter and a door. A window each side.
	Trackside._door(k, p.fine, front + Vector3(0, 0, -1.15), Vector3.FORWARD, Vector3.RIGHT, 0.46, Color(1.0, 0.98, 0.94))
	Trackside.window(k, p.fine, front + Vector3(0, 1.42, 0.75), Vector3.FORWARD, Vector3.RIGHT, 0.72, 0.46, true, Color(1.45, 1.40, 1.32))
	k.tile(T.PLANK).bar(front + Vector3(0.12, 0.86, -0.10), front + Vector3(0.12, 0.86, 1.60), 0.36, 0.06, WOOD)
	for z: float in [0.05, 1.45]:
		p.fine.tile(T.PLANK).bar(front + Vector3(0.0, 0.50, z), front + Vector3(0.24, 0.82, z), 0.06, 0.06, WOOD * 0.9)
	Trackside.window(k, p.fine, Vector3(0, floor_y + 1.45, HZ + 0.11), Vector3.RIGHT, Vector3.BACK, 0.55, 0.42, true, Color(1.45, 1.40, 1.32))
	Trackside.window(k, p.fine, Vector3(0, floor_y + 1.45, -HZ - 0.11), Vector3.LEFT, Vector3.FORWARD, 0.55, 0.42, false, Color(1.45, 1.40, 1.32))
	# Steps, from the door down to the snow.
	var steps := ceili((floor_y - p.snow_y(HX + 0.7, -1.15)) / 0.2)
	for i in steps:
		var top := floor_y - 0.03 - i * 0.2
		k.tile(T.PLANK).crate(Vector3(HX + 0.28 + i * 0.28, top - 0.04, -1.15), Vector3(0.30, 0.07, 1.05), WOOD * 0.95, Basis.IDENTITY, 9.0)
		k.crate(Vector3(HX + 0.28 + i * 0.28, top - 0.45, -1.15), Vector3(0.08, 0.75, 0.85), WOOD * 0.5, Basis.IDENTITY, 9.0)
	# A stovepipe with a hat, and its hole melted in the snow.
	var pipe := Vector3(-0.75, eave + 0.45, 1.1)
	k.tile(T.STEEL).tube([pipe, pipe + Vector3.UP * 1.35], [0.10], 8, SlopeKit.grey(0.55))
	k.loft([[pipe + Vector3.UP * 1.62, 0.03, 0.03, SlopeKit.grey(0.7)], [pipe + Vector3.UP * 1.46, 0.21, 0.21, SlopeKit.grey(0.6)], [pipe + Vector3.UP * 1.44, 0.19, 0.19, SlopeKit.grey(0.3)]], 8, true, true)
	for i in 3:
		p.fine.tile(T.STEEL).rod(pipe + Vector3(cos(i * TAU / 3.0) * 0.09, 1.30, sin(i * TAU / 3.0) * 0.09), pipe + Vector3(cos(i * TAU / 3.0) * 0.15, 1.46, sin(i * TAU / 3.0) * 0.15), 0.012, 0.012, 3, SlopeKit.grey(0.6))
	k.tile(T.TREAD, 0.1, 0.45, 0.2, 0.5).tube([pipe + Vector3.UP * 0.30, pipe + Vector3.UP * 0.36], [0.20], 8, SlopeKit.grey(0.5), T.STEEL)
	# Boards against the end wall and a shovel stuck in the snow.
	var cols := [Color(0.24, 0.72, 1.05), Color(1.25, 0.62, 0.10), Color(0.92, 0.22, 0.42)]
	for i in 3:
		var foot := p.on_snow(-0.95 + i * 0.36, HZ + 0.62, -0.12)
		if i == 1:
			foot.x += 1.55
		var head := Vector3(foot.x + 0.05, foot.y + 1.48, HZ + 0.17)
		var up := (head - foot).normalized()
		var out := Vector3.RIGHT.cross(up).normalized()
		var first := k.tile(T.PAINT, 0.2, 0.2, 0.7, 0.7).verts.size()
		for j in 8:
			var t := j / 7.0
			var w: float = [0.05, 0.12, 0.135, 0.115, 0.115, 0.135, 0.12, 0.05][j]
			var lift := out * 0.10 * pow(absf(t * 2.0 - 1.0), 5.0)
			k.vert(foot.lerp(head, t) + lift - Vector3.RIGHT * w, cols[i] * (1.0 if j % 3 else 0.7), Vector2(0, t))
			k.vert(foot.lerp(head, t) + lift + Vector3.RIGHT * w, cols[i] * (1.0 if j % 3 else 0.7), Vector2(1, t))
		for j in 7:
			k.tri(first + j * 2, first + j * 2 + 1, first + j * 2 + 3)
			k.tri(first + j * 2, first + j * 2 + 3, first + j * 2 + 2)
		k._face_up(first, out)
	var spade := p.on_snow(HX + 0.75, 1.9)
	k.tile(T.PLANK).rod(spade + Vector3.UP * 0.25, spade + Vector3(0.18, 1.25, 0.08), 0.020, 0.018, 5, WOOD)
	k.tile(T.STEEL).leaf(spade + Vector3(-0.13, 0.40, 0), spade + Vector3(0.17, 0.40, 0), spade + Vector3(0.12, -0.12, -0.05), spade + Vector3(-0.12, -0.12, -0.05), 1, 1, SlopeKit.grey(0.9))
	p.skirt(0, 0, HX + 0.1, HZ + 0.1, 0.30, 0.9, 0.6, 1.2)
	p.done()
	# Its name in the gable, where it can be read on the way down.
	var sign := MeshKit.new()
	var at := Vector3(0, eave + 0.20, HZ + 0.07)
	sign.face(at + Vector3(-0.85, 0.21, 0), at + Vector3(0.85, 0.21, 0), at + Vector3(0.85, -0.21, 0), at + Vector3(-0.85, -0.21, 0), Color.WHITE)
	view.place(sign, Materials.textured(Textures.sign_tex("SCHOOL", Color(0.10, 0.22, 0.46), Color(0.95, 0.55, 0.10), BitFont.FROST), 0.3), p.xf)
	view.solid(p.xf * Vector3(0, 0, 0.95), 1.75)
	view.solid(p.xf * Vector3(0, 0, -0.95), 1.75)
