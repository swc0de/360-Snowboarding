class_name Scenery
extends RefCounted
## Set pieces placed by individual courses. Each one adds its own obstacles.


static func _solid(view: CourseView, at: Vector3, r: float) -> void:
	view.field.add_obstacle(at.x, at.z, r)


## Pole with a lit oil lamp. The light on the snow comes from CourseDef.glow.
static func lantern(view: CourseView, s: float, u: float) -> void:
	var xf := view.frame(s, u)
	var post := MeshKit.new()
	post.uv_rect = Rect2(0, 0, 0.5, 1)
	post.box(Vector3(0, 1.3, 0), Vector3(0.16, 3.4, 0.16), Color(0.8, 0.8, 0.8))
	post.box(Vector3(0.28, 2.85, 0), Vector3(0.7, 0.10, 0.10), Color(0.8, 0.8, 0.8))
	view.place(post, Materials.textured(Textures.get_tex("fence")), xf)
	var lamp := MeshKit.new()
	lamp.box(Vector3(0.5, 2.45, 0), Vector3(0.30, 0.42, 0.30), Color(1.0, 0.80, 0.38))
	view.place(lamp, Materials.prop(1.0), xf)
	var cap := MeshKit.new()
	cap.box(Vector3(0.5, 2.72, 0), Vector3(0.42, 0.10, 0.42), Color(0.16, 0.14, 0.14))
	cap.box(Vector3(0.5, 2.20, 0), Vector3(0.38, 0.08, 0.38), Color(0.16, 0.14, 0.14))
	view.place(cap, Materials.prop(), xf)
	_solid(view, xf.origin, 0.2)


## The landmark: a colossal pine split to the root by lightning. The piste runs
## between its two halves, and embers still glow in the wood.
static func great_pine(view: CourseView, s: float) -> void:
	var xf := view.frame(s, 0)
	var w := Color.WHITE
	var bark := MeshKit.new()
	var fire := MeshKit.new()
	for side: float in [-1.0, 1.0]:
		var foot := view.frame(s, 10.2 * side).origin.y - xf.origin.y
		# Each half flares into roots, leans in and joins the other overhead.
		bark.uv_rect = Rect2(0, 0, 3, 5)
		bark.loft([
			[Vector3(0.9 * side, 21.0, 0), 3.3, 3.6, w],
			[Vector3(3.4 * side, 16.0, 0.1), 2.9, 3.5, w],
			[Vector3(6.6 * side, 10.0, 0.0), 2.6, 3.2, w],
			[Vector3(8.8 * side, 4.5, 0), 2.7, 3.2, w],
			[Vector3(9.9 * side, 1.4 + foot, 0), 3.3, 3.9, w],
			[Vector3(10.4 * side, foot - 1.5, 0), 4.8, 5.4, Color(0.75, 0.75, 0.8)],
		], 10, false, false)
		# Torn inner faces, burning.
		var spine := [Vector3(5.75, foot - 0.2, 0), Vector3(5.85, 4.5, 0), Vector3(3.75, 10.0, 0), Vector3(0.30, 16.0, 0)]
		for i in spine.size() - 1:
			var a: Vector3 = spine[i]
			var b: Vector3 = spine[i + 1]
			var wa := 1.3 - 0.25 * i
			var wb := 1.05 - 0.25 * i
			fire.uv_rect = Rect2(0, i * 0.33, 1, 0.33)
			a.x = a.x * side
			b.x = b.x * side
			for flip: float in [-1.0, 1.0]:
				fire.face(b + Vector3(0, 0, -wb * flip), b + Vector3(0, 0, wb * flip), a + Vector3(0, 0, wa * flip), a + Vector3(0, 0, -wa * flip), w)
		for z: float in [-3.0, 0.0, 3.0]:
			_solid(view, xf * Vector3(10.0 * side, 0, z), 3.1)
	# One trunk again above the split, snapped off at the top.
	bark.uv_rect = Rect2(0, 0, 4, 8)
	bark.loft([
		[Vector3(1.3, 66.0, 0.6), 0.25, 0.3, w],
		[Vector3(0.5, 58.0, 0.2), 1.5, 1.3, w],
		[Vector3(0.3, 46.0, 0), 2.4, 2.3, w],
		[Vector3(0, 32.0, 0), 3.4, 3.2, w],
		[Vector3(0, 21.0, 0), 4.4, 3.9, w],
		[Vector3(0, 15.5, 0), 3.4, 3.3, Color(0.7, 0.62, 0.6)],
	], 10, false, true)
	view.place(bark, Materials.textured(Textures.get_tex("bark"), 0.15), xf)
	# The scar, climbing the trunk on both faces.
	for face: float in [-1.0, 1.0]:
		var pts := [Vector2(0, 15.6), Vector2(0.9, 21), Vector2(-0.5, 27), Vector2(0.7, 34), Vector2(0.1, 41), Vector2(0.6, 48)]
		var wide := [1.9, 1.25, 0.8, 0.6, 0.35, 0.05]
		var deep := [3.45, 4.0, 3.75, 3.2, 2.75, 2.35]
		for i in pts.size() - 1:
			fire.uv_rect = Rect2(0, i * 0.2, 1, 0.2)
			var a := Vector3(pts[i].x, pts[i].y, deep[i] * face)
			var b := Vector3(pts[i + 1].x, pts[i + 1].y, deep[i + 1] * face)
			fire.face(b + Vector3(-wide[i + 1] * face, 0, 0), b + Vector3(wide[i + 1] * face, 0, 0), a + Vector3(wide[i] * face, 0, 0), a + Vector3(-wide[i] * face, 0, 0), w)
	view.place(fire, Materials.shader_tex("ember", Textures.get_tex("ember")), xf)
	# Drooping boughs, longest low down.
	var boughs := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 26:
		var t := i / 25.0
		var y := lerpf(24.0, 60.0, t)
		var az := i * 2.4
		var out := Vector3(cos(az), 0, sin(az))
		var reach := lerpf(15.0, 5.0, t) * rng.randf_range(0.8, 1.15)
		var root := Vector3(0.2, y, 0) + out * lerpf(2.6, 0.8, t)
		var tip := root + out * reach + Vector3.DOWN * reach * rng.randf_range(0.28, 0.5)
		var span := out.cross(Vector3.UP) * reach * 0.34
		var hang := Vector3.DOWN * reach * 0.30
		# The tree card lies along the branch: its top is the tip.
		boughs.face(tip - span, tip + span, root + span, root - span, w)
		boughs.face(tip - hang, tip + hang, root + hang, root - hang, w)
	var leaves := Materials.shader("cutout")
	leaves.set_shader_parameter("tex", Textures.get_tex("pine"))
	view.place(boughs, leaves, xf)
	_sparks(view, xf)


## Sparks drifting up out of the split.
static func _sparks(view: CourseView, xf: Transform3D) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	mm.instance_count = 90
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for i in 90:
		var side := 1.0 if i % 2 else -1.0
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, xf * Vector3(side * rng.randf_range(2.0, 7.0), rng.randf_range(0.5, 9.0), rng.randf_range(-3.0, 3.0))))
	mm.custom_aabb = AABB(xf.origin - Vector3.ONE * 20.0, Vector3(40, 60, 40))
	view.add_multi(mm, Materials.shader("sparks"))


## Log footbridge high over the piste.
static func footbridge(view: CourseView, s: float) -> void:
	var xf := view.frame(s, 0)
	var half := CourseDef.key_at(view.course.width_keys, s) + 7.0
	var k := MeshKit.new()
	const DECK := 8.4
	for i in 3:
		var z := (i - 1) * 0.75
		k.uv_rect = Rect2(0, 0, 9, 1)
		k.box(Vector3(0, DECK, z), Vector3(half * 2.0, 0.5, 0.62), Color.WHITE)
	for z: float in [-1.05, 1.05]:
		k.box(Vector3(0, DECK + 1.35, z), Vector3(half * 2.0, 0.16, 0.16), Color.WHITE)
		k.uv_rect = Rect2(0, 0, 0.5, 1)
		var x := -half
		while x <= half + 0.1:
			k.box(Vector3(x, DECK + 0.75, z), Vector3(0.18, 1.4, 0.18), Color.WHITE)
			x += half / 5.0
		k.uv_rect = Rect2(0, 0, 9, 1)
	for side: float in [-1.0, 1.0]:
		var foot := view.frame(s, half * side).origin.y - xf.origin.y - 0.6
		for z: float in [-0.9, 0.9]:
			k.uv_rect = Rect2(0, 0, 1, 1)
			k.box(Vector3((half - 0.4) * side, (DECK + foot) * 0.5, z * 1.6), Vector3(0.55, DECK - foot, 0.55), Color(0.85, 0.85, 0.85))
			k.box(Vector3((half - 2.0) * side, DECK - 1.7, z), Vector3(0.36, 4.6, 0.36), Color(0.85, 0.85, 0.85), Basis(Vector3.BACK, -0.75 * side))
		_solid(view, xf * Vector3((half - 0.4) * side, 0, 0), 1.6)
	view.place(k, Materials.textured(Textures.get_tex("fence")), xf)
	var snow := MeshKit.new()
	snow.box(Vector3(0, DECK + 0.32, 0), Vector3(half * 2.0, 0.18, 2.1), Color(0.95, 0.97, 1.0))
	view.place(snow, Materials.prop(), xf)


## Fire lookout on stilts, one window lit.
static func watchtower(view: CourseView, s: float, u: float) -> void:
	var xf := view.frame(s, u)
	var k := MeshKit.new()
	k.uv_rect = Rect2(0, 0, 0.6, 3)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k.box(Vector3(x * 1.9, 5.0, z * 1.9), Vector3(0.36, 12.0, 0.36), Color.WHITE)
	k.uv_rect = Rect2(0, 0, 2, 1)
	for y: float in [2.5, 6.0, 9.5]:
		for q: float in [-1.0, 1.0]:
			k.box(Vector3(0, y, q * 1.9), Vector3(5.2, 0.22, 0.22), Color.WHITE, Basis(Vector3.BACK, 0.62 * q))
			k.box(Vector3(q * 1.9, y, 0), Vector3(0.22, 0.22, 5.2), Color.WHITE, Basis(Vector3.RIGHT, 0.62 * q))
	view.place(k, Materials.textured(Textures.get_tex("fence")), xf)
	var cab := MeshKit.new()
	cab.box(Vector3(0, 12.4, 0), Vector3(5.0, 3.0, 5.0), Color.WHITE)
	view.place(cab, Materials.textured(Textures.get_tex("logs"), 0.35), xf)
	var roof := MeshKit.new()
	roof.loft([[Vector3(0, 16.4, 0), 0.1, 0.1, Color.WHITE], [Vector3(0, 13.8, 0), 4.6, 4.6, Color.WHITE]], 4, false, true, 0.5)
	view.place(roof, Materials.textured(Textures.get_tex("roof")), xf)
	_solid(view, xf.origin, 2.6)


## Trail sign for the shortcut: a painted arrow on planks.
static func arrow_sign(view: CourseView, s: float, u: float, turn: float) -> void:
	var xf := view.frame(s, u)
	xf.basis = xf.basis * Basis(Vector3.UP, -turn * 0.4)
	var board := MeshKit.new()
	board.face(Vector3(-1.5, 2.5, 0.1), Vector3(1.5, 2.5, 0.1), Vector3(1.5, 1.2, 0.1), Vector3(-1.5, 1.2, 0.1), Color.WHITE)
	view.place(board, Materials.textured(Textures.get_tex("arrow"), 0.4), xf)
	var back := MeshKit.new()
	back.uv_rect = Rect2(0, 0, 1, 1)
	back.box(Vector3(0, 1.85, 0), Vector3(3.0, 1.3, 0.12), Color(0.8, 0.8, 0.8))
	for x: float in [-1.1, 1.1]:
		back.box(Vector3(x, 0.9, -0.1), Vector3(0.16, 3.0, 0.16), Color.WHITE)
	view.place(back, Materials.textured(Textures.get_tex("fence")), xf)
	_solid(view, xf.origin, 0.9)


## Early risers behind the fence. Painted cards, turned to face up the hill.
static func crowd(view: CourseView, from: float, to: float, side: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(from) * 3 + side
	var kit := MeshKit.new()
	var s := from
	while s < to:
		if rng.randf() < 0.8:
			var row := rng.randf_range(3.6, 6.4)
			var u := (CourseDef.key_at(view.course.width_keys, s) + row) * side
			var xf := view.frame(s, u)
			xf.basis = xf.basis * Basis(Vector3.UP, -0.6 * side + rng.randf_range(-0.25, 0.25))
			var tall := rng.randf_range(1.6, 1.95)
			kit.uv_rect = Rect2(rng.randi_range(0, 7) / 8.0, 0, 0.125, 1)
			var one := func(x: float, y: float) -> Vector3: return xf * Vector3(x, y, 0)
			kit.face(one.call(-0.48, tall), one.call(0.48, tall), one.call(0.48, -0.1), one.call(-0.48, -0.1), Color.WHITE)
			_solid(view, xf.origin, 0.3)
		s += rng.randf_range(1.0, 2.2)
	var mat := Materials.shader("cutout")
	mat.set_shader_parameter("tex", Textures.get_tex("crowd"))
	view.place(kit, mat, Transform3D.IDENTITY)


## Felled trunks stacked beside the run.
static func log_pile(view: CourseView, s: float, u: float) -> void:
	var xf := view.frame(s, u)
	var k := MeshKit.new()
	for p: Vector2 in [Vector2(-1.1, 0.5), Vector2(0, 0.5), Vector2(1.1, 0.5), Vector2(-0.55, 1.4), Vector2(0.55, 1.4), Vector2(0, 2.3)]:
		var one := MeshKit.new()
		one.uv_rect = Rect2(0, 0, 2, 2)
		one.loft([[Vector3(0, 3.2, 0), 0.52, 0.52, Color(1.2, 1.1, 1.0)], [Vector3(0, -3.2, 0), 0.56, 0.56, Color(1.2, 1.1, 1.0)]], 7)
		k.append(one, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(p.x, p.y, 0)))
	view.place(k, Materials.textured(Textures.get_tex("bark")), xf)
	for z: float in [-2.4, 0.0, 2.4]:
		_solid(view, xf * Vector3(0, 0, z), 1.6)
