class_name Hut
extends Node3D
## The riders' hut at the top of the mountain, where every choice is made. One
## room: hearth and notice board on the back wall, a big window on the left, the
## board rack on the right, the door behind.
## The room is 9 m by 7 m. +X is right and -Z is the back wall.

const HALF := Vector2(4.5, 3.5)
const EAVES := 2.7
const RIDGE := 4.3
const ROW := 0.30                                    ## Height of one log.
const WINDOW := Rect2(-1.45, 0.90, 3.30, 1.50)       ## Along the wall, up, on the left wall.
const DOOR := Rect2(-0.5, 0.0, 1.0, 2.1)             ## On the front wall.
const RACK_X := 4.18
const RACK_Z := -0.3
const NOTICE := Vector3(2.95, 1.62, -3.30)
const TIES: Array[float] = [-2.7, 0.7, 3.4]          ## Beams from the front wall to the back.
const DARK := Color(0.45, 0.42, 0.42)

var cards: Array[Node3D] = []       ## One notice for each mode.
var door := Node3D.new()
var _mats: Array[ShaderMaterial] = []      # Everything the room lighting dims.
var _glows: Array[ShaderMaterial] = []
var _panes: Array[ShaderMaterial] = []
var _by_tex := {}
var _shadows: Array[Array] = []            # [box, reach, depth, "w" and or "f"]: see _shade.
var _kits := {}
var _view := ""
var _slide := 1.0


func _init() -> void:
	HutPaint.prepare()
	_shade()
	_shell()
	_hearth()
	_window()
	_notices()
	_rack()
	_doorway()
	_clutter()
	for key: String in _kits:
		_mesh(_kits[key], _mat(key))


# --- Life -------------------------------------------------------------------

## `level` dims the room. Call every frame.
func live(level: float, dt: float, now: float) -> void:
	var f := 0.90 + 0.10 * sin(now * 9.0) * sin(now * 5.3 + 1.0) + 0.07 * sin(now * 17.0 + sin(now * 3.1) * 2.0)
	for m in _mats:
		m.set_shader_parameter("flicker", f)
		m.set_shader_parameter("level", level)
	for m in _glows:
		m.set_shader_parameter("level", level)
	(_glows[0] as ShaderMaterial).set_shader_parameter("flicker", f * f)
	_slide = move_toward(_slide, 1.0, dt * 3.2)
	for m in _panes:
		m.set_shader_parameter("change", ease(_slide, 0.4))
		m.set_shader_parameter("bright", lerpf(0.45, 1.0, level))


## Puts a course outside the window. `side` is where it slides in from.
func show_course(name: String, side := 1.0) -> void:
	if name == _view:
		return
	var tex: Texture2D = load("res://art/views/%s.png" % name)
	for m in _panes:
		m.set_shader_parameter("was", m.get_shader_parameter("now") if _view != "" else tex)
		m.set_shader_parameter("now", tex)
		m.set_shader_parameter("side", side)
	_slide = 0.0 if _view != "" else 1.0
	_view = name


## A material lit by the room. `own` ones can be brightened alone.
func own_mat(tex: Texture2D) -> ShaderMaterial:
	var m := Materials.shader_tex("hut", tex)
	_mats.append(m)
	return m


func adopt(m: ShaderMaterial) -> void:
	_mats.append(m)


func drop_mat(m: ShaderMaterial) -> void:
	_mats.erase(m)


## A soft shadow on the floor.
func blob(at: Vector3, size: Vector2, turn := 0.0) -> MeshInstance3D:
	var k := MeshKit.new()
	k.sheet(Vector3(-size.x * 0.5, 0, -size.y * 0.5), Vector3(size.x, 0, 0), Vector3(0, 0, size.y), 1, 1, Color.WHITE)
	var m := _mesh(k, Materials.shader("blob"))
	m.position = at + Vector3.UP * 0.012
	m.rotation.y = turn
	return m


# --- Building ---------------------------------------------------------------

func _mat(key: String) -> ShaderMaterial:
	if not _by_tex.has(key):
		_by_tex[key] = own_mat(HutPaint.get_tex(key))
	return _by_tex[key]


## The room's geometry, gathered by texture so it draws in a dozen calls.
func _kit(key: String) -> HutKit:
	if not _kits.has(key):
		var k := HutKit.new(hash(key))
		k.span = HutPaint.SPAN.get(key.rstrip("0123456789"), Vector2.ONE)
		_kits[key] = k
	return _kits[key]


func _mesh(k: MeshKit, m: Material, parent: Node3D = self) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = k.build(true)
	out.material_override = m
	parent.add_child(out)
	return out


func _glow(at: Vector3, size: float, tint: Vector3, face := true) -> void:
	var k := MeshKit.new()
	k.sheet(Vector3(-size, size, 0), Vector3(size * 2.0, 0, 0), Vector3(0, -size * 2.0, 0), 1, 1, Color.WHITE)
	var m := Materials.shader("glow")
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("face_eye", face)
	_glows.append(m)
	var i := _mesh(k, m)
	i.position = at
	if not face:
		i.rotation.x = -PI * 0.5


# --- Shade ------------------------------------------------------------------

## Everything that throws shade on the logs or the boards: a box, how far its
## shade reaches from it and how dark it is right beside it.
func _shade() -> void:
	var h := HALF
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_shadows.append([AABB(Vector3(h.x * x, 0, h.y * z), Vector3(0, 4, 0)), 0.60, 0.50, "wf"])
	_shadows.append([AABB(Vector3(-h.x, -0.1, -h.y), Vector3(h.x * 2.0, 0.1, h.y * 2.0)), 0.42, 0.45, "w"])     # grime off the floor
	for z: float in [-1.0, 1.0]:
		_shadows.append([AABB(Vector3(-h.x, 2.72, h.y * z), Vector3(h.x * 2.0, 0.2, 0)), 0.40, 0.50, "w"])       # under the eaves
		_shadows.append([AABB(Vector3(-h.x, 0, h.y * z), Vector3(h.x * 2.0, 0.2, 0)), 0.55, 0.50, "f"])
	for x: float in [-1.0, 1.0]:
		_shadows.append([AABB(Vector3(h.x * x, 0, -h.y), Vector3(0, 0.2, h.y * 2.0)), 0.55, 0.50, "f"])
	for x: float in TIES:
		for z: float in [-1.0, 1.0]:
			_shadows.append([AABB(Vector3(x - 0.1, 2.5, h.y * z), Vector3(0.2, 0.3, 0)), 0.30, 0.45, "w"])
	# The chimney, firewood and notice board on the back wall.
	_shadows.append([AABB(Vector3(-1.80, 0, -3.5), Vector3(2.40, 1.64, 0.7)), 0.45, 0.60, "wf"])
	_shadows.append([AABB(Vector3(-1.40, 1.6, -3.5), Vector3(1.60, 1.5, 0.5)), 0.40, 0.55, "w"])
	_shadows.append([AABB(Vector3(-3.70, 0, -3.5), Vector3(1.45, 1.05, 0.6)), 0.35, 0.60, "wf"])
	_shadows.append([AABB(Vector3(1.92, 0.74, -3.5), Vector3(2.06, 1.66, 0.2)), 0.28, 0.50, "w"])
	# The window and its curtains, the bench, the rack, the door.
	_shadows.append([AABB(Vector3(-4.5, 0.80, -1.95), Vector3(0.1, 1.70, 3.5)), 0.22, 0.45, "w"])
	_shadows.append([AABB(Vector3(-4.5, 0, -1.2), Vector3(0.7, 0.40, 2.7)), 0.30, 0.45, "wf"])
	_shadows.append([AABB(Vector3(4.3, 0.1, RACK_Z - 1.75), Vector3(0.2, 1.65, 3.5)), 0.35, 0.35, "wf"])
	_shadows.append([AABB(Vector3(-0.68, 0, 3.4), Vector3(1.36, 2.28, 0.1)), 0.25, 0.45, "w"])


## The ones that reach into a box, for the walls or the floor.
func _shadows_on(what: String, box: AABB) -> Array[Array]:
	return _shadows.filter(func(q: Array) -> bool: return what in (q[3] as String) and (q[0] as AABB).grow(q[1]).intersects(box))


## How much light is left at `p`.
static func _dim(p: Vector3, near: Array[Array]) -> float:
	var left := 1.0
	for q in near:
		var box: AABB = q[0]
		left *= 1.0 - q[2] * (1.0 - smoothstep(0.0, q[1], (p - p.clamp(box.position, box.end)).length()))
	return left


## Where something long needs vertices, from 0 to 1: at the ends, wherever a
## shadow starts or stops, and often enough in between for the lamplight.
static func _cuts(from: Vector3, run: Vector3, near: Array[Array], step := 0.8) -> PackedFloat32Array:
	var long := run.length()
	var d := run / long
	var marks: Array[float] = [long]
	for q in near:
		var a := ((q[0] as AABB).position - from).dot(d)
		var b := ((q[0] as AABB).end - from).dot(d)
		marks.append_array([minf(a, b) - q[1], minf(a, b), maxf(a, b), maxf(a, b) + q[1]])
	marks.sort()
	var out := PackedFloat32Array([0.0])
	for m in marks:
		var last := out[-1] * long
		if m > long or m < 0.12 or m - last < 0.12 and m < long:
			continue
		if m == long and m - last < 0.12 and out.size() > 1:
			out[-1] = 1.0
			continue
		var n := maxi(ceili((m - last) / step), 1)
		for i in range(1, n + 1):
			out.append((last + (m - last) * i / n) / long)
	return out


# --- Walls ------------------------------------------------------------------

## Logs stacked up a wall. `mid` is the foot of the wall's middle and `n` faces
## the room; `along` is measured to the right, seen from inside. Rows start at
## `low`: half a log higher on the side walls than on the others, so that at the
## corners each log lies in the notch between two of its neighbours'.
func _wall(mid: Vector3, n: Vector3, half: float, holes: Array[Rect2], low: float, gable := false) -> void:
	var along := Vector3.UP.cross(n)
	var chink := _kit("chink")
	var dice := RandomNumberGenerator.new()
	dice.seed = 40 + int(n.x * 3.0 + n.z * 7.0)
	var kind := dice.randi_range(0, 4)
	var y := low
	while y < (RIDGE if gable else EAVES + 0.01):
		var reach := half
		if y > EAVES + ROW * 0.5:
			reach = half * (RIDGE - y + ROW * 0.5) / (RIDGE - EAVES)     # the roof hides what sticks out
		# Openings take out the logs level with them, and halve those along the edge.
		var runs: Array[Array] = [[-reach, reach, 0, 4]]
		var gaps: Array[Vector2] = [Vector2(-reach, reach)]
		for h in holes:
			if y + ROW * 0.45 > h.position.y and y - ROW * 0.45 < h.end.y:
				runs = [[-reach, h.position.x, 0, 4], [h.end.x, reach, 0, 4]]
				if absf(y - h.end.y) < 0.02:
					runs.append([h.position.x - 0.05, h.end.x + 0.05, 0, 2])
			var seam := y + ROW * 0.5
			if seam > h.position.y + 0.02 and seam < h.end.y - 0.02:
				gaps = [Vector2(-reach, h.position.x), Vector2(h.end.x, reach)]
		for q in runs:
			# No tree is nine metres long and straight: two of them, joined.
			var parts: Array[Vector2] = [Vector2(q[0], q[1])]
			if q[1] - q[0] > 4.8:
				var join: float = lerpf(q[0], q[1], dice.randf_range(0.34, 0.66))
				parts = [Vector2(q[0], join + 0.03), Vector2(join - 0.03, q[1])]    # overlapping, so no light shows through
			for part in parts:
				kind = (kind + dice.randi_range(1, 4)) % 5       # never the same as the last
				_log(mid + along * part.x + Vector3.UP * y, along * (part.y - part.x), n, kind, dice, q[2], q[3], part.x > q[0], part.y < q[1])
		for g in gaps:
			var at := mid + along * g.x + Vector3.UP * (y + ROW * 0.5 + 0.034) + n * 0.046
			var near := _shadows_on("w", AABB(at, Vector3.ZERO).expand(at + along * (g.y - g.x)))
			var tone := dice.randf_range(0.80, 1.0)
			chink.board(at, along * (g.y - g.x), Vector3.DOWN * 0.068, _cuts(at, along * (g.y - g.x), near, 1.2),
				Rect2(dice.randf(), 0, (g.y - g.x) / chink.span.x, 1), func(p: Vector3) -> Color: return Color.WHITE * tone * _dim(p, near) * (0.62 if p.y > at.y - 0.03 else 1.05))
		y += ROW


func _log(from: Vector3, run: Vector3, n: Vector3, kind: int, dice: RandomNumberGenerator, lo: int, hi: int, sawn_a: bool, sawn_b: bool) -> void:
	var k := _kit("log%d" % kind)
	var long := run.length()
	var r0 := ROW * 0.5 * dice.randf_range(0.93, 1.03)
	var r1 := ROW * 0.5 * dice.randf_range(0.93, 1.03)
	from += n * dice.randf_range(-0.008, 0.006)
	var near := _shadows_on("w", AABB(from, Vector3.ZERO).expand(from + run).grow(0.13))
	# Some honey, some straw, some gone grey.
	var tone: Color = [Color(1.0, 0.98, 0.94), Color(1.08, 1.04, 0.98), Color(0.92, 0.88, 0.84), Color(0.97, 1.0, 1.0), Color(1.04, 0.95, 0.86)][dice.randi_range(0, 4)]
	tone *= dice.randf_range(0.90, 1.06)
	var uv := Rect2(dice.randf(), 0, long / k.span.x, 1)
	if dice.randf() < 0.5:
		uv = Rect2(uv.position.x, 1, uv.size.x, -1)
	if dice.randf() < 0.5:
		uv.size.x *= -1.0
	# Dark where two of them are joined.
	if sawn_a:
		near.append([AABB(from, Vector3.ZERO).grow(0.02), 0.13, 0.62])
	if sawn_b:
		near.append([AABB(from + run, Vector3.ZERO).grow(0.02), 0.13, 0.62])
	k.trunk(from, run, n, r0, r1, dice.randf_range(-0.004, 0.010) * minf(long / 3.0, 1.0), _cuts(from, run, near), uv,
		func(p: Vector3) -> Color: return tone * _dim(p, near), lo, hi)


## A squared timber between two points.
func _timber(a: Vector3, b: Vector3, thick: Vector2, key := "beam", col := Color.WHITE) -> void:
	var k := _kit(key)
	var run := b - a
	var z := run.normalized()
	var up := Vector3.UP if absf(z.y) < 0.9 else Vector3.RIGHT
	var x := up.cross(z).normalized()
	up = z.cross(x)
	var segs := maxi(ceili(run.length() / 0.7), 1)
	for q: Array in [[x, up, thick.x, thick.y], [-x, -up, thick.x, thick.y], [up, -x, thick.y, thick.x], [-up, x, thick.y, thick.x]]:
		# Side facing q[0], q[1] across it.
		var n: Vector3 = q[0]
		var v: Vector3 = q[1] * float(q[3]) * 0.5
		var o := a + n * float(q[2]) * 0.5
		k.sheet(o + v, run, -v * 2.0, segs, 1, col, Vector2(run.length() / 1.2, 0.5)) if n.cross(q[1]).dot(z) < 0.0 else k.sheet(o - v, run, v * 2.0, segs, 1, col, Vector2(run.length() / 1.2, 0.5))
	for e: float in [0.0, 1.0]:
		var c := a + run * e
		var s := -1.0 if e == 0.0 else 1.0
		k.face(c - x * thick.x * 0.5 * s + up * thick.y * 0.5, c + x * thick.x * 0.5 * s + up * thick.y * 0.5,
			c + x * thick.x * 0.5 * s - up * thick.y * 0.5, c - x * thick.x * 0.5 * s - up * thick.y * 0.5, col)


func _shell() -> void:
	_kit("plank").sheet(Vector3(-HALF.x, 0, -HALF.y), Vector3(HALF.x * 2.0, 0, 0), Vector3(0, 0, HALF.y * 2.0), 18, 14, Color(0.95, 0.92, 0.90), Vector2(5, 7))
	_wall(Vector3(0, 0, -HALF.y), Vector3.BACK, HALF.x, [], 0.0)
	_wall(Vector3(0, 0, HALF.y), Vector3.FORWARD, HALF.x, [DOOR], 0.0)
	_wall(Vector3(-HALF.x, 0, 0), Vector3.RIGHT, HALF.y, [WINDOW], ROW * 0.5, true)
	_wall(Vector3(HALF.x, 0, 0), Vector3.LEFT, HALF.y, [], ROW * 0.5, true)
	# Roof boards from the ridge down to each eave, with rafters under them.
	for s: float in [-1.0, 1.0]:
		var slope := Vector3(0, EAVES - RIDGE, HALF.y * s)
		_kit("plank").sheet(Vector3(HALF.x * s, RIDGE, 0), Vector3(HALF.x * -2.0 * s, 0, 0), slope, 12, 4, Color(0.80, 0.72, 0.68), Vector2(4, 3))
		for i in 7:
			var x := -4.2 + i * 1.4
			_timber(Vector3(x, RIDGE - 0.08, 0.0), Vector3(x, EAVES - 0.08, HALF.y * s), Vector2(0.11, 0.15), "beam", Color(0.8, 0.76, 0.74))
	_timber(Vector3(-HALF.x, RIDGE - 0.12, 0), Vector3(HALF.x, RIDGE - 0.12, 0), Vector2(0.2, 0.24))
	for x in TIES:
		_timber(Vector3(x, EAVES - 0.06, -HALF.y), Vector3(x, EAVES - 0.06, HALF.y), Vector2(0.20, 0.24))


## Stone chimney breast, fire, mantel and what stands on it.
func _hearth() -> void:
	var k := _kit("stone")
	var c := Vector3(-0.6, 0, -HALF.y)
	var front := 0.72
	var gap := 0.58       # half width of the opening
	var tall := 0.98
	var w := 1.15
	var white := Color.WHITE
	var tile := 0.75      # turns of the texture per metre
	for s: float in [-1.0, 1.0]:
		# Pillars either side of the opening, and their outer and inner cheeks.
		var x0 := gap if s > 0.0 else -w
		k.sheet(c + Vector3(x0, tall, front), Vector3(w - gap, 0, 0), Vector3(0, -tall, 0), 2, 3, white, Vector2(w - gap, tall) * tile)
		var out := c + Vector3(w * s, 1.5, front if s > 0.0 else 0.1)
		k.sheet(out, Vector3(0, 0, -(front - 0.1) * s), Vector3(0, -1.5, 0), 2, 4, white, Vector2(0.6, 1.5) * tile)
		var inn := c + Vector3(gap * s, tall, 0.12 if s > 0.0 else front)
		k.sheet(inn, Vector3(0, 0, (front - 0.12) * s), Vector3(0, -tall, 0), 2, 2, DARK, Vector2(0.6, tall) * tile)
	k.sheet(c + Vector3(-w, 1.5, front), Vector3(w * 2.0, 0, 0), Vector3(0, tall - 1.5, 0), 6, 1, white, Vector2(w * 2.0, 1.5 - tall) * tile)
	k.sheet(c + Vector3(-gap, tall, 0.12), Vector3(gap * 2.0, 0, 0), Vector3(0, -tall, 0), 3, 2, Color(0.30, 0.24, 0.22), Vector2(1.16, tall) * tile)
	k.sheet(c + Vector3(-gap, tall, front), Vector3(gap * 2.0, 0, 0), Vector3(0, 0, -front), 2, 1, Color(0.16, 0.12, 0.11), Vector2(1, 1))
	# The chimney narrows above the mantel.
	var top := RIDGE - 0.4
	var a0 := c + Vector3(-0.92, 1.5, 0.56)
	k.sheet(a0 + Vector3(0.14, top - 1.5, 0), Vector3(1.56, 0, 0), Vector3(0, 1.5 - top, 0), 4, 6, white, Vector2(1.6, 2.4) * tile)
	for s: float in [-1.0, 1.0]:
		k.sheet(c + Vector3(0.78 * s, top, 0.56 if s > 0.0 else 0.0), Vector3(0, 0, -0.56 * s), Vector3(0, 1.5 - top, 0), 1, 6, white, Vector2(0.6, 2.4) * tile)
	# Hearth stone, mantel and its brackets.
	var slab := _kit("slab")
	slab.sheet(c + Vector3(-1.35, 0.16, 0.12), Vector3(2.7, 0, 0), Vector3(0, 0, 1.13), 6, 3, white, Vector2(2.2, 1.0))
	slab.sheet(c + Vector3(-1.35, 0.16, 1.25), Vector3(2.7, 0, 0), Vector3(0, -0.16, 0), 6, 1, white, Vector2(2.2, 0.15))
	for s: float in [-1.0, 1.0]:
		slab.sheet(c + Vector3(1.35 * s, 0.16, 1.25 if s > 0.0 else 0.12), Vector3(0, 0, -1.13 * s), Vector3(0, -0.16, 0), 2, 1, white, Vector2(1.0, 0.15))
	_timber(c + Vector3(-1.38, 1.56, 0.50), c + Vector3(1.38, 1.56, 0.50), Vector2(0.60, 0.16), "beam", Color(1.25, 1.15, 1.05))
	# Fire: split logs on the coals, crossed flame cards, a shine on the stone.
	for q: Array in [[-0.32, 0.24, 0.30, 0.34, 0.24, 0.50], [-0.30, 0.24, 0.55, 0.32, 0.26, 0.32], [-0.22, 0.36, 0.40, 0.26, 0.34, 0.46]]:
		_timber(c + Vector3(q[0], q[1], q[2]), c + Vector3(q[3], q[4], q[5]), Vector2(0.11, 0.11), "beam", Color(0.55, 0.35, 0.28))
	for i in 3:
		var m := Materials.shader("fire")
		m.set_shader_parameter("shift", i * 3.7)
		var f := MeshKit.new()
		var wide := 0.98 - i * 0.12
		f.sheet(Vector3(-wide * 0.5, 0.82 - i * 0.07, 0), Vector3(wide, 0, 0), Vector3(0, -0.82 + i * 0.07, 0), 1, 1, white)
		var card := _mesh(f, m)
		card.position = c + Vector3(0.0, 0.17, 0.34 + i * 0.13)
		card.rotation.y = [0.25, -0.3, 0.0][i]
	_glow(c + Vector3(0, 0.55, 0.66), 1.25, Vector3(0.62, 0.24, 0.05))
	_glow(c + Vector3(0, 0.175, 1.0), 1.5, Vector3(0.34, 0.13, 0.03), false)
	# On the mantel: mugs, a cup won long ago, a clock and a photograph.
	var y := 1.64
	_mug(c + Vector3(-1.10, y, 0.60), Color(0.72, 0.12, 0.10), 0.4)
	_mug(c + Vector3(-0.92, y, 0.66), Color(0.08, 0.20, 0.50), 2.4)
	var cup := _kit("plain")
	var gold := Color(1.05, 0.74, 0.22)
	cup.loft([[c + Vector3(0.95, y + 0.30, 0.62), 0.085, 0.085, gold], [c + Vector3(0.95, y + 0.20, 0.62), 0.075, 0.075, gold],
		[c + Vector3(0.95, y + 0.13, 0.62), 0.02, 0.02, gold.darkened(0.3)], [c + Vector3(0.95, y + 0.06, 0.62), 0.02, 0.02, gold],
		[c + Vector3(0.95, y + 0.05, 0.62), 0.06, 0.06, Color(0.2, 0.14, 0.12)], [c + Vector3(0.95, y, 0.62), 0.065, 0.065, Color(0.2, 0.14, 0.12)]], 7)
	for s: float in [-1.0, 1.0]:
		cup.box(c + Vector3(0.95 + 0.105 * s, y + 0.23, 0.62), Vector3(0.03, 0.09, 0.02), gold)
	_picture(c + Vector3(0.45, y + 0.13, 0.62), Vector2(0.30, 0.24), Vector3(0, 0.12, 0), 0.18)
	# Old wooden skis crossed on the chimney.
	for s: float in [-1.0, 1.0]:
		var lean := Vector3(0.40 * s, 1.0, 0).normalized()
		var foot := c + Vector3(-0.30 * s, 1.95, 0.60 + 0.02 * s)
		_timber(foot, foot + lean * 1.45, Vector2(0.025, 0.095), "plain", Color(0.68, 0.16, 0.10))
		_timber(foot + lean * 1.45, foot + lean * 1.60 + Vector3(0, 0, 0.07), Vector2(0.02, 0.08), "plain", Color(0.68, 0.16, 0.10))
		_timber(foot + lean * 0.62, foot + lean * 0.80, Vector2(0.06, 0.10), "plain", Color(0.14, 0.12, 0.12))
	# Firewood stacked to the left.
	var ends := _kit("end")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for row in 6:
		for i in 7 - row % 2:
			var r := rng.randf_range(0.082, 0.098)
			var at := Vector3(-3.55 + i * 0.19 + (row % 2) * 0.095, 0.10 + row * 0.165, -2.78 + rng.randf_range(-0.05, 0.05))
			_round(ends, _kit("log2"), at, r, 0.6)


## A short log lying front to back, sawn end towards the room.
func _round(ends: MeshKit, bark: MeshKit, at: Vector3, r: float, deep: float) -> void:
	var hub := ends.vert(at, Color.WHITE, Vector2(0.5, 0.5))
	for i in 7:
		var a := TAU * i / 6.0
		var d := Vector3(cos(a), sin(a), 0)
		ends.vert(at + d * r, Color(0.85, 0.82, 0.80), Vector2(0.5 + d.x * 0.46, 0.5 - d.y * 0.46))
		if i:
			ends.tri(hub, hub + i + 1, hub + i)
	for i in 3:
		var a := TAU * (i - 0.0) / 6.0
		var b := TAU * (i + 1.0) / 6.0
		var p := at + Vector3(cos(a), sin(a), 0) * r
		var q := at + Vector3(cos(b), sin(b), 0) * r
		bark.face(q + Vector3(0, 0, -deep), p + Vector3(0, 0, -deep), p, q, Color(0.55, 0.50, 0.48))


func _mug(at: Vector3, col: Color, turn: float) -> void:
	var k := _kit("plain")
	k.loft([[at + Vector3(0, 0.10, 0), 0.042, 0.042, col], [at, 0.038, 0.038, col.darkened(0.2)]], 7, false, false)
	k.loft([[at + Vector3(0, 0.088, 0), 0.040, 0.040, Color(0.22, 0.11, 0.06)], [at + Vector3(0, 0.08, 0), 0.04, 0.04, Color(0.22, 0.11, 0.06)]], 7, true, false)
	k.box(at + Vector3(cos(turn), 0, sin(turn)) * 0.058 + Vector3(0, 0.052, 0), Vector3(0.014, 0.055, 0.030), col, Basis(Vector3.UP, -turn))


func _picture(at: Vector3, size: Vector2, tilt: Vector3, thick := 0.0) -> void:
	var b := Basis.from_euler(tilt)
	var k := _kit("beam")
	k.box(at, Vector3(size.x, size.y, 0.03), Color(1.3, 1.2, 1.1), b)
	var o := at + b * Vector3(-size.x * 0.5 + 0.03, size.y * 0.5 - 0.03, 0.02)
	_kit("mail").sheet(o, b * Vector3(size.x - 0.06, 0, 0), b * Vector3(0, 0.06 - size.y, 0), 1, 1, Color.WHITE)
	if thick > 0.0:
		k.box(at + b * Vector3(0, 0, -thick * 0.4), Vector3(0.04, size.y * 0.8, 0.02), Color.WHITE, b * Basis(Vector3.RIGHT, 0.4))


func _window() -> void:
	var x := -HALF.x + 0.02
	var z0 := -WINDOW.position.x     # `along` runs towards -Z on this wall
	var z1 := -WINDOW.end.x
	var y0 := WINDOW.position.y
	var y1 := WINDOW.end.y
	var mid := Vector3(-HALF.x, (y0 + y1) * 0.5, (z0 + z1) * 0.5)
	var wide := (z0 - z1) / 3.0
	for i in 3:
		var k := MeshKit.new()
		k.sheet(Vector3(x - 0.12, y1, z0 - wide * i), Vector3(0, 0, -wide), Vector3(0, y0 - y1, 0), 1, 1, Color.WHITE)
		_panes.append(_pane(mid, Vector3.FORWARD, Vector2(4.7, 2.64)))
		_mesh(k, _panes[-1])
	var trim := Color(1.55, 1.58, 1.50)
	for y: float in [y0 - 0.02, y1 + 0.04]:
		_timber(Vector3(x + 0.05, y, z0 + 0.14), Vector3(x + 0.05, y, z1 - 0.14), Vector2(0.26, 0.15), "beam", trim)
	for i in 4:
		var z := z0 - wide * i
		_timber(Vector3(x + 0.03, y0, z), Vector3(x + 0.03, y1, z), Vector2(0.18, 0.13) if i in [0, 3] else Vector2(0.10, 0.07), "beam", trim)
	_timber(Vector3(x + 0.02, y0 + 0.92, z0), Vector3(x + 0.02, y0 + 0.92, z1), Vector2(0.08, 0.05), "beam", trim)
	# Snow banked against the glass, outside.
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var snow := _kit("snow")
	var steps := 18
	var edge := func(i: int) -> Vector3:
		var corner := absf(fposmod(float(i) / 6.0, 1.0) - 0.5) * 2.0
		return Vector3(x - 0.085, y0 + 0.07 + 0.16 * corner * corner + 0.03 * sin(i * 2.3), lerpf(z0, z1, float(i) / steps))
	for i in steps:
		var a: Vector3 = edge.call(i)
		var b: Vector3 = edge.call(i + 1)
		var tint := Color(1.02, 1.16, 1.38)
		snow.face(a, b, Vector3(b.x + 0.02, y0, b.z), Vector3(a.x + 0.02, y0, a.z), tint)
	# Check curtains drawn back, on a pole.
	_timber(Vector3(x + 0.24, y1 + 0.24, z0 + 0.34), Vector3(x + 0.24, y1 + 0.24, z1 - 0.34), Vector2(0.035, 0.035), "beam", trim)
	var cloth := _kit("wool")
	for s: float in [1.0, -1.0]:
		var side := z0 + 0.30 if s > 0.0 else z1 - 0.30
		for i in 5:
			var fold := func(j: int) -> Vector3: return Vector3(x + 0.20 + 0.06 * (j % 2), 0, side - s * j * 0.085)
			var a: Vector3 = fold.call(i if s > 0.0 else 5 - i)
			var b: Vector3 = fold.call(i + 1 if s > 0.0 else 4 - i)
			var up := Vector3(0, y1 + 0.24, 0)
			cloth.uv_rect = Rect2(i * 0.25, 0, 0.25, 1)
			cloth.sheet(a + up, b - a, Vector3(0, y0 - y1 - 0.55, 0), 1, 3, Color.WHITE if i % 2 else Color(0.72, 0.70, 0.70), Vector2(1, 3))
	cloth.uv_rect = Rect2(0, 0, 1, 1)
	# Bench below, with a blanket over it and a telescope beside it.
	_timber(Vector3(-4.02, 0.44, 1.5), Vector3(-4.02, 0.44, -1.2), Vector2(0.44, 0.07), "beam", trim)
	for z: float in [1.3, -1.0]:
		_timber(Vector3(-4.02, 0, z), Vector3(-4.02, 0.42, z), Vector2(0.36, 0.08), "beam", trim)
	cloth.box(Vector3(-4.02, 0.49, 0.75), Vector3(0.47, 0.035, 0.8), Color.WHITE)
	cloth.face(Vector3(-3.785, 0.50, 1.15), Vector3(-3.785, 0.50, 0.35), Vector3(-3.77, 0.20, 0.35), Vector3(-3.77, 0.20, 1.15), Color(0.85, 0.85, 0.85))
	var hub := Vector3(-3.50, 1.18, 2.00)
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		_timber(hub, Vector3(hub.x + cos(a) * 0.34, 0.0, hub.z + sin(a) * 0.34), Vector2(0.035, 0.035), "beam", trim)
	var aim := Vector3(-0.80, 0.12, -0.55).normalized()
	_timber(hub - aim * 0.34 + Vector3.UP * 0.05, hub + aim * 0.22 + Vector3.UP * 0.05, Vector2(0.07, 0.07), "plain", Color(0.80, 0.55, 0.22))
	_timber(hub + aim * 0.20 + Vector3.UP * 0.05, hub + aim * 0.48 + Vector3.UP * 0.05, Vector2(0.095, 0.095), "plain", Color(0.16, 0.14, 0.16))
	blob(Vector3(hub.x, 0, hub.z), Vector2(0.9, 0.9))
	blob(Vector3(-4.0, 0, 0.15), Vector2(1.2, 3.4))


func _pane(mid: Vector3, across: Vector3, size: Vector2) -> ShaderMaterial:
	var m := Materials.shader("pane")
	m.set_shader_parameter("middle", mid)
	m.set_shader_parameter("across", across)
	m.set_shader_parameter("size", size)
	return m


## The notice board: a poster for each way to ride.
func _notices() -> void:
	var c := NOTICE
	_kit("cork").sheet(c + Vector3(-0.98, 0.76, 0.0), Vector3(1.96, 0, 0), Vector3(0, -1.52, 0), 4, 3, Color.WHITE, Vector2(4, 3))
	var trim := Color(1.30, 0.98, 0.80)
	for s: float in [-1.0, 1.0]:
		_timber(c + Vector3(-1.05, 0.79 * s, 0.02), c + Vector3(1.05, 0.79 * s, 0.02), Vector2(0.07, 0.10), "beam", trim)
		_timber(c + Vector3(1.01 * s, 0.75, 0.02), c + Vector3(1.01 * s, -0.75, 0.02), Vector2(0.07, 0.10), "beam", trim)
	for i in 6:
		var k := MeshKit.new()
		k.sheet(Vector3(-0.27, 0.335, 0), Vector3(0.54, 0, 0), Vector3(0, -0.67, 0), 2, 2, Color.WHITE)
		var card := Node3D.new()
		add_child(card)
		_mesh(k, own_mat(HutPaint.get_tex("card%d" % i)), card)
		var pin := MeshKit.new()
		pin.box(Vector3(0, 0.30, 0.012), Vector3(0.035, 0.035, 0.03), [Color(0.95, 0.75, 0.15), Color(0.90, 0.15, 0.10)][i % 2])
		_mesh(pin, _mat("plain"), card)
		card.position = c + Vector3((i % 3 - 1) * 0.63, 0.365 - (i / 3) * 0.73, 0.025)
		card.rotation.z = [0.03, -0.025, 0.04, -0.04, 0.02, -0.03][i]
		cards.append(card)
	_lamp(Vector3(2.9, 2.44, -2.80))


## Horizontal rails with six boards between the pegs.
func _rack() -> void:
	var trim := Color(1.18, 1.10, 1.02)
	for y: float in [0.62, 1.72]:
		_timber(Vector3(RACK_X + 0.10, y, RACK_Z - 1.75), Vector3(RACK_X + 0.10, y, RACK_Z + 1.75), Vector2(0.10, 0.12), "beam", trim)
		for i in 7:
			var z := RACK_Z + (i - 3) * 0.56
			_timber(Vector3(RACK_X + 0.08, y, z), Vector3(RACK_X - 0.12, y + 0.03, z), Vector2(0.05, 0.05), "beam", trim)
	_timber(Vector3(RACK_X, 0.16, RACK_Z - 1.75), Vector3(RACK_X, 0.16, RACK_Z + 1.75), Vector2(0.34, 0.08), "beam", trim)
	blob(Vector3(RACK_X - 0.05, 0, RACK_Z), Vector2(0.95, 4.2))
	_lamp(Vector3(3.6, 2.42, -0.3))


## Where board `i` stands in the rack.
static func rack_at(i: int) -> Transform3D:
	return Transform3D(Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0)), Vector3(RACK_X + 0.02, 1.03, RACK_Z + (i - 2.5) * 0.56))


func _lamp(at: Vector3) -> void:
	var k := _kit("plain")
	var iron := Color(0.16, 0.14, 0.15)
	k.loft([[at + Vector3(0, 0.20, 0), 0.02, 0.02, iron], [at + Vector3(0, 0.12, 0), 0.09, 0.09, iron], [at + Vector3(0, 0.10, 0), 0.10, 0.10, iron]], 6)
	k.loft([[at + Vector3(0, 0.10, 0), 0.055, 0.055, Color(2.50, 1.30, 0.72)], [at + Vector3(0, 0.0, 0), 0.072, 0.072, Color(3.00, 1.62, 1.00)], [at + Vector3(0, -0.08, 0), 0.055, 0.055, Color(2.30, 1.00, 0.45)]], 6)
	k.loft([[at + Vector3(0, -0.08, 0), 0.09, 0.09, iron], [at + Vector3(0, -0.13, 0), 0.075, 0.075, iron]], 6)
	k.box(at + Vector3(0, 0.38, 0), Vector3(0.012, 0.36, 0.012), iron)
	_glow(at + Vector3(0, 0.01, 0), 0.55, Vector3(0.75, 0.48, 0.18))


## The way out: a plank door, opening on to the chosen slope.
func _doorway() -> void:
	var trim := Color(1.36, 1.28, 1.16)
	var z := HALF.y - 0.04
	for s: float in [-1.0, 1.0]:
		_timber(Vector3(0.56 * s, 0, z), Vector3(0.56 * s, 2.16, z), Vector2(0.30, 0.13), "beam", trim)
	_timber(Vector3(-0.68, 2.20, z), Vector3(0.68, 2.20, z), Vector2(0.30, 0.16), "beam", trim)
	# Seen through the opening.
	var out := MeshKit.new()
	out.sheet(Vector3(3.2, 2.85, HALF.y + 1.6), Vector3(-6.4, 0, 0), Vector3(0, -3.6, 0), 1, 1, Color.WHITE)
	var m := _pane(Vector3(0, 1.05, HALF.y + 1.6), Vector3.LEFT, Vector2(6.4, 3.6))
	m.set_shader_parameter("deep", 0.0)
	m.set_shader_parameter("frost", 0.0)
	_panes.append(m)
	_mesh(out, m)
	var snow := _kit("snow")
	door.position = Vector3(0.5, 0, HALF.y - 0.06)
	add_child(door)
	var leaf := MeshKit.new()
	leaf.sheet(Vector3(0, 2.1, 0), Vector3(-1, 0, 0), Vector3(0, -2.1, 0), 3, 5, Color(1.0, 0.86, 0.78), Vector2(1.0, 2.1))
	for i in leaf.uvs.size():    # boards run up the door
		leaf.uvs[i] = Vector2(leaf.uvs[i].y, leaf.uvs[i].x)
	leaf.sheet(Vector3(-1, 2.1, 0.05), Vector3(1, 0, 0), Vector3(0, -2.1, 0), 1, 1, Color(0.5, 0.5, 0.6))
	_mesh(leaf, _mat("plank"), door)
	var iron := MeshKit.new()
	for y: float in [0.35, 1.75]:
		iron.box(Vector3(-0.36, y, -0.015), Vector3(0.70, 0.07, 0.02), Color(0.16, 0.14, 0.15))
	iron.box(Vector3(-0.90, 1.02, -0.045), Vector3(0.035, 0.16, 0.035), Color(0.75, 0.55, 0.25))
	_mesh(iron, _mat("plain"), door)
	# Snow trodden in under the door, and the mat it melts on.
	for q: Array in [[-0.32, 3.18, 0.20], [0.05, 3.25, 0.26], [0.38, 3.12, 0.16], [0.15, 2.95, 0.10], [-0.12, 3.02, 0.12]]:
		var at := Vector3(q[0], 0.012, q[1])
		snow.loft([[at + Vector3(0, 0.035, 0), q[2] * 0.4, q[2] * 0.3, Color(1.10, 1.32, 1.62)], [at, q[2], q[2] * 0.7, Color(0.86, 1.06, 1.36)]], 7, true, false)
	_kit("wool").sheet(Vector3(-0.55, 0.008, 2.55), Vector3(1.1, 0, 0), Vector3(0, 0, 0.75), 2, 2, Color(0.55, 0.55, 0.58), Vector2(2, 1.3))
	# Coats, a scarf and a shovel by the door.
	_timber(Vector3(1.9, 1.75, z - 0.06), Vector3(0.95, 1.75, z - 0.06), Vector2(0.04, 0.12), "beam", trim)
	for q: Array in [[1.12, Color(0.05, 0.24, 0.14)], [1.42, Color(0.72, 0.12, 0.08)], [1.72, Color(0.07, 0.16, 0.42)]]:
		var at := Vector3(q[0], 0, z - 0.15)
		_kit("plain").loft([[at + Vector3(0, 1.76, 0), 0.04, 0.05, q[1]], [at + Vector3(0, 1.62, 0), 0.13, 0.08, q[1]], [at + Vector3(0, 1.25, 0), 0.13, 0.07, (q[1] as Color).darkened(0.2)],
			[at + Vector3(0, 0.92, 0), 0.16, 0.08, (q[1] as Color).darkened(0.3)]], 7)
	var shaft := Vector3(-1.05, 0.05, z - 0.18)
	_timber(shaft + Vector3(0, 0.35, 0), shaft + Vector3(-0.08, 1.35, 0.10), Vector2(0.035, 0.035), "beam", trim)
	_kit("plain").box(shaft + Vector3(0.015, 0.20, -0.02), Vector3(0.26, 0.36, 0.03), Color(0.78, 0.15, 0.08), Basis(Vector3.FORWARD, 0.08))


## What people leave lying about.
func _clutter() -> void:
	var trim := Color(1.2, 1.1, 1.0)
	var rug := _kit("rug")
	rug.sheet(Vector3(-2.15, 0.01, -1.85), Vector3(3.1, 0, 0), Vector3(0, 0, 2.1), 6, 4, Color(1.0, 0.97, 0.95), Vector2(2, 1))
	# Low table made from a cable drum lid, with mugs and a map.
	var t := Vector3(-0.75, 0, -0.55)
	blob(t, Vector2(1.5, 1.3))
	_kit("end").loft([[t + Vector3(0, 0.40, 0), 0.46, 0.46, Color.WHITE], [t + Vector3(0, 0.34, 0), 0.46, 0.46, Color(0.5, 0.45, 0.42)]], 10, false, false)
	var ends := _kit("end")
	var hub := ends.vert(t + Vector3(0, 0.40, 0), Color.WHITE, Vector2(0.5, 0.5))
	for i in 11:
		var a := TAU * i / 10.0
		ends.vert(t + Vector3(cos(a) * 0.46, 0.40, sin(a) * 0.46), Color.WHITE, Vector2(0.5 + cos(a) * 0.45, 0.5 + sin(a) * 0.45))
		if i:
			ends.tri(hub, hub + i, hub + i + 1)
	_kit("log2").loft([[t + Vector3(0, 0.36, 0), 0.20, 0.20, Color(0.8, 0.75, 0.7)], [t, 0.22, 0.22, Color(0.5, 0.45, 0.42)]], 7, false, false)
	_mug(t + Vector3(0.24, 0.40, 0.12), Color(0.85, 0.80, 0.70), 0.3)
	_mug(t + Vector3(-0.26, 0.40, -0.10), Color(0.90, 0.40, 0.08), 3.6)
	_kit("mail").sheet(t + Vector3(-0.16, 0.408, 0.0), Vector3(0.30, 0, 0.08), Vector3(-0.06, 0, 0.23), 1, 1, Color.WHITE)
	# Crate to sit on, crates under the notice board with a radio.
	_crate(Vector3(-2.2, 0.0, -0.75), 0.46, 0.25)
	_crate(Vector3(3.85, 0.0, -2.95), 0.58, -0.12)
	_crate(Vector3(3.25, 0.0, -3.0), 0.50, 0.08)
	var r := Vector3(3.22, 0.50, -2.98)
	var k := _kit("plain")
	k.box(r + Vector3(0, 0.13, 0), Vector3(0.40, 0.24, 0.15), Color(0.62, 0.10, 0.08))
	k.box(r + Vector3(-0.08, 0.12, 0.078), Vector3(0.20, 0.16, 0.01), Color(0.13, 0.11, 0.12))
	k.box(r + Vector3(0.12, 0.17, 0.078), Vector3(0.11, 0.05, 0.01), Color(1.55, 1.15, 0.50))
	k.box(r + Vector3(0.12, 0.09, 0.08), Vector3(0.05, 0.05, 0.02), Color(0.85, 0.80, 0.70))
	k.box(r + Vector3(0.17, 0.42, -0.04), Vector3(0.008, 0.38, 0.008), Color(0.7, 0.7, 0.72), Basis(Vector3.FORWARD, 0.35))
	# Pennants strung along the beams, and postcards on the wall.
	var flags := ["c4231a", "123f9e", "e06a10", "0c5230", "1c1c22"]
	for i in 13:
		var a := Vector3(-4.2 + i * 0.68, 2.74 - 0.10 * sin(PI * fposmod(i / 4.0, 1.0)), 0.0)
		var key: String = "flag" + flags[i % 5]
		for zz: float in [-3.28]:
			var p := a + Vector3(0, 0, zz)
			if p.x > -1.7 and p.x < 0.4:
				continue    # the chimney is in the way
			var f := _kit(key)
			var v := f.vert(p, Color.WHITE, Vector2(0, 0))
			f.vert(p + Vector3(0.30, 0, 0), Color.WHITE, Vector2(1, 0))
			f.vert(p + Vector3(0.15, -0.25, 0.03), Color.WHITE, Vector2(0.5, 1))
			f.tri(v, v + 1, v + 2)
	_picture(Vector3(1.35, 1.95, -3.34), Vector2(0.46, 0.38), Vector3(0, 0, 0.04))
	_picture(Vector3(1.42, 1.48, -3.34), Vector2(0.34, 0.28), Vector3(0, 0, -0.03))
	_picture(Vector3(-2.85, 1.80, -3.34), Vector2(0.56, 0.42), Vector3(0, 0, -0.03))
	# Lamp over the middle of the room.
	_lamp(Vector3(0.7, 1.98, 0.3))
	_timber(Vector3(0.7, 2.3, 0.3), Vector3(0.7, 2.6, 0.3), Vector2(0.012, 0.012), "beam", trim)


func _crate(at: Vector3, size: float, turn: float) -> void:
	var b := Basis(Vector3.UP, turn)
	blob(at, Vector2(size, size) * 1.9)
	_kit("plank").box(at + Vector3(0, size * 0.5, 0), Vector3.ONE * size, Color(1.22, 1.18, 1.02), b)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_kit("beam").box(at + b * Vector3(x * size * 0.46, size * 0.5, z * size * 0.46), Vector3(0.07, size + 0.02, 0.07), Color(1.70, 1.62, 1.40), b)
