class_name HutKit
extends MeshKit
## The shapes the hut is built from: logs, boards, squared timbers, stones and
## turned things. Every piece has its own vertices, so its wear and shade are
## baked into its corners. The dice are fixed: the hut is the same every launch.

const BEND: Array[float] = [1.19, 0.60, 0.0, -0.60, -1.19]    ## Round the face of a log, in radians up.
const ROUND: Array[float] = [0.66, 1.02, 1.06, 0.80, 0.34]     ## Light at each of those.

var rng := RandomNumberGenerator.new()
var span := Vector2.ONE      ## Metres covered by one turn of the texture.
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
	var ring := PackedVector2Array([Vector2(-h.x, -h.y), Vector2(h.x, -h.y), Vector2(h.x, h.y), Vector2(-h.x, h.y)])
	if c > 0.0:
		ring = PackedVector2Array([Vector2(c - h.x, -h.y), Vector2(h.x - c, -h.y), Vector2(h.x, c - h.y), Vector2(h.x, h.y - c),
			Vector2(h.x - c, h.y), Vector2(c - h.x, h.y), Vector2(-h.x, h.y - c), Vector2(-h.x, c - h.y)])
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
		var side := i / 2 if c > 0.0 else i
		var edge := c > 0.0 and i % 2 == 1
		uv.y += wide
		if hide and (hide & (1 << side) and not edge or edge and hide & (1 << side) and hide & (1 << ((side + 1) % 4))):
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


## A stone standing `out` from a wall face, `across` by `down` of it. Dark where
## it meets the mortar, its face a little askew.
func stone(at: Vector3, across: Vector3, down: Vector3, out: float, col: Color, rough := 0.012) -> void:
	var n := down.cross(across).normalized()
	var u := across.normalized()
	var v := down.normalized()
	var uv := Vector2(rng.randf(), rng.randf())
	var foot := PackedVector3Array()
	var top := PackedVector3Array()
	for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		var p := at + across * q.x + down * q.y
		foot.append(p)
		var tuck := Vector2(0.5 - q.x, 0.5 - q.y).sign() * rng.randf_range(0.006, 0.010 + rough)
		top.append(p + u * tuck.x + v * tuck.y + n * (out + rng.randf_range(-0.5, 0.5) * rough))
	var first := verts.size()
	for i in 4:
		vert(top[i], col * rng.randf_range(0.93, 1.07), uv + Vector2((top[i] - at).dot(u), (top[i] - at).dot(v)) / span)
	tri(first, first + 1, first + 2)
	tri(first, first + 2, first + 3)
	for i in 4:
		var j := (i + 1) % 4
		var light: float = [1.10, 0.80, 0.52, 0.80][i]     # top, right, bottom, left
		first = verts.size()
		for p: Vector3 in [foot[i], foot[j], top[j], top[i]]:
			var low := p == foot[i] or p == foot[j]
			vert(p, col * light * (0.45 if low else 1.0), uv + Vector2((p - at).dot(u), (p - at).dot(v)) / span)
		tri(first, first + 1, first + 2)
		tri(first, first + 2, first + 3)
