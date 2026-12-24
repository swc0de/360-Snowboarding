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
const RAFTER := 1.4                                  ## From one rafter to the next.

var cards: Array[Node3D] = []       ## One notice for each mode.
var door := Node3D.new()
var _mats: Array[ShaderMaterial] = []      # Everything the room lighting dims.
var _glows: Array[ShaderMaterial] = []
var _panes: Array[ShaderMaterial] = []
var _by_tex := {}
var _shadows: Array[Array] = []            # [box, reach, depth, "w" and or "f"]: see _shade.
var _kits := {}
var _dark := MeshKit.new()                 # Every soft shadow that never moves, in one mesh.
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
	_contacts()
	for key: String in _kits:
		_mesh(_kits[key], _mat(key))
	_mesh(_dark, Materials.shader("blob"))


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

## How deep the firelight sinks into what the room is built of: red gold in the
## logs, brown in the boards, least in the stone. Paint, cloth, iron, paper and
## snow are not listed and keep their own colours.
const WARMTH := {
	"log": Vector3(1.04, 0.83, 0.64), "chink": Vector3(1.02, 0.84, 0.64), "end": Vector3(1.04, 0.86, 0.68), "cut": Vector3(1.04, 0.86, 0.68),
	"bark": Vector3(1.04, 0.86, 0.68), "split": Vector3(1.04, 0.86, 0.68), "floor": Vector3(1.24, 0.91, 0.58), "roof": Vector3(1.20, 0.93, 0.72),
	"beam": Vector3(1.02, 0.86, 0.74), "pine": Vector3(0.98, 0.84, 0.68), "table": Vector3(1.05, 0.86, 0.64), "crate": Vector3(1.06, 0.88, 0.66),
	"stone": Vector3(0.97, 0.90, 0.82), "rock": Vector3(0.97, 0.90, 0.84), "slab": Vector3(1.00, 0.90, 0.80), "mat": Vector3(1.04, 0.88, 0.70),
}


func _mat(key: String) -> ShaderMaterial:
	if not _by_tex.has(key):
		var m := own_mat(HutPaint.get_tex(key))
		m.set_shader_parameter("warm", WARMTH.get(key.rstrip("0123456789"), Vector3.ONE))
		_by_tex[key] = m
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
	_shadows.append([AABB(Vector3(-1.96, 0, -3.5), Vector3(2.72, 0.17, 1.25)), 0.24, 0.50, "f"])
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
static func _cuts(from: Vector3, run: Vector3, near: Array[Array], step := 0.9) -> PackedFloat32Array:
	var long := run.length()
	var d := run / long
	var marks: Array[float] = [long]
	for q in near:
		# Only for shadows the line comes close to: the rest is too faint to see.
		var box: AABB = q[0]
		var span := AABB(from, Vector3.ZERO).expand(from + run)
		var apart := (Vector3(span.position.max(box.position)) - Vector3(span.end.min(box.end))).max(Vector3.ZERO)
		if (apart - apart * d.abs()).length() > q[1] * 0.6:
			continue
		var a := ((q[0] as AABB).position - from).dot(d)
		var b := ((q[0] as AABB).end - from).dot(d)
		marks.append_array([minf(a, b) - q[1], minf(a, b), maxf(a, b), maxf(a, b) + q[1]])
	marks.sort()
	var out := PackedFloat32Array([0.0])
	for m in marks:
		var last := out[-1] * long
		if m > long or m < long and (m < 0.16 or m - last < 0.16):
			continue
		if m == long and m - last < 0.16 and out.size() > 1:
			out[-1] = 1.0
			continue
		var n := maxi(ceili((m - last) / step), 1)
		for i in range(1, n + 1):
			out.append((last + (m - last) * i / n) / long)
	return out


## A soft dark patch lying on something, reaching `u` to the right and `v` down
## from its middle. The redder `c`, the darker.
func _smudge(at: Vector3, u: Vector3, v: Vector3, c: Color) -> void:
	_dark.face(at - u - v, at + u - v, at + u + v, at - u + v, c)


## Where one thing stands on another, or hangs close to a wall.
func _contacts() -> void:
	var flat := func(at: Vector3, wide: float, deep: float, dark: float) -> void:
		_smudge(at, Vector3(wide, 0, 0), Vector3(0, 0, deep), Color.WHITE * dark)
	var c := HEARTH
	# On the mantel: mugs, frames and the cup.
	for q: Array in [[-1.12, 0.66, 0.080, 0.065], [-0.93, 0.71, 0.080, 0.065], [-0.62, 0.67, 0.19, 0.085], [0.44, 0.68, 0.27, 0.095], [0.95, 0.62, 0.125, 0.115]]:
		flat.call(c + Vector3(q[0], 1.6435, q[1]), q[2], q[3], 1.0)
	# On the hearth, and in front of it.
	flat.call(c + Vector3(1.03, 0.170, 0.99), 0.19, 0.17, 0.9)
	for x: float in [-0.44, 0.44]:
		flat.call(c + Vector3(x, 0.166, 0.74), 0.13, 0.09, 0.8)
	# On the table and the crates.
	var t := Vector3(-0.75, 0.4035, -0.55)
	flat.call(t + Vector3(0.245, 0, 0.145), 0.085, 0.080, 1.0)
	flat.call(t + Vector3(-0.265, 0, -0.075), 0.085, 0.080, 1.0)
	_smudge(t + Vector3(-0.03, 0, 0.06), Vector3(0.90, 0, -0.44).normalized() * 0.175, Vector3(0.44, 0, 0.90).normalized() * 0.215, Color.WHITE * 0.8)
	flat.call(Vector3(3.22, 0.5035, -2.95), 0.26, 0.13, 1.0)
	# The logs that rolled off, the axe, the boots, the shovel, the mat.
	_smudge(Vector3(-2.16, 0.0055, -2.31), Vector3(0.31, 0, -0.14), Vector3(0.05, 0, 0.12), Color.WHITE)
	_smudge(Vector3(-2.52, 0.0055, -2.55), Vector3(0.14, 0, 0.24), Vector3(-0.12, 0, 0.07), Color.WHITE)
	flat.call(Vector3(-2.20, 0.0055, -2.68), 0.15, 0.10, 0.9)
	flat.call(Vector3(-1.74, 0.0125, 3.13), 0.22, 0.20, 0.9)
	flat.call(Vector3(-2.23, 0.0125, 3.12), 0.22, 0.20, 0.9)
	flat.call(Vector3(-1.02, 0.0055, 3.26), 0.31, 0.14, 0.9)
	flat.call(Vector3(0.0, 0.0050, 2.88), 0.66, 0.42, 0.7)
	for z: float in [1.60, -1.60]:       # feet of the rack
		flat.call(Vector3(RACK_X, 0.0065, RACK_Z + z), 0.28, 0.13, 0.8)
	# Coats and the shovel on the front wall.
	for q: Array in [[-1.59, 1.30, 0.36, 0.56], [-1.92, 1.34, 0.34, 0.52], [-2.26, 1.32, 0.36, 0.55], [-2.58, 1.38, 0.14, 0.48], [-1.02, 0.62, 0.10, 0.74]]:
		_smudge(Vector3(q[0], q[1], 3.371), Vector3(-q[2], 0, 0), Vector3(0, -q[3], 0), Color.WHITE * 0.9)
	# Behind the curtains, and under the rails of the rack.
	for z: float in [-WINDOW.position.x + 0.27, -WINDOW.end.x - 0.27]:
		_smudge(Vector3(-4.371, 1.52, z), Vector3(0, 0, -0.38), Vector3(0, -1.10, 0), Color.WHITE)
	for y: float in [0.52, 1.62]:
		_smudge(Vector3(4.371, y, RACK_Z), Vector3(0, 0, 2.1), Vector3(0, -0.15, 0), Color.WHITE * 0.8)
	# The skis on the stones.
	for s: float in [-1.0, 1.0]:
		var up := Vector3(0.70 * s, 0.714, 0)
		_smudge(c + Vector3(0.035, 2.245, FLUE + 0.043), Vector3(up.y, -up.x, 0) * 0.115, up * -0.82, Color.WHITE * 0.95)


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
		var gaps: Array[Array] = [[-reach, reach, 0, 0]]
		for h in holes:
			if y + ROW * 0.45 > h.position.y and y - ROW * 0.45 < h.end.y:
				runs = _without(runs, h)
				if absf(y - h.end.y) < 0.02:
					runs.append([h.position.x - 0.05, h.end.x + 0.05, 0, 2])
			var seam := y + ROW * 0.5
			if seam > h.position.y + 0.02 and seam < h.end.y - 0.02:
				gaps = _without(gaps, h)
		for q in runs:
			# No tree is nine metres long and straight: two of them, joined.
			var parts: Array[Vector2] = [Vector2(q[0], q[1])]
			if q[1] - q[0] > 4.8:
				var join: float = lerpf(q[0], q[1], dice.randf_range(0.34, 0.66))
				parts = [Vector2(q[0], join + 0.03), Vector2(join - 0.03, q[1])]    # overlapping, so no light shows through
			for part in parts:
				kind = (kind + dice.randi_range(1, 4)) % 5       # never the same as the last
				_log(mid + along * part.x + Vector3.UP * y, along * (part.y - part.x), n, kind, dice, q[2], q[3], part.x > q[0])
		for g in gaps:
			var at: Vector3 = mid + along * g[0] + Vector3.UP * (y + ROW * 0.5 + 0.034) + n * 0.046
			var run: Vector3 = along * (g[1] - g[0])
			var near := _shadows_on("w", AABB(at, Vector3.ZERO).expand(at + run))
			var tone := dice.randf_range(0.80, 1.0)
			chink.board(at, run, Vector3.DOWN * 0.068, _cuts(at, run, near, 1.2),
				Rect2(dice.randf(), 0, run.length() / chink.span.x, 1), func(p: Vector3) -> Color: return Color.WHITE * tone * _dim(p, near) * (0.62 if p.y > at.y - 0.03 else 1.05))
		y += ROW


## Lengths of wall [from, to, ...] with a hole cut out of them.
static func _without(runs: Array[Array], h: Rect2) -> Array[Array]:
	var out: Array[Array] = []
	for q in runs:
		for part: Vector2 in [Vector2(q[0], minf(q[1], h.position.x)), Vector2(maxf(q[0], h.end.x), q[1])]:
			if part.y - part.x > 0.05:
				out.append([part.x, part.y, q[2], q[3]])
	return out


func _log(from: Vector3, run: Vector3, n: Vector3, kind: int, dice: RandomNumberGenerator, lo: int, hi: int, joined: bool) -> void:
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
	# Dark where it is joined to the last one.
	if joined:
		near.append([AABB(from, Vector3.ZERO).grow(0.02), 0.15, 0.60])
	k.trunk(from, run, n, r0, r1, dice.randf_range(-0.004, 0.010) * minf(long / 3.0, 1.0), _cuts(from, run, near), uv,
		func(p: Vector3) -> Color: return tone * _dim(p, near), lo, hi)


func _shell() -> void:
	# No logs where the chimney and the notice board hide them.
	_wall(Vector3(0, 0, -HALF.y), Vector3.BACK, HALF.x, [Rect2(-1.62, -0.2, 2.04, 1.55), Rect2(-1.25, 1.35, 1.30, 1.55), Rect2(2.06, 1.05, 1.78, 1.20)], 0.0)
	_wall(Vector3(0, 0, HALF.y), Vector3.FORWARD, HALF.x, [DOOR], 0.0)
	_wall(Vector3(-HALF.x, 0, 0), Vector3.RIGHT, HALF.y, [WINDOW], ROW * 0.5, true)
	_wall(Vector3(HALF.x, 0, 0), Vector3.LEFT, HALF.y, [], ROW * 0.5, true)
	# The lowest logs of those two lie on the boards: moss packed underneath.
	for s: float in [-1.0, 1.0]:
		_kit("chink").sheet(Vector3((HALF.x - 0.05) * s, 0.045, -HALF.y * s), Vector3(0, 0, HALF.y * 2.0 * s), Vector3(0, -0.055, 0), 6, 1, Color(0.30, 0.27, 0.24), Vector2(5.5, 1))
	_floor()
	_roof()
	# Black under the boards and behind the chimney, in case a crack shows.
	var black := Color(0.055, 0.040, 0.032)
	_kit("plain").sheet(Vector3(-HALF.x, -0.03, -HALF.y), Vector3(HALF.x * 2.0, 0, 0), Vector3(0, 0, HALF.y * 2.0), 1, 1, black)
	_kit("plain").sheet(HEARTH + Vector3(-1.10, 3.0, 0.02), Vector3(2.20, 0, 0), Vector3(0, -3.0, 0), 1, 1, black)


# --- Floor and roof ---------------------------------------------------------

const JOIST := 0.64        ## Boards are nailed, and end, on a joist.


## How feet have treated the boards at `p`: scrubbed pale on the way from the door
## to the fire, dark and wet just inside the door.
static func _tread(p: Vector3) -> Color:
	var a := Vector2(0.05, 3.2)
	var b := Vector2(1.05, -1.9)       # round the rug, not over it
	var q := Vector2(p.x, p.z)
	var way := q.distance_to(a + (b - a) * clampf((q - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0))
	var pale := 1.0 - smoothstep(0.15, 0.85, way)
	var wet := 1.0 - smoothstep(0.30, 1.05, Vector2(q.x * 0.85, q.y - 3.05).length())
	var light := 1.0 + 0.34 * pale - 0.58 * wet
	return Color(light, light * (1.0 + 0.02 * pale), light * (1.0 + 0.06 * wet))


## Boards of any width and length, laid along the room.
func _floor() -> void:
	var k := _kit("floor")
	var dice := RandomNumberGenerator.new()
	dice.seed = 21
	k.covered = [Rect2(-1.93, -3.51, 2.66, 1.23), Rect2(-2.06, -1.76, 2.92, 1.92)]      # the hearth and the rug
	var z := -HALF.y
	var strip := 0
	while z < HALF.y - 0.01:
		var wide := dice.randf_range(0.17, 0.26)
		if HALF.y - z - wide < 0.12:
			wide = HALF.y - z
		var x := -HALF.x
		var lead := JOIST * dice.randi_range(1, 4)
		while x < HALF.x - 0.01:
			var long := minf(lead, HALF.x - x)
			lead = JOIST * dice.randi_range(3, 6)
			if HALF.x - x - long < 0.3:
				long = HALF.x - x
			strip = (strip + dice.randi_range(1, 3)) % HutPaint.STRIPS
			var tone: Color = [Color(0.98, 0.98, 1.02), Color(1.04, 1.02, 0.99), Color(0.90, 0.93, 1.00), Color(0.98, 0.94, 0.92)][dice.randi_range(0, 3)]
			tone *= dice.randf_range(0.84, 1.12)
			var u := dice.randi_range(0, 3) * JOIST / k.span.x
			var v := float(strip) / HutPaint.STRIPS
			var uv := Rect2(u, v, long / k.span.x, 1.0 / HutPaint.STRIPS)
			if dice.randf() < 0.5:
				uv = Rect2(u, v + uv.size.y, uv.size.x, -uv.size.y)
			_plank(k, Vector3(x, 0, z), Vector3(long, 0, 0), Vector3(0, 0, wide), uv, tone, "f", _tread, 0.72)
			x += long
		z += wide


## One nailed board: shaded by what stands round it, and dark at both ends.
func _plank(k: HutKit, at: Vector3, along: Vector3, across: Vector3, uv: Rect2, tone: Color, what: String, touch: Callable, step: float) -> void:
	var near := _shadows_on(what, AABB(at, Vector3.ZERO).expand(at + along + across))
	var cuts := _cuts(at, along, near, step)
	var lip := 0.016 / along.length()
	var tips := PackedFloat32Array([0.0, lip])
	tips.append_array(cuts.slice(1, -1))
	tips.append_array([1.0 - lip, 1.0])
	var d := along.normalized()
	var long := along.length()
	k.board(at, along, across, tips, uv, func(p: Vector3) -> Color:
		var t := (p - at).dot(d)
		return tone * (touch.call(p) as Color) * _dim(p, near) * (0.22 if t < 0.004 or t > long - 0.004 else 1.0))


## Boards on rafters, a ridge beam and three ties from wall to wall.
func _roof() -> void:
	var k := _kit("roof")
	var beam := _kit("beam")
	var dice := RandomNumberGenerator.new()
	dice.seed = 22
	var plain := func(_p: Vector3) -> Color: return Color.WHITE
	for s: float in [-1.0, 1.0]:
		var down := Vector3(0, EAVES - RIDGE, HALF.y * s)
		var slope := down.length()
		var d := down / slope
		var n := 0
		var y := 0.0
		while y < slope - 0.01:
			var wide := dice.randf_range(0.20, 0.29)
			if slope - y - wide < 0.14:
				wide = slope - y
			var x := 0.0
			var lead := RAFTER * dice.randi_range(1, 3) + 0.3
			while x < HALF.x * 2.0 - 0.01:
				var long := minf(lead, HALF.x * 2.0 - x)
				lead = RAFTER * dice.randi_range(2, 3)
				n = (n + dice.randi_range(1, 3)) % HutPaint.STRIPS
				var tone: Color = [Color(1.0, 1.0, 1.0), Color(1.08, 1.02, 0.94), Color(0.88, 0.88, 0.90)][dice.randi_range(0, 2)] * dice.randf_range(0.80, 1.08)
				var at := Vector3((HALF.x - x) * s, RIDGE, 0) + d * y
				var uv := Rect2(dice.randf(), float(n) / HutPaint.STRIPS, long / k.span.x, 1.0 / HutPaint.STRIPS)
				if dice.randf() < 0.5:
					uv = Rect2(uv.position.x, uv.position.y + uv.size.y, uv.size.x, -uv.size.y)
				# Dark beside every rafter, under the ridge and into the eaves.
				var cuts := PackedFloat32Array([0.0])
				var t := RAFTER * 0.5
				for i in range(ceili((x - 0.3 + 0.05) / t), ceili((x - 0.3 + long - 0.05) / t)):
					cuts.append((0.3 + i * t - x) / long)
				cuts.append(1.0)
				k.board(at, Vector3(-long * s, 0, 0), d * wide, cuts, uv, func(p: Vector3) -> Color:
					var off := absf(fposmod((p.x * s - HALF.x) * -1.0 - 0.3 + t, RAFTER) - t)
					var deep := (p.y - EAVES) / (RIDGE - EAVES)
					return tone * (0.58 + 0.42 * smoothstep(0.05, 0.6, off)) * (0.62 + 0.38 * smoothstep(0.0, 0.16, deep) * (1.0 - smoothstep(0.80, 1.0, deep))))
				x += long
			y += wide
		for i in 7:
			var x := -4.2 + i * RAFTER
			var foot := Vector3(x, EAVES - 0.07, HALF.y * s)
			var head := Vector3(x, RIDGE - 0.07, 0.0)
			beam.timber(head, foot, Vector2(0.115, 0.15), Color(0.98, 0.94, 0.90) * dice.randf_range(0.82, 1.05), 0.018, 0.55, 0, 4, 2.0)
			# Pegged to the ridge.
			for e: float in [-1.0, 1.0]:
				beam.stud(head + (foot - head).normalized() * 0.26 + Vector3(0.061 * e, -0.02, 0), Vector3(e, 0, 0), 0.034, Color(1.6, 1.5, 1.3))
	beam.timber(Vector3(-HALF.x, RIDGE - 0.12, 0), Vector3(HALF.x, RIDGE - 0.12, 0), Vector2(0.21, 0.25), Color(0.92, 0.88, 0.85), 0.026, 0.6, 0, 4)
	var iron := _kit("plain")
	for x in TIES:
		var y := EAVES - 0.06
		beam.timber(Vector3(x, y, -HALF.y), Vector3(x, y, HALF.y), Vector2(0.21, 0.25), Color(0.96, 0.91, 0.87), 0.030, 0.5, 0, 4, 1.0)
		for z: float in [-1.0, 1.0]:
			# An iron stirrup holds each end, bolted through.
			var at := Vector3(x, y, (HALF.y - 0.30) * z)
			for e: float in [-1.0, 1.0]:
				iron.timber(at + Vector3(0.110 * e, -0.135, 0), at + Vector3(0.110 * e, 0.145, 0), Vector2(0.060, 0.014), IRON * 1.15, 0.0, 1.0, 0, 1 if e > 0.0 else 4)
				iron.turned(Transform3D(Basis(Vector3.BACK, -PI * 0.5 * e), at + Vector3(0.117 * e, 0.06, 0)), [[0.012, 0.014, IRON * 2.0], [0.0, 0.018, IRON * 1.5]], 5, true, false)
			iron.timber(at + Vector3(-0.117, -0.131, 0), at + Vector3(0.117, -0.131, 0), Vector2(0.060, 0.012), IRON * 1.0, 0.0, 1.0, 0, 4)
	# Knees under two of the ties, where nothing is in their way.
	for q: Array in [[-2.7, -1.0], [0.7, -1.0], [3.4, 1.0], [-2.7, 1.0]]:
		var wall: float = (HALF.y - 0.10) * q[1]
		beam.timber(Vector3(q[0], 2.10, wall), Vector3(q[0], 2.56, wall - 0.50 * q[1]), Vector2(0.11, 0.12), Color(0.96, 0.91, 0.87), 0.018, 0.65, 0)


# --- Hearth -----------------------------------------------------------------

const HEARTH := Vector3(-0.6, 0, -3.5)      ## Foot of the chimney, on the wall.
const FRONT := 0.72                         ## How far the chimney comes out,
const FLUE := 0.56                          ## and how far above the mantel.
const IRON := Color(0.20, 0.18, 0.19)


## Height of the arch over the fire, `x` from its middle.
static func _arch(x: float) -> float:
	return 0.70 + 0.28 * sqrt(maxf(1.0 - x * x / (0.58 * 0.58), 0.0))


## Fire and years of smoke, at a point on the chimney.
static func _soot(p: Vector3) -> Color:
	var q := p - HEARTH
	var plume := exp(-q.x * q.x / 0.16)
	var black := 0.80 * plume * (1.0 - smoothstep(1.02, 1.50, q.y)) if q.y < 1.55 else 0.34 * plume * (1.0 - smoothstep(1.6, 2.8, q.y))
	var light := (1.0 - black) * (0.60 + 0.40 * smoothstep(0.1, 0.5, q.y))
	light *= 1.0 - 0.45 * smoothstep(1.30, 1.50, q.y) * (1.0 - smoothstep(1.50, 1.52, q.y))       # under the mantel
	light *= 1.0 - 0.35 * (1.0 - smoothstep(1.62, 1.85, q.y)) * smoothstep(1.55, 1.6, q.y)        # and behind what stands on it
	return Color(light, light * 0.985, light * 0.965)


## Stone chimney breast, fire, mantel and what stands on it.
func _hearth() -> void:
	_chimney()
	_fire()
	var c := HEARTH
	# On the mantel: mugs, a cup won long ago and two photographs.
	var y := 1.64
	_mug(c + Vector3(-1.12, y, 0.66), Color(0.72, 0.14, 0.10), 0.9)
	_mug(c + Vector3(-0.93, y, 0.71), Color(0.10, 0.22, 0.50), -0.6)
	_trophy(c + Vector3(0.95, y, 0.62))
	_picture("home", c + Vector3(-0.62, y + 0.115, 0.70), 0.20, 0.022, Color(1.15, 0.86, 0.46), Basis(Vector3.UP, 0.16) * Basis(Vector3.RIGHT, -0.16), true)
	_picture("team", c + Vector3(0.44, y + 0.140, 0.71), 0.32, 0.026, Color(0.48, 0.34, 0.27), Basis(Vector3.UP, 0.10) * Basis(Vector3.RIGHT, -0.17), true)
	for s: float in [-1.0, 1.0]:
		_ski(c + Vector3(0, 2.29, FLUE + 0.075 + 0.022 * s), s)
	_poker_set(c + Vector3(1.03, 0.165, 0.99))
	_firewood()


## Field stone laid up to the roof: rubble in the middle, long stones at the
## corners, an arch over the fire, and a few that never lay flat.
func _chimney() -> void:
	var c := HEARTH
	var wall := _kit("stone")
	var rock := _kit("rock")
	var dice := rock.rng
	var flat := func(at: Vector3, across: Vector3, down: Vector3, nx: int, ny: int, tint: Callable) -> void:
		wall.patch(nx, ny, Vector2(across.length(), down.length()), func(q: Vector2) -> Vector3: return at + across * q.x + down * q.y, tint)
	for s: float in [-1.0, 1.0]:
		# Either side of the fire, the cheeks of the opening, and the chimney's own sides.
		flat.call(c + Vector3(0.58 if s > 0.0 else -1.15, 1.5, FRONT), Vector3(0.57, 0, 0), Vector3(0, -1.5, 0), 2, 6, _soot)
		var side := func(p: Vector3) -> Color: return _soot(p + Vector3(5, 0, 0)) * (0.55 + 0.45 * smoothstep(0.0, 0.45, p.z + 3.4))
		flat.call(c + Vector3(1.15 * s, 1.5, FRONT if s > 0.0 else 0.1), Vector3(0, 0, -0.62 * s), Vector3(0, -1.5, 0), 2, 5, side)
		flat.call(c + Vector3(0.78 * s, 2.98, FLUE if s > 0.0 else 0.08), Vector3(0, 0, -0.48 * s), Vector3(0, -1.48, 0), 2, 5, side)
		var cheek := func(p: Vector3) -> Color: return Color(0.62, 0.50, 0.44) * lerpf(1.0, 0.16, smoothstep(0.2, 0.75, p.y))
		flat.call(c + Vector3(0.50 * s if s > 0.0 else -0.58, 1.0, 0.12 if s > 0.0 else FRONT), Vector3(0.08, 0, 0.60 * s), Vector3(0, -1.0, 0), 2, 4, cheek)
	var back := func(p: Vector3) -> Color: return Color(0.85, 0.60, 0.48) * lerpf(1.0, 0.10, smoothstep(0.22, 0.85, p.y + 0.25 * absf(p.x - c.x)))
	flat.call(c + Vector3(-0.50, 1.0, 0.12), Vector3(1.0, 0, 0), Vector3(0, -1.0, 0), 4, 5, back)
	flat.call(c + Vector3(-0.58, 0.985, FRONT), Vector3(1.16, 0, 0), Vector3(0, 0, -FRONT), 1, 1, func(_p: Vector3) -> Color: return Color(0.07, 0.055, 0.05))
	# Over the arch, cut to its curve.
	wall.patch(8, 3, Vector2(1.16, 0.7), func(q: Vector2) -> Vector3:
		var x := (q.x - 0.5) * 1.16
		return c + Vector3(x, lerpf(1.5, _arch(x) - 0.01, q.y), FRONT), _soot)
	flat.call(c + Vector3(-0.78, 2.98, FLUE), Vector3(1.56, 0, 0), Vector3(0, -1.48, 0), 6, 6, _soot)
	# The arch: nine wedges, the keystone the biggest.
	for i in 9:
		var a := PI * (1.0 - i / 9.0)
		var b := PI * (1.0 - (i + 1) / 9.0)
		var tall := 0.25 if i == 4 else dice.randf_range(0.16, 0.20)
		var rim := func(t: float, out: float, z: float) -> Vector3:
			return c + Vector3(cos(t) * (0.58 + out), 0.70 + sin(t) * (0.28 + out), z)
		var proud := FRONT + (0.055 if i == 4 else dice.randf_range(0.026, 0.042))
		var gap := 0.016
		var p0: Vector3 = rim.call(a - gap, tall, proud)
		var p1: Vector3 = rim.call(b + gap, tall, proud)
		var p2: Vector3 = rim.call(b + gap, 0.0, proud)
		var p3: Vector3 = rim.call(a - gap, 0.0, proud)
		var deep := Vector3(0, 0, -0.06)
		var tone := (HutPaint.GREY[[1, 4, 0, 1, 4, 3, 1, 0, 4][i]] as Color) * 1.75
		var black := 0.62 + 0.38 * absf(cos((a + b) * 0.5))
		for q: Array in [[p0, p1, p2, p3, 1.0], [p0 + deep, p1 + deep, p1, p0, 0.85], [p3, p2, p2 + deep * 2.0, p3 + deep * 2.0, 0.42],
				[p0 + deep, p0, p3, p3 + deep, 0.6], [p1, p1 + deep, p2 + deep, p2, 0.6]]:
			var first := rock.verts.size()
			rock.face(q[0], q[1], q[2], q[3], tone * black * q[4])
			for k in 4:
				rock.uvs[first + k] = Vector2(i * 0.23, i * 0.31) + Vector2(rock.verts[first + k].x, -rock.verts[first + k].y - rock.verts[first + k].z)
	# Long stones up the corners, turned one way then the other.
	for q: Array in [[1.15, FRONT, 0.17, 1.47], [0.78, FLUE, 1.65, 2.98]]:
		for s: float in [-1.0, 1.0]:
			var y: float = q[2] - 0.05
			var i := int(s > 0.0)
			while y < q[3] - 0.07:
				var tall := minf(dice.randf_range(0.15, 0.24), q[3] - y)
				var wx := dice.randf_range(0.26, 0.36) if i % 2 else dice.randf_range(0.15, 0.20)
				var wz := dice.randf_range(0.14, 0.20) if i % 2 else dice.randf_range(0.26, 0.36)
				var out := dice.randf_range(0.016, 0.044)
				var x: float = q[0] * s
				var tone := (HutPaint.GREY[dice.randi_range(0, 4)] as Color) * 1.55
				rock.block(c + Vector3(x - wx if s > 0.0 else x - out, y, q[1] - wz), c + Vector3(x + out if s > 0.0 else x + wx, y + tall - 0.014, q[1] + out),
					tone * _soot(c + Vector3(x, y + tall * 0.5, 0)), 0.009, 16)
				y += tall
				i += 1
	# And here and there one that sticks out.
	for q: Array in [[-0.80, 0.62, 0.20, 0.13], [0.84, 0.98, 0.21, 0.14], [-0.86, 1.18, 0.18, 0.12], [0.76, 0.40, 0.17, 0.14], [-0.30, 1.24, 0.17, 0.11], [0.40, 1.27, 0.19, 0.12],
			[-0.52, 2.62, 0.19, 0.13], [0.50, 2.02, 0.20, 0.14], [0.10, 2.70, 0.22, 0.13], [-0.18, 1.94, 0.17, 0.11], [-0.50, 1.92, 0.15, 0.12], [0.44, 2.66, 0.16, 0.12], [0.22, 2.30, 0.15, 0.11], [-0.30, 2.32, 0.18, 0.13]]:
		var at := c + Vector3(q[0] - q[2] * 0.5, q[1] + q[3] * 0.5, FRONT if q[1] < 1.5 else FLUE)
		rock.stone(at, Vector3(q[2], 0, 0), Vector3(0, -q[3], 0), dice.randf_range(0.022, 0.040), (HutPaint.GREY[dice.randi_range(0, 4)] as Color) * 1.65 * _soot(at))
	# Hearth: flagstones, with bigger ones along the front.
	var ember := func(p: Vector3) -> Color:
		var q := p - c
		var light := 1.0 - 0.45 * smoothstep(0.62, 0.9, absf(q.x)) * (1.0 - smoothstep(0.72, 0.95, q.z))
		return Color(1.05, 1.02, 0.98) * light
	var slab := _kit("slab")
	slab.patch(8, 4, Vector2(2.7, 1.0), func(q: Vector2) -> Vector3: return c + Vector3(lerpf(-1.33, 1.33, q.x), 0.16, lerpf(0.12, 1.12, q.y)), ember)
	# Dark behind the joints.
	slab.sheet(c + Vector3(-1.35, 0.16, 1.10), Vector3(2.70, 0, 0), Vector3(0, -0.32, 0), 1, 1, Color(0.16, 0.13, 0.12))
	slab.sheet(c + Vector3(1.33, 0.155, 1.12), Vector3(0, 0, -0.2), Vector3(0, -0.20, 0), 1, 1, Color(0.16, 0.13, 0.12))
	slab.sheet(c + Vector3(-1.33, 0.155, 0.92), Vector3(0, 0, 0.2), Vector3(0, -0.20, 0), 1, 1, Color(0.16, 0.13, 0.12))
	var x := -1.36
	while x < 1.30:
		var wide := minf(dice.randf_range(0.34, 0.52), 1.36 - x)
		if 1.36 - x - wide < 0.2:
			wide = 1.36 - x
		rock.block(c + Vector3(x, -0.01, 1.02 + dice.randf_range(-0.02, 0.02)), c + Vector3(x + wide - 0.014, 0.168, 1.25 + dice.randf_range(-0.02, 0.025)),
			(HutPaint.GREY[dice.randi_range(0, 4)] as Color) * 1.75, 0.010, 4 | 16)
		x += wide
	for s: float in [-1.0, 1.0]:
		rock.block(c + Vector3(minf(1.05 * s, 1.36 * s), -0.01, 0.10), c + Vector3(maxf(1.05 * s, 1.36 * s), 0.166, 1.01), (HutPaint.GREY[1] as Color) * 1.5, 0.008, 4 | 16 | 32)
	_mantel(c)


## One thick slab of pine, its front edge left as the axe left it.
func _mantel(c: Vector3) -> void:
	var k := _kit("beam")
	var rows: Array[PackedVector3Array] = [[], [], [], [], [], []]
	for i in 13:
		var x := lerpf(-1.40, 1.38, i / 12.0)
		var f := 0.845 + 0.030 * sin(i * 1.9) * sin(i * 0.7 + 1.0) + k.rng.randf_range(-0.010, 0.010)
		var low := 1.485 + k.rng.randf_range(-0.008, 0.008)
		var line := [Vector3(x, 1.64, 0.05), Vector3(x, 1.64, f - 0.035), Vector3(x, 1.612, f), Vector3(x, low + 0.035, f - k.rng.randf_range(0.0, 0.018)), Vector3(x, low, f - 0.045), Vector3(x, 1.485, 0.05)]
		for j in 6:
			rows[j].append(c + line[j])
	var wood := Color(1.62, 1.55, 1.42)
	k.drape(rows, [wood, wood * 1.25, wood, wood * 0.8, wood * 0.38] as Array[Color], false, Callable(), Vector2(0.13, 0.4))
	var cut := _kit("cut")
	for e in 2:
		var first := cut.verts.size()
		for j in 6:
			var p := rows[j][12 if e else 0]
			cut.vert(p, Color(1.05, 0.95, 0.85), Vector2((p.z - c.z) * 1.15, (1.64 - p.y) * 1.15 + 0.3))
		for j in range(1, 5):
			cut.tri(first, first + j + int(e == 1), first + j + int(e == 0))
	# Two knees hold it up.
	for x: float in [-0.93, 0.93]:
		var outline := [Vector2(0.74, 1.49), Vector2(0.83, 1.49), Vector2(0.83, 1.43), Vector2(0.785, 1.33), Vector2(0.77, 1.24), Vector2(0.74, 1.22)]
		var left: Array[Vector3] = []
		for q: Vector2 in outline:
			left.append(c + Vector3(x - 0.06, q.y, q.x))
		for j in range(1, 5):
			var first := k.verts.size()
			k.face(left[j], left[j] + Vector3(0.12, 0, 0), left[j + 1] + Vector3(0.12, 0, 0), left[j + 1], wood * [0, 0.72, 0.62, 0.55, 0.40][j])
			for n in 4:
				k.uvs[first + n] = Vector2(k.verts[first + n].y / k.span.x + x, (0.12 if n in [1, 2] else 0.0) / k.span.y + 0.1)
		for s: float in [0.0, 0.12]:
			var first := k.verts.size()
			for j in 6:
				k.vert(left[j] + Vector3(s, 0, 0), wood * 0.55, Vector2(outline[j].y, outline[j].x) * 2.0)
			for j in range(1, 5):
				k.tri(first, first + j + int(s > 0.0), first + j + int(s == 0.0))


## Ash and embers, burnt logs on an iron grate, and flames over the lot.
func _fire() -> void:
	var c := HEARTH
	var ash := _kit("ash")
	var heap := func(q: Vector2) -> Vector3:
		var up := sin(PI * q.x) * sin(PI * minf(q.y + 0.25, 1.0))
		return c + Vector3(lerpf(-0.52, 0.52, q.x), 0.158 + 0.055 * up + 0.012 * sin(q.x * 17.0 + q.y * 9.0) * up, lerpf(0.13, 0.80, q.y) + 0.03 * sin(q.x * 11.0))
	ash.patch(7, 4, Vector2(1.04, 0.62), heap, func(p: Vector3) -> Color: return Color(0.95, 0.93, 0.92) * (0.75 + 0.25 * smoothstep(-3.3, -2.9, p.z)))
	# The coals and burnt logs shine by themselves.
	var hot := HutKit.new(77)
	hot.span = Vector2(0.55, 0.55)
	hot.uv_rect = Rect2(0, 0, 1, 0.48)
	hot.patch(6, 3, Vector2(0.55, 0.0), func(q: Vector2) -> Vector3:
		var up := sin(PI * q.x) * sin(PI * q.y)
		return c + Vector3(lerpf(-0.36, 0.36, q.x), 0.185 + 0.070 * up + 0.014 * sin(q.x * 23.0) * up, lerpf(0.24, 0.62, q.y)), func(_p: Vector3) -> Color: return Color.WHITE)
	for i in range(hot.verts.size()):
		hot.uvs[i] = Vector2((hot.verts[i].x - c.x) * 1.7, fposmod((hot.verts[i].z - c.z) * 0.9, 0.47))
	hot.uv_rect = Rect2(0, 0.52, 1, 0.46)
	for q: Array in [[Vector3(-0.38, 0.325, 0.33), Vector3(0.36, 0.315, 0.46), 0.060], [Vector3(-0.33, 0.315, 0.58), Vector3(0.38, 0.330, 0.36), 0.052], [Vector3(-0.27, 0.425, 0.40), Vector3(0.31, 0.415, 0.52), 0.056]]:
		var run: Vector3 = q[1] - q[0]
		var x := run.normalized()
		var stand := Transform3D(Basis(x.cross(Vector3.FORWARD).normalized(), x, x.cross(x.cross(Vector3.FORWARD).normalized()).normalized() * -1.0), c + q[0])
		stand.basis = Basis(stand.basis.x, x, stand.basis.x.cross(x))
		hot.turned(stand, [[run.length(), q[2] * 0.86, Color.WHITE], [run.length() * 0.45, q[2] * 1.05, Color.WHITE], [0.0, q[2] * 0.92, Color.WHITE]], 6)
	_mesh(hot, Materials.shader_tex("ember", HutPaint.get_tex("coal")))
	# Fire dogs with a bar between them, and the grate.
	var iron := _kit("plain")
	for x: float in [-0.44, 0.44]:
		iron.tube([c + Vector3(x, 0.24, 0.20), c + Vector3(x, 0.24, 0.72), c + Vector3(x, 0.46, 0.75)], 0.014, IRON)
		iron.turned(Transform3D(Basis.IDENTITY, c + Vector3(x, 0.46, 0.75)), [[0.055, 0.010, IRON * 1.6], [0.030, 0.028, IRON * 1.5], [0.0, 0.012, IRON]], 6, true, false)
		iron.tube([c + Vector3(x - 0.05, 0.16, 0.76), c + Vector3(x, 0.24, 0.73), c + Vector3(x + 0.05, 0.16, 0.76)], 0.012, IRON)
	iron.tube([c + Vector3(-0.44, 0.34, 0.735), c + Vector3(0.44, 0.34, 0.735)], 0.010, IRON)
	for i in 7:
		var x := lerpf(-0.33, 0.33, i / 6.0)
		iron.tube([c + Vector3(x, 0.255, 0.22), c + Vector3(x, 0.255, 0.68), c + Vector3(x, 0.335, 0.735)], 0.008, IRON, 3)
	for i in 3:
		var m := Materials.shader("fire")
		m.set_shader_parameter("shift", i * 3.7)
		var f := MeshKit.new()
		var wide := 0.98 - i * 0.12
		f.sheet(Vector3(-wide * 0.5, 0.82 - i * 0.07, 0), Vector3(wide, 0, 0), Vector3(0, -0.82 + i * 0.07, 0), 1, 1, Color.WHITE)
		var card := _mesh(f, m)
		card.position = c + Vector3(0.0, 0.165, 0.34 + i * 0.13)
		card.rotation.y = [0.25, -0.3, 0.0][i]
	_glow(c + Vector3(0, 0.55, 0.78), 1.25, Vector3(0.62, 0.24, 0.05))
	_glow(c + Vector3(0, 0.185, 1.0), 1.5, Vector3(0.34, 0.13, 0.03), false)


## Poker, shovel and brush on a stand.
func _poker_set(at: Vector3) -> void:
	var k := _kit("plain")
	var brass := Color(1.10, 0.78, 0.34)
	k.turned(Transform3D(Basis.IDENTITY, at), [[0.030, 0.030, IRON * 1.3], [0.018, 0.105, IRON], [0.0, 0.115, IRON * 0.7]], 8, true, false)
	k.tube([at + Vector3(0, 0.02, 0), at + Vector3(0, 0.68, 0)], 0.010, IRON * 1.2)
	k.hoop(at + Vector3(0, 0.71, 0), Vector3.BACK, 0.034, 0.008, brass, 6)
	k.hoop(at + Vector3(0, 0.60, 0), Vector3.UP, 0.070, 0.006, IRON * 1.2, 6)
	for i in 3:
		var a := 0.5 + TAU * i / 3.0
		var p := at + Vector3(cos(a) * 0.078, 0, sin(a) * 0.078)
		var lean := Vector3(cos(a), 0, sin(a))
		k.tube([p + Vector3(0, 0.66, 0), p + Vector3(0, 0.56, 0)], 0.011, brass, 4, 0.7)
		k.tube([p + Vector3(0, 0.57, 0), p + Vector3(0, 0.16 if i else 0.10, 0) + lean * 0.012], 0.006, IRON * 1.2, 3)
		var foot := p + lean * 0.012
		match i:
			0:       # the poker's hook
				k.tube([foot + Vector3(0, 0.13, 0), foot + Vector3(0, 0.10, 0) + lean * 0.028, foot + Vector3(0, 0.125, 0) + lean * 0.045], 0.007, IRON * 1.2, 3, 0.4)
			1:       # the shovel's pan
				k.box(foot + Vector3(0, 0.115, 0), Vector3(0.085, 0.10, 0.012), IRON * 1.5, Basis(Vector3.UP, 0.3))
			2:       # the brush
				k.turned(Transform3D(Basis.IDENTITY, foot + Vector3(0, 0.05, 0)), [[0.12, 0.018, Color(0.45, 0.28, 0.15)], [0.09, 0.028, Color(0.55, 0.46, 0.30)], [0.0, 0.040, Color(0.36, 0.29, 0.18)]], 6)


## One of the crossed skis on the chimney, leaning to side `s`: turned-up tip,
## toe iron and heel strap. `at` is where they cross.
func _ski(at: Vector3, s: float) -> void:
	var k := _kit("ski")
	var up := Vector3(0.70 * s, 0.714, 0)
	var side := Vector3(up.y, -up.x, 0)
	var face := Vector3.BACK
	var long := 1.50
	var first := at - up * long * 0.5
	# [how far along, half width, how far it bends off the wall]
	var shape := [[0.0, 0.030, 0.012], [0.03, 0.040, 0.004], [0.22, 0.041, 0.0], [0.50, 0.037, 0.006], [0.74, 0.042, 0.0], [0.86, 0.047, 0.012], [0.92, 0.044, 0.040], [0.97, 0.028, 0.085], [1.0, 0.007, 0.120]]
	var edge := 0.013
	var lines: Array[PackedVector3Array] = [[], [], [], []]
	for q: Array in shape:
		var mid: Vector3 = first + up * long * q[0] + face * q[2]
		lines[0].append(mid - side * q[1] - face * edge)
		lines[1].append(mid - side * q[1])
		lines[2].append(mid + side * q[1])
		lines[3].append(mid + side * q[1] - face * edge)
	for j in 3:
		var base := k.verts.size()
		for i in shape.size():
			for t in 2:
				k.vert(lines[j + t][i], Color.WHITE * ([0.45, 1.15, 0.45][j] as float), Vector2(shape[i][0], float(t) if j == 1 else 0.05))
		for i in shape.size() - 1:
			var a := base + i * 2
			k.tri(a, a + 2, a + 3)
			k.tri(a, a + 3, a + 1)
	var iron := _kit("plain")
	var turn := Basis(side, up, face)
	var toe := first + up * long * 0.52 + face * 0.012
	iron.box(toe - up * 0.03, Vector3(0.082, 0.16, 0.010), IRON * 1.6, turn)                                    # foot plate
	for e: float in [-1.0, 1.0]:
		iron.box(toe + side * 0.040 * e + up * 0.035 + face * 0.012, Vector3(0.008, 0.050, 0.030), Color(0.75, 0.70, 0.62), turn)
	iron.tube([toe - side * 0.040 + up * 0.035 + face * 0.02, toe - side * 0.022 + up * 0.030 + face * 0.050, toe + side * 0.022 + up * 0.030 + face * 0.050, toe + side * 0.040 + up * 0.035 + face * 0.02], 0.009, Color(0.42, 0.24, 0.13), 3)
	iron.tube([toe - side * 0.040 + up * 0.02 + face * 0.014, toe - side * 0.034 - up * 0.13 + face * 0.040, toe + side * 0.034 - up * 0.13 + face * 0.040, toe + side * 0.040 + up * 0.02 + face * 0.014], 0.006, Color(0.36, 0.20, 0.11), 3)


# --- Firewood ---------------------------------------------------------------

static var _pile: Array[Vector3] = []       # x, y and size of each piece in the stack, front view.


## Drops logs of all sizes on to each other until the rack is full.
static func _stack() -> Array[Vector3]:
	if not _pile.is_empty():
		return _pile
	var dice := RandomNumberGenerator.new()
	dice.seed = 12
	var lo := -3.66
	var hi := -2.30
	for n in 70:
		var r := dice.randf_range(0.062, 0.108)
		var best := Vector3(0, 9, r)
		for t in 14:
			var x := lerpf(lo + r, hi - r, (t + dice.randf()) / 14.0)
			var y := 0.10 + r
			for q in _pile:
				var dx := absf(x - q.x)
				var reach := r + q.z
				if dx < reach:
					y = maxf(y, q.y + sqrt(reach * reach - dx * dx))
			if y < best.y:
				best = Vector3(x, y, r)
		if best.y + r < 1.12:
			_pile.append(best)
	return _pile


## Round logs and split ones in a rack to the left of the hearth.
func _firewood() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 6
	for q in _stack():
		var kind := 0 if dice.randf() < 0.46 else dice.randi_range(1, 2)
		_billet(Transform3D(Basis(Vector3.BACK, dice.randf() * TAU), Vector3(q.x, q.y, -2.80 + dice.randf_range(-0.075, 0.055))), q.z * 1.03, kind, 0.42, dice)
	# Nothing but dark behind the gaps.
	_kit("bark").sheet(Vector3(-3.70, 0.78, -3.02), Vector3(1.42, 0, 0), Vector3(0, -0.78, 0), 1, 1, Color(0.17, 0.14, 0.13))
	var k := _kit("beam")
	var post := Color(1.55, 1.50, 1.40)
	for x: float in [-3.72, -2.24]:
		for z: float in [-2.88, -3.26]:
			k.timber(Vector3(x, 0, z), Vector3(x, 1.16, z), Vector2(0.07, 0.07), post, 0.012)
		k.timber(Vector3(x, 1.02, -3.30), Vector3(x, 1.02, -2.80), Vector2(0.045, 0.06), post * 0.85, 0.008)
	k.timber(Vector3(-3.80, 0.06, -2.90), Vector3(-2.16, 0.06, -2.90), Vector2(0.08, 0.08), post, 0.012)
	# One that rolled off, one still to go on, and the bits that fall off them.
	_billet(Transform3D(Basis(Vector3.UP, 1.15), Vector3(-2.36, 0.078, -2.22)), 0.078, 0, 0.46, dice)
	_billet(Transform3D(Basis(Vector3.UP, 0.55) * Basis(Vector3.BACK, 2.6), Vector3(-2.60, 0.058, -2.38)), 0.085, 1, 0.40, dice)
	var bark := _kit("bark")
	for i in 18:
		var at := Vector3(dice.randf_range(-3.6, -2.1), 0.008 + 0.0004 * i, dice.randf_range(-2.68, -2.12))
		var a := dice.randf() * TAU
		var u := Vector3(cos(a), dice.randf_range(0.0, 0.25), sin(a)) * dice.randf_range(0.03, 0.075)
		var v := Vector3(-sin(a), 0, cos(a)) * dice.randf_range(0.018, 0.035)
		var wood := _kit("split") if i % 3 == 0 else bark
		wood.face(at - u - v, at + u - v, at + u * 0.8 + v, at - u * 0.9 + v, Color(0.9, 0.85, 0.8) * dice.randf_range(0.7, 1.1))
	# The axe that split them.
	var grip := Vector3(-2.15, 0.05, -2.66)
	var top := Vector3(-2.19, 0.80, -2.84)
	_kit("split").tube([top, top.lerp(grip, 0.3) + Vector3(0.012, 0, 0.01), top.lerp(grip, 0.75) - Vector3(0.008, 0, 0), grip], 0.016, Color(0.95, 0.80, 0.62), 4, 1.15)
	var steel := _kit("plain")
	var head := grip.lerp(top, 0.06)
	var fan := [[Vector3(0.035, 0.030, 0.016), Vector3(0.035, -0.030, 0.016)], [Vector3(-0.045, 0.028, 0.014), Vector3(-0.045, -0.030, 0.014)], [Vector3(-0.150, 0.062, 0.002), Vector3(-0.150, -0.060, 0.002)]]
	var front := Vector3(1, 1, 1)
	var behind := Vector3(1, 1, -1)
	for i in 2:
		var tone: Color = [Color(0.52, 0.12, 0.09), Color(0.72, 0.72, 0.76)][i]
		steel.face(head + fan[i + 1][0] * front, head + fan[i][0] * front, head + fan[i][1] * front, head + fan[i + 1][1] * front, tone)
		steel.face(head + fan[i][0] * front, head + fan[i + 1][0] * front, head + fan[i + 1][0] * behind, head + fan[i][0] * behind, tone * 1.2)


## A piece of firewood. `xf` is the middle of the sawn end that faces the room,
## which is its +Z. `kind`: 0 round, 1 split in half, 2 in quarters.
func _billet(xf: Transform3D, r: float, kind: int, long: float, dice: RandomNumberGenerator) -> void:
	var ends := _kit("end")
	var ring := PackedVector2Array()       # across the end, against the clock
	var on := PackedVector2Array()         # where each of those is on the painted end
	if kind == 0:
		for i in 7:
			var a := TAU * i / 7.0
			ring.append(Vector2(cos(a), sin(a)) * r * dice.randf_range(0.95, 1.05))
			on.append(Vector2(cos(a), sin(a)))
	else:
		var span := PI if kind == 1 else PI * 0.55
		var grow := 1.22 if kind == 1 else 1.45
		var shift := Vector2(0, 0.42 if kind == 1 else 0.62)
		var mid := PI * 0.5
		if kind == 2:
			ring.append(-shift * r * grow)
			on.append(Vector2.ZERO)
		for i in 5 if kind == 1 else 4:
			var a := mid - span * 0.5 + span * i / (4.0 if kind == 1 else 3.0)
			ring.append((Vector2(cos(a), sin(a)) - shift) * r * grow)
			on.append(Vector2(cos(a), sin(a)))
	var cell := Vector2(dice.randi_range(0, HutPaint.ENDS - 1), dice.randi_range(0, HutPaint.ENDS - 1))
	var tone := Color(1.12, 1.08, 1.02) * dice.randf_range(0.78, 1.08)
	var first := ends.verts.size()
	for i in ring.size():
		ends.vert(xf * Vector3(ring[i].x, ring[i].y, 0), tone, (cell + Vector2(0.5, 0.5) + on[i] * Vector2(0.44, -0.44)) / HutPaint.ENDS)
	for i in range(1, ring.size() - 1):
		ends.tri(first, first + i + 1, first + i)
	var u := dice.randf()
	var n := ring.size()
	for i in n:
		var j := (i + 1) % n
		var torn := kind == 1 and i == n - 1 or kind == 2 and (i == 0 or i == n - 1)
		var k := _kit("split" if torn else "bark")
		var p := Vector3(ring[i].x, ring[i].y, 0)
		var q := Vector3(ring[j].x, ring[j].y, 0)
		var back := Vector3(0, 0, -long)
		var light := 0.72 + 0.38 * (xf.basis * Vector3(q.y - p.y, p.x - q.x, 0).normalized()).y
		first = k.verts.size()
		k.face(xf * (q + back), xf * (p + back), xf * p, xf * q, Color(1.0, 0.95, 0.9) * light)
		var v0 := u + i * 0.13
		var v1 := v0 + p.distance_to(q) / k.span.y
		for e: Array in [[0, long / k.span.x, v1], [1, long / k.span.x, v0], [2, 0.0, v0], [3, 0.0, v1]]:
			k.uvs[first + e[0]] = Vector2(u + e[1], e[2])
			if e[0] < 2:
				k.colors[first + e[0]] = k.colors[first + e[0]] * 0.5


## An enamel mug with a dark rim and a thumb-sized handle, half full.
func _mug(at: Vector3, col: Color, turn: float) -> void:
	var k := _kit("plain")
	k.turned(Transform3D(Basis.IDENTITY, at), [[0.074, 0.037, Color(0.20, 0.10, 0.06)], [0.098, 0.039, col * 0.55], [0.101, 0.044, Color(0.16, 0.15, 0.20)], [0.093, 0.043, col * 1.15], [0.0, 0.039, col * 0.72]], 7, true, false)
	var out := Vector3(cos(turn), 0, sin(turn))
	k.tube([at + out * 0.040 + Vector3(0, 0.082, 0), at + out * 0.070 + Vector3(0, 0.078, 0), at + out * 0.074 + Vector3(0, 0.040, 0), at + out * 0.038 + Vector3(0, 0.022, 0)], 0.0075, col, 3)


## The cup: two handles, a knop on the stem, and a plate with a name on its foot.
func _trophy(at: Vector3) -> void:
	var k := _kit("plain")
	var gold := Color(1.12, 0.78, 0.24)
	var wood := Color(0.24, 0.15, 0.12)
	k.turned(Transform3D(Basis.IDENTITY, at), [[0.292, 0.084, gold * 0.32], [0.312, 0.096, gold * 1.5], [0.298, 0.087, gold * 0.8], [0.235, 0.082, gold * 1.15], [0.172, 0.022, gold * 0.6], [0.140, 0.028, gold * 1.4], [0.115, 0.014, gold * 0.7],
		[0.074, 0.054, gold], [0.070, 0.062, wood * 1.4], [0.0, 0.073, wood * 0.8]], 8, true, false)
	for s: float in [-1.0, 1.0]:
		k.tube([at + Vector3(0.080 * s, 0.284, 0), at + Vector3(0.125 * s, 0.300, 0), at + Vector3(0.142 * s, 0.262, 0), at + Vector3(0.118 * s, 0.212, 0), at + Vector3(0.064 * s, 0.206, 0)], 0.0100, gold * 1.05, 3)
	k.face(at + Vector3(-0.034, 0.058, 0.068), at + Vector3(0.034, 0.058, 0.068), at + Vector3(0.034, 0.020, 0.072), at + Vector3(-0.034, 0.020, 0.072), gold * 1.5)


## A picture `wide` across, in a mitred frame. `turn` faces it into the room; one
## that is `stood` up has a strut behind it, one that hangs has a cord and a nail.
func _picture(what: String, at: Vector3, wide: float, frame: float, wood: Color, turn: Basis, stood := false) -> void:
	var half := Vector2(wide, wide / HutPrints.SHAPE[what]) * 0.5
	var k := _kit("pine")
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
	_kit(what).face(place.call(-half.x, half.y, 0.008), place.call(half.x, half.y, 0.008), place.call(half.x, -half.y, 0.008), place.call(-half.x, -half.y, 0.008), Color(1.0, 1.0, 1.0))
	var corner: Array[Vector2] = [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]
	for i in 4:
		var p := corner[i]
		var q := corner[(i + 1) % 4]
		var rim := [half * p, half * q, (half + Vector2.ONE * frame) * q, (half + Vector2.ONE * frame) * p]
		var light: float = [1.22, 0.92, 0.70, 1.02][i]
		var uv := Vector2(k.rng.randf(), k.rng.randf())
		var long := (rim[2] as Vector2).distance_to(rim[3]) / k.span.x
		# The face of this side, then its edge back to the wall.
		var first := k.verts.size()
		k.face(place.call(rim[3].x, rim[3].y, 0.026), place.call(rim[2].x, rim[2].y, 0.026), place.call(rim[1].x, rim[1].y, 0.014), place.call(rim[0].x, rim[0].y, 0.014), wood * light)
		k.face(place.call(rim[3].x, rim[3].y, -0.012), place.call(rim[2].x, rim[2].y, -0.012), place.call(rim[2].x, rim[2].y, 0.026), place.call(rim[3].x, rim[3].y, 0.026), wood * light * 0.62)
		for j in 8:
			k.uvs[first + j] = uv + Vector2(long if j % 4 in [1, 2] else 0.0, (0.07 if j % 4 > 1 else 0.0) + 0.07 * (j / 4))
	if stood:
		k.timber(place.call(0, half.y * 0.5, -0.012), Vector3(at.x, 0, at.z) + turn * Vector3(0, 0, -half.y * 0.9) * Vector3(1, 0, 1) + Vector3(0, at.y - half.y - frame, 0), Vector2(0.05, 0.008), wood * 0.5, 0.0, 1.0, 0)
		return
	var iron := _kit("plain")
	var nail: Vector3 = place.call(0.0, half.y + frame + 0.085, 0.004)
	for s: float in [-1.0, 1.0]:
		var tie: Vector3 = place.call(half.x * 0.72 * s, half.y + frame * 0.6, -0.004)
		var down := turn * Vector3(0, -0.005, 0)
		iron.face(tie if s < 0.0 else nail, nail if s < 0.0 else tie, (nail if s < 0.0 else tie) + down, (tie if s < 0.0 else nail) + down, Color(0.30, 0.23, 0.16))
	iron.box(nail, Vector3(0.014, 0.014, 0.030), IRON * 2.2, turn)
	_against(at, turn, half + Vector2.ONE * frame)


## The shadow something flat throws on the logs behind it, a little below it.
func _against(at: Vector3, turn: Basis, half: Vector2) -> void:
	_smudge(at + turn * Vector3(0.015, -0.035, -0.022), turn * Vector3(half.x * 1.55, 0, 0), turn * Vector3(0, -half.y * 1.55, 0), Color.WHITE)


# --- Window -----------------------------------------------------------------

const CLOTH := -4.25        ## How far left the curtains hang.


func _window() -> void:
	var z0 := -WINDOW.position.x     # `along` runs towards -Z on this wall
	var z1 := -WINDOW.end.x
	var y0 := WINDOW.position.y
	var y1 := WINDOW.end.y
	var mid := Vector3(-HALF.x, (y0 + y1) * 0.5, (z0 + z1) * 0.5)
	var bay := (z0 - z1) / 3.0
	var ym := y0 + 0.92
	var glass := -HALF.x - 0.10
	# The glass: two panes to each of three sashes, set deep in the wall.
	var panes := MeshKit.new()
	for i in 3:
		for q: Vector2 in [Vector2(y1 - 0.036, ym + 0.008), Vector2(ym - 0.008, y0 + 0.046)]:
			var a := z0 - bay * i - (0.068 if i else 0.038)
			var b := z0 - bay * (i + 1) + (0.068 if i < 2 else 0.038)
			panes.sheet(Vector3(glass, q.x, a), Vector3(0, 0, b - a), Vector3(0, q.y - q.x, 0), 1, 1, Color.WHITE)
	_panes.append(_pane(mid, Vector3.FORWARD, Vector2(4.7, 2.64)))
	_mesh(panes, _panes[-1])
	var pine := _kit("pine")
	var raw := Color(1.06, 0.98, 0.88)
	var paint := Color(0.26, 0.42, 0.34)          # what is left of a coat of green
	# Lining through the thickness of the wall, casing over the logs, a deep sill.
	var deep := glass * 0.5 - 0.02 - 4.36 * 0.5
	pine.timber(Vector3(deep, y0, z0 + 0.015), Vector3(deep, y1, z0 + 0.015), Vector2(0.03, 0.26), raw * 0.72, 0.0, 0.7, 0, 7)
	pine.timber(Vector3(deep, y0, z1 - 0.015), Vector3(deep, y1, z1 - 0.015), Vector2(0.03, 0.26), raw * 0.72, 0.0, 0.7, 0, 13)
	pine.timber(Vector3(deep, y1 + 0.015, z0), Vector3(deep, y1 + 0.015, z1), Vector2(0.26, 0.03), raw * 0.55, 0.0, 0.7, 0, 14)
	for z: float in [z0 + 0.075, z1 - 0.075]:
		pine.timber(Vector3(-4.36, y0 - 0.02, z), Vector3(-4.36, y1 + 0.08, z), Vector2(0.14, 0.05), raw, 0.012, 0.75, 0, 1)
	pine.timber(Vector3(-4.35, y1 + 0.14, z0 + 0.20), Vector3(-4.35, y1 + 0.14, z1 - 0.20), Vector2(0.075, 0.15), raw * 1.04, 0.016)
	pine.timber(Vector3(-4.415, y0 - 0.028, z0 + 0.20), Vector3(-4.415, y0 - 0.028, z1 - 0.20), Vector2(0.39, 0.055), raw * 1.12, 0.014)
	pine.timber(Vector3(-4.36, y0 - 0.11, z0 + 0.14), Vector3(-4.36, y0 - 0.11, z1 - 0.14), Vector2(0.045, 0.11), raw * 0.82, 0.008)
	for z: float in [z0 + 0.075, z1 - 0.075]:             # pegs where they are joined
		for y: float in [y1 + 0.11, y1 + 0.17]:
			pine.stud(Vector3(-4.309, y, z), Vector3.RIGHT, 0.024, raw * 0.5)
	# Sashes, with mullions standing proud between them.
	var iron := _kit("plain")
	for i: int in [1, 2]:
		iron.timber(Vector3(-4.525, y0, z0 - bay * i), Vector3(-4.525, y1, z0 - bay * i), Vector2(0.060, 0.12), paint * 0.95, 0.010, 0.8, 0, 1)
	for i in 3:
		var a := z0 - bay * i - (0.03 if i else 0.0)
		var b := z0 - bay * (i + 1) + (0.03 if i < 2 else 0.0)
		for z: float in [a - 0.024, b + 0.024]:
			iron.timber(Vector3(-4.565, y0, z), Vector3(-4.565, y1, z), Vector2(0.048, 0.045), paint, 0.008, 0.75, 0, 1)
		for q: Vector2 in [Vector2(y0 + 0.030, 0.060), Vector2(ym, 0.034), Vector2(y1 - 0.024, 0.048)]:
			iron.timber(Vector3(-4.564, q.x, a), Vector3(-4.564, q.x, b), Vector2(0.045, q.y), paint, 0.008, 0.75, 0, 2)
	# The middle one opens: hinges and a brass latch.
	var brass := Color(1.02, 0.74, 0.32)
	for y: float in [y0 + 0.25, y1 - 0.25]:
		iron.box(Vector3(-4.535, y, z0 - bay - 0.052), Vector3(0.012, 0.09, 0.035), IRON * 1.6)
	var hand := Vector3(-4.532, y0 + 0.62, z0 - bay * 2.0 + 0.054)
	iron.box(hand, Vector3(0.010, 0.10, 0.030), brass * 0.8)
	iron.tube([hand + Vector3(0.006, 0.02, 0), hand + Vector3(0.034, 0.02, 0), hand + Vector3(0.036, 0.012, 0.075)], 0.008, brass)
	_banked(glass, z0, bay, y0 + 0.052, ym + 0.014, y1 - 0.045)
	_curtains(z0, z1, y1)
	_bench()
	_telescope(Vector3(-3.50, 1.18, 2.00))


## Snow lying against the glass outside, and icicles hanging from the eaves.
func _banked(glass: float, z0: float, bay: float, low: float, bar: float, high: float) -> void:
	var snow := _kit("snow")
	var dice := RandomNumberGenerator.new()
	dice.seed = 9
	var white := Color(0.96, 1.10, 1.32)
	var blue := Color(0.62, 0.80, 1.12)
	for i in 3:
		var a := z0 - bay * i - 0.06
		var b := z0 - bay * (i + 1) + 0.06
		var rows: Array[PackedVector3Array] = [[], [], []]
		for j in 10:
			var t := j / 9.0
			var corner := absf(t - (0.5 + 0.12 * (i - 1))) * 2.0
			var top := 0.035 + 0.115 * corner * corner + dice.randf_range(-0.012, 0.014)
			var z := lerpf(a, b, t)
			rows[0].append(Vector3(glass + 0.003, low + top, z))
			rows[1].append(Vector3(glass + 0.016, low + top * 0.62 - 0.004, z))
			rows[2].append(Vector3(glass + 0.018, low - 0.02, z))
		snow.drape(rows, [white, white, blue] as Array[Color], true)
		# A little drift in the corners of the upper panes.
		for s: float in [1.0, -1.0]:
			var c := a if s > 0.0 else b
			var wide := dice.randf_range(0.13, 0.26)
			var tall := dice.randf_range(0.05, 0.09)
			var p := [Vector3(glass + 0.010, bar + tall, c), Vector3(glass + 0.012, bar + tall * 0.3, c - wide * 0.5 * s), Vector3(glass + 0.012, bar - 0.01, c - wide * s), Vector3(glass + 0.012, bar - 0.01, c)]
			var f := snow.verts.size()
			for q in 4:
				snow.vert(p[q], [white, white, blue, blue][q])
			for t: Array in [[0, 1, 3], [1, 2, 3]]:
				if s > 0.0:
					snow.tri(f + t[0], f + t[1], f + t[2])
				else:
					snow.tri(f + t[0], f + t[2], f + t[1])
		for j in dice.randi_range(3, 5):
			var z := lerpf(a, b, dice.randf_range(0.04, 0.96))
			var r := dice.randf_range(0.007, 0.013)
			var f := snow.vert(Vector3(glass + 0.006, high + 0.01, z + r), white)
			snow.vert(Vector3(glass + 0.006, high + 0.01, z - r), white)
			snow.vert(Vector3(glass + 0.006, high - dice.randf_range(0.05, 0.15), z), blue)
			snow.tri(f, f + 1, f + 2)


## Heavy check curtains on rings, tied back at each side.
func _curtains(z0: float, z1: float, y1: float) -> void:
	var iron := _kit("plain")
	var y := y1 + 0.27
	iron.tube([Vector3(CLOTH, y, z0 + 0.50), Vector3(CLOTH, y, z1 - 0.50)], 0.017, Color(0.62, 0.42, 0.24), 5)
	for s: float in [1.0, -1.0]:
		var tip := Vector3(CLOTH, y, z0 + 0.50 if s > 0.0 else z1 - 0.50)
		iron.turned(Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * s), tip), [[0.050, 0.006, IRON * 1.8], [0.028, 0.026, IRON * 1.7], [0.0, 0.016, IRON * 1.3]], 6, true, false)
	for z: float in [z0 + 0.44, (z0 + z1) * 0.5, z1 - 0.44]:
		iron.tube([Vector3(-4.42, y + 0.02, z), Vector3(CLOTH, y - 0.012, z)], 0.012, IRON * 1.1)
	var cloth := _kit("wool")
	# [height, how wide, how deep the folds are, how far it is pulled aside]
	var fall := [[y - 0.045, 1.0, 0.020, 0.0], [2.36, 0.96, 0.030, 0.0], [2.0, 0.78, 0.036, 0.04], [1.66, 0.44, 0.026, 0.11], [1.54, 0.42, 0.024, 0.11], [1.26, 0.66, 0.040, 0.07], [0.92, 0.80, 0.046, 0.04], [0.655, 0.86, 0.050, 0.03], [0.65, 0.86, 0.056, 0.03], [0.59, 0.87, 0.056, 0.03]]
	for s: float in [1.0, -1.0]:
		var home := z0 + 0.19 if s > 0.0 else z1 - 0.19
		var rows: Array[PackedVector3Array] = []
		for q: Array in fall:
			var line := PackedVector3Array()
			for i in 13:
				var t := i / 12.0 - 0.5
				var bump := (0.5 + 0.5 * absf(sin(i * 2.1 + s))) * (1.0 if i % 2 else -1.0)
				line.append(Vector3(CLOTH + 0.085 * smoothstep(1.40, 0.95, q[0]) + q[2] * bump, q[0], home + q[3] * s - t * 0.46 * q[1]))
			rows.append(line)
		var hem: Array[Color] = [Color(1, 1, 1), Color(1, 1, 1), Color(0.95, 0.95, 0.95), Color(0.62, 0.62, 0.62), Color(0.60, 0.60, 0.60), Color(0.92, 0.92, 0.92), Color(0.95, 0.95, 0.95), Color(0.92, 0.92, 0.92), Color(0.50, 0.50, 0.50), Color(0.72, 0.72, 0.72)]
		cloth.drape(rows, hem, true, func(i: int, _p: Vector3) -> float: return 1.18 if i % 2 else 0.50, Vector2(0.3, 0.1))
		# The tie, hooked to the wall.
		var band: Array[PackedVector3Array] = [[], []]
		for i in 5:
			var t := i / 4.0 - 0.5
			for j in 2:
				band[j].append(Vector3(CLOTH + 0.044 - 0.075 * absf(t) * absf(t) * 4.0, 1.635 - 0.075 * j - 0.03 * t * s, home + 0.11 * s - t * 0.25))
		iron.drape(band, [Color(0.60, 0.44, 0.16), Color(0.42, 0.30, 0.11)] as Array[Color], true)
		for i in 5:
			var at := Vector3(CLOTH, y - 0.012, home + (i / 4.0 - 0.5) * 0.41)
			iron.hoop(at, Vector3(0.0, 0.0, 1.0), 0.030, 0.007, Color(0.86, 0.62, 0.28), 6, 2)


## Two boards on splayed legs, pegged through, with a blanket thrown over.
func _bench() -> void:
	var pine := _kit("pine")
	var wood := Color(0.86, 0.80, 0.72)
	var x := -4.02
	for e: float in [-1.0, 1.0]:
		pine.timber(Vector3(x + 0.110 * e, 0.44, 1.50 + 0.012 * e), Vector3(x + 0.110 * e, 0.44, -1.20 + 0.010 * e), Vector2(0.208, 0.062), wood * (1.0 + 0.05 * e), 0.014, 1.0, 3, 1)
	var cut := _kit("cut")
	for z: float in [1.18, -0.90]:
		for e: float in [-1.0, 1.0]:
			pine.timber(Vector3(x + 0.19 * e, 0.0, z + 0.05 * signf(z)), Vector3(x + 0.11 * e, 0.41, z), Vector2(0.10, 0.075), wood * 0.78, 0.012, 0.65, 0)
			cut.box(Vector3(x + 0.11 * e, 0.471, z), Vector3(0.048, 0.008, 0.055), Color(1.25, 1.15, 1.0))
		pine.timber(Vector3(x - 0.15, 0.20, z + 0.02 * signf(z)), Vector3(x + 0.15, 0.20, z + 0.02 * signf(z)), Vector2(0.035, 0.06), wood * 0.65, 0.0, 1.0, 0)
	pine.timber(Vector3(x, 0.20, 1.24), Vector3(x, 0.20, -0.96), Vector2(0.04, 0.07), wood * 0.70, 0.008)
	# The blanket: folded once, one corner slipping off the front.
	var wool := _kit("blanket")
	var rows: Array[PackedVector3Array] = [[], [], [], [], [], [], []]
	for i in 9:
		var t := i / 8.0
		var z := lerpf(1.10, 0.28, t)
		var puff := 0.012 * sin(i * 2.4) + 0.010 * sin(i * 1.1)
		var slip := 0.06 * t + 0.10 * t * t
		var line := [Vector3(x - 0.22, 0.50 + puff, z), Vector3(x - 0.05, 0.528 + puff, z + 0.01), Vector3(x + 0.16, 0.522 - puff, z), Vector3(x + 0.232, 0.500 + puff * 0.5, z - 0.005),
			Vector3(x + 0.246 + puff * 0.4, 0.40, z), Vector3(x + 0.250 + 0.022 * sin(i * 1.9), 0.31 - slip * 0.6, z + 0.006), Vector3(x + 0.256 + 0.030 * sin(i * 1.9), 0.235 - slip, z + 0.012)]
		for j in 7:
			rows[j].append(line[j])
	wool.drape(rows, [Color(0.75, 0.75, 0.75), Color(1.08, 1.08, 1.08), Color(1.10, 1.10, 1.10), Color(1.0, 1.0, 1.0), Color(0.80, 0.80, 0.80), Color(0.82, 0.82, 0.82), Color(0.78, 0.78, 0.78)] as Array[Color], true,
		func(i: int, _p: Vector3) -> float: return 1.0 + 0.14 * sin(i * 1.9), Vector2(0, 0.02))
	for i in 17:                 # fringe
		var t := (i + 0.5) / 17.0 * 8.0
		var j := int(t)
		var p := rows[6][j].lerp(rows[6][mini(j + 1, 8)], t - j)
		wool.face(p + Vector3(0, 0.004, 0.013), p + Vector3(0, 0.004, -0.013), p + Vector3(0.006, -0.048, -0.007), p + Vector3(0.006, -0.048, 0.009), Color(0.92, 0.88, 0.78))
		for q in 4:
			wool.uvs[-1 - q] = Vector2(0.5, 0.02)
	for e: float in [1.112, 0.268]:       # the side edge, so it has some thickness
		var s := signf(e - 0.6)
		var lo := Vector3(x - 0.22, 0.474, e)
		var up := Vector3(0, 0.040, 0)
		wool.face(lo + up + (Vector3.ZERO if s > 0.0 else Vector3(0.45, 0, 0)), lo + up + (Vector3(0.45, 0, 0) if s > 0.0 else Vector3.ZERO), lo + (Vector3(0.45, 0, 0) if s > 0.0 else Vector3.ZERO), lo + (Vector3.ZERO if s > 0.0 else Vector3(0.45, 0, 0)), Color(0.55, 0.52, 0.48))
	blob(Vector3(-4.0, 0, 0.15), Vector2(1.2, 3.4))


## A brass telescope on a tripod, turned on the mountain.
func _telescope(hub: Vector3) -> void:
	var k := _kit("plain")
	var brass := Color(1.02, 0.72, 0.30)
	var hide := Color(0.20, 0.13, 0.10)
	var aim := Vector3(-0.80, 0.12, -0.55).normalized()
	var side := aim.cross(Vector3.UP).normalized()
	var at := Transform3D(Basis(side, aim, side.cross(aim)), hub + Vector3(0, 0.09, 0))
	k.turned(at, [[0.50, 0.050, Color(0.42, 0.62, 0.95)], [0.498, 0.062, IRON], [0.37, 0.060, IRON * 0.9], [0.365, 0.048, brass], [0.07, 0.048, brass], [0.065, 0.054, brass * 1.3], [0.035, 0.054, brass * 1.3], [0.030, 0.038, hide],
		[-0.17, 0.038, hide], [-0.175, 0.042, brass * 1.3], [-0.20, 0.042, brass], [-0.205, 0.027, brass], [-0.31, 0.027, brass * 0.9], [-0.315, 0.036, IRON], [-0.35, 0.030, IRON * 0.8]], 8)
	k.turned(Transform3D(Basis(aim, side, aim.cross(side)), at.origin - aim * 0.12 - Vector3(0, 0.02, 0)), [[0.075, 0.018, brass * 1.2], [0.055, 0.020, brass * 1.2], [-0.055, 0.020, brass], [-0.075, 0.018, brass]], 6)   # focusing wheel
	k.turned(Transform3D(Basis.IDENTITY, hub), [[0.045, 0.026, brass], [0.0, 0.028, brass * 0.8], [-0.02, 0.062, IRON * 1.3], [-0.055, 0.066, IRON]], 7)
	var pine := _kit("pine")
	var knees := PackedVector3Array()
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		var out := Vector3(cos(a), 0, sin(a))
		var top := hub + out * 0.050 + Vector3(0, -0.05, 0)
		var foot := Vector3(hub.x, 0.0, hub.z) + out * 0.40
		var knee := top.lerp(foot, 0.52)
		pine.timber(top, knee, Vector2(0.050, 0.026), Color(0.78, 0.62, 0.46), 0.0, 1.0, 0)
		pine.timber(top.lerp(foot, 0.46), foot + Vector3(0, 0.06, 0), Vector2(0.030, 0.022), Color(0.90, 0.74, 0.56), 0.0, 1.0, 0)
		k.box(knee, Vector3(0.050, 0.035, 0.050), brass * 0.9, Basis(Vector3.UP, -a))
		k.tube([foot + Vector3(0, 0.07, 0), foot], 0.017, IRON * 1.2, 4, 0.35)
		knees.append(top.lerp(foot, 0.62))
	for i in 3:
		k.tube([knees[i], Vector3(hub.x, knees[i].y - 0.02, hub.z)], 0.006, brass * 0.7, 3)
	blob(Vector3(hub.x, 0, hub.z), Vector2(0.9, 0.9))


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
	# Stained dark, half-lapped at the corners and pegged.
	var pine := _kit("pine")
	var stain := Color(0.66, 0.40, 0.28)
	for s: float in [-1.0, 1.0]:
		pine.timber(c + Vector3(-1.07, 0.79 * s, 0.015), c + Vector3(1.07, 0.79 * s, 0.015), Vector2(0.075, 0.105), stain, 0.012, 0.9, 3, 2)
		pine.timber(c + Vector3(1.005 * s, 0.75, 0.010), c + Vector3(1.005 * s, -0.75, 0.010), Vector2(0.070, 0.105), stain * 0.90, 0.012, 0.6, 0, 2)
		for e: float in [-1.0, 1.0]:
			pine.stud(c + Vector3(1.005 * s, 0.79 * e, 0.056), Vector3.BACK, 0.024, stain * 0.42)
	for i in HutPaint.CARDS.size():
		var tall := i == 6      # the championship's hangs beside the two rows
		var box := Vector2(0.40, 1.19) if tall else Vector2(0.44, 0.55)
		var k := MeshKit.new()
		k.sheet(Vector3(-box.x, box.y, 0) * 0.5, Vector3(box.x, 0, 0), Vector3(0, -box.y, 0), 2, 4 if tall else 2, Color.WHITE)
		var card := Node3D.new()
		add_child(card)
		_mesh(k, own_mat(HutPaint.get_tex("card%d" % i)), card)
		var pin := MeshKit.new()
		pin.box(Vector3(0, box.y * 0.5 - 0.035, 0.012), Vector3(0.035, 0.035, 0.03), [Color(0.95, 0.75, 0.15), Color(0.90, 0.15, 0.10)][i % 2])
		_mesh(pin, _mat("plain"), card)
		card.position = c + (Vector3(0.71, 0.0, 0.025) if tall else Vector3((i % 3) * 0.475 - 0.705, 0.325 - (i / 3) * 0.65, 0.025))
		card.rotation.z = [0.03, -0.025, 0.04, -0.04, 0.02, -0.03, 0.012][i]
		cards.append(card)
	_lamp(Vector3(2.80, 2.42, -2.80), 2.87)


## Horizontal rails with six boards between the pegs.
func _rack() -> void:
	var pine := _kit("pine")
	var stain := Color(0.70, 0.56, 0.45)
	var x := RACK_X + 0.13
	for s: float in [-1.0, 1.0]:
		var z := RACK_Z + 1.60 * s
		pine.timber(Vector3(x + 0.03, 0, z), Vector3(x + 0.03, 1.86, z), Vector2(0.115, 0.08), stain * 0.86, 0.012, 0.6, 2, 4)
		pine.timber(Vector3(RACK_X - 0.17, 0.09, z), Vector3(RACK_X + 0.16, 0.09, z), Vector2(0.09, 0.075), stain * 0.75, 0.010, 1.0, 1, 0)      # a foot under the shelf
	for y: float in [0.62, 1.72]:
		pine.timber(Vector3(x - 0.035, y, RACK_Z - 1.75), Vector3(x - 0.035, y, RACK_Z + 1.75), Vector2(0.065, 0.125), stain, 0.014, 0.85, 3, 2)
		for i in 7:         # whittled pegs, tilted up a little so that nothing slides off
			var z := RACK_Z + (i - 3) * 0.56
			var tone := stain * (1.18 + 0.10 * sin(i * 2.1 + y))
			pine.turned(Transform3D(Basis(Vector3.BACK, PI * 0.5 - 0.18), Vector3(x - 0.05, y, z)), [[0.206, 0.020, tone * 1.15], [0.0, 0.028, tone * 0.8]], 5, true, false)
		for s: float in [-1.0, 1.0]:
			for e: float in [-1.0, 1.0]:
				pine.stud(Vector3(x - 0.071, y + 0.030 * e, RACK_Z + 1.60 * s + 0.018 * e), Vector3.LEFT, 0.024, stain * 0.42)
	# The shelf is two boards, worn pale along the front by the boards on it.
	for i in 2:
		pine.timber(Vector3(RACK_X - 0.09 + 0.172 * i, 0.155, RACK_Z - 1.75), Vector3(RACK_X - 0.09 + 0.172 * i, 0.155, RACK_Z + 1.75), Vector2(0.164, 0.045), stain * (1.04 - 0.16 * i), 0.012, 0.9, 3, 1 | 2 * i)
	blob(Vector3(RACK_X - 0.05, 0, RACK_Z), Vector2(0.95, 4.2))
	# An iron arm on the beam holds the lamp clear of the boards.
	var iron := _kit("plain")
	var arm := Vector3(3.505, 2.64, -0.3)
	iron.box(arm + Vector3(0.006, 0, 0), Vector3(0.012, 0.18, 0.05), IRON * 1.2)
	iron.tube([arm + Vector3(0, 0.05, 0), arm + Vector3(0.12, 0.06, 0), arm + Vector3(0.155, 0.045, 0), arm + Vector3(0.155, 0.0, 0)], 0.009, IRON * 1.4, 4)
	iron.tube([arm + Vector3(0, -0.06, 0), arm + Vector3(0.10, 0.055, 0)], 0.007, IRON * 1.2, 3)
	_lamp(Vector3(3.66, 2.36, -0.3), 2.64)


## Where board `i` stands in the rack.
static func rack_at(i: int) -> Transform3D:
	return Transform3D(Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0)), Vector3(RACK_X + 0.02, 1.03, RACK_Z + (i - 2.5) * 0.56))


## A storm lantern hung on a chain from something at height `hook`: oil in the
## foot, a flame in the glass, wire round it, a cap to let the heat out.
func _lamp(at: Vector3, hook: float, fine := false) -> void:
	var k := _kit("plain")
	var iron := Color(0.23, 0.20, 0.20)
	var brass := Color(1.05, 0.70, 0.28)
	var n := 8 if fine else 6
	var stand := Transform3D(Basis.IDENTITY, at)
	k.turned(stand, [[0.178, 0.018, iron * 1.5], [0.146, 0.034, iron * 0.7], [0.122, 0.070, iron * 1.2], [0.092, 0.104, iron * 1.7], [0.086, 0.060, Color(0.90, 0.46, 0.16)]], n, true, false)
	k.turned(stand, [[-0.074, 0.052, iron * 2.0], [-0.088, 0.083, iron * 1.6], [-0.142, 0.078, iron * 0.8]], n)
	# Only the far side of the glass is there, lit through; the near side is open.
	var glass := [[0.088, 0.046, Color(1.30, 0.56, 0.24)], [0.020, 0.069, Color(1.70, 0.80, 0.50)], [-0.074, 0.048, Color(1.10, 0.38, 0.14)]]
	k.loft(glass.map(func(q: Array) -> Array: return [at + Vector3(0, q[0], 0), q[1], q[1], q[2]]), n, false, false, 0.0, true)
	k.turned(stand, [[-0.040, 0.016, brass], [-0.074, 0.030, brass * 0.7]], 5, true, false)
	k.turned(stand, [[0.052, 0.001, Color(4.0, 2.3, 0.8)], [-0.008, 0.022, Color(5.0, 3.9, 1.8)], [-0.042, 0.010, Color(2.0, 1.2, 1.3)]], 5, false, false)
	var bars := 4 if fine else 3
	for i in bars:
		var a := TAU * (i + 0.35) / bars
		var out := Vector3(cos(a), 0, sin(a))
		k.tube([at + out * 0.074 + Vector3(0, 0.098, 0), at + out * 0.083 + Vector3(0, 0.020, 0), at + out * 0.072 + Vector3(0, -0.080, 0)], 0.0045, iron * 1.3, 3)
	if fine:
		k.hoop(at + Vector3(0, 0.020, 0), Vector3.UP, 0.083, 0.0045, iron * 1.3, 8)
	k.hoop(at + Vector3(0, 0.135, 0), Vector3.BACK, 0.088, 0.0055, iron * 1.6, 5, 3, PI, TAU)
	k.hoop(at + Vector3(0, 0.236, 0), Vector3.RIGHT, 0.016, 0.005, iron * 2.0, 4)
	var low := at.y + 0.250
	if hook - low > 0.05:
		var chain := _kit("chain")
		for a: float in [0.0, 1.0, 2.0, 3.0]:
			var across := Vector3(cos(a * PI * 0.5), 0, sin(a * PI * 0.5)) * 0.022
			chain.sheet(Vector3(at.x, hook, at.z) - across * 0.5, across, Vector3(0, low - hook, 0), 1, 1, iron * 3.0, Vector2(1, roundf((hook - low) / 0.066)))
		k.turned(Transform3D(Basis.IDENTITY, Vector3(at.x, hook - 0.02, at.z)), [[0.025, 0.026, iron], [0.0, 0.012, iron * 1.5]], 5)
	_glow(at + Vector3(0, 0.01, 0), 0.55, Vector3(0.70, 0.40, 0.14))


# --- Door -------------------------------------------------------------------

## The way out: a plank door, opening on to the chosen slope.
func _doorway() -> void:
	var pine := _kit("pine")
	var wood := Color(0.80, 0.70, 0.60)
	var z := HALF.y - 0.04
	for s: float in [-1.0, 1.0]:
		pine.timber(Vector3(0.56 * s, 0, z), Vector3(0.56 * s, 2.14, z), Vector2(0.30, 0.13), wood, 0.016, 0.7, 0, 2)
	pine.timber(Vector3(-0.72, 2.189, z), Vector3(0.72, 2.189, z), Vector2(0.32, 0.19), wood * 1.08, 0.020)
	for s: float in [-1.0, 1.0]:
		for y: float in [2.15, 2.23]:
			pine.stud(Vector3(0.56 * s, y, z - 0.164), Vector3.FORWARD, 0.028, wood * 0.45)
	# A threshold hollowed by boots.
	var tread := func(p: Vector3) -> Color: return Color(1.0, 0.95, 0.88) * (0.62 + 0.62 * (1.0 - smoothstep(0.10, 0.42, absf(p.x))))
	pine.board(Vector3(0.50, 0.036, 3.62), Vector3(-1.0, 0, 0), Vector3(0, 0, -0.33), PackedFloat32Array([0.0, 0.2, 0.5, 0.8, 1.0]), Rect2(0.1, 0.2, 0.83, 0.5), tread)
	pine.board(Vector3(0.50, 0.036, 3.29), Vector3(-1.0, 0, 0), Vector3(0, -0.036, 0), PackedFloat32Array([0.0, 0.2, 0.5, 0.8, 1.0]), Rect2(0.1, 0.1, 0.83, 0.06), func(p: Vector3) -> Color: return tread.call(p) * 0.6)
	# Seen through the opening.
	var out := MeshKit.new()
	out.sheet(Vector3(3.2, 2.85, HALF.y + 1.6), Vector3(-6.4, 0, 0), Vector3(0, -3.6, 0), 1, 1, Color.WHITE)
	var m := _pane(Vector3(0, 1.05, HALF.y + 1.6), Vector3.LEFT, Vector2(6.4, 3.6))
	m.set_shader_parameter("deep", 0.0)
	m.set_shader_parameter("frost", 0.0)
	_panes.append(m)
	_mesh(out, m)
	door.position = Vector3(0.5, 0, HALF.y - 0.06)
	add_child(door)
	_leaf()
	# The keeper the latch drops into.
	var iron := _kit("plain")
	iron.box(Vector3(-0.512, 1.17, 3.386), Vector3(0.034, 0.075, 0.030), IRON * 1.5)
	_entrance(z)


## The door itself, hung on `door`: five planks, two ledges and a brace, long
## strap hinges bolted through, a thumb latch. The room is on its -Z side.
func _leaf() -> void:
	var planks := HutKit.new(31)
	planks.span = HutPaint.SPAN["roof"]
	var wide := [0.21, 0.18, 0.22, 0.19, 0.20]
	var x := 0.0
	for i in 5:
		var tone := Color(1.30, 1.28, 1.20) * ([1.0, 0.88, 1.06, 0.93, 1.02][i] as float)
		var proud := -0.004 * float(i % 2)
		planks.board(Vector3(x, 0.012, proud), Vector3(0, 2.08, 0), Vector3(-wide[i], 0, 0), PackedFloat32Array([0.0, 0.10, 0.26, 0.5, 0.75, 1.0]), Rect2(0.13 + i * 0.29, (i * 3 % 4) * 0.25, 2.08 / planks.span.x, 0.25),
			func(p: Vector3) -> Color:
				var hand := 1.0 + 0.22 * (1.0 - smoothstep(0.10, 0.42, Vector2(p.x + 0.88, p.y - 1.05).length()))     # rubbed by hands
				return tone * hand * (0.55 + 0.45 * smoothstep(0.0, 0.45, p.y)) * (0.82 if p.y > 2.0 else 1.0))
		x -= wide[i]
	planks.sheet(Vector3(-1, 2.1, 0.05), Vector3(1, 0, 0), Vector3(0, -2.1, 0), 1, 1, Color(0.5, 0.5, 0.6))
	planks.box(Vector3(-0.5, 1.05, 0.026), Vector3(0.998, 2.09, 0.044), Color(0.5, 0.45, 0.42))
	_mesh(planks, _mat("roof"), door)
	var pine := HutKit.new(32)
	pine.span = HutPaint.SPAN["pine"]
	var wood := Color(0.92, 0.80, 0.68)
	for y: float in [0.34, 1.76]:
		pine.timber(Vector3(-0.04, y, -0.018), Vector3(-0.96, y, -0.018), Vector2(0.030, 0.150), wood, 0.010, 0.85, 3, 0, 0.5)
	pine.timber(Vector3(-0.13, 0.425, -0.016), Vector3(-0.87, 1.675, -0.016), Vector2(0.026, 0.140), wood * 0.90, 0.008, 0.6, 0, 0, 0.5)
	_mesh(pine, _mat("pine"), door)
	var iron := HutKit.new(33)
	var bolt := IRON * 2.0
	for y: float in [0.34, 1.76]:
		# The strap narrows to a spearhead.
		var p := [[0.0, 0.034], [-0.10, 0.034], [-0.60, 0.020], [-0.66, 0.040], [-0.76, 0.002]]
		for i in 4:
			for face: float in [1.0]:
				iron.face(Vector3(p[i][0], y + p[i][1], -0.038), Vector3(p[i + 1][0], y + p[i + 1][1], -0.038), Vector3(p[i + 1][0], y - p[i + 1][1], -0.038), Vector3(p[i][0], y - p[i][1], -0.038), IRON * 1.25)
			iron.face(Vector3(p[i][0], y + p[i][1], -0.032), Vector3(p[i + 1][0], y + p[i + 1][1], -0.032), Vector3(p[i + 1][0], y + p[i + 1][1], -0.038), Vector3(p[i][0], y + p[i][1], -0.038), IRON * 2.0)
		for bx: float in [-0.07, -0.26, -0.45, -0.665]:
			iron.turned(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(bx, y, -0.037)), [[0.012, 0.008, bolt * 1.2], [0.0, 0.016, bolt * 0.8]], 5, true, false)
		iron.turned(Transform3D(Basis.IDENTITY, Vector3(0.006, y, -0.034)), [[0.062, 0.014, IRON * 1.5], [-0.062, 0.014, IRON]], 6)
	var brass := Color(0.95, 0.70, 0.34)
	iron.box(Vector3(-0.90, 1.06, -0.010), Vector3(0.060, 0.30, 0.010), IRON * 1.2)
	iron.tube([Vector3(-0.90, 1.17, -0.012), Vector3(-0.90, 1.15, -0.062), Vector3(-0.90, 0.99, -0.062), Vector3(-0.90, 0.96, -0.012)], 0.011, brass, 5)
	iron.box(Vector3(-0.90, 1.195, -0.030), Vector3(0.030, 0.008, 0.036), brass * 1.1)
	iron.box(Vector3(-0.895, 1.170, -0.026), Vector3(0.21, 0.024, 0.012), IRON * 1.7)
	_mesh(iron, _mat("plain"), door)


## What gets left at the door: snow, wet boot marks, boots, coats and the shovel.
func _entrance(z: float) -> void:
	var mat := _kit("mat")
	mat.patch(4, 3, Vector2(1, 1), func(q: Vector2) -> Vector3: return Vector3(lerpf(-0.50, 0.50, q.x), 0.012 + 0.010 * float(q.y == 0.0 or q.x == 1.0), lerpf(2.58, 3.18, q.y)), func(_p: Vector3) -> Color: return Color(0.86, 0.84, 0.82))
	for i in range(mat.verts.size()):
		mat.uvs[i] = Vector2(mat.verts[i].x + 0.5, (mat.verts[i].z - 2.58) / 0.6)
	var snow := _kit("snow")
	var white := Color(1.05, 1.20, 1.42)
	var blue := Color(0.55, 0.70, 0.98)
	for q: Array in [[-0.34, 3.235, 0.15, 0.040, 0.07], [0.08, 3.225, 0.21, 0.055, 0.085], [0.40, 3.22, 0.11, 0.032, 0.06], [0.22, 3.02, 0.07, 0.030, 0.05], [-0.16, 2.92, 0.05, 0.020, 0.04], [-0.62, 3.05, 0.06, 0.018, 0.045], [0.58, 2.86, 0.045, 0.014, 0.035]]:
		snow.lump(Vector3(q[0], 0.016, q[1]), Vector3(q[2], q[3], q[4]), white, blue, 6)
	# Boot marks in from the door, fainter with every step.
	for i in 9:
		var t := i / 8.0
		var at := Vector3(0.10, 0, 2.45).lerp(Vector3(0.62, 0, -0.10), t) + Vector3(0.115 if i % 2 else -0.115, 0, 0)
		var turn := Basis(Vector3.UP, -0.2 + (0.12 if i % 2 else -0.12))
		var c := Color.WHITE * lerpf(1.0, 0.30, t)
		for q: Array in [[Vector3(0, 0, -0.065), 0.075, 0.115], [Vector3(0, 0, 0.095), 0.062, 0.062]]:
			_smudge(at + turn * (q[0] as Vector3) + Vector3(0, 0.006, 0), turn * Vector3(q[1], 0, 0), turn * Vector3(0, 0, q[2]), c)
	for q: Array in [[0.30, 2.78, 0.44, 0.30], [-0.42, 2.92, 0.34, 0.26], [0.0, 2.55, 0.5, 0.22], [-0.70, 3.08, 0.2, 0.15]]:
		_smudge(Vector3(q[0], 0.006, q[1]), Vector3(q[2], 0, 0), Vector3(0, 0, q[3]), Color.WHITE * 0.9)
	_glow(Vector3(0.36, 0.008, 2.74), 0.16, Vector3(0.10, 0.12, 0.16), false)
	_glow(Vector3(-0.50, 0.008, 2.90), 0.12, Vector3(0.08, 0.10, 0.14), false)
	# Coats on their hooks.
	var pine := _kit("pine")
	pine.timber(Vector3(-1.38, 1.74, z - 0.075), Vector3(-2.70, 1.74, z - 0.075), Vector2(0.035, 0.13), Color(0.84, 0.72, 0.60), 0.010)
	var iron := _kit("plain")
	for i in 4:
		var x := -1.55 - i * 0.335
		var hook := Vector3(x, 1.72, z - 0.09)
		iron.box(hook + Vector3(0, 0.02, 0), Vector3(0.030, 0.070, 0.012), IRON * 1.3)
		iron.tube([hook + Vector3(0, 0.0, -0.005), hook + Vector3(0, -0.012, -0.055), hook + Vector3(0, 0.030, -0.080)], 0.007, IRON * 1.7, 4, 0.7)
	_coat(Vector3(-1.55, 1.715, z - 0.155), Color(0.09, 0.30, 0.20), Color(0.86, 0.50, 0.10), 0.80, 0.10)
	_coat(Vector3(-1.885, 1.715, z - 0.155), Color(0.74, 0.14, 0.09), Color(0.12, 0.12, 0.15), 0.70, -0.14)
	_coat(Vector3(-2.22, 1.715, z - 0.150), Color(0.13, 0.23, 0.50), Color(0.88, 0.80, 0.62), 0.76, 0.08)
	_scarf(Vector3(-2.555, 1.715, z - 0.155))
	# Boots under them, on a mat of their own.
	mat.board(Vector3(-2.50, 0.010, 2.98), Vector3(1.02, 0, 0), Vector3(0, 0, 0.36), PackedFloat32Array([0.0, 0.5, 1.0]), Rect2(0, 0, 1, 1), func(_p: Vector3) -> Color: return Color(0.55, 0.55, 0.60))
	for q: Array in [[-1.66, 3.16, 0.10, 0], [-1.82, 3.18, -0.06, 0], [-2.16, 3.14, 0.35, 1], [-2.30, 3.19, -0.12, 1]]:
		_boot(Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], 0.012, q[1])), [Color(0.46, 0.28, 0.15), Color(0.17, 0.19, 0.25)][q[3]], [Color(0.86, 0.80, 0.68), Color(0.70, 0.14, 0.10)][q[3]])
	_shovel(Vector3(-1.02, 0.0, z - 0.21))


## A ski jacket hung by its loop, facing the room. `hang` is its length, `turn`
## how it has swung round.
func _coat(at: Vector3, col: Color, trim: Color, hang: float, turn: float) -> void:
	var k := _kit("coat")
	var first := k.verts.size()
	# [height, half width, half depth, colour]
	var cut := [[-0.03, 0.055, 0.042, trim * 0.7], [-0.12, 0.150, 0.068, col], [-0.27, 0.166, 0.080, col], [-0.275, 0.166, 0.081, trim], [-0.36, 0.166, 0.082, trim], [-0.365, 0.166, 0.081, col * 0.9],
		[-hang + 0.05, 0.178, 0.088, col * 0.72], [-hang + 0.045, 0.184, 0.092, trim * 0.7], [-hang, 0.180, 0.090, trim * 0.55]]
	var rings := []
	var zip := PackedVector3Array()
	for q: Array in cut:
		rings.append([Vector3(0, q[0], 0), q[1], q[2], q[3]])
		if zip.is_empty() or zip[-1].y - q[0] > 0.08:
			zip.append(Vector3(0.0, q[0], -q[2] - 0.003))
	k.loft(rings, 8, true, true)
	k.tube(zip, 0.007, Color(0.78, 0.78, 0.80), 3)
	for s: float in [-1.0, 1.0]:
		var arm := PackedVector3Array([Vector3(0.115 * s, -0.095, 0.0), Vector3(0.185 * s, -0.20, -0.004), Vector3(0.208 * s, -0.42, -0.016), Vector3(0.196 * s, -0.60, -0.034)])
		k.tube(arm, 0.058, col * 0.90, 5, 0.78)
		k.tube([arm[3] + Vector3(0, 0.012, 0), arm[3] + Vector3(-0.002 * s, -0.045, -0.006)], 0.049, trim * 0.8, 5, 0.92)
		k.face(Vector3(0.135 * s + 0.035, -0.50, -0.080), Vector3(0.135 * s - 0.045, -0.485, -0.092), Vector3(0.135 * s - 0.045, -0.500, -0.094), Vector3(0.135 * s + 0.035, -0.515, -0.082), Color(0.10, 0.10, 0.12))     # pocket
		# Collar, standing open.
		k.face(Vector3(0.012, -0.095, -0.066), Vector3(0.075 * s, 0.022, -0.040), Vector3(0.092 * s, -0.030, -0.052), Vector3(0.055 * s, -0.115, -0.074), trim * 1.05) if s < 0.0 else k.face(Vector3(0.055 * s, -0.115, -0.074), Vector3(0.092 * s, -0.030, -0.052), Vector3(0.075 * s, 0.022, -0.040), Vector3(0.012, -0.095, -0.066), trim * 1.05)
	k.pose(first, Transform3D(Basis(Vector3.UP, turn), at))


## A long scarf thrown over the last hook, striped at its ends.
func _scarf(at: Vector3) -> void:
	var k := _kit("coat")
	var wool := Color(0.78, 0.56, 0.16)
	var navy := Color(0.12, 0.15, 0.30)
	for s: float in [-1.0, 1.0]:
		var long := 0.78 if s > 0.0 else 0.60
		var drop := [0.0, 0.10, long - 0.20, long - 0.195, long - 0.13, long - 0.125, long - 0.07, long - 0.065, long]
		for i in 8:
			var a := Vector3((0.012 + 0.030 * minf(i, 1)) * s + 0.006 * sin(i * 1.3), 0.02 - drop[i], -0.030 - 0.010 * s)
			var b := Vector3(0.042 * s + 0.006 * sin(i * 1.3 + 1.3), 0.02 - drop[i + 1], -0.030 - 0.010 * s)
			var w := Vector3(0.036, 0, 0.006)
			if i in [2, 4, 6]:        # nothing but the step from one colour to the next
				continue
			k.face(at + a + w, at + a - w, at + b - w, at + b + w, (navy if i in [3, 5] else wool) * (1.0 if s > 0.0 else 0.75))


## A snow boot standing up, its toe towards the room.
func _boot(xf: Transform3D, col: Color, lining: Color) -> void:
	var k := _kit("coat")
	var first := k.verts.size()
	k.loft([[Vector3(0, 0.292, 0.040), 0.046, 0.054, Color(0.05, 0.04, 0.04)], [Vector3(0, 0.300, 0.040), 0.060, 0.068, lining], [Vector3(0, 0.247, 0.037), 0.056, 0.064, lining * 0.6], [Vector3(0, 0.243, 0.036), 0.050, 0.060, col], [Vector3(0, 0.130, 0.022), 0.050, 0.066, col],
		[Vector3(0, 0.080, -0.028), 0.054, 0.118, col * 0.95], [Vector3(0, 0.036, -0.040), 0.057, 0.136, col * 0.85], [Vector3(0, 0.032, -0.040), 0.062, 0.144, Color(0.10, 0.09, 0.09)], [Vector3(0, 0.0, -0.040), 0.060, 0.140, Color(0.06, 0.05, 0.05)]], 6, true, false, 0.5)
	for i in 3:
		var lace := Vector3(0, 0.130 + i * 0.036, -0.052 + i * 0.011)
		k.face(lace + Vector3(0.028, 0.005, 0.006), lace + Vector3(-0.028, 0.005, 0.006), lace + Vector3(-0.028, -0.005, 0.0), lace + Vector3(0.028, -0.005, 0.0), Color(0.88, 0.83, 0.72))
	k.pose(first, xf)


## A wide scoop on a long shaft with a D-grip, leaning on the wall.
func _shovel(foot: Vector3) -> void:
	var red := Color(0.66, 0.15, 0.09)
	var k := _kit("plain")
	var pan := func(q: Vector2) -> Vector3:
		var x := (q.x - 0.5) * 2.0
		return foot + Vector3(-x * lerpf(0.185, 0.215, q.y), lerpf(0.42, 0.015, q.y), lerpf(0.075, -0.050, q.y * q.y) - 0.055 * x * x * (1.0 - 0.35 * q.y))
	k.patch(4, 4, Vector2(0.4, 0.4), pan, func(p: Vector3) -> Color: return Color(0.62, 0.62, 0.66) if p.y < 0.05 else red * (0.85 + 0.35 * smoothstep(0.10, 0.4, p.y)))
	k.patch(4, 4, Vector2(0.4, 0.4), func(q: Vector2) -> Vector3: return pan.call(Vector2(1.0 - q.x, q.y)) + Vector3(0, 0, 0.008), func(_p: Vector3) -> Color: return red * 0.45)
	var neck := foot + Vector3(0, 0.30, 0.040)
	var top := foot + Vector3(-0.055, 1.28, 0.120)
	k.tube([neck, neck.lerp(top, 0.13)], 0.024, red * 0.7, 6, 0.8)
	_kit("pine").tube([neck.lerp(top, 0.10), top], 0.0165, Color(1.12, 0.92, 0.70), 5)
	var up := (top - neck).normalized()
	k.tube([top - up * 0.02, top + Vector3(0.060, 0.040, 0), top + Vector3(0.056, 0.125, 0), top + Vector3(-0.060, 0.125, 0), top + Vector3(-0.062, 0.040, 0), top - up * 0.02], 0.0125, Color(0.14, 0.13, 0.15), 5)
	_kit("snow").lump(foot + Vector3(0.05, 0.045, -0.075), Vector3(0.10, 0.045, 0.035), Color(1.0, 1.14, 1.34), Color(0.7, 0.85, 1.1), 6)


# --- Clutter ----------------------------------------------------------------

## What people leave lying about.
func _clutter() -> void:
	_rug()
	_table(Vector3(-0.75, 0, -0.55))
	# A crate to sit on, and two under the notice board with the radio on them.
	_crate(Vector3(-2.2, 0.0, -0.75), 0.46, 0.25, [0.36, 0.34, 0.30], 1, Color(1.02, 1.00, 0.96))
	_crate(Vector3(3.85, 0.0, -2.95), 0.58, -0.12, [0.24, 0.27, 0.25, 0.24], 0, Color(1.12, 1.00, 0.82))
	_crate(Vector3(3.25, 0.0, -3.0), 0.50, 0.08, [0.33, 0.37, 0.30], 2, Color(0.78, 0.80, 0.80))
	_radio(Transform3D(Basis(Vector3.UP, 0.05), Vector3(3.22, 0.50, -2.96)))
	_pennants()
	# On the walls.
	var tilt := func(a: float) -> Basis: return Basis(Vector3.BACK, a)
	_picture("summit", Vector3(1.38, 1.98, -3.345), 0.46, 0.042, Color(0.58, 0.40, 0.29), tilt.call(0.035))
	_picture("lift", Vector3(1.51, 1.49, -3.345), 0.27, 0.030, Color(1.12, 0.94, 0.66), tilt.call(-0.028))
	_picture("map", Vector3(2.28, 1.62, 3.345), 0.66, 0.034, Color(0.74, 0.62, 0.50), Basis(Vector3.UP, PI) * (tilt.call(0.02) as Basis))
	_poster(Vector3(-3.42, 1.70, -3.355), 0.44)
	# A lamp over the middle of the room.
	_lamp(Vector3(0.7, 1.98, 0.3), 2.515, true)


## The ski poster has no frame: just pins, and corners that have curled.
func _poster(at: Vector3, wide: float) -> void:
	var tall: float = wide / HutPrints.SHAPE["poster"]
	var turn := Basis(Vector3.BACK, -0.022)
	var k := _kit("poster")
	var lines: Array[PackedVector3Array] = []
	for j in 5:
		var line := PackedVector3Array()
		for i in 4:
			var q := Vector2(i / 3.0, j / 4.0)
			var curl := 0.050 * pow(absf(q.x - 0.5) * 2.0, 3.0) * smoothstep(0.70, 1.0, q.y) + 0.007 * sin(q.y * 7.0 + q.x * 3.0)
			line.append(at + turn * Vector3((q.x - 0.5) * wide, (0.5 - q.y) * tall + curl * 0.4, curl))
		lines.append(line)
	var first := k.verts.size()
	k.drape(lines, [Color(0.98, 0.98, 0.98), Color(1.04, 1.03, 1.0), Color(0.98, 0.97, 0.95), Color(1.02, 1.0, 0.97), Color(0.86, 0.85, 0.84)] as Array[Color], true)
	for n in 20:
		k.uvs[first + n] = Vector2(n % 4 / 3.0, n / 4 / 4.0)
	for x: float in [-0.46, 0.46]:
		_kit("plain").box(at + turn * Vector3(x * wide, 0.475 * tall, 0.010), Vector3(0.018, 0.018, 0.014), Color(0.95, 0.72, 0.15), turn)
	_against(at, turn, Vector2(wide, tall) * 0.5)


## The rug: trodden pale where people cross it, rucked up on one side, with a
## corner that never lies down.
func _rug() -> void:
	var from := Vector3(-2.15, 0.010, -1.85)
	var size := Vector2(3.1, 2.1)
	var lie := func(q: Vector2) -> Vector3:
		var p := from + Vector3(q.x * size.x, 0, q.y * size.y)
		var fold := (p.x - 0.42 - 0.22 * (p.z + 0.8)) / 0.085
		p.y += 0.030 * exp(-fold * fold) * smoothstep(-1.45, -0.75, p.z)
		p.y += 0.060 * pow(maxf(q.x - 0.86, 0.0) / 0.14, 1.6) * pow(maxf(q.y - 0.74, 0.0) / 0.26, 1.6)
		p.x += 0.018 * sin(p.z * 5.0) * smoothstep(0.75, 1.0, q.x) - 0.014 * sin(p.z * 4.0) * smoothstep(0.2, 0.0, q.x)
		p.z += 0.016 * sin(p.x * 3.1 + 1.0) * smoothstep(0.6, 1.0, q.y)
		return p
	var wear := func(p: Vector3) -> Color:
		var near := Vector2((p.x - 0.15) * 1.1, (p.z + 0.5) * 0.7).length()
		var old := Color(1.12, 1.10, 1.08).lerp(Color(0.84, 0.82, 0.82), smoothstep(0.15, 1.15, near))
		var fold := (p.x - 0.42 - 0.22 * (p.z + 0.8)) / 0.085
		return old * (1.0 - 0.34 * exp(-(fold + 1.5) * (fold + 1.5)) * smoothstep(-1.45, -0.75, p.z)) * (1.0 + 0.16 * exp(-fold * fold))
	# Finer across the fold.
	var k := _kit("rug")
	var across := PackedFloat32Array([0.0, 0.125, 0.25, 0.375, 0.5, 0.625, 0.70, 0.75, 0.785, 0.82, 0.875, 0.93, 1.0])
	var lines: Array[PackedVector3Array] = []
	for j in 8:
		var line := PackedVector3Array()
		for x in across:
			line.append(lie.call(Vector2(x, j / 7.0)))
		lines.append(line)
	# The right half of the texture is the pattern worn thin: it goes where people cross.
	for i in across.size() - 1:
		var from_u := across[i] * 4.0
		var worn := from_u > 2.49 and from_u < 3.49
		var shift := 0.5 - 2.5 * 0.5 if worn else -0.5 * floorf(from_u + 0.01)
		var first := k.verts.size()
		for j in 8:
			for e in 2:
				var p := lines[j][i + e]
				k.vert(p, wear.call(p), Vector2(across[i + e] * 2.0 + shift, j / 7.0))
		for j in 7:
			var a := first + j * 2
			k.tri(a, a + 1, a + 3)
			k.tri(a, a + 3, a + 2)
	# Its thickness along the near side, and under the curled corner.
	for i in across.size() - 1:
		var a := lines[7][i]
		var b := lines[7][i + 1]
		k.face(a, b, Vector3(b.x, maxf(b.y - 0.014, 0.0), b.z), Vector3(a.x, maxf(a.y - 0.014, 0.0), a.z), Color(0.42, 0.40, 0.40))
	var tassel := _kit("fringe")
	for s: float in [-1.0, 1.0]:
		var i := 0 if s < 0.0 else across.size() - 1
		for j in 7:
			var a := lines[j + 1 if s < 0.0 else j][i]
			var b := lines[j if s < 0.0 else j + 1][i]
			var long := Vector3(0.115 * s, 0, 0)
			var first := tassel.verts.size()
			# From the end of the rug, down and out over the boards.
			tassel.face(b, a, Vector3(a.x, minf(a.y * 0.4 + 0.004, a.y), a.z) + long, Vector3(b.x, minf(b.y * 0.4 + 0.004, b.y), b.z) + long, Color(0.92, 0.88, 0.80))
			for n in 4:
				tassel.uvs[first + n].x = tassel.uvs[first + n].x * 0.5 + j * 0.5
	_smudge(Vector3(0.93, 0.004, 0.30), Vector3(0.36, 0, 0), Vector3(0, 0, 0.20), Color.WHITE)


## One slice of a big spruce with the bark still on, on three stubby legs.
func _table(at: Vector3) -> void:
	blob(at, Vector2(1.5, 1.3))
	var top := _kit("table")
	var bark := _kit("bark")
	var dice := RandomNumberGenerator.new()
	dice.seed = 41
	var n := 16
	var lines: Array[PackedVector3Array] = [[], [], []]
	var hub := top.vert(at + Vector3(0, 0.402, 0), Color(1.04, 1.02, 1.0), Vector2(0.5, 0.5))
	for i in n + 1:
		var a := TAU * i / n
		var r := 0.462 * (1.0 + 0.045 * sin(a * 3.0 + 0.6) + 0.030 * sin(a * 5.0) - (0.055 if i == 15 or i == 7 else 0.0))
		var d := Vector3(cos(a), 0, sin(a))
		lines[0].append(at + d * r + Vector3(0, 0.400, 0))
		lines[1].append(at + d * (r + 0.024) + Vector3(0, 0.375, 0))
		lines[2].append(at + d * (r - 0.012) + Vector3(0, 0.322, 0))
		top.vert(lines[0][i], Color(0.86, 0.80, 0.74), Vector2(0.5, 0.5) + Vector2(d.x, d.z) * r)
		if i:
			top.tri(hub, hub + i, hub + i + 1)
	for l in lines:
		l.reverse()
	bark.drape(lines, [Color(1.30, 1.22, 1.10), Color(1.0, 0.94, 0.86), Color(0.45, 0.42, 0.40)] as Array[Color], true)
	var pine := _kit("pine")
	for i in 3:
		var a := TAU * i / 3.0 + 0.52
		var out := Vector3(cos(a), 0, sin(a))
		pine.tube([at + out * 0.25 + Vector3(0, 0.34, 0), at + out * 0.29 + Vector3(0, 0.17, 0), at + out * 0.335], 0.052, Color(0.66, 0.52, 0.42), 6, 0.76)
	_mug(at + Vector3(0.24, 0.40, 0.14), Color(0.86, 0.82, 0.72), 0.5)
	_mug(at + Vector3(-0.27, 0.40, -0.08), Color(0.86, 0.40, 0.10), 2.6)
	# A magazine, left face up for whoever sits down next.
	var right := Vector3(0.90, 0, -0.44).normalized()
	var down := Vector3(-right.z, 0, right.x)
	var o := at + Vector3(-0.03, 0.414, 0.06) - right * 0.11 - down * 0.15
	_kit("cover").face(o, o + right * 0.22, o + right * 0.22 + down * 0.30 , o + down * 0.30, Color(1.05, 1.05, 1.05))
	var plain := _kit("plain")
	var low := Vector3(0, -0.012, 0)
	plain.face(o + down * 0.30, o + right * 0.22 + down * 0.30, o + right * 0.22 + down * 0.30 + low, o + down * 0.30 + low, Color(0.82, 0.80, 0.74))
	plain.face(o + right * 0.22 + down * 0.30, o + right * 0.22, o + right * 0.22 + low, o + right * 0.22 + down * 0.30 + low, Color(0.66, 0.64, 0.60))


## A slatted crate, its lid at height `size`. `rows` are the shares of its side
## taken by each slat, `mark` which stencil it carries.
func _crate(at: Vector3, size: float, turn: float, rows: Array, mark: int, tone: Color) -> void:
	blob(at, Vector2(size, size) * 1.9)
	var k := _kit("crate")
	var dice := k.rng
	var t := 0.017
	var gap := 0.016
	var high := size - t
	var half := size * 0.5
	var lit := func(p: Vector3) -> Color: return tone * (0.50 + 0.50 * smoothstep(0.0, size * 0.75, p.y))
	var strip := dice.randi_range(0, 3)
	var ends := PackedFloat32Array([0.0, 1.0])
	_kit("plain").box(at + Vector3(0, high * 0.5, 0), Vector3(size - t * 2.4, high - 0.012, size - t * 2.4), Color(0.085, 0.060, 0.050), Basis(Vector3.UP, turn))
	for f in 4:
		var b := Basis(Vector3.UP, turn + f * PI * 0.5)
		var x := half if f % 2 == 0 else half - t
		var y := high
		for r: float in rows:
			var tall := high * r - gap
			strip = (strip + dice.randi_range(1, 3)) % 4
			var shade := dice.randf_range(0.84, 1.12)
			var uv := Rect2(0.0, strip * 0.25, 1.0, 0.25) if dice.randf() < 0.5 else Rect2(1.0, strip * 0.25, -1.0, 0.25)
			var o := at + b * Vector3(-x + dice.randf_range(-0.004, 0.004), y, half)
			k.board(o, b * Vector3(x * 2.0, 0, 0), Vector3(0, -tall, 0), ends, uv, func(p: Vector3) -> Color: return lit.call(p) * shade)
			k.board(o - b * Vector3(0, 0, t), b * Vector3(x * 2.0, 0, 0), b * Vector3(0, 0, t), ends, Rect2(uv.position.x, uv.position.y + 0.02, uv.size.x, 0.03), func(p: Vector3) -> Color: return lit.call(p) * shade * 1.25)
			y -= high * r
		if f % 2:
			continue
		for s: float in [-1.0, 1.0]:      # battens up the corners, nailed through
			var w := 0.068
			var o := b * Vector3(s * (half - w * 0.5) + w * 0.5, high, half + t)
			var down := Vector3(0, 0.006 - high, 0)
			strip = (strip + 1) % 4
			k.board(at + o, down, b * Vector3(-w, 0, 0), ends, Rect2(0.0, strip * 0.25, 1.0, 0.25), func(p: Vector3) -> Color: return lit.call(p) * 0.90)
			k.board(at + o - b * Vector3(0, 0, t), down, b * Vector3(0, 0, t), ends, Rect2(0.0, strip * 0.25, 1.0, 0.05), func(p: Vector3) -> Color: return lit.call(p) * 0.55)
			k.board(at + o - b * Vector3(w, 0, 0), down, b * Vector3(0, 0, -t), ends, Rect2(0.0, strip * 0.25, 1.0, 0.05), func(p: Vector3) -> Color: return lit.call(p) * 0.55)
	# The lid.
	var b := Basis(Vector3.UP, turn)
	var z := -half
	for r: float in [0.27, 0.23, 0.26, 0.24]:
		var deep := size * r - gap * 0.6
		strip = (strip + dice.randi_range(1, 3)) % 4
		var shade := dice.randf_range(0.95, 1.20)
		var o := at + b * Vector3(-half - 0.004, size, z)
		var long := b * Vector3(size + 0.008, 0, 0)
		var worn := func(_p: Vector3) -> Color: return tone * shade
		k.board(o, long, b * Vector3(0, 0, deep), ends, Rect2(0.0, strip * 0.25, 1.0, 0.25), worn)
		k.board(o + b * Vector3(0, 0, deep), long, Vector3(0, -t, 0), ends, Rect2(0.0, strip * 0.25, 1.0, 0.04), func(_p: Vector3) -> Color: return tone * shade * 0.72)
		for s: float in [0.0, 1.0]:
			var e := o + long * s
			k.board(e + b * Vector3(0, 0, deep * s), b * Vector3(0, 0, deep * (1.0 - s * 2.0)), Vector3(0, -t, 0), ends, Rect2(0.1, strip * 0.25, 0.2, 0.05), func(_p: Vector3) -> Color: return tone * shade * 0.8)
		z += size * r
	# Sprayed on the widest slat, between the battens.
	var y0 := high * (1.0 - (rows[0] as float)) - gap * 0.2
	var tall := minf(high * (rows[1] as float) - gap, 0.095)
	var wide := tall * 4.0 * 0.94
	y0 -= (high * (rows[1] as float) - gap - tall) * 0.5
	_kit("stencil").board(at + b * Vector3(-wide * 0.5, y0, half + 0.003), b * Vector3(wide, 0, 0), Vector3(0, -tall, 0), ends, Rect2(0.0, mark / 3.0, 1.0, 1.0 / 3.0), func(_p: Vector3) -> Color: return Color.WHITE)


## A valve radio in red leathercloth, playing to itself.
func _radio(xf: Transform3D) -> void:
	var k := _kit("plain")
	var first := k.verts.size()
	var red := Color(0.62, 0.12, 0.09)
	k.timber(Vector3(-0.21, 0.138, 0), Vector3(0.21, 0.138, 0), Vector2(0.15, 0.25), red, 0.026)
	for x: float in [-0.15, 0.15]:
		k.box(Vector3(x, 0.007, 0.0), Vector3(0.05, 0.014, 0.11), Color(0.10, 0.09, 0.09))
	for x: float in [0.095, 0.165]:
		k.turned(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0.082, 0.078)), [[0.026, 0.020, Color(1.15, 1.05, 0.85)], [0.022, 0.024, Color(0.88, 0.78, 0.58)], [0.0, 0.026, Color(0.50, 0.42, 0.30)]], 7, true, false)
	k.tube([Vector3(-0.13, 0.258, 0), Vector3(-0.115, 0.312, 0), Vector3(0.115, 0.312, 0), Vector3(0.13, 0.258, 0)], 0.010, Color(0.17, 0.12, 0.10), 4)
	k.tube([Vector3(0.185, 0.25, -0.05), Vector3(0.420, 0.385, -0.06)], 0.0055, Color(1.0, 1.0, 1.05), 3, 0.6)      # folded over, clear of the notices
	k.box(Vector3(0.420, 0.386, -0.06), Vector3(0.012, 0.012, 0.012), Color(1.2, 1.2, 1.25))
	k.pose(first, xf)
	var face := _kit("radio")
	first = face.verts.size()
	face.sheet(Vector3(-0.182, 0.238, 0.0765), Vector3(0.364, 0, 0), Vector3(0, -0.200, 0), 1, 1, Color(0.92, 0.88, 0.80))
	var dial := Rect2(38.0 / 64.0, 4.0 / 40.0, 23.0 / 64.0, 13.0 / 40.0)
	face.board(Vector3(-0.182 + 0.364 * dial.position.x, 0.238 - 0.200 * dial.position.y, 0.0785), Vector3(0.364 * dial.size.x, 0, 0), Vector3(0, -0.200 * dial.size.y, 0), PackedFloat32Array([0.0, 1.0]), dial, func(_p: Vector3) -> Color: return Color(2.1, 1.75, 1.15))
	face.pose(first, xf)


## Pennants on a cord, slung from beam to beam along the back wall.
func _pennants() -> void:
	var cord := _kit("plain")
	var cloth := _kit("bunting")
	var kind := 0
	for q: Array in [[-4.36, -2.81, 4], [-2.59, -1.42, 3], [0.81, 3.29, 7], [3.51, 4.36, 2]]:
		var n: int = q[2]
		var slack := 0.045 * n
		var hang := func(t: float) -> Vector3: return Vector3(lerpf(q[0], q[1], t), 2.70 - slack * 4.0 * t * (1.0 - t) * 0.55, -3.29)
		for i in n:
			var a: Vector3 = hang.call(float(i) / n)
			var b: Vector3 = hang.call(float(i + 1) / n)
			var up := Vector3(0, 0.007, 0)
			cord.face(a + up, b + up, b - up, a - up, Color(0.62, 0.55, 0.42))
			var l := a.lerp(b, 0.10)
			var r := a.lerp(b, 0.90)
			var sway := 0.018 * sin(i * 2.3 + n)
			var mid := (l + r) * 0.5 + Vector3(0, -0.004, 0.022 + sway)
			var tip := (l + r) * 0.5 + Vector3(sway, -0.255, 0.012)
			var cell := Vector2(kind % HutPrints.FLAGS, kind / HutPrints.FLAGS % 2) * Vector2(1.0 / HutPrints.FLAGS, 0.5)
			kind = (kind + 3) % 8
			var first := cloth.verts.size()
			for v: Array in [[l, 0.03, 0.03, 0.90], [mid, 0.5, 0.03, 1.0], [tip, 0.5, 0.97, 1.0], [mid, 0.5, 0.03, 0.74], [r, 0.97, 0.03, 0.80], [tip, 0.5, 0.97, 0.74]]:
				cloth.vert(v[0], Color.WHITE * (v[3] as float), cell + Vector2(v[1], v[2]) * Vector2(1.0 / HutPrints.FLAGS, 0.5))
			cloth.tri(first, first + 1, first + 2)
			cloth.tri(first + 3, first + 4, first + 5)
