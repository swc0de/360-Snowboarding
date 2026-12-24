class_name LiftLine
extends RefCounted
## Kilowatt's lights and the lift that no longer runs.

const T := SlopePaint.Tile
const HUM := Color(0.62, 0.70, 0.78)
const POURED := Color(1.02, 1.0, 1.02)


## A soft ball of light that always faces the camera.
static func halo(view: CourseView, at: Vector3, light: Color, size: float) -> void:
	var kit := MeshKit.new()
	var c := Color(light, size / 6.0 * 1.6)
	kit.face(at, at, at, at, c)
	var mat := Materials.shader("glow_card")
	mat.set_shader_parameter("halo", true)
	mat.render_priority = 2
	view.place(kit, mat, Transform3D.IDENTITY)


## Rungs between two rails, from `a` up to `b`.
static func _ladder(k: SlopeKit, a: Vector3, b: Vector3, right: Vector3, wide: float, col: Color, every := 0.42) -> void:
	k.tile(T.STEEL)
	for x: float in [-0.5, 0.5]:
		k.rod(a + right * wide * x, b + right * wide * x, 0.026, 0.026, 3, col)
	var n := int(a.distance_to(b) / every)
	for i in range(1, n):
		var p := a.lerp(b, float(i) / n)
		k.rod(p - right * wide * 0.5, p + right * wide * 0.5, 0.016, 0.016, 3, col * 0.9)


# --- Floodlights ------------------------------------------------------------------

static func flood_tower(view: CourseView, s: float, u: float) -> void:
	var side := signf(u)
	var p := view.prop(s, u, 0.0, int(s))
	var k := p.k
	var zinc := SlopeKit.grey(0.82)
	var into := Vector3(-side, 0, 0)
	p.tone = Color.WHITE.lerp(p.tone, 0.25)
	# A concrete foot, a flange with its nuts, the mast in two lengths.
	k.tile(T.CONCRETE).loft([[Vector3(0, 0.55, 0), 0.42, 0.42, SlopeKit.grey(1.1)], [Vector3(0, 0.48, 0), 0.50, 0.50, SlopeKit.grey(1.0)], [Vector3(0, -0.9, 0), 0.52, 0.52, SlopeKit.grey(0.8)]], 8, true, false)
	k.tile(T.STEEL).tube([Vector3(0, 0.55, 0), Vector3(0, 0.61, 0)], [0.36], 8, zinc * 0.8, T.STEEL)
	for i in 8:
		var a := TAU * i / 8.0
		p.fine.stud(Vector3(cos(a) * 0.29, 0.62, sin(a) * 0.29), Vector3.UP, 0.045)
	k.tile(T.STEEL).tube([Vector3(0, 0.55, 0), Vector3(0, 3.6, 0), Vector3(0, 6.8, 0), Vector3(0, 6.8, 0), Vector3(0, 10.0, 0), Vector3(0, 13.3, 0)], [0.27, 0.245, 0.22, 0.185, 0.165, 0.14], 7, zinc)
	p.fine.tile(T.STEEL).tube([Vector3(0, 6.70, 0), Vector3(0, 6.92, 0)], [0.27], 7, zinc * 0.7)
	_ladder(p.fine, Vector3(0.34 * side, 2.4, 0), Vector3(0.24 * side, 12.6, 0), Vector3.BACK, 0.38, zinc * 0.8)
	for y: float in [3.0, 6.0, 9.0, 12.0]:
		p.fine.tile(T.STEEL).rod(Vector3(0, y, 0), Vector3(0.33 * side, y, 0), 0.03, 0.03, 3, zinc * 0.7)
	# Switchgear, and the cable that comes up out of the snow to it.
	k.tile(T.PAINT).crate(Vector3(0, 1.75, 0.36), Vector3(0.50, 0.75, 0.26), Color(0.62, 0.70, 0.66), Basis.IDENTITY, 9.0)
	p.fine.tile(T.PAINT, 0.4, 0.4, 0.6, 0.6).face(Vector3(-0.12, 1.95, 0.495), Vector3(0.12, 1.95, 0.495), Vector3(0.12, 1.72, 0.495), Vector3(-0.12, 1.72, 0.495), Color(1.2, 0.95, 0.15))
	p.fine.tile(T.TREAD, 0.1, 0.1, 0.2, 0.2).tube([Vector3(0.05, 1.40, 0.38), Vector3(0.10, 0.9, 0.46), p.on_snow(0.35, 0.95, -0.05)], [0.035], 4, SlopeKit.grey(0.5))
	p.fine.rod(Vector3(0, 2.1, 0.30), Vector3(0, 12.9, 0.17), 0.022, 0.022, 3, SlopeKit.grey(0.5))
	k.ridge(Vector3(-0.22, 2.13, 0.36), Vector3(0.22, 2.13, 0.36), 0.12, 0.13, 2)
	# The yoke, and three lamps hung from it in brackets, tipped down at the piste.
	k.tile(T.STEEL).crate(Vector3(0, 13.25, 0), Vector3(0.22, 0.22, 4.4), zinc * 0.9, Basis.IDENTITY, 2.2)
	for z: float in [-1.0, 1.0]:
		p.fine.tile(T.STEEL).bar(Vector3(0, 12.35, 0), Vector3(0, 13.2, 1.25 * z), 0.07, 0.07, zinc * 0.8, Vector3.RIGHT, 0)
	for i in 3:
		var at := Vector3(-0.55 * side, 13.35, (i - 1) * 1.5)
		var aim := (into * 0.80 + Vector3.DOWN * 0.62 + Vector3.FORWARD * 0.40).normalized()
		_lamp(p, at, aim)
		p.fine.tile(T.STEEL).bar(Vector3(0, 13.25, at.z), at - aim * 0.1, 0.09, 0.05, zinc * 0.7)
	k.ridge(Vector3(0, 13.36, -2.1), Vector3(0, 13.36, 2.1), 0.10, 0.14, 6)
	p.mound(0, 0, 0.5, 0.35, 0.9, 9)
	p.done()
	# The light itself, in the frost in the air. Finely cut, so that it fades evenly.
	var beam := MeshKit.new()
	var top := Vector3(-0.8 * side, 13.1, 0)
	var end := Vector3(-11.0 * side, -1.5, -9.0)
	var axis := (end - top).normalized()
	var w0 := axis.cross(Vector3.UP).normalized()
	var w1 := axis.cross(w0)
	for i in 3:
		var w := w0 * cos(i * PI / 3.0) + w1 * sin(i * PI / 3.0)
		var first := beam.verts.size()
		for j in 6:
			for x in 9:
				var t := j / 5.0
				var q := x / 8.0
				beam.vert(top.lerp(end, t) + w * (q * 2.0 - 1.0) * lerpf(1.1, 7.6, t), Color(0.60, 0.66, 0.70, 0.19), Vector2(q, t))
		for j in 5:
			for x in 8:
				var a := first + j * 9 + x
				beam.tri(a, a + 1, a + 10)
				beam.tri(a, a + 10, a + 9)
	var mat := Materials.shader("glow_card")
	mat.render_priority = 2
	view.place(beam, mat, p.xf)
	halo(view, p.xf * Vector3(-1.1 * side, 13.2, 0), Color(0.80, 0.86, 0.90), 1.5)
	view.field.add_obstacle(p.xf.origin.x, p.xf.origin.z, 0.4)


## One floodlight: a finned back, a flared reflector, glass that dazzles, a visor.
static func _lamp(p: Prop, at: Vector3, aim: Vector3) -> void:
	var k := p.k
	var x := aim.cross(Vector3.UP).normalized()
	var y := x.cross(aim)
	var ring := func(d: float, hx: float, hy: float) -> Array:
		var o := at + aim * d
		return [o - x * hx + y * hy, o + x * hx + y * hy, o + x * hx - y * hy, o - x * hx - y * hy]
	var steps := [ring.call(-0.34, 0.22, 0.18), ring.call(-0.05, 0.34, 0.28), ring.call(0.24, 0.60, 0.44), ring.call(0.34, 0.60, 0.44)]
	for i in 3:
		for j in 4:
			var a: Array = steps[i]
			var b: Array = steps[i + 1]
			k.tile(T.STEEL).face(a[j], a[(j + 1) % 4], b[(j + 1) % 4], b[j], SlopeKit.grey([0.40, 0.55, 0.45][i]))
	var back: Array = steps[0]
	k.face(back[1], back[0], back[3], back[2], SlopeKit.grey(0.35))
	var f: Array = ring.call(0.31, 0.55, 0.39)
	k.tile(T.LIGHT, 0.4, 0.4, 0.6, 0.6).face(f[0], f[1], f[2], f[3], Color(1.0, 1.0, 0.94))
	k.tile(T.STEEL)
	k.leaf(at + aim * 0.34 - x * 0.60 + y * 0.44, at + aim * 0.34 + x * 0.60 + y * 0.44, at + aim * 0.62 + x * 0.62 + y * 0.47, at + aim * 0.62 - x * 0.62 + y * 0.47, 1, 1, SlopeKit.grey(0.55))
	for i in 4:
		p.fine.tile(T.STEEL).bar(at - aim * 0.36 + x * (i - 1.5) * 0.12 + y * 0.17, at - aim * 0.36 + x * (i - 1.5) * 0.12 - y * 0.17, 0.03, 0.10, SlopeKit.grey(0.5), aim)
	k.ridge(at - x * 0.42 + y * 0.42 + aim * 0.15, at + x * 0.42 + y * 0.42 + aim * 0.15, 0.20, 0.12, 2)


# --- The middle station -----------------------------------------------------------

## The landmark: the abandoned middle station, every light burning. The piste
## goes in one end and out of the other. It is built of poured frames with panels
## hung between them, and steps down the hill a bay at a time.
static func station(view: CourseView, s: float, long: float) -> void:
	var xf := view.frame(s, 0)
	var pitch := deg_to_rad(CourseDef.key_at(view.course.slope_keys, s))
	var hall := Transform3D(xf.basis * Basis(Vector3.RIGHT, -pitch), xf.origin)
	for side: float in [-1.0, 1.0]:
		for i in 9:
			var q := hall * Vector3(14.4 * side, 0, (i - 4) * long / 8.0)
			view.field.add_obstacle(q.x, q.z, 1.7)

	var p := Prop.new(view, xf, 948)
	p.tone = Color.WHITE
	p.soil = 1.6
	p.damp = 0.35
	var k := p.k
	var rng := p.rng
	const BAYS := 5
	const CLEAR := 8.6
	var bay := long / BAYS
	var under := []
	for i in BAYS:
		under.append(p.snow_y(0, long * 0.5 - i * bay) + CLEAR)
	# Frames: a pillar on its plinth either side, a beam across.
	for j in BAYS + 1:
		var z := long * 0.5 - j * bay
		var y: float = under[mini(j, BAYS - 1)]
		var head: float = under[maxi(j - 1, 0)]
		for side: float in [-1.0, 1.0]:
			var foot := p.snow_y(13.6 * side, z)
			k.tile(T.CONCRETE).crate(Vector3(13.68 * side, foot + 0.15, z), Vector3(1.26, 1.5, 1.5), POURED * 0.92, Basis.IDENTITY, 9.0, 2)
			k.crate(Vector3(13.66 * side, (foot + head) * 0.5, z), Vector3(0.92, head - foot, 1.0), POURED * rng.randf_range(0.92, 1.05), Basis.IDENTITY, 2.3, 3)
			# A corbel under the beam.
			k.bar(Vector3(13.3 * side, y - 1.9, z), Vector3(12.2 * side, y - 0.85, z), 0.8, 0.5, POURED * 0.9, Vector3.UP, 0)
			if j in [0, BAYS]:      # a barrier stripe, for the light to pick out
				var front := z + (0.51 if j == 0 else -0.51)
				for b in 6:
					var y0 := foot + 0.95 + b * 0.34
					var c := Color(1.25, 0.95, 0.12) if b % 2 == 0 else SlopeKit.grey(0.16)
					k.tile(T.PAINT).crate(Vector3(13.66 * side, y0 + 0.17, z), Vector3(0.95, 0.34, 1.04), c, Basis.IDENTITY, 9.0, 3)
			elif rng.randf() < 0.6:
				_spall(p, Vector3(13.19 * side, foot + rng.randf_range(2.2, 4.6), z), Vector3(-side, 0, 0))
		# The beam goes on up to the roof above it where the hall steps down.
		var crown := maxf(head, y) + 0.05
		k.tile(T.CONCRETE).crate(Vector3(0, (y - 0.9 + crown) * 0.5, z), Vector3(28.9, crown - y + 0.9, 0.62), POURED * 0.82, Basis.IDENTITY, 3.2)
	for i in BAYS:
		var z0 := long * 0.5 - i * bay
		var z1 := z0 - bay
		var mid := (z0 + z1) * 0.5
		var y: float = under[i]
		for side: float in [-1.0, 1.0]:
			_station_wall(p, side, z0, z1, y, i)
		# The roof: a ribbed slab with a metal edge, and its winter's snow.
		k.tile(T.CONCRETE).crate(Vector3(0, y + 0.28, mid), Vector3(30.6, 0.56, bay + 0.02), POURED * 0.70, Basis.IDENTITY, 3.2)
		for r in 3:
			var z := lerpf(z0, z1, (r + 1) / 4.0)
			k.tile(T.CONCRETE).crate(Vector3(0, y - 0.13, z), Vector3(27.0, 0.28, 0.26), POURED * 0.74, Basis.IDENTITY, 5.0, 1)
		for side: float in [-1.0, 1.0]:
			k.tile(T.STEEL).crate(Vector3(15.42 * side, y + 0.40, mid), Vector3(0.14, 0.62, bay), Color(0.62, 0.66, 0.74), Basis.IDENTITY, 3.2)
			p.fine.icicles(Vector3(15.46 * side, y + 0.10, z0), Vector3(15.46 * side, y + 0.10, z1), 13, 1.1)
		var last := i == BAYS - 1
		k.blanket(Vector3(-15.3, y + 0.54, z1 - (0.5 if last else -0.05)), Vector3(30.6, 0, 0), Vector3(0, 0, bay + (1.0 if i == 0 else -0.25)), 0.75, 8, 2, 0.22, Color(1.05, 1.08, 1.16))
		# Fluorescent tubes under the slab; not all of them still strike.
		for x: float in [-7.5, 0.0, 7.5]:
			var on := rng.randf() < 0.72
			var at := Vector3(x, y - 0.36, mid)
			k.tile(T.STEEL).crate(at + Vector3.UP * 0.10, Vector3(3.0, 0.12, 0.42), SlopeKit.grey(1.2), Basis.IDENTITY, 9.0)
			for d: float in [-0.1, 0.1]:
				if on:
					k.tile(T.LIGHT, 0.4, 0.4, 0.6, 0.6).tube([at + Vector3(-1.4, 0, d), at + Vector3(1.4, 0, d)], [0.055], 4, Color(0.92, 1.05, 1.0))
				else:
					k.tile(T.STEEL).tube([at + Vector3(-1.4, 0, d), at + Vector3(1.4, 0.0 if d < 0.0 else -0.35, d)], [0.05], 4, SlopeKit.grey(0.6))
		# Cable that has come down out of its clips.
		var drop := rng.randf_range(0.7, 1.7)
		var x := rng.randf_range(-10.0, 10.0)
		p.fine.tile(T.TREAD, 0.1, 0.1, 0.2, 0.2).tube([Vector3(x, y - 0.1, z0 - 0.4), Vector3(x + 0.3, y - drop * 0.8, lerpf(z0, z1, 0.3)), Vector3(x + 0.2, y - drop, mid), Vector3(x - 0.2, y - 0.1, z1 + 0.6)], [0.035], 4, SlopeKit.grey(0.35))
	for e: Array in [[0, long * 0.5 + 0.45], [BAYS - 1, -long * 0.5 - 0.45]]:
		var y: float = under[e[0]]
		k.tile(T.STEEL).crate(Vector3(0, y + 0.36, e[1]), Vector3(31.0, 0.66, 0.14), Color(0.62, 0.66, 0.74), Basis.IDENTITY, 3.4)
		p.fine.icicles(Vector3(-15.0, y + 0.04, e[1]), Vector3(15.0, y + 0.04, e[1]), 46, 1.25)
	# Light inside: bright on the pillars and walls, dying away behind the beams.
	for kit: SlopeKit in [p.k, p.fine]:
		kit.dye(0, func(v: Vector3) -> Color:
			if absf(v.x) > 14.36 or absf(v.z) > long * 0.5 + 0.2:
				return Color.WHITE
			var up := v.y
			var roof: float = under[clampi(int((long * 0.5 - v.z) / bay), 0, BAYS - 1)]
			if up > roof + 0.02:
				return Color.WHITE
			return Color(1.0, 1.05, 1.02) * lerpf(2.35, 1.7, clampf((up - roof + 8.0) / 8.0, 0.0, 1.0)))
	var first := p.k.verts.size()
	for j in BAYS + 1:
		for side: float in [-1.0, 1.0]:
			p.mound(13.68 * side, long * 0.5 - j * bay, 0.85, 0.24, 0.9, 9)
	p.k.dye(first, func(v: Vector3) -> Color: return Color(1.45, 1.48, 1.36) if absf(v.x) < 14.3 and absf(v.z) < long * 0.5 + 0.2 else Color.WHITE)
	_bullwheel(p, Vector3(0, under[2] + 1.0, 0))
	for z: float in [1.0, -1.0]:
		_sign(p, Vector3(0, under[0 if z > 0.0 else BAYS - 1] + 1.15, (long * 0.5 + 0.2) * z), z)
	p.done()
	for x: float in [-3.6, 3.6]:
		halo(view, xf * Vector3(x, under[0] + 2.9, long * 0.5 + 1.0), Color(0.09, 0.34, 0.30), 3.0)


## Reinforcement showing where the frost has burst the concrete off.
static func _spall(p: Prop, at: Vector3, out: Vector3) -> void:
	var right := Vector3.UP.cross(out)
	var pts := []
	for i in 7:
		var a := TAU * i / 7.0
		pts.append(at + out * 0.012 + (right * cos(a) * 0.36 + Vector3.UP * sin(a) * 0.62) * p.rng.randf_range(0.7, 1.15))
	p.k.tile(T.STONE)
	var mid := p.k.vert(at + out * 0.012, SlopeKit.grey(0.55), Vector2(0.5, 0.5))
	for i in 7:
		p.k.vert(pts[i], SlopeKit.grey(0.75), Vector2(0.5 + 0.5 * cos(TAU * i / 7.0), 0.5 + 0.5 * sin(TAU * i / 7.0)))
	for i in 7:
		p.k.tri(mid, mid + 1 + (i + 1) % 7, mid + 1 + i)
	for x: float in [-0.16, 0.0, 0.16]:
		p.fine.tile(T.RUST).rod(at + right * x + out * 0.04 + Vector3.UP * 0.50, at + right * x + out * 0.04 - Vector3.UP * 0.55, 0.02, 0.02, 4, Color(1.1, 0.9, 0.8))
	p.fine.rod(at - right * 0.26 + out * 0.06 + Vector3.UP * 0.1, at + right * 0.26 + out * 0.06 + Vector3.UP * 0.1, 0.014, 0.014, 3, Color(1.1, 0.9, 0.8))
	# Rust that has run down from it.
	p.fine.tile(T.RUST, 0.2, 0.2, 0.5, 0.9).face(at + out * 0.008 - right * 0.10 - Vector3.UP * 0.5, at + out * 0.008 + right * 0.12 - Vector3.UP * 0.5, at + out * 0.008 + right * 0.05 - Vector3.UP * 1.5, at + out * 0.008 - right * 0.04 - Vector3.UP * 1.5, Color(1.1, 1.0, 0.95))


## One bay of side wall: panels below and above a band of windows, inside and out.
static func _station_wall(p: Prop, side: float, z0: float, z1: float, y: float, i: int) -> void:
	var k := p.k
	var rng := p.rng
	var low := minf(p.snow_y(14.6 * side, z0), p.snow_y(14.6 * side, z1)) - 0.7
	var a := y - 3.5
	var b := y - 1.3
	var mid := (z0 + z1) * 0.5
	var deep := z0 - z1
	# Two panels under the windows, one over them, with open joints between.
	k.tile(T.TREAD, 0.1, 0.45, 0.2, 0.5).crate(Vector3(14.6 * side, (low + a) * 0.5, mid), Vector3(0.34, a - low, deep), SlopeKit.grey(0.4), Basis.IDENTITY, 9.0, 3)
	for h: float in [0.0, 1.0]:
		var z := mid + (h - 0.5) * deep * 0.5
		k.tile(T.CONCRETE).crate(Vector3(14.6 * side, (low + a) * 0.5, z), Vector3(0.52, a - low, deep * 0.5 - 0.05), POURED * rng.randf_range(0.82, 1.06), Basis.IDENTITY, 2.4, 2)
	k.crate(Vector3(14.6 * side, (b + y) * 0.5 + 0.03, mid), Vector3(0.52, y - b + 0.06, deep - 0.05), POURED * rng.randf_range(0.84, 1.0), Basis.IDENTITY, 2.4, 1)
	for face: float in [-1.0, 1.0]:
		var out := Vector3(side * face, 0, 0)
		var right := Vector3.UP.cross(out)
		var x := 14.6 * side + 0.05 * side * face
		# The windows: steel frames, four lights each. Some lit, some black, some smashed.
		const N := 4
		for n in N:
			var c := Vector3(x, (a + b) * 0.5, mid) + right * (n - 1.5) * (deep - 1.2) / N
			var hw := (deep - 1.2) / N * 0.5 - 0.05
			var hh := (b - a) * 0.5 - 0.07
			var luck := SlopePaint.speck(n + 4 * i + (20 if side > 0.0 else 0), 3, 55)
			if luck < 0.62:
				k.tile(T.LIGHT, 0.4, 0.4, 0.6, 0.6).face(c - right * hw + Vector3.UP * hh, c + right * hw + Vector3.UP * hh, c + right * hw - Vector3.UP * hh, c - right * hw - Vector3.UP * hh, Color(0.80, 0.96, 0.88) * (0.92 if luck < 0.4 else 0.62))
			elif luck < 0.80:
				k.tile(T.GLASS).face(c - right * hw + Vector3.UP * hh, c + right * hw + Vector3.UP * hh, c + right * hw - Vector3.UP * hh, c - right * hw - Vector3.UP * hh, SlopeKit.grey(0.9))
			else:
				k.tile(T.TREAD, 0.1, 0.45, 0.2, 0.5).face(c - right * hw + Vector3.UP * hh, c + right * hw + Vector3.UP * hh, c + right * hw - Vector3.UP * hh, c - right * hw - Vector3.UP * hh, SlopeKit.grey(0.25))
				for q in 5:      # teeth of glass left in the putty
					var g := TAU * (q + rng.randf_range(-0.3, 0.3)) / 5.0 + 0.4
					var edge := c + out * 0.02 + right * clampf(cos(g) * 1.6, -1.0, 1.0) * hw + Vector3.UP * clampf(sin(g) * 1.6, -1.0, 1.0) * hh
					var way := (c - edge) * rng.randf_range(0.15, 0.55)
					var over := way.cross(out).normalized() * rng.randf_range(0.2, 0.42)
					var f := p.fine.tile(T.ICE).vert(edge + over, SlopeKit.grey(0.40), Vector2(0, 0))
					p.fine.vert(edge + way, SlopeKit.grey(0.62), Vector2(0.5, 1))
					p.fine.vert(edge - over, SlopeKit.grey(0.40), Vector2(1, 0))
					p.fine.tri(f, f + 1, f + 2)
					p.fine.tri(f, f + 2, f + 1)
			k.tile(T.STEEL).bar(c + right * (hw + 0.05) - Vector3.UP * hh + out * 0.05, c + right * (hw + 0.05) + Vector3.UP * hh + out * 0.05, 0.10, 0.10, SlopeKit.grey(0.55), out, 0)
			p.fine.tile(T.STEEL).bar(c - right * hw + out * 0.03, c + right * hw + out * 0.03, 0.05, 0.06, SlopeKit.grey(0.5), Vector3.UP, 0)
			# What the sill has shed down the wall.
			if rng.randf() < 0.7:
				var w := rng.randf_range(0.15, 0.5)
				var o := Vector3(14.6 * side + 0.268 * side * face, a - 0.04, c.z)
				var tall := rng.randf_range(1.0, 3.2)
				var f := k.tile(T.CONCRETE, 0, 0, 0.6, 1).verts.size()
				for v: Array in [[-w, 0.0, 0.50], [w, 0.0, 0.50], [w * 0.6, -tall, 0.92], [-w * 0.5, -tall, 0.92]]:
					k.vert(o + right * (v[0] as float) + Vector3.UP * (v[1] as float), Color(1.0, 0.94, 0.86) * (v[2] as float), Vector2(0.5 + (v[0] as float), -(v[1] as float) / 3.2))
				k.tri(f, f + 1, f + 2)
				k.tri(f, f + 2, f + 3)
		k.tile(T.CONCRETE).bar(Vector3(14.6 * side + 0.28 * side * face, a + 0.02, z0 - 0.55), Vector3(14.6 * side + 0.28 * side * face, a + 0.02, z1 + 0.55), 0.24, 0.14, POURED)
		if face > 0.0:
			k.ridge(Vector3(14.92 * side, a + 0.09, z0 - 0.6), Vector3(14.92 * side, a + 0.09, z1 + 0.6), 0.11, 0.16, 6)
	# On the inside: conduit, a fuse board, and here and there a door.
	var inner := 14.33 * side
	var way := Vector3(-side, 0, 0)
	for h: float in [0.0, 0.16]:
		p.fine.tile(T.STEEL).rod(Vector3(inner - 0.05 * side, a - 0.45 - h, z0 - 0.5), Vector3(inner - 0.05 * side, a - 0.45 - h, z1 + 0.5), 0.04, 0.04, 4, SlopeKit.grey(0.75))
	var floor_y := maxf(p.snow_y(13.9 * side, mid + 0.6), p.snow_y(13.9 * side, mid - 0.6)) + 0.12
	if (i + (1 if side > 0.0 else 0)) % 2 == 1:
		var at := Vector3(inner - 0.05 * side, floor_y, mid)
		var right := Vector3.UP.cross(way)
		k.tile(T.PAINT).crate(at + Vector3.UP * 1.05, Vector3(0.08, 2.1, 1.0), Color(0.42, 0.66, 0.58), Basis.IDENTITY, 9.0)
		for e: float in [-0.55, 0.55]:
			k.tile(T.STEEL).bar(at + right * e, at + right * e + Vector3.UP * 2.15, 0.10, 0.16, SlopeKit.grey(0.6), way, 0)
		k.bar(at - right * 0.6 + Vector3.UP * 2.16, at + right * 0.6 + Vector3.UP * 2.16, 0.16, 0.10, SlopeKit.grey(0.6))
		p.fine.tile(T.STEEL).rod(at + way * 0.10 + right * 0.36 + Vector3.UP * 0.95, at + way * 0.10 + right * 0.20 + Vector3.UP * 0.95, 0.025, 0.025, 4, SlopeKit.grey(1.0))
		p.fine.tile(T.RUST).face(at + way * 0.046 - right * 0.5 + Vector3.UP * 0.34, at + way * 0.046 + right * 0.5 + Vector3.UP * 0.34, at + way * 0.046 + right * 0.5, at + way * 0.046 - right * 0.5, SlopeKit.grey(0.9))
		_warning(p.fine, at + way * 0.06 + Vector3.UP * 1.55, right, 0.21)
	else:
		var at := Vector3(inner - 0.12 * side, floor_y + 1.5, mid + 1.1)
		k.tile(T.PAINT).crate(at, Vector3(0.22, 0.9, 0.7), Color(0.62, 0.68, 0.66), Basis.IDENTITY, 9.0)
		_warning(p.fine, at + way * 0.125 + Vector3.UP * 0.05, Vector3.UP.cross(way), 0.20)
		p.fine.tile(T.STEEL).rod(at + Vector3.UP * 0.45, Vector3(at.x, a - 0.5, at.z), 0.035, 0.035, 4, SlopeKit.grey(0.7))


## A yellow triangle with a bolt of lightning in it.
static func _warning(k: SlopeKit, at: Vector3, right: Vector3, r: float) -> void:
	var out := right.cross(Vector3.UP)
	var up := Vector3.UP
	k.tile(T.PAINT, 0.35, 0.35, 0.65, 0.65)
	for q: Array in [[r * 1.28, SlopeKit.grey(0.12), 0.0], [r, Color(1.35, 1.02, 0.10), 0.006]]:
		var o: Vector3 = at + out * (q[2] as float)
		var h: float = q[0]
		var f := k.vert(o + up * h, q[1])
		k.vert(o + right * h * 0.92 - up * h * 0.6, q[1])
		k.vert(o - right * h * 0.92 - up * h * 0.6, q[1])
		k.tri(f, f + 1, f + 2)
	var o := at + out * 0.012
	k.face(o + right * r * 0.20 + up * r * 0.45, o + right * r * 0.32 + up * r * 0.45, o + right * r * 0.05 - up * r * 0.1, o - right * r * 0.22 - up * r * 0.1, SlopeKit.grey(0.10))
	k.face(o - right * r * 0.05 + up * r * 0.06, o + right * r * 0.26 + up * r * 0.06, o - right * r * 0.10 - up * r * 0.50, o - right * r * 0.13 - up * r * 0.50, SlopeKit.grey(0.10))


## The wheel the haul rope ran round: a grooved rim on spokes, its bearing on a
## braced stand, the motor beside it under a tin hood, a rail round it all.
static func _bullwheel(p: Prop, roof: Vector3) -> void:
	var k := p.k
	var steel := Color(1.0, 0.86, 0.76)
	var hub := Vector3(0, 15.0, 0)
	const N := 24
	var first := k.tile(T.RUST).verts.size()
	var lathe := [[4.72, 0.24], [4.72, 0.10], [4.44, 0.0], [4.72, -0.10], [4.72, -0.24], [4.18, -0.24], [4.18, 0.24], [4.72, 0.24]]
	for i in N + 1:
		var a := TAU * i / N
		for q in lathe.size():
			k.vert(hub + Vector3(cos(a) * lathe[q][0], lathe[q][1], sin(a) * lathe[q][0]), steel * [1.1, 0.95, 0.45, 0.95, 0.9, 0.6, 1.1, 1.1][q], Vector2(i % 2, q % 2))
	for i in N:
		for q in lathe.size() - 1:
			var v := first + i * lathe.size() + q
			k.tri(v, v + 1, v + lathe.size() + 1)
			k.tri(v, v + lathe.size() + 1, v + lathe.size())
	for i in 8:
		var d := Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0))
		k.tile(T.RUST).bar(hub + d * 0.5, hub + d * 4.22, 0.30, 0.13, steel, Vector3.UP, 0)
		k.bar(hub + d * 0.5 + Vector3.DOWN * 0.30, hub + d * 4.2 + Vector3.DOWN * 0.05, 0.07, 0.34, steel * 0.8, Vector3.UP, 0)
	k.tile(T.STEEL).loft([[hub + Vector3.UP * 0.55, 0.30, 0.30, SlopeKit.grey(0.9)], [hub + Vector3.UP * 0.35, 0.62, 0.62, SlopeKit.grey(0.7)], [hub + Vector3.DOWN * 0.45, 0.62, 0.62, SlopeKit.grey(0.5)], [hub + Vector3.DOWN * 0.7, 0.40, 0.40, SlopeKit.grey(0.4)]], 10)
	k.rod(Vector3(0, roof.y, 0), hub + Vector3.DOWN * 0.6, 0.34, 0.30, 8, SlopeKit.grey(0.7))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k.tile(T.RUST).bar(Vector3(2.0 * x, roof.y - 0.5, 1.7 * z), hub + Vector3(0.25 * x, -0.75, 0.25 * z), 0.22, 0.26, steel * 0.9)
			k.tile(T.CONCRETE).crate(Vector3(2.0 * x, roof.y - 0.2, 1.7 * z), Vector3(0.7, 0.7, 0.7), POURED, Basis.IDENTITY, 9.0)
			p.fine.stud(Vector3(2.0 * x + 0.24, roof.y + 0.16, 1.7 * z + 0.24), Vector3.UP, 0.06)
		k.tile(T.RUST).bar(Vector3(1.4 * x, lerpf(roof.y, 14.2, 0.40), -1.15), Vector3(1.4 * x, lerpf(roof.y, 14.2, 0.40), 1.15), 0.12, 0.16, steel * 0.8)
		k.bar(Vector3(-1.4, lerpf(roof.y, 14.2, 0.40), 1.15 * x), Vector3(1.4, lerpf(roof.y, 14.2, 0.40), 1.15 * x), 0.12, 0.16, steel * 0.8)
	# Motor, gearbox and the hood over them.
	var m := Vector3(5.0, roof.y + 0.05, -0.4)
	k.tile(T.CONCRETE).crate(m, Vector3(3.2, 0.7, 1.9), POURED * 0.9, Basis.IDENTITY, 3.0)
	k.tile(T.PAINT).tube([m + Vector3(-0.2, 1.0, 0), m + Vector3(1.4, 1.0, 0)], [0.58], 10, Color(0.36, 0.62, 0.70), T.PAINT)
	for i in 6:
		p.fine.tile(T.PAINT).tube([m + Vector3(0.05 + i * 0.22, 1.0, 0), m + Vector3(0.11 + i * 0.22, 1.0, 0)], [0.64], 10, Color(0.28, 0.50, 0.58), T.PAINT)
	k.tile(T.PAINT).crate(m + Vector3(-1.0, 0.95, 0), Vector3(1.1, 1.25, 1.2), Color(0.32, 0.56, 0.62), Basis.IDENTITY, 9.0)
	k.tile(T.STEEL).rod(m + Vector3(-1.0, 1.5, 0), m + Vector3(-1.0, 2.5, 0), 0.16, 0.16, 6, SlopeKit.grey(0.6))
	for x: float in [-1.45, 1.55]:
		for z: float in [-0.95, 0.95]:
			p.fine.tile(T.STEEL).rod(m + Vector3(x, 0.3, z), m + Vector3(x, 2.4 - 0.3 * z, z), 0.05, 0.05, 4, SlopeKit.grey(0.6))
	k.tile(T.STEEL).leaf(m + Vector3(-1.7, 2.75, -1.2), m + Vector3(1.8, 2.75, -1.2), m + Vector3(1.8, 2.1, 1.2), m + Vector3(-1.7, 2.1, 1.2), 4, 2, SlopeKit.grey(0.75), 0.4)
	k.blanket(m + Vector3(-1.6, 2.78, -1.1), Vector3(3.3, 0, 0), Vector3(0, -0.6, 2.2), 0.34, 3, 1, 0.1)
	# A handrail round the platform, one length of it hanging.
	var post := []
	for q: Vector2 in [Vector2(-3.4, 3.0), Vector2(0, 3.0), Vector2(3.4, 3.0), Vector2(7.2, 3.0), Vector2(7.2, -3.0), Vector2(3.4, -3.0), Vector2(0, -3.0), Vector2(-3.4, -3.0)]:
		post.append(Vector3(q.x, roof.y - 0.4, q.y))
	for i in post.size():
		var a: Vector3 = post[i]
		var b: Vector3 = post[(i + 1) % post.size()]
		k.tile(T.STEEL).rod(a, a + Vector3.UP * 1.6, 0.035, 0.035, 4, Color(1.1, 0.85, 0.2))
		for h: float in [1.0, 1.6]:
			k.rod(a + Vector3.UP * h, b + Vector3.UP * (h if i != 2 else h - 0.7), 0.032, 0.032, 4, Color(1.1, 0.85, 0.2))


## KILOWATT in glass tube on a steel frame. Each letter is bent from one or more
## tubes; a few have gone out, though never enough of a letter to lose it.
static func _sign(p: Prop, foot: Vector3, way: float) -> void:
	var k := p.k
	var steel := SlopeKit.grey(0.55)
	const WIDE := 1.62
	const HIGH := 2.35
	const STEP := 1.95
	var right := Vector3(way, 0, 0)
	var out := Vector3(0, 0, way)
	var base := foot + Vector3.UP * 0.55
	for y: float in [-0.12, HIGH * 0.5, HIGH + 0.12]:
		k.tile(T.STEEL).bar(base - right * STEP * 4.05 + Vector3.UP * y, base + right * STEP * 4.05 + Vector3.UP * y, 0.10, 0.12, steel, Vector3.UP, 3, 3.0)
	for i in 9:
		var x := right * (i - 4) * STEP
		k.tile(T.STEEL).bar(base + x - Vector3.UP * 1.1, base + x + Vector3.UP * (HIGH + 0.12), 0.10, 0.10, steel, out, 0)
		if i % 2 == 0:
			k.bar(base + x - out * 1.7 - Vector3.UP * 1.1, base + x + Vector3.UP * HIGH * 0.8, 0.09, 0.09, steel * 0.8, Vector3.UP, 0)
	k.ridge(base - right * STEP * 4.0 + Vector3.UP * (HIGH + 0.18), base + right * STEP * 4.0 + Vector3.UP * (HIGH + 0.18), 0.09, 0.15, 14)
	var letters := {
		"K": [[[0, 0], [0, 1]], [[1, 1], [0.08, 0.48], [1, 0]]],
		"I": [[[0.5, 0], [0.5, 1]], [[0.18, 1], [0.82, 1]], [[0.18, 0], [0.82, 0]]],
		"L": [[[0, 1], [0, 0], [0.95, 0]]],
		"O": [[[0.5, 1], [0.12, 0.88], [0, 0.5], [0.12, 0.12], [0.5, 0]], [[0.5, 0], [0.88, 0.12], [1, 0.5], [0.88, 0.88], [0.5, 1]]],
		"W": [[[0, 1], [0.24, 0], [0.5, 0.66]], [[0.5, 0.66], [0.76, 0], [1, 1]]],
		"A": [[[0, 0], [0.5, 1], [1, 0]], [[0.2, 0.36], [0.8, 0.36]]],
		"T": [[[0, 1], [1, 1]], [[0.5, 0.96], [0.5, 0]]],
	}
	var word := "KILOWATT"
	for i in word.length():
		var strokes: Array = letters[word[i]]
		for j in strokes.size():
			# There are two tubes side by side; it is the inner of them that fails first.
			for lane in 2:
				var dead := lane == 1 and (i * 3 + j) in [1, 9, 12, 18, 22]
				var pts := []
				for q: Array in strokes[j]:
					var at := Vector2((q[0] - 0.5) * (WIDE - lane * 0.26), (q[1] - 0.5) * (HIGH - lane * 0.26))
					pts.append(base + right * ((i - 3.5) * STEP + at.x) + Vector3.UP * (HIGH * 0.5 + at.y) + out * 0.16)
				if dead:
					k.tile(T.STEEL).tube(pts, [0.05], 4, SlopeKit.grey(0.5))
				else:
					var c := Color(0.32, 1.30, 1.10) if lane == 0 else Color(0.80, 1.45, 1.35)
					k.tile(T.LIGHT, 0.4, 0.4, 0.6, 0.6).tube(pts, [0.075], 4, c)
				for q in pts.size():
					p.fine.tile(T.STEEL).rod(pts[q], pts[q] - out * 0.16, 0.02, 0.02, 3, SlopeKit.grey(0.7))


# --- The ropeway -----------------------------------------------------------------------

## Pylons down the shortcut, cables up to the station roof, dead cabins.
static func cableway(view: CourseView, trail: Trail, station_s: float) -> void:
	var tops: Array[Vector3] = []
	for s: float in [560.0, 650.0, 740.0, 830.0]:
		var u := trail.centre_at(clampf(s, trail.from_s(), trail.to_s())) - 15.0
		tops.append(_pylon(view, s, u))
	tops.append(view.frame(station_s, 0).origin + Vector3.UP * 15.5)
	var tints := [Color(1.10, 0.26, 0.20), Color(0.26, 0.58, 0.88), Color(1.15, 0.86, 0.24)]
	for i in tops.size() - 1:
		var across := (tops[i + 1] - tops[i]).cross(Vector3.UP).normalized() * 2.6
		for side: float in [-1.0, 1.0]:
			var p := Prop.new(view, Transform3D(Basis.IDENTITY, tops[i].lerp(tops[i + 1], 0.5)), i * 2 + int(side))
			p.tone = Color.WHITE
			p.soil = -100.0
			var pts := []
			for j in 13:
				var t := j / 12.0
				pts.append(tops[i].lerp(tops[i + 1], t) + across * side + Vector3.DOWN * sin(t * PI) * 4.0 - p.xf.origin)
			p.k.tile(T.STEEL).tube(pts, [0.05], 3, SlopeKit.grey(0.30))
			var k := 3 if side > 0.0 else 6
			var t := k / 8.0
			var at := tops[i].lerp(tops[i + 1], t) + across * side + Vector3.DOWN * sin(t * PI) * 4.0 - p.xf.origin
			var along := (tops[i + 1] - tops[i])
			var face := Basis(Vector3.UP, atan2(-along.x, -along.z))
			_cabin(p, Transform3D(face, at), tints[(i + k) % 3], (i + k) % 3)
			p.done()


## A lattice mast on four concrete feet, a cross-arm at its head, and on each end
## of that a rocker of small wheels for the rope to run over. Gives back its head.
static func _pylon(view: CourseView, s: float, u: float) -> Vector3:
	var p := view.prop(s, u, 0.0, int(s))
	var k := p.k
	var zinc := Color(0.92, 0.92, 0.98)
	const TOP := 17.0
	const FEET := 1.55
	p.soil = 1.4
	var at := func(y: float, i: int) -> Vector3:
		var h := lerpf(FEET, 0.42, y / TOP)
		return Vector3(h * (1.0 if i == 0 or i == 3 else -1.0), y, h * (1.0 if i < 2 else -1.0))
	var rows := [0.7, 3.2, 5.6, 7.9, 10.0, 11.9, 13.7, 15.4, TOP]
	for i in 4:
		var foot: Vector3 = at.call(0.0, i)
		var ground := p.snow_y(foot.x, foot.z)
		k.tile(T.CONCRETE).loft([[Vector3(foot.x, ground + 0.50, foot.z), 0.40, 0.40, SlopeKit.grey(1.1)], [Vector3(foot.x, ground + 0.42, foot.z), 0.46, 0.46, SlopeKit.grey(1.0)], [Vector3(foot.x, ground - 0.8, foot.z), 0.62, 0.62, SlopeKit.grey(0.8)]], 4, true, false, 0.5)
		p.mound(foot.x, foot.z, 0.42, 0.24, 0.6, 7)
		# Legs of angle iron.
		var a := Vector3(foot.x, ground + 0.45, foot.z)
		var b: Vector3 = at.call(TOP, i)
		k.tile(T.STEEL).bar(a, b, 0.17, 0.17, zinc, Vector3(foot.x, 0, 0).normalized(), 0, 3.0)
		p.fine.tile(T.STEEL).crate(Vector3(foot.x, ground + 0.52, foot.z), Vector3(0.42, 0.05, 0.42), zinc * 0.7, Basis.IDENTITY, 9.0)
		for j in rows.size() - 1:
			var y0: float = rows[j]
			var y1: float = rows[j + 1]
			var n := (i + 1) % 4
			k.tile(T.STEEL).bar(at.call(y0, i), at.call(y1, n), 0.07, 0.05, zinc * 0.85, Vector3.UP, 0, 9.0)
			p.fine.tile(T.STEEL).bar(at.call(y0, n), at.call(y1, i), 0.07, 0.05, zinc * 0.80, Vector3.UP, 0, 9.0)
			k.bar(at.call(y1, i), at.call(y1, n), 0.08, 0.08, zinc * 0.9, Vector3.UP, 0, 9.0)
	_ladder(p.fine, Vector3(0, 1.4, FEET + 0.05), Vector3(0, TOP + 0.6, 0.50), Vector3.RIGHT, 0.42, Color(1.1, 0.86, 0.25), 0.5)
	_warning(p.fine, Vector3(-0.62, 2.9, FEET - 0.12), Vector3.RIGHT, 0.26)
	# The cross-arm: a braced girder, with a grating to stand on.
	k.truss(Vector3(-3.4, TOP + 0.12, 0), Vector3(3.4, TOP + 0.12, 0), 0.62, 0.62, 7, 0.055, zinc, Vector3.BACK)
	for x: float in [-1.0, 1.0]:
		k.tile(T.STEEL).bar(Vector3(0.40 * x, TOP - 2.2, 0), Vector3(2.7 * x, TOP - 0.2, 0), 0.10, 0.12, zinc * 0.85, Vector3.UP, 0)
		var o := Vector3(2.6 * x, TOP + 0.62, 0)
		k.tile(T.STEEL).bar(Vector3(o.x, TOP + 0.3, 0), o + Vector3.UP * 0.1, 0.16, 0.20, zinc * 0.7, Vector3.RIGHT)
		for q: float in [-1.0, 1.0]:
			k.tile(T.STEEL).bar(o + Vector3(0.10 * q, 0.02, -1.35), o + Vector3(0.10 * q, 0.02, 1.35), 0.04, 0.20, zinc * 0.75, Vector3.UP, 3, 3.0)
		for i in 4:
			var c := o + Vector3(0, 0.12, (i - 1.5) * 0.78)
			k.tile(T.TREAD, 0, 0, 0.5, 0.5).tube([c - Vector3.RIGHT * 0.09, c - Vector3.RIGHT * 0.03, c + Vector3.RIGHT * 0.03, c + Vector3.RIGHT * 0.09], [0.31, 0.25, 0.25, 0.31], 9, SlopeKit.grey(1.0), T.STEEL)
		k.ridge(Vector3(0.9 * x, TOP + 0.44, 0), Vector3(3.3 * x, TOP + 0.44, 0), 0.30, 0.20, 4)
		p.fine.icicles(Vector3(0.6 * x, TOP - 0.2, 0.3), Vector3(3.4 * x, TOP - 0.2, 0.3), 7, 0.7)
	p.fine.tile(T.STEEL).bar(Vector3(-2.9, TOP + 0.35, 0.72), Vector3(2.9, TOP + 0.35, 0.72), 0.55, 0.05, zinc * 0.6)
	for x: float in [-2.9, -1.0, 1.0, 2.9]:
		p.fine.rod(Vector3(x, TOP + 0.35, 0.96), Vector3(x, TOP + 1.4, 0.96), 0.025, 0.025, 3, Color(1.1, 0.86, 0.25))
	p.fine.rod(Vector3(-2.9, TOP + 1.4, 0.96), Vector3(2.9, TOP + 1.4, 0.96), 0.025, 0.025, 3, Color(1.1, 0.86, 0.25))
	p.done()
	view.field.add_obstacle(p.xf.origin.x, p.xf.origin.z, 2.0)
	return p.xf * Vector3(0, TOP + 0.6 + 0.43, 0)


## A four-seat cabin hung from the rope by its arm. `state`: 0 lit, 1 dark, 2 with
## a window gone and the door ajar.
static func _cabin(p: Prop, xf: Transform3D, tint: Color, state: int) -> void:
	var k := SlopeKit.new(int(xf.origin.x) + 5)
	var f := SlopeKit.new(int(xf.origin.x) + 6)
	const Y := -4.1        # its floor, below the rope
	var dark := SlopeKit.grey(0.22)
	# The shell, its corners rounded, tucked in at foot and roof.
	var rows := [[2.24, 0.56, 0.86, 1.0], [2.12, 0.80, 1.12, 1.05], [1.86, 0.93, 1.27, 1.0], [0.92, 0.96, 1.31, 1.0], [0.88, 0.99, 1.34, 0.62], [0.80, 0.99, 1.34, 1.0], [0.20, 0.93, 1.27, 0.85], [0.0, 0.76, 1.08, 0.6]]
	k.tile(T.PAINT)
	var ring := func(r: Array) -> Array[Vector3]:
		var out: Array[Vector3] = []
		for q in 4:
			var c := Vector2(1 if q in [0, 3] else -1, 1 if q < 2 else -1)
			for m in 3:
				var a := q * PI * 0.5 + (m + 0.5) * PI / 6.0
				var cut := 0.30
				out.append(Vector3(c.x * (r[1] - cut) + cos(a) * cut, Y + r[0], c.y * (r[2] - cut) + sin(a) * cut))
		return out
	for i in rows.size() - 1:
		var a: Array[Vector3] = ring.call(rows[i])
		var b: Array[Vector3] = ring.call(rows[i + 1])
		for j in 12:
			var n := (j + 1) % 12
			k.face(a[n], a[j], b[j], b[n], tint * (rows[i][3] as float) * (0.55 if i == 3 else 1.0))
	var roof: Array[Vector3] = ring.call(rows[0])
	var hub := k.vert(Vector3(0, Y + 2.30, 0), tint, Vector2(0.5, 0.5))
	for q in roof:
		k.vert(q, tint, Vector2(0.5 + q.x * 0.5, 0.5 + q.z * 0.4))
	for j in 12:
		k.tri(hub, hub + 1 + (j + 1) % 12, hub + 1 + j)
	k._face_up(hub, Vector3.UP)
	var under: Array[Vector3] = ring.call(rows[-1])
	k.tile(T.STEEL)
	var low := k.vert(Vector3(0, Y, 0), dark)
	for q in under:
		k.vert(q, dark)
	for j in 12:
		k.tri(low, low + 1 + j, low + 1 + (j + 1) % 12)
	k._face_up(low, Vector3.DOWN)
	# Windows all round, in rubber, two to a side with the door's seam between.
	for q in 4:
		var out := Basis(Vector3.UP, q * PI * 0.5) * Vector3.BACK
		var right := Vector3.UP.cross(out)
		var long := q % 2 == 1
		var reach := (0.955 if long else 1.305)
		for n in (2 if long else 1):
			var half := 0.42 if long else 0.52
			var mid := out * reach + right * ((n - 0.5) * 0.98 if long else 0.0) + Vector3.UP * (Y + 1.38)
			var hh := Vector3.UP * 0.38
			var w := right * half
			k.tile(T.TREAD, 0.1, 0.45, 0.2, 0.5).face(mid - w * 1.12 + hh * 1.14, mid + w * 1.12 + hh * 1.14, mid + w * 1.12 - hh * 1.14, mid - w * 1.12 - hh * 1.14, SlopeKit.grey(0.35))
			mid += out * 0.012
			if state == 0:
				k.tile(T.LIGHT, 0.4, 0.4, 0.6, 0.6).face(mid - w + hh, mid + w + hh, mid + w - hh, mid - w - hh, Color(0.98, 0.84, 0.52))
				# Seat backs against the light.
				k.tile(T.CLOTH, 0.4, 0.4, 0.6, 0.6).face(mid + out * 0.004 - w * 0.86 - hh * 0.35, mid + out * 0.004 + w * 0.86 - hh * 0.35, mid + out * 0.004 + w * 0.92 - hh, mid + out * 0.004 - w * 0.92 - hh, Color(0.30, 0.20, 0.14))
			elif state == 2 and n == 1:
				k.tile(T.TREAD, 0.1, 0.45, 0.2, 0.5).face(mid - w + hh, mid + w + hh, mid + w - hh, mid - w - hh, SlopeKit.grey(0.12))
			else:
				k.tile(T.GLASS).face(mid - w + hh, mid + w + hh, mid + w - hh, mid - w - hh, SlopeKit.grey(1.1))
		if long:
			for x: float in [-0.95, 0.0, 0.95]:
				f.tile(T.TREAD, 0.1, 0.45, 0.2, 0.5).bar(out * 0.985 + right * x + Vector3.UP * (Y + 0.18), out * 0.965 + right * x + Vector3.UP * (Y + 1.95), 0.03, 0.03, SlopeKit.grey(0.5), out, 0)
			f.tile(T.STEEL).bar(out * 1.02 + right * 0.10 + Vector3.UP * (Y + 0.72), out * 1.02 + right * 0.10 + Vector3.UP * (Y + 0.95), 0.05, 0.05, SlopeKit.grey(1.0), out)
			# A rack for skis.
			for h: float in [0.30, 0.68]:
				f.tile(T.STEEL).rod(out * 1.09 - right * 0.95 + Vector3.UP * (Y + h), out * 1.09 - right * 0.30 + Vector3.UP * (Y + h), 0.025, 0.025, 4, SlopeKit.grey(0.8))
		else:
			f.tile(T.PAINT, 0.3, 0.3, 0.7, 0.7).face(out * 1.345 - right * 0.24 + Vector3.UP * (Y + 0.76), out * 1.345 + right * 0.24 + Vector3.UP * (Y + 0.76), out * 1.325 + right * 0.24 + Vector3.UP * (Y + 0.36), out * 1.325 - right * 0.24 + Vector3.UP * (Y + 0.36), Color(1.2, 1.16, 1.05))
	# The arm bends out and round to a grip that bites on the rope.
	k.tile(T.STEEL).tube([Vector3(0, Y + 2.25, 0), Vector3(0, Y + 2.75, 0), Vector3(0.34, Y + 3.2, 0), Vector3(0.34, -0.25, 0), Vector3(0.10, 0.02, 0)], [0.07], 6, SlopeKit.grey(0.75))
	k.crate(Vector3(0, Y + 2.34, 0), Vector3(0.50, 0.12, 0.80), SlopeKit.grey(0.6), Basis.IDENTITY, 9.0)
	k.crate(Vector3(0.02, 0.06, 0), Vector3(0.22, 0.24, 0.56), SlopeKit.grey(0.5), Basis.IDENTITY, 9.0)
	for z: float in [-0.2, 0.2]:
		f.tile(T.STEEL).tube([Vector3(-0.08, 0.20, z), Vector3(0.10, 0.20, z)], [0.09], 6, SlopeKit.grey(0.8), T.STEEL)
	k.blanket(Vector3(-0.62, Y + 2.20, -0.95), Vector3(1.24, 0, 0), Vector3(0, 0, 1.9), 0.24, 2, 2, 0.12)
	f.icicles(Vector3(-0.85, Y + 0.04, 1.1), Vector3(0.85, Y + 0.04, 1.1), 5, 0.5)
	p.k.append(k, xf)
	p.fine.append(f, xf)
