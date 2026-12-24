class_name GateChallenge
extends GameMode
## A slalom laid over the course. Missed gates cost time.

const PENALTY := 2.0
const HALF := 3.8             ## Half the gap between the poles.

var gates: Array[Vector2] = []    ## (s, u)
var hit := 0
var missed := 0
var _next := 0
var _flags: Array[MeshInstance3D] = []
var _marker := MeshInstance3D.new()


func setup() -> void:
	gates = lay(game.field.course)
	_build(game.view)


## Gates swing from side to side, further apart where the hill is quicker. They
## keep off ramps, their landings, side trails' mouths and tight set pieces.
static func lay(course: CourseDef) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = course.seed_value * 13
	var s := course.start_s + 75.0
	var side := 1.0
	while s < course.finish_s - 35.0:
		var swing := minf(CourseDef.key_at(course.width_keys, s) - HALF - 1.5, 7.0) * rng.randf_range(0.55, 0.95)
		# A bend is a turn in itself: ask for less there.
		swing *= 1.0 - 0.55 * clampf(absf(course.curvature_at(s)) / 0.007, 0.0, 1.0)
		var u := side * swing
		var ok := true
		for c in course.clear:
			ok = ok and (s < c.x or s > c.y)
		for r in course.ramps:
			ok = ok and (s < r.center_s - 12.0 or s > r.center_s + 62.0)
		if ok:
			out.append(Vector2(s, u))
			side = -side
			s += rng.randf_range(42.0, 54.0)
		else:
			s += 8.0
	return out


func _build(view: CourseView) -> void:
	var cloth := Materials.prop(0.25, 0.4)
	for i in gates.size():
		var poles := MeshKit.new()      # one each, so that only the near ones are drawn
		var c := Color(0.92, 0.14, 0.10) if i % 2 == 0 else Color(0.10, 0.36, 0.92)
		for side: float in [-1.0, 1.0]:
			var xf := view.frame(gates[i].x, gates[i].y + HALF * side)
			for k: float in [-0.45, 0.45]:
				poles.box(xf * Vector3(k, 0.7, 0), Vector3(0.08, 2.2, 0.08), c.darkened(0.25), xf.basis)
			# Cloth between the pair, slashed with white.
			for f: float in [1.0, -1.0]:
				var p := func(x: float, y: float) -> Vector3: return xf * Vector3(x * f, y, 0.02 * f)
				poles.face(p.call(-0.42, 1.7), p.call(0.42, 1.7), p.call(0.42, 1.18), p.call(-0.42, 1.18), c)
				poles.face(p.call(-0.42, 1.18), p.call(0.42, 1.18), p.call(0.42, 1.02), p.call(-0.42, 1.02), Color(0.96, 0.96, 0.94))
				poles.face(p.call(-0.42, 1.02), p.call(0.42, 1.02), p.call(0.42, 0.55), p.call(-0.42, 0.55), c)
		view.place(poles, cloth, Transform3D.IDENTITY)
		_flags.append(view.get_child(-1))
	# Bobbing pointer over the gate that comes next.
	var kit := MeshKit.new()
	kit.loft([[Vector3(0, 0.7, 0), 0.55, 0.55, Color(1.0, 0.85, 0.25)], [Vector3(0, -0.45, 0), 0.02, 0.02, Color(1.0, 0.50, 0.08)]], 4, true, false)
	_marker.mesh = kit.build()
	_marker.material_override = Materials.prop(1.0)
	game.stage.add_child(_marker)


## Whether gate `i` is drawn for someone standing at `eye`.
func shows(i: int, eye: Vector3) -> bool:
	var f := _flags[i]
	return eye.distance_to(f.global_transform * f.get_aabb().get_center()) < f.visibility_range_end


func reset() -> void:
	super()
	hit = 0
	missed = 0
	_next = 0
	_show()


func step(_dt: float) -> void:
	var seat: Seat = game.seats[0]
	while _next < gates.size() and seat.rider.progress.x >= gates[_next].x:
		var off := absf(seat.rider.progress.y - gates[_next].y)
		if off <= HALF:
			hit += 1
			seat.audio.play("gate", 0.5)
		else:
			missed += 1
			seat.hud.split("MISSED  +%.2f" % PENALTY, false)
			seat.audio.play("miss", 0.5)
		_next += 1
		_show()


func draw(_dt: float) -> void:
	if _marker.visible:
		_marker.rotation.y = game.now * 2.5
		_marker.position.y = _marker.get_meta("y") + 0.25 * sin(game.now * 5.0)


func _show() -> void:
	game.seats[0].hud.third = ["GATES", "%d/%d" % [hit, gates.size()]]
	_marker.visible = _next < gates.size()
	if _marker.visible:
		_marker.position = game.view.frame(gates[_next].x, gates[_next].y).origin + Vector3.UP * 3.4
		_marker.set_meta("y", _marker.position.y)


func time_for(seat: Seat) -> float:
	return super(seat) + missed * PENALTY


func crossed(seat: Seat) -> void:
	var total := seat.entry.time + missed * PENALTY
	var fresh := not watched and Records.submit(key, Session.course, total)
	seat.hud.new_best = fresh
	if fresh:
		seat.hud.best = total
	seat.hud.headline = Hud.clock(total)
	seat.hud.lines = [
		["NEW BEST TIME!" if fresh else "BEST " + Hud.clock(seat.hud.best), Hud.SUN],
		["CLEAN SHEET!  ALL %d GATES" % gates.size() if missed == 0 else "%d OF %d GATES   +%.0f SECONDS" % [hit, gates.size(), missed * PENALTY], Hud.ICE if missed == 0 else Hud.PAPER],
	]
	game.finish(seat)
