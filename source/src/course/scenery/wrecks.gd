class_name Wrecks
extends RefCounted
## The Scrapyard's dead machinery.

const T := SlopePaint.Tile
const IRON := Color(0.46, 0.44, 0.45)

## What has become of a machine. FLAT ones have had their cab pressed in, so that
## others could be stacked on them.
enum State { PARKED, STRIPPED, WRECKED, FLAT }


# --- A piste machine ---------------------------------------------------------------

## Built once for each colour and state, then stamped: [body, trim, snow, the plain
## shape that stands in for it from afar].
## It faces -Z and stands on y = 0; the deck others can be stacked on is at DECK.
const DECK := 2.24


static func _cat(made: Dictionary, tint: Color, state: State) -> Array:
	var key := [tint, state]
	if made.has(key):
		return made[key]
	var k := SlopeKit.new(int(tint.r * 90.0) + state * 7 + 3)
	var f := SlopeKit.new(int(tint.b * 90.0) + state * 7 + 4)
	var w := SlopeKit.new(state + 5)
	var rust: float = [0.35, 0.75, 1.0, 1.0][state]
	var paint := tint.lerp(Color(0.92, 0.88, 0.84), 0.12 + 0.12 * rust)      # bleached by years of sun
	for x: float in [-1.0, 1.0]:
		var shed := state == State.STRIPPED and x > 0.0 or state == State.WRECKED and x < 0.0
		_running_gear(k, f, x, shed)
		# Fender over the track, bent down where something has been.
		var sag := 0.28 if state == State.WRECKED and x > 0.0 else 0.0
		k.tile(T.PAINT)
		k.leaf(Vector3(1.0 * x, 1.50, -2.35), Vector3(2.28 * x, 1.46 - sag, -2.45), Vector3(2.28 * x, 1.46, 2.75), Vector3(1.0 * x, 1.50, 2.75), 1, 3, paint * 0.92, 0.35)
		k.bar(Vector3(2.28 * x, 1.42 - sag, -2.45), Vector3(2.28 * x, 1.42, 2.75), 0.05, 0.12, paint * 0.8, Vector3.UP, 3)
		w.blanket(Vector3(1.25 if x > 0.0 else -2.25, 1.50, 0.35), Vector3(1.0, 0, 0), Vector3(0, 0, 2.3), 0.26, 2, 3, 0.10)
	# The hull between the tracks, a bumper, a tow hitch.
	k.tile(T.PAINT).crate(Vector3(0, 1.0, 0.1), Vector3(2.0, 0.95, 5.3), IRON * 1.1, Basis.IDENTITY, 2.4, 1)
	k.tile(T.STEEL).bar(Vector3(-1.3, 0.95, -2.62), Vector3(1.3, 0.95, -2.62), 0.18, 0.30, IRON)
	f.bar(Vector3(0, 0.9, 2.7), Vector3(0, 0.9, 3.15), 0.30, 0.16, IRON)
	_engine(k, f, w, paint, rust, state)
	var c := SlopeKit.new(state + 11)
	var cf := SlopeKit.new(state + 12)
	_cab(c, cf, paint, rust, state)
	_press(c, state)
	_press(cf, state)
	k.append(c)
	f.append(cf)
	if state == State.PARKED or state == State.WRECKED:
		_blade(k, f, w, paint, rust, state == State.WRECKED)
	else:      # only its push arms are left
		for x: float in [-0.75, 0.75]:
			k.tile(T.RUST).bar(Vector3(x, 0.72, -2.5), Vector3(x * 1.1, 0.30, -3.5), 0.16, 0.22, SlopeKit.grey(1.0))
	if state != State.FLAT:
		w.blanket(Vector3(-1.12, 3.33 if state != State.WRECKED else 3.12, -1.50), Vector3(2.24, 0, 0), Vector3(0, 0, 1.6), 0.34, 3, 2, 0.14)
	made[key] = [k, f, w, _shape(paint, state)]
	return made[key]


## What the years, or the crane, have done to a cab.
static func _press(kit: SlopeKit, state: State) -> void:
	for i in kit.verts.size():
		var v := kit.verts[i]
		var up := maxf(v.y - 1.45, 0.0)
		match state:
			State.WRECKED:
				v += Vector3(up * 0.24 + 0.07 * sin(v.z * 3.0) * up, -0.13 * up * (1.0 + 0.6 * sin(v.x * 2.0)), 0.10 * up)
			State.FLAT:
				v.y = 1.45 + up * 0.385
				v.x *= 1.0 + 0.10 * sin(up * 2.6)
				v.z += 0.06 * sin(v.x * 4.0) * up
		kit.verts[i] = v


## The same machine in a couple of hundred triangles, for beyond sixty metres.
static func _shape(paint: Color, state: State) -> SlopeKit:
	var k := SlopeKit.new(9)
	var worn := paint.lerp(Color(0.62, 0.42, 0.32), 0.10 if state == State.PARKED else 0.24)
	for x: float in [-1.0, 1.0]:
		var shed := state == State.STRIPPED and x > 0.0 or state == State.WRECKED and x < 0.0
		var side: Array[Vector2] = [Vector2(-3.18, 0.7), Vector2(-2.6, 1.33), Vector2(2.6, 1.33), Vector2(3.18, 0.7), Vector2(2.6, 0.08), Vector2(-2.6, 0.08)]
		var a := 1.05 * x
		var b := 2.25 * x
		if not shed:
			for i in 6:
				var q := side[i]
				var r := side[(i + 1) % 6]
				var first := k.tile(T.TREAD).verts.size()
				k.face(Vector3(a, q.y, q.x), Vector3(b, q.y, q.x), Vector3(b, r.y, r.x), Vector3(a, r.y, r.x), SlopeKit.grey(1.1))
				k._face_up(first, Vector3(0, (q.y + r.y) * 0.5 - 0.7, (q.x + r.x) * 0.25))
		b = (2.05 if shed else 2.22) * x
		var f := k.tile(T.STEEL).verts.size()
		k.face(Vector3(b, 1.0, -2.95), Vector3(b, 1.0, 2.95), Vector3(b, 0.2, 2.7), Vector3(b, 0.2, -2.7), SlopeKit.grey(0.48))
		k._face_up(f, Vector3(x, 0, 0))
		k.tile(T.PAINT).bar(Vector3(1.64 * x, 1.45, -2.45), Vector3(1.64 * x, 1.45, 2.75), 1.28, 0.10, worn * 0.92, Vector3.UP, 3, 9.0)
	k.tile(T.PAINT).crate(Vector3(0, 1.0, 0.1), Vector3(2.0, 0.95, 5.3), IRON * 1.1, Basis.IDENTITY, 9.0, 1)
	if state == State.STRIPPED:
		k.tile(T.RUST).crate(Vector3(0, 1.82, 1.45), Vector3(1.1, 0.66, 1.8), SlopeKit.grey(1.0), Basis.IDENTITY, 9.0, 2)
	else:
		k.tile(T.PAINT).crate(Vector3(0, 1.84, 1.58), Vector3(2.56, 0.76, 2.42), worn, Basis.IDENTITY, 9.0, 2)
	if state != State.FLAT:
		k.tile(T.RUST).rod(Vector3(0.95, 2.05, 0.62), Vector3(1.0 if state != State.WRECKED else 1.3, 3.85, 0.70), 0.10, 0.10, 3)
	var c := SlopeKit.new(1)
	var lo := [Vector3(1.44, 1.45, -2.16), Vector3(-1.44, 1.45, -2.16), Vector3(-1.44, 1.45, 0.36), Vector3(1.44, 1.45, 0.36)]
	var sill := [Vector3(1.44, 2.20, -2.30), Vector3(-1.44, 2.20, -2.30), Vector3(-1.44, 2.20, 0.32), Vector3(1.44, 2.20, 0.32)]
	var top := [Vector3(1.20, 3.40, -1.64), Vector3(-1.20, 3.40, -1.64), Vector3(-1.20, 3.42, 0.14), Vector3(1.20, 3.42, 0.14)]
	for i in 4:
		var j := (i + 1) % 4
		c.tile(T.PAINT).face(sill[i], sill[j], lo[j], lo[i], worn)
		if i == 2:
			c.face(top[i], top[j], sill[j], sill[i], worn * 0.95)
		elif state == State.PARKED:
			c.tile(T.GLASS).face(top[i], top[j], sill[j], sill[i], SlopeKit.grey(1.1))
		else:
			c.tile(T.TREAD, 0.1, 0.45, 0.2, 0.5).face(top[i], top[j], sill[j], sill[i], SlopeKit.grey(0.6))
		c.tile(T.PAINT).bar(sill[i], top[i], 0.15, 0.15, paint, Vector3.BACK, 0, 9.0)
	c.bar((sill[0] + sill[3]) * 0.5 + Vector3(0.02, 0, 0), (top[0] + top[3]) * 0.5 + Vector3(0.02, 0, 0), 0.13, 0.10, paint, Vector3.RIGHT, 0, 9.0)
	c.bar((sill[1] + sill[2]) * 0.5 - Vector3(0.02, 0, 0), (top[1] + top[2]) * 0.5 - Vector3(0.02, 0, 0), 0.13, 0.10, paint, Vector3.RIGHT, 0, 9.0)
	c.face(top[2], top[1], top[0], top[3], paint * 1.05)
	c._face_up(c.verts.size() - 4, Vector3.UP)
	_press(c, state)
	k.append(c)
	if state == State.PARKED or state == State.WRECKED:
		for face in 2:
			var f := k.tile(T.PAINT if face == 0 else T.STEEL).verts.size()
			for i in 4:
				var x: float = [-2.5, -1.5, 1.5, 2.5][i]
				for j in 3:
					k.vert(Vector3(x, [1.50, 0.80, 0.14][j], -3.95 + [-0.10, 0.18, -0.16][j] - (0.42 if i in [0, 3] else 0.0) + face * 0.07), paint.lerp(Color(0.85, 0.62, 0.46), [0.0, 0.2, 0.8][j]) if face == 0 else SlopeKit.grey(0.55), Vector2(i % 2, j * 0.5))
			for i in 3:
				for j in 2:
					var q := f + i * 3 + j
					k.tri(q, q + 1, q + 4)
					k.tri(q, q + 4, q + 3)
			k._face_up(f, Vector3.FORWARD if face == 0 else Vector3.BACK)
			if state == State.WRECKED:
				k.pose(f, Transform3D(Basis(Vector3.BACK, -0.16) * Basis(Vector3.UP, 0.14), Vector3(0.25, 0.05, 0.3)))
		k.tile(T.STEEL).bar(Vector3(0, 0.7, -2.5), Vector3(0, 0.6, -3.75), 1.6, 0.25, IRON, Vector3.UP, 0, 9.0)
	return k


## The snow on it, as plain blocks, for the plain shape.
static func _shape_snow(k: SlopeKit, xf: Transform3D, state: State) -> void:
	var first := k.tile(T.SNOW).verts.size()
	for x: float in [-1.0, 1.0]:
		k.crate(Vector3(1.72 * x, 1.60, 1.5), Vector3(1.05, 0.24, 2.4), SlopeKit.grey(0.98), Basis.IDENTITY, 9.0, 2)
	if state != State.STRIPPED:
		k.crate(Vector3(0, 2.36, 1.56), Vector3(2.4, 0.30, 2.3), Color.WHITE, Basis.IDENTITY, 9.0, 2)
	if state != State.FLAT:
		k.crate(Vector3(0.0 if state != State.WRECKED else 0.4, 3.50 if state != State.WRECKED else 3.24, -0.70), Vector3(2.3, 0.28, 1.65), Color.WHITE, Basis.IDENTITY, 9.0, 2)
	k.pose(first, xf)


## A sheet of painted steel, corners clockwise from the top left. Rust eats in
## from its lower edge, where the wet stands, and weeps down from its bolts.
static func _panel(k: SlopeKit, f: SlopeKit, q: Array, paint: Color, rust: float, back := true) -> void:
	var rng := k.rng
	var n: Vector3 = (q[3] - q[0]).cross(q[1] - q[0]).normalized()
	var wide: float = q[0].distance_to(q[1])
	var tall: float = q[0].distance_to(q[3])
	var part := rng.randf_range(0.0, 0.4)
	k.tile(T.PAINT, part, part, part + 0.6, part + 0.6)
	k.face(q[0], q[1], q[2], q[3], paint * rng.randf_range(0.92, 1.05))
	if back:
		k.tile(T.STEEL).face(q[1] + n * -0.03, q[0] + n * -0.03, q[3] + n * -0.03, q[2] + n * -0.03, SlopeKit.grey(0.35))
	var cols := maxi(roundi(wide / 0.55), 2)
	var first := k.tile(T.RUST).verts.size()
	for i in cols + 1:
		var t := float(i) / cols
		var bite := minf(rng.randf_range(0.03, 0.40) * rust, 0.8) * minf(1.0, 0.75 / tall + 0.25)
		k.vert(q[3].lerp(q[2], t).lerp(q[0].lerp(q[1], t), bite) + n * 0.012, Color(1.05, 0.95, 0.90), Vector2(i % 2, 0.2))
		k.vert(q[3].lerp(q[2], t) + n * 0.012, SlopeKit.grey(0.80), Vector2(i % 2, 0.8))
	for i in cols:
		var v := first + i * 2
		k.tri(v, v + 1, v + 3)
		k.tri(v, v + 3, v + 2)
	k._face_up(first, n)
	# Bolts along the top, each with its run of rust.
	for i in cols:
		var t := (i + 0.5) / cols
		var at: Vector3 = q[0].lerp(q[1], t).lerp(q[3].lerp(q[2], t), 0.07 / tall)
		f.stud(at, n, 0.028, Color(0.52, 0.42, 0.36))
		if rng.randf() < 0.35 + 0.5 * rust:
			var along: Vector3 = (q[1] - q[0]).normalized() * rng.randf_range(0.02, 0.05)
			var down: Vector3 = (q[3] - q[0]).normalized() * tall * rng.randf_range(0.15, 0.55)
			var v := f.tile(T.RUST).verts.size()
			f.vert(at - along + n * 0.014, SlopeKit.grey(1.0), Vector2(0.2, 0.2))
			f.vert(at + along + n * 0.014, SlopeKit.grey(1.0), Vector2(0.5, 0.2))
			f.vert(at + down + n * 0.014, SlopeKit.grey(1.1), Vector2(0.35, 0.9))
			f.tri(v, v + 1, v + 2)
			f._face_up(v, n)


## Sprocket, idler, road wheels on rubber, and the belt with its cleats.
static func _running_gear(k: SlopeKit, f: SlopeKit, x: float, shed: bool) -> void:
	var mid := 1.65 * x
	for i in 6:
		var z := -2.55 + i * 1.02
		var end := i == 0 or i == 5
		var r := 0.50 if end else 0.42
		var c := Vector3(mid, 0.70 if end else 0.56, z)
		if shed and i == 2:
			k.tile(T.STEEL).rod(c - Vector3.RIGHT * 0.5 * x, c + Vector3.RIGHT * 0.15 * x, 0.10, 0.10, 5, IRON)
			continue
		k.tile(T.STEEL if end else T.TREAD).tube([c - Vector3.RIGHT * 0.34, c + Vector3.RIGHT * 0.34], [r], 9, SlopeKit.grey(0.62 if end else 0.85), T.STEEL)
		f.tile(T.PAINT).tube([c + Vector3.RIGHT * 0.33 * x, c + Vector3.RIGHT * 0.40 * x], [r * 0.60, r * 0.42], 8, Color(0.85, 0.78, 0.66), T.RUST)
		if i == 5:
			for n in 9:
				var a := TAU * n / 9.0
				f.tile(T.STEEL).bar(c + Vector3(0, cos(a), sin(a)) * 0.45, c + Vector3(0, cos(a), sin(a)) * 0.60, 0.5, 0.10, SlopeKit.grey(0.6), Vector3.RIGHT, 0)
	k.tile(T.STEEL).bar(Vector3(mid - 0.42 * x, 0.72, -2.5), Vector3(mid - 0.42 * x, 0.72, 2.5), 0.12, 0.36, IRON * 0.8, Vector3.UP, 3)
	if shed:
		return
	var path: Array[Vector3] = []
	const R := 0.65
	for i in 5:
		path.append(Vector3(mid, 0.05, lerpf(2.5, -2.5, i / 4.0)))
	for i in range(1, 5):
		var a := PI * i / 5.0
		path.append(Vector3(mid, 0.70 - cos(a) * R, -2.55 - sin(a) * R))
	for i in 5:
		path.append(Vector3(mid, 1.35 - 0.07 * sin(PI * i / 4.0), lerpf(-2.5, 2.5, i / 4.0)))
	for i in range(1, 5):
		var a := PI * i / 5.0
		path.append(Vector3(mid, 0.70 + cos(a) * R, 2.55 + sin(a) * R))
	path.append(path[0])
	_belt(k, f, path, Vector3.RIGHT * 0.60, -1.0)


## Rubber belting with steel cleats across it. `half` reaches to one edge of it,
## `out` says on which side the cleats are.
static func _belt(k: SlopeKit, f: SlopeKit, path: Array[Vector3], half: Vector3, out: float) -> void:
	var run := 0.0
	for i in path.size() - 1:
		var a := path[i]
		var b := path[i + 1]
		var n := (b - a).cross(half).normalized() * out
		var first := k.tile(T.TREAD).verts.size()
		for q: Array in [[a, -1.0, 0.0], [a, 1.0, 0.0], [b, 1.0, 1.0], [b, -1.0, 1.0]]:
			k.vert((q[0] as Vector3) + half * (q[1] as float), SlopeKit.grey(1.0), Vector2(0.5 + 0.5 * (q[1] as float), q[2]))
		k.tri(first, first + 1, first + 2)
		k.tri(first, first + 2, first + 3)
		k._face_up(first, n)
		first = k.verts.size()
		for q: Array in [[a, -1.0, 0.0], [a, 1.0, 0.0], [b, 1.0, 1.0], [b, -1.0, 1.0]]:
			k.vert((q[0] as Vector3) + half * (q[1] as float) - n * 0.06, SlopeKit.grey(0.6), Vector2(0.5 + 0.5 * (q[1] as float), q[2]))
		k.tri(first, first + 1, first + 2)
		k.tri(first, first + 2, first + 3)
		k._face_up(first, -n)
		var long := a.distance_to(b)
		while run < long:
			var at := a.lerp(b, run / long) + n * 0.04
			f.tile(T.STEEL).bar(at - half * 0.98, at + half * 0.98, 0.06, 0.13, Color(0.86, 0.74, 0.66), n, 3)
			run += 0.52
		run -= long


## The engine behind the cab, under louvred covers, or without them.
static func _engine(k: SlopeKit, f: SlopeKit, w: SlopeKit, paint: Color, rust: float, state: State) -> void:
	var y0 := 1.48
	var y1 := 2.22
	if state == State.STRIPPED:
		k.tile(T.STEEL).crate(Vector3(0, 1.80, 1.45), Vector3(0.80, 0.62, 1.70), IRON * 1.1, Basis.IDENTITY, 2.4, 2)
		for x: float in [-1.0, 1.0]:
			k.tile(T.RUST).bar(Vector3(0.28 * x, 2.16, 0.70), Vector3(0.28 * x, 2.16, 2.2), 0.24, 0.16, SlopeKit.grey(1.0))
			for i in 4:
				f.tile(T.RUST).tube([Vector3(0.40 * x, 2.05, 0.85 + i * 0.38), Vector3(0.62 * x, 1.90, 0.85 + i * 0.38), Vector3(0.62 * x, 1.70, 0.85 + i * 0.38)], [0.06], 5, SlopeKit.grey(1.0))
			k.tile(T.RUST).bar(Vector3(1.15 * x, 1.52, 0.40), Vector3(1.15 * x, 1.52, 2.7), 0.08, 0.10, SlopeKit.grey(1.0))
		k.tile(T.TREAD).tube([Vector3(0, 1.85, 2.38), Vector3(0, 1.85, 2.48)], [0.42], 10, SlopeKit.grey(0.9), T.STEEL)
		k.tile(T.PAINT).crate(Vector3(0.85, 1.72, 0.8), Vector3(0.45, 0.42, 0.70), Color(0.30, 0.46, 0.40), Basis.IDENTITY, 9.0, 2)
	else:
		for x: float in [-1.0, 1.0]:
			var q := [Vector3(1.25 * x, y1 - 0.06, 0.38 if x < 0.0 else 2.78), Vector3(1.25 * x, y1 - 0.06, 2.78 if x < 0.0 else 0.38), Vector3(1.32 * x, y0, 2.80 if x < 0.0 else 0.38), Vector3(1.32 * x, y0, 0.38 if x < 0.0 else 2.80)]
			_panel(k, f, q, paint, rust, false)
			# Louvres: a dark opening with slats across it.
			k.tile(T.TREAD, 0.1, 0.45, 0.2, 0.5).bar(Vector3(1.292 * x, 1.86, 1.15), Vector3(1.292 * x, 1.86, 2.35), 0.02, 0.44, SlopeKit.grey(0.35))
			for i in 5:
				f.tile(T.PAINT, 0.3, 0.3, 0.5, 0.5).bar(Vector3(1.31 * x, 1.68 + i * 0.09, 1.12), Vector3(1.31 * x, 1.68 + i * 0.09, 2.38), 0.05, 0.035, paint * 0.9)
		_panel(k, f, [Vector3(1.25, y1 - 0.06, 2.78), Vector3(-1.25, y1 - 0.06, 2.78), Vector3(-1.32, y0, 2.80), Vector3(1.32, y0, 2.80)], paint, rust, false)
		k.tile(T.PAINT).face(Vector3(-1.20, y1, 0.38), Vector3(1.20, y1, 0.38), Vector3(1.20, y1, 2.72), Vector3(-1.20, y1, 2.72), paint * 1.06)
		for x: float in [-1.0, 1.0]:
			k.bar(Vector3(1.225 * x, y1 - 0.03, 0.38), Vector3(1.225 * x, y1 - 0.03, 2.75), 0.07, 0.07, paint * 1.1, Vector3(x, 1, 0), 0)
			f.tile(T.LIGHT, 0.4, 0.4, 0.6, 0.6).crate(Vector3(1.05 * x, 1.75, 2.82), Vector3(0.22, 0.14, 0.06), Color(0.55, 0.06, 0.04), Basis.IDENTITY, 9.0)
		f.tile(T.STEEL).bar(Vector3(-0.35, y1 + 0.05, 1.5), Vector3(0.35, y1 + 0.05, 1.5), 0.05, 0.05, IRON)
		w.blanket(Vector3(-1.18, y1, 0.42), Vector3(2.36, 0, 0), Vector3(0, 0, 2.28), 0.38, 3, 3, 0.12)
	# The stack: up past the cab, a heat shield round it, a bent mouth.
	if state != State.FLAT:
		var lean := 0.35 if state == State.WRECKED else 0.0
		k.tile(T.RUST).tube([Vector3(0.95, 2.05, 0.62), Vector3(0.95 + lean * 0.4, 3.1, 0.62), Vector3(0.95 + lean, 3.72, 0.62), Vector3(0.95 + lean, 3.95, 0.86)], [0.085], 7, SlopeKit.grey(1.0), T.TREAD)
		k.tile(T.STEEL).tube([Vector3(0.95, 2.25, 0.62), Vector3(0.95 + lean * 0.32, 2.95, 0.62)], [0.15], 7, SlopeKit.grey(0.72), T.TREAD)


static func _cab(k: SlopeKit, f: SlopeKit, paint: Color, rust: float, state: State) -> void:
	const LOW := 1.45
	const SILL := 2.18
	var dark := SlopeKit.grey(0.20)
	var p := func(x: float, y: float, z: float) -> Vector3:      # the sides lean in above the sill
		return Vector3(x * lerpf(1.44, 1.18, clampf((y - SILL) / 1.15, 0.0, 1.0)), y, z)
	# Nose and grille.
	_panel(k, f, [p.call(1, SILL, -2.30), p.call(-1, SILL, -2.30), p.call(-1, LOW, -2.16), p.call(1, LOW, -2.16)], paint, rust)
	k.tile(T.TREAD, 0.1, 0.45, 0.2, 0.5).crate(Vector3(0, 1.80, -2.25), Vector3(1.25, 0.42, 0.04), SlopeKit.grey(0.35), Basis(Vector3.RIGHT, 0.19), 9.0, 3)
	for i in 5:
		f.tile(T.STEEL).bar(Vector3(-0.62, 1.63 + i * 0.085, -2.255 - i * 0.012), Vector3(0.62, 1.63 + i * 0.085, -2.255 - i * 0.012), 0.05, 0.03, SlopeKit.grey(0.75))
	for x: float in [-1.0, 1.0]:
		var c := Vector3(1.02 * x, 1.82, -2.27)
		k.tile(T.STEEL).tube([c, c + Vector3(0, 0, -0.10)], [0.19], 8, SlopeKit.grey(0.7), T.GLASS if state != State.PARKED else T.ICE)
	# Sides: the door, its sill, and the window over it.
	for x: float in [-1.0, 1.0]:
		var gone := state == State.STRIPPED and x < 0.0
		var a: Vector3 = p.call(x, SILL, -2.30)
		var b: Vector3 = p.call(x, SILL, 0.32)
		var c: Vector3 = p.call(x, LOW, 0.36)
		var d: Vector3 = p.call(x, LOW, -2.16)
		if gone:      # only the frame, and the dark of the cab
			k.tile(T.RUST).bar(d, c, 0.10, 0.12, SlopeKit.grey(1.0))
		else:
			_panel(k, f, [a, b, c, d] if x < 0.0 else [b, a, d, c], paint, rust)
			f.tile(T.STEEL).bar(Vector3(1.47 * x, 2.02, -0.30), Vector3(1.47 * x, 2.02, -0.08), 0.05, 0.05, SlopeKit.grey(0.8))
			for z: float in [-1.85, 0.05]:
				f.tile(T.TREAD, 0.1, 0.45, 0.2, 0.5).bar(Vector3(1.446 * x, LOW + 0.05, z), Vector3(1.446 * x, SILL, z), 0.03, 0.02, SlopeKit.grey(0.4), Vector3(x, 0, 0), 0)
		_pane(k, f, a, p.call(x, 3.30, -1.60), p.call(x, 3.34, -0.80), p.call(x, SILL, -0.80), Vector3(x, 0, 0), paint, state)
		_pane(k, f, p.call(x, SILL, -0.80), p.call(x, 3.34, -0.80), p.call(x, 3.36, 0.12), b, Vector3(x, 0, 0), paint, state if not gone else State.FLAT)
		# Mirror on its arm, and a step.
		if state == State.PARKED or state == State.WRECKED and x > 0.0:
			f.tile(T.STEEL).rod(p.call(x, 2.9, -1.80), Vector3(1.72 * x, 2.95, -2.05), 0.02, 0.02, 4, IRON)
			k.tile(T.GLASS).crate(Vector3(1.74 * x, 2.80, -2.05), Vector3(0.20, 0.40, 0.06), SlopeKit.grey(0.9), Basis.IDENTITY, 9.0)
		f.tile(T.STEEL).bar(Vector3(1.55 * x, 1.52, -1.2), Vector3(1.55 * x, 1.52, -0.5), 0.26, 0.05, IRON)
	_pane(k, f, p.call(-1, SILL, -2.30), p.call(-1, 3.30, -1.60), p.call(1, 3.30, -1.60), p.call(1, SILL, -2.30), Vector3(0, 0.4, -1), paint, state)
	_panel(k, f, [p.call(-1, 3.36, 0.12), p.call(1, 3.36, 0.12), p.call(1, LOW, 0.36), p.call(-1, LOW, 0.36)], paint * 0.95, rust)
	# The roof, its gutter, work lamps along the brow and the beacon.
	k.tile(T.PAINT).leaf(p.call(-1.06, 3.38, -1.68), p.call(1.06, 3.38, -1.68), p.call(1.06, 3.42, 0.20), p.call(-1.06, 3.42, 0.20), 2, 2, paint * 1.05, 0.3)
	for x: float in [-1.0, 1.0]:
		k.bar(p.call(1.06 * x, 3.36, -1.68), p.call(1.06 * x, 3.40, 0.20), 0.08, 0.10, paint * 0.9)
	k.bar(p.call(-1.06, 3.36, -1.68), p.call(1.06, 3.36, -1.68), 0.08, 0.12, paint * 0.9)
	for i in 4:
		if state != State.PARKED and i % 2 == (state % 2):
			continue
		var at := Vector3((i - 1.5) * 0.58, 3.54, -1.62)
		f.tile(T.STEEL).tube([at + Vector3(0, 0, 0.10), at + Vector3(0, 0, -0.08)], [0.09, 0.12], 7, SlopeKit.grey(0.5), T.GLASS)
	if state == State.PARKED:
		k.tile(T.PAINT).tube([Vector3(0, 3.42, -0.25), Vector3(0, 3.62, -0.25)], [0.10, 0.08], 6, Color(1.35, 0.55, 0.08), T.PAINT)
	# What can be seen through the openings: a floor, a seat, the wheel.
	if state != State.PARKED:
		k.tile(T.STEEL).face(Vector3(-1.38, LOW + 0.04, -2.1), Vector3(1.38, LOW + 0.04, -2.1), Vector3(1.38, LOW + 0.04, 0.3), Vector3(-1.38, LOW + 0.04, 0.3), dark)
		k.tile(T.CLOTH).crate(Vector3(-0.45, 1.95, -0.45), Vector3(0.55, 0.18, 0.55), SlopeKit.grey(0.28), Basis.IDENTITY, 9.0)
		k.crate(Vector3(-0.45, 2.35, -0.18), Vector3(0.52, 0.75, 0.14), SlopeKit.grey(0.26), Basis(Vector3.RIGHT, -0.15), 9.0)
		f.tile(T.STEEL).rod(Vector3(-0.45, 1.6, -1.5), Vector3(-0.45, 2.3, -1.2), 0.03, 0.03, 4, dark)
		f.tile(T.TREAD).tube([Vector3(-0.45, 2.29, -1.22), Vector3(-0.45, 2.33, -1.20)], [0.21], 8, SlopeKit.grey(0.7), T.TREAD)


## A window in its frame: corners from the lower left, clockwise from outside or not.
static func _pane(k: SlopeKit, f: SlopeKit, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, paint: Color, state: State) -> void:
	var q := [a, b, c, d]
	for i in 4:
		k.tile(T.PAINT).bar(q[i], q[(i + 1) % 4], 0.11, 0.13, paint * 0.96, out, 0, 9.0)
	var mid := (a + b + c + d) * 0.25
	if state == State.PARKED:
		var v := k.tile(T.GLASS).verts.size()
		for i in 4:
			k.vert(q[i].lerp(mid, 0.05) - out.normalized() * 0.03, SlopeKit.grey(1.15), [Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)][i])
		k.tri(v, v + 1, v + 2)
		k.tri(v, v + 2, v + 3)
		k._face_up(v, out)
	elif state == State.WRECKED:      # what is left round the edge
		for i in 7:
			var e := k.rng.randi_range(0, 3)
			var at: Vector3 = q[e].lerp(q[(e + 1) % 4], k.rng.randf_range(0.1, 0.9))
			var along: Vector3 = (q[(e + 1) % 4] - q[e]).normalized() * k.rng.randf_range(0.10, 0.28)
			for side: float in [1.0, -1.0]:
				var v := f.tile(T.ICE).verts.size()
				f.vert(at - along, SlopeKit.grey(0.72), Vector2(0, 0))
				f.vert(at + along, SlopeKit.grey(0.72), Vector2(1, 0))
				f.vert(at.lerp(mid, 0.55), SlopeKit.grey(0.95), Vector2(0.5, 1))
				f.tri(v, v + 1, v + 2)
				f._face_up(v, out * side)


## The dozer blade on its push frame, tilted and raised by three rams.
static func _blade(k: SlopeKit, f: SlopeKit, w: SlopeKit, paint: Color, rust: float, down: bool) -> void:
	var first := k.verts.size()
	var ffirst := f.verts.size()
	var curve := [Vector2(-0.10, 1.50), Vector2(0.12, 1.18), Vector2(0.18, 0.80), Vector2(0.08, 0.42), Vector2(-0.16, 0.14)]      # (back, up)
	const COLS := 6
	for face in 2:
		var v := k.tile(T.PAINT if face == 0 else T.STEEL).verts.size()
		for i in COLS + 1:
			var x := lerpf(-2.5, 2.5, float(i) / COLS)
			var wing := -0.42 * smoothstep(1.4, 2.5, absf(x))      # the ends reach forward
			for j in curve.size():
				var worn := smoothstep(0.9, 0.2, curve[j].y)      # scraped bright, then rusted
				var c := paint.lerp(Color(0.85, 0.62, 0.46), clampf(worn * (0.5 + 0.5 * rust), 0.0, 1.0)) if face == 0 else SlopeKit.grey(0.55)
				k.vert(Vector3(x, curve[j].y, -3.95 + curve[j].x + wing + face * 0.07), c, Vector2(i % 2, j % 2))
		for i in COLS:
			for j in curve.size() - 1:
				var q := v + i * curve.size() + j
				k.tri(q, q + 1, q + curve.size() + 1)
				k.tri(q, q + curve.size() + 1, q + curve.size())
		k._face_up(v, Vector3.FORWARD if face == 0 else Vector3.BACK)
	for i in 4:
		var x := -1.35 + i * 0.9
		k.tile(T.RUST).bar(Vector3(x, 0.30, -3.72), Vector3(x, 1.42, -3.86), 0.07, 0.22, SlopeKit.grey(0.9), Vector3.BACK, 0)
	k.tile(T.STEEL).bar(Vector3(-1.6, 0.13, -4.12), Vector3(1.6, 0.13, -4.12), 0.06, 0.20, SlopeKit.grey(1.1), Vector3.UP)
	k.tile(T.PAINT).bar(Vector3(-1.5, 1.52, -4.05), Vector3(1.5, 1.52, -4.05), 0.12, 0.09, paint)
	for x: float in [-0.85, 0.85]:
		k.tile(T.STEEL).bar(Vector3(x, 0.72, -2.5), Vector3(x * 1.2, 0.48, -3.72), 0.18, 0.24, IRON * 1.2, Vector3.UP, 3, 9.0)
		# A ram: fat cylinder, bright rod, a hose hanging off it.
		var a := Vector3(x * 0.62, 1.32, -2.35)
		var b := Vector3(x * 0.80, 1.18, -3.70)
		k.tile(T.PAINT).tube([a, a.lerp(b, 0.55)], [0.095], 7, SlopeKit.grey(0.30), T.STEEL)
		k.tile(T.STEEL).rod(a.lerp(b, 0.5), b, 0.05, 0.05, 5, SlopeKit.grey(1.35))
		f.tile(T.TREAD, 0.1, 0.1, 0.2, 0.2).tube([a + Vector3(0, 0.08, -0.1), a.lerp(b, 0.3) + Vector3(0.12, 0.22, 0), a.lerp(b, 0.5) + Vector3.UP * 0.08], [0.03], 4, SlopeKit.grey(0.5))
		for y: float in [0.40, 0.75, 1.10]:
			f.stud(Vector3(x * 2.0, y, -3.76), Vector3.FORWARD, 0.05)
	if down:      # torn off its frame on one side
		var hang := Transform3D(Basis(Vector3.BACK, -0.16) * Basis(Vector3.UP, 0.14), Vector3(0.25, 0.05, 0.3))
		k.pose(first, hang)
		f.pose(ffirst, hang)
	else:
		w.ridge(Vector3(-1.5, 1.56, -4.02), Vector3(1.5, 1.56, -4.02), 0.13, 0.22, 6)


# --- Where they stand ---------------------------------------------------------------

## Stands the hill's slope up under a thing turned by `turn`.
static func _laid(p: Prop, x: float, z: float, turn: float) -> Basis:
	var up := Vector3(-(p.snow_y(x + 1.6, z) - p.snow_y(x - 1.6, z)) / 3.2, 1.0, -(p.snow_y(x, z + 1.6) - p.snow_y(x, z - 1.6)) / 3.2).normalized()
	var fore := Vector3(sin(turn), 0, cos(turn))
	var right := up.cross(fore).normalized()
	return Basis(right, up, right.cross(up))


static func _stamp(p: Prop, cat: Array, state: State, xf: Transform3D) -> void:
	p.fine.append(cat[0], xf)
	p.near.append(cat[1], xf)
	p.far.append(cat[3], xf)
	if xf.basis.y.y > 0.88:
		p.fine.append(cat[2], xf)
		_shape_snow(p.far, xf, state)


## The landmark: rows of them, sinking, some on their sides, some in a heap.
static func graveyard(view: CourseView, from: float, to: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var tints := [Color(1.10, 0.32, 0.17), Color(1.15, 0.82, 0.16), Color(0.32, 0.60, 0.90), Color(0.92, 0.87, 0.80)]
	var made := {}
	var s := from
	var n := 0
	while s < to:
		for side: float in [-1.0, 1.0]:
			var u := (CourseDef.key_at(view.course.width_keys, s) + rng.randf_range(7.0, 10.0)) * side
			var p := view.prop(s, u, 0.0, 700 + n)
			var pile := 3 if rng.randf() < 0.35 else 1
			p.soil = 1.5
			p.tier = "house"
			p.damp = 0.30
			var deck := Transform3D()
			for i in pile:
				var turn := rng.randf() * TAU
				var roll := rng.randf_range(-0.5, 0.5)
				var over := rng.randf() < 0.25
				var pitch := rng.randf_range(-0.3, 0.3)
				var tint: Color = tints[rng.randi_range(0, 3)]
				var dx := rng.randf_range(-1, 1)
				var dz := rng.randf_range(-1, 1)
				if pile == 3:
					# A stack: pressed ones below, each a little askew on the deck of the last.
					if i == 0:
						deck = Transform3D(_laid(p, 0, 0, turn), Vector3(0, p.snow_y(0, 0) - 0.40, 0))
						_bank(p, turn, 2.25, 3.0)
					else:
						var skew := Basis(Vector3.UP, wrapf(turn, -PI, PI) * 0.16 + (PI if i == 1 else 0.0)) * Basis(Vector3.BACK, roll * 0.10)
						deck = deck * Transform3D(skew, Vector3(dx * 0.35, DECK - 0.04, dz * 0.5))
					var state: State = State.FLAT if i < 2 else (State.WRECKED if over else State.STRIPPED)
					_stamp(p, _cat(made, tint, state), state, deck)
				elif over:
					# On its side: it lies on the edge of one track and the rim of its roof.
					var lie := _laid(p, 0, 0, turn)
					var xf := Transform3D(lie * Basis(Vector3.BACK, 1.95), Vector3(0, p.snow_y(0, 0), 0) + lie.y * 1.75 + lie.x * 1.2)
					_stamp(p, _cat(made, tint, State.WRECKED), State.WRECKED, xf)
					_bank(p, turn, 1.7, 3.0, Vector2(xf.origin.x, xf.origin.z) - Vector2(cos(turn), -sin(turn)) * 1.2)
				else:
					var state: State = [State.PARKED, State.STRIPPED, State.WRECKED][(n + (n / 3)) % 3]
					var lie := _laid(p, 0, 0, turn) * Basis(Vector3.BACK, roll * 0.22) * Basis(Vector3.RIGHT, pitch * 0.25)
					_stamp(p, _cat(made, tint, state), state, Transform3D(lie, Vector3(0, p.snow_y(0, 0) - 0.34 - 0.5 * absf(roll) * 0.4, 0)))
					_bank(p, turn, 2.25, 3.05)
			p.done()
			view.field.add_obstacle(p.xf.origin.x, p.xf.origin.z, 3.6)
			n += 1
		var last := s
		s += rng.randf_range(15.0, 24.0)
		if s < to and s - last > 16.5:
			for side: float in [-1.0, 1.0]:
				_scrap(view, (s + last) * 0.5, (CourseDef.key_at(view.course.width_keys, s) + 7.0 + 2.5 * sin(s)) * side, n + int(side))


## Snow drifted in along the outline of a machine that points `turn`: half its
## width and half its length, and its middle.
static func _bank(p: Prop, turn: float, hx: float, hz: float, mid := Vector2.ZERO) -> void:
	var fore := Vector2(sin(turn), cos(turn))
	var right := Vector2(fore.y, -fore.x)
	var ring := PackedVector2Array()
	for q: Vector2 in [Vector2(1, -1), Vector2(1.04, -0.5), Vector2(1, 0), Vector2(1.04, 0.5), Vector2(1, 1), Vector2(0.35, 1.05), Vector2(-0.35, 1.05), Vector2(-1, 1), Vector2(-1.04, 0.5), Vector2(-1, 0), Vector2(-1.04, -0.5), Vector2(-1, -1), Vector2(-0.35, -1.05), Vector2(0.35, -1.05)]:
		ring.append(mid + right * q.x * hx + fore * q.y * hz)
	p.drift(ring, 0.42, 1.0, 0.5)


## One left standing across the last landing: the jump clears it.
static func buried_cat(view: CourseView, s: float) -> void:
	var p := view.prop(s, 0.0, 0.0, 77)
	p.tier = "house"
	p.soil = 0.5
	var xf := Transform3D(Basis(Vector3.UP, 1.45) * Basis(Vector3.RIGHT, 0.12), Vector3.DOWN * 2.35)
	_stamp(p, _cat({}, Color(1.15, 0.52, 0.14), State.PARKED), State.PARKED, xf)
	p.mound(0, 0, 1.3, 0.16, 1.1, 12, 1.0, 0.5)
	p.done()


# --- Lesser scrap --------------------------------------------------------------------

static func _drum(k: SlopeKit, xf: Transform3D, col: Color) -> void:
	var first := k.verts.size()
	k.tile(T.PAINT).tube([Vector3(0, 0, 0), Vector3(0, 0.29, 0), Vector3(0, 0.31, 0), Vector3(0, 0.33, 0), Vector3(0, 0.57, 0), Vector3(0, 0.59, 0), Vector3(0, 0.61, 0), Vector3(0, 0.88, 0)], [0.29, 0.29, 0.31, 0.29, 0.29, 0.31, 0.29, 0.29], 10, col, T.RUST)
	k.tile(T.STEEL).tube([Vector3(0, 0.86, 0), Vector3(0, 0.91, 0)], [0.305], 10, col * 0.7)
	k.tile(T.RUST).tube([Vector3(0.16, 0.88, 0), Vector3(0.16, 0.91, 0)], [0.04], 5, SlopeKit.grey(0.8), T.STEEL)
	k.pose(first, xf)


static func _tyre(k: SlopeKit, xf: Transform3D, r: float) -> void:
	var first := k.verts.size()
	const N := 12
	var rows := [[0.56, 0.0], [0.60, 0.13], [0.86, 0.16], [1.0, 0.10], [1.0, -0.10], [0.86, -0.16], [0.60, -0.13], [0.56, 0.0]]
	k.tile(T.TREAD)
	for i in N + 1:
		var a := TAU * i / N
		for j in rows.size():
			k.vert(Vector3(cos(a) * rows[j][0], rows[j][1] * 1.5, sin(a) * rows[j][0]) * r, SlopeKit.grey([0.3, 0.6, 0.85, 0.95, 0.95, 0.85, 0.6, 0.3][j]), Vector2(j % 2, i % 2))
	for i in N:
		for j in rows.size() - 1:
			var v := first + i * rows.size() + j
			k.tri(v, v + 1, v + rows.size() + 1)
			k.tri(v, v + rows.size() + 1, v + rows.size())
	k.pose(first, xf)


## A cable reel: two flanges of boards, a drum between them, some cable left on it.
static func _reel(k: SlopeKit, f: SlopeKit, xf: Transform3D, r: float) -> void:
	var first := k.verts.size()
	var ff := f.verts.size()
	for x: float in [-1.0, 1.0]:
		k.tile(T.PLANK).tube([Vector3(0.45 * x - 0.04, 0, 0), Vector3(0.45 * x + 0.04, 0, 0)], [r], 14, SlopeKit.grey(1.35), T.PLANK)
		f.tile(T.PLANK).bar(Vector3(0.51 * x, -r * 0.8, 0), Vector3(0.51 * x, r * 0.8, 0), 0.20, 0.04, SlopeKit.grey(0.8), Vector3.RIGHT)
		f.tile(T.STEEL).tube([Vector3(0.49 * x, 0, 0), Vector3(0.54 * x, 0, 0)], [0.13], 8, SlopeKit.grey(0.5), T.TREAD)
		for i in 6:
			f.stud(Vector3(0.50 * x, cos(TAU * i / 6.0) * r * 0.62, sin(TAU * i / 6.0) * r * 0.62), Vector3(x, 0, 0), 0.04)
	k.tile(T.STEEL).tube([Vector3(-0.41, 0, 0), Vector3(-0.2, 0, 0), Vector3(-0.19, 0, 0), Vector3(0.41, 0, 0)], [r * 0.62, r * 0.62, r * 0.72, r * 0.72], 12, SlopeKit.grey(0.45))
	k.pose(first, xf)
	f.pose(ff, xf)


## What lies between the machines. Every heap is as solid as it looks.
static func _scrap(view: CourseView, s: float, u: float, kind: int) -> void:
	var p := view.prop(s, u, 0.0, 900 + int(s) + kind)
	var k := p.k
	var rng := p.rng
	p.soil = 0.6
	var tints := [Color(0.34, 0.52, 0.78), Color(0.95, 0.36, 0.20), Color(0.52, 0.66, 0.44), Color(1.0, 0.76, 0.22)]
	var stand := func(x: float, z: float, sink := 0.10) -> Transform3D:
		return Transform3D(_laid(p, x, z, rng.randf() * TAU).slerp(Basis.IDENTITY, 0.6), p.on_snow(x, z, -sink))
	match posmod(kind, 4):
		0:      # oil drums, some over
			for i in 5:
				var a := TAU * i / 5.0
				var at := Vector2(cos(a), sin(a)) * rng.randf_range(0.55, 0.75)
				_drum(k, stand.call(at.x, at.y, 0.14), tints[rng.randi_range(0, 3)])
				var top := p.on_snow(at.x, at.y, 0.76)
				k.blanket(top + Vector3(-0.18, 0, -0.18), Vector3(0.36, 0, 0), Vector3(0, 0, 0.36), 0.14, 1, 1, 0.08)
				p.mound(at.x, at.y, 0.30, 0.14, 0.45, 8)
			var over := p.on_snow(1.7, 0.4, 0.20)
			_drum(k, Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.BACK, PI * 0.5), over), tints[1])
			k.ridge(over + Basis(Vector3.UP, 0.7) * Vector3(-0.85, 0.27, 0), over + Basis(Vector3.UP, 0.7) * Vector3(-0.05, 0.27, 0), 0.16, 0.12, 2)
			view.solid(p.xf.origin, 1.0)
			view.solid(p.xf * over, 0.45)
		1:      # a reel on its rims and one on its side
			var r := 0.95
			_reel(k, p.fine, Transform3D(Basis(Vector3.UP, 0.5), p.on_snow(0, 0, r - 0.16)), r)
			k.ridge(p.on_snow(0, 0, r * 1.70 - 0.16) + Basis(Vector3.UP, 0.5) * Vector3(-0.4, 0, 0), p.on_snow(0, 0, r * 1.70 - 0.16) + Basis(Vector3.UP, 0.5) * Vector3(0.4, 0, 0), 0.22, 0.12, 2)
			var o := p.on_snow(1.9, -0.6)
			_reel(k, p.fine, Transform3D(Basis(Vector3.BACK, PI * 0.5), o + Vector3.UP * 0.35), 0.75)
			k.blanket(o + Vector3(-0.45, 0.85, -0.45), Vector3(0.9, 0, 0), Vector3(0, 0, 0.9), 0.24, 2, 2, 0.12)
			p.mound(0, 0, 0.75, 0.22, 0.8, 10, 0.9)
			p.mound(1.9, -0.6, 0.72, 0.20, 0.6, 10)
			view.solid(p.xf.origin, 0.95)
			view.solid(p.xf * o, 0.8)
		2:      # tyres stacked, one leaning, a wheel with its hub
			var foot := p.on_snow(0, 0, 0.02)
			for i in 4:
				_tyre(k, Transform3D(Basis(Vector3.UP, i * 0.7), foot + Vector3(rng.randf_range(-0.07, 0.07), 0.06 + i * 0.30, rng.randf_range(-0.07, 0.07))), 0.62)
			_tyre(k, Transform3D(Basis(Vector3.BACK, 1.15), foot + Vector3(0.88, 0.42, 0.05)), 0.62)
			k.tile(T.SNOW)
			k.blanket(foot + Vector3(-0.4, 1.10, -0.4), Vector3(0.8, 0, 0), Vector3(0, 0, 0.8), 0.22, 2, 2, 0.12)
			var o := p.on_snow(-1.5, 0.7, 0.12)
			_tyre(k, Transform3D(Basis(Vector3.BACK, 0.12), o), 0.75)
			k.tile(T.PAINT).tube([o + Vector3.DOWN * 0.1, o + Vector3.UP * 0.12], [0.44], 9, Color(1.1, 0.85, 0.3), T.RUST)
			p.mound(0, 0, 0.62, 0.20, 0.7, 10)
			p.mound(-1.5, 0.7, 0.72, 0.14, 0.6, 10)
			view.solid(p.xf.origin, 0.8)
			view.solid(p.xf * o, 0.75)
		3:      # a track thrown off, with a road wheel in it
			var path: Array[Vector3] = []
			for i in 13:
				var z := lerpf(2.3, -2.3, i / 12.0)
				path.append(p.on_snow(0.35 * sin(z * 1.1), z, 0.10 + maxf(0.0, 0.75 * exp(-pow((z + 1.0) / 0.62, 2.0)))))
			_belt(k, p.fine, path, Vector3(0.6, 0, 0.12), 1.0)
			var o := p.on_snow(1.5, 0.9, 0.12)
			k.tile(T.TREAD).tube([o, o + Vector3(0.06, 0.32, 0)], [0.46], 10, SlopeKit.grey(0.85), T.STEEL)
			k.tile(T.RUST).tube([o + Vector3(0.05, 0.28, 0), o + Vector3(0.07, 0.42, 0)], [0.26, 0.16], 8, SlopeKit.grey(1.0), T.STEEL)
			_drum(k, stand.call(-1.35, -0.9, 0.12), tints[rng.randi_range(0, 3)])
			p.skirt(0, 0, 0.65, 2.35, 0.14, 0.6)
			p.mound(-1.35, -0.9, 0.30, 0.14, 0.45, 8)
			p.mound(1.5, 0.9, 0.44, 0.14, 0.5, 8)
			for z: float in [-1.4, 0.0, 1.4]:
				view.solid(p.xf * Vector3(0, 0, z), 0.8)
			view.solid(p.xf * Vector3(-1.35, 0, -0.9), 0.4)
	p.done()


# --- The half-pipe ---------------------------------------------------------------------

## The lip, cut clean and sprayed orange and white, so the pipe reads from above.
## It takes the highest snow near it, evened out, and so runs without a ripple.
static func pipe_lips(view: CourseView) -> void:
	const STEP := 2.0
	const LANES := [-0.42, -0.10, 0.30, 0.72, 1.05]
	var pipe := view.course.pipe
	var g := GroundSample.new()
	for side: float in [-1.0, 1.0]:
		var n := int((pipe.y - pipe.x - 24.0) / STEP)
		var rows := []
		for i in n + 1:
			var s := pipe.x + 12.0 + i * STEP
			var row: Array[Vector3] = []
			for lane: float in LANES:
				var o := view.frame(s, (pipe.z + lane) * side).origin
				view.field.sample(o.x, o.z, g)
				row.append(Vector3(o.x, g.height, o.z))
			rows.append(row)
		var k: SlopeKit = null
		var last_at := Vector3.ZERO
		for i in n:
			if i % 12 == 0:
				k = SlopeKit.new(i)
				last_at = rows[i][2]
				view.hand("kit", last_at, [null, k])
			var first := k.tile(T.SNOW).verts.size()
			for e in 2:
				for lane in LANES.size():
					var v: Vector3 = rows[i + e][lane]
					var a: Vector3 = rows[maxi(i + e - 1, 0)][lane]
					var b: Vector3 = rows[mini(i + e + 1, n)][lane]
					var y := maxf(v.y, (a.y + v.y + b.y) / 3.0) + (0.10 if lane in [1, 2, 3] else -0.05)
					var dye := Color(1.15, 0.46, 0.08) if (i / 2) % 2 == 0 else Color(1.08, 1.08, 1.10)
					if lane == 0 or lane == 4:
						dye = dye.lerp(Color(0.95, 0.98, 1.04), 0.65)
					k.vert(Vector3(v.x, y, v.z), dye, Vector2(lane % 2, e))
			for lane in LANES.size() - 1:
				var v := first + lane
				k.tri(v, v + 1, v + LANES.size() + 1)
				k.tri(v, v + LANES.size() + 1, v + LANES.size())
			k._face_up(first, Vector3.UP)
