class_name CourseView
extends Node3D
## Turns a TerrainField into meshes: snow, ramps, trees, markers, gates, sky.

const CHUNK := 32
const YARD := 48.0         ## Metres a side of the squares that scenery is gathered into.
const COARSE := 108.0    ## Metres at which the ground is drawn half as finely.
## What is only drawn over part of the way: the side of the squares it is gathered
## into, how far off it changes over, and who it changes over with.
const TIERS := {
	"kit_near": [24.0, 28.0, "near"],        # trim, icicles and the like
	"kit_people": [24.0, 46.0, "people"], "crowd0_far": [24.0, 46.0, "people"], "crowd1_far": [24.0, 46.0, "people"],
	"kit_house": [24.0, 43.0, "house"], "kit_house_far": [24.0, 43.0, "house"], "cliff_fine": [24.0, 62.0, "cliff"],
	"kit_fine": [YARD, 82.0, "fine"], "kit_far": [YARD, 82.0, "fine"], "contact": [YARD, 82.0, "fine"],
}

var field: TerrainField
var course: CourseDef
var _node_h: PackedFloat32Array
var _node_n: PackedVector3Array
var _sun_seen: PackedFloat32Array
var _sun: Vector3
var _peaks: Image
var _cloud: Image
var _rng := RandomNumberGenerator.new()
var _lock := Mutex.new()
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
		WorkerThreadPool.add_task(func() -> void: _peaks = Peaks.paint(course.look), true),
		WorkerThreadPool.add_task(func() -> void: _cloud = Textures.overcast(course.look), true),
	]
	Textures.prepare(["kit", course.look.get("rock", "cliff"), "packed", "ice", "powder", "ramp"] + course.paints)
	Trees.prepare()
	var trees := _scatter_trees()
	var forest := _plan_forest()
	_bake_nodes()
	_bake_shade(trees)
	if course.look.has("shadow_reach"):
		_shade_trees(forest, 8.0)
	_shade_trees(_casters(), 1.0)
	_make_terrain()
	for r in course.ramps:
		Trackside.ramp(self, r)
	_make_trees(trees, forest)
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
	var inside := field.inside
	_sun_seen.resize(nx * nz)
	_sun_seen.fill(1.0)
	const INV := 0.5 / TerrainField.CELL
	# In strips of rows, each on a thread of its own.
	const STRIPS := 12
	var made := []
	made.resize(STRIPS)
	var work := func(n: int) -> void:
		var from := nz * n / STRIPS
		var to := nz * (n + 1) / STRIPS
		var highs := PackedFloat32Array()
		var ups := PackedVector3Array()
		highs.resize((to - from) * nx)
		ups.resize((to - from) * nx)
		for j in range(maxi(from, 1), mini(to, nz - 1)):
			for i in range(1, nx - 1):
				var k := j * nx + i
				if inside[k] == 0 and inside[k + 1] == 0 and inside[k - 1] == 0 \
						and inside[k + nx] == 0 and inside[k - nx] == 0:
					continue
				var up := h[k - nx - 1] * 0.125 + h[k - nx] * 0.75 + h[k - nx + 1] * 0.125
				var mid := h[k - 1] * 0.125 + h[k] * 0.75 + h[k + 1] * 0.125
				var dn := h[k + nx - 1] * 0.125 + h[k + nx] * 0.75 + h[k + nx + 1] * 0.125
				highs[k - from * nx] = up * 0.125 + mid * 0.75 + dn * 0.125
				ups[k - from * nx] = Vector3((h[k - 1] - h[k + 1]) * INV, 1.0, (up - dn) * INV).normalized()
		made[n] = [highs, ups]
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(work, STRIPS, -1, true))
	_node_h.clear()
	_node_n.clear()
	for one: Array in made:
		_node_h.append_array(one[0])
		_node_n.append_array(one[1])


## Long, soft shadows baked into the snow: from the hill itself and from trees.
func _bake_shade(trees: Array[Transform3D]) -> void:
	var nx := field.nx
	var sun: Vector3 = (course.look.sun_dir as Vector3).normalized()
	var flat := Vector2(sun.x, sun.z)
	var rise := sun.y / flat.length()
	flat = flat.normalized()
	# In strips of rows, each on a thread of its own.
	const STRIPS := 12
	var nz := field.nz
	var inside := field.inside
	var far_u := field.course_u
	var node_h := _node_h
	var strips := []
	strips.resize(STRIPS)
	var work := func(n: int) -> void:
		var from := nz * n / STRIPS
		var to := nz * (n + 1) / STRIPS
		var out := PackedFloat32Array()
		out.resize((to - from) * nx)
		out.fill(1.0)
		for j in range(maxi(from, 2), mini(to, nz - 2)):
			for i in range(2, nx - 2):
				var k := j * nx + i
				if inside[k] == 0 or absf(far_u[k]) > 72.0:
					continue
				var dark := 0.0
				for d: float in [6.0, 14.0, 26.0, 44.0]:
					var gx := clampi(i + roundi(flat.x * d / TerrainField.CELL), 1, nx - 2)
					var gz := clampi(j + roundi(flat.y * d / TerrainField.CELL), 1, nz - 2)
					var q := gz * nx + gx
					if inside[q] == 0:
						break
					var over := node_h[q] - (node_h[k] + d * rise)
					dark = maxf(dark, clampf(over / (0.5 + d * 0.06), 0.0, 1.0))
				out[k - from * nx] = 1.0 - dark * 0.85
		strips[n] = out
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(work, STRIPS, -1, true))
	_sun_seen.clear()
	for one: PackedFloat32Array in strips:
		_sun_seen.append_array(one)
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


## What a course says will stand on it and throw shade: walls, roofs, wheels.
func _casters() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for c in course.casters():
		var xz := course.to_world_xz(c.x, c.y)
		out.append(Transform3D(Basis.from_scale(Vector3(1.0, c.z, 1.0)), Vector3(xz.x, 0.0, xz.y)))
	return out


func _make_terrain() -> void:
	var mat := Materials.shader("terrain")
	mat.set_shader_parameter("packed_tex", Textures.get_tex("packed"))
	mat.set_shader_parameter("powder_tex", Textures.get_tex("powder"))
	mat.set_shader_parameter("ice_tex", Textures.get_tex("ice"))
	mat.set_shader_parameter("rock_tex", Textures.get_tex(course.look.get("rock", "cliff")))
	mat.set_shader_parameter("rock_scale", course.look.get("rock_scale", Vector2(0.125, 0.125)))
	mat.set_shader_parameter("rock_beds", course.look.get("rock_beds", 0.0))
	mat.set_shader_parameter("pipe", course.pipe)
	mat.set_shader_parameter("ash", course.look.get("ash", 0.0))
	var lamp: Color = course.look.get("glow_light", Color(1.30, 0.84, 0.52))
	mat.set_shader_parameter("glow_light", Vector3(lamp.r, lamp.g, lamp.b))
	mat.set_shader_parameter("glow_flicker", course.look.get("glow_flicker", 0.10))
	var corners: Array[Vector2i] = []
	for cj in range(1, field.nz - 2, CHUNK):
		for ci in range(1, field.nx - 2, CHUNK):
			corners.append(Vector2i(ci, cj))
	var made := []
	made.resize(corners.size())
	course.glow(0.0, 0.0)      # some hills list their lamps on the first call
	var job := WorkerThreadPool.add_group_task(func(i: int) -> void: made[i] = _chunk(corners[i].x, corners[i].y), corners.size(), -1, true)
	WorkerThreadPool.wait_for_group_task_completion(job)
	for one: Array in made:
		if one.is_empty():
			continue
		var coarse: PackedInt32Array = one.pop_back()
		var node: MeshInstance3D = null
		for far in 2:
			if far == 1:
				one[Mesh.ARRAY_INDEX] = coarse
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, one)
			var m := MeshInstance3D.new()
			m.mesh = mesh
			m.material_override = mat
			if far == 0:
				node = m
				m.visibility_range_end = COARSE
			else:
				m.custom_aabb = node.mesh.get_aabb()      # both change over at one distance
				m.visibility_range_begin = COARSE
				m.visibility_range_end = course.look.fog_far + 80.0
			add_child(m)


## The arrays for one square of ground, and after them the indices for seeing it
## from afar: half as fine, but whole along its border, so that no gaps open.
func _chunk(ci: int, cj: int) -> Array:
	var nx := field.nx
	# Held here, as fetching a member for every point is slow with many threads at it.
	var inside := field.inside
	var heights := field.heights
	var along := field.course_s
	var across := field.course_u
	var ice := field.ice
	var powder := field.powder
	var node_h := _node_h
	var node_n := _node_n
	var sun_seen := _sun_seen
	var wi := mini(CHUNK, field.nx - 2 - ci)
	var wj := mini(CHUNK, field.nz - 2 - cj)
	var idx := PackedInt32Array()
	for j in wj:
		for i in wi:
			var k := (cj + j) * nx + ci + i
			if inside[k] + inside[k + 1] + inside[k + nx] + inside[k + nx + 1] < 4:
				continue
			var a := j * (wi + 1) + i
			var b := a + 1
			var c := a + wi + 1
			var d := c + 1
			# Split along the flatter diagonal, so ridges stay clean.
			if absf(node_h[k] - node_h[k + nx + 1]) < absf(node_h[k + 1] - node_h[k + nx]):
				idx.append_array([a, b, d, a, d, c])
			else:
				idx.append_array([a, b, c, b, d, c])
	if idx.is_empty():
		return []
	# From afar: blocks of two by two cells become one. Those on the border, or by a
	# gap, stay whole; where they meet a big one they leave out the point between, as
	# otherwise a hairline of sky would show there.
	var coarse := PackedInt32Array()
	var row := wi + 1
	var bw := (wi + 1) / 2
	var bh := (wj + 1) / 2
	var state := PackedByteArray()      # 0 gaps in it, 1 full, 2 to be drawn big
	state.resize(bw * bh)
	for bj in bh:
		for bi in bw:
			var k := (cj + bj * 2) * nx + ci + bi * 2
			var full := bi * 2 + 2 <= wi and bj * 2 + 2 <= wj
			if full:
				for q: int in [0, 1, 2, nx, nx + 1, nx + 2, nx * 2, nx * 2 + 1, nx * 2 + 2]:
					full = full and inside[k + q] == 1
			state[bj * bw + bi] = 1 if full else 0
	for bj in range(1, bh - 1):
		for bi in range(1, bw - 1):
			var o := bj * bw + bi
			if state[o] and state[o - 1] and state[o + 1] and state[o - bw] and state[o + bw]:
				state[o] = 2
	for bj in bh:
		for bi in bw:
			var o := bj * bw + bi
			var i := bi * 2
			var j := bj * 2
			var k := (cj + j) * nx + ci + i
			var a := j * row + i
			if state[o] == 2:
				if absf(node_h[k] - node_h[k + nx * 2 + 2]) < absf(node_h[k + 2] - node_h[k + nx * 2]):
					coarse.append_array([a, a + 2, a + row * 2 + 2, a, a + row * 2 + 2, a + row * 2])
				else:
					coarse.append_array([a, a + 2, a + row * 2, a + 2, a + row * 2 + 2, a + row * 2])
			elif state[o] == 1:
				var ring := [a]
				if bj == 0 or state[o - bw] != 2:
					ring.append(a + 1)
				ring.append(a + 2)
				if bi == bw - 1 or state[o + 1] != 2:
					ring.append(a + row + 2)
				ring.append(a + row * 2 + 2)
				if bj == bh - 1 or state[o + bw] != 2:
					ring.append(a + row * 2 + 1)
				ring.append(a + row * 2)
				if bi == 0 or state[o - 1] != 2:
					ring.append(a + row)
				for n in ring.size():
					coarse.append_array([a + row + 1, ring[n], ring[(n + 1) % ring.size()]])
			else:
				for dj in mini(2, wj - j):
					for di in mini(2, wi - i):
						var at := k + dj * nx + di
						if inside[at] + inside[at + 1] + inside[at + nx] + inside[at + nx + 1] == 4:
							var c := a + dj * row + di
							if absf(node_h[at] - node_h[at + nx + 1]) < absf(node_h[at + 1] - node_h[at + nx]):
								coarse.append_array([c, c + 1, c + row + 1, c, c + row + 1, c + row])
							else:
								coarse.append_array([c, c + 1, c + row, c + 1, c + row + 1, c + row])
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
			v[q] = Vector3(field.origin.x + (ci + i) * TerrainField.CELL, node_h[k], field.origin.y + (cj + j) * TerrainField.CELL)
			n[q] = node_n[k]
			# Hollows gather blue, crests catch light.
			var bend := heights[k] * 4.0 - heights[k - 1] - heights[k + 1] - heights[k - nx] - heights[k + nx]
			var ao := clampf(1.0 + bend * 0.14, 0.80, 1.06)
			col[q] = Color(clampf((ao - 0.80) / 0.20, 0.0, 1.0), course.rock(along[k], across[k]), course.glow(along[k], across[k]), sun_seen[k])
			uv[q] = Vector2(across[k], along[k])
			uv2[q] = Vector2(ice[k], powder[k])
			q += 1
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_COLOR] = col
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = idx
	arrays.append(coarse)
	return arrays


# --- Gathering ---------------------------------------------------------------
#
# Things are built one by one but drawn by the yard: everything of one material
# in one square of the hill goes into one mesh.

## The kit that things of this material are added to round here.
func stock(mat: String, at: Vector3) -> SlopeKit:
	var yard: float = TIERS[mat][0] if TIERS.has(mat) else YARD
	var key := [mat, floori(at.x / yard), floori(at.z / yard)]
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
			"kit", "kit_near", "kit_people", "kit_house", "kit_house_far", "kit_fine", "kit_far":
				m = Materials.shader_tex("lamp", Textures.get_tex("kit"))
				m.set_shader_parameter("fill", course.look.get("prop_fill", 0.12))
			"crowd0", "crowd1", "crowd0_far", "crowd1_far":
				m = Materials.shader("cutout")
				m.set_shader_parameter("tex", Textures.get_tex(name.left(6)))
			"cliff_fine": m = material("cliff")
			"contact": m = Materials.shader("contact")
			_: m = Materials.textured(Textures.get_tex(name), course.look.get("prop_fill", 0.12))
		_mats[name] = m
	return _mats[name]


## Leaves part of a prop to be added to the stock. Props may be built on several threads.
func hand(mat: String, at: Vector3, what: Array) -> void:
	_lock.lock()
	stock(mat, at).waiting.append(what)
	_lock.unlock()


## Turns the gathered kits into meshes. The sums are shared between threads.
func _unload() -> void:
	var keys := _stock.keys()
	var kits := _stock.values()
	var made := []
	made.resize(kits.size())
	var work := func(i: int) -> void:
		var kit: SlopeKit = kits[i]
		for w: Array in kit.waiting:
			if w[0]:
				(w[0] as Prop).settle(w[1], w[2])
			kit.append(w[1], (w[0] as Prop).xf if w[0] else Transform3D.IDENTITY)
		kit.waiting.clear()
		if kit.indices.size():
			made[i] = kit.surface(true)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(work, kits.size(), -1, true))
	var boxes := {}      # near and far versions of one square must change over at one distance
	var nodes: Array[MeshInstance3D] = []
	for i in keys.size():
		var m: MeshInstance3D = null
		if made[i] != null:
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, made[i])
			m = MeshInstance3D.new()
			m.mesh = mesh
			m.material_override = material(keys[i][0])
			if TIERS.has(keys[i][0]):
				var square := [TIERS[keys[i][0]][2], keys[i][1], keys[i][2]]
				boxes[square] = (boxes[square] as AABB).merge(mesh.get_aabb()) if boxes.has(square) else mesh.get_aabb()
		nodes.append(m)
	for i in keys.size():
		var m := nodes[i]
		if m == null:
			continue
		m.visibility_range_end = _seen_to(m.mesh.get_aabb())
		if TIERS.has(keys[i][0]):
			var tier: Array = TIERS[keys[i][0]]
			var box: AABB = boxes[[tier[2], keys[i][1], keys[i][2]]]
			m.custom_aabb = box
			var reach: float = tier[1] + minf(box.size.length() * 0.5, tier[0] * 0.75)
			if (keys[i][0] as String).ends_with("_far"):
				m.visibility_range_begin = reach
			else:
				m.visibility_range_end = reach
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


## The two draws that once chose a tree's card and tint are kept as they were:
## everything placed after them depends on it.
func _make_trees(trees: Array[Transform3D], forest: Array[Transform3D]) -> void:
	var lone := []
	for t in trees:
		lone.append([t, _rng.randf() >= 0.6, 1.0])
	for t: Array in lone:
		t[2] = _rng.randf_range(0.82, 1.05)
		_rng.randf()
	var stands := []
	for t in forest:
		var at := course.to_course(Vector2(t.origin.x, t.origin.z), course.nearest_index_global(Vector2(t.origin.x, t.origin.z)))
		var out := absf(at.y) - CourseDef.key_at(course.width_keys, at.x)
		stands.append([t, _rng.randf_range(0.80, 1.10), out < Trees.NEAR_STAND + 1.0 or course.on_trail(at.x, at.y, Trees.NEAR_STAND)])
	Trees.plant(self, lone, stands)


## The colour a tree takes from where it stands: half the shade and lamplight that
## falls on the snow at its foot.
func tree_light(at: Vector3, v: float) -> Color:
	var c := light_at(at.x, at.z, Vector3.UP)
	return Color(v * lerpf(1.0, c.r, 0.45), v * lerpf(1.0, c.g, 0.45), v * lerpf(1.0, c.b, 0.45))


## Which way bent trees and drifts point on this hill.
func wind_turn() -> float:
	var w: Vector3 = course.look.get("wind", Vector3(0.8, 0, 0.4))
	return atan2(-w.z, w.x)


func add_multi(mm: MultiMesh, mat: Material = null) -> void:
	# In squares, so that what is behind the camera or far down the hill is left out.
	var squares := {}
	for i in mm.instance_count:
		var at := mm.get_instance_transform(i).origin
		var key := Vector2i(floori(at.x / 96.0), floori(at.z / 96.0))
		if not squares.has(key):
			squares[key] = []
		squares[key].append(i)
	for key: Vector2i in squares:
		var list: Array = squares[key]
		var part := MultiMesh.new()
		part.transform_format = mm.transform_format
		part.use_colors = mm.use_colors
		part.use_custom_data = mm.use_custom_data
		part.mesh = mm.mesh
		part.instance_count = list.size()
		var box := AABB(mm.get_instance_transform(list[0]).origin, Vector3.ZERO)
		for i in list.size():
			part.set_instance_transform(i, mm.get_instance_transform(list[i]))
			if mm.use_colors:
				part.set_instance_color(i, mm.get_instance_color(list[i]))
			if mm.use_custom_data:
				part.set_instance_custom_data(i, mm.get_instance_custom_data(list[i]))
			box = box.expand(mm.get_instance_transform(list[i]).origin)
		var node := MultiMeshInstance3D.new()
		node.multimesh = part
		node.material_override = mat if mat else Materials.prop()
		node.visibility_range_end = _seen_to(box)
		add_child(node)


## How far away to stop drawing something. The engine measures to the middle of
## it, so a thing as long as the course has to be drawn from half its length away.
func _seen_to(box: AABB) -> float:
	return course.look.fog_far + 90.0 + box.size.length() * 0.5


## Edge poles. Their even spacing is what the eye reads speed from.
func _make_markers() -> void:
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
			var foot := Prop.new(self, Transform3D(Basis.IDENTITY, spots[-1].origin), spots.size())
			foot.fine_drift = true
			foot.mound(0, 0, 0.07, 0.16, 0.42, 5, 1.0, 0.5)
			foot.done()
			s += course.pole_gap
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Trackside.pole_kit(course.pole_colors[side]).build(true)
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


## Two-rail log fences. Physics treats the same line as solid (CourseDef.fence_at).
func _make_fences() -> void:
	for f in course.fences:
		var posts: Array[Vector3] = []
		var at := f.x + 1.0
		var n := 0
		while at <= f.y - 0.99:
			var xz := course.to_world_xz(at, course.fence_at(at, f.z))
			posts.append(Vector3(xz.x, field.height(xz.x, xz.y), xz.y))
			at += 3.0
			if posts.size() == 5 or at > f.y - 0.99:
				if posts.size() > 1:
					Trackside.fence(self, posts, int(f.x) * 100 + n)
				posts = [posts[-1]]
				n += 1


## Upright frame on the snow at a course position: +X across, +Z back uphill.
func frame(s: float, u: float) -> Transform3D:
	var p := course.to_world_xz(s, u)
	var t := course.tangent_at(s)
	return Transform3D(Basis(Vector3(-t.y, 0, t.x), Vector3.UP, Vector3(-t.x, 0, -t.y)), Vector3(p.x, field.height(p.x, p.y), p.y))


## Banner across the piste on two padded towers.
func _make_gate(s: float, base: Color, slash: Color, text: String) -> void:
	var half := CourseDef.key_at(course.width_keys, s) * 0.62
	for side: float in [-1.0, 1.0]:
		var p := course.to_world_xz(s, half * side)
		field.add_obstacle(p.x, p.y, 0.6)
	Trackside.gate(self, s, half, Textures.sign_tex(text, base, slash, BitFont.SNOW))


## A flag on each edge of the piste where split times are taken.
func _make_split(s: float) -> void:
	for side: float in [-1.0, 1.0]:
		Trackside.split_flag(self, s, side)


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
		var xf := frame(s, u)
		xf.basis = xf.basis * Basis(Vector3.UP, -0.75 * side)
		Trackside.board(self, xf, mats[n % mats.size()], n)
		for x: float in [-1.8, 0.0, 1.8]:
			var q := xf * Vector3(x, 0, 0)
			field.add_obstacle(q.x, q.z, 0.35)
		n += 1
		s += 260.0


## Snow-capped boulders among the trees.
func _make_rocks() -> void:
	var s := 60.0
	while s < course.finish_s:
		for side: float in [-1.0, 1.0]:
			if _rng.randf() < 0.55:
				var u := (CourseDef.key_at(course.width_keys, s) + _rng.randf_range(9.0, 34.0)) * side
				var xz := course.to_world_xz(s, u)
				var big := _rng.randf_range(0.8, 2.2)
				if course.on_trail(s, u, 4.0):
					continue
				Trackside.boulder(self, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), Vector3(xz.x, field.height(xz.x, xz.y), xz.y)), big)
				field.add_obstacle(xz.x, xz.y, 0.95 * big)
		s += 21.0


## Start hut beside the gate, windows still lit from the night.
func _make_lodge() -> void:
	var xf := frame(course.start_s + 1.0, -19.0)
	Trackside.hut(self, xf)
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
	if k.has("afterglow"):
		mat.set_shader_parameter("afterglow", Vector3(k.afterglow.r, k.afterglow.g, k.afterglow.b))
	mat.set_shader_parameter("aurora", k.get("aurora", 0.0))
	if k.has("sea"):
		mat.set_shader_parameter("sea", Vector3(k.sea.r, k.sea.g, k.sea.b))
		mat.set_shader_parameter("sea_level", course.base_height[-1])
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
	var kit := MeshKit.new()
	for i in STEPS + 1:
		var az := TAU * i / STEPS
		for e: float in [Peaks.HIGH, Peaks.LOW]:
			var el := deg_to_rad(e)
			kit.vert(Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el)) * 95.0, Color.WHITE, Vector2(float(i) / STEPS, 0.0 if e == Peaks.HIGH else 1.0))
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
