class_name Scenery
extends RefCounted
## Set pieces placed by individual courses. Each one adds its own obstacles.


const T := SlopePaint.Tile


static func _solid(view: CourseView, at: Vector3, r: float) -> void:
	view.field.add_obstacle(at.x, at.z, r)


## A lantern: a post with a braced arm, and hanging from its hook an iron cage with
## glass in it and a flame you can see. The light on the snow comes from CourseDef.glow.
static func lantern(view: CourseView, s: float, u: float) -> void:
	var p := view.prop(s, u, 0.0, int(s * 3.0))
	p.fine_drift = true
	var k := p.fine
	var wood := Trackside.WOOD * p.rng.randf_range(0.72, 0.95)
	var iron := SlopeKit.grey(0.34)
	k.tile(T.BARK).tube([Vector3(0, -0.5, 0), Vector3(0.015, 1.4, 0.01), Vector3(0, 3.02, 0)], [0.105, 0.088, 0.072], 6, wood, T.GRAIN)
	Trackside._cap(k, Vector3(0, 3.02, 0), 0.085, 0.13)
	k.tile(T.PLANK).bar(Vector3(-0.12, 2.84, 0), Vector3(0.66, 2.86, 0), 0.075, 0.095, wood)
	k.bar(Vector3(0.05, 2.38, 0), Vector3(0.42, 2.82, 0), 0.055, 0.065, wood * 0.9)
	k.ridge(Vector3(0.08, 2.905, 0), Vector3(0.66, 2.905, 0), 0.05, 0.07, 3)
	p.far.tile(T.BARK).tube([Vector3(0, -0.4, 0), Vector3(0, 3.1, 0)], [0.09], 3, wood)
	p.far.tile(T.PLANK).bar(Vector3(0, 2.85, 0), Vector3(0.62, 2.85, 0), 0.08, 0.09, wood)
	# The lamp itself hangs at x = 0.5.
	var c := Vector3(0.5, 2.40, 0)
	k.tile(T.STEEL)
	k.rod(c + Vector3.UP * 0.32, c + Vector3.UP * 0.42, 0.014, 0.014, 3, iron)
	for q: Array in [[0.235, 0.17, 0.05], [-0.235, 0.15, 0.05]]:
		k.crate(c + Vector3.UP * (q[0] as float), Vector3(q[1] * 2.0, q[2], q[1] * 2.0), iron, Basis.IDENTITY, 9.0)
	k.loft([[c + Vector3.UP * 0.35, 0.03, 0.03, iron * 1.2], [c + Vector3.UP * 0.25, 0.23, 0.23, iron]], 4, true, true, 0.5)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k.rod(c + Vector3(0.125 * x, -0.22, 0.125 * z), c + Vector3(0.125 * x, 0.22, 0.125 * z), 0.013, 0.013, 3, iron)
	for part: Array in [[p.fine, 0.115], [p.far, 0.15]]:
		var kit: SlopeKit = part[0]
		var r: float = part[1]
		kit.tile(T.LIGHT, 0.4, 0.4, 0.6, 0.6)
		for q in 4:
			var b := Basis(Vector3.UP, q * PI * 0.5)
			var first := kit.verts.size()
			for v: Array in [[-1, 1, 0.55], [1, 1, 0.55], [1, -1, 0.95], [-1, -1, 0.95]]:
				kit.vert(c + b * Vector3(r * v[0], 0.21 * v[1], r), Color(1.0, 0.60, 0.20) * (v[2] as float))
			kit.tri(first, first + 1, first + 2)
			kit.tri(first, first + 2, first + 3)
			# The flame, seen through each pane.
			first = kit.verts.size()
			for v: Array in [[0.0, 0.13, 1.0], [0.045, -0.04, 1.25], [0.0, -0.13, 0.9], [-0.045, -0.04, 1.25]]:
				kit.vert(c + b * Vector3(v[0], v[1], r + 0.004), Color(1.0, 0.92, 0.58) * (v[2] as float))
			kit.tri(first, first + 1, first + 2)
			kit.tri(first, first + 2, first + 3)
	k.tile(T.SNOW).loft([[c + Vector3.UP * 0.42, 0.03, 0.03, Color.WHITE], [c + Vector3.UP * 0.36, 0.13, 0.13, Color.WHITE], [c + Vector3.UP * 0.275, 0.21, 0.21, SlopeKit.grey(0.8)]], 6, true, false)
	p.mound(0, 0, 0.11, 0.24, 0.6, 6)
	p.done()
	_solid(view, p.xf.origin, 0.2)


## The landmark: a colossal pine split to the root by lightning. The piste runs
## between its two halves, and embers still glow in the wood.
static func great_pine(view: CourseView, s: float) -> void:
	var xf := view.frame(s, 0)
	var w := Color.WHITE
	var bark := MeshKit.new()
	var fire := MeshKit.new()
	for side: float in [-1.0, 1.0]:
		var foot := view.frame(s, 10.2 * side).origin.y - xf.origin.y
		# Each half flares into roots, leans in and joins the other overhead.
		bark.uv_rect = Rect2(0, 0, 3, 5)
		bark.loft([
			[Vector3(0.9 * side, 21.0, 0), 3.3, 3.6, w],
			[Vector3(3.4 * side, 16.0, 0.1), 2.9, 3.5, w],
			[Vector3(6.6 * side, 10.0, 0.0), 2.6, 3.2, w],
			[Vector3(8.8 * side, 4.5, 0), 2.7, 3.2, w],
			[Vector3(9.9 * side, 1.4 + foot, 0), 3.3, 3.9, w],
			[Vector3(10.4 * side, foot - 1.5, 0), 4.8, 5.4, Color(0.75, 0.75, 0.8)],
		], 10, false, false)
		# Torn inner faces, burning.
		var spine := [Vector3(5.75, foot - 0.2, 0), Vector3(5.85, 4.5, 0), Vector3(3.75, 10.0, 0), Vector3(0.30, 16.0, 0)]
		for i in spine.size() - 1:
			var a: Vector3 = spine[i]
			var b: Vector3 = spine[i + 1]
			var wa := 1.3 - 0.25 * i
			var wb := 1.05 - 0.25 * i
			fire.uv_rect = Rect2(0, i * 0.33, 1, 0.33)
			a.x = a.x * side
			b.x = b.x * side
			for flip: float in [-1.0, 1.0]:
				fire.face(b + Vector3(0, 0, -wb * flip), b + Vector3(0, 0, wb * flip), a + Vector3(0, 0, wa * flip), a + Vector3(0, 0, -wa * flip), w)
		for z: float in [-3.0, 0.0, 3.0]:
			_solid(view, xf * Vector3(10.0 * side, 0, z), 3.1)
	# One trunk again above the split, snapped off at the top.
	bark.uv_rect = Rect2(0, 0, 4, 8)
	bark.loft([
		[Vector3(1.3, 66.0, 0.6), 0.25, 0.3, w],
		[Vector3(0.5, 58.0, 0.2), 1.5, 1.3, w],
		[Vector3(0.3, 46.0, 0), 2.4, 2.3, w],
		[Vector3(0, 32.0, 0), 3.4, 3.2, w],
		[Vector3(0, 21.0, 0), 4.4, 3.9, w],
		[Vector3(0, 15.5, 0), 3.4, 3.3, Color(0.7, 0.62, 0.6)],
	], 10, false, true)
	view.place(bark, Materials.textured(Textures.get_tex("bark"), 0.15), xf)
	# The scar, climbing the trunk on both faces.
	for face: float in [-1.0, 1.0]:
		var pts := [Vector2(0, 15.6), Vector2(0.9, 21), Vector2(-0.5, 27), Vector2(0.7, 34), Vector2(0.1, 41), Vector2(0.6, 48)]
		var wide := [1.9, 1.25, 0.8, 0.6, 0.35, 0.05]
		var deep := [3.45, 4.0, 3.75, 3.2, 2.75, 2.35]
		for i in pts.size() - 1:
			fire.uv_rect = Rect2(0, i * 0.2, 1, 0.2)
			var a := Vector3(pts[i].x, pts[i].y, deep[i] * face)
			var b := Vector3(pts[i + 1].x, pts[i + 1].y, deep[i + 1] * face)
			fire.face(b + Vector3(-wide[i + 1] * face, 0, 0), b + Vector3(wide[i + 1] * face, 0, 0), a + Vector3(wide[i] * face, 0, 0), a + Vector3(-wide[i] * face, 0, 0), w)
	view.place(fire, Materials.shader_tex("ember", Textures.get_tex("ember")), xf)
	# Drooping boughs, longest low down.
	var boughs := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 26:
		var t := i / 25.0
		var y := lerpf(24.0, 60.0, t)
		var az := i * 2.4
		var out := Vector3(cos(az), 0, sin(az))
		var reach := lerpf(15.0, 5.0, t) * rng.randf_range(0.8, 1.15)
		var root := Vector3(0.2, y, 0) + out * lerpf(2.6, 0.8, t)
		var tip := root + out * reach + Vector3.DOWN * reach * rng.randf_range(0.28, 0.5)
		var span := out.cross(Vector3.UP) * reach * 0.34
		var hang := Vector3.DOWN * reach * 0.30
		# The tree card lies along the branch: its top is the tip.
		boughs.face(tip - span, tip + span, root + span, root - span, w)
		boughs.face(tip - hang, tip + hang, root + hang, root - hang, w)
	var leaves := Materials.shader("cutout")
	leaves.set_shader_parameter("tex", Textures.get_tex("boughs"))
	view.place(boughs, leaves, xf)
	_sparks(view, xf)


## Sparks drifting up out of the split.
static func _sparks(view: CourseView, xf: Transform3D) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	mm.instance_count = 90
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for i in 90:
		var side := 1.0 if i % 2 else -1.0
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, xf * Vector3(side * rng.randf_range(2.0, 7.0), rng.randf_range(0.5, 9.0), rng.randf_range(-3.0, 3.0))))
	mm.custom_aabb = AABB(xf.origin - Vector3.ONE * 20.0, Vector3(40, 60, 40))
	view.add_multi(mm, Materials.shader("sparks"))


## A footbridge high over the piste. Its two sides are trusses: a log below, a
## rail above, posts and crossed braces between, bolted. Planks lie across.
static func footbridge(view: CourseView, s: float) -> void:
	var p := view.prop(s, 0.0, 0.0, int(s))
	var k := p.k
	var rng := p.rng
	var half := CourseDef.key_at(view.course.width_keys, s) + 7.0
	var wood := Trackside.WOOD * 1.1
	const DECK := 8.4
	const TOP := DECK + 1.42
	const BAYS := 14
	for z: float in [-1.02, 1.02]:
		# The logs are spliced where two meet, over an iron strap.
		for i in 4:
			var a := Vector3(lerpf(-half - 0.5, half + 0.5, i / 4.0) - 0.25, DECK - 0.08, z)
			var b := Vector3(lerpf(-half - 0.5, half + 0.5, (i + 1) / 4.0) + 0.25, DECK - 0.08, z)
			k.tile(T.BARK).tube([a, a.lerp(b, 0.33), a.lerp(b, 0.67), b], [0.24, 0.23, 0.215, 0.205] if i % 2 else [0.205, 0.215, 0.23, 0.24], 7, wood * rng.randf_range(0.9, 1.1), T.GRAIN)
			if i > 0:
				p.fine.tile(T.STEEL).tube([a + Vector3(0.12, 0, 0), a + Vector3(0.38, 0, 0)], [0.255], 7, SlopeKit.grey(0.4))
		k.tile(T.BARK).tube([Vector3(-half - 0.3, TOP, z), Vector3(-half * 0.4, TOP + 0.03, z), Vector3(half * 0.3, TOP - 0.03, z), Vector3(half + 0.3, TOP, z)], [0.085, 0.09, 0.08, 0.085], 5, wood * 1.05, T.GRAIN)
		for i in BAYS + 1:
			var x := lerpf(-half, half, float(i) / BAYS)
			k.tile(T.PLANK).bar(Vector3(x, DECK - 0.1, z * 1.06), Vector3(x, TOP + 0.05, z * 1.06), 0.13, 0.13, wood * rng.randf_range(0.85, 1.0), Vector3.BACK)
			p.fine.stud(Vector3(x, DECK + 0.02, z * 1.06 + 0.07 * signf(z)), Vector3(0, 0, signf(z)), 0.04)
			p.fine.stud(Vector3(x, TOP, z * 1.06 + 0.07 * signf(z)), Vector3(0, 0, signf(z)), 0.04)
			if i < BAYS:
				var x1 := lerpf(-half, half, float(i + 1) / BAYS)
				k.bar(Vector3(x, DECK + 0.14, z * 1.02), Vector3(x1, TOP - 0.06, z * 1.02), 0.05, 0.10, wood * 0.82, Vector3.BACK, 0)
				k.bar(Vector3(x, TOP - 0.06, z * 1.08), Vector3(x1, DECK + 0.14, z * 1.08), 0.05, 0.10, wood * 0.88, Vector3.BACK, 0)
		# Snow on the rail, thick and thin.
		k.ridge(Vector3(-half - 0.3, TOP + 0.075, z), Vector3(half + 0.3, TOP + 0.075, z), 0.10, 0.15, BAYS * 2)
		p.fine.icicles(Vector3(-half, DECK - 0.27, z), Vector3(half, DECK - 0.27, z), int(half * 2.6), 0.7)
	var x := -half - 0.4
	while x < half + 0.4:
		var w := rng.randf_range(0.27, 0.34)
		var poke := rng.randf_range(0.0, 0.10)
		p.fine.tile(T.PLANK).bar(Vector3(x + w * 0.5, DECK + 0.17 + rng.randf_range(-0.012, 0.012), -1.24 - poke), Vector3(x + w * 0.5, DECK + 0.17, 1.24 + poke), w * 0.93, 0.07, wood * rng.randf_range(0.72, 1.08))
		x += w
	p.far.tile(T.PLANK).crate(Vector3(0, DECK + 0.17, 0), Vector3(half * 2.0 + 0.8, 0.08, 2.5), wood * 0.85)
	# The snow on the deck has slumped over the edges in places.
	var n := int(half / 2.2)
	for i in n:
		var x0 := lerpf(-half - 0.3, half + 0.3, float(i) / n)
		var x1 := lerpf(-half - 0.3, half + 0.3, float(i + 1) / n) + 0.25
		k.blanket(Vector3(x0, DECK + 0.20, -0.95), Vector3(x1 - x0, 0, 0), Vector3(0, 0, 1.9), rng.randf_range(0.16, 0.30), 2, 2, 0.16 + rng.randf_range(0.0, 0.10))
	for side: float in [-1.0, 1.0]:
		# A trestle at each end: raked legs, sills, crossed braces, knee braces up to the span.
		var legs: Array[Vector3] = []
		for z: float in [-1.0, 1.0]:
			var foot := p.on_snow((half - 0.4) * side, z * 1.75, -0.7)
			var head := Vector3((half - 0.4) * side, DECK - 0.26, z * 0.95)
			legs.append(foot)
			legs.append(head)
			k.tile(T.BARK).rod(foot, head, 0.28, 0.235, 7, wood * 0.92, T.GRAIN)
			k.tile(T.BARK).rod(Vector3((half - 4.4) * side, DECK - 0.24, z * 0.98), foot.lerp(head, 0.60), 0.15, 0.16, 6, wood * 0.85)
			for q: Vector3 in [foot.lerp(head, 0.60), Vector3((half - 4.4) * side, DECK - 0.24, z * 0.98)]:
				p.fine.tile(T.STEEL).crate(q, Vector3(0.40, 0.34, 0.40), SlopeKit.grey(0.38), Basis.IDENTITY, 9.0)
			p.mound(foot.x, foot.z, 0.28, 0.40, 0.9, 8, 1.0, 0.6)
		k.tile(T.PLANK)
		k.bar(legs[0].lerp(legs[1], 0.24), legs[2].lerp(legs[3], 0.86), 0.10, 0.18, wood * 0.82, Vector3.RIGHT)
		k.bar(legs[2].lerp(legs[3], 0.24), legs[0].lerp(legs[1], 0.86), 0.10, 0.18, wood * 0.78, Vector3.RIGHT)
		for t: float in [0.24, 0.90]:
			k.tile(T.BARK).rod(legs[0].lerp(legs[1], t) + Vector3(0.25 * side, 0, -0.35), legs[2].lerp(legs[3], t) + Vector3(0.25 * side, 0, 0.35), 0.13, 0.12, 6, wood * 0.9, T.GRAIN)
		k.ridge(legs[0].lerp(legs[1], 0.24) + Vector3(0.25 * side, 0.12, -0.3), legs[2].lerp(legs[3], 0.24) + Vector3(0.25 * side, 0.12, 0.3), 0.12, 0.13, 4)
	p.done()
	for side: float in [-1.0, 1.0]:
		_solid(view, p.xf * Vector3((half - 0.4) * side, 0, 0), 1.6)


## A fire lookout: four raked legs, braced and bolted, a ladder, a balcony all
## round the cabin, and one window lit.
static func watchtower(view: CourseView, s: float, u: float) -> void:
	var p := view.prop(s, u, 0.0, int(s))
	var k := p.k
	var rng := p.rng
	var wood := Trackside.WOOD * 1.12
	const FLOOR := 10.8
	var at := func(x: float, z: float, y: float) -> Vector3:
		var r := lerpf(2.05, 1.62, clampf(y / FLOOR, 0.0, 1.0))
		return Vector3(x * r, y, z * r)
	var corner: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for c in corner:
		var foot: Vector3 = at.call(c.x, c.y, 0.0)
		k.tile(T.BARK).tube([Vector3(foot.x, p.snow_y(foot.x, foot.z) - 0.8, foot.z), at.call(c.x, c.y, 5.2), at.call(c.x, c.y, FLOOR)], [0.24, 0.20, 0.17], 6, wood)
		p.mound(foot.x, foot.z, 0.24, 0.42, 0.9, 8, 1.0, 0.6)
	for i in 4:
		var a := corner[i]
		var b := corner[(i + 1) % 4]
		var out := Vector3(a.x + b.x, 0, a.y + b.y).normalized()
		for y: float in [1.2, 4.3, 7.4]:
			k.tile(T.PLANK)
			var l: Vector3 = at.call(a.x, a.y, y)
			var r: Vector3 = at.call(b.x, b.y, y)
			k.bar(l + out * 0.16, r + out * 0.16, 0.09, 0.17, wood * 0.88)
			var l1: Vector3 = at.call(a.x, a.y, y + 3.0)
			var r1: Vector3 = at.call(b.x, b.y, y + 3.0)
			k.bar(l + out * 0.17, r1 + out * 0.17, 0.07, 0.14, wood * 0.80, out, 0)
			k.bar(r + out * 0.21, l1 + out * 0.21, 0.07, 0.14, wood * 0.74, out, 0)
			p.fine.ridge(l + out * 0.17 + Vector3.UP * 0.09, r + out * 0.17 + Vector3.UP * 0.09, 0.07, 0.08, 3)
			for q: Vector3 in [l, r, l.lerp(r1, 0.5)]:
				p.fine.stud(q + out * 0.26, out, 0.055)
	# The platform on its joists, with a rail.
	const DECK := 3.05
	for i in 7:
		var z := lerpf(-2.6, 2.6, i / 6.0)
		k.tile(T.PLANK).bar(Vector3(-DECK - 0.12, FLOOR, z), Vector3(DECK + 0.12, FLOOR, z), 0.13, 0.22, wood * 0.72)
	for i in 14:
		var x := lerpf(-DECK, DECK, (i + 0.5) / 14.0)
		k.tile(T.PLANK).bar(Vector3(x, FLOOR + 0.15, -DECK), Vector3(x, FLOOR + 0.15, DECK), 0.42, 0.07, wood * rng.randf_range(0.70, 1.0))
	for i in 4:
		var a := Vector3(corner[i].x, 0, corner[i].y) * (DECK - 0.06)
		var b := Vector3(corner[(i + 1) % 4].x, 0, corner[(i + 1) % 4].y) * (DECK - 0.06)
		var up := Vector3.UP * (FLOOR + 0.18)
		for y: float in [0.55, 1.05]:
			k.tile(T.PLANK).bar(a + up + Vector3.UP * y, b + up + Vector3.UP * y, 0.07, 0.10, wood)
		for j in 5:
			var q := a.lerp(b, j / 5.0) + up
			k.bar(q, q + Vector3.UP * 1.12, 0.10, 0.10, wood * 0.9, Vector3.RIGHT)
		k.ridge(a + up + Vector3.UP * 1.10, b + up + Vector3.UP * 1.10, 0.075, 0.11, 5)
		p.fine.icicles(a + up + Vector3.DOWN * 0.1, b + up + Vector3.DOWN * 0.1, 12, 0.55)
		k.blanket(a.lerp(b, 0.03) * 0.995 + up, (b - a) * 0.94, -Vector3(corner[i].x + corner[(i + 1) % 4].x, 0, corner[i].y + corner[(i + 1) % 4].y) * 0.24, 0.13, 3, 1, 0.05)
	# The cabin: boards and battens, a band of windows, a door.
	const HW := 2.1
	const TALL := 2.5
	var y0 := FLOOR + 0.18
	for i in 4:
		var turn := Basis(Vector3.UP, i * PI * 0.5)
		var right := turn * Vector3.RIGHT
		var out := turn * Vector3.BACK
		var n := 9
		for j in n:
			var x0 := lerpf(-HW, HW, float(j) / n)
			var x1 := lerpf(-HW, HW, float(j + 1) / n) - 0.03
			var c := Color(1.0, 0.70, 0.52) * rng.randf_range(0.72, 1.0)
			k.tile(T.PLANK, 0, 0.1, 1, 0.55)
			var first := k.verts.size()
			for v: Array in [[x0, TALL, 1, 0, 0.62], [x1, TALL, 1, 1, 0.62], [x1, 0.0, 0, 1, 1.0], [x0, 0.0, 0, 0, 1.0]]:
				k.vert(right * (v[0] as float) + out * HW + Vector3.UP * (y0 + v[1]), c * (v[4] as float), Vector2(v[2], v[3]))
			k.tri(first, first + 1, first + 2)
			k.tri(first, first + 2, first + 3)
		for x: float in [-1.0, 1.0]:
			k.tile(T.PLANK).bar(right * HW * x + out * HW + Vector3.UP * y0, right * HW * x + out * HW + Vector3.UP * (y0 + TALL), 0.16, 0.16, wood * 0.9, out)
		if i == 2:
			Trackside._door(k, p.fine, out * (HW + 0.12) + right * -0.9 + Vector3.UP * y0, right, out, 0.42)
			Trackside.window(k, p.fine, out * (HW + 0.11) + right * 0.85 + Vector3.UP * (y0 + 1.45), right, out, 0.62, 0.45, false)
		else:
			for x: float in [-1.0, 1.0]:
				Trackside.window(k, p.fine, out * (HW + 0.11) + right * 0.98 * x + Vector3.UP * (y0 + 1.45), right, out, 0.66, 0.45, i == 0 or (i == 1 and x > 0.0))
	var eave := y0 + TALL
	# A hipped roof: rafter tails, a dark underside, and snow slumping off it.
	k.tile(T.PLANK).loft([[Vector3(0, eave + 1.75, 0), 0.05, 0.05, wood * 0.4], [Vector3(0, eave - 0.32, 0), 4.25, 4.25, wood * 0.5]], 4, false, true, 0.5)
	k.tile(T.SNOW).loft([[Vector3(0, eave + 2.35, 0), 0.10, 0.10, Color.WHITE], [Vector3(0, eave + 2.05, 0), 0.75, 0.75, Color.WHITE], [Vector3(0, eave + 1.05, 0), 2.45, 2.45, Color.WHITE],
		[Vector3(0, eave + 0.18, 0), 4.10, 4.10, Color.WHITE], [Vector3(0, eave - 0.10, 0), 4.42, 4.42, SlopeKit.grey(0.94)], [Vector3(0, eave - 0.30, 0), 4.34, 4.34, SlopeKit.grey(0.7)]], 4, true, false, 0.5)
	for i in 4:
		var turn := Basis(Vector3.UP, i * PI * 0.5)
		for j in 7:
			var x := lerpf(-2.3, 2.3, j / 6.0)
			p.fine.tile(T.PLANK).bar(turn * Vector3(x, eave - 0.03, 2.05), turn * Vector3(x, eave - 0.36, 2.98), 0.09, 0.14, wood * 0.8, Vector3.UP, 2)
		p.fine.icicles(turn * Vector3(-2.9, eave - 0.30, 3.02), turn * Vector3(2.9, eave - 0.30, 3.02), 16, 0.8)
	k.tile(T.STEEL).rod(Vector3(0, eave + 2.2, 0), Vector3(0, eave + 4.2, 0), 0.035, 0.015, 4, SlopeKit.grey(0.8))
	# The ladder, up to a gap in the rail.
	var l0 := p.on_snow(-0.32, 2.95, -0.3)
	var l1 := Vector3(-0.32, FLOOR + 1.15, 3.02)
	for x: float in [0.0, 0.64]:
		k.tile(T.PLANK).bar(l0 + Vector3(x, 0, 0), l1 + Vector3(x, 0, 0), 0.07, 0.10, wood * 0.95, Vector3.BACK)
	for i in 30:
		var q := l0.lerp(l1, (i + 0.8) / 30.5)
		p.fine.tile(T.PLANK).rod(q - Vector3(0.05, 0, -0.03), q + Vector3(0.69, 0, 0.03), 0.026, 0.026, 4, wood)
	p.done()
	_solid(view, p.xf.origin, 2.6)


## A trail sign for the shortcut: an arrow painted across three planks.
static func arrow_sign(view: CourseView, s: float, u: float, turn: float) -> void:
	var p := view.prop(s, u, -turn * 0.4, int(s))
	var k := p.k
	var rng := p.rng
	var paint := SlopeKit.new()
	for i in 3:
		var y1 := 2.52 - i * 0.45
		var y0 := y1 - 0.43
		var l := -1.5 - rng.randf_range(0.0, 0.10)
		var r := 1.5 + rng.randf_range(0.0, 0.10)
		var skew := rng.randf_range(-0.012, 0.012)
		paint.uv_rect = Rect2(0, i / 3.0 + 0.01, 1, 0.313)
		paint.face(Vector3(l, y1 - skew, 0.1), Vector3(r, y1 + skew, 0.1), Vector3(r, y0 + skew, 0.1), Vector3(l, y0 - skew, 0.1), Color.WHITE)
		k.tile(T.PLANK).bar(Vector3(l, (y0 + y1) * 0.5 - skew, 0.055), Vector3(r, (y0 + y1) * 0.5 + skew, 0.055), 0.085, 0.42, Trackside.WOOD * rng.randf_range(0.75, 0.95))
		for x: float in [-1.1, 1.1]:
			p.fine.stud(Vector3(x, (y0 + y1) * 0.5, 0.105), Vector3.BACK, 0.032)
	view.place(paint, Materials.textured(Textures.get_tex("arrow"), 0.4), p.xf)
	k.ridge(Vector3(-1.55, 2.52, 0.05), Vector3(1.55, 2.52, 0.05), 0.075, 0.15, 6)
	for x: float in [-1.1, 1.1]:
		k.tile(T.BARK).tube([Vector3(x, p.snow_y(x, -0.06) - 0.6, -0.06), Vector3(x + 0.02, 1.4, -0.06), Vector3(x, 2.72, -0.06)], [0.10, 0.09, 0.08], 6, Trackside.WOOD * 0.9, T.GRAIN)
		Trackside._cap(k, Vector3(x, 2.72, -0.06), 0.09, 0.14)
		var stay := p.on_snow(x, -1.25, -0.15)
		k.tile(T.BARK).rod(stay, Vector3(x, 1.75, -0.12), 0.05, 0.045, 5, Trackside.WOOD * 0.8)
		p.mound(x, -0.06, 0.11, 0.26, 0.65, 7)
	p.fine.icicles(Vector3(-1.4, 1.18, 0.06), Vector3(1.4, 1.18, 0.06), 6, 0.28)
	p.done()
	_solid(view, p.xf.origin, 0.9)


## Early risers behind the fence, facing up the hill.
static func crowd(view: CourseView, from: float, to: float, side: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(from) * 3 + side
	var who := RandomNumberGenerator.new()
	who.seed = int(from) * 5 + side
	var last := -1
	var s := from
	while s < to:
		if rng.randf() < 0.8:
			var row := rng.randf_range(3.6, 6.4)
			var u := (CourseDef.key_at(view.course.width_keys, s) + row) * side
			var xf := view.frame(s, u)
			xf.basis = xf.basis * Basis(Vector3.UP, -0.6 * side + rng.randf_range(-0.25, 0.25))
			var tall := rng.randf_range(1.6, 1.95)
			rng.randi_range(0, 7)
			# Never the same person twice running.
			var n := who.randi_range(0, People.COUNT - 1)
			if n == last:
				n = (n + 5) % People.COUNT
			last = n
			People.stand(view, xf, n, tall / 1.80, row > 5.7)
			_solid(view, xf.origin, 0.3)
		s += rng.randf_range(1.0, 2.2)


## Felled trunks stacked beside the run, on bearers and between stakes.
static func log_pile(view: CourseView, s: float, u: float) -> void:
	var xf := view.frame(s, u)
	# Laid along the slope, so that it rests on the hill from end to end.
	var p := Prop.new(view, xf, int(s))
	var k := p.k
	var rng := p.rng
	var fall := (p.snow_y(0, 3.0) - p.snow_y(0, -3.0)) / 6.0
	var y := func(z: float) -> float: return p.snow_y(0, 0) + fall * z
	for z: float in [-2.2, 2.2]:
		k.tile(T.BARK).rod(Vector3(-1.75, y.call(z) + 0.02, z), Vector3(1.75, y.call(z) + 0.02, z), 0.15, 0.13, 6, Trackside.WOOD * 0.8, T.GRAIN)
	var base := 0.14
	var shelf: Array[Array] = []
	for row: Array in [[-1.08, -0.02, 1.06], [-0.54, 0.52], [-0.02]]:
		var up := base
		for x: float in row:
			var r := rng.randf_range(0.44, 0.56)
			var a := -3.2 + rng.randf_range(-0.35, 0.35)
			var b := 3.2 + rng.randf_range(-0.35, 0.35)
			var h := up + 0.52
			var pts := []
			for q in 7:
				var z := lerpf(a, b, q / 6.0)
				pts.append(Vector3(x + rng.randf_range(-0.03, 0.03), h + rng.randf_range(-0.015, 0.02) + y.call(z), z))
			var c := Color(1.12, 0.98, 0.86) * rng.randf_range(0.85, 1.1)
			k.tile(T.BARK).tube(pts, [r, r, r * 1.02, r * 0.98, r * 0.97, r * 0.95, r * 0.93], 9, c, T.GRAIN, rng.randf())
			# The stub of a limb here and there.
			if rng.randf() < 0.6:
				var q: Vector3 = pts[3] + Vector3(0, 0, rng.randf_range(-2.0, 2.0) )
				q.y = h + y.call(q.z)
				p.fine.tile(T.BARK).rod(q, q + Vector3(signf(x + 0.01) * (r + 0.10), 0.12, 0), 0.075, 0.055, 5, c, T.GRAIN)
			shelf.append([pts[0], pts[6], r])
		base += 0.90
	# Snow on the topmost, and on the shoulders of those below.
	for i in shelf.size():
		var one: Array = shelf[i]
		var off: float = [-0.24, 0.0, 0.24, -0.22, 0.22, 0.0][i]
		if i == 1:
			continue
		k.ridge((one[0] as Vector3) + Vector3(off, one[2] * 0.93, 0.05), (one[1] as Vector3) + Vector3(off, one[2] * 0.90, -0.05), 0.30 if i < 5 else 0.42, 0.20 if i < 5 else 0.32, 7)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.9, 1.9]:
			k.tile(T.BARK).rod(Vector3(1.66 * x, y.call(z) - 0.5, z), Vector3(1.74 * x, y.call(z) + 1.65, z), 0.075, 0.06, 5, Trackside.WOOD * 0.95, T.GRAIN)
	p.skirt(0, 0, 1.60, 3.2, 0.36, 1.0, 0.65, 1.6)
	p.done()
	for z: float in [-2.4, 0.0, 2.4]:
		_solid(view, xf * Vector3(0, 0, z), 1.6)
