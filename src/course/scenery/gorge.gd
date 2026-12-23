class_name Gorge
extends RefCounted
## Glassthroat's ice.


## The landmark: a waterfall frozen as it came over the rim. The run goes
## through the gap in the curtain, under a fringe of icicles.
static func great_falls(view: CourseView, s: float) -> void:
	var xf := view.frame(s, 0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var pale := Color(0.92, 1.0, 1.05)
	var ice := MeshKit.new()
	for row in 2:
		for side: float in [-1.0, 1.0]:
			for i in 7:
				# Columns climb the walls, thickest beside the gap.
				var x := (10.6 + i * 2.6 + rng.randf_range(-0.5, 0.5)) * side
				var z := row * 2.6 - 1.3 + rng.randf_range(-0.7, 0.7)
				var foot := view.frame(s - z, x).origin.y - xf.origin.y - 1.0
				var fat := rng.randf_range(1.5, 2.3) * (1.0 - i * 0.05)
				ice.uv_rect = Rect2(i * 0.31, 0, 1.4, 2.6)
				ice.loft([
					[Vector3(x * 0.90, 32.0, z), fat * 1.1, fat * 1.1, pale],
					[Vector3(x * 0.94, 18.0, z), fat * 0.72, fat * 0.72, pale],
					[Vector3(x, 7.0, z), fat * 0.90, fat * 0.90, pale],
					[Vector3(x, foot, z), fat * 1.5, fat * 1.5, Color(0.70, 0.86, 1.0)],
				], 7, true, false)
	# The lip of the fall, spanning the gorge.
	for row in 2:
		for i in 13:
			var x := (i - 6) * 1.55 + rng.randf_range(-0.3, 0.3)
			var drop := 11.5 + absf(x) * -0.25 + rng.randf_range(-1.8, 1.8)
			ice.uv_rect = Rect2(i * 0.23, 0, 0.9, 1.6)
			ice.loft([
				[Vector3(x, 33.0, row * 2.4 - 1.2), 1.5, 1.7, pale],
				[Vector3(x, 21.0, row * 2.4 - 1.2), 1.15, 1.2, pale],
				[Vector3(x, 15.0 + drop * 0.12, row * 2.4 - 1.2), 0.62, 0.62, Color(0.80, 0.94, 1.05)],
				[Vector3(x, drop, row * 2.4 - 1.2), 0.05, 0.05, Color(0.66, 0.86, 1.05)],
			], 6, true, false)
	view.place(ice, Materials.textured(Textures.get_tex("icefall"), 0.55), xf)
	for side: float in [-1.0, 1.0]:
		for z: float in [-2.0, 0.6]:
			var q := xf * Vector3(12.0 * side, 0, z)
			view.field.add_obstacle(q.x, q.z, 1.7)


## A smaller fall frozen to one wall.
static func wall_falls(view: CourseView, s: float, side: float) -> void:
	var edge := CourseDef.key_at(view.course.width_keys, s)
	var kit := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(s)
	for i in 9:
		var at := s + (i - 4) * 1.7
		var rings := []
		for k: float in [21.0, 13.0, 7.5, 3.6]:
			var p := view.frame(at, (edge + k) * side).origin
			var fat := rng.randf_range(0.7, 1.25) * (1.25 if k < 5.0 else 1.0)
			rings.append([p, fat, fat, Color(0.94, 1.0, 1.04)])
		kit.uv_rect = Rect2(i * 0.3, 0, 0.8, 2.2)
		kit.loft(rings, 6, true, false)
	view.place(kit, Materials.textured(Textures.get_tex("icefall"), 0.45), Transform3D.IDENTITY)


## Blades of river ice heaved up along the edges.
static func shards(view: CourseView, from: float, to: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var kit := MeshKit.new()
	var s := from
	while s < to:
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var u := (CourseDef.key_at(view.course.width_keys, s) + rng.randf_range(0.6, 2.4)) * side
		if not view.course.on_trail(s, u, 4.0) and absf(s - Glassthroat.FALLS_S) > 14.0:
			var xf := view.frame(s, u)
			for i in 3:
				var lean := Vector3(rng.randf_range(-0.6, 0.6) - side * 0.3, 0, rng.randf_range(-0.6, 0.6))
				var foot := xf * Vector3(rng.randf_range(-0.7, 0.7), -0.3, rng.randf_range(-0.7, 0.7))
				var tall := rng.randf_range(0.9, 2.6)
				kit.uv_rect = Rect2(rng.randf(), 0, 0.5, 0.6)
				kit.loft([[foot + lean * tall + Vector3.UP * tall, 0.04, 0.04, Color(1.0, 1.05, 1.1)], [foot, 0.42, 0.34, Color(0.70, 0.90, 1.05)]], 4, false, false, rng.randf())
			view.field.add_obstacle(xf.origin.x, xf.origin.z, 0.7)
		s += rng.randf_range(12.0, 30.0)
	view.place(kit, Materials.textured(Textures.get_tex("icefall"), 0.4), Transform3D.IDENTITY)
