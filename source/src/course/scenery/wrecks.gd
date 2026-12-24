class_name Wrecks
extends RefCounted
## The Scrapyard's dead machinery.


## A piste machine: cab, tracks and blade. `tint` is what is left of the paint.
static func _cat(tint: Color) -> MeshKit:
	var k := MeshKit.new()
	var dark := Color(0.28, 0.27, 0.28)
	for x: float in [-1.0, 1.0]:
		k.uv_rect = Rect2(0, 0, 3, 0.6)
		k.box(Vector3(1.65 * x, 0.7, 0), Vector3(1.2, 1.3, 5.6), dark)
		k.box(Vector3(1.65 * x, 0.7, 3.0), Vector3(1.2, 0.8, 0.7), dark)
		k.box(Vector3(1.65 * x, 0.7, -3.0), Vector3(1.2, 0.8, 0.7), dark)
	k.uv_rect = Rect2(0, 0, 1, 1)
	k.box(Vector3(0, 1.4, 0.6), Vector3(3.2, 1.2, 4.4), tint)
	k.box(Vector3(0, 2.7, -0.9), Vector3(2.7, 1.8, 2.0), tint * 1.1)
	k.uv_rect = Rect2(0.1, 0.1, 0.05, 0.05)
	k.box(Vector3(0, 2.9, -1.92), Vector3(2.3, 1.1, 0.06), Color(0.10, 0.13, 0.17))
	for x: float in [-1.0, 1.0]:
		k.box(Vector3(1.37 * x, 2.9, -0.9), Vector3(0.06, 1.0, 1.4), Color(0.10, 0.13, 0.17))
	k.uv_rect = Rect2(0, 0, 2, 0.5)
	k.box(Vector3(0, 0.9, -4.1), Vector3(5.0, 1.5, 0.3), tint * 0.8, Basis(Vector3.RIGHT, 0.25))
	k.box(Vector3(0, 3.9, 1.0), Vector3(0.3, 0.9, 0.3), dark)
	return k


static func _paint() -> ShaderMaterial:
	return Materials.textured(Textures.get_tex("plate"), 0.15)


## The landmark: rows of them, sinking, some on their sides, some in a heap.
static func graveyard(view: CourseView, from: float, to: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var tints := [Color(0.95, 0.26, 0.12), Color(0.95, 0.70, 0.10), Color(0.24, 0.46, 0.68), Color(0.70, 0.66, 0.60)]
	var s := from
	while s < to:
		for side: float in [-1.0, 1.0]:
			var u := (CourseDef.key_at(view.course.width_keys, s) + rng.randf_range(7.0, 10.0)) * side
			var xf := view.frame(s, u)
			var pile := 3 if rng.randf() < 0.35 else 1
			var kit := MeshKit.new()
			for i in pile:
				var way := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.BACK, rng.randf_range(-0.5, 0.5) + (1.4 if rng.randf() < 0.25 else 0.0)) * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3))
				kit.append(_cat(tints[rng.randi_range(0, 3)]), Transform3D(way, Vector3(rng.randf_range(-1, 1) * (pile - 1), -0.5 + i * 2.7, rng.randf_range(-1, 1) * (pile - 1))))
			view.place(kit, _paint(), xf)
			view.field.add_obstacle(xf.origin.x, xf.origin.z, 3.6)
		s += rng.randf_range(15.0, 24.0)


## One left standing across the last landing: the jump clears it.
static func buried_cat(view: CourseView, s: float) -> void:
	var xf := view.frame(s, 0)
	xf.basis = xf.basis * Basis(Vector3.UP, 1.45) * Basis(Vector3.RIGHT, 0.12)
	xf.origin.y -= 2.35
	view.place(_cat(Color(0.95, 0.42, 0.10)), _paint(), xf)


## Coloured edge along both lips, so the pipe reads from above.
static func pipe_lips(view: CourseView) -> void:
	var pipe := view.course.pipe
	var kit := MeshKit.new()
	for side: float in [-1.0, 1.0]:
		var last: Array[Vector3] = []
		var s := pipe.x + 12.0
		var n := 0
		while s <= pipe.y - 12.0:
			var a := view.frame(s, (pipe.z + 0.1) * side).origin + Vector3.UP * 0.05
			var b := view.frame(s, (pipe.z + 0.7) * side).origin + Vector3.UP * 0.05
			if last.size():
				var c := Color(0.98, 0.42, 0.06) if n % 4 < 2 else Color(0.98, 0.94, 0.88)
				if side > 0.0:
					kit.face(a, b, last[1], last[0], c)
				else:
					kit.face(b, a, last[0], last[1], c)
			last = [a, b]
			n += 1
			s += 4.0
	view.place(kit, Materials.prop(), Transform3D.IDENTITY)
