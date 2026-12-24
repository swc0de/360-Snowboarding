class_name CourseDef
extends RefCounted
## Describes a course as data plus a few overridable functions.
## Course space: s = metres along the centreline, u = metres to the right of it.

const STEP := 2.0

var title := "UNTITLED"
var subtitle := ""
var practice := false            ## No rivals here.
var park := false                ## Built for tricks: no races here.
var seed_value := 1
var band := 92.0             ## Half-width of generated mountain around the line.
var beyond := 30.0               ## How far above the piste the empty country outside the band is taken to lie.
var control: PackedVector2Array  ## Centreline control points, world XZ.
var slope_keys: PackedVector2Array  ## (s, degrees)
var width_keys: PackedVector2Array  ## (s, half-width of the groomed piste)
var ramps: Array[Ramp] = []
var trails: Array[Trail] = []
var splits: Array[float] = []    ## Distances where the clock is compared with the best run.
var start_s := 14.0
var finish_s := 1000.0
var paints: Array[String] = []   ## Textures of its own that are worth painting ahead of time.
var look: Dictionary = {}
var banks: Array[Vector4] = []   ## Stone banks: (from s, to s, side, height).
var fences: Array[Vector3] = []  ## Log fences: (from s, to s, side).

var drops: Array[Vector2] = []   ## Sheer steps down the whole width: (s, metres).
var pipe := Vector4.ZERO         ## Half-pipe: (from s, to s, half-width, wall height).
var par := 75.0                  ## A decent time in seconds. Sets the trick clock.
var clear: Array[Vector2] = []   ## Stretches of s where no challenge gates may stand.

# What CourseView puts beside the piste unless a course says otherwise.
var forest_rows := 4
var forest_out := 21.0
var hoardings := true
var boulders := true
var lodge := true
var pole_gap := 12.0
var pole_colors: Array[Color] = [Color(1.0, 0.42, 0.08), Color(0.12, 0.40, 0.95)]

const BANK_OUT := 4.0    ## Metres from the piste edge to the foot of a bank.
const BANK_DEEP := 2.2
const FENCE_OUT := 2.4

# Baked centreline.
var line: PackedVector2Array
var tangent: PackedVector2Array
var base_height: PackedFloat32Array
var curvature: PackedFloat32Array
var length := 0.0


## Extra height at a course position. Override.
func shape(_s: float, _u: float) -> float:
	return 0.0


## Snow at a course position as (ice, powder), each 0 to 1. Override.
func snow(_s: float, _u: float) -> Vector2:
	return Vector2.ZERO


## 0 to 1 chance of a tree at a course position. Override.
func tree_density(_s: float, _u: float) -> float:
	return 0.0


## 0 to 1 firelight on the snow. Override.
func glow(_s: float, _u: float) -> float:
	return 0.0


## Things that throw a long shadow over the snow, one for every 2 m of their
## width: (s, u, metres tall). Override.
func casters() -> Array[Vector3]:
	return []


## Adds the course's own scenery. Override.
func decorate(_view: CourseView) -> void:
	pass


## 1 between a and b, with soft ends.
static func zone(s: float, a: float, b: float) -> float:
	return smoothstep(a, a + 8.0, s) * (1.0 - smoothstep(b - 8.0, b, s))


## True on a side trail, or within `margin` metres of its blended edge.
func on_trail(s: float, u: float, margin := 0.0) -> bool:
	for t in trails:
		if s > t.from_s() - margin and s < t.to_s() + margin \
				and absf(u - t.centre_at(s)) < key_at(t.half, s) + margin:
			return true
	return false


## Control points for a line given as (length, degrees turned) sections, right
## positive. Bends ease in and out over a quarter of their length.
static func trace(from: Vector2, sections: Array) -> PackedVector2Array:
	const HOP := 2.0
	var out := PackedVector2Array([from])
	var p := from
	var heading := 0.0
	var walked := 0.0
	for sec: Vector2 in sections:
		var n := roundi(sec.x / HOP)
		for i in n:
			var t := (i + 0.5) / n
			var bend := minf(minf(t, 1.0 - t) / 0.25, 1.0) / 0.75
			heading += deg_to_rad(sec.y) * bend / n
			p += Vector2(sin(heading), -cos(heading)) * HOP
			walked += HOP
			if fmod(walked, 20.0) < 0.01:
				out.append(p)
	return out


## How far up a stone bank a point is: 0 below or beside it, 1 on top.
func _bank(s: float, u: float) -> Vector2:
	for b in banks:
		if s > b.x and s < b.y and u * b.z > 0.0:
			var d := absf(u) - key_at(width_keys, s) - BANK_OUT
			var fade := smoothstep(b.x, b.x + 14.0, s) * (1.0 - smoothstep(b.y - 14.0, b.y, s))
			return Vector2(smoothstep(0.0, BANK_DEEP, d) * b.w * fade, fade * (1.0 - smoothstep(0.9, 2.4, absf(d - BANK_DEEP * 0.5))))
	return Vector2.ZERO


## Height of the ground beside the piste, `d` metres past its edge. Override.
func flank(s: float, d: float, side: float) -> float:
	var lie := 0.8 + 0.35 * sin(s * 0.013 + side * 1.9)
	return lie * (0.011 * d * d if d < 22.0 else 0.484 * d - 5.324)


## Cross-section of the half-pipe: flat floor, curved walls, decks behind.
func pipe_shape(s: float, u: float) -> float:
	if s <= pipe.x or s >= pipe.y:
		return 0.0
	var a := absf(u)
	var fade := smoothstep(pipe.x, pipe.x + 16.0, s) * (1.0 - smoothstep(pipe.y - 16.0, pipe.y, s))
	var flat := pipe.z * 0.40
	var t := clampf((a - flat) / (pipe.z - flat), 0.0, 1.0) * 0.985
	return pipe.w * fade * (1.0 - sqrt(1.0 - t * t)) / 0.8274 * (1.0 - smoothstep(pipe.z + 5.0, pipe.z + 17.0, a))


## 0 to 1 bare stone at a course position.
func rock(s: float, u: float) -> float:
	return _bank(s, u).y


## Lateral position of a fence beside this point, or 0 if there is none.
func fence_at(s: float, side: float) -> float:
	for f in fences:
		if s > f.x and s < f.y and side * f.z > 0.0:
			return (key_at(width_keys, s) + FENCE_OUT) * f.z
	return 0.0


func bake() -> void:
	var curve := Curve2D.new()
	curve.bake_interval = 1.0
	for i in control.size():
		var prev := control[maxi(i - 1, 0)]
		var next := control[mini(i + 1, control.size() - 1)]
		var arm := (next - prev) / 6.0
		curve.add_point(control[i], -arm, arm)
	length = curve.get_baked_length()
	var count := int(length / STEP) + 1
	line.resize(count)
	tangent.resize(count)
	base_height.resize(count)
	curvature.resize(count)
	for i in count:
		line[i] = curve.sample_baked(i * STEP, true)
	for i in count:
		tangent[i] = (line[mini(i + 1, count - 1)] - line[maxi(i - 1, 0)]).normalized()
	var h := 0.0
	for i in count:
		base_height[i] = h
		h -= tan(deg_to_rad(key_at(slope_keys, i * STEP))) * STEP
		for drop in drops:
			if drop.x >= i * STEP and drop.x < (i + 1) * STEP:
				h -= drop.y
		# Averaged over 24 m so banking eases in and out of bends.
		var a := tangent[maxi(i - 6, 0)]
		var b := tangent[mini(i + 6, count - 1)]
		curvature[i] = a.angle_to(b) / (12.0 * STEP)
	for r in ramps:
		r.dir = tangent_at(r.center_s)
		r.origin = to_world_xz(r.center_s, r.offset_u)


static func key_at(keys: PackedVector2Array, s: float) -> float:
	if s <= keys[0].x:
		return keys[0].y
	for i in range(1, keys.size()):
		if s < keys[i].x:
			var t := (s - keys[i - 1].x) / (keys[i].x - keys[i - 1].x)
			return lerpf(keys[i - 1].y, keys[i].y, t * t * (3.0 - 2.0 * t))
	return keys[-1].y


func _lerp_index(s: float) -> Vector2:
	var f := clampf(s / STEP, 0.0, line.size() - 1.001)
	return Vector2(floorf(f), f - floorf(f))


func height_at(s: float) -> float:
	var i := _lerp_index(s)
	return lerpf(base_height[int(i.x)], base_height[int(i.x) + 1], i.y)


func curvature_at(s: float) -> float:
	var i := _lerp_index(s)
	return lerpf(curvature[int(i.x)], curvature[int(i.x) + 1], i.y)


func tangent_at(s: float) -> Vector2:
	var i := _lerp_index(s)
	return tangent[int(i.x)].lerp(tangent[int(i.x) + 1], i.y).normalized()


func to_world_xz(s: float, u: float) -> Vector2:
	var i := _lerp_index(s)
	var p := line[int(i.x)].lerp(line[int(i.x) + 1], i.y)
	var t := tangent_at(s)
	return p + Vector2(-t.y, t.x) * u


## Nearest centreline index to a point, walking from a hint. Cheap when coherent.
func nearest_index(p: Vector2, hint: int) -> int:
	var best := clampi(hint, 0, line.size() - 1)
	var bd := p.distance_squared_to(line[best])
	for dir: int in [1, -1]:
		var i := best + dir
		while i >= 0 and i < line.size():
			var d := p.distance_squared_to(line[i])
			if d >= bd:
				break
			bd = d
			best = i
			i += dir
	return best


## Full search, for the first query or after a teleport.
func nearest_index_global(p: Vector2) -> int:
	var best := 0
	var bd := INF
	for i in range(0, line.size(), 4):
		var d := p.distance_squared_to(line[i])
		if d < bd:
			bd = d
			best = i
	return nearest_index(p, best)


## World XZ to (s, u), given the nearest index.
func to_course(p: Vector2, i: int) -> Vector2:
	var rel := p - line[i]
	var t := tangent[i]
	return Vector2(i * STEP + rel.dot(t), rel.x * -t.y + rel.y * t.x)


## The mountain itself: banked piste, rising flanks, and the course's own features.
func surface(s: float, u: float) -> float:
	var w := key_at(width_keys, s)
	var a := absf(u)
	var hold := clampf(u, -w - 8.0, w + 8.0)
	var h := height_at(s) - hold * clampf(curvature_at(s) * 14.0, -0.24, 0.24)
	var d := a - w
	if d > 0.0:
		h += flank(s, d, signf(u))
	h += _bank(s, u).x + shape(s, u)
	if pipe.w > 0.0:
		h += pipe_shape(s, u)
	for t in trails:
		var k := t.weight(s, u)
		if k > 0.0:
			var c := t.centre_at(s)
			var off := u - c
			# Level with the piste, lightly dished, its own rise and fall on top.
			# Where trail and piste overlap the piste wins, so they join flush.
			var bed := height_at(s) - clampf(u, -w - 8.0, w + 8.0) * clampf(curvature_at(s) * 14.0, -0.24, 0.24)
			bed += key_at(t.lift, s) * smoothstep(w - 2.0, w + 8.0, a) + 0.010 * off * off
			h = lerpf(h, bed, k * smoothstep(w - 6.0, w, a))
	return h
