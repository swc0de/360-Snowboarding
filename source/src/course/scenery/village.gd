class_name Village
extends RefCounted
## Lanternfall's buildings: chalets down both sides, rooftops you can ride, the
## clock tower and the strings of lanterns round it.


static func _solid(view: CourseView, at: Vector3, r: float) -> void:
	view.field.add_obstacle(at.x, at.z, r)


static func houses(view: CourseView, from: float, to: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for side: float in [-1.0, 1.0]:
		var s := from + (6.0 if side > 0.0 else 0.0)
		var walls := MeshKit.new()
		var roofs := MeshKit.new()
		var n := 0
		while s < to:
			var wide := rng.randf_range(7.5, 10.5)
			var deep := rng.randf_range(7.0, 9.0)
			var tall := rng.randf_range(4.6, 7.4)
			var edge := CourseDef.key_at(view.course.width_keys, s)
			var u := (edge + rng.randf_range(4.6, 6.4) + deep * 0.5) * side
			if not (view.course.on_trail(s, u, deep * 0.5 + 6.0) or (absf(s - Lanternfall.TOWER_S) < 13.0 and side > 0.0)):
				_house(view, walls, roofs, s, u, side, Vector3(deep, tall, wide), rng)
				n += 1
			# Another row behind, seen over the roofs.
			if rng.randf() < 0.8:
				var back := (edge + rng.randf_range(20.0, 27.0)) * side
				if not view.course.on_trail(s, back, 10.0):
					_house(view, walls, roofs, s + 4.0, back, side, Vector3(8.0, rng.randf_range(5.5, 9.0), 9.0), rng)
			s += wide + rng.randf_range(2.5, 7.0)
			if n >= 8 or s >= to:
				if walls.verts.size():
					view.place(walls, Materials.shader_tex("lamp", Textures.get_tex("facade")), Transform3D.IDENTITY)
					view.place(roofs, Materials.textured(Textures.get_tex("roof")), Transform3D.IDENTITY)
				walls = MeshKit.new()
				roofs = MeshKit.new()
				n = 0


## `size` is depth from the lane, height and width along it.
static func _house(view: CourseView, walls: MeshKit, roofs: MeshKit, s: float, u: float, side: float, size: Vector3, rng: RandomNumberGenerator) -> void:
	var xf := view.frame(s, u)
	xf.basis = xf.basis * Basis(Vector3.UP, rng.randf_range(-0.10, 0.10))
	# Stand on the lowest corner so nothing floats on the slope.
	var low := xf.origin.y
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.5, 0.5]:
			var q := xf * Vector3(x * size.x, 0, z * size.z)
			low = minf(low, view.field.height(q.x, q.z))
	var sink := xf.origin.y - low + 0.4
	var tint := Color(1, 1, 1).lerp(Color(rng.randf_range(0.75, 1.0), rng.randf_range(0.70, 0.95), rng.randf_range(0.65, 0.9)), 0.8)
	var one := MeshKit.new()
	one.uv_rect = Rect2(0, 0, roundf(size.z / 4.5), 1)
	var h := size * 0.5
	var top := size.y
	var ring := [Vector3(-h.x, 0, h.z), Vector3(h.x, 0, h.z), Vector3(h.x, 0, -h.z), Vector3(-h.x, 0, -h.z)]
	for i in 4:
		var a: Vector3 = ring[i]
		var b: Vector3 = ring[(i + 1) % 4]
		one.face(a + Vector3.UP * top, b + Vector3.UP * top, b + Vector3.DOWN * sink, a + Vector3.DOWN * sink, tint)
	# Gables on the up- and downhill ends.
	var rise := size.x * 0.42
	one.uv_rect = Rect2(0.02, 0.02, 0.1, 0.05)
	for z: float in [h.z, -h.z]:
		var i := one.vert(Vector3(-h.x, top, z), tint, Vector2(0, 1))
		one.vert(Vector3(0, top + rise, z), tint, Vector2(0.5, 0))
		one.vert(Vector3(h.x, top, z), tint, Vector2(1, 1))
		if z > 0.0:
			one.tri(i, i + 1, i + 2)
		else:
			one.tri(i, i + 2, i + 1)
	walls.append(one, xf)
	var cap := MeshKit.new()
	var tilt := atan2(rise, h.x)
	var span := sqrt(h.x * h.x + rise * rise) + 0.8
	for way: float in [-1.0, 1.0]:
		cap.box(Vector3(way * (h.x * 0.5 + 0.25), top + rise * 0.5 + 0.05, 0), Vector3(span, 0.45, size.z + 1.4), Color.WHITE, Basis(Vector3.BACK, -tilt * way))
	if rng.randf() < 0.6:
		cap.uv_rect = Rect2(0, 0.6, 0.3, 0.3)
		cap.box(Vector3(h.x * 0.4, top + rise + 0.3, h.z * 0.4), Vector3(0.8, 1.8, 0.8), Color(0.55, 0.50, 0.52))
	roofs.append(cap, xf)
	var r := minf(h.x, h.z)
	for z: float in [-1.0, 0.0, 1.0]:
		_solid(view, xf * Vector3(0, 0, z * (h.z - r)), r)
	view.field.add_obstacle(xf.origin.x, xf.origin.z, r)


## House fronts under a raised trail, so the riding line reads as roofs.
static func rooftops(view: CourseView, trail: Trail, from: float, to: float) -> void:
	var course := view.course
	var walls := MeshKit.new()
	var eaves := MeshKit.new()
	var ends := MeshKit.new()
	for side: float in [-1.0, 1.0]:
		var s := from
		while s < to:
			var next := minf(s + 6.0, to)
			var p: Array[Vector3] = []
			for at: float in [s, next]:
				var half := CourseDef.key_at(trail.half, at)
				var roof := course.to_world_xz(at, trail.centre_at(at) + side * (half + 0.5))
				var foot := course.to_world_xz(at, trail.centre_at(at) + side * (half + trail.edge + 0.1))
				var top := view.field.height(roof.x, roof.y) + 0.10
				p.append(Vector3(foot.x, top, foot.y))
				p.append(Vector3(foot.x, minf(view.field.height(foot.x, foot.y), top) - 1.0, foot.y))
				p.append(Vector3(roof.x, top + 0.02, roof.y))
			if p[0].y - p[1].y > 1.9 and p[3].y - p[4].y > 1.9:
				walls.uv_rect = Rect2(int(s / 6.0) * 0.5, 0, 1, 1)
				if side > 0.0:
					walls.face(p[0], p[3], p[4], p[1], Color(1.0, 0.93, 0.85))
				else:
					walls.face(p[3], p[0], p[1], p[4], Color(0.92, 0.90, 1.0))
				# Snow over the eaves joins the wall to the trail.
				var lip := Vector3.DOWN * 0.45
				if side > 0.0:
					eaves.face(p[2], p[5], p[3], p[0], Color.WHITE)
					eaves.face(p[0], p[3], p[3] + lip, p[0] + lip, Color(0.80, 0.84, 0.95))
				else:
					eaves.face(p[5], p[2], p[0], p[3], Color.WHITE)
					eaves.face(p[3], p[0], p[0] + lip, p[3] + lip, Color(0.80, 0.84, 0.95))
			s = next
	# Chimneys to dodge, on the outer edge.
	for at: float in [788.0, 830.0, 872.0]:
		var u := trail.centre_at(at) - CourseDef.key_at(trail.half, at) + 0.5
		var xf := view.frame(at, u)
		ends.box(xf * Vector3(0, 0.8, 0), Vector3(1.0, 2.2, 1.0), Color(0.72, 0.64, 0.62), xf.basis)
		_solid(view, xf.origin, 0.6)
	view.place(walls, Materials.shader_tex("lamp", Textures.get_tex("facade")), Transform3D.IDENTITY)
	view.place(eaves, Materials.prop(), Transform3D.IDENTITY)
	view.place(ends, Materials.textured(Textures.get_tex("rock")), Transform3D.IDENTITY)


## The landmark. Four lit clock faces that can be seen from most of the course.
static func clock_tower(view: CourseView, s: float, u: float) -> void:
	var xf := view.frame(s, u)
	xf.basis = xf.basis * Basis(Vector3.UP, -0.35)
	var w := Color.WHITE
	var stone := MeshKit.new()
	stone.uv_rect = Rect2(0, 0, 2, 6)
	stone.box(Vector3(0, 11.0, 0), Vector3(6.4, 25.0, 6.4), Color(1.25, 1.12, 1.05))
	stone.uv_rect = Rect2(0, 0, 2, 0.6)
	stone.box(Vector3(0, 2.0, 0), Vector3(7.6, 7.0, 7.6), Color(1.05, 0.95, 0.92))
	stone.box(Vector3(0, 23.8, 0), Vector3(7.6, 0.9, 7.6), Color(1.4, 1.28, 1.2))
	stone.box(Vector3(0, 32.2, 0), Vector3(7.8, 0.9, 7.8), Color(1.4, 1.28, 1.2))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			stone.box(Vector3(x * 3.0, 28.0, z * 3.0), Vector3(1.1, 8.0, 1.1), Color(1.3, 1.18, 1.1))
	view.place(stone, Materials.textured(Textures.get_tex("cliff"), 0.12), xf)
	var faces := MeshKit.new()
	for i in 4:
		var b := Basis(Vector3.UP, i * PI * 0.5)
		faces.face(b * Vector3(-2.5, 22.2, 3.26), b * Vector3(2.5, 22.2, 3.26), b * Vector3(2.5, 17.2, 3.26), b * Vector3(-2.5, 17.2, 3.26), w)
	view.place(faces, Materials.shader_tex("lamp", Textures.get_tex("clock")), xf)
	# Open belfry with the great lantern burning in it.
	var lamp := MeshKit.new()
	lamp.loft([[Vector3(0, 31.2, 0), 1.0, 1.0, Color(1.0, 0.90, 0.60)], [Vector3(0, 28.4, 0), 2.1, 2.1, Color(1.0, 0.70, 0.28)], [Vector3(0, 25.6, 0), 1.0, 1.0, Color(0.95, 0.46, 0.12)]], 8)
	view.place(lamp, Materials.prop(1.0), xf)
	LiftLine.halo(view, xf * Vector3(0, 28.4, 0), Color(1.0, 0.58, 0.22), 1.6)
	var roof := MeshKit.new()
	roof.loft([[Vector3(0, 44.0, 0), 0.1, 0.1, w], [Vector3(0, 36.0, 0), 2.4, 2.4, w], [Vector3(0, 32.4, 0), 6.0, 6.0, w]], 4, false, true, 0.5)
	view.place(roof, Materials.textured(Textures.get_tex("roof")), xf)
	_solid(view, xf.origin, 4.6)


## Paper lanterns sagging across the square from the tower to the houses.
static func strings(view: CourseView, from: float, to: float) -> void:
	var course := view.course
	var hub := view.frame(Lanternfall.TOWER_S, 21.0).origin + Vector3.UP * 24.0
	var cord := MeshKit.new()
	var lamps := MeshKit.new()
	var tints := [Color(1.0, 0.42, 0.16), Color(1.0, 0.76, 0.30), Color(0.95, 0.25, 0.22), Color(1.0, 0.60, 0.25)]
	var n := 0
	var s := from
	while s <= to:
		var post := view.frame(s, -(CourseDef.key_at(course.width_keys, s) + 2.6))
		var pole := MeshKit.new()
		pole.uv_rect = Rect2(0, 0, 0.6, 2)
		pole.box(Vector3(0, 4.0, 0), Vector3(0.24, 9.6, 0.24), Color(0.7, 0.66, 0.66))
		view.place(pole, Materials.textured(Textures.get_tex("fence")), post)
		_solid(view, post.origin, 0.25)
		var end := post.origin + Vector3.UP * 8.7
		var last := hub
		const SEGS := 14
		for i in range(1, SEGS + 1):
			var t := float(i) / SEGS
			var at := hub.lerp(end, t) + Vector3.DOWN * sin(t * PI) * 3.0
			var over := (at - last).cross(Vector3.UP).normalized() * 0.035
			cord.face(last - over, last + over, at + over, at - over, Color(0.08, 0.07, 0.10))
			cord.face(last + Vector3.UP * 0.035, at + Vector3.UP * 0.035, at + Vector3.DOWN * 0.035, last + Vector3.DOWN * 0.035, Color(0.08, 0.07, 0.10))
			if i < SEGS:
				var c: Color = tints[(n + i) % 4]
				lamps.loft([[at + Vector3.DOWN * 0.10, 0.16, 0.16, c], [at + Vector3.DOWN * 0.42, 0.36, 0.36, c.lightened(0.35)], [at + Vector3.DOWN * 0.78, 0.18, 0.18, c]], 6)
			last = at
		n += 1
		s += 24.0
	view.place(cord, Materials.prop(), Transform3D.IDENTITY)
	view.place(lamps, Materials.prop(1.0), Transform3D.IDENTITY)
