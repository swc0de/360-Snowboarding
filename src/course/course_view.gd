class_name CourseView
extends Node3D
## Turns a TerrainField into meshes: snow, ramps, trees, markers, gates, sky.

const CHUNK := 32

var field: TerrainField
var course: CourseDef
var _node_h: PackedFloat32Array
var _node_n: PackedVector3Array
var _sun_seen: PackedFloat32Array
var _rng := RandomNumberGenerator.new()


func setup(terrain: TerrainField) -> void:
	field = terrain
	course = field.course
	_rng.seed = course.seed_value * 977
	_apply_look()
	var trees := _scatter_trees()
	_bake_nodes()
	_bake_shade(trees)
	_make_terrain()
	for r in course.ramps:
		_make_ramp(r)
	_make_trees(trees)
	_make_markers()
	_make_gate(course.start_s + 6.0, Color(0.10, 0.62, 0.60), Color(1.0, 0.48, 0.10))
	_make_gate(course.finish_s, Color(0.95, 0.20, 0.28), Color(1.0, 0.85, 0.15))
	_make_lodge()
	_make_sky()


func _apply_look() -> void:
	var k := course.look
	var rs := RenderingServer
	rs.global_shader_parameter_set("sun_dir", (k.sun_dir as Vector3).normalized())
	for p: String in ["sun_color", "shade_color", "fog_color"]:
		var c: Color = k[p]
		rs.global_shader_parameter_set(p, Vector3(c.r, c.g, c.b))
	rs.global_shader_parameter_set("fog_near", k.fog_near)
	rs.global_shader_parameter_set("fog_far", k.fog_far)


# --- Ground -----------------------------------------------------------------

## Exact surface height and normal at every grid node (B-spline at a node).
func _bake_nodes() -> void:
	var nx := field.nx
	var nz := field.nz
	var h := field.heights
	_node_h.resize(nx * nz)
	_node_n.resize(nx * nz)
	_sun_seen.resize(nx * nz)
	_sun_seen.fill(1.0)
	var inv := 0.5 / TerrainField.CELL
	for j in range(1, nz - 1):
		for i in range(1, nx - 1):
			var k := j * nx + i
			if field.inside[k] == 0 and field.inside[k + 1] == 0 and field.inside[k - 1] == 0 \
					and field.inside[k + nx] == 0 and field.inside[k - nx] == 0:
				continue
			var up := h[k - nx - 1] * 0.125 + h[k - nx] * 0.75 + h[k - nx + 1] * 0.125
			var mid := h[k - 1] * 0.125 + h[k] * 0.75 + h[k + 1] * 0.125
			var dn := h[k + nx - 1] * 0.125 + h[k + nx] * 0.75 + h[k + nx + 1] * 0.125
			_node_h[k] = up * 0.125 + mid * 0.75 + dn * 0.125
			_node_n[k] = Vector3((h[k - 1] - h[k + 1]) * inv, 1.0, (up - dn) * inv).normalized()


## Long, soft shadows baked into the snow: from the hill itself and from trees.
func _bake_shade(trees: Array[Transform3D]) -> void:
	var nx := field.nx
	var sun: Vector3 = (course.look.sun_dir as Vector3).normalized()
	var flat := Vector2(sun.x, sun.z)
	var rise := sun.y / flat.length()
	flat = flat.normalized()
	for j in range(2, field.nz - 2):
		for i in range(2, nx - 2):
			var k := j * nx + i
			if field.inside[k] == 0 or absf(field.course_u[k]) > 56.0:
				continue
			var dark := 0.0
			for d: float in [6.0, 14.0, 26.0, 44.0]:
				var gx := clampi(i + roundi(flat.x * d / TerrainField.CELL), 1, nx - 2)
				var gz := clampi(j + roundi(flat.y * d / TerrainField.CELL), 1, field.nz - 2)
				var q := gz * nx + gx
				if field.inside[q] == 0:
					break
				var over := _node_h[q] - (_node_h[k] + d * rise)
				dark = maxf(dark, clampf(over / (0.5 + d * 0.06), 0.0, 1.0))
			_sun_seen[k] = 1.0 - dark * 0.85
	for t in trees:
		var tall := t.basis.y.length() * 6.0
		var reach := minf(tall / rise, 16.0)
		var d := 0.0
		while d < reach:
			var p := Vector2(t.origin.x, t.origin.z) - flat * d
			var g := (p - field.origin) / TerrainField.CELL
			var ci := roundi(g.x)
			var cj := roundi(g.y)
			var fade := 0.55 * (1.0 - d / reach)
			for dj in range(-1, 2):
				for di in range(-1, 2):
					var k := clampi(cj + dj, 0, field.nz - 1) * nx + clampi(ci + di, 0, nx - 1)
					var off := Vector2(ci + di, cj + dj).distance_to(g)
					_sun_seen[k] *= 1.0 - fade * maxf(1.0 - off / 1.4, 0.0)
			d += 2.0


func _make_terrain() -> void:
	var mat := Materials.shader("terrain")
	mat.set_shader_parameter("packed_tex", Textures.get_tex("packed"))
	mat.set_shader_parameter("powder_tex", Textures.get_tex("powder"))
	mat.set_shader_parameter("ice_tex", Textures.get_tex("ice"))
	for cj in range(1, field.nz - 2, CHUNK):
		for ci in range(1, field.nx - 2, CHUNK):
			var mesh := _chunk(ci, cj)
			if mesh:
				var m := MeshInstance3D.new()
				m.mesh = mesh
				m.material_override = mat
				m.visibility_range_end = course.look.fog_far + 80.0
				add_child(m)


func _chunk(ci: int, cj: int) -> ArrayMesh:
	var nx := field.nx
	var wi := mini(CHUNK, field.nx - 2 - ci)
	var wj := mini(CHUNK, field.nz - 2 - cj)
	var idx := PackedInt32Array()
	for j in wj:
		for i in wi:
			var k := (cj + j) * nx + ci + i
			if field.inside[k] + field.inside[k + 1] + field.inside[k + nx] + field.inside[k + nx + 1] < 4:
				continue
			var a := j * (wi + 1) + i
			var b := a + 1
			var c := a + wi + 1
			var d := c + 1
			# Split along the flatter diagonal, so ridges stay clean.
			if absf(_node_h[k] - _node_h[k + nx + 1]) < absf(_node_h[k + 1] - _node_h[k + nx]):
				idx.append_array([a, b, d, a, d, c])
			else:
				idx.append_array([a, b, c, b, d, c])
	if idx.is_empty():
		return null
	var count := (wi + 1) * (wj + 1)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var col := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	v.resize(count)
	n.resize(count)
	col.resize(count)
	uv.resize(count)
	uv2.resize(count)
	var q := 0
	for j in wj + 1:
		for i in wi + 1:
			var k := (cj + j) * nx + ci + i
			v[q] = Vector3(field.origin.x + (ci + i) * TerrainField.CELL, _node_h[k], field.origin.y + (cj + j) * TerrainField.CELL)
			n[q] = _node_n[k]
			# Hollows gather blue, crests catch light.
			var bend := field.heights[k] * 4.0 - field.heights[k - 1] - field.heights[k + 1] - field.heights[k - nx] - field.heights[k + nx]
			var ao := clampf(1.0 + bend * 0.10, 0.86, 1.05)
			col[q] = Color(ao, lerpf(ao, 1.0, 0.25), lerpf(ao, 1.0, 0.5), _sun_seen[k])
			uv[q] = Vector2(field.course_u[k], field.course_s[k])
			uv2[q] = Vector2(field.ice[k], field.powder[k])
			q += 1
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_COLOR] = col
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Ramp skin follows the exact physics surface. Dye lines mark the edge and lip.
func _make_ramp(r: Ramp) -> void:
	var kit := MeshKit.new()
	var snow := Color(0.97, 0.98, 1.0)
	var dye := Color(0.16, 0.42, 0.95)
	var side := Vector2(-r.dir.y, r.dir.x)
	var across: Array[float] = [-r.half_width - Ramp.SIDE, -r.half_width, -r.half_width + 0.35, 0.0, r.half_width - 0.35, r.half_width, r.half_width + Ramp.SIDE]
	var along: Array[float] = []
	for i in 8:
		along.append(r.length * i / 8.0)
	along.append(r.length - 0.9)
	along.append(r.length - 0.45)
	along.append(r.length - 0.001)
	along.sort()
	var g := GroundSample.new()
	var cols := across.size()
	for t in along:
		for wi in cols:
			var p := r.origin + r.dir * t + side * (across[wi] * 0.999)
			field.sample(p.x, p.y, g)
			var is_dye := (wi == 1 or wi == 5) or t > r.length - 0.6
			kit.vert(Vector3(p.x, g.height + 0.02, p.y), dye if is_dye and wi > 0 and wi < 6 else snow, Vector2.ZERO)
	for j in along.size() - 1:
		for i in cols - 1:
			var a := j * cols + i
			kit.tri(a, a + cols, a + cols + 1)
			kit.tri(a, a + cols + 1, a + 1)
	# Upright back face, cut snow in shadow.
	var last := (along.size() - 1) * cols
	for i in cols - 1:
		var p0 := kit.verts[last + i]
		var p1 := kit.verts[last + i + 1]
		var beyond := r.dir * 0.05
		var b0 := Vector3(p0.x + beyond.x, field.height(p0.x + beyond.x, p0.z + beyond.y) - 0.3, p0.z + beyond.y)
		var b1 := Vector3(p1.x + beyond.x, field.height(p1.x + beyond.x, p1.z + beyond.y) - 0.3, p1.z + beyond.y)
		kit.face(p0, b0, b1, p1, Color(0.72, 0.80, 0.95))
	var m := MeshInstance3D.new()
	m.mesh = kit.build()
	m.material_override = Materials.prop()
	add_child(m)


# --- Scenery ----------------------------------------------------------------

func _scatter_trees() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var s := 0.0
	while s < course.length - 4.0:
		for side: float in [-1.0, 1.0]:
			var u := 10.0
			while u < course.band - 5.0:
				var ju := (u + _rng.randf_range(-2.4, 2.4)) * side
				var js := s + _rng.randf_range(-3.0, 3.0)
				if _rng.randf() < course.tree_density(js, ju) * 0.62:
					var xz := course.to_world_xz(maxf(js, 0.0), ju)
					# On the inside of bends the band folds over; keep the piste clear.
					var here := course.to_course(xz, course.nearest_index_global(xz))
					if course.tree_density(here.x, here.y) > 0.0:
						var big := _rng.randf_range(0.8, 1.45)
						var b := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(big, big * _rng.randf_range(0.9, 1.25), big))
						out.append(Transform3D(b, Vector3(xz.x, field.height(xz.x, xz.y) - 0.25, xz.y)))
						if absf(ju) < 60.0:
							field.add_obstacle(xz.x, xz.y, 0.42 * big)
				u += 6.0
		s += 7.0
	return out


## Snow-loaded conifer in three tiers. 66 triangles.
static func tree_mesh(kind: int) -> ArrayMesh:
	var kit := MeshKit.new()
	var bark := Color(0.30, 0.22, 0.22)
	var deep := Color(0.09, 0.22, 0.25)
	var leaf := Color(0.15, 0.36, 0.33)
	var snow := Color(0.96, 0.98, 1.0)
	kit.loft([[Vector3(0, 1.2, 0), 0.20, 0.20, bark], [Vector3(0, -0.4, 0), 0.30, 0.30, bark]], 5, false, false)
	var tiers := [[0.9, 1.75, 2.5], [2.3, 1.35, 2.3], [3.7, 0.92, 2.2]]
	if kind == 1:
		tiers = [[0.7, 1.45, 3.0], [2.7, 1.0, 3.3]]
	for i in tiers.size():
		var t: Array = tiers[i]
		var lean := Vector3(0.10 * (i % 2), 0, -0.08 * i)
		var y: float = t[0]
		var rad: float = t[1]
		var high: float = t[2]
		kit.loft([
			[lean + Vector3(0, y + high, 0), 0.03, 0.03, snow],
			[lean + Vector3(0, y + high * 0.42, 0), rad * 0.52, rad * 0.52, snow if kind == 0 else leaf.lerp(snow, 0.55)],
			[lean + Vector3(0, y, 0), rad, rad, leaf],
		], 6, false, false, 0.5 * i)
		# Dark underside.
		var c := kit.vert(lean + Vector3(0, y + 0.35, 0), deep)
		for k in 6:
			var a := TAU * (k + 0.5 * i) / 6.0
			var b := TAU * (k + 1 + 0.5 * i) / 6.0
			var p := kit.vert(lean + Vector3(cos(a) * rad, y, sin(a) * rad), deep)
			var q := kit.vert(lean + Vector3(cos(b) * rad, y, sin(b) * rad), deep)
			kit.tri(c, q, p)
	return kit.build()


func _make_trees(trees: Array[Transform3D]) -> void:
	var meshes := [tree_mesh(0), tree_mesh(1)]
	var bins := {}
	for t in trees:
		var key := Vector3i(floori(t.origin.x / 96.0), floori(t.origin.z / 96.0), 0 if _rng.randf() < 0.6 else 1)
		if not bins.has(key):
			bins[key] = []
		bins[key].append(t)
	for key: Vector3i in bins:
		var list: Array = bins[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = meshes[key.z]
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
			var v := _rng.randf_range(0.82, 1.05)
			mm.set_instance_color(i, Color(v, v * _rng.randf_range(0.97, 1.03), v))
		_add_multi(mm)


func _add_multi(mm: MultiMesh, mat: Material = null) -> void:
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat if mat else Materials.prop()
	node.visibility_range_end = course.look.fog_far + 90.0
	add_child(node)


## Edge poles. Their even spacing is what the eye reads speed from.
func _make_markers() -> void:
	var kits: Array[MeshKit] = []
	for col: Color in [Color(1.0, 0.42, 0.08), Color(0.12, 0.40, 0.95)]:
		var kit := MeshKit.new()
		kit.loft([[Vector3(0, 1.7, 0), 0.07, 0.07, col], [Vector3(0, 1.0, 0), 0.07, 0.07, col],
			[Vector3(0, 0.99, 0), 0.07, 0.07, Color.WHITE], [Vector3(0, 0.6, 0), 0.07, 0.07, Color.WHITE],
			[Vector3(0, 0.59, 0), 0.07, 0.07, col], [Vector3(0, -0.4, 0), 0.07, 0.07, col]], 4)
		kits.append(kit)
	for side in 2:
		var spots: Array[Transform3D] = []
		var s := course.start_s + 20.0
		while s < course.finish_s:
			var u := (CourseDef.key_at(course.width_keys, s) + 1.0) * (1.0 if side == 1 else -1.0)
			var xz := course.to_world_xz(s, u)
			spots.append(Transform3D(Basis(Vector3.FORWARD, 0.06 * (side * 2 - 1)), Vector3(xz.x, field.height(xz.x, xz.y), xz.y)))
			s += 12.0
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = kits[side].build()
		mm.instance_count = spots.size()
		for i in spots.size():
			mm.set_instance_transform(i, spots[i])
		_add_multi(mm)


## Truss arch with a slanted, two-colour banner.
func _make_gate(s: float, main_col: Color, accent: Color) -> void:
	var half := CourseDef.key_at(course.width_keys, s) * 0.62
	var c := course.to_world_xz(s, 0)
	var t := course.tangent_at(s)
	var kit := MeshKit.new()
	var steel := Color(0.24, 0.27, 0.38)
	var mid := field.height(c.x, c.y)
	for side: float in [-1.0, 1.0]:
		var p := course.to_world_xz(s, half * side)
		var base := field.height(p.x, p.y) - mid
		for off: float in [-0.3, 0.3]:
			kit.box(Vector3(half * side + off, (6.4 + base) * 0.5, 0), Vector3(0.18, 6.4 - base + 0.8, 0.18), steel)
		for y in 5:
			kit.box(Vector3(half * side, base + 0.7 + y * 1.25, 0), Vector3(0.75, 0.12, 0.12), steel, Basis(Vector3.BACK, 0.5 if y % 2 else -0.5))
		kit.box(Vector3(half * side, base + 0.7, 0), Vector3(1.3, 1.4, 1.3), main_col)
		field.add_obstacle(p.x, p.y, 0.6)
	var panels := 8
	var w := half * 2.0 / panels
	for i in panels:
		var x := -half + w * i
		var skew := 0.45
		var col := main_col if i % 2 == 0 else accent
		for z: float in [0.16, -0.16]:
			var a := Vector3(x + skew, 6.7, z)
			var b := Vector3(x + w + skew, 6.7, z)
			var d := Vector3(x + w - skew, 5.1, z)
			var e := Vector3(x - skew, 5.1, z)
			if z > 0.0:
				kit.face(a, b, d, e, col)
			else:
				kit.face(b, a, e, d, col)
	kit.box(Vector3(0, 6.8, 0), Vector3(half * 2.0 + 1.0, 0.16, 0.4), steel)
	kit.box(Vector3(0, 5.0, 0), Vector3(half * 2.0 + 1.0, 0.16, 0.4), steel)
	var m := MeshInstance3D.new()
	m.mesh = kit.build()
	m.material_override = Materials.prop()
	m.transform = Transform3D(Basis(Vector3(-t.y, 0, t.x), Vector3.UP, Vector3(-t.x, 0, -t.y)), Vector3(c.x, mid, c.y))
	add_child(m)


## Start hut beside the gate, windows still lit from the night.
func _make_lodge() -> void:
	var s := course.start_s + 1.0
	var p := course.to_world_xz(s, -19.0)
	var kit := MeshKit.new()
	var log_col := Color(0.42, 0.26, 0.20)
	kit.box(Vector3(0, 1.6, 0), Vector3(6, 4.4, 8), log_col)
	kit.box(Vector3(0, 0.2, 0), Vector3(6.4, 1.6, 8.4), Color(0.36, 0.36, 0.44))
	var snow := Color(0.97, 0.98, 1.0)
	var eave := Color(0.30, 0.18, 0.16)
	for side: float in [-1.0, 1.0]:
		var tilt := Basis(Vector3.BACK, -0.72 * side)
		kit.box(Vector3(1.85 * side, 4.85, 0), Vector3(5.0, 0.18, 9.4), eave, tilt)
		kit.box(Vector3(1.85 * side + 0.13 * side, 5.10, 0), Vector3(4.9, 0.42, 9.2), snow, tilt)
	for z: float in [4.02, -4.02]:
		var a := kit.vert(Vector3(-3, 3.8, z), log_col)
		kit.vert(Vector3(0, 6.3, z), log_col)
		kit.vert(Vector3(3, 3.8, z), log_col)
		if z > 0:
			kit.tri(a, a + 1, a + 2)
		else:
			kit.tri(a, a + 2, a + 1)
	kit.box(Vector3(1.4, 6.6, -2), Vector3(0.9, 2.0, 0.9), Color(0.45, 0.42, 0.48))
	var t := course.tangent_at(s)
	var xf := Transform3D(Basis(Vector3(-t.y, 0, t.x), Vector3.UP, Vector3(-t.x, 0, -t.y)), Vector3(p.x, field.height(p.x, p.y) + 0.2, p.y))
	var m := MeshInstance3D.new()
	m.mesh = kit.build()
	m.material_override = Materials.prop()
	m.transform = xf
	add_child(m)
	var lamps := MeshKit.new()
	var warm := Color(1.0, 0.80, 0.42)
	for z: float in [-2.4, 0.0, 2.4]:
		lamps.box(Vector3(3.02, 2.2, z), Vector3(0.1, 1.2, 1.1), warm)
	lamps.box(Vector3(0, 2.2, 4.02), Vector3(1.6, 1.3, 0.1), warm)
	var g := MeshInstance3D.new()
	g.mesh = lamps.build()
	g.material_override = Materials.prop(1.0)
	g.transform = xf
	add_child(g)
	for dz: float in [-3.0, 0.0, 3.0]:
		var q := xf * Vector3(0, 0, dz)
		field.add_obstacle(q.x, q.z, 3.4)


# --- Sky --------------------------------------------------------------------

func _make_sky() -> void:
	var k := course.look
	var haze: Color = k.fog_color
	var kit := MeshKit.new()
	var bands := [[-60.0, haze], [-3.0, haze], [2.0, haze.lerp(k.sky_low, 0.6)], [7.0, k.sky_low], [17.0, k.sky_mid], [40.0, k.sky_high], [88.0, k.sky_high]]
	var rings := []
	for b: Array in bands:
		var a := deg_to_rad(b[0])
		rings.push_front([Vector3(0, sin(a) * 100.0, 0), cos(a) * 100.0, cos(a) * 100.0, b[1]])
	kit.loft(rings, 20, false, false)
	# Two ranges of mountains, painted straight onto the dome, far one first.
	var sun: Vector3 = (k.sun_dir as Vector3).normalized()
	_range(kit, 34, 9.0, 8.0, 11.0, k.ridge_far, haze, sun, 5)
	_range(kit, 26, 3.0, 7.0, 12.0, k.ridge_near, haze, sun, 9)
	var mat := Materials.shader("sky")
	mat.set_shader_parameter("clouds", Textures.get_tex("clouds"))
	mat.render_priority = -100
	var m := MeshInstance3D.new()
	m.mesh = kit.build()
	m.material_override = mat
	m.custom_aabb = AABB(Vector3.ONE * -1e5, Vector3.ONE * 2e5)
	add_child(m)


## A ring of overlapping peaks. Each has a sunlit face and a face in shadow,
## split by a crooked spine. Angles are in degrees on the dome.
func _range(kit: MeshKit, count: int, low: float, tall: float, spread: float, col: Color, haze: Color, sun: Vector3, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var sun_az := rad_to_deg(atan2(sun.x, -sun.z))
	var snow := Color(1.0, 0.93, 0.86)
	var foot := haze
	foot.a = 0.0
	var order := range(count)
	for i in range(count - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var keep: int = order[i]
		order[i] = order[j]
		order[j] = keep
	for i: int in order:
		var az := 360.0 * i / count + rng.randf_range(-3.0, 3.0)
		var h := low + tall * pow(rng.randf(), 1.3)
		var wl := spread * rng.randf_range(0.8, 1.5)
		var wr := spread * rng.randf_range(0.8, 1.5)
		# Which side of the peak looks towards the sun?
		var sun_right := angle_difference(deg_to_rad(az), deg_to_rad(sun_az)) > 0.0
		var bright := col.lerp(snow, 0.55)
		var dark := col
		bright.a = 0.0
		dark.a = 0.0
		var peak := Vector2(az, h)
		var spine1 := Vector2(az + rng.randf_range(-1.6, 1.6), h * 0.62)
		var spine2 := Vector2(az + rng.randf_range(-3.0, 3.0), -5.0)
		for side: float in [-1.0, 1.0]:
			var w := wl if side < 0.0 else wr
			var shoulder := Vector2(az + side * w * 0.42, h * rng.randf_range(0.46, 0.66))
			var base := Vector2(az + side * w * 1.35, -5.0)
			var c := bright if (side > 0.0) == sun_right else dark
			_sky_tri(kit, peak, shoulder, spine1, c, c, c)
			_sky_tri(kit, spine1, shoulder, spine2, c, c, foot)
			_sky_tri(kit, shoulder, base, spine2, c, foot, foot)


func _sky_tri(kit: MeshKit, a: Vector2, b: Vector2, c: Vector2, ca: Color, cb: Color, cc: Color) -> void:
	var at := func(p: Vector2) -> Vector3:
		var az := deg_to_rad(p.x)
		var el := deg_to_rad(p.y)
		return Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el)) * 95.0
	var i := kit.vert(at.call(a), ca)
	kit.vert(at.call(b), cb)
	kit.vert(at.call(c), cc)
	kit.tri(i, i + 1, i + 2)
