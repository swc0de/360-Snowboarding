class_name Coast
extends RefCounted
## Everything Wreckwater stands on the ice: the Halvard in her two halves, the
## houses that fished these waters, and what the sea has done to both.

const T := SlopePaint.Tile
const WOOD := Color(0.92, 0.98, 1.05)
const IRON := Color(0.52, 0.56, 0.68)
const BLACK := Color(0.34, 0.37, 0.44)      ## The ship's topsides,
const BOOT := Color(0.86, 0.34, 0.28)       ## her bottom paint,
const CREAM := Color(1.30, 1.28, 1.18)      ## and her upperworks.
const WARM := Color(1.0, 0.76, 0.38)
enum Name { HALVARD, FISK, ICE, HAVN }


# --- Shared -----------------------------------------------------------------------

## One flat piece of plating, seen from both sides unless `thin`. Corners clockwise
## from the top left as seen from outside. The picture runs on from `from`, `down`.
static func _plate(p: Prop, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, from := 0.0, down := 0.0, thin := false, inner := 0.40) -> void:
	var kit := p.ground("hull")
	var out := (c - a).cross(b - a).normalized()
	var wide := a.distance_to(b)
	var tall := a.distance_to(d)
	for face in (1 if thin else 2):
		var first := kit.verts.size()
		for q: Array in [[a, 0.0, 0.0], [b, wide, 0.0], [c, wide, tall], [d, 0.0, tall]]:
			kit.vert(p.xf * ((q[0] as Vector3) - out * 0.10 * face), col * p.tone * (1.0 if face == 0 else inner), Vector2((from + (q[1] as float)) / 6.4, (down + (q[2] as float)) / 6.4))
		if face == 0:
			kit.tri(first, first + 1, first + 2)
			kit.tri(first, first + 2, first + 3)
		else:
			kit.tri(first, first + 2, first + 1)
			kit.tri(first, first + 3, first + 2)


## A painted name, `row` of the sheet, its middle at `at`.
static func _name(p: Prop, row: int, at: Vector3, right: Vector3, wide: float, high: float, up := Vector3.UP) -> void:
	var out := right.cross(up).normalized()
	var kit := p.ground("harbour")
	var first := kit.verts.size()
	for q: Array in [[-1, 1, 0.0, 0.0], [1, 1, 1.0, 0.0], [1, -1, 1.0, 1.0], [-1, -1, 0.0, 1.0]]:
		kit.vert(p.xf * (at + right * (q[0] as float) * wide * 0.5 + up * (q[1] as float) * high * 0.5 + out * 0.05), p.tone, Vector2(lerpf(0.004, 0.996, q[2]), (row + lerpf(0.04, 0.96, q[3])) / 4.0))
	kit.tri(first, first + 1, first + 2)
	kit.tri(first, first + 2, first + 3)
	kit._face_up(first, p.xf.basis * out)


## A lamp with its light round it.
static func _lamp(p: Prop, at: Vector3, col := WARM, size := 0.16, light := 3.4) -> void:
	p.k.tile(T.LIGHT, 0.4, 0.4, 0.6, 0.6).loft([[at + Vector3.UP * size, size * 0.4, size * 0.4, col], [at, size, size, col * 1.1], [at - Vector3.UP * size, size * 0.5, size * 0.5, col * 0.9]], 6, true, true)
	LiftLine.halo(p.view, p.xf * at, Color(col.r * 0.42, col.g * 0.36, col.b * 0.30), light)


## Railing of posts and two wires or bars.
static func _rail(p: Prop, a: Vector3, b: Vector3, high := 1.0, gone := 0.0) -> void:
	var n := maxi(roundi(a.distance_to(b) / 1.9), 1)
	var last := Vector3.INF
	for i in n + 1:
		if p.rng.randf() < gone:
			last = Vector3.INF
			continue
		var q := a.lerp(b, float(i) / n)
		p.fine.tile(T.STEEL).rod(q, q + Vector3.UP * high, 0.03, 0.03, 4, IRON)
		if last != Vector3.INF:
			for y: float in [0.5, 1.0]:
				p.fine.tile(T.STEEL).rod(last + Vector3.UP * high * y, q + Vector3.UP * high * y, 0.022, 0.022, 3, IRON * 0.95)
		last = q


# --- The cliffs ---------------------------------------------------------------------

## The listening post at the top: a white dome of panels on a squat concrete house,
## a dish beside it, and a mast with a red light.
static func radar(view: CourseView, s: float, u: float, turn: float, dice: int) -> void:
	var p := view.prop(s, u, turn, dice)
	var k := p.k
	var lie := p.span_y(5.0, 3.4)
	var y0 := lie.x - 0.4
	var top := lie.y + 3.0
	k.tile(T.CONCRETE).crate(Vector3(0, (y0 + top) * 0.5, 0), Vector3(10.0, top - y0, 6.8), Color(0.92, 0.95, 1.0), Basis.IDENTITY, 2.4)
	k.crate(Vector3(0, top + 0.12, 0), Vector3(10.5, 0.30, 7.3), Color(0.80, 0.84, 0.90), Basis.IDENTITY, 2.4)
	k.blanket(Vector3(-5.2, top + 0.27, -3.6), Vector3(10.4, 0, 0), Vector3(0, 0, 7.2), 0.30, 4, 3, 0.06)
	p.fine.icicles(Vector3(-5.2, top - 0.02, 3.62), Vector3(5.2, top - 0.02, 3.62), 22, 0.8)
	Trackside._door(k, p.fine, Vector3(-3.4, lie.y + 0.1, 3.42), Vector3.RIGHT, Vector3.BACK, 0.55, Color(0.70, 0.86, 0.80))
	for x: float in [-1.0, 1.4, 3.6]:
		Trackside.window(k, p.fine, Vector3(x, lie.y + 1.7, 3.42), Vector3.RIGHT, Vector3.BACK, 0.55, 0.42, x > 0.0 and x < 2.0, Color(0.7, 0.8, 0.85))
	# The dome: rings of panels, no two quite the same white.
	var mid := Vector3(1.6, top + 3.6, 0)
	k.tile(T.STEEL).tube([Vector3(1.6, top, 0), Vector3(1.6, top + 0.9, 0)], [2.6], 12, SlopeKit.grey(0.75))
	var kit := p.ground("hull")
	const N := 12
	for j in 6:
		var a0 := lerpf(-0.95, PI * 0.5, j / 6.0)
		var a1 := lerpf(-0.95, PI * 0.5, (j + 1) / 6.0)
		for i in N:
			var b0 := TAU * (i + 0.5 * (j % 2)) / N
			var b1 := b0 + TAU / N
			var c := Color(1.55, 1.62, 1.70) * p.rng.randf_range(0.86, 1.04) * lerpf(0.70, 1.0, (j + 1) / 6.0) * p.tone
			var first := kit.verts.size()
			for q: Array in [[a1, b0, 0.0, 0.03], [a1, b1, 0.3, 0.03], [a0, b1, 0.3, 0.22], [a0, b0, 0.0, 0.22]]:
				var d := Vector3(cos(q[0]) * cos(q[1]), sin(q[0]), cos(q[0]) * sin(q[1]))
				kit.vert(p.xf * (mid + d * 3.5), c, Vector2(0.08 + (q[2] as float), 0.02 + (q[3] as float)))
			kit.tri(first, first + 1, first + 2)
			kit.tri(first, first + 2, first + 3)
			kit._face_up(first, p.xf.basis * Vector3(cos((b0 + b1) * 0.5), 0.6, sin((b0 + b1) * 0.5)))
	k.tile(T.SNOW).loft([[mid + Vector3(0, 3.66, 0), 0.10, 0.10, Color.WHITE], [mid + Vector3(0, 3.42, 0), 1.3, 1.3, Color.WHITE], [mid + Vector3(0, 2.95, 0), 1.95, 1.95, SlopeKit.grey(0.9)]], 10, true, false)
	# The dish, looking out to sea.
	var hub := Vector3(-3.4, top + 2.3, -0.6)
	k.tile(T.STEEL).rod(Vector3(-3.4, top, -0.6), hub, 0.16, 0.13, 6, SlopeKit.grey(0.8))
	var aim := Vector3(-0.72, 0.42, 0.55).normalized()
	k.tile(T.PAINT).tube([hub, hub + aim * 0.35, hub + aim * 0.75], [0.12, 0.95, 1.55], 12, Color(1.1, 1.15, 1.2))
	k.tube([hub + aim * 0.74, hub + aim * 0.33, hub + aim * 0.05], [1.52, 0.92, 0.10], 12, Color(0.75, 0.82, 0.90))
	k.tile(T.STEEL).rod(hub + aim * 0.05, hub + aim * 1.5, 0.04, 0.04, 4, SlopeKit.grey(0.7))
	# The mast.
	var foot := p.on_snow(-7.5, -2.0, -0.4)
	k.truss(foot, foot + Vector3.UP * 13.5, 0.95, 0.42, 9, 0.035, Color(1.0, 0.46, 0.34), Vector3.RIGHT)
	for y: float in [8.0, 10.5, 12.4]:
		k.tile(T.STEEL).rod(foot + Vector3(-0.9, y, 0), foot + Vector3(0.9, y, 0), 0.03, 0.03, 4, SlopeKit.grey(0.8))
		for x: float in [-0.8, 0.0, 0.8]:
			k.rod(foot + Vector3(x, y - 0.35, 0), foot + Vector3(x, y + 0.45, 0), 0.02, 0.02, 3, SlopeKit.grey(0.8))
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		k.rod(foot + Vector3.UP * 11.0, p.on_snow(-7.5 + cos(a) * 6.0, -2.0 + sin(a) * 6.0), 0.018, 0.018, 3, SlopeKit.grey(0.45))
	_lamp(p, foot + Vector3.UP * 13.8, Color(1.0, 0.22, 0.14), 0.15, 3.6)
	# Its fuel, on a cradle.
	var tank := p.on_snow(7.4, 0.4, 1.15)
	k.tile(T.RUST).tube([tank + Vector3(0, 0, -1.75), tank + Vector3(0, 0, -1.6), tank + Vector3(0, 0, 1.6), tank + Vector3(0, 0, 1.75)], [0.5, 0.82, 0.82, 0.5], 10, Color(1.0, 1.05, 1.1), T.RUST)
	k.ridge(tank + Vector3(0, 0.80, -1.5), tank + Vector3(0, 0.80, 1.5), 0.45, 0.22, 3)
	for z: float in [-1.0, 1.0]:
		k.tile(T.CONCRETE).crate(tank + Vector3(0, -0.95, z), Vector3(1.3, 0.8, 0.3), SlopeKit.grey(0.8))
	p.skirt(0, 0, 5.0, 3.4, 0.6, 1.5)
	p.mound(-7.5, -2.0, 0.6, 0.4, 0.9, 7)
	p.done()
	for x: float in [-3.4, 0.0, 3.4]:
		view.solid(p.xf * Vector3(x, 0, 0), 3.6)
	view.solid(p.xf * Vector3(-7.5, 0, -2.0), 0.8)
	view.solid(p.xf * Vector3(7.4, 0, 0.4), 1.7)


## The light: a tapered white tower banded in red, with its lamp going round.
static func lighthouse(view: CourseView, s: float, u: float, dice: int) -> void:
	var p := view.prop(s, u, 0.0, dice)
	var k := p.k
	const TALL := 15.0
	var y0 := p.span_y(2.6, 2.6).x - 0.6
	k.tile(T.STONE).loft([[Vector3(0, 1.3, 0), 3.1, 3.1, SlopeKit.grey(0.95)], [Vector3(0, y0, 0), 3.5, 3.5, SlopeKit.grey(0.7)]], 10, true, false)
	k.tile(T.CONCRETE)
	for i in 6:
		var r0 := lerpf(2.45, 1.55, i / 6.0)
		var r1 := lerpf(2.45, 1.55, (i + 1) / 6.0)
		k.tube([Vector3(0, 1.2 + (TALL - 1.2) * i / 6.0, 0), Vector3(0, 1.2 + (TALL - 1.2) * (i + 1) / 6.0, 0)], [r0, r1], 10, Color(1.12, 0.34, 0.28) if i % 3 == 1 else Color(1.18, 1.20, 1.22))
	for q: Array in [[4.2, 0.6], [8.0, 2.2], [11.6, 0.9]]:
		var a: float = q[1]
		var d := Vector3(cos(a), 0, sin(a))
		Trackside.window(k, p.fine, d * (lerpf(2.45, 1.55, ((q[0] as float) - 1.2) / (TALL - 1.2)) - 0.05) + Vector3.UP * (q[0] as float), Vector3(d.z, 0, -d.x), d, 0.26, 0.42, true, SlopeKit.grey(0.8))
	# Gallery, lantern, cap.
	k.tile(T.STEEL).loft([[Vector3(0, TALL + 0.18, 0), 2.35, 2.35, SlopeKit.grey(0.55)], [Vector3(0, TALL - 0.1, 0), 2.2, 2.2, SlopeKit.grey(0.4)], [Vector3(0, TALL - 0.8, 0), 1.6, 1.6, SlopeKit.grey(0.4)]], 10, true, false)
	for i in 10:
		var a := TAU * i / 10.0
		var b := TAU * (i + 1) / 10.0
		var q := Vector3(cos(a), 0, sin(a)) * 2.25 + Vector3.UP * (TALL + 0.1)
		var r := Vector3(cos(b), 0, sin(b)) * 2.25 + Vector3.UP * (TALL + 0.1)
		p.fine.tile(T.STEEL).rod(q, q + Vector3.UP, 0.03, 0.03, 3, SlopeKit.grey(0.5))
		p.fine.rod(q + Vector3.UP, r + Vector3.UP, 0.03, 0.03, 3, SlopeKit.grey(0.5))
	k.tile(T.LIGHT, 0.4, 0.4, 0.6, 0.6).tube([Vector3(0, TALL + 0.5, 0), Vector3(0, TALL + 2.0, 0)], [1.0], 8, Color(1.0, 0.90, 0.62))
	for i in 8:
		var a := TAU * i / 8.0
		k.tile(T.STEEL).rod(Vector3(cos(a) * 1.1, TALL + 0.1, sin(a) * 1.1), Vector3(cos(a) * 1.1, TALL + 2.2, sin(a) * 1.1), 0.05, 0.05, 4, SlopeKit.grey(0.4))
	k.tile(T.RUST).loft([[Vector3(0, TALL + 3.7, 0), 0.05, 0.05, Color(1.0, 0.36, 0.28)], [Vector3(0, TALL + 3.2, 0), 0.5, 0.5, Color(1.0, 0.36, 0.28)], [Vector3(0, TALL + 2.15, 0), 1.45, 1.45, Color(0.9, 0.32, 0.26)]], 10, true, true)
	k.ridge(Vector3(-0.7, TALL + 3.1, 0.2), Vector3(0.7, TALL + 3.1, 0.2), 0.7, 0.35, 3)
	p.fine.icicles(Vector3(-2.0, TALL - 0.05, 1.2), Vector3(2.0, TALL - 0.05, 1.2), 14, 1.1)
	# The keeper's shed against its foot.
	var y1 := p.snow_y(3.6, 0.0)
	k.tile(T.PLANK).crate(Vector3(3.9, y1 + 1.0, 0), Vector3(3.0, 2.6, 2.6), Color(1.2, 0.46, 0.38), Basis.IDENTITY, 2.4)
	Trackside.roof(p, Vector3(3.9, y1 + 2.3, 0), 1.6, 1.4, 0.9, 0.25, 0.34, 0, WOOD * 0.8, 3)
	p.mound(0, 0, 3.4, 0.5, 1.6, 12)
	p.done()
	view.solid(p.xf.origin, 3.5)
	view.solid(p.xf * Vector3(3.9, 0, 0), 2.0)
	# The beams: each a flat ribbon and an upright one, so there is something to see from anywhere.
	var beams := MeshKit.new()
	for way: float in [-1.0, 1.0]:
		for edge: Vector3 in [Vector3(0, 0, 1), Vector3(0, 1, 0)]:
			var first := beams.verts.size()
			for q: Array in [[0.9, -0.5, 0.0, 0.0], [0.9, 0.5, 1.0, 0.0], [95.0, 10.0, 1.0, 1.0], [95.0, -10.0, 0.0, 1.0]]:
				beams.vert(Vector3((q[0] as float) * way, TALL + 1.25, 0) + edge * (q[1] as float), Color(0.62, 0.60, 0.44), Vector2(q[2], q[3]))
			beams.tri(first, first + 1, first + 2)
			beams.tri(first, first + 2, first + 3)
	for z: float in [-95.0, 95.0]:      # so the box round them holds wherever they turn
		var first := beams.verts.size()
		for i in 3:
			beams.vert(Vector3(0, TALL, z), Color.BLACK, Vector2(0, 1))
		beams.tri(first, first + 1, first + 2)
	var mat := Materials.shader("sweep")
	mat.render_priority = 2
	view.place(beams, mat, p.xf)
	LiftLine.halo(view, p.xf * Vector3(0, TALL + 1.25, 0), Color(0.55, 0.50, 0.30), 7.0)


# --- The village ---------------------------------------------------------------------

## A fisherman's house on stilts: tarred legs, boards painted red, ochre or white
## once, a deck to land the catch on. Its gable looks at the piste, on its +Z side.
static func house(view: CourseView, s: float, side: float, out: float, wide: float, deep: float, tint: Color, lit: bool, row: int, dice: int) -> void:
	var u := (CourseDef.key_at(view.course.width_keys, s) + out + deep * 0.5) * side
	var p := view.prop(s, u, -PI * 0.5 * side, dice)
	var k := p.k
	var rng := p.rng
	p.soil = 1.2
	var hx := wide * 0.5
	var hz := deep * 0.5
	const DECK := 2.0
	var lie := p.span_y(hx + 0.4, hz + DECK)
	var y0 := lie.y + 1.25
	var white := Color(1.65, 1.66, 1.62)
	# Legs, braced, each in its own collar of ice.
	for x: float in [-hx + 0.2, 0.0, hx - 0.2]:
		for z: float in [-hz + 0.3, 0.2, hz + DECK - 0.3]:
			var foot := p.on_snow(x, z, -0.5)
			k.tile(T.BARK).rod(foot, Vector3(x + rng.randf_range(-0.05, 0.05), y0 - 0.15, z), 0.17, 0.15, 6, WOOD * 0.62, T.GRAIN)
			k.tile(T.ICE).loft([[foot + Vector3.UP * 0.95, 0.19, 0.19, Color(0.95, 1.1, 1.2)], [foot + Vector3.UP * 0.45, 0.36, 0.36, Color(0.95, 1.1, 1.2)]], 6, false, false)
		if x != 0.0:
			k.tile(T.PLANK).bar(p.on_snow(x, hz + DECK - 0.4, 0.4), Vector3(x, y0 - 0.3, 0.3), 0.08, 0.18, WOOD * 0.6, Vector3.UP, 0, 6.0)
	k.tile(T.PLANK).crate(Vector3(0, y0 - 0.12, DECK * 0.5), Vector3(wide + 0.3, 0.22, deep + DECK), WOOD * 0.72, Basis.IDENTITY, 2.4)
	# Walls and white corners.
	var eave := y0 + 2.7
	var rise := hx * 0.95
	var c0 := [Vector3(-hx, 0, hz), Vector3(hx, 0, hz), Vector3(hx, 0, -hz), Vector3(-hx, 0, -hz)]
	for i in 4:
		var a: Vector3 = c0[i]
		var b: Vector3 = c0[(i + 1) % 4]
		Mine._boards(p, a + Vector3.UP * eave, b + Vector3.UP * eave, b + Vector3.UP * y0, a + Vector3.UP * y0, rng.randf_range(0, 5), tint * rng.randf_range(0.92, 1.05), false, "barnwood", 0.3)
		k.tile(T.PLANK).bar(a * Vector3(1.01, 1, 1.01) + Vector3.UP * y0, a * Vector3(1.01, 1, 1.01) + Vector3.UP * eave, 0.20, 0.20, white * 0.8, Vector3.BACK, 0, 6.0)
	for z: float in [-1.0, 1.0]:
		var kit := p.ground("barnwood")
		var first := kit.verts.size()
		for q: Vector2 in [Vector2(-hx, 0), Vector2(0, rise), Vector2(hx, 0)]:
			kit.vert(p.xf * Vector3(q.x, eave + q.y, hz * z), tint * p.tone * 0.96, Vector2((q.x + 10.0) / 2.4, (rise - q.y) / Mine.RUN))
		kit.tri(first, first + 1, first + 2)
		kit._face_up(first, p.xf.basis * Vector3(0, 0, z))
	Trackside.roof(p, Vector3(0, eave, 0), hx, hz, rise, 0.42, 0.50, 0, WOOD * 0.7, 3)
	for x: float in [-1.0, 1.0]:      # barge boards
		k.tile(T.PLANK).bar(Vector3((hx + 0.40) * x, eave - 0.34, hz + 0.44), Vector3(0, eave + rise + 0.04, hz + 0.44), 0.06, 0.26, white * 0.78, Vector3.UP, 0, 6.0)
	Trackside._door(k, p.fine, Vector3(-hx * 0.45, y0, hz + 0.03), Vector3.RIGHT, Vector3.BACK, 0.48, white * 0.7)
	Trackside.window(k, p.fine, Vector3(hx * 0.42, y0 + 1.45, hz + 0.03), Vector3.RIGHT, Vector3.BACK, 0.52, 0.50, lit, white * 0.85)
	Trackside.window(k, p.fine, Vector3(0, eave + rise * 0.36, hz + 0.03), Vector3.RIGHT, Vector3.BACK, 0.30, 0.34, lit and dice % 2 == 0, white * 0.85)
	for z: float in [-hz * 0.4, hz * 0.4]:
		Trackside.window(k, p.fine, Vector3(-hx - 0.03, y0 + 1.45, z), Vector3.BACK, Vector3.LEFT, 0.42, 0.48, lit and z > 0.0, white * 0.85)
	if row >= 0:
		_name(p, row, Vector3(0, eave - 0.10, hz + 0.10), Vector3.RIGHT, 2.8, 0.56)
	_rail(p, Vector3(-hx, y0, hz + DECK - 0.1), Vector3(hx * 0.3, y0, hz + DECK - 0.1), 0.95, 0.08)
	p.fine.icicles(Vector3(-hx, y0 - 0.22, hz + DECK), Vector3(hx, y0 - 0.22, hz + DECK), int(wide * 2.2), 0.9)
	k.ridge(Vector3(-hx + 0.3, y0 + 0.02, hz + DECK * 0.62), Vector3(hx - 0.3, y0 + 0.02, hz + DECK * 0.62), 0.7, 0.16, 3)
	var pipe := Vector3(hx * 0.45, eave + rise * 0.55, -hz * 0.4)
	k.tile(T.STONE).crate(pipe + Vector3.UP * 0.7, Vector3(0.62, 1.9, 0.62), SlopeKit.grey(0.85))
	k.blanket(pipe + Vector3(-0.35, 1.65, -0.35), Vector3(0.7, 0, 0), Vector3(0, 0, 0.7), 0.14, 1, 1, 0.03)
	# On the wall and the deck: floats, a net hung up, a barrel of salt.
	for i in 5:
		_float(p.fine, Vector3(hx * 0.42 - 1.0 + i * 0.28, y0 + 0.62 - 0.12 * (i % 2), hz + 0.16), 0.13, i + dice)
	if dice % 2:
		_net(p, Vector3(hx + 0.10, y0 + 2.3, hz * 0.7), Vector3(hx + 0.10, y0 + 2.2, -hz * 0.6), 1.7)
	Village.barrel(p, Vector3(-hx + 0.5, y0, hz + 1.2), Vector3.UP, Color(0.8, 0.9, 1.0))
	if lit:
		_lamp(p, Vector3(-hx * 0.45 + 0.85, y0 + 2.15, hz + 0.22), WARM, 0.11, 2.8)
	p.skirt(0, DECK * 0.5, hx - 0.3, hz + DECK * 0.5 - 0.3, 0.45, 1.3)
	p.done()
	var x := -hx + 1.4
	while x <= hx - 1.2:
		for z: float in [-hz * 0.5, hz * 0.4, hz + 0.6]:
			view.solid(p.xf * Vector3(x, 0, z), 1.7)
		x += 2.2


static func _float(k: SlopeKit, at: Vector3, r: float, i: int) -> void:
	var c: Color = [Color(1.4, 0.48, 0.14), Color(0.55, 1.0, 0.75), Color(1.35, 1.25, 1.1), Color(1.3, 0.85, 0.2)][i % 4]
	k.tile(T.PAINT).loft([[at + Vector3.UP * r, r * 0.3, r * 0.3, c * 1.1], [at + Vector3.UP * r * 0.4, r * 0.95, r * 0.95, c], [at - Vector3.UP * r * 0.4, r * 0.95, r * 0.95, c * 0.8], [at - Vector3.UP * r, r * 0.3, r * 0.3, c * 0.6]], 6, true, true)


## A net hung between two points: cords both ways, sagging, stiff with frost.
static func _net(p: Prop, a: Vector3, b: Vector3, drop: float) -> void:
	var k := p.fine
	var col := Color(0.70, 0.95, 0.90)
	var n := maxi(int(a.distance_to(b) / 0.42), 3)
	var at := func(i: float, j: float) -> Vector3:
		var t := i / n
		return a.lerp(b, t) - Vector3.UP * (0.28 * 4.0 * t * (1.0 - t) + drop * j / 4.0 * (0.75 + 0.25 * sin(i * 1.7)))
	k.tile(T.ROPE)
	for i in n + 1:
		k.rod(at.call(i, 0), at.call(i, 4), 0.016, 0.016, 3, col * 0.8)
	for j in 5:
		for i in n:
			k.rod(at.call(i, j), at.call(i + 1, j), 0.016 if j else 0.03, 0.016 if j else 0.03, 3, col * (0.8 if j else 1.1))


## Poles in a row of A-frames, hung with split cod that will still be there in spring.
static func rack(view: CourseView, s: float, u: float, turn: float, long: float, dice: int) -> void:
	var p := view.prop(s, u, turn, dice)
	var k := p.k
	var n := roundi(long / 2.6)
	var last := []
	for i in n + 1:
		var z := (i - n * 0.5) * 2.6
		var y := p.snow_y(0, z)
		for x: float in [-1.0, 1.0]:
			k.tile(T.BARK).rod(p.on_snow(1.5 * x, z, -0.3), Vector3(-0.22 * x, y + 3.6, z), 0.075, 0.06, 5, WOOD * 0.85, T.GRAIN)
			p.mound(1.5 * x, z, 0.10, 0.16, 0.4, 5)
		k.rod(Vector3(-0.85, y + 2.0, z), Vector3(0.85, y + 2.0, z), 0.05, 0.05, 4, WOOD * 0.8)
		var pts := [Vector3(0, y + 3.35, z), Vector3(-0.8, y + 2.06, z), Vector3(0.8, y + 2.06, z)]
		if last.size():
			for j in 3:
				k.tile(T.BARK).rod(last[j], pts[j], 0.05, 0.05, 4, WOOD * 0.95)
				p.fine.ridge((last[j] as Vector3) + Vector3.UP * 0.05, (pts[j] as Vector3) + Vector3.UP * 0.05, 0.06, 0.07, 2)
				for m in 6:
					if p.rng.randf() < 0.18:
						continue
					var q := (last[j] as Vector3).lerp(pts[j], (m + 0.5) / 6.0)
					var c := Color(1.25, 1.12, 0.92) * p.rng.randf_range(0.7, 1.0)
					var twist := Vector3(p.rng.randf_range(-0.05, 0.05), 0, 0.10)
					p.fine.tile(T.CLOTH).leaf(q - twist, q + twist, q + twist * 0.5 - Vector3.UP * 0.62, q - twist * 0.5 - Vector3.UP * 0.62, 1, 1, c)
					p.fine.leaf(q - twist * 0.4 - Vector3.UP * 0.60, q + twist * 0.4 - Vector3.UP * 0.60, q + twist * 1.3 - Vector3.UP * 0.80, q - twist * 1.3 - Vector3.UP * 0.80, 1, 1, c * 0.8)
				# From afar the fish are one pale fringe.
				p.far.tile(T.CLOTH).leaf(last[j], pts[j], (pts[j] as Vector3) - Vector3.UP * 0.6, (last[j] as Vector3) - Vector3.UP * 0.6, 1, 1, Color(0.85, 0.80, 0.72))
		last = pts
		view.solid(p.xf * Vector3(0, 0, z), 1.3)
	p.done()


## A rowing boat's shell, 5 m of clinker planking, along Z, keel up at y = 0.9.
static func _hull(k: SlopeKit, col: Color, up: bool) -> void:
	const N := 6
	var rows := []
	for i in N + 1:
		var t := float(i) / N * 2.0 - 1.0
		var w := 0.95 * pow(maxf(1.0 - t * t, 0.0), 0.55) + 0.03
		var lift := 0.30 * t * t
		var ring := []
		for q: Vector2 in [Vector2(-1.0, 0.0), Vector2(-0.88, 0.42), Vector2(-0.50, 0.74), Vector2(0.0, 0.92), Vector2(0.50, 0.74), Vector2(0.88, 0.42), Vector2(1.0, 0.0)]:
			var y := q.y * (1.0 - 0.25 * t * t) - lift
			ring.append(Vector3(q.x * w, y if up else 0.92 - y, t * 2.5))
		rows.append(ring)
	for i in N:
		for j in 6:
			var c := col * ([0.80, 1.0, 1.15, 1.15, 1.0, 0.80][j] as float) * (0.93 + 0.07 * (i % 2))
			k.tile(T.PLANK, 0.0, 0.2 * (j % 3), 1.0, 0.2 * (j % 3) + 0.3).leaf(rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1], 1, 1, c)
	for j: int in [0, 6]:
		for i in N:
			k.tile(T.PLANK).bar(rows[i][j], rows[i + 1][j], 0.09, 0.11, col * 0.7, Vector3.UP, 0, 6.0)
	if up:
		k.tile(T.PLANK).bar(Vector3(0, 0.95, -1.9), Vector3(0, 0.95, 1.9), 0.09, 0.12, col * 0.8, Vector3.UP, 3, 6.0)


## Boats laid up for the winter, keels to the sky, snow along them.
static func boats(view: CourseView, s: float, u: float, turn: float, n: int, dice: int) -> void:
	var p := view.prop(s, u, turn, dice)
	for i in n:
		var x := (i - (n - 1) * 0.5) * 2.7
		var b := Basis(Vector3.UP, p.rng.randf_range(-0.16, 0.16)) * Basis(Vector3.RIGHT, -atan2(p.snow_y(x, 1.5) - p.snow_y(x, -1.5), 3.0)) * Basis(Vector3.BACK, p.rng.randf_range(-0.14, 0.14))
		var kit := SlopeKit.new(dice + i)
		_hull(kit, [Color(0.62, 1.0, 1.15), Color(1.35, 0.50, 0.38), Color(1.35, 1.35, 1.25), Color(1.2, 0.95, 0.5)][(dice + i) % 4], true)
		for z: float in [-1.0, 1.0]:
			kit.ridge(Vector3(0.12 * z, 0.93, -1.8), Vector3(0.12 * z, 0.93, 1.8), 0.44, 0.20, 5)
		p.k.append(kit, Transform3D(b, p.on_snow(x, 0, 0.14)))
		p.skirt(x, 0, 0.75, 2.0, 0.30, 0.8)
		view.solid(p.xf * Vector3(x, 0, 1.2), 1.1)
		view.solid(p.xf * Vector3(x, 0, -1.2), 1.1)
	p.done()


## A boat the ice has closed on, held at a tilt.
static func held(view: CourseView, s: float, u: float, turn: float, dice: int) -> void:
	var p := view.prop(s, u, turn, dice)
	var kit := SlopeKit.new(dice)
	_hull(kit, [Color(1.35, 0.50, 0.38), Color(0.62, 1.0, 1.15)][dice % 2], false)
	for z: float in [-1.1, 0.0, 1.1]:
		kit.tile(T.PLANK).bar(Vector3(-0.85, 0.78, z), Vector3(0.85, 0.78, z), 0.28, 0.06, WOOD * 0.8)
	kit.stone(Vector3(0, 0.42, 0), Vector3(1.4, 0.7, 3.6), 4, 1.0, T.SNOW)
	var big := 1.7
	p.k.append(kit, Transform3D(Basis(Vector3.BACK, 0.34).scaled(Vector3.ONE * big), p.on_snow(0, 0, -0.55)))
	for i in 7:
		var a := TAU * i / 7.0
		p.k.stone(p.on_snow(cos(a) * 2.2, sin(a) * 4.4, 0.1), Vector3(1.3, 0.5, 1.0) * p.rng.randf_range(0.7, 1.2), 4, 0.9, T.ICE, Color(1.0, 1.15, 1.25))
	p.skirt(0, 0, 1.6, 3.6, 0.3, 1.0)
	p.done()
	for z: float in [-2.4, 0.0, 2.4]:
		view.solid(p.xf * Vector3(0, 0, z), 1.9)


## Nets heaped up with their floats, and a pile of anchors nobody needs till March.
static func gear(view: CourseView, s: float, u: float, dice: int) -> void:
	var p := view.prop(s, u, dice * 0.7, dice)
	var rng := p.rng
	for i in 3:
		p.k.stone(p.on_snow(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.5, 0.5), 0.32), Vector3(1.7, 0.9, 1.4), 5, 0.75, T.ROPE, Color(0.45, 0.85, 0.75))
	for i in 9:
		var a := TAU * i / 9.0
		_float(p.fine, p.on_snow(cos(a) * rng.randf_range(0.7, 1.4), sin(a) * rng.randf_range(0.6, 1.1), rng.randf_range(0.2, 0.75)), rng.randf_range(0.13, 0.22), i + dice)
	p.fine.tile(T.PLANK).crate(p.on_snow(1.9, 0.2, 0.25), Vector3(0.9, 0.5, 0.6), Color(1.25, 1.05, 0.8), Basis(Vector3.UP, 0.4), 9.0)
	p.fine.crate(p.on_snow(1.95, 0.25, 0.74), Vector3(0.9, 0.46, 0.6), Color(1.1, 0.95, 0.75), Basis(Vector3.UP, 0.1), 9.0)
	p.mound(0, 0, 1.2, 0.25, 0.8, 8)
	p.done()
	view.solid(p.xf.origin, 1.7)


## An old anchor stood on its crown, and its chain.
static func anchor(view: CourseView, s: float, u: float, turn: float, dice: int) -> void:
	var p := view.prop(s, u, turn, dice)
	var k := p.k
	var foot := p.on_snow(0, 0, 0.0)
	var top := foot + Vector3(0.9, 3.4, 0)
	k.tile(T.RUST).bar(foot, top, 0.30, 0.24, IRON, Vector3.BACK)
	k.tube([foot + Vector3(-1.55, 1.15, 0), foot + Vector3(-0.9, 0.35, 0), foot + Vector3(0.05, 0.05, 0), foot + Vector3(1.0, -0.12, 0), foot + Vector3(1.75, 0.30, 0)], [0.10, 0.17, 0.21, 0.17, 0.10], 6, IRON * 0.95, T.RUST)
	k.leaf(foot + Vector3(-1.85, 1.35, 0), foot + Vector3(-1.35, 1.30, 0.32), foot + Vector3(-1.05, 0.55, 0), foot + Vector3(-1.35, 1.30, -0.32), 1, 1, IRON)
	k.bar(top - Vector3(0.12, 0.5, 1.2), top - Vector3(0.12, 0.5, -1.2), 0.13, 0.13, IRON * 0.85)
	var ring := []
	for i in 9:
		ring.append(top + Vector3(cos(TAU * i / 8.0) * 0.30 + 0.08, sin(TAU * i / 8.0) * 0.30 + 0.32, 0))
	k.tube(ring, [0.05], 4, IRON * 0.8)
	# Chain: link by link, each turned to the last.
	var at := top + Vector3(0.1, 0.1, 0)
	for i in 15:
		var next := at.lerp(p.on_snow(1.6 + i * 0.27, 0.9 * sin(i * 0.7), 0.09), 0.42 if i < 6 else 1.0)
		var way := (next - at).normalized()
		var side := way.cross(Vector3.UP).normalized() if i % 2 else way.cross(way.cross(Vector3.UP)).normalized()
		for e: float in [-0.09, 0.09]:
			p.fine.tile(T.RUST).rod(at + side * e - way * 0.04, next + side * e + way * 0.04, 0.035, 0.035, 4, IRON * 0.85)
		at = next
	k.ridge(foot + Vector3(0.2, 0.55, 0), top + Vector3(-0.1, -0.1, 0), 0.10, 0.10, 3)
	p.mound(0.1, 0, 0.9, 0.35, 0.9, 8)
	p.done()
	view.solid(p.xf.origin, 1.7)


## A jetty on tarred piles, level, so that the ground drops away beneath it.
static func jetty(view: CourseView, s: float, u: float, turn: float, long: float, lit: bool, dice: int) -> void:
	var p := view.prop(s, u, turn, dice)      # it runs out along -Z
	var k := p.k
	var rng := p.rng
	var y := p.snow_y(0, 0) + 0.75
	var n := roundi(long / 3.4)
	for i in n + 1:
		var z := -i * long / n
		for x: float in [-1.35, 1.35]:
			var foot := p.on_snow(x, z, -0.6)
			var over := rng.randf_range(0.5, 1.0)
			k.tile(T.BARK).rod(foot, Vector3(x + rng.randf_range(-0.05, 0.05), maxf(y, foot.y + 1.0) + over, z), 0.19, 0.17, 6, WOOD * 0.6, T.GRAIN)
			Trackside._cap(k, Vector3(x, maxf(y, foot.y + 1.0) + over, z), 0.17, 0.16)
			if y - foot.y > 2.0:
				k.tile(T.ICE).loft([[foot + Vector3.UP * 1.3, 0.21, 0.21, Color(0.95, 1.1, 1.2)], [foot + Vector3.UP * 0.5, 0.48, 0.48, Color(0.95, 1.1, 1.2)]], 6, false, false)
			view.solid(p.xf * Vector3(x, 0, z), 0.5)
		k.tile(T.PLANK).bar(Vector3(-1.6, y - 0.22, z), Vector3(1.6, y - 0.22, z), 0.22, 0.28, WOOD * 0.62)
	for x: float in [-1.35, 1.35]:
		k.tile(T.PLANK).bar(Vector3(x, y - 0.08, 0), Vector3(x, y - 0.08, -long), 0.18, 0.18, WOOD * 0.65, Vector3.UP, 0, 6.0)
	var m := roundi(long / 0.5)
	for i in m:
		if rng.randf() < 0.09:
			continue
		var z := -(i + 0.5) * long / m
		p.fine.tile(T.PLANK).bar(Vector3(-1.75 + rng.randf_range(-0.1, 0.1), y + 0.04, z), Vector3(1.75 + rng.randf_range(-0.1, 0.1), y + 0.04, z), 0.42, 0.07, WOOD * rng.randf_range(0.70, 1.0), Vector3.UP, 3, 6.0)
	p.far.tile(T.PLANK).leaf(Vector3(-1.75, y + 0.06, -long), Vector3(1.75, y + 0.06, -long), Vector3(1.75, y + 0.06, 0), Vector3(-1.75, y + 0.06, 0), 1, 6, WOOD * 0.85)
	k.ridge(Vector3(-0.7, y + 0.06, -0.6), Vector3(-0.6, y + 0.06, -long + 0.6), 0.9, 0.24, 6)
	p.fine.icicles(Vector3(1.75, y, 0), Vector3(1.75, y, -long), int(long * 1.6), 0.9)
	p.fine.icicles(Vector3(-1.75, y, 0), Vector3(-1.75, y, -long), int(long * 1.6), 0.9)
	if lit:
		var foot := Vector3(1.35, y, -long + 0.4)
		k.tile(T.STEEL).rod(foot, foot + Vector3.UP * 3.1, 0.05, 0.05, 5, SlopeKit.grey(0.5))
		k.rod(foot + Vector3.UP * 3.05, foot + Vector3(-0.7, 3.15, 0), 0.04, 0.04, 4, SlopeKit.grey(0.5))
		_lamp(p, foot + Vector3(-0.7, 2.92, 0), WARM, 0.16, 4.4)
	_float(k, Vector3(1.9, y - 0.35, -long * 0.4), 0.28, dice)
	_float(k, Vector3(-1.9, y - 0.35, -long * 0.7), 0.28, dice + 1)
	p.done()


## A lamp on a post beside the way.
static func lamp_post(view: CourseView, s: float, u: float, dice: int) -> void:
	var p := view.prop(s, u, 0.0, dice)
	var lean := Vector3(p.rng.randf_range(-0.12, 0.12), 0, p.rng.randf_range(-0.12, 0.12))
	var top := lean + Vector3.UP * 4.3
	p.k.tile(T.BARK).rod(p.on_snow(0, 0, -0.5), top, 0.12, 0.09, 6, WOOD * 0.75, T.GRAIN)
	var arm := -signf(u) * 0.85
	p.k.tile(T.STEEL).tube([top - Vector3.UP * 0.2, top + Vector3(arm * 0.5, 0.15, 0), top + Vector3(arm, 0.02, 0)], [0.03], 4, SlopeKit.grey(0.5))
	p.k.tile(T.RUST).loft([[top + Vector3(arm, 0.02, 0), 0.05, 0.05, IRON], [top + Vector3(arm, -0.14, 0), 0.30, 0.30, IRON * 0.8]], 7, true, false)
	_lamp(p, top + Vector3(arm, -0.28, 0), WARM, 0.14, 4.2)
	p.mound(0, 0, 0.12, 0.25, 0.6, 6)
	p.done()
	view.solid(p.xf.origin, 0.3)


# --- The ice ----------------------------------------------------------------------------

## A berg: `big` across, faceted, blue low down, white on top.
static func berg(view: CourseView, s: float, u: float, big: float, tall: float, dice: int) -> void:
	var p := view.prop(s, u, dice * 1.3, dice)
	# Out on the open sea there is no ground to ask: it lies on the ice, all of it.
	var sea: float = view.course.base_height[-1]
	if absf(u) > view.course.band - 14.0:
		p.xf.origin.y = sea
		p._back = p.xf.affine_inverse()
		p.tone = Color.WHITE
	var afloat := absf(u) > view.course.band - 14.0
	var rng := p.rng
	const N := 9
	var rows: Array[PackedVector3Array] = []
	var peak := Vector2(rng.randf_range(-0.25, 0.25), rng.randf_range(-0.25, 0.25)) * big
	var steps: Array = [[0.0, 1.0, -0.6], [0.16, 0.92, 0.0], [0.52, 0.74, 0.0], [0.80, 0.50, 0.0], [1.0, 0.20, 0.0]]
	var cut := PackedFloat32Array()
	for j in N:
		cut.append(rng.randf_range(0.72, 1.15))
	for i in steps.size():
		var ring := PackedVector3Array()
		for j in N:
			var a := TAU * j / N
			var r: float = big * 0.5 * (steps[i][1] as float) * cut[j] * rng.randf_range(0.90, 1.08)
			var c: Vector2 = peak * (steps[i][0] as float)
			var x := c.x + cos(a) * r * 1.25
			var z := c.y + sin(a) * r
			ring.append(Vector3(x, (0.0 if afloat else p.snow_y(x, z) * (1.0 - (steps[i][0] as float))) + (steps[i][0] as float) * tall * rng.randf_range(0.82, 1.12) + (steps[i][2] as float), z))
		rows.append(ring)
	Rockwork.skin(p, "icefall", rows, true, Color(0.86, 1.05, 1.18), 0.10, 0.62, Vector3.ZERO)
	var tip := Vector3(peak.x, tall * 1.02, peak.y)
	var last := rows[-1]
	p.k.tile(T.SNOW)
	var hub := p.k.vert(tip, Color.WHITE, Vector2(0.5, 0.5))
	for j in N:
		p.k.vert(last[j], SlopeKit.grey(0.92), Vector2(0.5 + 0.4 * cos(j), 0.5 + 0.4 * sin(j)))
	for j in N:
		p.k.tri(hub, hub + 1 + j, hub + 1 + (j + 1) % N)
	p.k._face_up(hub, Vector3.UP)
	if not afloat:
		p.mound(0, 0, big * 0.52, 0.5, 1.6, 9)
		view.solid(p.xf.origin, big * 0.52)
	p.done()


## Where two sheets of ice met and neither gave way: plates stood on end in a line.
static func ridge(view: CourseView, s: float, u: float, turn: float, long: float, big: float, dice: int) -> void:
	var p := view.prop(s, u, turn, dice)
	var rng := p.rng
	var z := -long * 0.5
	while z < long * 0.5:
		var size := big * rng.randf_range(0.5, 1.15) * (1.0 - 0.55 * absf(z) / (long * 0.5))
		var b := Basis(Vector3.UP, rng.randf_range(-0.5, 0.5)) * Basis(Vector3.BACK, rng.randf_range(0.5, 1.15) * (1.0 if rng.randf() < 0.5 else -1.0)) * Basis(Vector3.RIGHT, rng.randf_range(-0.25, 0.25))
		var at := p.on_snow(rng.randf_range(-0.5, 0.5), z, size * 0.34)
		p.k.tile(T.ICE).crate(at, Vector3(size * 1.7, 0.30 + 0.12 * size, size * rng.randf_range(1.0, 1.6)), Color(0.88, 1.08, 1.22) * rng.randf_range(0.85, 1.08), b, 9.0)
		var up := b.y * signf(b.y.y)
		p.k.tile(T.SNOW).leaf(at + b * Vector3(-0.8, 0, -0.5) * size + up * (0.17 + 0.06 * size), at + b * Vector3(0.8, 0, -0.5) * size + up * (0.17 + 0.06 * size), at + b * Vector3(0.7, 0, 0.45) * size + up * (0.17 + 0.06 * size), at + b * Vector3(-0.7, 0, 0.45) * size + up * (0.17 + 0.06 * size), 1, 1, Color.WHITE)
		if rng.randf() < 0.6:
			p.fine.stone(p.on_snow(rng.randf_range(-1.6, 1.6), z, 0.1), Vector3.ONE * rng.randf_range(0.25, 0.6), 4, 0.7, T.ICE, Color(1.0, 1.15, 1.25))
		view.solid(p.xf * Vector3(0, 0, z), maxf(size * 0.75, 0.7))
		z += size * 1.05
	p.skirt(0, 0, big * 0.45, long * 0.46, 0.4, 1.3)
	p.done()


## A crack in the sea ice: black water skinned over, its lips a little raised.
static func crack(view: CourseView, s: float, u: float, turn: float, long: float, wide: float, dice: int) -> void:
	var p := view.prop(s, u, turn, dice)
	var rng := p.rng
	var n := maxi(int(long / 3.0), 3)
	var l := []
	var r := []
	var x := 0.0
	for i in n + 1:
		var z := long * (0.5 - float(i) / n)
		x += rng.randf_range(-1.1, 1.1)
		var w := wide * sin(PI * clampf(float(i) / n, 0.04, 0.96)) * rng.randf_range(0.6, 1.2)
		l.append(p.on_snow(x - w, z, 0.09))
		r.append(p.on_snow(x + w, z, 0.09))
	for i in n:
		p.k.tile(T.ICE).leaf(l[i], r[i], r[i + 1], l[i + 1], 1, 1, Color(0.13, 0.24, 0.32))
		for e: Array in [[l[i], l[i + 1]], [r[i], r[i + 1]]]:
			p.k.ridge(e[0], e[1], 0.30, 0.13, 2)
	p.done()


## A sea mark lifted out of the water by the ice, and left leaning.
static func buoy(view: CourseView, s: float, u: float, kind: int, dice: int) -> void:
	var p := view.prop(s, u, dice * 0.9, dice)
	var kit := SlopeKit.new(dice)
	var c: Color = [Color(1.30, 0.36, 0.26), Color(0.42, 1.0, 0.62)][kind]
	kit.tile(T.PAINT).tube([Vector3(0, -0.6, 0), Vector3(0, 0.0, 0), Vector3(0, 0.75, 0), Vector3(0, 0.95, 0)], [0.9, 1.25, 1.25, 0.7], 10, c, T.RUST)
	kit.tile(T.RUST).tube([Vector3(0, 0.28, 0), Vector3(0, 0.44, 0)], [1.30], 10, IRON)
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		kit.tile(T.STEEL).rod(Vector3(cos(a) * 0.62, 0.9, sin(a) * 0.62), Vector3(cos(a) * 0.20, 3.2, sin(a) * 0.20), 0.05, 0.04, 4, c * 0.9)
	kit.tile(T.PAINT).tube([Vector3(0, 1.7, 0), Vector3(0, 2.5, 0)], [0.42, 0.33], 4, c)
	kit.tile(T.STEEL).rod(Vector3(0, 3.1, 0), Vector3(0, 3.3, 0), 0.28, 0.28, 8, SlopeKit.grey(0.6), T.STEEL)
	kit.ridge(Vector3(-0.7, 0.9, 0.3), Vector3(0.7, 0.9, 0.3), 0.5, 0.25, 3)
	var b := Basis(Vector3.BACK, 0.30 if dice % 2 else -0.24) * Basis(Vector3.RIGHT, 0.12)
	var at := p.on_snow(0, 0, 0.15)
	p.k.append(kit, Transform3D(b, at))
	_lamp(p, at + b * Vector3(0, 3.45, 0), Color(1.0, 0.24, 0.16) if kind == 0 else Color(0.30, 1.0, 0.50), 0.15, 3.8)
	for i in 6:
		var a := TAU * i / 6.0
		p.k.stone(p.on_snow(cos(a) * 1.7, sin(a) * 1.7, 0.08), Vector3(1.0, 0.4, 0.8) * p.rng.randf_range(0.6, 1.2), 4, 0.8, T.ICE, Color(1.0, 1.15, 1.25))
	p.mound(0, 0, 1.2, 0.25, 0.9, 8)
	p.done()
	view.solid(p.xf.origin, 1.6)


# --- The harbour -------------------------------------------------------------------------

## A box off the ship. `lie`: 0 upright, 1 on its side, 2 nose down in a drift.
static func container(p: Prop, xf: Transform3D, col: Color, shut: bool) -> void:
	const HX := 1.22
	const HY := 1.30
	const HZ := 3.05
	var save := p.xf
	p.xf = save * xf
	for q: Array in [[Vector3(HX, 0, 0), Vector3(0, 0, -1), HZ], [Vector3(-HX, 0, 0), Vector3(0, 0, 1), HZ], [Vector3(0, 0, -HZ), Vector3(-1, 0, 0), HX], [Vector3(0, 0, HZ), Vector3(1, 0, 0), HX]]:
		if not shut and (q[0] as Vector3).z > 0.0:
			continue
		var m: Vector3 = q[0]
		var r: Vector3 = (q[1] as Vector3) * (q[2] as float)
		var up := Vector3.UP * HY
		Mine._boards(p, m - r + up, m + r + up, m + r - up, m - r - up, p.rng.randf_range(0, 3), col * p.rng.randf_range(0.92, 1.05), false, "tin", 0.4)
	Mine._boards(p, Vector3(-HX, HY, -HZ), Vector3(HX, HY, -HZ), Vector3(HX, HY, HZ), Vector3(-HX, HY, HZ), 0.0, col * 0.95, true, "tin", 0.4)
	p.xf = save
	var k := SlopeKit.new(3)
	for x: float in [-HX, HX]:
		for z: float in [-HZ, HZ]:
			k.tile(T.STEEL).bar(Vector3(x, -HY, z), Vector3(x, HY, z), 0.16, 0.16, col * 0.75, Vector3.BACK, 3, 6.0)
		for y: float in [-HY, HY]:
			k.bar(Vector3(x, y, -HZ), Vector3(x, y, HZ), 0.13, 0.13, col * 0.70, Vector3.UP, 0, 6.0)
	for z: float in [-HZ, HZ]:
		for y: float in [-HY, HY]:
			k.bar(Vector3(-HX, y, z), Vector3(HX, y, z), 0.13, 0.13, col * 0.70, Vector3.UP, 0, 6.0)
	if shut:
		for x: float in [-0.75, -0.25, 0.25, 0.75]:
			k.tile(T.STEEL).rod(Vector3(x, -HY, HZ + 0.08), Vector3(x, HY, HZ + 0.08), 0.03, 0.03, 3, SlopeKit.grey(0.9))
	p.k.append(k, xf)


const BOXES: Array[Color] = [Color(1.25, 0.42, 0.30), Color(0.36, 0.72, 1.05), Color(1.25, 0.90, 0.36), Color(0.48, 0.95, 0.62), Color(1.05, 1.08, 1.10)]

## Containers where they came to rest: `n` of them, some stacked, some not.
static func boxes(view: CourseView, s: float, u: float, turn: float, n: int, dice: int) -> void:
	var p := view.prop(s, u, turn, dice)
	var rng := p.rng
	for i in n:
		var up := i % 3 == 2
		var x := (i - (n - 1) * 0.5) * 2.9 if not up else (i - 1.5 - (n - 1) * 0.5) * 2.9
		var z := rng.randf_range(-0.9, 0.9)
		var tilt := atan2(p.snow_y(x, z + 2.5) - p.snow_y(x, z - 2.5), 5.0)
		var b := Basis(Vector3.UP, rng.randf_range(-0.14, 0.14)) * Basis(Vector3.RIGHT, -tilt) * Basis(Vector3.BACK, 0.0 if up else rng.randf_range(-0.08, 0.08))
		var at := p.on_snow(x, z, 1.05 + (2.66 if up else 0.0))
		if (dice + i) % 5 == 4 and not up:      # end down, where it fell
			b = b * Basis(Vector3.RIGHT, 0.55)
			at += Vector3.UP * 0.6
		var col := BOXES[(dice + i * 2) % BOXES.size()]
		container(p, Transform3D(b, at), col, (dice + i) % 4 != 1)
		var top := at + b * Vector3(-1.2, 1.32, -3.0)
		p.k.blanket(top, b * Vector3(2.4, 0, 0), b * Vector3(0, 0, 6.0), 0.26, 2, 3, 0.05)
		if not up:
			p.skirt(x, z, 1.2, 3.0, 0.45, 1.1)
			for dz: float in [-2.0, 0.0, 2.0]:
				view.solid(p.xf * Vector3(x, 0, z + dz), 1.5)
	p.done()


## A harbour crane on four legs with its jib out over the ice.
static func crane(view: CourseView, s: float, u: float, turn: float, dice: int) -> void:
	var p := view.prop(s, u, turn, dice)
	var k := p.k
	var paint := Color(1.25, 0.82, 0.24)
	var lie := p.span_y(2.8, 2.8)
	var deck := lie.y + 5.2
	for x: float in [-2.6, 2.6]:
		for z: float in [-2.6, 2.6]:
			k.tile(T.RUST).bar(p.on_snow(x, z, -0.4), Vector3(x * 0.72, deck, z * 0.72), 0.40, 0.40, paint * 0.85, Vector3.BACK, 0, 4.8)
			p.mound(x, z, 0.4, 0.35, 0.8, 6)
			view.solid(p.xf * Vector3(x, 0, z), 0.7)
		k.bar(Vector3(x * 0.86, lie.y + 2.6, -2.3), Vector3(x * 0.86, lie.y + 2.6, 2.3), 0.22, 0.28, paint * 0.75, Vector3.UP, 0, 4.8)
	k.tile(T.RUST).crate(Vector3(0, deck + 0.15, 0), Vector3(4.6, 0.36, 4.6), paint * 0.8, Basis.IDENTITY, 4.8)
	k.tube([Vector3(0, deck + 0.3, 0), Vector3(0, deck + 0.9, 0)], [1.5], 12, IRON * 0.9)
	var hut := Vector3(0.5, deck + 2.2, 0)
	k.tile(T.RUST).crate(hut, Vector3(3.6, 2.6, 2.6), paint, Basis.IDENTITY, 2.4)
	k.blanket(hut + Vector3(-1.8, 1.32, -1.3), Vector3(3.6, 0, 0), Vector3(0, 0, 2.6), 0.30, 2, 2, 0.05)
	Trackside.window(k, p.fine, hut + Vector3(-1.82, 0.25, 0), Vector3.BACK, Vector3.LEFT, 0.85, 0.55, true, SlopeKit.grey(0.7))
	k.tile(T.CONCRETE).crate(hut + Vector3(2.5, -0.5, 0), Vector3(1.4, 1.5, 2.2), SlopeKit.grey(0.8))
	var root := hut + Vector3(-1.4, -0.6, 0)
	var tip := root + Vector3(-13.0, 9.5, 0)
	k.truss(root, tip, 1.2, 0.45, 10, 0.05, paint * 0.9, Vector3.BACK)
	var peak := hut + Vector3(0.4, 5.0, 0)
	for z: float in [-0.8, 0.8]:
		k.tile(T.RUST).bar(hut + Vector3(1.2, 1.2, z), peak, 0.16, 0.16, paint * 0.8, Vector3.UP, 0, 4.8)
		k.bar(hut + Vector3(-0.9, 1.2, z), peak, 0.16, 0.16, paint * 0.8, Vector3.UP, 0, 4.8)
	k.tile(T.STEEL).rod(peak, tip, 0.03, 0.03, 3, SlopeKit.grey(0.4))
	k.rod(tip, tip - Vector3.UP * 9.0, 0.03, 0.03, 3, SlopeKit.grey(0.4))
	k.tile(T.RUST).crate(tip - Vector3.UP * 9.2, Vector3(0.5, 0.7, 0.4), paint * 0.9)
	k.tube([tip - Vector3.UP * 9.5, tip - Vector3.UP * 10.0, tip + Vector3(0.28, -10.2, 0), tip + Vector3(0.42, -9.9, 0)], [0.07, 0.08, 0.06, 0.03], 5, IRON)
	k.ridge(root + (tip - root) * 0.05 + Vector3.UP * 0.6, tip + Vector3.UP * 0.25, 0.2, 0.14, 6)
	_lamp(p, tip + Vector3.UP * 0.4, Color(1.0, 0.24, 0.16), 0.13, 3.0)
	_lamp(p, hut + Vector3(-1.9, -1.15, 0.9), WARM, 0.14, 4.6)
	p.done()


# --- The Halvard ----------------------------------------------------------------------------

## The after half. Her deck is ground, and ridden on; this builds the plating down
## her sides, what still stands on her, and the hole she was torn across.
static func after_half(view: CourseView, course: Wreckwater) -> void:
	var o := course.hull_at
	var w := course.hull_way
	var basis := Basis(Vector3(-w.y, 0, w.x), Vector3.UP, Vector3(-w.x, 0, -w.y))
	var p := Prop.new(view, Transform3D(basis, Vector3(o.x, view.field.height(o.x, o.y), o.y)), 1931)
	p.soil = 0.4
	var k := p.k
	var rng := p.rng
	const B := Wreckwater.BEAM
	var L := course.hull_long
	# How far across the deck riders pass, at each point along it.
	var lane := PackedVector2Array()
	var s := Wreckwater.SHIP.x - 8.0
	while s <= Wreckwater.SHIP.y + 4.0:
		var q := course.aboard(course.to_world_xz(s, (course.trails[0] as Cutoff).bed_at(s)))
		lane.append(Vector2(q.x, q.y))
		s += 2.0
	var line := func(z: float) -> float: return CourseDef.key_at(lane, -z)
	var deck := func(x: float, z: float) -> float: return p.snow_y(x, z)
	var where := func(x: float, z: float) -> Vector2:
		var q := p.xf * Vector3(x, 0, z)
		return course.to_course(Vector2(q.x, q.z), course.nearest_index_global(Vector2(q.x, q.z)))
	# As far towards the rail as it takes to stand clear of whoever comes along the deck.
	var clear := func(x: float, z: float, r: float) -> float:
		while x > -B + 0.4 and course.on_trail(where.call(x, z).x, where.call(x, z).y, 3.2 + r):
			x -= 0.25
		return x
	# Plating: five metres of it down each side, by the frame.
	var bays := roundi(L * 2.0 / 4.2)
	for side: float in [-1.0, 1.0]:
		for i in bays:
			var z0 := L - 1.0 - i * (L * 2.0 - 1.0) / bays
			var z1 := L - 1.0 - (i + 1) * (L * 2.0 - 1.0) / bays
			if -z1 > course.torn_at(B * side) + 2.6:
				break
			var xt := (B + 1.0) * side
			var xb := (B + 3.0) * side
			var t0: float = deck.call((B - 1.5) * side, z0) + 0.12
			var t1: float = deck.call((B - 1.5) * side, z1) + 0.12
			var b0 := p.snow_y(xb, z0) - 0.5
			var b1 := p.snow_y(xb, z1) - 0.5
			var m0 := lerpf(t0, b0, 0.58)
			var m1 := lerpf(t1, b1, 0.58)
			var xm := lerpf(xt, xb, 0.58)
			var c := BLACK * rng.randf_range(0.88, 1.08)
			var r := BOOT * rng.randf_range(0.85, 1.05)
			var from := i * 4.2
			if side > 0.0:      # seen from +X: left is uphill... towards +Z
				_plate(p, Vector3(xt, t0, z0), Vector3(xt, t1, z1), Vector3(xm, m1, z1), Vector3(xm, m0, z0), c, from, 0.0, true)
				_plate(p, Vector3(xm, m0, z0), Vector3(xm, m1, z1), Vector3(xb, b1, z1), Vector3(xb, b0, z0), r, from, 3.2, true)
			else:
				_plate(p, Vector3(xt, t1, z1), Vector3(xt, t0, z0), Vector3(xm, m0, z0), Vector3(xm, m1, z1), c, -from, 0.0, true)
				_plate(p, Vector3(xm, m1, z1), Vector3(xm, m0, z0), Vector3(xb, b0, z0), Vector3(xb, b1, z1), r, -from, 3.2, true)
			k.tile(T.RUST).bar(Vector3(xt, t0, z0), Vector3(xt, t1, z1), 0.34, 0.22, IRON * 0.8, Vector3.UP, 0, 4.8)
			# Bulwark, where it has not gone overboard and nobody rides.
			var lane_x: float = line.call((z0 + z1) * 0.5)
			if not course.on_trail(where.call(xt, z0).x, where.call(xt, z0).y, 4.0) and not course.on_trail(where.call(xt, z1).x, where.call(xt, z1).y, 4.0) and (side < 0.0 or absf(where.call(xt, z0).y) > 20.5) and rng.randf() < 0.72:
				var h := 1.15
				if side > 0.0:
					_plate(p, Vector3(xt, t0 + h, z0), Vector3(xt, t1 + h, z1), Vector3(xt, t1, z1), Vector3(xt, t0, z0), c * 1.05, from, 1.0)
				else:
					_plate(p, Vector3(xt, t1 + h, z1), Vector3(xt, t0 + h, z0), Vector3(xt, t0, z0), Vector3(xt, t1, z1), c * 1.05, from, 1.0)
				k.ridge(Vector3(xt, t0 + h, z0), Vector3(xt, t1 + h, z1), 0.10, 0.12, 2)
				for t: float in [0.25, 0.75]:
					view.solid(p.xf * Vector3(xt, 0, lerpf(z0, z1, t)), 0.7)
			elif absf(xt - lane_x) > 7.0:
				_rail(p, Vector3(xt - 0.3 * side, t0, z0), Vector3(xt - 0.3 * side, t1, z1), 0.95, 0.35)
			if i % 4 == 2:      # portholes, a rusty tear under each
				for z: float in [z0 - 1.0, z0 - 2.6]:
					var y := lerpf(lerpf(t0, t1, (z0 - z) / 4.2), lerpf(b0, b1, (z0 - z) / 4.2), 0.26)
					var x := lerpf(xt, xb, 0.26)
					k.tile(T.GLASS).tube([Vector3(x, y, z), Vector3(x + 0.12 * side, y, z)], [0.26], 7, SlopeKit.grey(0.9), T.GLASS)
					p.fine.tile(T.RUST).tube([Vector3(x, y, z), Vector3(x + 0.16 * side, y, z)], [0.33], 7, IRON * 0.8)
	_name(p, Name.HALVARD, Vector3(B + 1.75, lerpf(deck.call(B - 1.5, L - 16.0), p.snow_y(B + 3.0, L - 16.0), 0.27), L - 16.0), Vector3(0, -0.24, -0.97).normalized(), 9.0, 1.5, Vector3(-0.36, 0.90, -0.22).normalized())
	_stern(p, L, line)
	# The lip of deck beyond the last of the ground, and the hole under it.
	var tear := func(x: float) -> float: return -course.torn_at(x) - 3.2
	var edge := func(x: float) -> float: return p.snow_y(clampf(x, -B + 1.0, B - 1.5), -course.torn_at(x) + 2.6) + 0.06
	for i in 10:
		var x0 := lerpf(-B - 1.0, B + 1.0, i / 10.0)
		var x1 := lerpf(-B - 1.0, B + 1.0, (i + 1) / 10.0)
		k.tile(T.SNOW).leaf(Vector3(x0, edge.call(x0), tear.call(x0)), Vector3(x1, edge.call(x1), tear.call(x1)), Vector3(x1, (edge.call(x1) as float) - 0.05, (tear.call(x1) as float) + 5.0), Vector3(x0, (edge.call(x0) as float) - 0.05, (tear.call(x0) as float) + 5.0), 1, 2, SlopeKit.grey(0.96))
	_torn(p, view, tear, B + 1.0, B + 1.8, edge, func(x: float) -> float: return p.snow_y(x, (tear.call(x) as float) - 0.6) - 0.4, 1.0)
	_house(p, view, 21.0, -9.0, -B - 0.1, line)
	# Masts and their booms, one before the house and one abaft it, on the side away from the way through.
	for q: Array in [[-27.0, -1.0], [46.0, -1.0]]:
		var z: float = q[0]
		var x := (line.call(z) as float) + 9.9 * (q[1] as float)
		if x > B - 0.8 or -z > course.torn_at(x) - 3.0:
			x = (line.call(z) as float) - 9.9
		x = clear.call(x, z + 0.6, 1.1)
		var y: float = deck.call(x, z)
		k.tile(T.RUST).rod(Vector3(x, y - 0.3, z), Vector3(x, y + 11.5, z), 0.34, 0.22, 8, CREAM * 0.72, T.RUST)
		k.tile(T.STEEL).crate(Vector3(x, y + 8.2, z), Vector3(2.0, 0.14, 1.2), IRON)
		k.tile(T.RUST).rod(Vector3(x, y + 1.5, z - 0.4), Vector3(x + 1.0, y + 9.6, z - 9.0), 0.17, 0.11, 6, CREAM * 0.66, T.RUST)
		k.tile(T.STEEL).rod(Vector3(x, y + 11.3, z), Vector3(x + 1.0, y + 9.6, z - 9.0), 0.025, 0.025, 3, SlopeKit.grey(0.4))
		k.rod(Vector3(x + 1.0, y + 9.6, z - 9.0), Vector3(x + 1.0, y + 4.0, z - 9.0), 0.025, 0.025, 3, SlopeKit.grey(0.4))
		k.tile(T.RUST).crate(Vector3(x, y + 0.5, z + 1.6), Vector3(1.4, 1.0, 1.0), IRON * 0.9)
		k.tube([Vector3(x - 1.0, y + 0.65, z + 1.6), Vector3(x + 1.0, y + 0.65, z + 1.6)], [0.42], 8, IRON * 0.75, T.RUST)
		p.mound(x, z + 0.6, 1.3, 0.35, 1.0, 8)
		LiftLine._ladder(p.fine, Vector3(x + 0.35, y, z), Vector3(x + 0.25, y + 8.2, z), Vector3.BACK, 0.42, IRON, 0.5)
		view.solid(p.xf * Vector3(x, 0, z + 0.6), 1.0)
	# Cowl ventilators.
	for q: Array in [[-40.0, 9.4], [33.0, 9.6], [38.0, -9.8]]:
		var x := (line.call(q[0]) as float) + (q[1] as float)
		x = clear.call(x, q[0], 0.6)
		if absf(x) > B - 0.6:
			continue
		var y: float = deck.call(x, q[0])
		k.tile(T.PAINT).tube([Vector3(x, y - 0.2, q[0]), Vector3(x, y + 1.5, q[0]), Vector3(x, y + 1.95, (q[0] as float) - 0.12), Vector3(x, y + 2.1, (q[0] as float) - 0.55)], [0.30, 0.30, 0.42, 0.58], 8, CREAM * 0.75)
		p.mound(x, q[0], 0.35, 0.25, 0.7, 6)
		view.solid(p.xf * Vector3(x, 0, q[0]), 0.6)
	p.done()


## Her stern, with the drift that riders come up lying across most of it.
static func _stern(p: Prop, L: float, line: Callable) -> void:
	const B := Wreckwater.BEAM
	var gate: float = line.call(L)
	for i in 8:
		var x0 := lerpf(-B - 1.0, B + 1.0, i / 8.0)
		var x1 := lerpf(-B - 1.0, B + 1.0, (i + 1) / 8.0)
		if absf((x0 + x1) * 0.5 - gate) < 8.5:
			continue
		var bend := func(x: float) -> float: return L + 1.2 + 0.5 * (1.0 - pow(x / (B + 1.0), 2.0))
		var z0: float = bend.call(x0)
		var z1: float = bend.call(x1)
		var top := p.snow_y(clampf(x0, -B + 1.0, B - 1.0), L - 4.0) + 1.6
		_plate(p, Vector3(x0, top, z0), Vector3(x1, top, z1), Vector3(x1, p.snow_y(x1, z1) - 0.5, z1), Vector3(x0, p.snow_y(x0, z0) - 0.5, z0), BLACK, i * 3.3, 0.0)
		p.k.ridge(Vector3(x0, top, z0), Vector3(x1, top, z1), 0.14, 0.14, 2)
		_rail(p, Vector3(x0, top, z0), Vector3(x1, top, z1), 0.9, 0.12)
	var mid := Vector3(7.6, 0, L + 1.2 + 0.5 * (1.0 - pow(7.6 / (B + 1.0), 2.0)))
	mid.y = p.snow_y(7.0, L - 4.0) + 0.35
	var along := Vector3(1, 0, -1.0 * 7.6 / pow(B + 1.0, 2.0)).normalized()
	_name(p, Name.HALVARD, mid + Vector3(0.12, 0, 0.22), along, 5.6, 1.15)
	var staff := Vector3(9.8, mid.y + 1.1, L + 1.0)
	p.k.tile(T.STEEL).rod(staff, staff + Vector3(0, 4.2, 1.5), 0.05, 0.03, 5, SlopeKit.grey(0.7))
	p.k.tile(T.CLOTH).leaf(staff + Vector3(0, 4.1, 1.45), staff + Vector3(1.7, 3.7, 1.3), staff + Vector3(1.4, 2.7, 1.0), staff + Vector3(0, 3.0, 1.05), 3, 1, Color(1.1, 0.30, 0.26))


## The house amidships, over the piste side: cabins, the bridge with one wing out
## across the deck, funnel and mast. A light or two is still burning.
static func _house(p: Prop, view: CourseView, z0: float, z1: float, x0: float, line: Callable) -> void:
	var k := p.k
	var rng := p.rng
	var x1 := x0 + 5.7
	var y := p.snow_y(x0 + 3.0, z0) - 0.3       # level, though the deck is not
	var low := p.snow_y(x0 + 3.0, z1) - 0.4
	var floors := [[y + 3.0, z0, z1, x1], [y + 5.9, z0 - 3.0, z1 + 3.0, x1 - 0.5], [y + 8.7, z1 + 14.0, z1 + 5.0, x1 - 0.3]]
	var foot := low
	for i in 3:
		var top: float = floors[i][0]
		var a: float = floors[i][1]
		var b: float = floors[i][2]
		var x: float = floors[i][3]
		var col := CREAM * rng.randf_range(0.92, 1.0)
		var n := roundi((a - b) / 4.4)
		for j in n:
			var za := lerpf(a, b, float(j) / n)
			var zb := lerpf(a, b, float(j + 1) / n)
			_plate(p, Vector3(x, top, za), Vector3(x, top, zb), Vector3(x, foot, zb), Vector3(x, foot, za), col * rng.randf_range(0.92, 1.05), j * 4.4, 0.0, true)
			_plate(p, Vector3(x0, top, zb), Vector3(x0, top, za), Vector3(x0, foot, za), Vector3(x0, foot, zb), col * 0.95, j * 4.4, 0.0, true)
			var lit := (i * 5 + j * 3) % 11 == 4
			if i < 2:
				for t: float in [0.28, 0.72]:
					var z := lerpf(za, zb, t)
					var q := Vector3(x + 0.03, top - 1.2, z)
					k.tile(T.LIGHT if lit else T.GLASS, 0.4, 0.4, 0.6, 0.6).tube([q, q + Vector3(0.08, 0, 0)], [0.27], 7, WARM if lit else SlopeKit.grey(0.7), T.LIGHT if lit else T.GLASS)
					p.fine.tile(T.STEEL).tube([q - Vector3(0.02, 0, 0), q + Vector3(0.05, 0, 0)], [0.36], 7, CREAM * 0.55)
				if lit:
					LiftLine.halo(view, p.xf * Vector3(x + 0.4, top - 1.2, (za + zb) * 0.5), Color(0.34, 0.22, 0.09), 3.4)
		_plate(p, Vector3(x0, top, a), Vector3(x, top, a), Vector3(x, foot, a), Vector3(x0, foot, a), col * 0.9, 0.0, 0.0, true)
		_plate(p, Vector3(x, top, b), Vector3(x0, top, b), Vector3(x0, foot, b), Vector3(x, foot, b), col * 0.9, 0.0, 0.0, true)
		if i < 2:      # portholes and a door in either end of it
			for e: float in [-1.0, 1.0]:
				var z := (a if e > 0.0 else b) + 0.03 * e
				var y1 := top - 1.2
				while y1 > (foot if i else p.snow_y(3.0 + x0, z)) + 1.0:
					for j in 4:
						if j == 2 and i == 1:
							continue
						var q := Vector3(lerpf(x0, x, (j + 0.5) / 4.0), y1, z)
						var lamp := i == 1 and j == 1
						k.tile(T.LIGHT if lamp else T.GLASS, 0.4, 0.4, 0.6, 0.6).tube([q, q + Vector3(0, 0, 0.08 * e)], [0.27], 7, WARM if lamp else SlopeKit.grey(0.7), T.LIGHT if lamp else T.GLASS)
						p.fine.tile(T.STEEL).tube([q - Vector3(0, 0, 0.02 * e), q + Vector3(0, 0, 0.05 * e)], [0.36], 7, CREAM * 0.55)
					k.tile(T.RUST).bar(Vector3(x0, y1 + 1.2, z), Vector3(x, y1 + 1.2, z), 0.16, 0.16, CREAM * 0.5, Vector3.UP, 0, 4.8)
					y1 -= 2.9
				if i == 1:
					Trackside._door(k, p.fine, Vector3(lerpf(x0, x, 0.625), foot + 0.15, z), Vector3(e, 0, 0), Vector3(0, 0, e), 0.45, IRON * 1.6)
		k.tile(T.STEEL).crate(Vector3((x0 + x) * 0.5, top + 0.06, (a + b) * 0.5), Vector3(x - x0 + 0.9, 0.16, a - b + 0.9), CREAM * 0.62, Basis.IDENTITY, 4.8)
		k.blanket(Vector3(x0 - 0.3, top + 0.14, b - 0.3), Vector3(x - x0 + 0.6, 0, 0), Vector3(0, 0, a - b + 0.6), 0.34, 2, 5, 0.05)
		p.fine.icicles(Vector3(x + 0.42, top - 0.02, a), Vector3(x + 0.42, top - 0.02, b), int((a - b) * 1.1), 1.0)
		if i < 2:
			_rail(p, Vector3(x + 0.35, top + 0.14, a), Vector3(x + 0.35, top + 0.14, b), 0.95, 0.16)
		foot = top
	# The bridge: a band of windows all round its front, and the wing.
	var top: float = floors[2][0]
	var za: float = floors[2][1]
	var zb: float = floors[2][2]
	for j in 5:
		var z := lerpf(zb, za, (j + 0.5) / 5.0)
		Trackside.window(k, p.fine, Vector3(x1 - 0.27, top - 1.05, z), Vector3.FORWARD, Vector3.RIGHT, 0.62, 0.45, j == 1, CREAM * 0.6)
	for j in 4:
		var x := lerpf(x0, x1 - 0.3, (j + 0.5) / 4.0)
		Trackside.window(k, p.fine, Vector3(x, top - 1.05, zb - 0.03), Vector3.LEFT, Vector3.FORWARD, 0.62, 0.45, j == 2, CREAM * 0.6)
	var wing := 12.6
	var wy: float = floors[1][0] + 0.12
	k.tile(T.STEEL).crate(Vector3((x1 + wing) * 0.5, wy, zb + 2.4), Vector3(wing - x1 + 0.6, 0.20, 2.6), CREAM * 0.65, Basis.IDENTITY, 4.8)
	k.blanket(Vector3(x1, wy + 0.10, zb + 1.2), Vector3(wing - x1, 0, 0), Vector3(0, 0, 2.4), 0.26, 4, 1, 0.05)
	for z: float in [zb + 1.15, zb + 3.65]:
		_plate(p, Vector3(x1, wy + 1.1, z), Vector3(wing, wy + 1.1, z), Vector3(wing, wy, z), Vector3(x1, wy, z), CREAM * 0.95, 0.0, 0.0)
		k.tile(T.RUST).bar(Vector3(x1, wy - 3.0, z), Vector3(x1 + 4.2, wy - 0.1, z), 0.14, 0.18, CREAM * 0.5, Vector3.UP, 0, 4.8)
	p.fine.icicles(Vector3(x1, wy - 0.1, zb + 1.1), Vector3(wing, wy - 0.1, zb + 1.1), 20, 1.3)
	_lamp(p, Vector3(wing - 0.2, wy + 1.35, zb + 2.4), Color(0.32, 1.0, 0.52), 0.15, 3.6)
	# Funnel: raked, banded, streaked with soot.
	var f := Vector3(x0 + 2.7, floors[1][0], z0 - 9.0)
	k.tile(T.RUST).tube([f, f + Vector3(0, 3.1, 0.5), f + Vector3(0, 3.12, 0.5), f + Vector3(0, 4.3, 0.7), f + Vector3(0, 4.32, 0.7), f + Vector3(0, 5.6, 0.95)], [1.45, 1.40, 1.40, 1.36, 1.36, 1.34], 12, Color(1.0, 0.40, 0.30))
	k.tile(T.PAINT).tube([f + Vector3(0, 3.1, 0.5), f + Vector3(0, 4.3, 0.7)], [1.44, 1.40], 12, CREAM * 0.8)
	k.tile(T.RUST).tube([f + Vector3(0, 5.3, 0.9), f + Vector3(0, 5.7, 0.96)], [1.42, 1.42], 12, SlopeKit.grey(0.35), T.TREAD)
	k.ridge(f + Vector3(-0.9, 5.7, 0.5), f + Vector3(0.9, 5.7, 0.5), 0.7, 0.25, 3)
	# Mast over the bridge.
	var m := Vector3(x0 + 2.7, top, (za + zb) * 0.5)
	k.tile(T.RUST).rod(m, m + Vector3.UP * 7.0, 0.17, 0.10, 6, CREAM * 0.7)
	k.rod(m + Vector3(-2.2, 4.4, 0), m + Vector3(2.2, 4.4, 0), 0.07, 0.07, 5, CREAM * 0.7)
	k.tile(T.STEEL).crate(m + Vector3(0.2, 5.6, -0.3), Vector3(2.6, 0.28, 0.24), IRON, Basis(Vector3.UP, 0.6))
	for x: float in [-2.1, 2.1]:
		k.tile(T.STEEL).rod(m + Vector3(x, 4.4, 0), Vector3(m.x + x * 1.4, top + 0.2, m.z), 0.02, 0.02, 3, SlopeKit.grey(0.4))
	_lamp(p, m + Vector3.UP * 7.1, Color(1.0, 0.92, 0.70), 0.13, 3.0)
	var z := z0 - 1.6
	while z > z1:
		view.solid(p.xf * Vector3(x0 + 1.9, 0, z), 1.9)
		view.solid(p.xf * Vector3(x0 + 3.5, 0, z), 1.9)
		z -= 3.2


## The hole. Ribs stand out past the plating by all sorts of lengths; behind them
## are the ends of decks, pipes, and the dark. `way` is +1 for a hole that looks
## down the hill (-Z) and -1 for one that looks up it.
static func _torn(p: Prop, view: CourseView, z: Callable, half_top: float, half_low: float, top: Callable, low: Callable, way: float, deep := 1.6) -> void:
	var k := p.k
	var rng := p.rng
	var out := Vector3(0, 0, -way)
	const N := 14
	var tall := deep > 3.0
	# The dark inside, a way in, with a bulkhead across it.
	for i in N:
		var x0 := lerpf(-1.0, 1.0, float(i) / N) * way * half_top
		var x1 := lerpf(-1.0, 1.0, float(i + 1) / N) * way * half_top
		var back := -out * deep
		_plate(p, back + Vector3(x1, (top.call(x1) as float) - 0.3, z.call(x1)), back + Vector3(x0, (top.call(x0) as float) - 0.3, z.call(x0)), back + Vector3(x0, low.call(x0), z.call(x0)), back + Vector3(x1, low.call(x1), z.call(x1)), Color(0.46, 0.44, 0.45) if tall else Color(0.18, 0.19, 0.23), i * 1.7, 0.0, true)
	# Ends of the decks. The hold is open up the middle to where its hatch was.
	for d in (3 if tall else 1):
		var f: float = [0.26, 0.52, 0.80][d] if tall else 0.5
		for i in N:
			var x0 := lerpf(-half_top, half_top, float(i) / N)
			var x1 := lerpf(-half_top, half_top, float(i + 1) / N)
			if tall and d < 2 and absf(x0 + x1) * 0.5 < 4.2:
				continue
			var y0 := lerpf(top.call(x0), low.call(0.0), f)
			var y1 := lerpf(top.call(x1), low.call(0.0), f)
			var reach := rng.randf_range(-0.9, 1.9)
			var droop := maxf(reach, 0.0) * rng.randf_range(0.05, 0.5)
			var a := Vector3(x0, y0, z.call(x0))
			var b := Vector3(x1, y1, z.call(x1))
			k.tile(T.RUST).leaf(a - out * deep, b - out * deep, b + out * reach - Vector3.UP * droop, a + out * reach * 0.8 - Vector3.UP * droop * 0.7, 1, 2 if tall else 1, IRON * 1.7, 1.1)
			for q: float in ([0.25, 1.7, 3.2] if tall else [0.25]):
				k.bar(a - out * q - Vector3.UP * 0.15, b - out * q - Vector3.UP * 0.15, 0.14, 0.28, IRON * 1.15, Vector3.UP, 0, 4.8)
			if rng.randf() < 0.55:
				k.ridge(a - out * 0.5 + Vector3.UP * 0.03, b - out * 0.5 + Vector3.UP * 0.03, 0.5, 0.16, 2)
			if rng.randf() < 0.6:
				p.fine.icicles(a + out * reach * 0.8 - Vector3.UP * droop * 0.7, b + out * reach - Vector3.UP * droop, 4, 1.2)
	# Frames: a rib up either side, following the shell, and a beam across under the deck.
	for q: float in ([0.35, 1.9, 3.4] if tall else [0.3]):
		for side: float in [-1.0, 1.0]:
			var last := Vector3.INF
			for f: float in [0.0, 0.35, 0.62, 0.80, 0.92, 1.0]:
				var x := side * (half_top - 0.25) * sin(f * PI * 0.5) if tall else side * half_top * f
				var here := Vector3(x, (low.call(x) as float) + 0.15, z.call(x)) - out * q
				if last != Vector3.INF:
					k.tile(T.RUST).bar(last, here, 0.16, 0.36, IRON * rng.randf_range(1.3, 1.7), Vector3.BACK, 0, 4.8)
				last = here
			k.bar(last, Vector3(last.x, (top.call(last.x) as float) - 0.2, last.z), 0.16, 0.36, IRON * rng.randf_range(1.3, 1.7), Vector3.BACK, 0, 4.8)
			for x: float in ([4.2, 8.0] if tall else [3.5, 7.0, 10.0]):
				k.bar(Vector3(x * side, low.call(x * side), z.call(x * side)) - out * q, Vector3(x * side, (top.call(x * side) as float) - 0.2, z.call(x * side)) - out * q, 0.20, 0.20, IRON * 1.4, Vector3.BACK, 0, 4.8)
	# The plating's own torn edge, along the deck and round the shell.
	var kit := p.ground("hull")
	for i in N:
		var x0 := lerpf(-half_top, half_top, float(i) / N)
		var x1 := lerpf(-half_top, half_top, float(i + 1) / N)
		var a := Vector3(x0, top.call(x0) as float, z.call(x0))
		var b := Vector3(x1, top.call(x1) as float, z.call(x1))
		var at := rng.randf_range(0.1, 0.6)
		var reach := rng.randf_range(0.3, 2.4)
		_tongue(p, kit, a, b, at, at + rng.randf_range(0.15, 0.4), out * reach - Vector3.UP * reach * rng.randf_range(0.0, 0.5), IRON * 1.2)
	for side: float in [-1.0, 1.0]:
		var y0: float = top.call(side * half_top)
		var y1: float = low.call(side * half_top)
		for i in 5:
			var a := Vector3(side * lerpf(half_top, half_low, i / 5.0), lerpf(y0, y1, i / 5.0), z.call(side * half_top))
			var b := Vector3(side * lerpf(half_top, half_low, (i + 1) / 5.0), lerpf(y0, y1, (i + 1) / 5.0), z.call(side * half_top))
			var at := rng.randf_range(0.1, 0.5)
			var reach := rng.randf_range(0.4, 2.6)
			_tongue(p, kit, a, b, at, at + rng.randf_range(0.2, 0.5), out * reach + Vector3(side * reach * rng.randf_range(-0.25, 0.4), 0, 0), BLACK * 1.2 if i < 3 else BOOT)
	# Pipes, cut off short or hanging, and what is left of the cable runs.
	for i in (11 if tall else 6):
		var x := lerpf(-half_top * 0.85, half_top * 0.85, i / (10.0 if tall else 5.0)) + rng.randf_range(-0.6, 0.6)
		var under: float = [0.0, 0.26, 0.52][i % 3] if tall else 0.0
		var y := lerpf(top.call(x), low.call(0.0), under) - rng.randf_range(0.5, 1.0)
		if absf(x) < 4.4 and under > 0.0:
			continue
		var r := rng.randf_range(0.09, 0.26)
		var start := Vector3(x, y, z.call(x)) - out * deep
		var far := deep + rng.randf_range(-0.6, 0.9)
		k.tile(T.RUST).tube([start, start + out * far, start + out * (far + 0.5) - Vector3.UP * 0.25, start + out * (far + 0.7) - Vector3.UP * rng.randf_range(0.4, 1.8)], [r], 6, [IRON * 2.0, Color(0.7, 1.35, 1.25), Color(1.6, 0.55, 0.42)][i % 3], T.TREAD)
	if tall:      # the ladder down into the hold, and crates that shifted when she broke
		LiftLine._ladder(k, Vector3(-4.3, low.call(4.3), z.call(-4.3)) - out * 1.0, Vector3(-4.3, top.call(4.3), z.call(-4.3)) - out * 1.0, Vector3.RIGHT, 0.5, IRON * 1.2)
		for i in 7:
			var size := rng.randf_range(0.9, 1.7)
			var x := rng.randf_range(-3.4, 3.8)
			k.tile(T.PLANK).crate(Vector3(x, (low.call(x) as float) + size * 0.45, z.call(x)) - out * rng.randf_range(0.6, 3.4), Vector3(size, size * 0.8, size), WOOD * rng.randf_range(0.7, 1.0), Basis(Vector3.UP, rng.randf_range(0, 3)) * Basis(Vector3.BACK, rng.randf_range(-0.3, 0.3)))


## A tongue of plate bent out of the edge a-b, blunt at its end.
static func _tongue(p: Prop, kit: SlopeKit, a: Vector3, b: Vector3, t0: float, t1: float, reach: Vector3, col: Color) -> void:
	var c := a.lerp(b, t0) + reach
	var d := a.lerp(b, t1) + reach * 0.86
	for face in 2:
		var first := kit.verts.size()
		for q: Array in [[a, 0.05, 0.05], [b, 0.30, 0.05], [d, 0.22, 0.35], [c, 0.12, 0.35]]:
			kit.vert(p.xf * (q[0] as Vector3), col * p.tone * p.rng.randf_range(0.85, 1.05) * (1.0 if face == 0 else 0.6), Vector2(q[1], q[2]))
		if face == 0:
			kit.tri(first, first + 1, first + 2)
			kit.tri(first, first + 2, first + 3)
		else:
			kit.tri(first, first + 2, first + 1)
			kit.tri(first, first + 3, first + 2)


## The fore half: lying where the ice pushed it, the hole towards whoever comes
## down, her bow in the air sixty metres on.
static func fore_half(view: CourseView, course: Wreckwater, away: float, turn: float) -> void:
	var w := course.hull_way.rotated(turn)
	var o := course.hull_at + course.hull_way * (course.hull_long + away)
	var ground := view.field.height(o.x, o.y)
	# Down by the torn end, heeled over a little towards the piste.
	var flat := Basis(Vector3(-w.y, 0, w.x), Vector3.UP, Vector3(-w.x, 0, -w.y))
	var p := Prop.new(view, Transform3D(flat, Vector3(o.x, ground, o.y)), 1932)
	p.soil = 0.4
	var rng := p.rng
	const LONG := 62.0
	const HIGH := 14.5
	const SUNK := 1.6
	const B := 11.5
	var lean := Basis(Vector3.RIGHT, -0.10) * Basis(Vector3.BACK, 0.10)
	# A frame every so often: half breadth on deck and at the turn of the bilge, sheer.
	var breadth := func(t: float) -> Vector2:
		var fine := 1.0 - pow(clampf((t - 0.42) / 0.58, 0.0, 1.0), 2.0)
		return Vector2(B * sqrt(maxf(fine, 0.0)) + 0.25, B * maxf(fine * fine, 0.0) * 0.94 + 0.12)
	var at := func(t: float, side: float, h: float) -> Vector3:
		# h: 0 the keel, 1 the deck edge.
		var b: Vector2 = breadth.call(t)
		var sheer := HIGH + 3.4 * pow(t, 2.4)
		# Round in the bilge, and finer below than above towards the bow.
		var x := lerpf(b.y, b.x, smoothstep(0.1, 1.0, h)) * sqrt(1.0 - pow(1.0 - minf(h / 0.30, 1.0), 2.0))
		var rake := 5.5 * pow(t, 5.0) * h
		return lean * Vector3(x * side, h * sheer - SUNK, -t * LONG - rake)
	const BAYS := 13
	var hs := [0.0, 0.05, 0.14, 0.32, 0.35, 0.68, 1.0]
	for side: float in [-1.0, 1.0]:
		for i in BAYS:
			var t0 := float(i) / BAYS
			var t1 := float(i + 1) / BAYS
			for j in 6:
				var a: Vector3 = at.call(t0, side, hs[j + 1])
				var b: Vector3 = at.call(t1, side, hs[j + 1])
				var c: Vector3 = at.call(t1, side, hs[j])
				var d: Vector3 = at.call(t0, side, hs[j])
				var col: Color = ([BOOT * 0.8, BOOT * 0.9, BOOT, CREAM * 0.8, BLACK, BLACK][j] as Color) * rng.randf_range(0.88, 1.08)
				if side > 0.0:
					_plate(p, a, b, c, d, col, t0 * LONG, (1.0 - (hs[j + 1] as float)) * 15.0, i > 0)
				else:
					_plate(p, b, a, d, c, col, -t1 * LONG, (1.0 - (hs[j + 1] as float)) * 15.0, i > 0)
			# Deck, bulwark and the snow along them.
			var l: Vector3 = at.call(t0, side, 1.0)
			var r: Vector3 = at.call(t1, side, 1.0)
			var up := lean * Vector3.UP * (1.1 + 0.9 * smoothstep(0.7, 1.0, t0))
			if i > 0 and not (i == 4 and side > 0.0):
				if side > 0.0:
					_plate(p, l + up, r + up, r, l, BLACK, t0 * LONG, 1.0)
				else:
					_plate(p, r + up, l + up, l, r, BLACK, t0 * LONG, 1.0)
				p.k.ridge(l + up, r + up, 0.14, 0.16, 2)
			p.k.tile(T.RUST).bar(l, r, 0.34, 0.22, IRON * 0.8, Vector3.UP, 0, 4.8)
		for i in BAYS:      # anchors of ice at the foot
			var foot: Vector3 = at.call((i + 0.5) / BAYS, side, 0.14)
			var x := foot.x + side * 1.6
			p.k.stone(p.on_snow(x, foot.z, 0.2), Vector3(2.4, 1.1, 3.0) * rng.randf_range(0.6, 1.15), 5, 0.9, T.ICE, Color(0.95, 1.12, 1.25))
	# Deck of snow, from side to side.
	p.k.tile(T.SNOW)
	for i in BAYS:
		var a: Vector3 = at.call(float(i) / BAYS, -1.0, 1.0)
		var b: Vector3 = at.call(float(i) / BAYS, 1.0, 1.0)
		var c: Vector3 = at.call(float(i + 1) / BAYS, 1.0, 1.0)
		var d: Vector3 = at.call(float(i + 1) / BAYS, -1.0, 1.0)
		p.k.leaf(a, b, c, d, 3, 1, SlopeKit.grey(0.95))
	# The hole, looking back up the hill.
	var top := func(x: float) -> float: return (lean * Vector3(x, HIGH - SUNK, 0)).y
	var low := func(x: float) -> float:
		var bilge := 0.30 * HIGH * (1.0 - sqrt(maxf(1.0 - pow(minf(absf(x) / B, 1.0), 2.0), 0.0)))
		return (lean * Vector3(x, bilge - SUNK, 0)).y
	_torn(p, view, func(_x: float) -> float: return 0.0, B, B * 0.98, top, low, -1.0, 4.6)
	# Somebody has been living in there.
	var fire := Vector3(-1.2, (low.call(0.0) as float) + 2.4, -1.4)
	_lamp(p, fire, Color(1.0, 0.66, 0.28), 0.22, 7.0)
	_lamp(p, Vector3(6.4, lerpf(top.call(6.4), low.call(0.0), 0.26) + 1.5, -1.6), Color(1.0, 0.72, 0.36), 0.14, 3.6)
	# Foremast, windlass, anchors in their hawse pipes, the name on both bows.
	var m := lean * Vector3(0, HIGH - SUNK + 0.4, -LONG * 0.48)
	p.k.tile(T.RUST).rod(m, m + lean * Vector3.UP * 12.0, 0.38, 0.20, 8, CREAM * 0.72, T.RUST)
	for x: float in [-1.0, 1.0]:
		p.k.rod(m + lean * Vector3(0, 1.4, 0), m + lean * Vector3(6.2 * x, 9.8, 6.0), 0.18, 0.12, 6, CREAM * 0.66, T.RUST)
		p.k.tile(T.STEEL).rod(m + lean * Vector3(0, 11.8, 0), m + lean * Vector3(6.2 * x, 9.8, 6.0), 0.03, 0.03, 3, SlopeKit.grey(0.4))
		p.k.rod(m + lean * Vector3(0, 11.5, 0), at.call(0.60, x, 1.0), 0.03, 0.03, 3, SlopeKit.grey(0.4))
		p.k.tile(T.RUST)
		var hawse: Vector3 = at.call(0.86, x, 0.80)
		var off := lean * Vector3(x * 0.35, -0.2, -0.3)
		p.k.bar(hawse + off, hawse + off + lean * Vector3(x * 0.3, -2.2, 0.2), 0.34, 0.30, IRON, Vector3.BACK)
		p.k.bar(hawse + off + lean * Vector3(x * 0.3, -2.3, -0.9), hawse + off + lean * Vector3(x * 0.3, -2.3, 1.1), 0.40, 0.40, IRON * 0.9)
		var na: Vector3 = at.call(0.74, x, 0.86)
		var nb: Vector3 = at.call(0.90, x, 0.86)
		var nu := ((at.call(0.82, x, 0.95) as Vector3) - (at.call(0.82, x, 0.77) as Vector3)).normalized()
		var right := (nb - na).normalized() * x
		_name(p, Name.HALVARD, (na + nb) * 0.5 + Vector3(x * 0.15, 0, 0), right, na.distance_to(nb), 1.7, nu)
	p.k.tile(T.RUST).crate(lean * Vector3(0, HIGH - SUNK + 1.4, -LONG * 0.80), Vector3(3.0, 1.4, 1.6), IRON, lean)
	_lamp(p, m + lean * Vector3.UP * 12.2, Color(1.0, 0.30, 0.20), 0.14, 3.2)
	p.skirt(0, -LONG * 0.36, B + 1.4, LONG * 0.36, 1.0, 3.0, 0.7)
	p.done()
	for i in 22:
		var t := (i + 0.3) / 22.0
		var b: Vector2 = breadth.call(t)
		var r := clampf(b.x * 0.55, 1.4, 5.2)
		for side: float in [-1.0, 1.0]:
			view.solid(p.xf * Vector3((b.x + 1.0 - r) * side, 0, -t * LONG - 0.4), r)
		view.solid(p.xf * Vector3(0, 0, -t * LONG - 0.4), r)
