class_name LiftLine
extends RefCounted
## Kilowatt's lights and the lift that no longer runs.

const HUM := Color(0.62, 0.70, 0.78)


## A soft ball of light that always faces the camera.
static func halo(view: CourseView, at: Vector3, light: Color, size: float) -> void:
	var kit := MeshKit.new()
	var c := Color(light, size / 6.0 * 1.6)
	kit.face(at, at, at, at, c)
	var mat := Materials.shader("glow_card")
	mat.set_shader_parameter("halo", true)
	mat.render_priority = 2
	view.place(kit, mat, Transform3D.IDENTITY)


static func flood_tower(view: CourseView, s: float, u: float) -> void:
	var side := signf(u)
	var xf := view.frame(s, u)
	var steel := MeshKit.new()
	steel.uv_rect = Rect2(0, 0, 0.5, 4)
	steel.loft([[Vector3(0, 13.0, 0), 0.16, 0.16, Color(1.1, 1.1, 1.2)], [Vector3(0, -1.0, 0), 0.34, 0.34, Color(1.1, 1.1, 1.2)]], 6, false, false)
	steel.uv_rect = Rect2(0, 0, 1, 1)
	steel.box(Vector3(-0.4 * side, 13.0, 0), Vector3(1.0, 0.25, 4.2), Color(0.8, 0.8, 0.9))
	view.place(steel, Materials.textured(Textures.get_tex("plate")), xf)
	var lamps := MeshKit.new()
	var beam := MeshKit.new()
	for z: float in [-1.5, 0.0, 1.5]:
		var at := Vector3(-0.9 * side, 13.2, z)
		lamps.box(at, Vector3(0.5, 0.8, 1.1), Color(1.0, 1.0, 0.94), Basis(Vector3.BACK, 0.7 * side))
	# Two crossed cards make a shaft of light down to the snow.
	var top := Vector3(-0.9 * side, 13.0, 0)
	var end := Vector3(-10.5 * side, -1.0, -9.0)
	var light := Color(0.60, 0.66, 0.70, 0.30)
	for w: Vector3 in [Vector3(0, 0, 1), Vector3(0.7 * side, 0.7, 0)]:
		beam.face(top - w * 1.4, top + w * 1.4, end + w * 7.5, end - w * 7.5, light)
	view.place(lamps, Materials.prop(1.0), xf)
	var mat := Materials.shader("glow_card")
	mat.render_priority = 2
	view.place(beam, mat, xf)
	halo(view, xf * Vector3(-1.1 * side, 13.2, 0), Color(0.80, 0.86, 0.90), 1.5)
	view.field.add_obstacle(xf.origin.x, xf.origin.z, 0.4)


## The landmark: the abandoned middle station, every light burning. The piste
## goes in one end and out of the other.
static func station(view: CourseView, s: float, long: float) -> void:
	var xf := view.frame(s, 0)
	var t := view.course.slope_keys
	var pitch := deg_to_rad(CourseDef.key_at(t, s))
	# The hall steps down the hill with the piste.
	var lean := Basis(Vector3.RIGHT, -pitch)
	var hall := Transform3D(xf.basis * lean, xf.origin)
	var wall := MeshKit.new()
	var glass := MeshKit.new()
	var w := Color(1.0, 1.0, 1.05)
	for side: float in [-1.0, 1.0]:
		wall.uv_rect = Rect2(0, 0, 5, 1)
		wall.box(Vector3(14.6 * side, 3.5, 0), Vector3(1.2, 11.0, long), w)
		for i in 5:
			var z := (i - 2) * long / 5.0
			wall.uv_rect = Rect2(0, 0, 0.5, 1)
			wall.box(Vector3(13.6 * side, 3.5, z), Vector3(1.0, 11.0, 1.1), Color(0.8, 0.8, 0.86))
			# Strip lights high on the inside, windows outside.
			glass.uv_rect = Rect2(0, 0, 1, 0.45)
			for face: float in [-1.0, 1.0]:
				var x := 14.6 * side + 0.63 * face
				var a := Vector3(x, 7.6, z + 2.4 * face)
				var b := Vector3(x, 7.6, z - 2.4 * face)
				glass.face(a, b, b + Vector3.DOWN * 2.2, a + Vector3.DOWN * 2.2, Color.WHITE)
		for i in 9:
			var q := hall * Vector3(14.4 * side, 0, (i - 4) * long / 8.0)
			view.field.add_obstacle(q.x, q.z, 1.7)
	wall.uv_rect = Rect2(0, 0, 6, 4)
	wall.box(Vector3(0, 9.7, 0), Vector3(31.5, 1.4, long + 2.0), Color(0.75, 0.76, 0.84))
	view.place(wall, Materials.textured(Textures.get_tex("concrete"), 0.22), hall)
	view.place(glass, Materials.shader_tex("lamp", Textures.get_tex("strip")), hall)
	var snow := MeshKit.new()
	snow.box(Vector3(0, 10.75, 0), Vector3(32.0, 0.8, long + 2.6), Color(1.0, 1.02, 1.1))
	view.place(snow, Materials.prop(0.0, 0.25), hall)
	# Name in lights over the way in, half the tubes gone.
	var sign := MeshKit.new()
	for z: float in [1.0, -1.0]:
		var at := long * 0.5 + 1.15
		sign.face(Vector3(-7.5 * z, 13.6, at * z), Vector3(7.5 * z, 13.6, at * z), Vector3(7.5 * z, 10.4, at * z), Vector3(-7.5 * z, 10.4, at * z), Color.WHITE)
	view.place(sign, Materials.textured(Textures.sign_tex("KILOWATT", Color(0.05, 0.06, 0.12), Color(0.10, 0.75, 0.62), BitFont.FROST), 1.4), hall)
	halo(view, hall * Vector3(0, 12.0, long * 0.5 + 2.0), Color(0.16, 0.55, 0.50), 3.4)
	# Bullwheel on the roof.
	var wheel := MeshKit.new()
	var steel := Color(0.9, 0.62, 0.42)
	const N := 16
	for i in N:
		var a := TAU * i / N
		var b := Basis(Vector3.UP, a)
		wheel.box(b * Vector3(4.4, 15.0, 0), Vector3(0.5, 0.6, 1.9), steel, b)
		if i % 4 == 0:
			wheel.box(b * Vector3(2.2, 15.0, 0), Vector3(4.4, 0.3, 0.3), steel, b)
	wheel.box(Vector3(0, 13.4, 0), Vector3(1.2, 4.6, 1.2), steel)
	view.place(wheel, Materials.textured(Textures.get_tex("plate")), hall)


## Pylons down the shortcut, cables up to the station roof, dead cabins.
static func cableway(view: CourseView, trail: Trail, station_s: float) -> void:
	var tops: Array[Vector3] = []
	var steel := MeshKit.new()
	var c := Color(0.95, 0.90, 0.95)
	for s: float in [560.0, 650.0, 740.0, 830.0]:
		var u := trail.centre_at(clampf(s, trail.from_s(), trail.to_s())) - 15.0
		var xf := view.frame(s, u)
		steel.uv_rect = Rect2(0, 0, 0.5, 5)
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				var foot := xf * Vector3(x * 1.7, -1.0, z * 1.7)
				var head := xf * Vector3(x * 0.4, 17.0, z * 0.4)
				var up := (head - foot).normalized()
				var side := up.cross(xf.basis.z).normalized()
				steel.box((foot + head) * 0.5, Vector3(0.28, foot.distance_to(head), 0.28), c, Basis(side, up, side.cross(up)))
		steel.uv_rect = Rect2(0, 0, 2, 0.3)
		for y: float in [3.0, 7.5, 12.0]:
			var r := lerpf(1.7, 0.4, (y + 1.0) / 18.0)
			steel.box(xf * Vector3(0, y, 0), Vector3(r * 2.0, 0.2, r * 2.0), c, xf.basis)
		steel.box(xf * Vector3(0, 17.2, 0), Vector3(7.0, 0.5, 0.7), c, xf.basis)
		view.field.add_obstacle(xf.origin.x, xf.origin.z, 2.0)
		tops.append(xf * Vector3(0, 17.6, 0))
	view.place(steel, Materials.textured(Textures.get_tex("plate")), Transform3D.IDENTITY)
	tops.append(view.frame(station_s, 0).origin + Vector3.UP * 15.5)
	var cable := MeshKit.new()
	var cabins := MeshKit.new()
	var windows := MeshKit.new()
	var tints := [Color(0.80, 0.20, 0.16), Color(0.20, 0.42, 0.62), Color(0.84, 0.66, 0.20)]
	for i in tops.size() - 1:
		var across := (tops[i + 1] - tops[i]).cross(Vector3.UP).normalized() * 2.6
		for side: float in [-1.0, 1.0]:
			var last := tops[i] + across * side
			for k in range(1, 9):
				var t := k / 8.0
				var at := tops[i].lerp(tops[i + 1], t) + across * side + Vector3.DOWN * sin(t * PI) * 4.0
				var over := (at - last).cross(Vector3.UP).normalized() * 0.05
				cable.face(last - over, last + over, at + over, at - over, Color(0.10, 0.10, 0.14))
				cable.face(last + Vector3.UP * 0.05, at + Vector3.UP * 0.05, at + Vector3.DOWN * 0.05, last + Vector3.DOWN * 0.05, Color(0.10, 0.10, 0.14))
				if k == (3 if side > 0.0 else 6):
					var face := Basis(Vector3.UP, atan2(-(at - last).x, -(at - last).z))
					cabins.uv_rect = Rect2(0, 0, 1, 1)
					cabins.box(at + Vector3.DOWN * 1.0, Vector3(0.12, 2.0, 0.12), Color(0.5, 0.5, 0.55), face)
					cabins.box(at + Vector3.DOWN * 3.0, Vector3(1.9, 2.2, 2.6), tints[(i + k) % 3], face)
					for q: float in [-1.0, 1.0]:
						var mid := at + Vector3.DOWN * 2.7
						var e := face * Vector3(0.97 * q, 0, 0)
						var l := face * Vector3(0, 0, 1.0 * q)
						windows.face(mid + e + l + Vector3.UP * 0.45, mid + e - l + Vector3.UP * 0.45, mid + e - l + Vector3.DOWN * 0.45, mid + e + l + Vector3.DOWN * 0.45, Color(0.98, 0.86, 0.55))
				last = at
	view.place(cable, Materials.prop(), Transform3D.IDENTITY)
	view.place(cabins, Materials.textured(Textures.get_tex("plate"), 0.25), Transform3D.IDENTITY)
	view.place(windows, Materials.prop(0.9), Transform3D.IDENTITY)
