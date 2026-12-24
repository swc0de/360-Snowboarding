class_name CourseView
extends Node3D
## Turns a TerrainField into meshes: snow, ramps, trees, markers, gates, sky.

const CHUNK := 32
const YARD := 48.0         ## Metres a side of the squares that scenery is gathered into.
const FINE := 100.0        ## How far off small parts are still drawn.

var field: TerrainField
var course: CourseDef
var _node_h: PackedFloat32Array
var _node_n: PackedVector3Array
var _sun_seen: PackedFloat32Array
var _sun: Vector3
var _peaks: Image
var _cloud: Image
var _rng := RandomNumberGenerator.new()
var _stock := {}           ## [material, square] -> the kit everything there is added to.
var _mats := {}            ## Material by name.
var _late: Array[Vector3] = []   ## Solid things that are new since 2.5: added after all the old ones.


func setup(terrain: TerrainField) -> void:
	field = terrain
	course = field.course
	_rng.seed = course.seed_value * 977
	_apply_look()
	# The two big backdrops are painted on other threads while the hill is built.
	var jobs := [
		WorkerThreadPool.add_task(func() -> void: _peaks = Textures.mountains(course.look)),
		WorkerThreadPool.add_task(func() -> void: _cloud = Textures.overcast(course.look)),
	]
	var trees := _scatter_trees()
	var forest := _plan_forest()
	_bake_nodes()
	_bake_shade(trees)
	if course.look.has("shadow_reach"):
		_shade_trees(forest, 8.0)
	_make_terrain()
	for r in course.ramps:
		_make_ramp(r)
	_make_trees(trees)
	_make_forest(forest)
	_make_markers()
	_make_fences()
	_make_gate(course.start_s + 6.0, Color(0.15, 0.16, 0.20), Color(0.88, 0.38, 0.08), "START")
	_make_gate(course.finish_s, Color(0.95, 0.20, 0.28), Color(1.0, 0.85, 0.15), "FINISH")
	if course.hoardings:
		_make_boards()
	if course.boulders:
		_make_rocks()
	if course.lodge:
		_make_lodge()
	for at in course.splits:
		_make_split(at)
	course.decorate(self)
	for o in _late:
		field.add_obstacle(o.x, o.y, o.z)
	_unload()
	for id: int in jobs:
		WorkerThreadPool.wait_for_task_completion(id)
	_make_sky()
	if not course.look.get("whiteout", false):
		_make_backdrop()


func _apply_look() -> void:
	var k := course.look
	_sun = (k.sun_dir as Vector3).normalized()
	var rs := RenderingServer
	rs.global_shader_parameter_set("sun_dir", (k.sun_dir as Vector3).normalized())
	for p: String in ["sun_color", "shade_color", "fog_color"]:
		var c: Color = k[p]
		rs.global_shader_parameter_set(p, Vector3(c.r, c.g, c.b))
	var fill: Color = k.get("fill", Color.WHITE)
	rs.global_shader_parameter_set("fill_tint", Vector3(fill.r, fill.g, fill.b))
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
			if field.inside[k] == 0 or absf(field.course_u[k]) > 72.0:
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
	_shade_trees(trees, 6.0)


## Streaks of shade lying away from the sun, one behind each tree.
func _shade_trees(trees: Array[Transform3D], height: float) -> void:
	var nx := field.nx
	var sun: Vector3 = (course.look.sun_dir as Vector3).normalized()
	var flat := Vector2(sun.x, sun.z)
	var rise := sun.y / flat.length()
	flat = flat.normalized()
	for t in trees:
		var tall := t.basis.y.length() * height
		var reach := minf(tall / rise, course.look.get("shadow_reach", 16.0))
		var d := 0.0
		while d < reach:
			var p := Vector2(t.origin.x, t.origin.z) - flat * d
			var g := (p - field.origin) / TerrainField.CELL
			var ci := roundi(g.x)
			var cj := roundi(g.y)
			var fade := 0.62 * (1.0 - pow(d / reach, 1.5))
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
	mat.set_shader_parameter("rock_tex", Textures.get_tex(course.look.get("rock", "cliff")))
	mat.set_shader_parameter("rock_scale", course.look.get("rock_scale", Vector2(0.16, 0.20)))
	var lamp: Color = course.look.get("glow_light", Color(1.30, 0.84, 0.52))
	mat.set_shader_parameter("glow_light", Vector3(lamp.r, lamp.g, lamp.b))
	mat.set_shader_parameter("glow_flicker", course.look.get("glow_flicker", 0.10))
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
			var ao := clampf(1.0 + bend * 0.14, 0.80, 1.06)
			col[q] = Color(clampf((ao - 0.80) / 0.20, 0.0, 1.0), course.rock(field.course_s[k], field.course_u[k]), course.glow(field.course_s[k], field.course_u[k]), _sun_seen[k])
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


## Ramp skin follows the exact physics surface, with painted dye markings.
func _make_ramp(r: Ramp) -> void:
	var kit := MeshKit.new()
	var side := Vector2(-r.dir.y, r.dir.x)
	var across: Array[float] = [-r.half_width - Ramp.SIDE, -r.half_width, 0.0, r.half_width, r.half_width + Ramp.SIDE]
	var along: Array[float] = []
	for i in 8:
		along.append(r.length * i / 8.0)
	along.append(r.length - 0.001)
	var g := GroundSample.new()
	var cols := across.size()
	for t in along:
		for wi in cols:
			var p := r.origin + r.dir * t + side * (across[wi] * 0.999)
			field.sample(p.x, p.y, g)
			kit.vert(Vector3(p.x, g.height + 0.02, p.y), Color.WHITE, Vector2(clampf(0.5 + across[wi] / r.half_width * 0.48, 0.02, 0.98), 0.99 - 0.97 * t / r.length))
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
		kit.uv_rect = Rect2(0.4, 0.45, 0.2, 0.05)
		kit.face(p0, b0, b1, p1, Color(0.72, 0.80, 0.95))
	var m := MeshInstance3D.new()
	m.mesh = kit.build(true)
	m.material_override = Materials.textured(Textures.get_tex("ramp"))
	add_child(m)


# --- Gathering ---------------------------------------------------------------
#
# Things are built one by one but drawn by the yard: everything of one material
# in one square of the hill goes into one mesh.

## The kit that things of this material are added to round here.
func stock(mat: String, at: Vector3) -> SlopeKit:
	var key := [mat, floori(at.x / YARD), floori(at.z / YARD)]
	if not _stock.has(key):
		_stock[key] = SlopeKit.new()
	return _stock[key]


## Something standing at a course position, turned by `turn`. Build it, then call its `done`.
func prop(s: float, u: float, turn := 0.0, dice := 1) -> Prop:
	var xf := frame(s, u)
	xf.basis = xf.basis * Basis(Vector3.UP, turn)
	return Prop.new(self, xf, dice)


## Makes something new solid. It goes on the list after everything 2.5 had.
func solid(at: Vector3, r: float) -> void:
	_late.append(Vector3(at.x, at.z, r))


func material(name: String) -> ShaderMaterial:
	if not _mats.has(name):
		var m: ShaderMaterial
		match name:
			"kit", "kit_fine":
				m = Materials.shader_tex("lamp", Textures.get_tex("kit"))
				m.set_shader_parameter("fill", course.look.get("prop_fill", 0.12))
			"contact": m = Materials.shader("contact")
			_: m = Materials.textured(Textures.get_tex(name), course.look.get("prop_fill", 0.12))
		_mats[name] = m
	return _mats[name]


## Turns the gathered kits into meshes. The sums are shared between threads.
func _unload() -> void:
	var keys := _stock.keys()
	var kits := _stock.values()
	var made := []
	made.resize(kits.size())
	var work := func(i: int) -> void:
		if kits[i].indices.size():
			made[i] = kits[i].surface(true)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(work, kits.size()))
	for i in keys.size():
		if made[i] == null:
			continue
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, made[i])
		var m := MeshInstance3D.new()
		m.mesh = mesh
		m.material_override = material(keys[i][0])
		var box := mesh.get_aabb()
		m.visibility_range_end = FINE + box.size.length() * 0.5 if keys[i][0] in ["kit_fine", "contact"] else _seen_to(box)
		add_child(m)
	_stock.clear()


## The light on the snow at a point, against what the same snow would get in the
## open by day: tree shade, hollows and lamps. Matches terrain.gdshader.
func light_at(x: float, z: float, n: Vector3) -> Color:
	var i := clampi(roundi((x - field.origin.x) / TerrainField.CELL), 1, field.nx - 2)
	var j := clampi(roundi((z - field.origin.y) / TerrainField.CELL), 1, field.nz - 2)
	var at := j * field.nx + i
	var sun: Color = course.look.sun_color
	var shade: Color = course.look.shade_color
	var sky := 0.90 + 0.10 * n.y
	var hit := maxf(n.dot(_sun) * 0.85 + 0.15, 0.0)
	var open := shade * sky + sun * hit
	var here := shade * sky + sun * (hit * _sun_seen[at])
	var g := course.glow(field.course_s[at], field.course_u[at])
	if g > 0.01:
		var lamp: Color = course.look.get("glow_light", Color(1.30, 0.84, 0.52))
		var warm := clampf(1.8 * (1.0 - lamp.b / lamp.r), 0.0, 1.0)
		here = Color(lerpf(here.r, maxf(here.r, lamp.r), g),
			lerpf(here.g, maxf(here.g * lerpf(1.0, 0.86, warm), lamp.g), lerpf(g, pow(g, 0.75), warm)),
			lerpf(here.b, maxf(here.b * (1.0 - warm), lamp.b), lerpf(g, minf(g * 2.4, 1.0) * lerpf(0.6, 1.0, g), warm)))
	return Color(here.r / open.r, here.g / open.g, here.b / open.b)


## The same for snow that has been sampled already.
func snow_light(g: GroundSample, at: Vector3) -> Color:
	return light_at(at.x, at.z, g.normal)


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
				if _rng.randf() < course.tree_density(js, ju) * 0.55:
					var xz := course.to_world_xz(maxf(js, 0.0), ju)
					# On the inside of bends the band folds over; keep the piste clear.
					var here := course.to_course(xz, course.nearest_index_global(xz))
					if course.tree_density(here.x, here.y) > 0.0:
						var big := _rng.randf_range(0.8, 1.45)
						var b := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(big, big * _rng.randf_range(0.9, 1.25), big))
						out.append(Transform3D(b, Vector3(xz.x, field.height(xz.x, xz.y) - 0.25, xz.y)))
						if absf(ju) < 78.0:
							field.add_obstacle(xz.x, xz.y, 0.42 * big)
				u += 6.0
		s += 7.0
	return out


## Three crossed cards. 6 triangles.
static func tree_mesh(kind: int) -> ArrayMesh:
	var kit := MeshKit.new()
	var half := 2.5 if kind == 0 else 2.2
	var tall := 6.6 if kind == 0 else 7.4
	for i in 3:
		var d := Vector3(cos(PI * i / 3.0), 0, sin(PI * i / 3.0)) * half
		kit.face(-d + Vector3.UP * tall, d + Vector3.UP * tall, d + Vector3.DOWN * 0.3, -d + Vector3.DOWN * 0.3, Color.WHITE)
	return kit.build()


func _make_trees(trees: Array[Transform3D]) -> void:
	var meshes := [tree_mesh(0), tree_mesh(1)]
	var mats: Array[ShaderMaterial] = []
	for name: String in ["pine", "pine_thin"]:
		var m := Materials.shader("cutout")
		m.set_shader_parameter("tex", Textures.get_tex(name))
		mats.append(m)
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
		add_multi(mm, mats[key.z])


func add_multi(mm: MultiMesh, mat: Material = null) -> void:
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat if mat else Materials.prop()
	var box := AABB()
	for i in mm.instance_count:
		var at := mm.get_instance_transform(i).origin
		box = AABB(at, Vector3.ZERO) if i == 0 else box.expand(at)
	node.visibility_range_end = _seen_to(box)
	add_child(node)


## How far away to stop drawing something. The engine measures to the middle of
## it, so a thing as long as the course has to be drawn from half its length away.
func _seen_to(box: AABB) -> float:
	return course.look.fog_far + 90.0 + box.size.length() * 0.5


## Edge poles. Their even spacing is what the eye reads speed from.
func _make_markers() -> void:
	var kits: Array[MeshKit] = []
	for col: Color in course.pole_colors:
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
			if course.fence_at(s, signf(u)) != 0.0 or course.on_trail(s, u, 2.0):
				s += course.pole_gap
				continue
			spots.append(Transform3D(Basis(Vector3.FORWARD, 0.06 * (side * 2 - 1)), Vector3(xz.x, field.height(xz.x, xz.y), xz.y)))
			s += course.pole_gap
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = kits[side].build(true)
		mm.instance_count = spots.size()
		for i in spots.size():
			mm.set_instance_transform(i, spots[i])
		add_multi(mm)


func place(kit: MeshKit, mat: Material, xf: Transform3D) -> void:
	var m := MeshInstance3D.new()
	m.mesh = kit.build(true)
	m.material_override = mat
	m.transform = xf
	m.visibility_range_end = _seen_to(m.mesh.get_aabb())
	add_child(m)


## Solid treeline on both sides: rows of wide cards set in a zigzag, so they
## look full from up the hill as well as from across it.
func _plan_forest() -> Array[Transform3D]:
	var spots: Array[Transform3D] = []
	var s := 6.0
	var n := 0
	while s < course.length - 8.0:
		var w := CourseDef.key_at(course.width_keys, s)
		for side: float in [-1.0, 1.0]:
			for row in course.forest_rows:
				var u := (w + course.forest_out + row * 9.0 + _rng.randf_range(-2.0, 2.0)) * side
				if absf(u) > course.band - 5.0:
					continue
				var xz := course.to_world_xz(s + row * 2.0, u)
				var here := course.to_course(xz, course.nearest_index_global(xz))
				if absf(here.y) < CourseDef.key_at(course.width_keys, here.x) + 14.0 or course.on_trail(here.x, here.y, 7.5):
					continue
				var t := course.tangent_at(s)
				var turn := atan2(-t.x, -t.y) + (0.75 if (n + row) % 2 else -0.75) + _rng.randf_range(-0.2, 0.2)
				var tall := _rng.randf_range(0.85, 1.25)
				var b := Basis(Vector3.UP, turn).scaled(Vector3(1.0, tall, 1.0))
				spots.append(Transform3D(b, Vector3(xz.x, field.height(xz.x, xz.y) - 0.7, xz.y)))
				for k: float in [-4.0, 0.0, 4.0]:
					field.add_obstacle(xz.x + b.x.x * k, xz.y + b.x.z * k, 0.4)
		n += 1
		s += 7.0
	return spots


func _make_forest(spots: Array[Transform3D]) -> void:
	var kit := MeshKit.new()
	kit.face(Vector3(-6.5, 8.6, 0), Vector3(6.5, 8.6, 0), Vector3(6.5, 0, 0), Vector3(-6.5, 0, 0), Color.WHITE)
	var mesh := kit.build()
	var mat := Materials.shader("cutout")
	mat.set_shader_parameter("tex", Textures.get_tex("forest"))
	var bins := {}
	for t in spots:
		var key := Vector2i(floori(t.origin.x / 96.0), floori(t.origin.z / 96.0))
		if not bins.has(key):
			bins[key] = []
		bins[key].append(t)
	for key: Vector2i in bins:
		var list: Array = bins[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
			var v := _rng.randf_range(0.80, 1.10)
			mm.set_instance_color(i, Color(v, v, v))
		add_multi(mm, mat)


## Two-rail log fences. Physics treats the same line as solid (CourseDef.fence_at).
func _make_fences() -> void:
	var mat := Materials.textured(Textures.get_tex("fence"))
	for f in course.fences:
		var s := f.x + 1.0
		while s < f.y - 1.0:
			var kit := MeshKit.new()
			var stop := minf(s + 48.0, f.y - 1.0)
			var last := Vector3.INF
			var at := s
			while at <= stop + 0.01:
				var xz := course.to_world_xz(at, course.fence_at(at, f.z))
				var p := Vector3(xz.x, field.height(xz.x, xz.y), xz.y)
				var t := course.tangent_at(at)
				kit.uv_rect = Rect2(0, 0, 0.6, 1)
				kit.box(p + Vector3(0, 0.45, 0), Vector3(0.24, 1.75, 0.24), Color(0.85, 0.85, 0.85), Basis(Vector3.UP, atan2(-t.x, -t.y)))
				if last != Vector3.INF:
					kit.uv_rect = Rect2(0, 0, 1, 1)
					for y: float in [0.52, 1.02]:
						_rail(kit, last + Vector3(0, y, 0), p + Vector3(0, y, 0), 0.085)
				last = p
				at += 3.0
			place(kit, mat, Transform3D.IDENTITY)
			s = at - 3.0
			if stop >= f.y - 1.01:
				break


static func _rail(kit: MeshKit, a: Vector3, b: Vector3, r: float) -> void:
	var out := (b - a).cross(Vector3.UP).normalized() * r
	var up := Vector3.UP * r
	kit.face(a + up - out, b + up - out, b + up + out, a + up + out, Color(1.25, 1.25, 1.25))
	kit.face(b + up - out, a + up - out, a - up - out, b - up - out, Color.WHITE)
	kit.face(a + up + out, b + up + out, b - up + out, a - up + out, Color.WHITE)


## Upright frame on the snow at a course position: +X across, +Z back uphill.
func frame(s: float, u: float) -> Transform3D:
	var p := course.to_world_xz(s, u)
	var t := course.tangent_at(s)
	return Transform3D(Basis(Vector3(-t.y, 0, t.x), Vector3.UP, Vector3(-t.x, 0, -t.y)), Vector3(p.x, field.height(p.x, p.y), p.y))


## Banner across the piste on two padded towers.
func _make_gate(s: float, base: Color, slash: Color, text: String) -> void:
	var half := CourseDef.key_at(course.width_keys, s) * 0.62
	var xf := frame(s, 0)
	var posts := MeshKit.new()
	for side: float in [-1.0, 1.0]:
		var p := course.to_world_xz(s, half * side)
		var foot := field.height(p.x, p.y) - xf.origin.y
		posts.uv_rect = Rect2(0, 0, 1, 4)
		posts.box(Vector3(half * side, (7.0 + foot) * 0.5, 0), Vector3(0.7, 7.0 - foot + 0.6, 0.7), Color.WHITE)
		field.add_obstacle(p.x, p.y, 0.6)
	place(posts, Materials.textured(Textures.get_tex("stripes")), xf)
	var banner := MeshKit.new()
	var a := Vector3(-half, 7.2, 0.4)
	var b := Vector3(half, 7.2, 0.4)
	var drop := Vector3(0, -2.6, 0)
	var back := Vector3(0, 0, -0.8)
	banner.face(a, b, b + drop, a + drop, Color.WHITE)
	banner.face(b + back, a + back, a + back + drop, b + back + drop, Color.WHITE)
	banner.uv_rect = Rect2(0.5, 0.97, 0, 0)
	banner.face(a + drop, b + drop, b + drop + back, a + drop + back, Color.WHITE)
	place(banner, Materials.textured(Textures.sign_tex(text, base, slash, BitFont.SNOW), 0.45), xf)


## A flag on each edge of the piste where split times are taken.
func _make_split(s: float) -> void:
	var tex := Materials.textured(Textures.get_tex("stripes"))
	for side: float in [-1.0, 1.0]:
		var u := (CourseDef.key_at(course.width_keys, s) + 0.6) * side
		var pole := MeshKit.new()
		pole.box(Vector3(0, 2.0, 0), Vector3(0.12, 4.4, 0.12), Color(0.5, 0.5, 0.55))
		var tall := MeshKit.new()
		for face: float in [-1.0, 1.0]:
			tall.face(Vector3(0.5 * face, 4.0, 0), Vector3(-0.5 * face, 4.0, 0), Vector3(-0.5 * face, 1.2, 0), Vector3(0.5 * face, 1.2, 0), Color.WHITE)
		place(pole, Materials.prop(), frame(s, u))
		place(tall, tex, frame(s, u - 0.55 * side))


## Trackside boards for made-up sponsors.
func _make_boards() -> void:
	var brands := [
		["360", Color(0.10, 0.20, 0.62), Color(1.0, 0.46, 0.08), BitFont.GOLD],
		["RIMEWAX", Color(0.80, 0.08, 0.20), Color(1.0, 0.86, 0.20), BitFont.SNOW],
		["SKARN", Color(0.04, 0.50, 0.50), Color(0.10, 0.12, 0.30), BitFont.SNOW],
	]
	var mats: Array[ShaderMaterial] = []
	for b: Array in brands:
		mats.append(Materials.textured(Textures.sign_tex(b[0], b[1], b[2], b[3]), 0.35))
	var n := 0
	var s := course.start_s + 330.0  # none near the start, where beginners wander
	while s < course.finish_s:
		var side := 1.0 if n % 2 == 0 else -1.0
		if course.on_trail(s, (CourseDef.key_at(course.width_keys, s) + 5.0) * side, 5.0):
			side = -side
		var u := (CourseDef.key_at(course.width_keys, s) + 5.0) * side
		var kit := MeshKit.new()
		kit.face(Vector3(-2.6, 1.75, 0), Vector3(2.6, 1.75, 0), Vector3(2.6, 0.35, 0), Vector3(-2.6, 0.35, 0), Color.WHITE)
		kit.uv_rect = Rect2(0.5, 0.97, 0, 0)
		kit.face(Vector3(2.6, 1.75, -0.02), Vector3(-2.6, 1.75, -0.02), Vector3(-2.6, 0.35, -0.02), Vector3(2.6, 0.35, -0.02), Color(1.6, 1.6, 1.8))
		for x: float in [-2.0, 2.0]:
			kit.box(Vector3(x, 0.2, -0.1), Vector3(0.14, 2.6, 0.14), Color.WHITE)
		var xf := frame(s, u)
		xf.basis = xf.basis * Basis(Vector3.UP, -0.75 * side)
		place(kit, mats[n % mats.size()], xf)
		for x: float in [-1.8, 0.0, 1.8]:
			var q := xf * Vector3(x, 0, 0)
			field.add_obstacle(q.x, q.z, 0.35)
		n += 1
		s += 260.0


## Snow-capped boulders among the trees.
func _make_rocks() -> void:
	var spots: Array[Transform3D] = []
	var s := 60.0
	while s < course.finish_s:
		for side: float in [-1.0, 1.0]:
			if _rng.randf() < 0.55:
				var u := (CourseDef.key_at(course.width_keys, s) + _rng.randf_range(9.0, 34.0)) * side
				var xz := course.to_world_xz(s, u)
				var big := _rng.randf_range(0.8, 2.2)
				if course.on_trail(s, u, 4.0):
					continue
				spots.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(big * 1.3, big, big)), Vector3(xz.x, field.height(xz.x, xz.y), xz.y)))
				field.add_obstacle(xz.x, xz.y, 0.95 * big)
		s += 21.0
	var kit := MeshKit.new()
	kit.loft([
		[Vector3(0.10, 0.95, 0), 0.30, 0.25, Color.WHITE],
		[Vector3(0.05, 0.62, 0.05), 0.80, 0.70, Color.WHITE],
		[Vector3(0, -0.5, 0), 1.05, 1.0, Color(0.7, 0.72, 0.8)],
	], 6, true, false)
	for i in kit.verts.size():
		var j := i % 7 % 6
		kit.verts[i] *= Vector3(1.0 + 0.18 * sin(j * 2.6), 1.0 + 0.16 * cos(j * 1.9), 1.0 + 0.18 * cos(j * 3.1))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = kit.build(true)
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i])
	add_multi(mm, Materials.textured(Textures.get_tex("rock")))


## Start hut beside the gate, windows still lit from the night.
func _make_lodge() -> void:
	var xf := frame(course.start_s + 1.0, -19.0)
	var walls := MeshKit.new()
	walls.box(Vector3(0, 1.9, 0), Vector3(6, 4.4, 8), Color.WHITE)
	walls.uv_rect = Rect2(0, 0, 1, 0.3)
	for z: float in [4.0, -4.0]:
		var a := walls.vert(Vector3(-3, 4.1, z), Color.WHITE, Vector2(0, 1))
		walls.vert(Vector3(0, 6.5, z), Color.WHITE, Vector2(0.5, 0))
		walls.vert(Vector3(3, 4.1, z), Color.WHITE, Vector2(1, 1))
		if z > 0:
			walls.tri(a, a + 1, a + 2)
		else:
			walls.tri(a, a + 2, a + 1)
	place(walls, Materials.textured(Textures.get_tex("logs"), 0.35), xf)
	var roof := MeshKit.new()
	for side: float in [-1.0, 1.0]:
		roof.box(Vector3(1.85 * side, 5.15, 0), Vector3(5.0, 0.5, 9.4), Color.WHITE, Basis(Vector3.BACK, -0.72 * side))
	place(roof, Materials.textured(Textures.get_tex("roof")), xf)
	var chimney := MeshKit.new()
	chimney.box(Vector3(1.4, 6.6, -2), Vector3(0.9, 2.0, 0.9), Color.WHITE)
	place(chimney, Materials.textured(Textures.get_tex("rock")), xf)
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
	var mat := Materials.shader("sky")
	mat.set_shader_parameter("clouds", Textures.get_tex("clouds"))
	mat.set_shader_parameter("stars", k.get("stars", 0.0))
	mat.set_shader_parameter("sun_disc", k.get("sun_disc", 1.0))
	var mist: Color = k.get("mist", haze)
	mat.set_shader_parameter("mist", Vector3(mist.r, mist.g, mist.b))
	if k.get("overcast", 0.0) > 0.0:
		mat.set_shader_parameter("overcast", k.overcast)
		mat.set_shader_parameter("strip", ImageTexture.create_from_image(_cloud))
	mat.render_priority = -100
	var m := MeshInstance3D.new()
	m.mesh = kit.build()
	m.material_override = mat
	m.custom_aabb = AABB(Vector3.ONE * -1e5, Vector3.ONE * 2e5)
	add_child(m)


## The painted mountain strip, bent round the horizon.
func _make_backdrop() -> void:
	const STEPS := 32
	const LOW := -6.5
	const HIGH := 8.0
	var kit := MeshKit.new()
	for i in STEPS + 1:
		var az := TAU * i / STEPS
		for e: float in [HIGH, LOW]:
			var el := deg_to_rad(e)
			kit.vert(Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el)) * 95.0, Color.WHITE, Vector2(2.0 * i / STEPS + 0.13, 0.0 if e == HIGH else 1.0))
	for i in STEPS:
		var a := i * 2
		kit.tri(a, a + 2, a + 3)
		kit.tri(a, a + 3, a + 1)
	var mat := Materials.shader("backdrop")
	mat.set_shader_parameter("tex", ImageTexture.create_from_image(_peaks))
	mat.render_priority = -99
	var m := MeshInstance3D.new()
	m.mesh = kit.build()
	m.material_override = mat
	m.custom_aabb = AABB(Vector3.ONE * -1e5, Vector3.ONE * 2e5)
	add_child(m)
