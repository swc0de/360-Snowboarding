class_name TerrainField
extends RefCounted
## The rideable surface: a smooth height field plus ramps and obstacles.
## Physics, meshes, camera and AI all read the same surface.

const CELL := 2.0
const BIN := 16.0

var course: CourseDef
var origin := Vector2.ZERO
var nx := 0
var nz := 0
var heights: PackedFloat32Array
var ice: PackedFloat32Array
var powder: PackedFloat32Array
var inside: PackedByteArray      ## 1 where the grid lies within the course band.
var course_s: PackedFloat32Array
var course_u: PackedFloat32Array
var obstacles: Dictionary = {}   ## Vector2i bin -> Array of Vector3(x, z, radius)


func build(def: CourseDef) -> void:
	course = def
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in def.line:
		lo = lo.min(p)
		hi = hi.max(p)
	lo -= Vector2.ONE * (def.band + 6.0)
	hi += Vector2.ONE * (def.band + 6.0)
	origin = (lo / CELL).floor() * CELL
	nx = int((hi.x - origin.x) / CELL) + 2
	nz = int((hi.y - origin.y) / CELL) + 2
	var total := nx * nz
	heights.resize(total)
	ice.resize(total)
	powder.resize(total)
	inside.resize(total)
	course_s.resize(total)
	course_u.resize(total)

	var noise := FastNoiseLite.new()
	noise.seed = def.seed_value
	noise.frequency = 0.02
	noise.fractal_octaves = 3
	# Nearest centreline point per 16 m block, searched in full, so a cell beside a
	# sharp bend never settles on the wrong leg of it.
	const BLOCK := 8
	var across := ceili(float(nx) / BLOCK)
	var hints := PackedInt32Array()
	for j in ceili(float(nz) / BLOCK):
		for i in across:
			hints.append(def.nearest_index_global(origin + Vector2(i + 0.5, j + 0.5) * CELL * BLOCK))
	var far := def.band + 5.0
	for j in nz:
		for i in nx:
			var p := origin + Vector2(i, j) * CELL
			var hint := hints[(j / BLOCK) * across + i / BLOCK]
			var k := j * nx + i
			# Empty country well away from the course.
			if p.distance_squared_to(def.line[hint]) > (far + 24.0) * (far + 24.0):
				course_u[k] = far
				heights[k] = def.base_height[hint] + def.beyond
				powder[k] = 1.0
				continue
			hint = def.nearest_index(p, hint)
			var c := def.to_course(p, hint)
			var a := absf(c.y)
			course_s[k] = c.x
			course_u[k] = c.y
			inside[k] = 1 if a < def.band else 0
			var w := CourseDef.key_at(def.width_keys, c.x)
			var trail := 0.0
			var fluff := 0.0
			for t in def.trails:
				var on := t.weight(c.x, c.y)
				if on > trail:
					trail = on
					fluff = t.powder
			var rough := 0.16 + 1.5 * smoothstep(w + 2.0, w + 26.0, a) * (1.0 - trail)
			heights[k] = def.surface(c.x, c.y) + noise.get_noise_2d(p.x, p.y) * rough
			var snow := def.snow(c.x, c.y)
			# Off the piste is always soft.
			var soft := smoothstep(w - 1.0, w + 4.0, a)
			ice[k] = snow.x * (1.0 - soft)
			powder[k] = maxf(snow.y * (1.0 - trail), lerpf(soft, minf(soft, fluff), trail))


func contains(x: float, z: float) -> bool:
	var i := int((x - origin.x) / CELL)
	var j := int((z - origin.y) / CELL)
	return i >= 1 and j >= 1 and i < nx - 2 and j < nz - 2


## Fills `out` with the surface at (x, z). Quadratic B-spline, so slope is
## continuous and the board never feels the grid.
func sample(x: float, z: float, out: GroundSample) -> void:
	var gx := clampf((x - origin.x) / CELL, 1.0, nx - 2.001)
	var gz := clampf((z - origin.y) / CELL, 1.0, nz - 2.001)
	var i := int(gx + 0.5)
	var j := int(gz + 0.5)
	var tx := gx - i
	var tz := gz - j
	var ax := 0.5 - tx
	var bx := 0.5 + tx
	var az := 0.5 - tz
	var bz := 0.5 + tz
	var wx0 := 0.5 * ax * ax
	var wx1 := 0.75 - tx * tx
	var wx2 := 0.5 * bx * bx
	var k := (j - 1) * nx + i
	var r0 := heights[k - 1] * wx0 + heights[k] * wx1 + heights[k + 1] * wx2
	var d0 := -heights[k - 1] * ax - heights[k] * 2.0 * tx + heights[k + 1] * bx
	k += nx
	var r1 := heights[k - 1] * wx0 + heights[k] * wx1 + heights[k + 1] * wx2
	var d1 := -heights[k - 1] * ax - heights[k] * 2.0 * tx + heights[k + 1] * bx
	var mid := k
	k += nx
	var r2 := heights[k - 1] * wx0 + heights[k] * wx1 + heights[k + 1] * wx2
	var d2 := -heights[k - 1] * ax - heights[k] * 2.0 * tx + heights[k + 1] * bx
	var wz0 := 0.5 * az * az
	var wz1 := 0.75 - tz * tz
	var wz2 := 0.5 * bz * bz
	var h := r0 * wz0 + r1 * wz1 + r2 * wz2
	var hx := (d0 * wz0 + d1 * wz1 + d2 * wz2) / CELL
	var hz := (-r0 * az - r1 * 2.0 * tz + r2 * bz) / CELL
	out.ice = ice[mid]
	out.powder = powder[mid]
	for ramp in course.ramps:
		var add := ramp.add_at(x, z)
		if add.x > 0.0:
			h += add.x
			hx += add.y * ramp.dir.x - add.z * ramp.dir.y
			hz += add.y * ramp.dir.y + add.z * ramp.dir.x
			out.ice = 0.0
			out.powder = 0.0
	out.height = h
	out.normal = Vector3(-hx, 1.0, -hz).normalized()


func height(x: float, z: float) -> float:
	var g := GroundSample.new()
	sample(x, z, g)
	return g.height


func add_obstacle(x: float, z: float, radius: float) -> void:
	# Filed under every bin it touches, so big things are solid all over.
	for i in range(floori((x - radius) / BIN), floori((x + radius) / BIN) + 1):
		for j in range(floori((z - radius) / BIN), floori((z + radius) / BIN) + 1):
			var key := Vector2i(i, j)
			if not obstacles.has(key):
				obstacles[key] = []
			obstacles[key].append(Vector3(x, z, radius))


## First obstacle overlapping a circle, or Vector3.ZERO.
func hit_obstacle(x: float, z: float, radius: float) -> Vector3:
	var x0 := floori((x - 2.0) / BIN)
	var x1 := floori((x + 2.0) / BIN)
	var z0 := floori((z - 2.0) / BIN)
	var z1 := floori((z + 2.0) / BIN)
	for bx in range(x0, x1 + 1):
		for bz in range(z0, z1 + 1):
			var cell: Variant = obstacles.get(Vector2i(bx, bz))
			if cell == null:
				continue
			for o: Vector3 in cell:
				var r := o.z + radius
				var dx := x - o.x
				var dz := z - o.y
				if dx * dx + dz * dz < r * r:
					return o
	return Vector3.ZERO
