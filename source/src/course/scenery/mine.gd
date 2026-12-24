class_name Mine
extends RefCounted
## Everything Deadlode was built of, and what is left of it: timber gone silver,
## iron gone red, and the mill that the whole town stood round.

const T := SlopePaint.Tile
const GREY := Color(1.30, 1.24, 1.20)        ## Old timber, on the common sheet's planks.
const DARK := Color(0.72, 0.62, 0.55)
const RED := Color(1.05, 0.88, 0.80)         ## Rusted iron.
const BOARD := 0.3                           ## Metres a board is wide.
const RUN := 4.8                             ## Metres of board to one length of the picture.
enum Sign { SALOON, STORE, ASSAY, HOTEL, BANK, MILL, TOWN, DYNAMITE }


# --- Timber and iron -----------------------------------------------------------

## A patch of boarding, seen from both sides. Corners clockwise from the top left
## as seen from outside; `wide` metres of it across, boards running down.
static func _boards(p: Prop, a: Vector3, b: Vector3, c: Vector3, d: Vector3, from: float, col: Color, level := false, mat := "barnwood", inner := 0.42) -> void:
	var kit := p.ground(mat)
	var out := (c - a).cross(b - a).normalized()
	var size := Vector2(BOARD * 8.0, RUN) if mat == "barnwood" else Vector2(1.6, 3.2)
	var wide := a.distance_to(b)
	var tall := a.distance_to(d)
	for face in 2:
		var first := kit.verts.size()
		var v := 1.0 if face == 0 else inner
		for q: Array in [[a, 0.0, 0.0], [b, wide, 0.0], [c, wide, tall], [d, 0.0, tall]]:
			var uv := Vector2((from + (q[1] as float)) / size.x, (q[2] as float) / size.y)
			if level:
				uv = Vector2((q[2] as float) / size.x, (from + (q[1] as float)) / size.y)
			kit.vert(p.xf * ((q[0] as Vector3) - out * 0.03 * face), col * p.tone * v, uv)
		if face == 0:
			kit.tri(first, first + 1, first + 2)
			kit.tri(first, first + 2, first + 3)
		else:
			kit.tri(first, first + 2, first + 1)
			kit.tri(first, first + 3, first + 2)


## An upright wall of boards from `a` to `b` (its foot, left to right from
## outside), with boards missing here and there: `gone` of them. Some hang on by
## one nail. `top` gives the height over the foot's own line at 0 to 1 along it.
static func wall(p: Prop, a: Vector3, b: Vector3, top: Callable, gone: float, col: Color, foot := Callable()) -> void:
	var rng := p.rng
	var long := a.distance_to(b)
	var n := maxi(roundi(long / BOARD), 1)
	var way := (b - a).normalized()
	var out := Vector3(-way.z, 0, way.x)
	var i := 0
	while i < n:
		var run := rng.randi_range(3, 8)
		if rng.randf() < gone * run * 0.5:
			# One board out: all of it, or snapped off part of the way.
			var t := (i + 0.5) / n
			var h: float = top.call(t)
			var q := a.lerp(b, t)
			var y := foot.call(t) as float if foot.is_valid() else 0.0
			var left := rng.randf()
			if left > 0.35:
				var cut := lerpf(y, h, rng.randf_range(0.25, 0.7))
				var l := a.lerp(b, float(i) / n)
				var r := a.lerp(b, float(i + 1) / n)
				if left > 0.7:
					_boards(p, l + Vector3.UP * h, r + Vector3.UP * h, r + Vector3.UP * cut, l + Vector3.UP * (cut + 0.25), i * BOARD, col)
				else:
					_boards(p, l + Vector3.UP * (cut + 0.2), r + Vector3.UP * cut, r + Vector3.UP * y, l + Vector3.UP * y, i * BOARD, col)
			elif left < 0.14:
				p.fine.tile(T.PLANK).bar(q + Vector3.UP * (h - 0.2) + out * 0.05, q + way * rng.randf_range(0.6, 1.4) + Vector3.UP * lerpf(h, y, 0.55) + out * 0.10, 0.26, 0.04, GREY * 0.8, out)
			i += 1
			continue
		run = mini(run, n - i)
		var t0 := float(i) / n
		var t1 := float(i + run) / n
		var l := a.lerp(b, t0)
		var r := a.lerp(b, t1)
		var y0 := foot.call(t0) as float if foot.is_valid() else 0.0
		var y1 := foot.call(t1) as float if foot.is_valid() else 0.0
		_boards(p, l + Vector3.UP * (top.call(t0) as float), r + Vector3.UP * (top.call(t1) as float), r + Vector3.UP * y1, l + Vector3.UP * y0, i * BOARD, col * rng.randf_range(0.88, 1.08))
		i += run


## A roof of iron sheets on battens: corners clockwise from the top left, seen from
## above. Some sheets have slipped or blown away; snow lies on what still holds.
static func iron_roof(p: Prop, a: Vector3, b: Vector3, c: Vector3, d: Vector3, gone: float, snow: float, col := Color(1.05, 1.02, 1.0)) -> void:
	var rng := p.rng
	var wide := a.distance_to(b)
	var tall := a.distance_to(d)
	var nx := maxi(roundi(wide / 2.4), 1)
	var ny := maxi(roundi(tall / 3.2), 1)
	var up := (c - a).cross(b - a).normalized()
	var at := func(i: float, j: float) -> Vector3:
		return a.lerp(b, i / nx).lerp(d.lerp(c, i / nx), j / ny)
	var lie: Array[bool] = []
	for j in ny:
		for i in nx:
			var out := rng.randf() < gone
			lie.append(out)
			if out:
				if rng.randf() < 0.5:       # slid down, askew
					var s: Vector3 = (at.call(i, j + 1) as Vector3 - at.call(i, j)) * 0.4 + up * 0.10
					var k: Vector3 = (at.call(i + 1, j) as Vector3 - at.call(i, j)) * 0.16
					_boards(p, at.call(i, j) + s + k, at.call(i + 1, j) + s * 0.8, at.call(i + 1, j + 1) + s * 0.8 - k, at.call(i, j + 1) + s, 0.0, col * 0.85, false, "tin", 0.5)
				continue
			var lift := up * rng.randf_range(0.0, 0.05)
			_boards(p, at.call(i, j) + lift, at.call(i + 1, j) + lift, at.call(i + 1, j + 1) + lift, at.call(i, j + 1) + lift, i * 2.4, col * rng.randf_range(0.80, 1.06), false, "tin", 0.45)
	for j in range(0, ny + 1):
		p.fine.tile(T.PLANK).bar(at.call(0, j) - up * 0.08, at.call(nx, j) - up * 0.08, 0.10, 0.10, DARK * 0.7, up, 0, 4.8)
	if snow > 0.0:
		# Snow in patches, thickest low down, never over a hole.
		for j in ny:
			var i := 0
			while i < nx:
				var n := 0
				while i + n < nx and not lie[j * nx + i + n]:
					n += 1
				if n > 0 and rng.randf() < 0.86:
					var o: Vector3 = at.call(i, j)
					p.k.blanket(o + up * 0.04, (at.call(i + n, j) as Vector3) - o, (at.call(i, j + 1) as Vector3) - o, snow * lerpf(0.75, 1.15, float(j) / maxi(ny - 1, 1)) * rng.randf_range(0.8, 1.15), 1 + n / 4, 1, 0.05)
				i += maxi(n, 1)


## A squared post let into the snow, with a mound at its foot.
static func _post(p: Prop, x: float, z: float, top: float, w: float, col := GREY, mound := true) -> void:
	var foot := p.on_snow(x, z, -0.5)
	p.k.tile(T.PLANK).bar(foot, Vector3(x + p.rng.randf_range(-0.03, 0.03), top, z), w, w, col * p.rng.randf_range(0.85, 1.1), Vector3.BACK, 2)
	if mound:
		p.mound(x, z, w * 0.75, 0.20, 0.55, 6)


## A painted board, `row` of the sheet of signs, its middle at `at`.
static func board(p: Prop, row: int, at: Vector3, right: Vector3, wide: float, high: float, tilt := 0.0) -> void:
	var out := right.cross(Vector3.UP).normalized()
	right = right.rotated(out, tilt)
	var up := out.cross(right).normalized()
	if up.y < 0.0:
		up = -up
	var kit := p.ground("signs")
	var first := kit.verts.size()
	for q: Array in [[-1, 1, 0.0, 0.0], [1, 1, 1.0, 0.0], [1, -1, 1.0, 1.0], [-1, -1, 0.0, 1.0]]:
		kit.vert(p.xf * (at + right * (q[0] as float) * wide * 0.5 + up * (q[1] as float) * high * 0.5 + out * 0.05), p.tone, Vector2(lerpf(0.004, 0.996, q[2]), (row + lerpf(0.03, 0.97, q[3])) / 8.0))
	kit.tri(first, first + 1, first + 2)
	kit.tri(first, first + 2, first + 3)
	kit._face_up(first, p.xf.basis * out)
	var k := p.k.tile(T.PLANK)
	for s: float in [-1.0, 1.0]:
		k.bar(at + up * high * 0.5 * s - right * wide * 0.5, at + up * high * 0.5 * s + right * wide * 0.5, 0.10, 0.09, GREY * 0.85, up)
	k.plate(at + right * wide * 0.5 + up * high * 0.5, at - right * wide * 0.5 + up * high * 0.5, at - right * wide * 0.5 - up * high * 0.5, at + right * wide * 0.5 - up * high * 0.5, 2, 1, DARK)
	p.k.ridge(at + up * (high * 0.5 + 0.05) - right * wide * 0.5, at + up * (high * 0.5 + 0.05) + right * wide * 0.5, 0.08, 0.10, 4)


## A spoked wheel in the plane of `x` and `y`.
static func _wheel(k: SlopeKit, mid: Vector3, x: Vector3, y: Vector3, r: float, thick: float, spokes: int, col: Color, sides := 14, teeth := false) -> void:
	var out := x.cross(y).normalized()
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var d0 := x * cos(a) + y * sin(a)
		var d1 := x * cos(b) + y * sin(b)
		k.tile(T.RUST).bar(mid + d0 * r, mid + d1 * r, thick, thick * 0.8, col * (0.9 + 0.1 * sin(i * 2.3)), (d0 + d1).normalized(), 0, 9.0)
		if teeth:
			k.tile(T.RUST).crate(mid + d0 * (r + thick * 0.6), Vector3(thick * 0.6, thick * 0.55, thick), col, Basis(d0, out.cross(d0).normalized(), out), 9.0)
	for i in spokes:
		var a := TAU * i / spokes + 0.2
		var d := x * cos(a) + y * sin(a)
		k.tile(T.RUST).bar(mid + d * r * 0.12, mid + d * r * 0.96, thick * 0.45, thick * 0.35, col * 0.9, out, 0, 9.0)
	k.tile(T.RUST).rod(mid - out * thick * 0.8, mid + out * thick * 0.8, r * 0.16, r * 0.16, 8, col * 0.8, T.RUST)


## A pair of rails on sleepers along `pts`, which lie on the ground.
static func rails(p: Prop, pts: Array, gauge: float, sleepers: float, snowed := 0.0) -> void:
	var rng := p.rng
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var way := (b - a).normalized()
		var right := way.cross(Vector3.UP).normalized()
		for s: float in [-0.5, 0.5]:
			p.k.tile(T.RUST).bar(a + right * gauge * s, b + right * gauge * s, 0.07, 0.13, RED * 0.95, Vector3.UP, 0, 9.0)
		var n := int(a.distance_to(b) / sleepers)
		for j in n:
			if rng.randf() < snowed:
				continue
			var q := a.lerp(b, (j + 0.5) / n) - Vector3.UP * 0.12
			p.fine.tile(T.PLANK).bar(q - right * gauge * rng.randf_range(0.80, 0.98), q + right * gauge * rng.randf_range(0.80, 0.98), 0.20, 0.13, DARK * rng.randf_range(0.8, 1.15), Vector3.UP)


## An ore cart: a riveted tub on four small wheels. `load`: 0 empty and full of
## snow, 1 heaped with ore.
static func cart(p: Prop, xf: Transform3D, heaped: bool) -> void:
	var k := SlopeKit.new(p.rng.randi_range(1, 999))
	var f := SlopeKit.new(5)
	var lip := [Vector3(-0.62, 1.22, -0.95), Vector3(0.62, 1.22, -0.95), Vector3(0.62, 1.22, 0.95), Vector3(-0.62, 1.22, 0.95)]
	var low := [Vector3(-0.40, 0.42, -0.72), Vector3(0.40, 0.42, -0.72), Vector3(0.40, 0.42, 0.72), Vector3(-0.40, 0.42, 0.72)]
	for i in 4:
		var j := (i + 1) % 4
		var first := k.tile(T.RUST).verts.size()
		k.plate(lip[i], lip[j], low[j], low[i], 2, 2, RED)
		k._face_up(first, (lip[i] + lip[j]) * Vector3(1, 0, 1))
		first = k.tile(T.RUST, 0, 0, 1, 0.4).verts.size()
		k.face(lip[i], lip[j], lerp(lip[j], low[j], 0.3), lerp(lip[i], low[i], 0.3), RED * 0.6)
		k._face_up(first, -(lip[i] + lip[j]) * Vector3(1, 0, 1))
		k.tile(T.RUST).bar(lip[i], lip[j], 0.07, 0.07, RED * 0.8, Vector3.UP, 0, 9.0)
		f.tile(T.RUST).bar(lip[i], low[i], 0.07, 0.07, RED * 0.75, Vector3.UP, 0, 9.0)
		for t: float in [0.2, 0.5, 0.8]:
			f.stud((lip[i] as Vector3).lerp(lip[j], t) + Vector3(0, -0.10, 0), ((lip[i] + lip[j]) * Vector3(1, 0, 1)).normalized(), 0.03, Color(0.42, 0.26, 0.18))
	for x: float in [-0.36, 0.36]:
		k.tile(T.RUST).bar(Vector3(x, 0.36, -0.95), Vector3(x, 0.36, 0.95), 0.09, 0.12, RED * 0.7, Vector3.UP, 3, 9.0)
		for z: float in [-0.5, 0.5]:
			var c := Vector3(x * 1.05, 0.20, z)
			k.tile(T.RUST).rod(c - Vector3(0.05, 0, 0), c + Vector3(0.05, 0, 0), 0.20, 0.20, 8, RED * 0.75, T.RUST)
	k.tile(T.STONE if heaped else T.SNOW)
	var hub := k.vert(Vector3(0.05, 1.52 if heaped else 1.30, 0.1), SlopeKit.grey(0.8 if heaped else 1.0), Vector2(0.5, 0.5))
	for q: Vector3 in lip:
		k.vert(q * Vector3(0.95, 1, 0.95) - Vector3.UP * 0.05, SlopeKit.grey(0.6 if heaped else 0.92), Vector2(0.5 + q.x * 0.7, 0.5 + q.z * 0.5))
	for i in 4:
		k.tri(hub, hub + 1 + i, hub + 1 + (i + 1) % 4)
	k._face_up(hub, Vector3.UP)
	if heaped:
		for i in 6:
			k.stone(Vector3(f.rng.randf_range(-0.4, 0.4), 1.34, f.rng.randf_range(-0.65, 0.65)), Vector3.ONE * f.rng.randf_range(0.15, 0.27), 4, 0.6, T.STONE, Color(0.95, 0.84, 0.72))
	p.k.append(k, xf)
	p.fine.append(f, xf)


## A cart, or several, standing on a stub of track of its own.
static func siding(view: CourseView, s: float, u: float, turn: float, carts: int, dice: int) -> void:
	var p := view.prop(s, u, turn, dice)
	var pts := []
	var half := carts * 1.25 + 2.4
	for i in 7:
		var z := lerpf(half, -half, i / 6.0)
		pts.append(p.on_snow(0, z, 0.10))
	rails(p, pts, 0.76, 0.75, 0.3)
	for i in carts:
		var z := (i - (carts - 1) * 0.5) * 2.5
		var pitch := atan2(p.snow_y(0, z + 1.0) - p.snow_y(0, z - 1.0), 2.0)
		cart(p, Transform3D(Basis(Vector3.RIGHT, -pitch), p.on_snow(0, z, 0.10)), (dice + i) % 2 == 0)
		view.solid(p.xf * Vector3(0, 0, z), 1.0)
	p.skirt(0, 0, 0.7, half - 1.8, 0.22, 0.7)
	p.done()


## A heap of crushed ore, streaked with snow, one side dug away.
static func ore(view: CourseView, s: float, u: float, big: float, dice: int) -> void:
	var p := view.prop(s, u, 0.0, dice)
	var rng := p.rng
	const N := 12
	var rows: Array[PackedVector3Array] = []
	for i in 5:
		var t := i / 4.0
		var ring := PackedVector3Array()
		for j in N:
			var a := TAU * j / N
			var r := big * lerpf(1.55, 0.18, t) * rng.randf_range(0.90, 1.10)
			ring.append(p.on_snow(cos(a) * r, sin(a) * r, big * (1.05 * pow(t, 0.9) if i else -0.15)))
		rows.append(ring)
	Rockwork.skin(p, "quarry", rows, true, Color(0.86, 0.80, 0.76), 0.22, 0.86, Vector3.ZERO)
	p.k.stone(p.on_snow(0, 0, big * 1.0), Vector3(0.35, 0.3, 0.35) * big, 4, 1.0, T.STONE, Color(0.9, 0.8, 0.7))
	for i in int(7 * big):
		var a := rng.randf() * TAU
		var r := big * rng.randf_range(0.9, 1.9)
		p.fine.stone(p.on_snow(cos(a) * r, sin(a) * r, maxf(0.0, (1.55 - r / big) * 0.62 * big)), Vector3.ONE * rng.randf_range(0.12, 0.30), 3, 0.5, T.STONE, Color(1.0, 0.86, 0.72))
	for i in 3:      # snow caught in its creases
		var a := rng.randf() * TAU
		p.k.ridge(p.on_snow(cos(a) * big * 1.35, sin(a) * big * 1.35, 0.15 * big), p.on_snow(cos(a) * big * 0.5, sin(a) * big * 0.5, 0.80 * big), 0.30 * big, 0.10, 3)
	p.done()
	view.solid(p.xf.origin, big * 1.35)


## Cut stone stacked for a train that never came.
static func blocks(view: CourseView, s: float, u: float, turn: float, dice: int) -> void:
	var p := view.prop(s, u, turn, dice)
	var rng := p.rng
	for row in 3:
		for i in 3 - row:
			for j in 2:
				var size := Vector3(rng.randf_range(1.3, 1.5), 0.9, rng.randf_range(1.1, 1.3))
				var at := Vector3((i - (2 - row) * 0.5) * 1.6 + rng.randf_range(-0.06, 0.06), p.snow_y(0, 0) + 0.35 + row * 0.92, (j - 0.5) * 1.4)
				var b := Basis(Vector3.UP, rng.randf_range(-0.08, 0.08))
				_block(p, at, size, b)
				if row == 2 or i == 0 and row == 0:
					p.k.blanket(at + Vector3(-size.x * 0.5, size.y * 0.5, -size.z * 0.5), Vector3(size.x, 0, 0), Vector3(0, 0, size.z), 0.18, 1, 1, 0.04)
	p.skirt(0, 0, 2.4, 1.35, 0.35, 0.9)
	p.done()
	for x: float in [-1.4, 0.0, 1.4]:
		view.solid(p.xf * Vector3(x, 0, 0), 1.4)


static func _block(p: Prop, at: Vector3, size: Vector3, b: Basis) -> void:
	var kit := p.ground("quarry")
	var col := Color(1.15, 1.1, 1.05) * p.tone * p.rng.randf_range(0.88, 1.08)
	for f: Array in [[Vector3.BACK, Vector3.RIGHT], [Vector3.FORWARD, Vector3.LEFT], [Vector3.RIGHT, Vector3.FORWARD], [Vector3.LEFT, Vector3.BACK]]:
		var out: Vector3 = f[0]
		var x: Vector3 = f[1]
		var hx := absf(x.dot(size)) * 0.5
		var c := out * absf(out.dot(size)) * 0.5
		var first := kit.verts.size()
		var u := p.rng.randi_range(0, 2) / 3.0
		for q: Array in [[-1, 1, 0.0, 0.02], [1, 1, 0.3, 0.02], [1, -1, 0.3, 0.24], [-1, -1, 0.0, 0.24]]:
			kit.vert(p.xf * (at + b * (c + x * hx * (q[0] as float) + Vector3.UP * size.y * 0.5 * (q[1] as float))), col * (1.0 if q[1] > 0 else 0.78), Vector2(u + (q[2] as float), q[3]))
		kit.tri(first, first + 1, first + 2)
		kit.tri(first, first + 2, first + 3)
	var top := kit.verts.size()
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		kit.vert(p.xf * (at + b * Vector3(q.x * size.x * 0.5, size.y * 0.5, q.y * size.z * 0.5)), col, Vector2(0.1 + 0.05 * q.x, 0.12 + 0.05 * q.y))
	kit.tri(top, top + 1, top + 2)
	kit.tri(top, top + 2, top + 3)


# --- The mine ----------------------------------------------------------------------

## The mouth of the mine: a set of heavy timbers in a face of cut rock, planked
## behind, the dark beyond, and a track that runs out of it.
static func portal(view: CourseView, s: float, u: float, turn: float, dice: int) -> void:
	var p := view.prop(s, u, turn, dice)
	var k := p.k
	var rng := p.rng
	# The face: a wall of rock with a hole in it, banked up behind.
	var rows: Array[PackedVector3Array] = []
	var outline: Array[Vector2] = [Vector2(-8.5, 0.6), Vector2(-7.0, 3.6), Vector2(-4.6, 6.0), Vector2(-1.4, 7.4), Vector2(2.0, 7.2), Vector2(5.0, 5.6), Vector2(7.2, 3.2), Vector2(8.6, 0.4)]
	var mouth: Array[Vector2] = [Vector2(-2.0, -0.3), Vector2(-2.0, 2.0), Vector2(-2.0, 3.6), Vector2(-0.7, 3.7), Vector2(0.7, 3.7), Vector2(2.0, 3.6), Vector2(2.0, 2.0), Vector2(2.0, -0.3)]
	for i in 4:
		var ring := PackedVector3Array()
		for j in 8:
			var q := mouth[j].lerp(outline[j], [0.0, 0.42, 1.0, 1.25][i])
			ring.append(Vector3(q.x + (rng.randf_range(-0.3, 0.3) if i else 0.0), q.y + p.snow_y(q.x, 0) * 0.5 + (rng.randf_range(-0.3, 0.3) if i else 0.0), [0.0, 0.5, -0.8, -7.0][i] + (rng.randf_range(-0.4, 0.4) if i else 0.0)))
		if i == 3:
			for j in 8:
				ring[j].y = maxf(p.snow_y(ring[j].x, ring[j].z) - 0.6, outline[j].y * 0.25)
		rows.append(ring)
	Rockwork.skin(p, "quarry", rows, false, Color(1.0, 0.96, 0.92), 0.12, 0.60, Vector3(0, 0.55, 1.0))
	# The dark.
	k.tile(T.LIGHT, 0.4, 0.4, 0.6, 0.6)
	var hole := k.verts.size()
	for q: Vector3 in [Vector3(-2.1, 3.8, -1.6), Vector3(2.1, 3.8, -1.6), Vector3(2.1, -0.4, -1.6), Vector3(-2.1, -0.4, -1.6)]:
		k.vert(q, Color(0.02, 0.02, 0.035), Vector2(0.5, 0.5))
	k.tri(hole, hole + 1, hole + 2)
	k.tri(hole, hole + 2, hole + 3)
	# Three sets of timber, one behind another, lagged with planks.
	for i in 3:
		var z := 0.95 - i * 0.95
		var c: Color = GREY * [1.0, 0.62, 0.30][i]
		for x: float in [-1.0, 1.0]:
			k.tile(T.PLANK).bar(Vector3(1.95 * x, p.snow_y(1.95 * x, z) - 0.4, z), Vector3(1.62 * x, 3.35, z), 0.42, 0.42, c * rng.randf_range(0.85, 1.05), Vector3.BACK)
		k.bar(Vector3(-2.25, 3.52, z), Vector3(2.25, 3.44, z), 0.44, 0.46, c)
		if i < 2:
			for x: float in [-1.0, 1.0]:
				for j in 5:
					var y := 0.35 + j * 0.62
					k.tile(T.PLANK).bar(Vector3((2.08 - 0.07 * j) * x, y, z), Vector3((2.08 - 0.07 * j) * x, y + rng.randf_range(-0.05, 0.05), z - 0.95), 0.08, 0.50, GREY * [0.7, 0.4][i] * rng.randf_range(0.8, 1.1), Vector3.UP, 0, 4.8)
			k.tile(T.PLANK).plate(Vector3(-2.0, 3.72, z), Vector3(-2.0, 3.72, z - 0.95), Vector3(2.0, 3.72, z - 0.95), Vector3(2.0, 3.72, z), 1, 3, GREY * [0.6, 0.35][i])
	k.ridge(Vector3(-2.2, 3.76, 0.95), Vector3(2.2, 3.68, 0.95), 0.22, 0.26, 5)
	p.fine.icicles(Vector3(-2.0, 3.28, 1.1), Vector3(2.0, 3.22, 1.1), 13, 0.75)
	board(p, Sign.TOWN, Vector3(0, 4.25, 0.98), Vector3.RIGHT, 3.6, 0.62, 0.03)
	var pts := []
	for i in 7:
		pts.append(p.on_snow(0.0, 2.2 + i * 1.6 - 1.6 * 2, 0.10))
	rails(p, pts, 0.76, 0.75, 0.2)
	cart(p, Transform3D(Basis(Vector3.UP, 0.06), p.on_snow(0, 4.6, 0.10)), true)
	# A lamp someone has lit.
	k.tile(T.STEEL).rod(Vector3(1.35, 3.25, 1.2), Vector3(1.35, 2.95, 1.2), 0.012, 0.012, 3, SlopeKit.grey(0.5))
	k.tile(T.LIGHT, 0.4, 0.4, 0.6, 0.6).loft([[Vector3(1.35, 2.95, 1.2), 0.06, 0.06, Color(1.0, 0.72, 0.32)], [Vector3(1.35, 2.80, 1.2), 0.10, 0.10, Color(1.0, 0.80, 0.42)], [Vector3(1.35, 2.66, 1.2), 0.06, 0.06, Color(1.0, 0.60, 0.22)]], 6, true, true)
	p.done()
	LiftLine.halo(view, p.xf * Vector3(1.35, 2.8, 1.35), Color(0.34, 0.19, 0.07), 2.6)
	for q: Vector2 in [Vector2(-7.0, -1.5), Vector2(-4.0, -1.0), Vector2(4.0, -1.0), Vector2(7.0, -1.5), Vector2(0, -3.0), Vector2(0, 4.6)]:
		view.solid(p.xf * Vector3(q.x, 0, q.y), 2.0 if q.y < 0.0 else 1.1)


## The headframe over the main shaft: four raking legs, back stays, and the great
## wheel that let men down and brought silver up.
static func headframe(view: CourseView, s: float, u: float, turn: float, dice: int) -> void:
	var p := view.prop(s, u, turn, dice)
	var k := p.k
	const TOP := 19.0
	var leg := func(x: float, z: float, t: float) -> Vector3:
		return Vector3(x * lerpf(3.4, 1.5, t), lerpf(p.snow_y(x * 3.4, z * 3.4) - 0.6, TOP, t), z * lerpf(3.4, 1.5, t))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k.tile(T.PLANK).bar(leg.call(x, z, 0.0), leg.call(x, z, 1.0), 0.46, 0.46, GREY * p.rng.randf_range(0.85, 1.05), Vector3.BACK, 2)
			p.mound(x * 3.4, z * 3.4, 0.4, 0.4, 0.9, 7)
		# Back stays, against the pull of the winch.
		k.bar(p.on_snow(x * 2.6, 13.5, -0.6), Vector3(x * 1.5, TOP - 1.0, 1.5), 0.44, 0.50, GREY * 0.92, Vector3.UP, 0, 4.8)
		k.bar(p.on_snow(x * 2.4, 8.8, -0.2), leg.call(x, 1.0, 0.45), 0.26, 0.26, GREY * 0.8, Vector3.UP, 0, 4.8)
		p.mound(x * 2.6, 13.5, 0.5, 0.4, 0.9, 7)
	for i in 5:
		var t0 := 0.06 + i * 0.19
		var t1 := t0 + 0.19
		var c := GREY * p.rng.randf_range(0.8, 1.0)
		for x: float in [-1.0, 1.0]:
			k.tile(T.PLANK).bar(leg.call(x, -1.0, t0), leg.call(x, 1.0, t0), 0.24, 0.30, c, Vector3.UP, 0, 4.8)
			k.bar(leg.call(-1.0, x, t0), leg.call(1.0, x, t0), 0.24, 0.30, c, Vector3.UP, 0, 4.8)
			if i < 4 and not (i == 1 and x > 0.0):          # one brace has gone
				k.bar(leg.call(x, -1.0, t0), leg.call(x, 1.0, t1), 0.17, 0.20, c * 0.85, Vector3.RIGHT, 0, 4.8)
				k.bar(leg.call(-1.0, x, t1), leg.call(1.0, x, t0), 0.17, 0.20, c * 0.85, Vector3.BACK, 0, 4.8)
			p.fine.ridge((leg.call(-1.0, x, t0) as Vector3) + Vector3.UP * 0.16, (leg.call(1.0, x, t0) as Vector3) + Vector3.UP * 0.16, 0.12, 0.12, 4)
	# The deck, the bearings, the wheel, and a hood of iron over it.
	k.tile(T.PLANK).crate(Vector3(0, TOP + 0.1, 0), Vector3(4.6, 0.22, 4.6), GREY * 0.8, Basis.IDENTITY, 2.4)
	for x: float in [-0.75, 0.75]:
		k.bar(Vector3(x, TOP + 0.2, -1.5), Vector3(x, TOP + 2.2, 0), 0.24, 0.26, GREY * 0.9, Vector3.UP)
		k.bar(Vector3(x, TOP + 0.2, 1.5), Vector3(x, TOP + 2.2, 0), 0.24, 0.26, GREY * 0.9, Vector3.UP)
	var hub := Vector3(0, TOP + 2.3, 0)
	_wheel(k, hub, Vector3.BACK, Vector3.UP, 1.75, 0.22, 8, RED, 18)
	k.tile(T.RUST).rod(hub - Vector3(1.0, 0, 0), hub + Vector3(1.0, 0, 0), 0.09, 0.09, 6, RED * 0.7, T.RUST)
	k.ridge(hub + Vector3(0, 1.76, -0.7), hub + Vector3(0, 1.76, 0.7), 0.14, 0.18, 3)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k.tile(T.PLANK).bar(Vector3(2.0 * x, TOP + 0.2, 2.0 * z), Vector3(2.0 * x, TOP + 4.7, 2.0 * z), 0.18, 0.18, GREY * 0.85, Vector3.BACK)
		var ridge := TOP + 6.0
		iron_roof(p, Vector3(0, ridge, 2.7 * x), Vector3(0, ridge, -2.7 * x), Vector3(2.8 * x, TOP + 4.6, -2.7 * x), Vector3(2.8 * x, TOP + 4.6, 2.7 * x), 0.12, 0.24)
	for z: float in [-2.45, 2.45]:
		_gable(p, Vector3(0, TOP + 4.65, z), 2.6, 1.28, signf(z))
	# Ropes: one down the shaft, one to the winding house.
	k.tile(T.STEEL).rod(hub + Vector3(0, 0, -1.75), p.on_snow(0, -1.0, 0.0), 0.035, 0.035, 3, SlopeKit.grey(0.45))
	k.rod(hub + Vector3(0, 0.6, 1.65), p.on_snow(0, 17.0, 1.6), 0.035, 0.035, 3, SlopeKit.grey(0.45))
	LiftLine._ladder(p.fine, p.on_snow(-3.3, 2.2, 0), Vector3(-1.6, TOP, 1.0), Vector3.BACK, 0.5, RED * 0.8, 0.5)
	# The collar of the shaft, boarded over.
	var sill := p.span_y(1.8, 1.8)
	k.tile(T.PLANK).crate(Vector3(0, sill.y + 0.1, 0), Vector3(3.4, 0.9 + sill.y - sill.x, 3.4), DARK * 1.2, Basis.IDENTITY, 2.4)
	k.blanket(Vector3(-1.7, sill.y + 0.55, -1.7), Vector3(3.4, 0, 0), Vector3(0, 0, 3.4), 0.28, 3, 3, 0.08)
	p.done()
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			view.solid(p.xf * Vector3(x * 3.3, 0, z * 3.3), 0.6)
		view.solid(p.xf * Vector3(x * 2.6, 0, 13.4), 0.6)
	view.solid(p.xf.origin, 2.2)


## A gable of boards: `at` is the middle of its foot, `hx` half its width.
static func _gable(p: Prop, at: Vector3, hx: float, rise: float, way: float) -> void:
	var kit := p.ground("barnwood")
	for face in 2:
		var first := kit.verts.size()
		for q: Vector2 in [Vector2(-hx, 0), Vector2(0, rise), Vector2(hx, 0)]:
			kit.vert(p.xf * (at + Vector3(q.x, q.y, -0.03 * face * way)), GREY * 0.75 * p.tone * (1.0 if face == 0 else 0.45), Vector2((q.x + 10.0) / 2.4, (rise - q.y) / RUN))
		kit.tri(first, first + 1, first + 2)
		kit._face_up(first, p.xf.basis * Vector3(0, 0, way if face == 0 else -way))


## The conveyor: a covered gallery on trestles, slung across the piste from the
## crusher on one side to the bins on the other. Its belt hangs out in rags.
static func conveyor(view: CourseView, s: float) -> void:
	var p := view.prop(s, 0.0, 0.0, 268)
	var k := p.k
	var rng := p.rng
	const X := 30.0
	var line := func(x: float) -> Vector3: return Vector3(x, 12.6 + 0.10 * x, -0.10 * x)
	var n := 12
	# Two lattice sides with a floor between them.
	for z: float in [-1.15, 1.15]:
		for i in n:
			var a: Vector3 = line.call(lerpf(-X, X, float(i) / n)) + Vector3(0, 0, z)
			var b: Vector3 = line.call(lerpf(-X, X, float(i + 1) / n)) + Vector3(0, 0, z)
			var up := Vector3.UP * 2.3
			k.tile(T.PLANK).bar(a, b, 0.24, 0.34, GREY * 0.9, Vector3.UP, 0, 4.8)
			k.bar(a + up, b + up, 0.20, 0.24, GREY * 0.9, Vector3.UP, 0, 4.8)
			k.bar(a, a + up, 0.18, 0.18, GREY * 0.85, Vector3.BACK, 0, 4.8)
			k.bar(a if i % 2 else a + up, b + up if i % 2 else b, 0.13, 0.15, GREY * 0.8, Vector3.BACK, 0, 4.8)
			# Boards over some of the bays, others open to the sky.
			var shut := rng.randf()
			if shut < 0.62:
				var l := a if z > 0.0 else b
				var r := b if z > 0.0 else a
				var o := Vector3(0, 0, 0.12 * signf(z))
				_boards(p, l + up + o, r + up + o, r + Vector3.UP * (0.1 if shut < 0.4 else 1.2) + o, l + Vector3.UP * 0.1 + o, i * 1.7, GREY * rng.randf_range(0.7, 0.85))
	for i in n:
		var a: Vector3 = line.call(lerpf(-X, X, float(i) / n))
		var b: Vector3 = line.call(lerpf(-X, X, float(i + 1) / n))
		if i % 5 != 3:
			_boards(p, a + Vector3(0, 0.1, -1.1), b + Vector3(0, 0.1, -1.1), b + Vector3(0, 0.1, 1.1), a + Vector3(0, 0.1, 1.1), i * 5.0, GREY * 0.7, true)
		# Rollers, and the belt over them.
		for t: float in [0.25, 0.75]:
			var q := a.lerp(b, t) + Vector3.UP * 0.62
			p.fine.tile(T.RUST).rod(q - Vector3(0, 0, 0.62), q + Vector3(0, 0, 0.62), 0.09, 0.09, 6, RED * 0.8, T.RUST)
		if i % 6 != 4:
			k.tile(T.TREAD).leaf(a + Vector3(0, 0.74, -0.55), b + Vector3(0, 0.74, -0.55), b + Vector3(0, 0.74, 0.55), a + Vector3(0, 0.74, 0.55), 1, 1, SlopeKit.grey(0.9))
	# Where the belt has parted it hangs down through the floor.
	var tear: Vector3 = line.call(lerpf(-X, X, 4.0 / n)) + Vector3.UP * 0.74
	k.tile(T.TREAD).leaf(tear + Vector3(0, 0, -0.55), tear + Vector3(0, 0, 0.55), tear + Vector3(0.7, -3.4, 0.62), tear + Vector3(0.5, -3.1, -0.48), 1, 3, SlopeKit.grey(0.8))
	# A pitched iron roof the whole way.
	for side: float in [-1.0, 1.0]:
		var a: Vector3 = line.call(-X - 0.4) + Vector3.UP * 3.35
		var b: Vector3 = line.call(X + 0.4) + Vector3.UP * 3.35
		var over := Vector3(0, -0.95, 1.65 * side)
		if side > 0.0:
			iron_roof(p, a, b, b + over, a + over, 0.09, 0.30)
		else:
			iron_roof(p, b, a, a + over, b + over, 0.09, 0.30)
		p.fine.icicles(a + over, b + over, 36, 0.9)
	k.ridge((line.call(-X) as Vector3) + Vector3.UP * 3.62, (line.call(X) as Vector3) + Vector3.UP * 3.62, 0.35, 0.22, 14)
	# Trestles, well clear of the piste.
	for x: float in [-29.0, -21.8, 21.8, 29.0]:
		var top: Vector3 = line.call(x)
		var ends := []
		for z: float in [-1.0, 1.0]:
			var foot := p.on_snow(x, top.z + z * 2.9, -0.6)
			k.tile(T.PLANK).bar(foot, top + Vector3(0, -0.15, z * 1.15), 0.42, 0.42, GREY * rng.randf_range(0.85, 1.0), Vector3.RIGHT, 0, 4.8)
			ends.append([foot, top + Vector3(0, -0.15, z * 1.15)])
			p.mound(x, foot.z, 0.35, 0.35, 0.8, 7)
			view.solid(p.xf * Vector3(x, 0, foot.z), 0.6)
		for i in 3:
			var t0 := 0.12 + i * 0.28
			var a0: Vector3 = (ends[0][0] as Vector3).lerp(ends[0][1], t0)
			var b0: Vector3 = (ends[1][0] as Vector3).lerp(ends[1][1], t0)
			var a1: Vector3 = (ends[0][0] as Vector3).lerp(ends[0][1], t0 + 0.28)
			var b1: Vector3 = (ends[1][0] as Vector3).lerp(ends[1][1], t0 + 0.28)
			k.tile(T.PLANK).bar(a0, b0, 0.20, 0.26, GREY * 0.85, Vector3.UP, 0, 4.8)
			k.bar(a0, b1, 0.14, 0.18, GREY * 0.75, Vector3.RIGHT, 0, 4.8)
			k.bar(b0, a1, 0.14, 0.18, GREY * 0.75, Vector3.RIGHT, 0, 4.8)
	# The bins it filled: a tall box on legs with chutes at its foot.
	_bin(p, view, (line.call(X) as Vector3) + Vector3(3.2, 0, 0), 1.0)
	_bin(p, view, (line.call(-X) as Vector3) + Vector3(-3.2, 0, 0), -1.0)
	p.done()


static func _bin(p: Prop, view: CourseView, at: Vector3, side: float) -> void:
	var k := p.k
	var low := at.y - 4.6
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k.tile(T.PLANK).bar(p.on_snow(at.x + x * 2.7, at.z + z * 2.7, -0.6), Vector3(at.x + x * 2.7, at.y + 3.4, at.z + z * 2.7), 0.40, 0.40, GREY * 0.9, Vector3.BACK)
	for i in 4:
		var b := Basis(Vector3.UP, i * PI * 0.5)
		wall(p, Vector3(at.x, low, at.z) + b * Vector3(-2.7, 0, 2.7), Vector3(at.x, low, at.z) + b * Vector3(2.7, 0, 2.7), func(_t: float) -> float: return 8.0, 0.05, GREY * 0.78)
		k.tile(T.PLANK).bar(Vector3(at.x, low, at.z) + b * Vector3(-2.8, 0, 2.8), Vector3(at.x, low, at.z) + b * Vector3(2.8, 0, 2.8), 0.26, 0.32, GREY * 0.8, Vector3.UP, 0, 4.8)
		k.bar(Vector3(at.x, low + 4.0, at.z) + b * Vector3(-2.8, 0, 2.8), Vector3(at.x, low + 4.0, at.z) + b * Vector3(2.8, 0, 2.8), 0.20, 0.26, GREY * 0.8, Vector3.UP, 0, 4.8)
	iron_roof(p, Vector3(at.x - 3.2 * side, at.y + 5.0, at.z + 3.2 * side), Vector3(at.x - 3.2 * side, at.y + 5.0, at.z - 3.2 * side), Vector3(at.x + 3.2 * side, at.y + 3.4, at.z - 3.2 * side), Vector3(at.x + 3.2 * side, at.y + 3.4, at.z + 3.2 * side), 0.10, 0.30)
	k.tile(T.RUST).leaf(Vector3(at.x - 0.6, low, at.z + 2.7), Vector3(at.x + 0.6, low, at.z + 2.7), Vector3(at.x + 0.6, low - 1.6, at.z + 4.2), Vector3(at.x - 0.6, low - 1.6, at.z + 4.2), 1, 2, RED)
	p.skirt(at.x, at.z, 2.9, 2.9, 0.4, 1.2)
	for x: float in [-1.6, 1.6]:
		for z: float in [-1.6, 1.6]:
			view.solid(p.xf * Vector3(at.x + x, 0, at.z + z), 1.7)


## A stiff-legged crane at the lip of a bench, its hook still down.
static func derrick(view: CourseView, s: float, u: float, turn: float, dice: int) -> void:
	var p := view.prop(s, u, turn, dice)
	var k := p.k
	const TOP := 9.0
	k.tile(T.BARK).rod(p.on_snow(0, 0, -0.5), Vector3(0, TOP, 0), 0.26, 0.20, 7, GREY, T.GRAIN)
	for z: float in [-1.0, 1.0]:
		k.tile(T.PLANK).bar(p.on_snow(4.6, z * 4.6, -0.4), Vector3(0, TOP - 0.2, 0), 0.28, 0.28, GREY * 0.9, Vector3.UP, 0, 4.8)
		k.bar(p.on_snow(4.6, z * 4.6, 0.05), p.on_snow(0, 0, 0.12), 0.26, 0.26, GREY * 0.8, Vector3.UP, 0, 4.8)
		p.mound(4.6, z * 4.6, 0.35, 0.3, 0.8, 6)
		view.solid(p.xf * Vector3(4.6, 0, z * 4.6), 0.5)
	var tip := Vector3(-7.4, TOP - 1.2, 0.8)
	var heel := Vector3(-0.2, p.snow_y(0, 0) + 1.0, 0)
	k.tile(T.BARK).rod(heel, tip, 0.20, 0.13, 6, GREY * 0.95, T.GRAIN)
	k.tile(T.STEEL).rod(Vector3(0, TOP, 0), tip, 0.025, 0.025, 3, SlopeKit.grey(0.4))
	k.rod(tip, tip - Vector3.UP * 3.6, 0.022, 0.022, 3, SlopeKit.grey(0.4))
	k.tile(T.RUST).tube([tip - Vector3.UP * 3.6, tip - Vector3.UP * 4.0, tip + Vector3(0.18, -4.2, 0), tip + Vector3(0.30, -4.0, 0)], [0.05, 0.06, 0.05, 0.03], 4, RED * 0.8)
	_wheel(k, tip, Vector3.RIGHT, Vector3.UP, 0.28, 0.09, 4, RED * 0.9, 8)
	_wheel(k, Vector3(0.55, heel.y + 0.1, 0.35), Vector3.RIGHT, Vector3.UP, 0.55, 0.12, 6, RED, 12, true)
	k.tile(T.RUST).rod(Vector3(0.55, heel.y + 0.1, -0.5), Vector3(0.55, heel.y + 0.1, 0.45), 0.22, 0.22, 8, RED * 0.7, T.RUST)
	k.ridge(heel + (tip - heel) * 0.2 + Vector3.UP * 0.18, tip + Vector3.UP * 0.12, 0.14, 0.12, 6)
	p.mound(0, 0, 0.6, 0.35, 1.0, 8)
	p.done()
	view.solid(p.xf.origin, 0.9)


## Where the powder was kept: thick stone, an iron door, and a wall of earth's
## width between it and anybody else.
static func powder_house(view: CourseView, s: float, u: float, turn: float, dice: int) -> void:
	var p := view.prop(s, u, turn, dice)
	var k := p.k
	var lie := p.span_y(1.9, 1.6)
	for row in 4:
		for i in 4:
			var b := Basis(Vector3.UP, i * PI * 0.5)
			var h := Vector2(1.9, 1.6) if i % 2 == 0 else Vector2(1.6, 1.9)
			var n := 3
			for j in n:
				if i == 0 and j == 1 and row < 3:
					continue
				var x := lerpf(-h.x, h.x, (j + 0.5) / n) + (0.2 if row % 2 else -0.05)
				_block(p, Vector3(0, lie.x + 0.25 + row * 0.62, 0) + b * Vector3(x, 0, h.y - 0.2), Vector3(h.x * 2.0 / n - 0.03, 0.60, 0.42), b)
	k.tile(T.RUST).crate(Vector3(0, lie.x + 0.95, 1.42), Vector3(1.05, 1.85, 0.10), RED * 0.9, Basis.IDENTITY, 9.0)
	for y: float in [0.45, 1.0, 1.55]:
		p.fine.tile(T.RUST).bar(Vector3(-0.5, lie.x + y, 1.50), Vector3(0.5, lie.x + y, 1.50), 0.10, 0.03, RED * 0.6, Vector3.UP, 3, 9.0)
	p.fine.tile(T.STEEL).crate(Vector3(0.34, lie.x + 1.0, 1.54), Vector3(0.14, 0.18, 0.06), SlopeKit.grey(0.5), Basis.IDENTITY, 9.0)
	Trackside.roof(p, Vector3(0, lie.x + 2.55, 0), 2.0, 1.7, 0.9, 0.35, 0.42, 4, GREY * 0.8, 3)
	_gable(p, Vector3(0, lie.x + 2.5, 1.62), 1.95, 0.88, 1.0)
	_gable(p, Vector3(0, lie.x + 2.5, -1.62), 1.95, 0.88, -1.0)
	board(p, Sign.DYNAMITE, Vector3(0, lie.x + 2.30, 1.70), Vector3.RIGHT, 2.6, 0.46, -0.04)
	p.skirt(0, 0, 1.95, 1.65, 0.45, 1.1)
	# Boxes that were never opened.
	for i in 3:
		var at := p.on_snow(-2.7 + 0.1 * i, 0.6 - 0.62 * (i % 2), 0.22 + 0.42 * float(i == 2))
		k.tile(T.PLANK).crate(at, Vector3(0.75, 0.42, 0.55), Color(1.35, 1.02, 0.72), Basis(Vector3.UP, 0.1 * i), 9.0)
	p.done()
	view.solid(p.xf.origin, 2.5)
	view.solid(p.xf * Vector3(-2.7, 0, 0.3), 0.7)


# --- The ore line ----------------------------------------------------------------------

## The raised line inside the long bend: the bed itself is packed snow, but it lies
## on a timber trestle. Bents stand against both its sides, sleepers' ends stick out
## of the snow, and at the gap the whole of it is splintered.
static func trestle(view: CourseView, trail: Cutoff, from: float, to: float, gap: Vector2) -> void:
	var s := from
	var n := 0
	var last := []
	while s <= to:
		var mid := trail.bed_at(s)
		var half := CourseDef.key_at(trail.half, s)
		var lift := CourseDef.key_at(trail.lift, s)
		var p := view.prop(s, mid, 0.0, int(s))
		var k := p.k
		var rng := p.rng
		var broken := s > gap.x - 1.0 and s < gap.y + 2.0
		var tops := []
		for side: float in [-1.0, 1.0]:
			var x := side * (half + 0.55)
			var deck := p.snow_y(x - side * 0.5, 0) + 0.10
			var foot := p.on_snow(side * (half + 3.5), 0, -0.4)
			tops.append(p.xf * Vector3(x, deck, 0))
			if lift > 1.3 or broken:
				var top := Vector3(x, deck - 0.1, 0)
				if broken:
					# Snapped legs, leaning any way, with torn ends.
					top = foot.lerp(Vector3(x, foot.y + 4.4, 0), rng.randf_range(0.35, 0.95)) + Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.7, 0.7))
				k.tile(T.BARK).rod(foot, top, 0.19, 0.16, 6, GREY * rng.randf_range(0.75, 1.05), T.GRAIN)
				if broken:
					for j in 3:
						p.fine.tile(T.GRAIN).rod(top, top + (top - foot).normalized() * rng.randf_range(0.25, 0.6) + Vector3(rng.randf_range(-0.1, 0.1), 0, rng.randf_range(-0.1, 0.1)), 0.06, 0.005, 3, Color(1.5, 1.25, 0.95))
				else:
					var in_foot := p.on_snow(side * (half + 2.0), 0, -0.3)
					k.rod(in_foot, Vector3(x - side * 0.25, deck - 0.1, 0), 0.16, 0.14, 5, GREY * 0.85)
					k.tile(T.PLANK).bar(foot.lerp(top, 0.45), Vector3(side * (half + 0.9), foot.lerp(top, 0.45).y + 0.4, 0), 0.12, 0.18, GREY * 0.8, Vector3.UP, 2)
				p.mound(foot.x, 0, 0.2, 0.2, 0.6, 5)
			if not broken:
				# The cap, sticking out past the bed, and a post for a guard rail.
				k.tile(T.PLANK).bar(Vector3(x - side * 0.9, deck, 0), Vector3(x + side * 0.55, deck - 0.02, 0), 0.30, 0.30, GREY * rng.randf_range(0.8, 1.05), Vector3.UP)
				p.fine.ridge(Vector3(x - side * 0.2, deck + 0.17, 0), Vector3(x + side * 0.55, deck + 0.15, 0), 0.15, 0.10, 2)
				if lift > 1.3 and n % 2 == 0:
					k.bar(Vector3(x + side * 0.35, deck, 0), Vector3(x + side * 0.40, deck + 1.0, 0), 0.13, 0.13, GREY * 0.95, Vector3.BACK, 2)
		if last.size() and not broken and lift > 1.3:
			for e in 2:
				var a := p._back * (last[e] as Vector3)
				var b := p._back * (tops[e] as Vector3)
				k.tile(T.PLANK).bar(a - Vector3.UP * 0.22, b - Vector3.UP * 0.22, 0.24, 0.32, GREY * rng.randf_range(0.75, 0.95), Vector3.UP, 0, 4.8)
				# Rail over the edge timber, rusty, one length missing now and then.
				if rng.randf() < 0.85:
					k.tile(T.RUST).bar(a + Vector3.UP * 0.16, b + Vector3.UP * 0.16, 0.08, 0.14, RED, Vector3.UP, 0, 9.0)
				if n % 2 == 0 and rng.randf() < 0.75:
					var o := Vector3((0.4 if e else -0.4), 0.92, 0)
					k.tile(T.PLANK).bar(a + o, b + o, 0.07, 0.16, GREY * rng.randf_range(0.8, 1.05), Vector3.UP)
				# Cribbing: planks laid level against the bank between the bents, some gone.
				for j in 5:
					if rng.randf() < 0.24:
						continue
					var f0 := j / 5.0 + 0.03
					var f1 := (j + 1) / 5.0 - 0.02
					var lie := func(q: Vector3, f: float) -> Vector3:
						var o2 := (-1.0 if e == 0 else 1.0)
						var x2 := q.x + o2 * lerpf(0.35, 2.9, f)
						return Vector3(x2, maxf(p.snow_y(x2, q.z) + 0.10, lerpf(q.y - 0.3, p.snow_y(q.x + o2 * 2.9, q.z) + 0.1, f)), q.z)
					var c0: Vector3 = lie.call(a, f0)
					var c1: Vector3 = lie.call(b, f0)
					var d0: Vector3 = lie.call(a, f1)
					var d1: Vector3 = lie.call(b, f1)
					var shade := GREY * rng.randf_range(0.62, 0.90)
					if e == 0:
						_boards(p, c1, c0, d0, d1, n * 4.6 + j * 1.3, shade, true)
					else:
						_boards(p, c0, c1, d1, d0, n * 4.6 + j * 1.3, shade, true)
				# Long braces from bent to bent.
				var down := Vector3((2.0 if e else -2.0), -2.6, 0)
				k.tile(T.PLANK).bar(a + (down if n % 2 else Vector3.ZERO), b + (Vector3.ZERO if n % 2 else down), 0.10, 0.18, GREY * 0.72, Vector3.UP, 0, 4.8)
		if broken:
			# Rails that lost what held them up, curling into the gap.
			if s < gap.x + 2.0 or s > gap.y - 2.0:
				var into := -1.0 if s < gap.x + 2.0 else 1.0
				for x: float in [-half - 0.4, half + 0.4]:
					var y := p.snow_y(x, -into * 3.0) + 0.2
					k.tile(T.RUST).tube([Vector3(x, y, -into * 2.4), Vector3(x * 1.01, y - 0.15, 0.6 * into), Vector3(x * 1.06, y - 1.0, 2.6 * into), Vector3(x * 1.16, y - 2.5, 3.8 * into)], [0.06], 4, RED)
			last = []
		else:
			last = tops
		p.done()
		s += 5.0 if broken else 4.6
		n += 1


# --- The town ---------------------------------------------------------------------------

## One building of the street: a false front taller than what it hides, a boardwalk
## under a porch, windows boarded, broken or, in one or two, lit. The piste is on its
## +Z side. `row` is its sign, -1 for none.
static func store(view: CourseView, s: float, side: float, wide: float, tall: float, row: int, lit: bool, dice: int) -> void:
	var u := (CourseDef.key_at(view.course.width_keys, s) + 7.0 + 4.0) * side
	var p := view.prop(s, u, -PI * 0.5 * side, dice)
	var k := p.k
	var rng := p.rng
	p.soil = 1.4
	p.tier = "house"
	var hx := wide * 0.5
	const HZ := 4.0
	const DEEP := 2.5
	var lie := p.span_y(hx, HZ + DEEP)
	var y0 := lie.y + 0.35
	var tint: Color = [Color(1.12, 1.08, 1.04), Color(1.15, 0.92, 0.78), Color(0.95, 1.05, 1.02), Color(1.22, 1.14, 0.94), Color(1.05, 0.86, 0.80)][dice % 5]
	var body := tall - 2.0          # how high the real house behind stands
	# Skirting down to the snow, sides, back.
	for q: Array in [[Vector3(-hx, 0, HZ), Vector3(hx, 0, HZ), tall, 0.012], [Vector3(hx, 0, HZ), Vector3(hx, 0, -HZ), body, 0.05], [Vector3(-hx, 0, -HZ), Vector3(-hx, 0, HZ), body, 0.05], [Vector3(hx, 0, -HZ), Vector3(-hx, 0, -HZ), body, 0.03]]:
		var a: Vector3 = q[0]
		var b: Vector3 = q[1]
		var h: float = q[2]
		var front: bool = q[2] == tall
		if front:
			# Weatherboards laid level, in lengths.
			var n := ceili(wide / 3.2)
			for i in n:
				var l := a.lerp(b, float(i) / n) + Vector3.UP * y0
				var r := a.lerp(b, float(i + 1) / n) + Vector3.UP * y0
				_boards(p, l + Vector3.UP * h, r + Vector3.UP * h, r - Vector3.UP * 0.1, l - Vector3.UP * 0.1, i * 1.7, tint * rng.randf_range(0.92, 1.06), true)
		else:
			wall(p, a, b, func(_t: float) -> float: return y0 + h, q[3], tint * 0.88, func(t: float) -> float: return p.snow_y(lerpf(a.x, b.x, t), lerpf(a.z, b.z, t)) - 0.3)
	# Its roof falls away to the back, out of sight behind the front.
	iron_roof(p, Vector3(-hx - 0.2, y0 + body + 0.9, HZ - 0.1), Vector3(-hx - 0.2, y0 + body - 0.1, -HZ - 0.5), Vector3(hx + 0.2, y0 + body - 0.1, -HZ - 0.5), Vector3(hx + 0.2, y0 + body + 0.9, HZ - 0.1), 0.05, 0.36)
	# Cornice: a deep moulding on brackets, sagging where a bracket has gone.
	var sag := rng.randf_range(0.0, 0.16)
	var top := y0 + tall
	k.tile(T.PLANK).bar(Vector3(-hx - 0.25, top + 0.05, HZ + 0.14), Vector3(0, top + 0.05 - sag * 0.4, HZ + 0.14), 0.55, 0.20, tint * 1.05, Vector3.UP, 3, 6.0)
	k.bar(Vector3(0, top + 0.05 - sag * 0.4, HZ + 0.14), Vector3(hx + 0.25, top + 0.05 - sag, HZ + 0.14), 0.55, 0.20, tint * 1.05, Vector3.UP, 3, 6.0)
	p.fine.tile(T.PLANK).bar(Vector3(-hx - 0.1, top - 0.32, HZ + 0.09), Vector3(hx + 0.1, top - 0.32 - sag * 0.6, HZ + 0.09), 0.18, 0.30, tint * 0.85)
	for i in 5:
		var x := lerpf(-hx + 0.2, hx - 0.2, i / 4.0)
		if rng.randf() < 0.85:
			p.fine.tile(T.PLANK).bar(Vector3(x, top - 0.70, HZ + 0.12), Vector3(x, top - 0.06, HZ + 0.32), 0.14, 0.16, tint * 0.9, Vector3.BACK)
	k.ridge(Vector3(-hx - 0.2, top + 0.16, HZ + 0.12), Vector3(hx + 0.2, top + 0.14 - sag, HZ + 0.12), 0.28, 0.24, 3)
	p.fine.icicles(Vector3(-hx, top - 0.06, HZ + 0.40), Vector3(hx, top - 0.06 - sag, HZ + 0.40), int(wide * 1.6), 0.55)
	for x: float in [-hx, hx]:
		k.tile(T.PLANK).bar(Vector3(x, y0 - 0.3, HZ + 0.05), Vector3(x, top, HZ + 0.05), 0.24, 0.16, tint * 0.95, Vector3.BACK, 0, 4.8)
	if row >= 0:
		board(p, row, Vector3(0, y0 + tall - 1.35, HZ + 0.12), Vector3.RIGHT, minf(wide - 1.2, 6.4), 0.98, rng.randf_range(-0.035, 0.035))
	# Boardwalk: joists on stumps, planks laid across them, some gone.
	var planks := roundi(wide / 0.62)
	for i in planks:
		if rng.randf() < 0.08:
			continue
		var x := lerpf(-hx, hx, (i + 0.5) / planks)
		p.fine.tile(T.PLANK).bar(Vector3(x, y0 - 0.05 + rng.randf_range(-0.02, 0.02), HZ), Vector3(x, y0 - 0.05 + rng.randf_range(-0.03, 0.03), HZ + DEEP + rng.randf_range(-0.04, 0.10)), 0.56, 0.07, GREY * rng.randf_range(0.72, 1.05), Vector3.UP, 2)
	var edge := HZ + DEEP - 0.1
	p.far.tile(T.PLANK).face(Vector3(-hx, y0 - 0.02, HZ), Vector3(hx, y0 - 0.02, HZ), Vector3(hx, y0 - 0.02, HZ + DEEP), Vector3(-hx, y0 - 0.02, HZ + DEEP), GREY * 0.85)
	p.fine.tile(T.PLANK).bar(Vector3(-hx, y0 - 0.20, edge), Vector3(hx, y0 - 0.20, edge), 0.16, 0.24, GREY * 0.7)
	wall(p, Vector3(-hx, 0, edge), Vector3(hx, 0, edge), func(_t: float) -> float: return y0 - 0.2, 0.10, GREY * 0.62, func(t: float) -> float: return p.snow_y(lerpf(-hx, hx, t), edge) - 0.3)
	# The porch over it, its own roof carrying a winter.
	var eave := y0 + 2.55
	for i in 4:
		var x := lerpf(-hx + 0.12, hx - 0.12, i / 3.0)
		var lean := rng.randf_range(-0.05, 0.05)
		k.tile(T.PLANK).bar(Vector3(x, y0 - 0.2, edge), Vector3(x + lean, eave, edge), 0.15, 0.15, tint * 0.95, Vector3.BACK, 0, 4.8)
		for way: float in [-1.0, 1.0]:
			if absf(x + way) < hx:
				p.fine.tile(T.PLANK).bar(Vector3(x + lean * 0.7, eave - 0.55, edge), Vector3(x + way * 0.52, eave - 0.05, edge), 0.08, 0.10, tint * 0.85, Vector3.BACK, 0, 4.8)
	k.tile(T.PLANK).bar(Vector3(-hx - 0.1, eave + 0.05, edge), Vector3(hx + 0.1, eave + 0.05 - sag * 0.5, edge), 0.16, 0.22, tint * 0.9)
	var a := Vector3(-hx - 0.15, eave + 0.75, HZ + 0.05)
	var b := Vector3(hx + 0.15, eave + 0.75, HZ + 0.05)
	var fall := Vector3(0, -0.62, DEEP + 0.25)
	iron_roof(p, a, b, b + fall, a + fall, 0.07, 0.30)
	p.fine.icicles(a + fall, b + fall, int(wide * 2.0), 0.8)
	# Doors and windows.
	Trackside._door(p.fine, p.fine, Vector3(-hx * 0.08, y0, HZ + 0.05), Vector3.RIGHT, Vector3.BACK, 0.52, tint * 0.75)
	for x: float in [-hx * 0.60, hx * 0.52]:
		_window(p, Vector3(x, y0 + 1.45, HZ + 0.05), 0.72, 0.68, lit and x < 0.0, tint)
	if tall > 6.4:
		for i in 3:
			_window(p, Vector3((i - 1) * hx * 0.62, y0 + 4.15, HZ + 0.05), 0.42, 0.60, lit and i == 1, tint)
	var pipe := Vector3(hx * 0.4, y0 + body, -1.5)
	k.tile(T.RUST).rod(pipe - Vector3.UP * 0.5, pipe + Vector3.UP * 1.9, 0.13, 0.13, 5, RED, T.RUST)
	k.loft([[pipe + Vector3.UP * 2.2, 0.02, 0.02, RED * 0.8], [pipe + Vector3.UP * 1.98, 0.26, 0.26, RED * 0.7]], 7, true, true)
	# What was left out on the boards.
	k = p.fine
	match dice % 4:
		0:
			for i in 2:
				Village.barrel(p, Vector3(hx - 0.7 - i * 0.7, y0, HZ + 0.55), Vector3.UP, Color(1.0, 0.82, 0.66))
		1:
			k.tile(T.PLANK).crate(Vector3(-hx + 0.8, y0 + 0.36, HZ + 0.6), Vector3(0.95, 0.72, 0.75), GREY * 0.95, Basis(Vector3.UP, 0.2), 9.0)
			k.crate(Vector3(-hx + 0.95, y0 + 0.98, HZ + 0.6), Vector3(0.62, 0.50, 0.6), GREY * 0.8, Basis(Vector3.UP, -0.3), 9.0)
		2:
			k.tile(T.PLANK).bar(Vector3(hx * 0.2, y0 + 0.45, HZ + 0.45), Vector3(hx * 0.8, y0 + 0.45, HZ + 0.45), 0.42, 0.07, GREY)
			for x: float in [0.25, 0.75]:
				k.bar(Vector3(hx * x, y0, HZ + 0.45), Vector3(hx * x, y0 + 0.42, HZ + 0.45), 0.36, 0.07, GREY * 0.8, Vector3.RIGHT)
	p.skirt(0, (DEEP) * 0.5, hx, HZ + DEEP * 0.5, 0.42, 1.2)
	if dice % 3 == 0:         # drifted half way up one side
		p.k.ridge(p.on_snow(hx + 0.4, HZ * 0.8, 0.0), p.on_snow(hx + 0.4, -HZ, 0.0), 1.4, 1.5, 4)
	p.done()
	var step := maxf(wide / 3.0, 2.4)
	var x := -hx + 1.6
	while x <= hx - 1.4:
		for z: float in [-2.4, 1.0, 4.4]:
			view.solid(p.xf * Vector3(x, 0, z), 2.0)
		x += step


## A window: lit, dark, broken, or shut for good with planks.
static func _window(p: Prop, at: Vector3, hw: float, hh: float, lit: bool, tint: Color) -> void:
	# From down the street a window is a dark pane in a pale frame, or a warm one.
	Trackside.window(p.fine, p.fine, at, Vector3.RIGHT, Vector3.BACK, hw, hh, lit, tint * 0.9)
	var far := Vector3(0, 0, 0.05)
	for ring in 2:
		var x := hw + 0.12 * (1 - ring)
		var y := hh + 0.12 * (1 - ring)
		p.far.tile(T.PLANK if ring == 0 else (T.LIGHT if lit else T.TREAD), 0.4, 0.4, 0.6, 0.6)
		p.far.face(at + far + Vector3(-x, y, 0.03 * ring), at + far + Vector3(x, y, 0.03 * ring), at + far + Vector3(x, -y, 0.03 * ring), at + far + Vector3(-x, -y, 0.03 * ring), tint if ring == 0 else (Color(1.0, 0.74, 0.36) if lit else SlopeKit.grey(0.35)))
	if lit:
		return
	var way := p.rng.randf()
	if way < 0.45:
		for i in 2:
			var y := (i - 0.5) * hh * 1.1
			var t := p.rng.randf_range(-0.22, 0.22)
			p.fine.tile(T.PLANK).bar(at + Vector3(-hw - 0.15, y - t, 0.13), at + Vector3(hw + 0.15, y + t, 0.13), 0.24, 0.04, GREY * p.rng.randf_range(0.8, 1.1), Vector3.UP)
	elif way < 0.72:
		p.fine.tile(T.TREAD, 0.1, 0.1, 0.2, 0.2)
		p.fine.vert(at + Vector3(-hw * 0.7, hh * 0.8, -0.07), SlopeKit.grey(0.2))
		p.fine.vert(at + Vector3(hw * 0.8, hh * 0.35, -0.07), SlopeKit.grey(0.2))
		p.fine.vert(at + Vector3(-hw * 0.1, -hh * 0.75, -0.07), SlopeKit.grey(0.2))
		var n := p.fine.verts.size()
		p.fine.tri(n - 3, n - 2, n - 1)


## A cabin that has given up: log walls down to different heights, the roof lying
## across them in two halves, a chimney still standing.
static func ruin(view: CourseView, s: float, u: float, turn: float, dice: int) -> void:
	var p := view.prop(s, u, turn, dice)
	var k := p.k
	var rng := p.rng
	const HX := 2.6
	const HZ := 2.1
	var lie := p.span_y(HX, HZ)
	for i in 4:
		var b := Basis(Vector3.UP, i * PI * 0.5)
		var h := Vector2(HX, HZ) if i % 2 == 0 else Vector2(HZ, HX)
		var rows: int = [3, 7, 6, 4][(i + dice) % 4]
		for r in rows:
			var y := lie.x + 0.05 + r * 0.31
			var short := 0.0 if r < rows - 2 else rng.randf_range(0.5, 2.2)
			var a := b * Vector3(-h.x - 0.3, 0, h.y)
			var c := b * Vector3(h.x + 0.3 - short, 0, h.y)
			k.tile(T.BARK).rod(a + Vector3.UP * (y + 0.15 * (i % 2)), c + Vector3.UP * (y + 0.15 * (i % 2) - (0.2 if short > 1.4 else 0.0)), 0.17, 0.155, 6, GREY * rng.randf_range(0.65, 0.95), T.GRAIN)
			if r == rows - 1:
				k.ridge(a + Vector3.UP * (y + 0.15 * (i % 2) + 0.15), c + Vector3.UP * (y + 0.15 * (i % 2) + 0.13), 0.17, 0.14, 4)
	# The roof: one half leaning on the wall, one flat on the floor.
	var o := Vector3(-HX, lie.x + 1.9, -HZ - 0.4)
	_boards(p, o, o + Vector3(0, 0.1, 5.0), o + Vector3(3.6, -1.7, 4.8), o + Vector3(3.4, -1.6, 0.1), 0.0, GREY * 0.85)
	k.blanket(o + Vector3(0, 0.05, 0), Vector3(3.4, -1.6, 0.1), Vector3(0, 0.1, 5.0), 0.34, 3, 3, 0.06)
	for i in 4:
		var z := -HZ + i * 1.4
		k.tile(T.BARK).rod(Vector3(-HX + 0.3, lie.x + 1.7, z), Vector3(HX * rng.randf_range(0.3, 1.2), lie.x + rng.randf_range(0.2, 0.7), z + rng.randf_range(-0.4, 0.4)), 0.10, 0.08, 5, GREY * 0.7, T.GRAIN)
	k.stone(Vector3(0.9, lie.x + 0.25, 0.5), Vector3(1.6, 0.55, 1.3), 4, 1.0, T.SNOW)
	for r in 6:
		_block(p, Vector3(HX + 0.35, lie.x + 0.25 + r * 0.55, -0.4), Vector3(0.95 - r * 0.05, 0.52, 0.95 - r * 0.05), Basis(Vector3.UP, 0.05 * (r % 3)))
	k.blanket(Vector3(HX, lie.x + 3.28, -0.75), Vector3(0.7, 0, 0), Vector3(0, 0, 0.7), 0.18, 1, 1, 0.03)
	p.skirt(0, 0, HX + 0.2, HZ + 0.2, 0.5, 1.2)
	p.done()
	view.solid(p.xf * Vector3(-1.1, 0, 0), 2.4)
	view.solid(p.xf * Vector3(1.4, 0, 0), 2.4)


## A water tank on legs: staves and hoops, leaking since before anyone can remember.
static func water_tower(view: CourseView, s: float, u: float, spout: float, dice: int) -> void:
	var p := view.prop(s, u, 0.0, dice)
	var k := p.k
	var rng := p.rng
	const Y := 5.4
	const R := 2.4
	for i in 8:
		var a := TAU * i / 8.0 + 0.2
		var foot := p.on_snow(cos(a) * R * 1.02, sin(a) * R * 1.02, -0.5)
		k.tile(T.PLANK).bar(foot, Vector3(cos(a) * R * 0.84, Y, sin(a) * R * 0.84), 0.26, 0.26, GREY * rng.randf_range(0.8, 1.05), Vector3.BACK, 0, 4.8)
		var b := a + TAU / 8.0
		if i != 3:
			k.bar(Vector3(cos(a), 0, sin(a)) * R * 0.98 + Vector3.UP * 1.3, Vector3(cos(b), 0, sin(b)) * R * 0.87 + Vector3.UP * (Y - 0.6), 0.10, 0.18, GREY * 0.75, Vector3.UP, 0, 4.8)
		k.bar(Vector3(cos(a), 0, sin(a)) * R * 0.90 + Vector3.UP * 3.1, Vector3(cos(b), 0, sin(b)) * R * 0.90 + Vector3.UP * 3.1, 0.12, 0.20, GREY * 0.8, Vector3.UP, 0, 4.8)
	k.tile(T.PLANK).loft([[Vector3(0, Y + 0.32, 0), R + 0.35, R + 0.35, GREY * 0.8], [Vector3(0, Y, 0), R + 0.35, R + 0.35, GREY * 0.6]], 12, true, true)
	# Staves, one plate each, with hoops; a stave has sprung.
	var kit := p.ground("barnwood")
	const N := 16
	for i in N:
		var a := TAU * i / N
		var b := TAU * (i + 1) / N
		var bulge := 1.0 + (0.05 if i == 5 else 0.0)
		var da := Vector3(cos(a), 0, sin(a)) * R * bulge
		var db := Vector3(cos(b), 0, sin(b)) * R * bulge
		var first := kit.verts.size()
		for q: Array in [[da * 0.96, Y + 3.9, 0.0, 0.0], [db * 0.96, Y + 3.9, 1.0, 0.0], [db, Y + 0.3, 1.0, 0.8], [da, Y + 0.3, 0.0, 0.8]]:
			kit.vert(p.xf * ((q[0] as Vector3) + Vector3.UP * (q[1] as float)), Color(1.0, 0.88, 0.78) * p.tone * (0.9 + 0.1 * sin(i * 1.7)) * (0.72 if q[3] > 0.0 else 1.0), Vector2((i + (q[2] as float)) * 0.375, q[3]))
		kit.tri(first, first + 1, first + 2)
		kit.tri(first, first + 2, first + 3)
		kit._face_up(first, p.xf.basis * (da + db))
		for y: float in [0.6, 1.5, 2.5, 3.5]:
			var f := lerpf(1.02, 0.985, y / 3.6)
			p.k.tile(T.RUST).bar(da * f + Vector3.UP * (Y + y), db * f + Vector3.UP * (Y + y), 0.03, 0.10, RED * 0.8, Vector3.UP, 0, 9.0)
	k.tile(T.PLANK).loft([[Vector3(0, Y + 5.5, 0), 0.06, 0.06, GREY], [Vector3(0, Y + 3.85, 0), R + 0.4, R + 0.4, GREY * 0.8]], 12, true, true)
	k.tile(T.SNOW).loft([[Vector3(0, Y + 5.78, 0), 0.10, 0.10, Color.WHITE], [Vector3(0, Y + 4.9, 0), R * 0.62, R * 0.62, Color.WHITE], [Vector3(0, Y + 4.10, 0), R + 0.42, R + 0.42, SlopeKit.grey(0.92)], [Vector3(0, Y + 3.88, 0), R + 0.46, R + 0.46, SlopeKit.grey(0.75)]], 12, true, false)
	# A leak that froze as it ran, to the ground.
	for i in 5:
		var a := 1.9 + i * 0.16
		var at := Vector3(cos(a), 0, sin(a)) * (R + 0.05)
		k.tile(T.ICE).tube([at + Vector3.UP * (Y + 0.5 - 0.3 * (i % 2)), at * 1.06 + Vector3.UP * (Y * 0.55), at * 1.10 + Vector3.UP * (0.2 + 0.9 * (i % 3))], [0.16, 0.13, 0.05], 5, Color(1.1, 1.2, 1.3))
	p.fine.icicles(Vector3(-R, Y + 0.02, R * 0.6), Vector3(R, Y + 0.02, R * 0.6), 12, 1.2)
	var neck := Vector3(spout * R, Y + 0.9, 0)
	k.tile(T.RUST).tube([neck, neck + Vector3(spout * 0.7, 0.1, 0), neck + Vector3(spout * 1.5, -0.9, 0), neck + Vector3(spout * 1.7, -2.0, 0)], [0.17, 0.17, 0.15, 0.13], 7, RED)
	p.skirt(0, 0, R, R, 0.35, 1.0)
	p.done()
	view.solid(p.xf.origin, R + 0.5)


## Telegraph poles down the edge of the street with wires sagging between them.
static func telegraph(view: CourseView, from: float, to: float, side: float, out: float, dice: int) -> void:
	var s := from
	var last := []
	var n := 0
	while s <= to:
		var p := view.prop(s, (CourseDef.key_at(view.course.width_keys, s) + out) * side, 0.0, dice + n)
		var k := p.k
		var lean := Vector3(p.rng.randf_range(-0.06, 0.06), 1, p.rng.randf_range(-0.05, 0.05))
		var top := lean * 8.2
		k.tile(T.BARK).rod(p.on_snow(0, 0, -0.6), top, 0.17, 0.12, 5, GREY * 0.95, T.GRAIN)
		Trackside._cap(k, top, 0.12, 0.16)
		var pins := []
		for r in 2:
			var y := 7.6 - r * 0.75
			var c := lean * y
			var tilt := p.rng.randf_range(-0.10, 0.10)
			k.tile(T.PLANK).bar(c + Vector3(-1.05, -tilt, 0.14), c + Vector3(1.05, tilt, 0.14), 0.11, 0.14, GREY * 0.9)
			p.fine.ridge(c + Vector3(-1.0, 0.08 - tilt, 0.14), c + Vector3(1.0, 0.08 + tilt, 0.14), 0.07, 0.09, 3)
			for x: float in [-0.9, 0.9]:
				var q := c + Vector3(x, 0.20 + tilt * x, 0.14)
				p.fine.tile(T.GLASS).loft([[q + Vector3.UP * 0.10, 0.035, 0.035, Color(0.8, 1.6, 1.4)], [q, 0.065, 0.065, Color(0.7, 1.4, 1.2)], [q - Vector3.UP * 0.12, 0.03, 0.03, SlopeKit.grey(0.6)]], 5, true, false)
				pins.append(p.xf * (q + Vector3.UP * 0.05))
		for i in last.size():
			if (n * 3 + i) % 11 == 5:      # this one is down
				var hang := p._back * (pins[i] as Vector3)
				k.tile(T.STEEL).tube([hang, hang + Vector3(0.1, -2.5, 0.8), p.on_snow(0.4, 2.2, 0.05), p.on_snow(1.4, 4.0, 0.04)], [0.018], 3, SlopeKit.grey(0.35))
				continue
			var a := p._back * (last[i] as Vector3)
			var b := p._back * (pins[i] as Vector3)
			var pts := []
			for j in 5:
				var t := j / 4.0
				pts.append(a.lerp(b, t) - Vector3.UP * 1.1 * 4.0 * t * (1.0 - t))
			k.tile(T.STEEL).tube(pts, [0.018], 3, SlopeKit.grey(0.35))
		last = pins
		p.mound(0, 0, 0.17, 0.28, 0.7, 6)
		p.done()
		view.solid(p.xf.origin, 0.28)
		s += 31.0
		n += 1


# --- Iron -------------------------------------------------------------------------------

## A boiler thrown out of the engine house, and the gear it drove.
static func boiler(view: CourseView, s: float, u: float, turn: float, dice: int) -> void:
	var p := view.prop(s, u, turn, dice)
	var k := p.k
	var rng := p.rng
	const R := 1.15
	const L := 5.0
	var pitch := atan2(p.snow_y(0, 2.0) - p.snow_y(0, -2.0), 4.0)
	var b := Basis(Vector3.RIGHT, -pitch) * Basis(Vector3.BACK, 0.12)
	var first := k.verts.size()
	var ff := p.fine.verts.size()
	k.tile(T.RUST).tube([Vector3(0, 0, L * 0.5 + 0.28), Vector3(0, 0, L * 0.5), Vector3(0, 0, 0), Vector3(0, 0, -L * 0.5), Vector3(0, 0, -L * 0.5 - 0.28)], [R * 0.55, R, R, R, R * 0.55], 12, RED, T.RUST)
	for i in 5:
		var z := lerpf(-L * 0.5, L * 0.5, i / 4.0)
		k.tile(T.RUST).tube([Vector3(0, 0, z - 0.09), Vector3(0, 0, z + 0.09)], [R + 0.035], 12, RED * 0.72)
		for j in 14:
			var a := TAU * j / 14.0
			p.fine.stud(Vector3(cos(a) * (R + 0.04), sin(a) * (R + 0.04), z), Vector3(cos(a), sin(a), 0), 0.04, Color(0.40, 0.24, 0.16))
	k.tile(T.RUST).tube([Vector3(0, R - 0.1, 0.6), Vector3(0, R + 0.7, 0.6)], [0.38], 9, RED * 0.9, T.RUST)
	k.tile(T.RUST).tube([Vector3(0, 0, L * 0.5 + 0.20), Vector3(0, 0, L * 0.5 + 0.36)], [0.42], 9, RED * 0.6, T.RUST)
	k.tile(T.RUST).tube([Vector3(0.3, R - 0.1, -1.6), Vector3(0.35, R + 0.5, -1.6), Vector3(0.9, R + 0.7, -1.7), Vector3(1.7, R + 0.1, -1.9)], [0.13], 6, RED * 0.8)
	k.ridge(Vector3(0, R * 0.97, -L * 0.48), Vector3(0, R * 0.97, 0.15), 0.62, 0.26, 4)
	k.ridge(Vector3(0, R * 0.97, 1.05), Vector3(0, R * 0.97, L * 0.48), 0.62, 0.26, 3)
	var at := Transform3D(b, p.on_snow(0, 0, R * 0.62))
	k.pose(first, at)
	p.fine.pose(ff, at)
	# The gear, sunk to its hub.
	var g := p.on_snow(-2.6, 1.0, 0.35)
	_wheel(k, g, Vector3(0.96, 0, 0.28), Vector3(0.10, 0.96, -0.26).normalized(), 1.35, 0.24, 6, RED * 0.95, 16, true)
	_wheel(k, p.on_snow(2.3, -1.9, 0.12), Vector3(1, 0.1, 0), Vector3(-0.1, 0.3, 0.95).normalized(), 0.75, 0.18, 5, RED * 0.8, 12, true)
	p.skirt(0, 0, R * 0.9, L * 0.52, 0.45, 1.0)
	p.mound(-2.6, 1.0, 0.9, 0.35, 0.8, 8)
	rng.randf()
	p.done()
	for z: float in [-1.8, 0.0, 1.8]:
		view.solid(p.xf * Vector3(0, 0, z), 1.3)
	view.solid(p.xf * Vector3(-2.6, 0, 1.0), 1.4)


## The last train: an engine and its tender, snowed in to the running boards. It
## stands with its nose down the hill.
static func engine(view: CourseView, s: float, u: float, turn: float, dice: int) -> void:
	var p := view.prop(s, u, turn, dice)
	p.soil = 1.2
	var body := SlopeKit.new(dice)
	var trim := SlopeKit.new(dice + 1)
	var black := Color(0.62, 0.52, 0.48)
	var k := body
	var y := 1.95
	const R := 0.92
	# Boiler, smokebox, firebox. Everything runs along Z, the nose at -Z.
	k.tile(T.RUST).tube([Vector3(0, y, -5.0), Vector3(0, y, -4.92), Vector3(0, y, -3.6)], [0.80, R + 0.05, R + 0.05], 14, black * 0.75, T.RUST)
	k.tile(T.RUST).tube([Vector3(0, y, -3.6), Vector3(0, y, -1.2), Vector3(0, y + 0.06, 1.4)], [R, R, R + 0.12], 14, RED * 0.92)
	for z: float in [-3.6, -2.4, -1.2, 0.2, 1.3]:
		trim.tile(T.STEEL).tube([Vector3(0, y + 0.02, z - 0.05), Vector3(0, y + 0.02, z + 0.05)], [R + (0.03 if z < 0.0 else 0.10)], 14, Color(1.1, 0.86, 0.55))
	k.tile(T.RUST).tube([Vector3(0, y, -5.02), Vector3(0, y, -5.10)], [0.62, 0.55], 12, black * 0.95, T.RUST)
	trim.tile(T.STEEL).rod(Vector3(-0.28, y, -5.12), Vector3(0.28, y, -5.12), 0.03, 0.03, 4, SlopeKit.grey(0.7))
	for i in 10:
		var a := TAU * i / 10.0
		trim.stud(Vector3(cos(a) * 0.70, y + sin(a) * 0.70, -5.02), Vector3.FORWARD, 0.04, Color(0.40, 0.26, 0.18))
	# Stack: a great funnel, for sparks. Two domes and a bell.
	k.tile(T.RUST).tube([Vector3(0, y + 0.8, -4.2), Vector3(0, y + 1.35, -4.2), Vector3(0, y + 2.15, -4.2), Vector3(0, y + 2.45, -4.2), Vector3(0, y + 2.6, -4.2)], [0.30, 0.26, 0.68, 0.62, 0.40], 11, RED * 0.85, T.TREAD)
	k.tile(T.SNOW).loft([[Vector3(0, y + 2.78, -4.2), 0.12, 0.12, Color.WHITE], [Vector3(0, y + 2.60, -4.2), 0.44, 0.44, SlopeKit.grey(0.92)]], 9, true, false)
	for z: float in [-2.5, -0.5]:
		k.tile(T.RUST).loft([[Vector3(0, y + 1.72, z), 0.10, 0.10, RED], [Vector3(0, y + 1.60, z), 0.32, 0.32, RED], [Vector3(0, y + 1.2, z), 0.38, 0.38, RED * 0.9], [Vector3(0, y + 0.75, z), 0.44, 0.44, RED * 0.8]], 10, true, false)
		k.tile(T.SNOW).loft([[Vector3(0, y + 1.92, z), 0.06, 0.06, Color.WHITE], [Vector3(0, y + 1.70, z), 0.30, 0.30, SlopeKit.grey(0.92)]], 8, true, false)
	trim.tile(T.STEEL).loft([[Vector3(0, y + 1.42, -1.5), 0.05, 0.05, Color(1.5, 1.15, 0.5)], [Vector3(0, y + 1.30, -1.5), 0.13, 0.13, Color(1.5, 1.1, 0.45)], [Vector3(0, y + 1.08, -1.5), 0.20, 0.20, Color(1.3, 0.95, 0.4)]], 8, true, true)
	# Headlamp, still with its glass.
	k.tile(T.RUST).crate(Vector3(0, y + 1.15, -4.95), Vector3(0.56, 0.62, 0.5), RED * 0.7, Basis.IDENTITY, 9.0)
	k.tile(T.GLASS).tube([Vector3(0, y + 1.15, -5.2), Vector3(0, y + 1.15, -5.26)], [0.24, 0.22], 10, Color(1.3, 1.2, 1.0), T.GLASS)
	k.blanket(Vector3(-0.28, y + 1.46, -5.2), Vector3(0.56, 0, 0), Vector3(0, 0, 0.5), 0.16, 1, 1, 0.03)
	k.ridge(Vector3(0, y + R * 0.98, -3.85), Vector3(0, y + R * 0.98, -2.95), 0.5, 0.20, 2)
	k.ridge(Vector3(0, y + R * 0.98, -2.05), Vector3(0, y + R * 0.98, -0.95), 0.5, 0.20, 2)
	k.ridge(Vector3(0, y + R + 0.03, -0.05), Vector3(0, y + R + 0.05, 1.35), 0.55, 0.22, 2)
	# Running boards, cylinders, rods and drivers; most of the wheels are in the drift.
	for x: float in [-1.0, 1.0]:
		k.tile(T.STEEL).crate(Vector3(1.22 * x, y - 0.55, -1.7), Vector3(0.50, 0.08, 6.2), Color(0.95, 0.72, 0.58), Basis.IDENTITY, 2.4)
		k.blanket(Vector3(1.22 * x - 0.25, y - 0.50, -4.8), Vector3(0.50, 0, 0), Vector3(0, 0, 6.2), 0.20, 1, 5, 0.04)
		k.tile(T.RUST).rod(Vector3(1.22 * x, y - 1.05, -4.5), Vector3(1.22 * x, y - 1.05, -3.2), 0.36, 0.36, 9, RED * 0.8, T.RUST)
		for z: float in [-1.9, -0.3, 1.2]:
			_wheel(k, Vector3(1.0 * x, y - 1.15, z), Vector3.BACK, Vector3.UP, 0.78, 0.16, 8, RED * 0.8, 14)
		k.tile(T.STEEL).bar(Vector3(1.20 * x, y - 0.95, -1.9), Vector3(1.20 * x, y - 0.95, 1.2), 0.07, 0.15, SlopeKit.grey(0.8))
		k.bar(Vector3(1.24 * x, y - 1.05, -3.2), Vector3(1.24 * x, y - 0.95, -0.3), 0.07, 0.12, SlopeKit.grey(0.75))
		trim.tile(T.STEEL).rod(Vector3(0.98 * x, y + 0.55, -4.6), Vector3(1.05 * x, y + 0.60, 1.3), 0.025, 0.025, 4, SlopeKit.grey(0.8))
	# Pilot: slats raked down to a point.
	for i in 9:
		var x := (i - 4) * 0.26
		k.tile(T.PLANK).bar(Vector3(x, y - 0.85, -5.25), Vector3(x * 0.86, y - 1.75, -6.35 + absf(x) * 0.62), 0.09, 0.12, Color(1.2, 0.70, 0.55))
	k.tile(T.RUST).crate(Vector3(0, y - 0.72, -5.15), Vector3(2.5, 0.34, 0.28), RED * 0.9, Basis.IDENTITY, 9.0)
	# Cab: boards, a round-topped window either side, a roof with a lip.
	for x: float in [-1.0, 1.0]:
		for q: Array in [[Vector3(1.3 * x, y - 0.55, 2.5), Vector3(0.09, 1.1, 2.1)], [Vector3(1.3 * x, y + 1.42, 2.5), Vector3(0.09, 0.34, 2.1)], [Vector3(1.3 * x, y + 0.6, 1.62), Vector3(0.09, 1.3, 0.34)], [Vector3(1.3 * x, y + 0.6, 3.40), Vector3(0.09, 1.3, 0.30)], [Vector3(1.3 * x, y + 0.6, 2.5), Vector3(0.07, 1.3, 0.10)]]:
			k.tile(T.PLANK).crate(q[0], q[1], Color(1.02, 0.44, 0.34), Basis.IDENTITY, 2.4)
	k.tile(T.PLANK).crate(Vector3(0, y + 1.28, 1.50), Vector3(2.6, 0.62, 0.09), Color(0.95, 0.42, 0.32), Basis.IDENTITY, 2.4)
	for x: float in [-1.0, 1.0]:
		k.tile(T.GLASS).face(Vector3(0.80 * x - 0.3, y + 0.95, 1.44) if x > 0 else Vector3(-0.5, y + 0.95, 1.44), Vector3(1.10 * x, y + 0.95, 1.44) if x > 0 else Vector3(-1.10, y + 0.95, 1.44), Vector3(1.10 * x, y + 0.2, 1.44) if x > 0 else Vector3(-1.10, y + 0.2, 1.44), Vector3(0.80 * x - 0.3, y + 0.2, 1.44) if x > 0 else Vector3(-0.5, y + 0.2, 1.44), SlopeKit.grey(0.8))
	for i in 6:
		var a0 := lerpf(-1.0, 1.0, i / 6.0)
		var a1 := lerpf(-1.0, 1.0, (i + 1) / 6.0)
		var h := func(t: float) -> float: return y + 1.62 + 0.34 * cos(t * PI * 0.5)
		k.tile(T.RUST).leaf(Vector3(a0 * 1.55, h.call(a0), 1.2), Vector3(a1 * 1.55, h.call(a1), 1.2), Vector3(a1 * 1.55, h.call(a1), 3.9), Vector3(a0 * 1.55, h.call(a0), 3.9), 1, 1, RED * 0.8)
	k.blanket(Vector3(-1.5, y + 1.72, 1.2), Vector3(3.0, 0, 0), Vector3(0, 0, 2.7), 0.52, 4, 3, 0.08)
	trim.icicles(Vector3(1.55, y + 1.60, 1.2), Vector3(1.55, y + 1.60, 3.9), 9, 0.6)
	trim.icicles(Vector3(-1.55, y + 1.60, 1.2), Vector3(-1.55, y + 1.60, 3.9), 9, 0.6)
	# Tender, its coal under snow.
	k.tile(T.RUST).crate(Vector3(0, y - 0.15, 6.2), Vector3(2.5, 1.7, 4.0), RED * 0.95, Basis.IDENTITY, 2.4)
	for x: float in [-1.0, 1.0]:
		k.tile(T.RUST).bar(Vector3(1.28 * x, y + 0.72, 4.2), Vector3(1.28 * x, y + 0.72, 8.2), 0.10, 0.14, RED * 0.7, Vector3.UP, 3, 9.0)
		for z: float in [4.8, 7.4]:
			_wheel(k, Vector3(1.0 * x, y - 1.35, z), Vector3.BACK, Vector3.UP, 0.48, 0.14, 6, RED * 0.75, 11)
	k.blanket(Vector3(-1.2, y + 0.72, 4.3), Vector3(2.4, 0, 0), Vector3(0, 0, 3.8), 0.55, 3, 4, 0.04)
	for i in 7:
		k.stone(Vector3(k.rng.randf_range(-0.8, 0.8), y + 0.95, k.rng.randf_range(4.6, 7.8)), Vector3.ONE * 0.26, 3, 0.4, T.TREAD, SlopeKit.grey(0.6))
	var pitch := atan2(p.snow_y(0, 6.0) - p.snow_y(0, -5.0), 11.0)
	var at := Transform3D(Basis(Vector3.RIGHT, -pitch) * Basis(Vector3.BACK, 0.07), p.on_snow(0, 0, -0.75))
	p.k.append(body, at)
	p.fine.append(trim, at)
	p.skirt(0, 1.4, 1.35, 6.9, 0.75, 1.7, 0.6)
	# A drift thrown right up over one side.
	p.k.ridge(p.on_snow(-1.8, -2.5, 0.1), p.on_snow(-1.8, 5.0, 0.2), 1.3, 1.25, 5)
	p.done()
	for i in 6:
		view.solid(p.xf * Vector3(0, 0, -5.0 + i * 2.6), 1.6)


## A boxcar on its wheels, doors open, most of its boards left.
static func boxcar(view: CourseView, s: float, u: float, turn: float, dice: int) -> void:
	var p := view.prop(s, u, turn, dice)
	var k := p.k
	var rng := p.rng
	const HX := 1.35
	const HZ := 4.6
	var lie := p.span_y(HX, HZ)
	var y0 := lie.y + 0.75
	var tint := Color(1.25, 0.60, 0.46)
	for side: float in [-1.0, 1.0]:
		var a := Vector3(HX * side, 0, HZ * side)
		var b := Vector3(HX * side, 0, -HZ * side)
		for part: Array in [[0.0, 0.38], [0.60, 1.0]]:
			wall(p, a.lerp(b, part[0]), a.lerp(b, part[1]), func(_t: float) -> float: return y0 + 2.6, 0.06, tint, func(_t: float) -> float: return y0)
		wall(p, Vector3(-HX * side, 0, HZ * side), Vector3(HX * side, 0, HZ * side), func(_t: float) -> float: return y0 + 2.6, 0.05, tint * 0.9, func(_t: float) -> float: return y0)
		_boards(p, a.lerp(b, 0.62) + Vector3(0.09 * side, y0 + 2.45, 0), a.lerp(b, 0.86) + Vector3(0.09 * side, y0 + 2.45, 0), a.lerp(b, 0.86) + Vector3(0.09 * side, y0 + 0.1, 0), a.lerp(b, 0.62) + Vector3(0.09 * side, y0 + 0.1, 0), 0.0, tint * 0.75)
		for t: float in [0.0, 0.38, 0.60, 1.0]:
			k.tile(T.RUST).bar(a.lerp(b, t) + Vector3(0.05 * side, y0 - 0.1, 0), a.lerp(b, t) + Vector3(0.05 * side, y0 + 2.6, 0), 0.12, 0.09, RED * 0.8, Vector3.RIGHT, 0, 9.0)
		k.tile(T.RUST).bar(a + Vector3(0.10 * side, y0 + 2.56, 0), b + Vector3(0.10 * side, y0 + 2.56, 0), 0.10, 0.12, RED * 0.7, Vector3.UP, 0, 9.0)
		k.tile(T.PLANK).bar(a + Vector3(0, y0 - 0.14, 0), b + Vector3(0, y0 - 0.14, 0), 0.24, 0.30, DARK)
		for z: float in [-3.2, 3.2]:
			for d: float in [-0.75, 0.75]:
				_wheel(k, Vector3(0.95 * side, y0 - 0.50, z + d), Vector3.BACK, Vector3.UP, 0.42, 0.13, 5, RED * 0.75, 10)
		iron_roof(p, Vector3(0, y0 + 3.0, (HZ + 0.2) * side), Vector3(0, y0 + 3.0, -(HZ + 0.2) * side), Vector3((HX + 0.25) * side, y0 + 2.6, -(HZ + 0.2) * side), Vector3((HX + 0.25) * side, y0 + 2.6, (HZ + 0.2) * side), 0.06, 0.34)
		p.fine.icicles(Vector3((HX + 0.24) * side, y0 + 2.6, -HZ), Vector3((HX + 0.24) * side, y0 + 2.6, HZ), 22, 0.6)
	k.tile(T.PLANK).crate(Vector3(0, y0 - 0.02, 0), Vector3(HX * 2.0, 0.10, HZ * 2.0), DARK * 0.8, Basis.IDENTITY, 2.4)
	p.skirt(0, 0, HX, HZ, 0.6, 1.3)
	rng.randf()
	p.done()
	for z: float in [-3.4, -1.1, 1.1, 3.4]:
		view.solid(p.xf * Vector3(0, 0, z), 1.7)


# --- The mill ------------------------------------------------------------------------------

## The Silver Queen: six houses of timber one below another down the hill, big
## enough for the piste to run in at the top and out at the bottom. What light
## there is comes through where the boards have gone, from the right.
static func mill(view: CourseView, from: float, to: float) -> void:
	const BAYS := 6
	const X := 17.4                 # The posts, and the walls behind them.
	const HALL := 20.6
	const CLEAR := 9.2
	var bay := (to - from) / BAYS
	var p := view.prop(from, 0.0, 0.0, 1866)
	p.tier = "house"
	p.tone = Color.WHITE
	p.soil = 1.4
	var k := p.k
	var rng := p.rng
	var beams := MeshKit.new()
	var ys := []
	for i in BAYS + 1:
		ys.append(p.snow_y(0, -i * bay))
	const TALL: Array[float] = [9.0, 5.5, 2.5, 0.0, 0.0, 0.0]     # storeys over the piste, highest at the top
	for i in BAYS:
		var z0 := -i * bay
		var z1 := z0 - bay
		var eave: float = ys[i] + CLEAR + TALL[i]
		var ridge := eave + 6.4
		var next: float = (ys[i + 1] as float) + CLEAR + TALL[i + 1] if i < BAYS - 1 else -1000.0
		# Frames: posts, a tie beam, a truss.
		for z: float in ([z0, (z0 + z1) * 0.5] if i < BAYS - 1 else [z0, (z0 + z1) * 0.5, z1]):
			var dark := 1.0 if i == 0 and z == z0 else 0.60
			for x: float in [-1.0, 1.0]:
				var foot := p.on_snow(X * x, z, -0.5)
				k.tile(T.PLANK).bar(foot, Vector3(X * x, eave, z), 0.50, 0.50, GREY * dark * rng.randf_range(0.85, 1.05), Vector3.BACK, 0, 7.2)
				k.bar(Vector3(X * x, eave - 2.3, z), Vector3((X - 2.6) * x, eave - 0.1, z), 0.28, 0.32, GREY * dark * 0.9, Vector3.UP, 0, 7.2)
				k.bar(Vector3(X * x, eave + 0.1, z), Vector3(0, ridge - 0.5, z), 0.30, 0.36, GREY * dark * 0.85, Vector3.UP, 0, 7.2)
				k.bar(Vector3(X * 0.5 * x, eave + 0.1, z), Vector3(X * 0.5 * x, eave + 3.0, z), 0.20, 0.24, GREY * dark * 0.8, Vector3.BACK, 0, 7.2)
				k.bar(Vector3(0, eave + 0.2, z), Vector3(X * 0.5 * x, eave + 3.0, z), 0.18, 0.22, GREY * dark * 0.75, Vector3.UP, 0, 7.2)
				p.mound(X * x, z, 0.40, 0.30, 0.7, 7)
				view.solid(p.xf * Vector3((X + 0.6) * x, 0, z), 0.9)
			if TALL[i] > 4.0:      # a floor beam where the storeys above begin
				var floor_y := (ys[i] as float) + CLEAR
				k.tile(T.PLANK).bar(Vector3(-X, floor_y, z), Vector3(X, floor_y - 0.05, z), 0.36, 0.50, GREY * dark, Vector3.UP, 0, 7.2)
				for x: float in [-1.0, 1.0]:
					k.bar(Vector3(X * x, floor_y - 2.2, z), Vector3((X - 2.5) * x, floor_y, z), 0.26, 0.30, GREY * dark * 0.9, Vector3.UP, 0, 7.2)
					k.bar(Vector3(X * 0.5 * x, floor_y, z), Vector3(X * 0.5 * x, eave, z), 0.24, 0.28, GREY * dark * 0.85, Vector3.BACK, 0, 7.2)
			k.tile(T.PLANK).bar(Vector3(-X, eave, z), Vector3(0, eave - 0.06, z), 0.36, 0.52, GREY * dark, Vector3.UP, 0, 7.2)
			k.bar(Vector3(0, eave - 0.06, z), Vector3(X, eave, z), 0.36, 0.52, GREY * dark, Vector3.UP, 0, 7.2)
			k.bar(Vector3(0, eave, z), Vector3(0, ridge - 0.4, z), 0.26, 0.30, GREY * dark * 0.8, Vector3.BACK, 0, 7.2)
		for x: float in [-1.0, 1.0]:
			k.tile(T.PLANK).bar(Vector3(X * x, eave + 0.2, z0), Vector3(X * x, eave + 0.2, z1), 0.32, 0.40, GREY * 0.62, Vector3.UP, 0, 7.2)
			# The side walls. More is missing on the side the sun is on.
			var a := Vector3(HALL * x, 0, z0 if x > 0.0 else z1)
			var b := Vector3(HALL * x, 0, z1 if x > 0.0 else z0)
			var side_top := eave - 1.2
			wall(p, a, b, func(_t: float) -> float: return side_top, 0.085 if x > 0.0 else 0.045, GREY * 0.70, func(t: float) -> float: return p.snow_y(HALL * x, lerpf(a.z, b.z, t)) - 0.4)
			for y: float in [2.6, 5.4]:
				p.fine.tile(T.PLANK).bar(Vector3((HALL - 0.14) * x, (ys[i] as float) + y - 1.2, z0), Vector3((HALL - 0.14) * x, (ys[i] as float) + y - 1.2, z1), 0.14, 0.20, GREY * 0.45, Vector3.UP, 0, 7.2)
			for z: float in [z0 - bay * 0.25, z0 - bay * 0.5, z0 - bay * 0.75]:
				view.solid(p.xf * Vector3((HALL + 0.4) * x, 0, z), 1.6)
			# The main roof, and the lean-to over the side aisle under it.
			var top_a := Vector3(0, ridge, z0 + (0.7 if i == 0 else 0.0))
			var top_b := Vector3(0, ridge, z1 - 0.3)
			var low_a := Vector3((X + 0.5) * x, eave + 0.25, top_a.z)
			var low_b := Vector3((X + 0.5) * x, eave + 0.25, top_b.z)
			if x > 0.0:
				iron_roof(p, top_a, top_b, low_b, low_a, 0.10, 0.42)
				iron_roof(p, Vector3(X - 0.1, eave + 0.1, z0), Vector3(X - 0.1, eave + 0.1, z1), Vector3(HALL + 0.7, side_top - 0.2, z1), Vector3(HALL + 0.7, side_top - 0.2, z0), 0.12, 0.36)
			else:
				iron_roof(p, top_b, top_a, low_a, low_b, 0.08, 0.42)
				iron_roof(p, Vector3(-X + 0.1, eave + 0.1, z1), Vector3(-X + 0.1, eave + 0.1, z0), Vector3(-HALL - 0.7, side_top - 0.2, z0), Vector3(-HALL - 0.7, side_top - 0.2, z1), 0.08, 0.36)
			p.fine.icicles(Vector3((HALL + 0.7) * x, side_top - 0.2, z0), Vector3((HALL + 0.7) * x, side_top - 0.2, z1), 11, 0.9)
		k.ridge(Vector3(0, ridge + 0.32, z0), Vector3(0, ridge + 0.32, z1), 0.5, 0.30, 3)
		# The step down to the next house: a band of windows between the roofs, seen
		# from inside against the sky.
		if i < BAYS - 1:
			_facade(p, z1 - 0.3, next + 0.25, eave + 0.25, ridge, X + 0.4, -1.0, true)
		# What it was all for: a line of stamps, tanks, belts and shafts along the walls.
		_machinery(p, view, i, z0, z1, X, ys[i])
	# The front, over the way in, and the walls beside the way out.
	var low: float = (ys[0] as float) + CLEAR
	var high := low + TALL[0]
	_facade(p, 0.55, low - 0.2, high + 0.25, high + 6.4, X + 0.5, 1.0, false)
	for x: float in [-1.0, 1.0]:
		var a := Vector3((-HALL if x < 0.0 else X), 0, 0.3)
		var b := Vector3((-X if x < 0.0 else HALL), 0, 0.3)
		wall(p, a, b, func(t: float) -> float: return high - (1.2 * (1.0 - t) if x < 0.0 else 1.2 * t), 0.03, GREY * 0.98, func(t: float) -> float: return p.snow_y(lerpf(a.x, b.x, t), 0.3) - 0.4)
		wall(p, Vector3(HALL if x > 0.0 else -X, 0, -(to - from)), Vector3(X if x > 0.0 else -HALL, 0, -(to - from)), func(_t: float) -> float: return (ys[BAYS - 1] as float) + CLEAR - 0.8, 0.05, GREY * 0.7, func(_t: float) -> float: return p.snow_y(X * x, -(to - from)) - 0.4)
	board(p, Sign.MILL, Vector3(0, low + 1.75, 0.75), Vector3.RIGHT, 17.0, 2.5, 0.012)
	# Windows in the storeys above, most of them out.
	for row in 2:
		for i in 7:
			var hy := low + 4.9 + row * 3.6
			_window(p, Vector3((i - 3) * 4.4, hy, 0.62), 0.85, 0.95, row == 0 and i == 5, GREY)
	# Bins and sheds built on against its sides, each with a roof of its own.
	for q: Array in [[-1.0, 3.0, 27.0, 11.0], [1.0, 6.0, 24.0, 9.0], [-1.0, 34.0, 58.0, 8.0], [1.0, 40.0, 66.0, 7.4]]:
		var side: float = q[0]
		var z0 := -(q[1] as float)
		var z1 := -(q[2] as float)
		var wide := 8.5
		var x1 := (HALL + wide) * side
		var x0 := (HALL + 0.2) * side
		var top := p.snow_y(x1, z0) + (q[3] as float)
		var foot := func(a: Vector3, b: Vector3) -> Callable:
			return func(t: float) -> float: return p.snow_y(lerpf(a.x, b.x, t), lerpf(a.z, b.z, t)) - 0.4
		var up_a := Vector3(minf(x0, x1), 0, z0)
		var up_b := Vector3(maxf(x0, x1), 0, z0)
		wall(p, up_a, up_b, func(t: float) -> float: return top + 2.6 * (t if side < 0.0 else 1.0 - t), 0.03, GREY * 0.95, foot.call(up_a, up_b))
		var dn_a := Vector3(maxf(x0, x1), 0, z1)
		var dn_b := Vector3(minf(x0, x1), 0, z1)
		wall(p, dn_a, dn_b, func(t: float) -> float: return top + 2.6 * (1.0 - t if side < 0.0 else t), 0.04, GREY * 0.85, foot.call(dn_a, dn_b))
		var ou_a := Vector3(x1, 0, z1 if side < 0.0 else z0)
		var ou_b := Vector3(x1, 0, z0 if side < 0.0 else z1)
		wall(p, ou_a, ou_b, func(_t: float) -> float: return top, 0.05, GREY * 0.90, foot.call(ou_a, ou_b))
		var in_up := Vector3(x0, top + 2.8, z0 + 0.4)
		var in_dn := Vector3(x0, top + 2.8, z1 - 0.4)
		var over := Vector3((wide + 0.7) * side, -3.0, 0)
		if side > 0.0:
			iron_roof(p, in_up, in_dn, in_dn + over, in_up + over, 0.07, 0.40)
		else:
			iron_roof(p, in_dn, in_up, in_up + over, in_dn + over, 0.07, 0.40)
		p.fine.icicles(in_up + over, in_dn + over, 22, 0.9)
		for i in 2:
			_window(p, Vector3((x0 + x1) * 0.5 + (i - 0.5) * 3.4, p.snow_y((x0 + x1) * 0.5, z0) + 2.6, z0 + 0.06), 0.55, 0.65, i == 0 and side < 0.0, GREY)
		p.skirt((x0 + x1) * 0.5, (z0 + z1) * 0.5, wide * 0.5, (z0 - z1) * 0.5, 0.5, 1.4)
		var z := z0 - 2.0
		while z > z1:
			view.solid(p.xf * Vector3((x0 + x1) * 0.5, 0, z), 4.4)
			z -= 4.5
	# Lanterns either side of the way in, so nobody misses it.
	for x: float in [-1.0, 1.0]:
		k.tile(T.PLANK).bar(Vector3(X * x, (ys[0] as float) + 6.0, 0.3), Vector3((X - 1.6) * x, (ys[0] as float) + 6.0, 0.9), 0.14, 0.16, GREY)
		var l := Vector3((X - 1.6) * x, (ys[0] as float) + 5.45, 0.9)
		k.tile(T.LIGHT, 0.4, 0.4, 0.6, 0.6).loft([[l + Vector3.UP * 0.25, 0.08, 0.08, Color(1.0, 0.72, 0.32)], [l, 0.17, 0.17, Color(1.0, 0.84, 0.46)], [l - Vector3.UP * 0.25, 0.10, 0.10, Color(1.0, 0.60, 0.22)]], 6, true, true)
		LiftLine.halo(view, p.xf * (l + Vector3.BACK * 0.2), Color(0.38, 0.22, 0.08), 3.0)
	# Iron chimneys beside it, one still straight.
	for q: Array in [[-33.0, -12.0, 32.0, 0.02], [-33.5, -20.0, 25.0, 0.08], [33.0, -34.0, 28.0, -0.03]]:
		var foot := p.on_snow(q[0], q[1], -0.6)
		var tip := foot + Vector3((q[2] as float) * (q[3] as float), q[2], 0)
		k.tile(T.RUST).tube([foot, foot.lerp(tip, 0.33), foot.lerp(tip, 0.66), tip], [0.85, 0.78, 0.72, 0.68], 10, RED * 0.95, T.TREAD)
		for i in 5:
			var c := foot.lerp(tip, (i + 1) / 5.0)
			k.tile(T.RUST).tube([c - Vector3.UP * 0.14, c], [0.86 - 0.02 * i], 10, RED * 0.7)
		for i in 3:
			var a := TAU * i / 3.0 + 0.5
			k.tile(T.STEEL).rod(foot.lerp(tip, 0.8), p.on_snow((q[0] as float) + cos(a) * 9.0 * signf(q[0]) * (1.0 if cos(a) * (q[0] as float) > 0.0 else 0.25), (q[1] as float) + sin(a) * 9.0), 0.022, 0.022, 3, SlopeKit.grey(0.4))
		p.mound(q[0], q[1], 0.9, 0.5, 1.2, 8)
		view.solid(p.xf * Vector3(q[0], 0, q[1]), 1.2)
	# Shade inside; darkest in the upper corners.
	var long := to - from
	for kit: SlopeKit in [p.k, p.fine]:
		kit.dye(0, func(v: Vector3) -> Color:
			if v.z > 0.2 or v.z < -long - 0.2 or absf(v.x) > HALL - 0.2:
				return Color.WHITE
			var i := clampi(int(-v.z / bay), 0, BAYS - 1)
			if v.y > (ys[i] as float) + CLEAR + TALL[i] + 0.3 + 6.4 * (1.0 - minf(absf(v.x) / X, 1.0)):
				return Color.WHITE
			var deep := smoothstep(0.0, 14.0, minf(-v.z, long + v.z))
			return Color(0.92, 0.86, 0.82) * lerpf(0.95, 0.66, deep))
	p.done()
	# Sunlight, let in wherever there is a hole for it, all falling the same way.
	var sun: Vector3 = (view.course.look.sun_dir as Vector3).normalized()
	var fall := (p._back.basis * -sun)
	fall = fall * (1.0 / absf(fall.y))
	for i in 15:
		var z := -4.0 - i * (long - 8.0) / 14.0
		var j := clampi(int(-z / bay), 0, BAYS - 1)
		var a := Vector3(HALL - 0.3, (ys[j] as float) + 6.4 + 1.2 * sin(i * 2.1), z)
		var reach := a.y - p.snow_y(a.x + fall.x * 6.0, z + fall.z * 6.0)
		var wide := Vector3(0, 0, 0.5 + 0.35 * (i % 3))
		var b := a + fall * reach
		var c := Color(0.30, 0.19, 0.09) * (0.8 + 0.4 * (i % 2))
		var first := beams.verts.size()
		for q: Array in [[a - wide, 0.0, 0.0], [a + wide, 1.0, 0.0], [b + wide * 1.5, 1.0, 1.0], [b - wide * 1.5, 0.0, 1.0]]:
			beams.vert(q[0], c, Vector2(q[1], q[2]))
		beams.tri(first, first + 1, first + 2)
		beams.tri(first, first + 2, first + 3)
	var mat := Materials.shader("beam")
	mat.render_priority = 2
	view.place(beams, mat, p.xf)


## A gable end of the mill at `z`, from `low` up to the roof, facing `way`. With
## `glazed` it is a band of small panes, half of them out.
static func _facade(p: Prop, z: float, low: float, eave: float, ridge: float, hx: float, way: float, glazed: bool) -> void:
	var col := GREY * (0.62 if glazed else 1.0)
	var n := 12 if not glazed else 8
	for i in n:
		var t0 := lerpf(-1.0, 1.0, float(i) / n)
		var t1 := lerpf(-1.0, 1.0, float(i + 1) / n)
		var y0 := lerpf(ridge, eave, absf(t0))
		var y1 := lerpf(ridge, eave, absf(t1))
		var l := Vector3(t0 * hx * way, 0, z)
		var r := Vector3(t1 * hx * way, 0, z)
		var sill := low
		if glazed and p.rng.randf() < 0.75:
			# Panes in the lower part, boards above.
			sill = minf(low + 1.9, minf(y0, y1) - 0.1)
			var out := Vector3(0, 0, 0.02 * way)
			for j in 3:
				var a := l.lerp(r, j / 3.0)
				var b := l.lerp(r, (j + 1) / 3.0)
				if p.rng.randf() < 0.6:
					p.k.tile(T.LIGHT, 0.4, 0.4, 0.6, 0.6).leaf(a + out + Vector3.UP * sill, b + out + Vector3.UP * sill, b + out + Vector3.UP * (low + 0.1), a + out + Vector3.UP * (low + 0.1), 1, 1, Color(0.62, 0.50, 0.42), 1.25)
				p.fine.tile(T.PLANK).bar(a + Vector3.UP * low, a + Vector3.UP * sill, 0.10, 0.12, col * 0.7, Vector3.BACK, 0, 4.8)
			p.k.tile(T.PLANK).bar(l + Vector3.UP * (low + sill) * 0.5, r + Vector3.UP * (low + sill) * 0.5, 0.08, 0.08, col * 0.7, Vector3.UP, 0, 4.8)
		if glazed and p.rng.randf() < 0.05:
			continue
		_boards(p, l + Vector3.UP * y0, r + Vector3.UP * y1, r + Vector3.UP * sill, l + Vector3.UP * sill, i * 2.7, col * p.rng.randf_range(0.90, 1.08))
	p.k.tile(T.PLANK).bar(Vector3(-hx, low, z + 0.06 * way), Vector3(hx, low, z + 0.06 * way), 0.34, 0.44, col * 1.05, Vector3.UP)
	for x: float in [-1.0, 1.0]:
		p.k.bar(Vector3((hx + 0.6) * x, eave - 0.1, z + 0.12 * way), Vector3(0, ridge + 0.14, z + 0.12 * way), 0.14, 0.42, col * 1.05, Vector3.UP, 0, 4.8)
	if not glazed:
		p.k.ridge(Vector3(-hx, low + 0.24, z + 0.16 * way), Vector3(hx, low + 0.24, z + 0.16 * way), 0.20, 0.18, 12)
		p.fine.icicles(Vector3(-hx, low - 0.2, z + 0.1), Vector3(hx, low - 0.2, z + 0.1), 30, 1.3)
		# A round window high up, and a beam with a pulley for hauling.
		var c := Vector3(0, ridge - 2.0, z + 0.05 * way)
		p.k.tile(T.GLASS).tube([c, c + Vector3(0, 0, 0.04 * way)], [0.62], 10, SlopeKit.grey(1.0), T.GLASS)
		_wheel(p.k, c + Vector3(0, 0, 0.06 * way), Vector3.RIGHT, Vector3.UP, 0.66, 0.12, 4, Color(1.2, 1.1, 1.0), 10)
		p.k.tile(T.PLANK).bar(Vector3(0, ridge - 0.8, z - 0.5), Vector3(0, ridge - 0.7, z + 2.2), 0.24, 0.30, GREY)
		p.k.tile(T.STEEL).rod(Vector3(0, ridge - 0.9, z + 2.0), Vector3(0, ridge - 3.2, z + 2.0), 0.02, 0.02, 3, SlopeKit.grey(0.4))


## The works of one house, against its walls: stamps, vats, drive wheels.
static func _machinery(p: Prop, view: CourseView, i: int, z0: float, z1: float, x0: float, floor_y: float) -> void:
	var k := p.fine
	var rng := p.rng
	var mid := (z0 + z1) * 0.5
	for x: float in [-1.0, 1.0]:
		var kind := (i + (0 if x < 0.0 else 2)) % 3
		var c := (x0 + 1.5) * x
		var q := mid + (z0 - z1) * 0.25
		match kind:
			0:      # a battery of stamps: iron rods in a frame, over a mortar box
				var y := p.snow_y(c, q)
				for z: float in [-1.9, 1.9]:
					k.tile(T.PLANK).bar(Vector3(c, y - 0.4, q + z), Vector3(c, y + 4.6, q + z), 0.42, 0.42, GREY * 0.8, Vector3.BACK)
				for h: float in [2.0, 3.9]:
					k.bar(Vector3(c, y + h, q - 1.9), Vector3(c, y + h, q + 1.9), 0.30, 0.34, GREY * 0.75, Vector3.UP, 0, 4.8)
				for j in 5:
					var z := q - 1.3 + j * 0.65
					var up := 0.5 * fposmod(j * 0.4, 1.0)
					k.tile(T.RUST).rod(Vector3(c - 0.24 * x, y + 1.0 + up, z), Vector3(c - 0.24 * x, y + 4.4 + up, z), 0.07, 0.07, 6, SlopeKit.grey(1.3), T.STEEL)
					k.rod(Vector3(c - 0.24 * x, y + 0.75 + up, z), Vector3(c - 0.24 * x, y + 1.3 + up, z), 0.17, 0.17, 7, RED, T.RUST)
				k.tile(T.RUST).crate(Vector3(c - 0.2 * x, y + 0.35, q), Vector3(1.0, 0.8, 3.4), RED * 0.85, Basis.IDENTITY, 2.4)
				_wheel(k, Vector3(c - 0.2 * x, y + 3.1, q - 2.4), Vector3.RIGHT, Vector3.UP, 1.15, 0.16, 6, RED, 14)
			1:      # vats, staved and hooped
				for z: float in [-1.6, 1.6]:
					var y := p.snow_y(c, q + z)
					k.tile(T.PLANK).loft([[Vector3(c, y + 2.2, q + z), 1.20, 1.20, GREY * 0.85], [Vector3(c, y - 0.3, q + z), 1.32, 1.32, GREY * 0.65]], 11, true, false)
					for h: float in [0.5, 1.3, 1.9]:
						k.tile(T.RUST).tube([Vector3(c, y + h, q + z), Vector3(c, y + h + 0.10, q + z)], [1.30 - 0.03 * h], 11, RED * 0.8)
					k.tile(T.SNOW).loft([[Vector3(c, y + 2.42, q + z), 0.3, 0.3, SlopeKit.grey(0.8)], [Vector3(c, y + 2.18, q + z), 1.14, 1.14, SlopeKit.grey(0.7)]], 9, true, false)
			2:      # a crusher: gears and a hopper
				var y := p.snow_y(c, q)
				_wheel(k, Vector3(c - 0.9 * x, y + 1.7, q), Vector3.BACK, Vector3.UP, 1.45, 0.26, 6, RED, 18, true)
				_wheel(k, Vector3(c - 0.9 * x, y + 3.2, q - 1.45), Vector3.BACK, Vector3.UP, 0.62, 0.24, 5, RED * 0.9, 11, true)
				k.tile(T.RUST).crate(Vector3(c + 0.3 * x, y + 1.0, q), Vector3(1.5, 2.4, 2.4), RED * 0.75, Basis.IDENTITY, 2.4)
				for s: Array in [[Vector3(-1, 0, 0), Vector3(0, 0, 1)], [Vector3(1, 0, 0), Vector3(0, 0, -1)], [Vector3(0, 0, 1), Vector3(1, 0, 0)], [Vector3(0, 0, -1), Vector3(-1, 0, 0)]]:
					var o: Vector3 = s[0]
					var r: Vector3 = s[1]
					var m := Vector3(c + 0.3 * x, y + 2.2, q)
					k.tile(T.RUST).leaf(m + o * 1.4 - r * 1.4 + Vector3.UP * 1.3, m + o * 1.4 + r * 1.4 + Vector3.UP * 1.3, m + o * 0.6 + r * 0.6, m + o * 0.6 - r * 0.6, 1, 1, RED * 0.9)
		view.solid(p.xf * Vector3((x0 + 1.7) * x, 0, q), 1.5)
		# The line shaft overhead with its pulleys, and a belt or two still on.
		var h := floor_y + 6.6
		k.tile(T.RUST).rod(Vector3((x0 - 0.9) * x, h, z0), Vector3((x0 - 0.9) * x, h, z1), 0.07, 0.07, 6, RED * 0.9)
		for z: float in [z0 - 3.0, z0 - 9.0]:
			_wheel(k, Vector3((x0 - 0.9) * x, h, z), Vector3.RIGHT, Vector3.UP, 0.75, 0.14, 5, RED * 0.95, 12)
		if rng.randf() < 0.7:
			for d: float in [-0.7, 0.7]:
				k.tile(T.TREAD).leaf(Vector3((x0 - 0.9) * x + d, h, z0 - 2.88), Vector3((x0 - 0.9) * x + d, h, z0 - 3.12), Vector3(c + d * 0.9, h - 4.4, z0 - 3.2), Vector3(c + d * 0.9, h - 4.4, z0 - 2.9), 1, 2, SlopeKit.grey(0.7))
