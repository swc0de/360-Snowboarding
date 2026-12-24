class_name HutKit
extends MeshKit
## The shapes the hut is built from: logs, boards, squared timbers, stones and
## turned things. Every piece has its own vertices, so its wear and shade are
## baked into its corners. The dice are fixed: the hut is the same every launch.

const BEND: Array[float] = [1.19, 0.60, 0.0, -0.60, -1.19]    ## Round the face of a log, in radians up.
const ROUND: Array[float] = [0.66, 1.02, 1.06, 0.80, 0.34]     ## Light at each of those.

var rng := RandomNumberGenerator.new()
var span := Vector2.ONE      ## Metres covered by one turn of the texture.
var covered: Array[Rect2] = []      ## Parts of the floor, from above, that nobody will ever see.
var ends: HutKit             ## Where the sawn ends of timbers go, if they look different.


func _init(dice := 1) -> void:
	rng.seed = dice


## Moves everything added since vertex `first`.
func pose(first: int, xf: Transform3D) -> void:
	for i in range(first, verts.size()):
		verts[i] = xf * verts[i]


## A log along `run` with its round side towards `n`, r0 thick at one end and r1
## at the other, sagging by `sag`. `cuts` are where it has vertices, from 0 to 1.
## `lo` and `hi` pick part of BEND, for a log sawn flat along an opening.
func trunk(from: Vector3, run: Vector3, n: Vector3, r0: float, r1: float, sag: float, cuts: PackedFloat32Array, uv: Rect2, tint: Callable, lo := 0, hi := 4) -> void:
	var first := verts.size()
	var wide := hi - lo + 1
	for t in cuts:
		var mid := from + run * t - Vector3.UP * sag * sin(PI * t)
		var r := lerpf(r0, r1, t)
		var c: Color = tint.call(mid)
		for j in range(lo, hi + 1):
			vert(mid + Vector3.UP * sin(BEND[j]) * r + n * cos(BEND[j]) * r * 0.75, c * ROUND[j],
				Vector2(uv.position.x + uv.size.x * t, uv.position.y + uv.size.y * j / 4.0))
	for i in cuts.size() - 1:
		for j in wide - 1:
			var a := first + i * wide + j
			tri(a, a + wide, a + wide + 1)
			tri(a, a + wide + 1, a + 1)


## A flat strip. Seen from its front `along` runs right and `across` runs down.
func board(at: Vector3, along: Vector3, across: Vector3, cuts: PackedFloat32Array, uv: Rect2, tint: Callable) -> void:
	var first := verts.size()
	for t in cuts:
		for s in 2:
			var p := at + along * t + across * s
			vert(p, tint.call(p), uv.position + uv.size * Vector2(t, s))
	for i in cuts.size() - 1:
		var a := first + i * 2
		if covered.any(func(r: Rect2) -> bool: return range(a, a + 4).all(func(n: int) -> bool: return r.has_point(Vector2(verts[n].x, verts[n].z)))):
			continue
		tri(a, a + 2, a + 3)
		tri(a, a + 3, a + 1)


## A squared timber between two points, `thick` across and up. `worn` rounds its
## edges off by that much, and they are paler. `tips` darkens it where it meets
## something at either end. `caps`: 1 the end at `a`, 2 the end at `b`.
## `hide` leaves faces out: 1 below, 2 right, 4 above, 8 left.
func timber(a: Vector3, b: Vector3, thick: Vector2, col := Color.WHITE, worn := 0.0, tips := 1.0, caps := 3, hide := 0, step := 0.8) -> void:
	var run := b - a
	var long := run.length()
	var z := run / long
	var up := Vector3.UP if absf(z.y) < 0.9 else Vector3.RIGHT
	var x := up.cross(z).normalized()
	up = z.cross(x)
	var h := thick * 0.5
	var c := minf(worn, minf(h.x, h.y) * 0.8)
	# Round the timber from below: corners stay sharp beside a side left out.
	var ring := PackedVector2Array()
	var sides := PackedInt32Array()
	var along: Array[Vector2] = [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]
	for i in 4:
		var corner: Vector2 = [Vector2(-h.x, -h.y), Vector2(h.x, -h.y), h, Vector2(-h.x, h.y)][i]
		if c > 0.0 and not hide & (1 << i | 1 << (i + 3) % 4):
			ring.append(corner - along[(i + 3) % 4] * c)
			sides.append(-1)
			corner += along[i] * c
		ring.append(corner)
		sides.append(i)
	var cuts := PackedFloat32Array([0.0])
	var n := maxi(ceili(long / step), 1)
	var dips := tips != 1.0 and long > 0.45
	if dips:
		cuts.append(0.15 / long)
	for i in range(1, n):
		cuts.append(float(i) / n)
	if dips:
		cuts.append(1.0 - 0.15 / long)
	cuts.append(1.0)
	var uv := Vector2(rng.randf(), rng.randf())
	for i in ring.size():
		var p := ring[i]
		var q := ring[(i + 1) % ring.size()]
		var wide := p.distance_to(q) / span.y
		var edge := sides[i] < 0
		uv.y += wide
		if not edge and hide & 1 << sides[i]:
			continue
		var first := verts.size()
		for t in cuts:
			var shade := col * ((1.30 if edge else 1.0) * (tips if t == 0.0 or t == 1.0 else 1.0))
			vert(a + run * t + x * p.x + up * p.y, shade, Vector2(uv.x + t * long / span.x, uv.y))
			vert(a + run * t + x * q.x + up * q.y, shade, Vector2(uv.x + t * long / span.x, uv.y + wide))
		for k in cuts.size() - 1:
			var s := first + k * 2
			tri(s + 2, s + 3, s + 1)
			tri(s + 2, s + 1, s)
	var into := ends if ends else self
	var fit := 1.0 / maxf(thick.x, thick.y)
	for e in 2:
		if not caps & (1 << e):
			continue
		var first := into.verts.size()
		for p in ring:
			into.vert((b if e else a) + x * p.x + up * p.y, col * (tips if tips < 1.0 else 1.0), Vector2(0.5, 0.5) + p * fit * 0.9)
		for i in range(1, ring.size() - 1):
			into.tri(first, first + i + int(e == 1), first + i + int(e == 0))


## The head of a peg or a bolt: a small square lying on a face that looks along `n`.
func stud(at: Vector3, n: Vector3, size: float, col: Color) -> void:
	var up := Vector3.UP if absf(n.y) < 0.9 else Vector3.BACK
	var right := up.cross(n).normalized() * size * 0.5
	up = n.cross(right).normalized() * size * 0.5
	face(at - right + up, at + right + up, at + right - up, at - right - up, col)


## Something turned on a lathe, standing on `xf`. Rings are [height, radius,
## colour], from the top down.
func turned(xf: Transform3D, rings: Array, sides: int, top := true, bottom := true) -> void:
	var first := verts.size()
	loft(rings.map(func(r: Array) -> Array: return [Vector3(0, r[0], 0), r[1], r[1], r[2]]), sides, top, bottom)
	pose(first, xf)


## A bent rod: handles, hooks, hoops. Tapers to `taper` times as thick.
func tube(path: PackedVector3Array, r: float, col: Color, sides := 4, taper := 1.0) -> void:
	var first := verts.size()
	var last := path.size() - 1
	var side := Vector3.ZERO
	for i in path.size():
		var d := (path[mini(i + 1, last)] - path[maxi(i - 1, 0)]).normalized()
		if i == 0:
			side = d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
		else:
			side = (side - d * side.dot(d)).normalized()
		var up := d.cross(side)
		for j in sides:
			var a := TAU * (j + 0.5) / sides
			vert(path[i] + (side * cos(a) + up * sin(a)) * r * lerpf(1.0, taper, float(i) / last), col, Vector2(float(i) / last, float(j) / sides))
	for i in last:
		for j in sides:
			var p := first + i * sides + j
			var q := first + i * sides + (j + 1) % sides
			tri(p + sides, q + sides, q)
			tri(p + sides, q, p)


## A ring of rod round `axis`, or part of one from angle `from` to `to`.
func hoop(at: Vector3, axis: Vector3, radius: float, r: float, col: Color, segs := 8, sides := 3, from := 0.0, to := TAU) -> void:
	var u := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := axis.cross(u).normalized()
	var path := PackedVector3Array()
	for i in segs + 1:
		var a := lerpf(from, to, float(i) / segs)
		path.append(at + (u * cos(a) + v * sin(a)) * radius)
	tube(path, r, col, sides)


## A field stone standing `out` from a wall face, filling most of `across` by
## `down`: six-sided, no two alike, dark where it meets the mortar.
func stone(at: Vector3, across: Vector3, down: Vector3, out: float, col: Color, rough := 0.010) -> void:
	var n := down.cross(across).normalized()
	var mid := at + (across + down) * 0.5
	var uv := Vector2(rng.randf(), rng.randf())
	var foot := PackedVector3Array()
	var top := PackedVector3Array()
	var turn := rng.randf_range(-0.35, 0.35)
	for i in 6:
		var a := turn + TAU * (i + rng.randf_range(-0.16, 0.16)) / 6.0
		var q := across * 0.5 * cos(a) * 1.08 + down * 0.5 * sin(a) * 1.12
		foot.append(mid + q)
		top.append(mid + q * rng.randf_range(0.72, 0.86) + n * (out + rng.randf_range(-0.6, 0.4) * rough))
	var first := verts.size()
	for p in top:
		vert(p, col * rng.randf_range(0.93, 1.07), uv + Vector2(p.x + p.z, -p.y) / span)
	for i in range(1, 5):
		tri(first, first + i, first + i + 1)
	for i in 6:
		var j := (i + 1) % 6
		var light := 0.82 - 0.34 * ((foot[i] + foot[j]) * 0.5 - mid).normalized().dot(down.normalized())
		first = verts.size()
		for p: Vector3 in [top[i], foot[i], foot[j], top[j]]:
			vert(p, col * light * (0.42 if p == foot[i] or p == foot[j] else 1.0), uv + Vector2(p.x + p.z, -p.y) / span)
		tri(first, first + 1, first + 2)
		tri(first, first + 2, first + 3)


## A rough-cut block between two corners, for stone and heavy timber ends.
## `hide` leaves faces out: 1 -x, 2 +x, 4 below, 8 above, 16 -z, 32 +z.
func block(lo: Vector3, hi: Vector3, col: Color, rough := 0.008, hide := 0) -> void:
	var p: Array[Vector3] = []
	for i in 8:
		p.append(Vector3(hi.x if i & 1 else lo.x, hi.y if i & 2 else lo.y, hi.z if i & 4 else lo.z)
			+ Vector3(rng.randf_range(-rough, rough), rng.randf_range(-rough, rough), rng.randf_range(-rough, rough)))
	var uv := Vector2(rng.randf(), rng.randf())
	var faces := [[2, 6, 4, 0], [7, 3, 1, 5], [4, 5, 1, 0], [2, 3, 7, 6], [3, 2, 0, 1], [6, 7, 5, 4]]
	for f in 6:
		if hide & (1 << f):
			continue
		var q: Array = faces[f]
		var u := p[q[1]] - p[q[0]]
		var v := p[q[3]] - p[q[0]]
		var light: float = [0.80, 0.80, 0.50, 1.12, 0.80, 1.0][f]
		var first := verts.size()
		for i in 4:
			vert(p[q[i]], col * light * rng.randf_range(0.93, 1.07), uv + Vector2(u.length() if i in [1, 2] else 0.0, v.length() if i > 1 else 0.0) / span)
		tri(first, first + 1, first + 2)
		tri(first, first + 2, first + 3)
		uv += Vector2(0.37, 0.21)


## A sheet with a grid of its own: `at` gives the place of a corner from (0, 0) at
## the top left to (1, 1), `tint` its colour. The texture lies flat on it, in metres.
func patch(nx: int, ny: int, size: Vector2, at: Callable, tint: Callable) -> void:
	var first := verts.size()
	var uv := Vector2(rng.randf(), rng.randf())
	for j in ny + 1:
		for i in nx + 1:
			var q := Vector2(float(i) / nx, float(j) / ny)
			var p: Vector3 = at.call(q)
			vert(p, tint.call(p), uv + q * size / span)
	for j in ny:
		for i in nx:
			var a := first + j * (nx + 1) + i
			tri(a, a + 1, a + nx + 2)
			tri(a, a + nx + 2, a + nx + 1)


## Lines of points from top to bottom, each running right, with a strip of faces
## between every two. Strip j has the colour `tints[j]` and hard edges; if `soft`,
## as cloth is, line j has it instead. `shade` can vary the light: it is given the
## number of a point in its line, and the point.
func drape(rows: Array[PackedVector3Array], tints: Array[Color], soft := false, shade := Callable(), uv := Vector2.ZERO) -> void:
	var wide := rows[0].size()
	var last := rows.size() - 1
	var lines := PackedInt32Array()
	for j in last + 1:
		if j:
			uv.y += rows[j][wide / 2].distance_to(rows[j - 1][wide / 2]) / span.y
		for copy in (1 if soft or j == 0 or j == last else 2):
			var col := tints[j if soft or copy == 1 or j == 0 else j - 1]
			var u := uv.x
			lines.append(verts.size())
			for i in wide:
				var p := rows[j][i]
				if i:
					u += p.distance_to(rows[j][i - 1]) / span.x
				vert(p, col * (shade.call(i, p) as float) if shade.is_valid() else col, Vector2(u, uv.y))
	for j in last:
		var a := lines[j if soft else j * 2]
		var b := lines[j + 1 if soft else j * 2 + 1]
		for i in wide - 1:
			tri(a + i, a + i + 1, b + i + 1)
			tri(a + i, b + i + 1, b + i)


## A trodden lump of snow or a cushion: low, round and uneven.
func lump(at: Vector3, size: Vector3, col: Color, rim: Color, sides := 7) -> void:
	var first := verts.size()
	vert(at + Vector3(0, size.y, 0), col, Vector2(0.5, 0.5))
	for r in 2:
		for i in sides:
			var a := TAU * i / sides
			var out := (0.58 if r == 0 else 1.0) * rng.randf_range(0.82, 1.15)
			var q := Vector3(cos(a) * size.x * out, size.y * (rng.randf_range(0.62, 0.9) if r == 0 else 0.0), sin(a) * size.z * out)
			vert(at + q, col if r == 0 else rim, Vector2(0.5, 0.5) + Vector2(cos(a), sin(a)) * (0.25 if r == 0 else 0.5))
	for i in sides:
		var j := (i + 1) % sides
		tri(first, first + 1 + i, first + 1 + j)
		tri(first + 1 + i, first + 1 + sides + i, first + 1 + sides + j)
		tri(first + 1 + i, first + 1 + sides + j, first + 1 + j)
