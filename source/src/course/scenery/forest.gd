class_name Forest
extends RefCounted
## Emberwood: the great pine, the frozen creek, and what lies about on a forest floor.

const T := SlopePaint.Tile

## The great pine's trunk: height, half width, half depth. And the cleft through
## its foot: height, half width.
const TRUNK: Array[Vector3] = [Vector3(-4, 14.6, 8.2), Vector3(0, 12.9, 6.8), Vector3(2, 11.2, 5.7), Vector3(5, 9.9, 5.0), Vector3(9, 8.6, 4.7), Vector3(14, 7.4, 4.5),
	Vector3(20, 6.3, 4.4), Vector3(30, 4.9, 4.1), Vector3(45, 3.4, 3.2), Vector3(57, 2.2, 2.1), Vector3(65, 1.35, 1.3)]
const CLEFT: Array[Vector2] = [Vector2(-4, 7.1), Vector2(0, 7.0), Vector2(3, 6.7), Vector2(7, 5.9), Vector2(11, 4.5), Vector2(15, 2.5), Vector2(18, 0.8), Vector2(19.6, 0.0)]


static func _girth(y: float) -> Vector2:
	for i in TRUNK.size() - 1:
		if y <= TRUNK[i + 1].x:
			var t := clampf((y - TRUNK[i].x) / (TRUNK[i + 1].x - TRUNK[i].x), 0.0, 1.0)
			return Vector2(lerpf(TRUNK[i].y, TRUNK[i + 1].y, t), lerpf(TRUNK[i].z, TRUNK[i + 1].z, t))
	return Vector2(TRUNK[-1].y, TRUNK[-1].z)


static func _gap(y: float) -> float:
	for i in CLEFT.size() - 1:
		if y <= CLEFT[i + 1].x:
			return lerpf(CLEFT[i].y, CLEFT[i + 1].y, clampf((y - CLEFT[i].x) / (CLEFT[i + 1].x - CLEFT[i].x), 0.0, 1.0))
	return 0.0


## The trunk has a slow bend in it above the cleft.
static func _bend(y: float) -> Vector3:
	return Vector3(0.9 * sin(y * 0.075 - 1.4), 0, 0.5 * sin(y * 0.055 - 1.0)) * smoothstep(19.0, 34.0, y)


## The landmark: a colossal pine, split at the foot by lightning. The piste runs
## through the cleft, and embers still glow in the wood.
static func great_pine(view: CourseView, s: float) -> void:
	var p := view.prop(s, 0.0, 0.0, 41)
	p.soil = 2.6
	p.damp = 0.30
	var k := p.k
	var rng := p.rng
	var bark := SlopeKit.new(42)
	var burnt := SlopeKit.new(43)
	const N := 20                     # strips of bark round each half
	var foot: Array[float] = [p.snow_y(-10, 0), p.snow_y(10, 0)]
	for half in 2:
		var side := -1.0 if half == 0 else 1.0
		var ys: Array[float] = [-4.0, foot[half] - 0.2, foot[half] + 1.3, 3.2, 5.4, 8.0, 10.8, 13.4, 15.8, 18.0, 19.6, 23.0, 27.5, 33.0, 39.0, 45.0, 51.0, 57.0, 62.0, 65.0]
		bark.uv_rect = Rect2(0, 0, 1, 1)
		var first := bark.verts.size()
		var wander := PackedFloat32Array()
		for j in N + 1:
			wander.append(rng.randf_range(-0.35, 0.35))
		for i in ys.size():
			var y := ys[i]
			var g := _girth(y)
			var gap := _gap(y)
			var t0 := asin(clampf(gap / g.x, 0.0, 1.0))
			var c := _bend(y)
			for j in N + 1:
				var t := lerpf(t0, PI - t0, float(j) / N)
				# Ridges and furrows, running into the roots at the foot.
				var up := 1.0 if j % 2 else -1.0
				if j == 0 or j == N:
					up = 0.0 if gap > 0.0 else 1.0
				elif j > 1 and j < N - 1:
					t += (wander[j] * 0.10 + sin(y * 0.35 + j * 2.1) * 0.03)
				var out := 1.0 + up * lerpf(0.045, 0.075, smoothstep(6.0, 0.0, y)) + 0.16 * cos(t * 7.0) * smoothstep(5.0, -1.0, y - foot[half])
				var v := c + Vector3(side * g.x * sin(t) * out, y, g.y * cos(t) * out)
				if (j == 0 or j == N) and gap > 0.0:
					v = Vector3(side * gap, y, v.z)
				elif (j == 0 or j == N):
					v.x = c.x
				var tone := (1.12 if up > 0.0 else 0.50) * rng.randf_range(0.88, 1.10)
				if gap > 0.0 or y < 24.0:      # charred beside the tear
					tone *= [0.20, 0.42, 0.75, 1.0][mini(mini(j, N - j), 3)]
				bark.vert(v, SlopeKit.grey(tone), Vector2(j * 0.21, -y / 5.2))
		for i in ys.size() - 1:
			for j in N:
				var a := first + i * (N + 1) + j
				var b := a + N + 1
				if side > 0.0:
					bark.tri(b, b + 1, a + 1)
					bark.tri(b, a + 1, a)
				else:
					bark.tri(b + 1, b, a)
					bark.tri(b + 1, a, a + 1)
		# The torn inside: hollowed out, burnt black, with fire in the cracks.
		first = burnt.verts.size()
		const M := 6
		for i in 11:
			var y := ys[i]
			var g := _girth(y)
			var gap := _gap(y)
			var deep := g.y * cos(asin(clampf(gap / g.x, 0.0, 1.0)))
			for j in M + 1:
				var t := float(j) / M * 2.0 - 1.0
				var hollow := (1.0 - t * t) * minf(1.1, (g.x - gap) * 0.32) + (rng.randf_range(-0.28, 0.28) if j > 0 and j < M else 0.0)
				if i == 10:
					hollow = 0.0
				burnt.vert(Vector3(side * (gap + hollow), y + (rng.randf_range(-0.3, 0.3) if i > 1 and i < 9 else 0.0), -deep * t), SlopeKit.grey(lerpf(0.55, 1.35, (1.0 - t * t) * smoothstep(15.0, 2.0, y))), Vector2((t + 1.0) * 0.5, -y / 7.0))
		for i in 10:
			for j in M:
				var a := first + i * (M + 1) + j
				var b := a + M + 1
				if side > 0.0:
					burnt.tri(b, a + 1, b + 1)
					burnt.tri(b, a, a + 1)
				else:
					burnt.tri(b, b + 1, a + 1)
					burnt.tri(b, a + 1, a)
		# Long splinters standing off the edges of the tear.
		for face: float in [-1.0, 1.0]:
			for i in 8:
				var y := lerpf(6.2, 18.2, (i + rng.randf_range(0.1, 0.9)) / 8.0)
				var g := _girth(y)
				var gap := _gap(y)
				var at := Vector3(side * (gap + 0.10), y - 0.6, face * g.y * cos(asin(clampf(gap / g.x, 0.0, 1.0))) * 0.97)
				var long := rng.randf_range(1.0, 2.8)
				var tip := at + Vector3(-side * long * rng.randf_range(0.06, 0.26), long, face * rng.randf_range(0.0, 0.5))
				k.tile(T.GRAIN if i % 3 == 0 else T.PLANK).tube([at, at.lerp(tip, 0.5), tip], [rng.randf_range(0.16, 0.30), 0.12, 0.015], 3, Color.WHITE, -1, rng.randf(),
					[Color(0.22, 0.18, 0.16), Color(0.9, 0.62, 0.42), Color(1.4, 1.1, 0.8)] if i % 2 else [Color(0.18, 0.15, 0.14), Color(0.30, 0.24, 0.20), Color(0.5, 0.36, 0.26)])
		# Roots: they leave the trunk like buttresses, and dive under the snow.
		for i in 7:
			var t := lerpf(0.80, PI - 0.80, i / 6.0) + rng.randf_range(-0.08, 0.08)
			var out := Vector3(side * sin(t), 0, cos(t)).normalized()
			var g := _girth(1.5)
			var from := Vector3(side * g.x * sin(t) * 0.90, foot[half] + 2.4, g.y * cos(t) * 0.90)
			var pts := [from]
			var long := rng.randf_range(2.6, 4.2)
			for q: Vector2 in [Vector2(0.30, 0.85), Vector2(0.65, 0.30), Vector2(1.0, -0.45)]:
				var v := from + out * long * q.x + out.cross(Vector3.UP) * rng.randf_range(-0.4, 0.4)
				pts.append(p.on_snow(v.x, v.z, q.y))
			bark.uv_rect = Rect2(0, 0, 0.45, 0.8)
			bark.tube(pts, [1.05, 0.72, 0.46, 0.22], 7, SlopeKit.grey(0.95))
			k.ridge((pts[1] as Vector3) + Vector3.UP * 0.62, (pts[3] as Vector3) + Vector3.UP * 0.35, 0.42, 0.22, 4)
		# Snow and fallen, smoking pieces at the foot.
		p.drift(PackedVector2Array([Vector2(7.2 * side, -6.0), Vector2(10.5 * side, -7.0), Vector2(13.2 * side, -3.5), Vector2(13.6 * side, 0), Vector2(13.2 * side, 3.5), Vector2(10.5 * side, 7.0), Vector2(7.2 * side, 6.0), Vector2(6.9 * side, 2.0), Vector2(6.9 * side, -2.0)]), 0.55, 1.0, 0.8)
		for z: float in [-3.0, 0.0, 3.0]:
			view.field.add_obstacle((p.xf * Vector3(10.0 * side, 0, z)).x, (p.xf * Vector3(10.0 * side, 0, z)).z, 3.1)

	# The scar, climbing from the cleft up both faces of the trunk.
	for face: float in [-1.0, 1.0]:
		var first := burnt.verts.size()
		var ys: Array[float] = [17.0, 19.6, 22.5, 26.0, 30.0, 34.0, 38.5, 43.0, 48.0]
		var off: Array[float] = [0.0, 0.0, 0.7, -0.5, 0.35, -0.55, 0.30, -0.25, 0.1]
		for i in ys.size():
			var y := ys[i]
			var g := _girth(y)
			var wide := 1.5 * pow(1.0 - float(i) / ys.size(), 0.8) + 0.08
			for j in 5:
				var t := j - 2
				var x := off[i] + t * wide * 0.5 * rng.randf_range(0.85, 1.15)
				var z: float = g.y * (sqrt(maxf(1.0 - pow(x / g.x, 2.0), 0.0)) * 1.05 + [0.0, 0.03, -0.02][absi(t)])
				burnt.vert(_bend(y) + Vector3(x, y, z * face), SlopeKit.grey([1.45, 1.0, 0.16][absi(t)] as float), Vector2(j * 0.25, -y / 7.0))
		for i in ys.size() - 1:
			for j in 4:
				var a := first + i * 5 + j
				var b := a + 5
				if face > 0.0:
					burnt.tri(b, b + 1, a + 1)
					burnt.tri(b, a + 1, a)
				else:
					burnt.tri(b, a + 1, b + 1)
					burnt.tri(b, a, a + 1)

	# Where the top snapped off.
	var crown := _bend(64.5) + Vector3.UP * 64.5
	for i in 9:
		var az := i * 2.4
		var at := crown + Vector3(cos(az), 0, sin(az)) * (1.0 if i < 6 else 0.4)
		k.tile(T.PLANK if i % 2 else T.GRAIN).tube([at + Vector3.DOWN, at + Vector3(cos(az) * 0.2, rng.randf_range(1.5, 4.6), sin(az) * 0.2)], [0.55, 0.03], 4, Color(1.1, 0.85, 0.65) * rng.randf_range(0.5, 1.1))

	# Limbs. The dead ones low down are broken off short.
	var leaves := SlopeKit.new(44)
	for i in 14:
		var y := rng.randf_range(12.0, 40.0)
		var az := i * 2.4 + rng.randf_range(-0.3, 0.3)
		var g := _girth(y)
		var out := Vector3(cos(az), rng.randf_range(-0.15, 0.35), sin(az)).normalized()
		var root := _bend(y) + Vector3(cos(az) * g.x * 0.92, y, sin(az) * g.y * 0.92)
		if y < 20.0 and absf(root.x) < _gap(y) + 0.8:
			continue
		var long := rng.randf_range(0.9, 2.8)
		var r := rng.randf_range(0.22, 0.42)
		k.tile(T.BARK).tube([root, root + out * long * 0.6, root + out * long], [r * 1.35, r, r * 0.8], 6, Color(0.85, 0.78, 0.72), T.GRAIN)
		k.ridge(root + out * 0.3 + Vector3.UP * r, root + out * long + Vector3.UP * r * 0.75, r * 0.7, 0.18, 3)
	for i in 24:
		var t := i / 23.0
		var y := lerpf(23.5, 61.0, t)
		var az := i * 2.4 + 0.5
		if absf(cos(az)) < 0.35:              # keep the scar clear
			az += 0.55
		var g := _girth(y)
		var out := Vector3(cos(az), 0, sin(az))
		var side := out.cross(Vector3.UP)
		var reach := lerpf(13.0, 4.0, pow(t, 0.8)) * rng.randf_range(0.80, 1.15)
		var root := _bend(y) + Vector3(cos(az) * g.x * 0.85, y, sin(az) * g.y * 0.85)
		var droop := rng.randf_range(0.26, 0.42)
		var pts := []
		for q: float in [0.0, 0.18, 0.45, 0.75, 1.0]:
			pts.append(root + out * reach * q + side * sin(q * 2.6 + i) * reach * 0.05 + Vector3.UP * reach * (0.10 * sin(q * 3.0) - droop * q * q))
		var thick := lerpf(0.52, 0.20, t)
		k.tile(T.BARK).tube(pts, [thick * 1.5, thick, thick * 0.72, thick * 0.42, 0.05], 6, Color(0.82, 0.74, 0.68))
		k.ridge((pts[1] as Vector3) + Vector3.UP * thick * 0.95, (pts[3] as Vector3) + Vector3.UP * thick * 0.4, thick * 0.6, 0.20, 3)
		# Sprays of needles along the outer two thirds, both sides, and one at the tip.
		var sprays := 7 if t < 0.6 else 5
		for j in sprays:
			var q := lerpf(0.26, 0.97, float(j) / (sprays - 1))
			var seg := q * 4.0
			var knots: Array[float] = [0.0, 0.18, 0.45, 0.75, 1.0]
			var n := 0
			while n < 3 and q > knots[n + 1]:
				n += 1
			var at := (pts[n] as Vector3).lerp(pts[n + 1], (q - knots[n]) / (knots[n + 1] - knots[n]))
			var long := reach * lerpf(0.36, 0.25, q) * rng.randf_range(0.8, 1.2) + 0.5
			for way: float in [-1.0, 1.0]:
				var dir := (out * lerpf(0.55, 1.4, q) + side * way).normalized()
				Trees._bough(leaves, at + Vector3.UP * 0.1, dir, long, long * 0.85, rng.randf_range(0.35, 0.6), SlopeKit.grey(rng.randf_range(0.75, 1.05)))
			if j == sprays - 1:
				Trees._bough(leaves, at, out, long * 1.2, long * 0.9, 0.5, SlopeKit.grey(1.05))
	view.place(bark, Materials.textured(Textures.get_tex("bark"), 0.18), p.xf)
	var hot := Materials.shader_tex("lamp", Textures.get_tex("ember"))
	hot.set_shader_parameter("fill", 0.35)
	hot.set_shader_parameter("pulse", 1.0)
	view.place(burnt, hot, p.xf)
	var green := Materials.shader_tex("tree", Textures.get_tex("boughs"))
	green.set_shader_parameter("near", 1.0e6)
	view.place(leaves, green, p.xf)
	p.done()


# --- The creek -------------------------------------------------------------------

## Where the creek crosses the run: plates of shore ice along its edges, and at
## either side, off the piste, stones with ice collars, reeds, and the frozen
## trickle that feeds it.
static func creek(view: CourseView, s: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 488
	for edge: float in [-12.0, 10.5]:
		var u := -15.0
		while u < 15.0:
			if absf(u) < 9.0:      # broken up by riders on the piste itself
				u += 1.0
				continue
			var p := view.prop(s + edge + rng.randf_range(-0.8, 0.8), u, rng.randf_range(-0.3, 0.3), int(u * 9.0))
			p.soil = 0.01
			var w := rng.randf_range(0.8, 1.6)
			var d := rng.randf_range(0.5, 1.1)
			# A flat sheet, broken to a point or two, lying a hand's breadth up.
			var pts: Array[Vector2] = []
			var n := rng.randi_range(5, 7)
			for i in n:
				var a := TAU * i / n
				pts.append(Vector2(cos(a) * w, sin(a) * d) * rng.randf_range(0.7, 1.15))
			_plate(p, pts, 0.05)
			p.done()
			u += w * rng.randf_range(1.5, 3.4)
	for side: float in [-1.0, 1.0]:
		for i in 34:
			var at := s + rng.randf_range(-13.0, 11.0)
			var u := side * rng.randf_range(18.5, 36.0)
			var big := rng.randf_range(0.35, 0.95)
			if view.course.on_trail(at, u, 4.0) or _steep(view, at, u) or absf(u) - big < CourseDef.key_at(view.course.width_keys, at) + 3.5:
				continue
			var p := view.prop(at, u, rng.randf() * TAU, i + 60)
			p.k.stone(Vector3(0, big * 0.15, 0), Vector3(big * 1.1, big * 0.8, big), 7, 0.8, T.MOSS, Color(0.72, 0.72, 0.74))
			p.k.tile(T.ICE).loft([[Vector3(0, 0.10 + big * 0.10, 0), big * 1.05, big * 0.98, Color(1.1, 1.1, 1.1)], [Vector3(0, -0.10, 0), big * 1.45, big * 1.35, Color(0.95, 1.0, 1.05)]], 8, false, false)
			p.mound(0, 0, big * 1.35, 0.08, 0.4, 8)
			p.done()
			if big > 0.45:
				view.solid(p.xf.origin, big * 0.95)
		for i in 40:
			var at := s + rng.randf_range(-13.0, 11.0)
			var u := side * rng.randf_range(15.5, 32.0)
			if not view.course.on_trail(at, u, 2.0) and not _steep(view, at, u):
				reeds(view, at, u, i)
		_trickle(view, s - 1.0, side)


## On the stone bank, where nothing would lie or grow.
static func _steep(view: CourseView, s: float, u: float) -> bool:
	var xz := view.course.to_world_xz(s, u)
	var g := GroundSample.new()
	view.field.sample(xz.x, xz.y, g)
	return g.normal.y < 0.92


static func _plate(p: Prop, pts: Array[Vector2], thick: float) -> void:
	var k := p.fine
	k.tile(T.ICE)
	var mid := k.vert(p.on_snow(0, 0, thick), Color(1.15, 1.18, 1.2), Vector2(0.5, 0.5))
	var n := pts.size()
	for i in n:
		k.vert(p.on_snow(pts[i].x, pts[i].y, thick), Color(1.0, 1.06, 1.12), Vector2(0.5, 0.5) + pts[i] * 0.3)
		k.vert(p.on_snow(pts[i].x * 1.03, pts[i].y * 1.03, -0.05), Color(0.50, 0.72, 0.85), Vector2(0.5, 0.5) + pts[i] * 0.34)
	for i in n:
		var a := mid + 1 + i * 2
		var b := mid + 1 + ((i + 1) % n) * 2
		k.tri(mid, a, b)
		k.tri(a, a + 1, b + 1)
		k.tri(a, b + 1, b)


## Last year's reeds, bent by the snow. Too soft to hit.
static func reeds(view: CourseView, s: float, u: float, dice: int) -> void:
	var p := view.prop(s, u, dice * 1.1, dice + 300)
	p.fine_drift = true
	var k := p.fine
	for i in 11:
		var a := i * 2.4
		var r := 0.08 + 0.05 * i
		var foot := p.on_snow(cos(a) * r, sin(a) * r, -0.1)
		var tall := p.rng.randf_range(0.7, 1.5)
		var lean := Vector3(cos(a), 0, sin(a)) * tall * p.rng.randf_range(0.08, 0.35)
		var c := Color(1.25, 0.98, 0.58) * p.rng.randf_range(0.7, 1.0)
		k.tile(T.PLANK, 0, 0, 1, 0.2)
		if i % 4 == 0:       # this one has been snapped over
			k.tube([foot, foot + lean * 0.4 + Vector3.UP * tall * 0.6, foot + lean * 2.4 + Vector3.UP * tall * 0.35], [0.016, 0.013, 0.006], 3, c)
		else:
			k.tube([foot, foot + lean + Vector3.UP * tall], [0.016, 0.007], 3, c)
			if i % 3 == 1:
				k.tile(T.BARK).rod(foot + lean * 0.86 + Vector3.UP * tall * 0.86, foot + lean * 1.06 + Vector3.UP * tall * 1.06, 0.035, 0.030, 4, Color(0.8, 0.55, 0.40))
	p.mound(0, 0, 0.25, 0.10, 0.5, 7, 1.0, 0.35)
	p.done()


## Water frozen as it ran down the bank.
static func _trickle(view: CourseView, s: float, side: float) -> void:
	var p := view.prop(s, 22.0 * side, 0.0, 5 + int(side))
	p.soil = 0.01
	var k := p.k
	const N := 11
	const M := 6
	k.tile(T.ICE)
	var first := k.verts.size()
	for i in N + 1:
		var x := lerpf(9.0, -6.5, float(i) / N) * side
		var wide := lerpf(0.9, 2.6, float(i) / N)
		for j in M + 1:
			var t := float(j) / M * 2.0 - 1.0
			var z := t * wide * p.rng.randf_range(0.9, 1.1) + sin(i * 0.8) * 0.5
			var lift := (1.0 - t * t) * 0.26 * p.rng.randf_range(0.5, 1.3) - 0.03
			k.vert(p.on_snow(x, z, lift), Color(1.05, 1.12, 1.18) * p.rng.randf_range(0.80, 1.12), Vector2(i % 2, j % 2))
	for i in N:
		for j in M:
			var a := first + i * (M + 1) + j
			k.tri(a, a + 1, a + M + 2)
			k.tri(a, a + M + 2, a + M + 1)
	k._face_up(first, Vector3.UP)
	p.done()


# --- The forest floor --------------------------------------------------------------

## Stumps, windfallen trunks and twiggy bushes along the edge of the trees, all
## well clear of the piste and the shortcuts.
static func floor_litter(view: CourseView, from: float, to: float, step: float, dice: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = dice
	var c := view.course
	var s := from
	var n := 0
	while s < to:
		for side: float in [-1.0, 1.0]:
			var u := side * (CourseDef.key_at(c.width_keys, s) + rng.randf_range(9.0, 19.0))
			var what := rng.randi_range(0, 9)
			var turn := rng.randf() * TAU
			n += 1
			if c.on_trail(s, u, 6.0) or rng.randf() < 0.2:
				continue
			var xz := c.to_world_xz(s, u)
			var here := c.to_course(xz, c.nearest_index_global(xz))
			if absf(here.y) < CourseDef.key_at(c.width_keys, here.x) + 7.0 or c.on_trail(here.x, here.y, 6.0):
				continue
			if what < 2:
				stump(view, s, u, turn, n)
			elif what < 4:
				windfall(view, s, u, turn, n)
			else:
				bush(view, s, u, turn, n)
		s += step * rng.randf_range(0.7, 1.3)


static func stump(view: CourseView, s: float, u: float, turn: float, dice: int) -> void:
	var p := view.prop(s, u, turn, dice)
	var k := p.k
	var r := p.rng.randf_range(0.26, 0.42)
	var h := p.rng.randf_range(0.45, 0.85)
	var c := Color(0.95, 0.85, 0.75)
	k.tile(T.BARK).tube([Vector3(0, -0.6, 0), Vector3(0, 0.12, 0), Vector3(0.01, h, 0)], [r * 1.5, r * 1.15, r], 8, c, T.GRAIN)
	# The hinge of torn wood left where it broke away from the saw.
	for i in 3:
		p.fine.tile(T.PLANK).tube([Vector3(r * 0.5, h - 0.05, (i - 1) * r * 0.45), Vector3(r * 0.55, h + p.rng.randf_range(0.08, 0.22), (i - 1) * r * 0.5)], [0.05, 0.01], 3, Color(1.4, 1.1, 0.8))
	k.tile(T.SNOW).loft([[Vector3(-0.05, h + 0.24, 0), r * 0.30, r * 0.30, Color.WHITE], [Vector3(-0.05, h + 0.18, 0), r * 0.72, r * 0.72, Color.WHITE], [Vector3(-0.04, h + 0.0, 0), r * 0.88, r * 0.90, SlopeKit.grey(0.8)]], 7, true, false)
	p.mound(0, 0, r * 1.2, 0.22, 0.7, 8)
	p.done()
	view.solid(p.xf.origin, r * 1.2)


static func windfall(view: CourseView, s: float, u: float, turn: float, dice: int) -> void:
	var p := view.prop(s, u, turn, dice)
	var k := p.k
	var rng := p.rng
	var long := rng.randf_range(4.5, 7.5)
	var r := rng.randf_range(0.20, 0.32)
	var c := Color(0.95, 0.88, 0.82)
	var pts := []
	for i in 6:
		var z := lerpf(-long * 0.5, long * 0.5, i / 5.0)
		pts.append(p.on_snow(sin(i * 1.3) * 0.07, z, r * 0.55 + (0.30 if i == 0 else 0.0)))
	k.tile(T.BARK).tube(pts, [r, r * 0.96, r * 0.9, r * 0.82, r * 0.72, r * 0.6], 7, c, T.GRAIN)
	for i in 5:
		k.ridge((pts[i] as Vector3) + Vector3.UP * r * 0.88, (pts[i + 1] as Vector3) + Vector3.UP * r * 0.80, r * 0.72, 0.16, 2)
	# Its root plate, torn up with it, and the stubs of its limbs.
	for i in 7:
		var a := TAU * i / 7.0
		var out := Vector3(cos(a), sin(a), -0.25)
		k.tile(T.BARK).tube([pts[0], (pts[0] as Vector3) + out * rng.randf_range(0.45, 0.95)], [r * 0.5, 0.03], 3, c * 0.75)
	for i in 6:
		var at := (pts[1 + i % 4] as Vector3) + Vector3(0, 0, rng.randf_range(-0.5, 0.5))
		var a := rng.randf_range(-1.3, 1.3)
		p.fine.tile(T.BARK).rod(at, at + Vector3(sin(a), cos(a), 0.3) * rng.randf_range(0.4, 1.1), 0.05, 0.015, 3, c * 0.85)
	p.skirt(0, 0, r * 0.85, long * 0.5, 0.20, 0.6, 0.6, 1.3)
	p.done()
	for i: int in [0, 1, 2, 3, 4, 5]:
		view.solid(p.xf * (pts[i] as Vector3), 0.5)


## Bare twigs poking through. Too soft to hit.
static func bush(view: CourseView, s: float, u: float, turn: float, dice: int) -> void:
	var p := view.prop(s, u, turn, dice)
	p.fine_drift = true
	var k := p.fine
	var rng := p.rng
	var size := rng.randf_range(0.5, 1.0)
	var c := Color(0.82, 0.62, 0.50)
	for i in 9:
		var a := i * 2.4
		var foot := p.on_snow(cos(a) * 0.1, sin(a) * 0.1, -0.1)
		var knee := foot + Vector3(cos(a) * 0.22, 0.55, sin(a) * 0.22) * size
		k.tile(T.BARK, 0, 0, 1, 0.3).tube([foot, knee, knee + Vector3(cos(a + 0.5) * 0.35, rng.randf_range(0.3, 0.7), sin(a + 0.5) * 0.35) * size], [0.022, 0.016, 0.006], 3, c)
		k.tube([knee, knee + Vector3(cos(a - 0.9) * 0.40, rng.randf_range(0.2, 0.5), sin(a - 0.9) * 0.40) * size], [0.013, 0.005], 3, c)
		if i % 3 == 0:
			k.ridge(knee + Vector3(-0.09, 0.02, 0), knee + Vector3(0.09, 0.02, 0), 0.06, 0.07, 2)
	p.mound(0, 0, 0.22, 0.16, 0.6, 7, 1.0, 0.4)
	p.done()
