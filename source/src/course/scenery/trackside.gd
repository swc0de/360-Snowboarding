class_name Trackside
extends RefCounted
## What stands along every piste: fences, edge poles, gates, flags, boards,
## boulders, ramps and the start hut. Where they stand and what is solid is
## CourseView's business; how they are made is here.

const T := SlopePaint.Tile
const WOOD := Color(1.0, 0.86, 0.72)


# --- Fences --------------------------------------------------------------------

## Four or so bays of a two-rail fence, through posts given in world space.
## Round posts, tapered rails lapped past each other at the posts.
static func fence(view: CourseView, posts: Array[Vector3], dice: int) -> void:
	var p := Prop.new(view, Transform3D(Basis.IDENTITY, posts[0]), dice)
	p.soil = 0.5
	p.fine_drift = true
	var rng := p.rng
	var k := p.fine
	for i in posts.size():
		var foot := posts[i] - posts[0]
		var way := (posts[mini(i + 1, posts.size() - 1)] - posts[maxi(i - 1, 0)]).normalized()
		var out := way.cross(Vector3.UP).normalized()
		if i < posts.size() - 1:
			var to := posts[i + 1] - posts[0]
			for r in 2:
				var y := 0.50 + r * 0.52
				var side := out * (0.11 if (i + r) % 2 else -0.11)
				var a := foot + side + Vector3.UP * (y + rng.randf_range(-0.05, 0.05)) - way * 0.28
				var b := to + side + Vector3.UP * (y + rng.randf_range(-0.05, 0.05)) + way * 0.28
				var thick := rng.randf_range(0.062, 0.080)
				var c := WOOD * rng.randf_range(0.95, 1.35)
				k.tile(T.BARK if rng.randf() < 0.7 else T.PLANK, 0, 0, 1, 0.7)
				if rng.randf() < 0.045:          # snapped: one end has dropped into the snow
					var snap := a.lerp(b, rng.randf_range(0.5, 0.66))
					var down := snap + side * rng.randf_range(1.0, 2.5)
					down.y = p.snow_y(down.x, down.z) + 0.02
					k.tube([a, down], [thick, thick * 0.85], 4, c, T.GRAIN)
					k.tube([b, b.lerp(snap, 0.45) + Vector3.DOWN * 0.10], [thick * 0.8, thick * 0.4], 4, c)
					p.far.tile(T.BARK).tube([a, down], [thick], 3, c)
					continue
				var sag := Vector3.DOWN * rng.randf_range(0.0, 0.07) + out * rng.randf_range(-0.04, 0.04)
				var ends := [thick, thick * 0.74] if (i + r) % 2 else [thick * 0.74, thick]
				k.tube([a, a.lerp(b, 0.5) + sag, b], [ends[0], thick * 0.9, ends[1]], 5, c, T.GRAIN)
				k.ridge(a + Vector3.UP * thick * 0.72, b + Vector3.UP * thick * 0.72, thick * 0.85, rng.randf_range(0.03, 0.085), 3)
				p.far.tile(T.BARK).tube([a, b], [thick * 1.1], 3, c)
		if i == 0 and dice % 100 > 0:
			continue                             # the last stretch put this post up already
		var lean := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)) * (0.16 if rng.randf() < 0.10 else 0.05)
		var tall := rng.randf_range(1.20, 1.42)
		var r0 := rng.randf_range(0.105, 0.135)
		var top := foot + Vector3.UP * tall + lean * tall
		var tint := WOOD * rng.randf_range(0.82, 1.12)
		k.tile(T.BARK)
		k.tube([foot + Vector3.DOWN * 0.5, foot + Vector3.UP * tall * 0.5 + lean * tall * 0.4, top], [r0 * 1.08, r0, r0 * 0.9], 6, tint, T.GRAIN, rng.randf())
		_cap(k, top, r0 * 1.05, rng.randf_range(0.07, 0.15))
		p.far.tile(T.BARK).tube([foot + Vector3.DOWN * 0.4, top + Vector3.UP * 0.04], [r0], 3, tint)
		p.mound(foot.x, foot.z, r0, rng.randf_range(0.08, 0.20), 0.42, 5, 1.0, 0.5)
	p.done()


## A little hat of snow on top of a post.
static func _cap(k: SlopeKit, at: Vector3, r: float, high: float, sides := 6) -> void:
	k.tile(T.SNOW)
	var hub := k.vert(at + Vector3.UP * high, Color.WHITE, Vector2(0.5, 0.5))
	for i in sides:
		var a := TAU * i / sides
		var d := Vector3(cos(a), 0, sin(a))
		k.vert(at + d * r * 0.86 + Vector3.UP * high * 0.7, Color.WHITE, Vector2(0.5 + 0.3 * cos(a), 0.5 + 0.3 * sin(a)))
		k.vert(at + d * r * 1.12 - Vector3.UP * 0.015, SlopeKit.grey(0.80), Vector2(0.5 + 0.5 * cos(a), 0.5 + 0.5 * sin(a)))
	for i in sides:
		var a := hub + 1 + i * 2
		var b := hub + 1 + ((i + 1) % sides) * 2
		k.tri(hub, a, b)
		k.tri(a, a + 1, b + 1)
		k.tri(a, b + 1, b)


# --- Poles, gates, flags, boards -------------------------------------------------

## An edge pole: painted bamboo with a rounded tip and bands of tape.
static func pole_kit(col: Color) -> SlopeKit:
	var k := SlopeKit.new()
	var bands := [[1.72, 0.030, col * 1.1], [1.68, 0.066, col * 1.1], [1.02, 0.068, col], [1.01, 0.072, Color(1.15, 1.15, 1.15)], [0.60, 0.072, Color(1.0, 1.0, 1.0)], [0.59, 0.068, col], [0.12, 0.07, col * 0.8], [-0.4, 0.07, col * 0.55]]
	var rings := []
	for b: Array in bands:
		rings.append([Vector3.UP * (b[0] as float), b[1], b[1], b[2]])
	k.uv_rect = Rect2(0.5, 0.5, 0, 0)
	k.loft(rings, 5, true, false)
	return k


## The banner over the piste: two lattice towers with crash pads round their
## feet, weighted, guyed, and joined by a beam that the banner is laced to.
static func gate(view: CourseView, s: float, half: float, tex: Texture2D) -> void:
	var p := view.prop(s, 0.0, 0.0, int(s))
	var k := p.k
	var steel := Color(1.02, 1.05, 1.12)
	const TOP := 7.35
	var pads := view.stock("stripes", p.xf.origin)
	for side: float in [-1.0, 1.0]:
		var x := half * side
		var foot := p.snow_y(x, 0.0)
		k.tile(T.STEEL)
		k.truss(Vector3(x, foot - 0.4, 0), Vector3(x, TOP + 0.35, 0), 0.62, 0.62, 9, 0.042, steel)
		# Pads: a mattress strapped to each side of the foot, bulging.
		var pad := SlopeKit.new(int(s))
		for q in 4:
			var b := Basis(Vector3.UP, q * PI * 0.5)
			var at := Vector3(x, 0, 0)
			var low := foot - 0.35
			for row in 3:
				var y0 := low + row * 0.95
				var y1 := y0 + 0.95
				var w := 0.43
				pad.uv_rect = Rect2(0, row, 1.0, 1.0)
				var v := MeshKit.new()
				v.uv_rect = pad.uv_rect
				v.sheet(at + b * Vector3(-w, y1, w), b * Vector3(w * 2.0, 0, 0), Vector3(0, y0 - y1, 0), 2, 2, SlopeKit.grey(1.0 - 0.12 * (2 - row)))
				for i in v.verts.size():
					var puff := 0.09 if i == 4 else (0.05 if i % 2 == 1 else 0.0)
					v.verts[i] += b * Vector3(0, 0, puff)
				pad.append(v)
		pad.uv_rect = Rect2(0.1, 0.1, 0.02, 0.02)
		pad.face(Vector3(x - 0.43, foot + 2.5, -0.43), Vector3(x + 0.43, foot + 2.5, -0.43), Vector3(x + 0.43, foot + 2.5, 0.43), Vector3(x - 0.43, foot + 2.5, 0.43), SlopeKit.grey(0.9))
		pads.append(pad, p.xf)
		p.k.blanket(Vector3(x - 0.46, foot + 2.5, -0.46), Vector3(0.92, 0, 0), Vector3(0, 0, 0.92), 0.12, 1, 1, 0.04)
		# Concrete weights on the outriggers, and ropes out to stakes.
		for z: float in [-1.0, 1.0]:
			var w := p.on_snow(x + 0.55 * side, z * 1.05)
			k.tile(T.STEEL).bar(Vector3(x, w.y + 0.30, 0), w + Vector3(0, 0.30, 0), 0.08, 0.08, steel * 0.9)
			k.tile(T.CONCRETE).crate(w + Vector3.UP * 0.16, Vector3(0.62, 0.52, 0.62), Color(1.15, 1.15, 1.15))
			k.blanket(w + Vector3(-0.31, 0.42, -0.31), Vector3(0.62, 0, 0), Vector3(0, 0, 0.62), 0.10, 1, 1, 0.03)
			p.skirt(w.x, w.z, 0.31, 0.31, 0.12, 0.5, 0.4)
			var peg := p.on_snow(x + 3.1 * side, z * 3.0)
			p.fine.tile(T.PAINT).rod(peg + Vector3.DOWN * 0.3, peg + Vector3(0.12 * side, 0.42, 0), 0.035, 0.035, 4, Color(1.3, 0.5, 0.1))
			k.tile(T.ROPE).rod(peg + Vector3(0.05 * side, 0.30, 0), Vector3(x, TOP - 0.3, 0), 0.016, 0.016, 3, Color(1.1, 1.0, 0.9))
			p.fine.tile(T.CLOTH).leaf(peg.lerp(Vector3(x, TOP, 0), 0.22), peg.lerp(Vector3(x, TOP, 0), 0.26), peg.lerp(Vector3(x, TOP, 0), 0.26) + Vector3(0, -0.34, 0.04), peg.lerp(Vector3(x, TOP, 0), 0.22) + Vector3(0, -0.34, 0.04), 1, 1, Color(1.4, 0.55, 0.1))
		p.skirt(x, 0.0, 0.5, 0.5, 0.28, 0.8, 0.6)
	k.tile(T.STEEL)
	k.truss(Vector3(-half, TOP, 0), Vector3(half, TOP, 0), 0.5, 0.5, int(half * 1.1), 0.034, steel, Vector3.UP)
	k.ridge(Vector3(-half - 0.2, TOP + 0.27, 0), Vector3(half + 0.2, TOP + 0.27, 0), 0.27, 0.16, int(half))
	p.fine.icicles(Vector3(-half, TOP - 0.25, -0.24), Vector3(half, TOP - 0.25, -0.24), int(half * 1.6), 0.34)
	# The cloth, on the uphill side and the downhill side: it sags between its ties and bellies a little.
	var cloth := SlopeKit.new(3)
	const N := 18
	for face: float in [1.0, -1.0]:
		var first := cloth.verts.size()
		for j in 4:
			for i in N + 1:
				var u := float(i) / N
				var tie := absf(sin(u * PI * 6.0))
				var y := lerpf(7.18, 4.62, j / 3.0) - (0.09 * tie if j == 0 else 0.0) + (0.07 * tie if j == 3 else 0.0) - 0.10 * sin(u * PI) * (j / 3.0)
				var z := (0.36 + 0.10 * sin(u * PI * 3.0 + j * 0.9) * sin(j * PI / 3.0 + 0.4)) * face
				cloth.vert(Vector3(lerpf(-half + 0.36, half - 0.36, u) * face, y, z), SlopeKit.grey(1.0 - 0.10 * tie * (1.0 if j == 0 or j == 3 else 0.3)), Vector2(u, lerpf(0.0, 1.0, j / 3.0)))
		for j in 3:
			for i in N:
				var q := first + j * (N + 1) + i
				cloth.tri(q, q + 1, q + N + 2)
				cloth.tri(q, q + N + 2, q + N + 1)
	view.place(cloth, Materials.textured(tex, 0.45), p.xf)
	# Lashings between banner and beam.
	for i in 7:
		var x := lerpf(-half + 0.45, half - 0.45, i / 6.0)
		for z: float in [0.36, -0.36]:
			p.fine.tile(T.ROPE).rod(Vector3(x, 7.14, z), Vector3(x, TOP + 0.1, z * 0.66), 0.018, 0.018, 3)
	p.done()


## A tall flag at the edge of the piste where split times are taken.
static func split_flag(view: CourseView, s: float, side: float) -> void:
	var u := (CourseDef.key_at(view.course.width_keys, s) + 0.6) * side
	var p := view.prop(s, u, 0.0, int(s) + int(side))
	p.fine_drift = true
	# A springy pole, bent over at the top by the pull of the cloth.
	var pts := []
	for i in 6:
		var t := i / 5.0
		pts.append(Vector3(-0.95 * side * pow(t, 3.2), lerpf(-0.4, 4.45, t) - 0.18 * pow(t, 5.0), 0))
	p.k.tile(T.PAINT).tube(pts, [0.05, 0.048, 0.042, 0.034, 0.026, 0.016], 5, Color(0.85, 0.87, 0.92))
	var cloth := SlopeKit.new(5)
	const N := 7
	for face: float in [1.0, -1.0]:
		var first := cloth.verts.size()
		for j in N + 1:
			var t := float(j) / N
			var y := lerpf(4.20, 1.15, t)
			var pole := -0.95 * side * pow((y + 0.4) / 4.85, 3.2)
			for i in 4:
				var w := i / 3.0
				var x := pole - side * w * lerpf(0.42, 1.10, smoothstep(0.0, 0.25, t)) * (1.0 - 0.16 * t)
				var z := 0.13 * sin(w * 4.2 + t * 5.0) * w + 0.02 * face
				var v := cloth.vert(Vector3(x, y + 0.10 * w * sin(t * 3.0), z), SlopeKit.grey(0.94 + 0.22 * cos(w * 4.2 + t * 5.0)), Vector2(w, t * 3.0))
				cloth.fixed[v] = Vector3(-0.35 * cos(w * 4.2 + t * 5.0) * side, 0.1, face).normalized()
		for j in N:
			for i in 3:
				var q := first + j * 4 + i
				if (face > 0.0) == (side < 0.0):
					cloth.tri(q, q + 1, q + 5)
					cloth.tri(q, q + 5, q + 4)
				else:
					cloth.tri(q, q + 5, q + 1)
					cloth.tri(q, q + 4, q + 5)
	view.stock("stripes", p.xf.origin).append(cloth, p.xf)
	p.mound(0, 0, 0.09, 0.22, 0.5, 6)
	p.done()


## A sponsor's board on a timber frame with back stays. `xf` is where it stands.
static func board(view: CourseView, xf: Transform3D, tex: ShaderMaterial, dice: int) -> void:
	var p := Prop.new(view, xf, dice)
	var k := p.k
	var rng := p.rng
	var front := SlopeKit.new()
	# Bowed a little by wind and wet.
	for i in 5:
		var x0 := -2.6 + i * 1.04
		var bow := func(x: float) -> float: return 0.05 * sin((x + 2.6) / 5.2 * PI)
		front.uv_rect = Rect2(i / 5.0, 0, 0.2, 1)
		front.face(Vector3(x0, 1.75, 0.02 + bow.call(x0)), Vector3(x0 + 1.04, 1.75, 0.02 + bow.call(x0 + 1.04)), Vector3(x0 + 1.04, 0.35, 0.02 + bow.call(x0 + 1.04)), Vector3(x0, 0.35, 0.02 + bow.call(x0)), Color.WHITE)
	view.place(front, tex, xf)
	k.tile(T.PLANK)
	for i in 3:
		var y := 0.58 + i * 0.47
		k.plate(Vector3(2.6, y + 0.23, -0.02), Vector3(-2.6, y + 0.23, -0.02), Vector3(-2.6, y - 0.23, -0.02), Vector3(2.6, y - 0.23, -0.02), 2, 1, WOOD * rng.randf_range(0.8, 1.05))
	for y: float in [1.79, 0.31]:
		k.bar(Vector3(-2.68, y, 0.0), Vector3(2.68, y, 0.0), 0.16, 0.09, WOOD * 0.95)
	for x: float in [-2.64, 2.64]:
		k.bar(Vector3(x, 0.31, 0.0), Vector3(x, 1.79, 0.0), 0.09, 0.16, WOOD * 0.9, Vector3.BACK)
	for x: float in [-2.0, 2.0]:
		var foot := p.snow_y(x, -0.12)
		k.tile(T.PLANK).bar(Vector3(x, minf(foot, 0.0) - 0.5, -0.12), Vector3(x, 1.98, -0.12), 0.14, 0.14, WOOD * 0.9, Vector3.BACK)
		var stay := p.on_snow(x + 0.1, -1.35, -0.2)
		k.bar(stay, Vector3(x, 1.45, -0.19), 0.09, 0.09, WOOD * 0.8)
		p.fine.stud(Vector3(x, 1.42, 0.075), Vector3.BACK, 0.035)
		p.fine.stud(Vector3(x, 0.62, 0.075), Vector3.BACK, 0.035)
		_cap(p.fine, Vector3(x, 1.98, -0.12), 0.10, 0.12, 4)
		p.mound(x, -0.1, 0.12, 0.22, 0.6, 6)
		p.mound(stay.x, stay.z, 0.07, 0.10, 0.4, 5)
	k.ridge(Vector3(-2.66, 1.83, 0.0), Vector3(2.66, 1.83, 0.0), 0.11, 0.13, 7)
	p.fine.icicles(Vector3(-2.5, 0.27, 0.05), Vector3(2.5, 0.27, 0.05), 6, 0.22)
	p.done()


# --- Boulders ------------------------------------------------------------------

static var _stones: Array[SlopeKit] = []


## Six boulders to choose from, each about 1 m across to either side.
static func _boulders() -> void:
	if _stones.size():
		return
	for i in 6:
		var k := SlopeKit.new(700 + i * 13)
		var size: Vector3 = [Vector3(1.0, 1.05, 0.95), Vector3(1.08, 0.72, 0.9), Vector3(0.85, 1.35, 0.8), Vector3(1.05, 0.85, 1.0), Vector3(0.95, 1.1, 0.75), Vector3(1.0, 0.65, 1.05)][i]
		k.stone(Vector3(0, 0.08, 0), size, 7 + i % 3, [0.55, 0.8, 0.3, 0.7, 0.45, 0.85][i], T.MOSS, Color(0.86, 0.84, 0.84), -0.5)
		if i in [1, 3, 4]:           # with a piece that has split off
			k.stone(Vector3(0.95, 0.0, 0.42), size * 0.42, 6, 1.0, T.MOSS, Color(0.95, 0.93, 0.92), -0.5)
		_stones.append(k)


static func boulder(view: CourseView, xf: Transform3D, big: float) -> void:
	_boulders()
	var dice := absi(int(xf.origin.x * 7.0) + int(xf.origin.z * 13.0))
	var p := Prop.new(view, Transform3D(xf.basis.orthonormalized(), xf.origin), dice)
	p.soil = 0.7 * big
	p.k.append(_stones[dice % _stones.size()], Transform3D(Basis.from_scale(Vector3(big * 1.15, big, big)), Vector3.ZERO))
	p.mound(0, 0, 0.92 * big, 0.30 * big, 0.9 * big, 9, 0.9, 0.6)
	p.done()


# --- Ramps ---------------------------------------------------------------------

## A kicker: packed snow held in by boards. The skin follows the surface the
## physics uses, exactly; the timber is on its flanks and its back.
static func ramp(view: CourseView, r: Ramp) -> void:
	var field := view.field
	var side := Vector2(-r.dir.y, r.dir.x)
	var origin := Vector3(r.origin.x, field.height(r.origin.x, r.origin.y), r.origin.y)
	var p := Prop.new(view, Transform3D(Basis.IDENTITY, origin), int(r.center_s) + int(r.offset_u) * 7)
	p.tone = Color.WHITE
	var rng := p.rng
	var top := SlopeKit.new()
	var g := GroundSample.new()
	var at := func(t: float, w: float) -> Vector3:
		var q := r.origin + r.dir * t + side * w
		field.sample(q.x, q.y, g)
		return Vector3(q.x, g.height, q.y)
	const ROWS := 11
	var along: Array[float] = []
	for i in ROWS:
		along.append(r.length * i / ROWS)
	along.append(r.length - 0.001)
	var hw := r.half_width * 0.999
	var across: Array[float] = [-hw, -hw * 0.6, -hw * 0.2, hw * 0.2, hw * 0.6, hw]
	var cols := across.size()
	for t in along:
		for w in across:
			var q: Vector3 = at.call(t, w)
			var edge := 1.0 - 0.10 * smoothstep(0.7, 1.0, absf(w) / hw)
			top.vert(q + Vector3.UP * 0.025, view.light_at(q.x, q.z, g.normal) * edge, Vector2(0.5 + w / r.half_width * 0.5, 0.995 - 0.99 * t / r.length))
	for j in along.size() - 1:
		for i in cols - 1:
			var a := j * cols + i
			top.tri(a, a + cols, a + cols + 1)
			top.tri(a, a + cols + 1, a + 1)
	view.place(top, Materials.textured(Textures.get_tex("ramp")), Transform3D.IDENTITY)
	# Flank boards, laid level one above another and cut off along the top edge.
	var k := p.k
	const DEEP := 0.42
	for way: float in [-1.0, 1.0]:
		for i in ROWS:
			var t0 := along[i]
			var t1 := along[i + 1]
			var u0: Vector3 = at.call(t0, hw * way)
			var u1: Vector3 = at.call(t1, hw * way)
			var f0: Vector3 = at.call(t0, (r.half_width + Ramp.SIDE) * way)
			var f1: Vector3 = at.call(t1, (r.half_width + Ramp.SIDE) * way)
			var h0 := u0.y - f0.y
			var h1 := u1.y - f1.y
			var high := maxf(h0, h1)
			var n := ceili(high / DEEP)
			for b in n:
				var lo := b * DEEP
				var hi := lo + DEEP * 0.94
				var c := WOOD * (0.62 + 0.35 * fposmod(sin(b * 7.3 + floorf(i / 4.0) * 3.1) * 43.7, 1.0)) * lerpf(0.90, 1.12, minf((lo + 0.2) / 1.2, 1.0))
				var on := func(foot: Vector3, lip: Vector3, h: float, y: float) -> Vector3:
					return foot.lerp(lip, clampf(y / maxf(h, 0.001), 0.0, 1.0)) - origin + Vector3(side.x, 0.35, side.y) * way * 0.03
				if minf(h0, h1) < lo and high - lo < 0.05:
					continue
				var a: Vector3 = on.call(f0, u0, h0, hi)
				var d: Vector3 = on.call(f0, u0, h0, lo)
				var e: Vector3 = on.call(f1, u1, h1, hi)
				var f: Vector3 = on.call(f1, u1, h1, lo)
				k.tile(T.PLANK, 0.0, fposmod(b * 0.37, 0.6), 1.0, fposmod(b * 0.37, 0.6) + 0.4)
				k.uv_rect.position.x += k.uv_rect.size.x * 0.25 * (i % 4)
				k.uv_rect.size.x *= 0.25
				if way < 0.0:
					k.face(e, a, d, f, c)
				else:
					k.face(a, e, f, d, c)
			# Posts outside, bolted through.
			if i % 2 == 1 and h1 > 0.35:
				var lip := u1 - origin
				var foot := f1 - origin
				var out := Vector3(side.x, 0, side.y) * way * 0.10
				k.tile(T.PLANK).bar(foot + out + Vector3.DOWN * 0.4, lip + out + Vector3.UP * 0.02, 0.13, 0.13, WOOD * 0.78, Vector3(r.dir.x, 0, r.dir.y))
				var bolt := foot.lerp(lip, 0.72) + out * 1.8
				p.fine.stud(bolt, Vector3(side.x, 0.3, side.y).normalized() * way, 0.05)
				p.fine.stud(foot.lerp(lip, 0.35) + out * 1.8, Vector3(side.x, 0.3, side.y).normalized() * way, 0.05)
		# The coping along the top edge.
		for i in range(2, ROWS):
			var a: Vector3 = at.call(along[i], hw * way) - origin
			var b: Vector3 = at.call(along[i + 1], hw * way) - origin
			k.tile(T.PLANK).bar(a, b, 0.15, 0.11, WOOD * 0.95)
	# The back: boards between uprights, with raking struts, and the lip on top.
	var beyond := Vector3(r.dir.x, 0, r.dir.y)
	var l: Vector3 = at.call(along[-1], -hw)
	var rr: Vector3 = at.call(along[-1], hw)
	l -= origin
	rr -= origin
	var down := func(q: Vector3, far: float) -> Vector3:
		var w := q + beyond * far
		return Vector3(w.x, field.height(w.x + origin.x, w.z + origin.z) - origin.y, w.z)
	var bl: Vector3 = down.call(l, 0.05)
	var br: Vector3 = down.call(rr, 0.05)
	var hl := l.y - bl.y
	var hr := rr.y - br.y
	for b in ceili(maxf(hl, hr) / DEEP):
		var lo := b * DEEP
		var hi := lo + DEEP * 0.94
		var c := WOOD * rng.randf_range(0.42, 0.66)
		k.tile(T.PLANK)
		k.plate(rr.lerp(br, 1.0 - minf(hi / hr, 1.0)) + beyond * 0.05, l.lerp(bl, 1.0 - minf(hi / hl, 1.0)) + beyond * 0.05,
			l.lerp(bl, 1.0 - minf(lo / hl, 1.0)) + beyond * 0.05, rr.lerp(br, 1.0 - minf(lo / hr, 1.0)) + beyond * 0.05, 4, 1, c)
	# The triangles under the flanks, closed off with snow.
	for way: float in [-1.0, 1.0]:
		var lip := rr if way > 0.0 else l
		var out: Vector3 = at.call(along[-1], (r.half_width + Ramp.SIDE) * way)
		out -= origin
		k.tile(T.PLANK, 0, 0, 0.5, 1)
		var q := k.vert(lip + beyond * 0.04, WOOD * 0.6, Vector2(0, 0))
		k.vert(out + beyond * 0.04 + Vector3.DOWN * 0.1, WOOD * 0.45, Vector2(1, 1))
		k.vert((br if way > 0.0 else bl) + Vector3.DOWN * 0.1, WOOD * 0.4, Vector2(0, 1))
		if way > 0.0:
			k.tri(q, q + 2, q + 1)
		else:
			k.tri(q, q + 1, q + 2)
	for way: float in [-1.0, 1.0]:        # the raked corner posts
		var foot: Vector3 = at.call(along[-1], (r.half_width + Ramp.SIDE) * way)
		k.tile(T.PLANK).bar(foot - origin + Vector3.DOWN * 0.2 + beyond * 0.03, (rr if way > 0.0 else l) + beyond * 0.03, 0.16, 0.16, WOOD * 0.74, beyond)
	var posts := maxi(roundi(r.half_width * 2.0 / 2.4), 2)
	for i in posts + 1:
		var x := float(i) / posts
		var head := l.lerp(rr, x) + beyond * 0.13
		var foot: Vector3 = down.call(l.lerp(rr, x), 0.13)
		k.tile(T.PLANK).bar(foot + Vector3.DOWN * 0.3, head + Vector3.DOWN * 0.04, 0.14, 0.14, WOOD * 0.72, beyond)
		if head.y - foot.y > 1.2:
			var strut: Vector3 = down.call(l.lerp(rr, x), 0.13 + (head.y - foot.y) * 0.42)
			k.bar(strut + Vector3.DOWN * 0.2, foot.lerp(head, 0.70), 0.10, 0.10, WOOD * 0.62)
	k.tile(T.PAINT).bar(l + beyond * 0.09, rr + beyond * 0.09, 0.22, 0.20, Color(1.35, 0.50, 0.10), Vector3.UP, 3, 1.2)
	p.fine.icicles(l + beyond * 0.17 + Vector3.DOWN * 0.08, rr + beyond * 0.17 + Vector3.DOWN * 0.08, int(r.half_width * 3.0), 0.5)
	p.done()


# --- The start hut ----------------------------------------------------------------

## A log cabin: round logs notched over each other at the corners, on a footing
## of field stones, under a roof that carries a winter's snow.
static func hut(view: CourseView, xf: Transform3D) -> void:
	var p := Prop.new(view, xf, 11)
	var k := p.k
	var rng := p.rng
	const HX := 2.75
	const HZ := 3.7
	const R := 0.17
	const ROWS := 11
	var low := p.span_y(HX + 0.3, HZ + 0.3)
	# On a steep bank it is dug in at the back, so that the door stays near the snow.
	var floor_y := minf(maxf(low.y + 0.25, 0.45), p.snow_y(HX + 0.9, -1.35) + 1.4)
	# Footing: courses of rough stone, down to below the lowest corner.
	k.tile(T.STONE)
	for i in 4:
		var c := [Vector2(-HX, -HZ), Vector2(HX, -HZ), Vector2(HX, HZ), Vector2(-HX, HZ)]
		var a: Vector2 = c[i]
		var b: Vector2 = c[(i + 1) % 4]
		var n := 7 if i % 2 else 5
		for j in n:
			var q := a.lerp(b, (j + 0.5) / n)
			var way := (b - a).normalized()
			var ground := p.snow_y(q.x, q.y)
			var y := floor_y
			while y > ground - 0.35:
				var deep := rng.randf_range(0.34, 0.52)
				k.tile(T.STONE if rng.randf() < 0.6 else T.MOSS, rng.randf() * 0.4, rng.randf() * 0.4, 1, 1)
				k.crate(Vector3(q.x, y - deep * 0.5, q.y), Vector3(a.distance_to(b) / n * rng.randf_range(0.93, 1.05), deep, 0.52 + rng.randf_range(0.0, 0.12)), SlopeKit.grey(rng.randf_range(0.82, 1.15)), Basis(Vector3.UP, atan2(-way.y, way.x)), 9.0)
				y -= deep
	# Walls. Openings: the door and a window look at the piste (+X), a window at each end.
	var openings := {
		0: [Vector3(-1.35, 0.0, 0.52), Vector3(1.45, 0.85, 0.62)],     # +X wall: (centre along z, sill, half width)
		1: [Vector3(1.0, 0.85, 0.55)],                                     # -X
		2: [Vector3(0.0, 0.85, 0.62)],                                     # +Z
		3: [Vector3(0.0, 0.85, 0.62)],                                     # -Z
	}
	for wall in 4:
		var long := HZ if wall < 2 else HX
		var out := [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD][wall] as Vector3
		var along := Vector3.BACK if wall < 2 else Vector3.RIGHT
		var face := out * (HX if wall < 2 else HZ)
		for row in ROWS:
			var y := floor_y + R + row * R * 1.86 + (0.0 if wall < 2 else R * 0.93)
			var cuts := [-long - 0.42 - rng.randf_range(0.0, 0.12)]
			for o: Vector3 in openings[wall]:
				if y > floor_y + o.y and y < floor_y + (2.02 if o.y < 0.1 else 1.92):
					cuts.append_array([o.x - o.z, o.x + o.z])
			cuts.append(long + 0.42 + rng.randf_range(0.0, 0.12))
			var c := Color(1.28, 0.98, 0.74) * rng.randf_range(0.80, 1.08)
			for i in range(0, cuts.size(), 2):
				k.tile(T.BARK if rng.randf() < 0.45 else T.PLANK)
				k.rod(face + along * (cuts[i] as float) + Vector3.UP * y, face + along * (cuts[i + 1] as float) + Vector3.UP * y, R * rng.randf_range(0.97, 1.05), R * rng.randf_range(0.93, 1.0), 6, c, T.GRAIN)
		# Dark, behind the logs, so no daylight shows between them.
		k.tile(T.TREAD, 0.1, 0.45, 0.2, 0.5)
		var q := face - out * 0.17
		var wide := along * long
		if wall in [0, 3]:
			wide = -wide
		k.face(q - wide + Vector3.UP * (floor_y + 3.6), q + wide + Vector3.UP * (floor_y + 3.6), q + wide + Vector3.UP * floor_y, q - wide + Vector3.UP * floor_y, SlopeKit.grey(0.5))
		for o: Vector3 in openings[wall]:
			var mid := face + along * o.x + Vector3.UP * floor_y
			var right := along * (-1.0 if wall in [0, 3] else 1.0)
			if o.y < 0.1:
				_door(k, p.fine, mid, right, out, o.z)
			else:
				window(k, p.fine, mid + Vector3.UP * (o.y + 0.53), right, out, o.z, 0.52, true)
	var eave := floor_y + ROWS * R * 1.86 + 0.22
	const RISE := 2.0
	const OVER := 0.75
	# Gables: boards standing on end.
	for z: float in [HZ, -HZ]:
		var n := 11
		for i in n:
			var x0 := lerpf(-HX - 0.1, HX + 0.1, float(i) / n)
			var x1 := lerpf(-HX - 0.1, HX + 0.1, float(i + 1) / n) - 0.02
			var h0 := RISE * (1.0 - absf(x0) / (HX + 0.1))
			var h1 := RISE * (1.0 - absf(x1) / (HX + 0.1))
			var zz := z + 0.10 * signf(z)
			var c := WOOD * rng.randf_range(0.70, 1.0)
			k.tile(T.PLANK, 0, 0.2, 1, 0.6)
			var pts := [Vector3(x0, eave + h0, zz), Vector3(x1, eave + h1, zz), Vector3(x1, eave - 0.3, zz), Vector3(x0, eave - 0.3, zz)]
			var base := k.verts.size()
			for j in 4:
				k.vert(pts[j], c * (0.7 if j < 2 else 1.0), [Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Vector2(0, 0)][j])
			if z > 0.0:
				k.tri(base, base + 1, base + 2)
				k.tri(base, base + 2, base + 3)
			else:
				k.tri(base, base + 2, base + 1)
				k.tri(base, base + 3, base + 2)
	roof(p, Vector3(0, eave, 0), HX + 0.12, HZ + 0.15, RISE, OVER, 0.55, 9)
	# Chimney of stones, with a cap and a skirt of melted-back snow.
	var c0 := Vector3(1.15, 0, -1.9)
	var y := eave + 0.5
	while y < eave + RISE + 1.25:
		var deep := rng.randf_range(0.26, 0.40)
		k.tile(T.STONE, rng.randf() * 0.3, rng.randf() * 0.3, 1, 1)
		k.crate(c0 + Vector3.UP * (y + deep * 0.5), Vector3(rng.randf_range(0.84, 0.98), deep, rng.randf_range(0.84, 0.98)), SlopeKit.grey(rng.randf_range(0.70, 1.05)), Basis.IDENTITY, 9.0, 0)
		y += deep
	k.tile(T.STONE).crate(c0 + Vector3.UP * (y + 0.06), Vector3(1.16, 0.13, 1.16), SlopeKit.grey(0.95))
	k.tile(T.STONE).crate(c0 + Vector3.UP * (y + 0.24), Vector3(0.55, 0.26, 0.55), SlopeKit.grey(0.35))
	k.blanket(c0 + Vector3(-0.58, y + 0.12, -0.58), Vector3(0.34, 0, 0), Vector3(0, 0, 1.16), 0.16, 1, 2, 0.04)
	# Steps up to the door, a porch post either side, wood stacked under the eaves.
	var steps := ceili((floor_y - p.snow_y(HX + 0.9, -1.35)) / 0.2)
	for i in steps:
		var top := floor_y - 0.05 - i * 0.2
		k.tile(T.PLANK).crate(Vector3(HX + 0.42 + i * 0.30, top - 0.05, -1.35), Vector3(0.32, 0.09, 1.3), WOOD * 0.9)
		k.crate(Vector3(HX + 0.42 + i * 0.30, top - 0.6, -1.35), Vector3(0.10, 1.0, 1.1), WOOD * 0.5)
		p.fine.blanket(Vector3(HX + 0.28 + i * 0.30, top, -1.98 if i % 2 else -1.1), Vector3(0.28, 0, 0), Vector3(0, 0, 0.42), 0.06, 1, 1, 0.02)
	wood_stack(p.fine, Vector3(-HX - 0.55, p.snow_y(-HX - 0.5, -0.6) + 0.1, -2.3), Vector3.BACK, 2.6, 1.25, 0.42)
	p.skirt(0, 0, HX + 0.26, HZ + 0.26, 0.55, 1.6, 0.7, 1.4)
	p.done()


## A plank door in a frame, with hinges, latch and a small pane.
static func _door(k: SlopeKit, fine: SlopeKit, mid: Vector3, right: Vector3, out: Vector3, half: float, tint := Color(0.62, 0.80, 0.70)) -> void:
	const H := 1.98
	k.tile(T.PLANK)
	var at := mid - out * 0.10
	for i in 4:
		var a := -right * half + right * half * 2.0 * i / 4.0
		var b := a + right * (half * 0.5 - 0.02)
		k.tile(T.PLANK, 0, 0.1 + 0.15 * i, 1, 0.4 + 0.15 * i)
		var first := k.verts.size()
		for q: Vector3 in [at + a + Vector3.UP * H, at + b + Vector3.UP * H, at + b, at + a]:
			k.vert(q, tint * (0.86 + 0.09 * (i % 3)), [Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Vector2(0, 0)][k.verts.size() - first])
		k.tri(first, first + 1, first + 2)
		k.tri(first, first + 2, first + 3)
	for x: float in [-1.0, 1.0]:
		k.tile(T.PLANK).bar(mid + right * (half + 0.05) * x - Vector3.UP * 0.05, mid + right * (half + 0.05) * x + Vector3.UP * (H + 0.06), 0.15, 0.34, WOOD * 0.85, out)
	k.bar(mid - right * (half + 0.2) + Vector3.UP * (H + 0.08), mid + right * (half + 0.2) + Vector3.UP * (H + 0.08), 0.36, 0.17, WOOD * 0.9)
	fine.ridge(mid - right * (half + 0.2) + Vector3.UP * (H + 0.17) + out * 0.08, mid + right * (half + 0.2) + Vector3.UP * (H + 0.17) + out * 0.08, 0.12, 0.09, 3)
	for y: float in [0.35, 1.55]:
		fine.tile(T.STEEL).bar(at - right * (half - 0.04) + out * 0.02 + Vector3.UP * y, at + right * half * 0.3 + out * 0.02 + Vector3.UP * y, 0.03, 0.07, SlopeKit.grey(0.35))
	fine.rod(at + right * half * 0.72 + Vector3.UP * 0.92 + out * 0.04, at + right * half * 0.72 + Vector3.UP * 1.12 + out * 0.04, 0.025, 0.025, 4, SlopeKit.grey(0.5))
	k.tile(T.LIGHT, 0.4, 0.4, 0.6, 0.6)
	var w := mid - out * 0.085 + Vector3.UP * 1.62
	k.face(w - right * 0.2 + Vector3.UP * 0.15, w + right * 0.2 + Vector3.UP * 0.15, w + right * 0.2 - Vector3.UP * 0.15, w - right * 0.2 - Vector3.UP * 0.15, Color(1.0, 0.70, 0.32))


## A window set back in the wall: panes, a cross of glazing bars, a frame and a
## sill with snow on it. `mid` is the middle of the opening at the wall's face.
static func window(k: SlopeKit, fine: SlopeKit, mid: Vector3, right: Vector3, out: Vector3, hw: float, hh: float, lit: bool, tint := Color(1.0, 0.86, 0.72), shutters := Color.TRANSPARENT) -> void:
	var up := Vector3.UP
	var back := mid - out * 0.09
	if lit:
		# Brighter low down where the lamp is, and curtains at the sides.
		k.tile(T.LIGHT, 0.4, 0.4, 0.6, 0.6)
		var first := k.verts.size()
		for q: Array in [[-1, 1, 0.80], [1, 1, 0.80], [1, -1, 1.0], [-1, -1, 1.0]]:
			k.vert(back + right * hw * q[0] + up * hh * q[1], Color(1.0, 0.72, 0.34) * (q[2] as float))
		k.tri(first, first + 1, first + 2)
		k.tri(first, first + 2, first + 3)
		for x: float in [-1.0, 1.0]:
			var a := back + out * 0.012 + right * hw * x
			var b := a - right * hw * 0.32 * x
			if x < 0.0:
				fine.tile(T.LIGHT, 0.4, 0.4, 0.6, 0.6).face(a + up * hh, b + up * hh, b.lerp(a, 0.4) - up * hh, a - up * hh, Color(0.80, 0.36, 0.16))
			else:
				fine.tile(T.LIGHT, 0.4, 0.4, 0.6, 0.6).face(b + up * hh, a + up * hh, a - up * hh, b.lerp(a, 0.4) - up * hh, Color(0.80, 0.36, 0.16))
	else:
		k.tile(T.GLASS)
		k.face(back - right * hw + up * hh, back + right * hw + up * hh, back + right * hw - up * hh, back - right * hw - up * hh, Color.WHITE)
	fine.tile(T.PLANK, 0, 0, 1, 0.3)
	fine.bar(back - right * hw + out * 0.02, back + right * hw + out * 0.02, 0.05, 0.05, tint * 0.8)
	fine.bar(back - up * hh + out * 0.02, back + up * hh + out * 0.02, 0.05, 0.05, tint * 0.8, out)
	k.tile(T.PLANK)
	for x: float in [-1.0, 1.0]:
		k.bar(mid + right * (hw + 0.05) * x - up * (hh + 0.05), mid + right * (hw + 0.05) * x + up * (hh + 0.05), 0.12, 0.22, tint * 0.95, out, 0)
	k.bar(mid - right * (hw + 0.14) + up * (hh + 0.06), mid + right * (hw + 0.14) + up * (hh + 0.06), 0.24, 0.13, tint)
	k.bar(mid - right * (hw + 0.16) - up * (hh + 0.06) + out * 0.05, mid + right * (hw + 0.16) - up * (hh + 0.06) + out * 0.05, 0.32, 0.10, tint * 0.9)
	fine.ridge(mid - right * (hw + 0.14) - up * hh + out * 0.09, mid + right * (hw + 0.14) - up * hh + out * 0.09, 0.12, 0.12, 3)
	if shutters.a > 0.0:
		for x: float in [-1.0, 1.0]:
			var a := mid + right * (hw + 0.12) * x + out * 0.05
			var b := a + right * hw * 0.92 * x
			k.tile(T.PLANK, 0, 0, 1, 0.8)
			if x < 0.0:
				k.face(b + up * (hh + 0.04), a + up * (hh + 0.04), a - up * (hh + 0.04), b - up * (hh + 0.04), shutters)
			else:
				k.face(a + up * (hh + 0.04), b + up * (hh + 0.04), b - up * (hh + 0.04), a - up * (hh + 0.04), shutters)
			for y: float in [-0.6, 0.6]:
				fine.tile(T.PLANK, 0, 0, 1, 0.3).bar(a + out * 0.03 + up * hh * y, b + out * 0.03 + up * hh * y, 0.05, 0.09, shutters * 0.8)


## A pitched roof along Z: rafters whose tails show under the eaves, a deck, and
## a thick blanket of snow that hangs over the edge and drips icicles.
## `base` is the middle of the wall plate.
static func roof(p: Prop, base: Vector3, hx: float, hz: float, rise: float, over: float, snow: float, tails: int, wood := WOOD, cells := 4) -> void:
	var k := p.k
	var small := p.near if p.k == p.fine else p.fine
	var pitch := rise / hx
	var out := hx + over
	var low := base.y - over * pitch
	var ridge := base.y + rise
	var zz := hz + over * 0.85
	for way: float in [-1.0, 1.0]:
		var top_a := Vector3(base.x, ridge, base.z - zz * way)
		var top_b := Vector3(base.x, ridge, base.z + zz * way)
		var low_a := Vector3(base.x + out * way, low, base.z - zz * way)
		var low_b := Vector3(base.x + out * way, low, base.z + zz * way)
		# Underside, seen from below at the eaves, and the deck's edges.
		k.tile(T.PLANK).plate(low_b, low_a, top_a, top_b, 3, 2, wood * 0.42)
		var thick := Vector3.UP * 0.14
		k.plate(low_b + thick, low_a + thick, low_a, low_b, 4, 1, wood * 0.75)
		for end: float in [-1.0, 1.0]:
			var e := Vector3(0, 0, zz * end)
			k.bar(Vector3(base.x, ridge + 0.08, base.z) + e, Vector3(base.x + out * way, low + 0.08, base.z) + e, 0.09, 0.26, wood * 0.88, Vector3.UP, 2)
		for i in tails:
			var z := lerpf(-hz, hz, (i + 0.5) / tails)
			small.tile(T.PLANK).bar(Vector3(base.x + (hx - 0.1) * way, base.y - 0.03, base.z + z), Vector3(base.x + (out - 0.06) * way, low + 0.02, base.z + z), 0.10, 0.17, wood * 0.72, Vector3.UP, 2)
		var o := Vector3(base.x - 0.05 * way, ridge + 0.14, base.z - zz * way)
		k.blanket(o, Vector3(base.x + out * way, low + 0.14, base.z - zz * way) - o, Vector3(0, 0, zz * 2.0 * way), snow, cells - 1, cells, 0.16)
		small.icicles(low_a + Vector3(0.10 * way, 0.08, 0), low_b + Vector3(0.10 * way, 0.08, 0), int(zz * 4.0), 0.75)
	# Snow bridging the ridge.
	k.ridge(Vector3(base.x, ridge + 0.06 + snow * 0.85, base.z - zz * 0.98), Vector3(base.x, ridge + 0.06 + snow * 0.85, base.z + zz * 0.98), 0.55, 0.34, 5)


## Split firewood, stacked between two stakes, cut ends out.
static func wood_stack(k: SlopeKit, at: Vector3, along: Vector3, long: float, high: float, deep: float, show := 0.0) -> void:
	var out := along.cross(Vector3.UP).normalized() * deep
	var r := 0.105
	var rows := int(high / (r * 1.8))
	var n := int(long / (r * 2.0))
	for j in rows:
		for i in n - j % 2:
			var q := at + along * (r + (i + 0.5 * (j % 2)) * r * 2.0) + Vector3.UP * (r + j * r * 1.75)
			var c := SlopeKit.grey(k.rng.randf_range(0.72, 1.08))
			k.tile(T.GRAIN)
			for f: float in ([show] if show else [-1.0, 1.0]):      # which end is looked at
				var x := along * r * f
				var y := Vector3.UP * r
				k.face(q + out * 0.5 * f - x + y, q + out * 0.5 * f + x + y, q + out * 0.5 * f + x - y, q + out * 0.5 * f - x - y, c)
	k.tile(T.BARK).crate(at + along * long * 0.5 + Vector3.UP * high * 0.5, Vector3(deep * 0.94, high * 0.96, long * 0.98) if absf(along.z) > 0.5 else Vector3(long * 0.98, high * 0.96, deep * 0.94), SlopeKit.grey(0.35))
	for e: float in [-0.03, 1.03]:
		k.tile(T.PLANK).bar(at + along * long * e + Vector3.DOWN * 0.3, at + along * long * e + Vector3.UP * (high + 0.2), 0.08, 0.08, WOOD * 0.8, along)
	k.blanket(at + Vector3.UP * high - out * 0.5, along * long, out, 0.20, 3, 1, 0.07)
