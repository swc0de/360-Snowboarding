class_name Cutoff
extends Trail
## A side trail that takes a real line of its own: one clean curve across the
## inside of a bend, instead of an offset from the middle of the piste. The
## course lays it in its `bake`, once the bend itself is known.

var ends: Array[Vector2] = []     ## Where it leaves the piste and where it comes back, (s, u).
var arms := Vector2(0.4, 0.4)     ## How long it holds the piste's own heading at each end, against its length.
var drift := 0.0                  ## Metres a rider at speed is carried outwards from the line they aim along. The bed lies there.
var _table := PackedFloat32Array()  ## Metres right of the centreline, every STEP.

const STEP := 4.0


func _init(from: Vector2, to: Vector2, hold: Vector2, w: PackedVector2Array, l: PackedVector2Array) -> void:
	super(PackedVector2Array([from, to]), w, l)
	ends = [from, to]
	arms = hold


func lay(course: CourseDef) -> void:
	var a := course.to_world_xz(ends[0].x, ends[0].y)
	var b := course.to_world_xz(ends[1].x, ends[1].y)
	var far := a.distance_to(b)
	var ca := a + course.tangent_at(ends[0].x) * far * arms.x
	var cb := b - course.tangent_at(ends[1].x) * far * arms.y
	var n := int((to_s() - from_s()) / STEP) + 1
	_table.resize(n + 1)
	var hint := course.nearest_index_global(a)
	var last := ends[0]
	var k := 0
	for i in 401:
		var p := a.bezier_interpolate(ca, cb, b, i / 400.0)
		hint = course.nearest_index(p, hint)
		var here := course.to_course(p, hint)
		while k <= n and from_s() + k * STEP <= here.x:
			var t := clampf((from_s() + k * STEP - last.x) / maxf(here.x - last.x, 0.01), 0.0, 1.0)
			_table[k] = lerpf(last.y, here.y, t)
			k += 1
		last = here
	while k <= n:
		_table[k] = ends[1].y
		k += 1


## The middle of the bed itself, where riders really pass.
func bed_at(s: float) -> float:
	var t := clampf((s - from_s()) / (to_s() - from_s()), 0.0, 1.0)
	return centre_at(s) + drift * smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.75, 1.0, t))


func weight(s: float, u: float) -> float:
	if s <= ends[0].x or s >= ends[1].x:
		return 0.0
	return super.weight(s, u - bed_at(s) + centre_at(s))


## The line to aim along. Riders and signs go by this.
func centre_at(s: float) -> float:
	var f := clampf((s - from_s()) / STEP, 0.0, _table.size() - 1.001)
	return lerpf(_table[int(f)], _table[int(f) + 1], f - floorf(f))
