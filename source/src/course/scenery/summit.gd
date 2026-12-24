class_name Summit
extends RefCounted
## The White Room's few solid things.


## The landmark: an observatory the snow has half swallowed. The slit is open
## and somebody has left the light on.
static func dome(view: CourseView, s: float, u: float) -> void:
	var xf := view.frame(s, u)
	xf.basis = xf.basis * Basis(Vector3.UP, 0.75)
	const R := 15.0
	var shell := MeshKit.new()
	var inside := MeshKit.new()
	var ribs := MeshKit.new()
	var tone := Color(1.45, 1.50, 1.62)
	const N := 20
	const ROWS := 7
	for i in N:
		var a0 := TAU * i / N
		var a1 := TAU * (i + 1) / N
		var slit := i == 4 or i == 5
		for k in ROWS:
			var e0 := PI * 0.5 * k / ROWS
			var e1 := PI * 0.5 * (k + 1) / ROWS
			var p := func(a: float, e: float, r: float) -> Vector3: return Vector3(cos(a) * cos(e), sin(e), sin(a) * cos(e)) * r + Vector3.UP * 0.5
			if slit and k < ROWS - 1:
				# Lit back wall seen through the opening.
				inside.face(p.call(a1, e1, R - 2.0), p.call(a0, e1, R - 2.0), p.call(a0, e0, R - 2.0), p.call(a1, e0, R - 2.0), Color(1.0, lerpf(0.88, 0.62, float(k) / ROWS), 0.42))
				continue
			shell.uv_rect = Rect2(i * 0.5, k * 0.5, 0.5, 0.5)
			var snowy := tone * (1.0 if k > 3 else 0.80)
			shell.face(p.call(a1, e1, R), p.call(a0, e1, R), p.call(a0, e0, R), p.call(a1, e0, R), snowy)
	for a: float in [TAU * 4.0 / N, TAU * 6.0 / N]:
		for k in 9:
			var e := PI * 0.5 * k / 9.0
			var at := Vector3(cos(a) * cos(e), sin(e), sin(a) * cos(e)) * (R + 0.2) + Vector3.UP * 0.5
			ribs.box(at, Vector3(0.7, 2.8, 0.7), Color(0.62, 0.34, 0.26), Basis(Vector3.UP, -a) * Basis(Vector3.BACK, e))
	view.place(shell, Materials.textured(Textures.get_tex("concrete"), 0.75), xf)
	view.place(inside, Materials.prop(1.0), xf)
	view.place(ribs, Materials.textured(Textures.get_tex("plate"), 0.2), xf)
	# The telescope, pointing at nothing.
	var tube := MeshKit.new()
	var a := TAU * 5.0 / N
	var aim := Vector3(cos(a) * 0.75, 0.66, sin(a) * 0.75).normalized()
	var side := aim.cross(Vector3.UP).normalized()
	tube.box(aim * 12.0, Vector3(3.0, 11.0, 3.0), Color(0.34, 0.38, 0.46), Basis(side, aim, side.cross(aim)))
	view.place(tube, Materials.textured(Textures.get_tex("plate"), 0.3), xf)
	LiftLine.halo(view, xf * Vector3(cos(a) * 14.0, 6.0, sin(a) * 14.0), Color(0.55, 0.36, 0.16), 5.0)
	# Snow piled up its windward side.
	var drift := MeshKit.new()
	drift.loft([[Vector3(-3, 5.5, -4), 3.0, 4.0, Color(1.0, 1.0, 1.04)], [Vector3(-5, 2.6, -5), 13.0, 12.0, Color(0.98, 0.99, 1.04)], [Vector3(-5, -3.0, -5), 21.0, 19.0, Color(0.90, 0.93, 1.0)]], 12, true, false)
	view.place(drift, Materials.prop(), xf)
	view.field.add_obstacle(xf.origin.x, xf.origin.z, R + 0.3)


## Storm lamps on tall poles: the way down, when nothing else can be seen.
static func beacons(view: CourseView) -> void:
	var course := view.course
	var s := 60.0
	var n := 0
	var poles := MeshKit.new()
	var lamps := MeshKit.new()
	while s < course.finish_s:
		var side := 1.0 if n % 2 else -1.0
		var u := (CourseDef.key_at(course.width_keys, s) + 1.8) * side
		if not course.on_trail(s, u, 3.0):
			var at := view.frame(s, u).origin
			poles.box(at + Vector3.UP * 2.0, Vector3(0.14, 5.0, 0.14), Color(0.20, 0.20, 0.24))
			lamps.box(at + Vector3.UP * 4.6, Vector3(0.5, 0.5, 0.5), Color(1.0, 0.62, 0.20))
			LiftLine.halo(view, at + Vector3.UP * 4.6, Color(0.60, 0.30, 0.08), 1.4)
			view.field.add_obstacle(at.x, at.z, 0.25)
		n += 1
		s += 45.0
	view.place(poles, Materials.prop(), Transform3D.IDENTITY)
	view.place(lamps, Materials.prop(1.0), Transform3D.IDENTITY)


## A tooth of rock standing out of the snow.
static func crag(view: CourseView, s: float, u: float) -> void:
	var xf := view.frame(s, u)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(s)
	var kit := MeshKit.new()
	for i in 3:
		var at := Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-4, 4))
		var tall := rng.randf_range(6.0, 13.0)
		var lean := Vector3(rng.randf_range(-2, 2), 0, rng.randf_range(-2, 2))
		kit.uv_rect = Rect2(i * 0.4, 0, 2, 2)
		kit.loft([
			[at + lean + Vector3.UP * tall, 0.4, 0.5, Color(1.5, 1.5, 1.55)],
			[at + lean * 0.6 + Vector3.UP * tall * 0.6, 2.0, 1.7, Color(1.0, 1.0, 1.06)],
			[at + Vector3.DOWN * 2.0, 4.2, 3.6, Color(0.9, 0.92, 1.0)],
		], 6, true, false, rng.randf())
		var q := xf * at
		view.field.add_obstacle(q.x, q.z, 3.0)
	view.place(kit, Materials.textured(Textures.get_tex("strata")), xf)
