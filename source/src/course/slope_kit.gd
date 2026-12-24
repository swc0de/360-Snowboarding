class_name SlopeKit
extends MeshKit
## The shapes things on the slopes are built from: beams, logs, tubes, trusses,
## stones, blankets of snow and icicles. They all take their surface from the
## one "kit" sheet (SlopePaint.Tile); call `tile` first to say which.

const T := SlopePaint.Tile

var waiting := []      ## For the scenery's stock: [Prop, SlopeKit, slope] still to be lit and added.
var rng := RandomNumberGenerator.new()    ## For looks only. Never for where things stand.


func _init(dice := 1) -> void:
	rng.seed = dice


## Everything from here on is made of this. The four numbers pick part of it.
func tile(id: int, u0 := 0.0, v0 := 0.0, u1 := 1.0, v1 := 1.0) -> SlopeKit:
	const IN := 0.03125
	var at := Vector2(id % 4, id / 4)
	uv_rect = Rect2((at + Vector2(IN, IN) + Vector2(u0, v0) * (1.0 - 2.0 * IN)) * 0.25, Vector2(u1 - u0, v1 - v0) * (1.0 - 2.0 * IN) * 0.25)
	return self


## Moves everything added since vertex `first`.
func pose(first: int, xf: Transform3D) -> void:
	for i in range(first, verts.size()):
		verts[i] = xf * verts[i]


## Multiplies the colour of everything added since vertex `first`.
func dye(first: int, f: Callable) -> void:
	for i in range(first, verts.size()):
		colors[i] = colors[i] * (f.call(verts[i]) as Color)


static func grey(v: float) -> Color:
	return Color(v, v, v)


## 0, 1, 0, 1 ... so a tile runs on along something long without a seam.
static func _pong(i: int) -> float:
	return float(i % 2)


## A squared timber or steel bar from `a` to `b`, `w` across and `h` deep. `up`
## is the way its depth points. `caps`: 1 the end at `a`, 2 the end at `b`.
func bar(a: Vector3, b: Vector3, w: float, h: float, col := Color.WHITE, up := Vector3.UP, caps := 3, every := 2.4) -> void:
	var run := b - a
	var long := run.length()
	if long < 0.001:
		return
	var z := run / long
	if absf(z.dot(up)) > 0.97:
		up = Vector3.RIGHT if absf(z.x) < 0.9 else Vector3.BACK
	var x := up.cross(z).normalized()
	var y := z.cross(x)
	var n := maxi(roundi(long / every), 1)
	var corner: Array[Vector3] = [x * w * 0.5 + y * h * 0.5, -x * w * 0.5 + y * h * 0.5, -x * w * 0.5 - y * h * 0.5, x * w * 0.5 - y * h * 0.5]
	for side in 4:
		var thick := w if side % 2 == 0 else h
		var tall := clampf(thick / 0.6, 0.12, 1.0)
		var from := rng.randf() * (1.0 - tall)
		var first := verts.size()
		# Added straight to the arrays: bars and plates are most of what is ever built.
		var c0 := corner[side]
		var c1 := corner[(side + 1) % 4]
		var v0 := uv_rect.position.y + from * uv_rect.size.y
		var v1 := uv_rect.position.y + (from + tall) * uv_rect.size.y
		for i in n + 1:
			var p := a + run * (float(i) / n)
			var u := uv_rect.position.x + float(i % 2) * uv_rect.size.x
			verts.append(p + c0)
			verts.append(p + c1)
			colors.append(col)
			colors.append(col)
			uvs.append(Vector2(u, v0))
			uvs.append(Vector2(u, v1))
		for i in n:
			var q := first + i * 2
			indices.append(q)
			indices.append(q + 3)
			indices.append(q + 1)
			indices.append(q)
			indices.append(q + 2)
			indices.append(q + 3)
	if caps & 1:
		face(a + corner[0], a + corner[1], a + corner[2], a + corner[3], col * 1.1)
	if caps & 2:
		face(b + corner[0], b + corner[3], b + corner[2], b + corner[1], col * 1.1)


## A round thing through `pts`: a log, a pipe, a rope, a root. `radii` holds one
## radius for each point, or one for all. `ends` is the tile its ends show, -1
## for none. The texture runs along it.
func tube(pts: Array, radii: Array, sides: int, col := Color.WHITE, ends := -1, turn := 0.0, tints: Array = []) -> void:
	var first := verts.size()
	var side := Vector3.ZERO
	var row := sides + 1
	for i in pts.size():
		var p: Vector3 = pts[i]
		var dir: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		if side == Vector3.ZERO:
			side = dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT)
		side = (side - dir * side.dot(dir)).normalized()
		var up := side.cross(dir)
		var r: float = radii[mini(i, radii.size() - 1)]
		var c: Color = tints[i] if tints.size() else col
		for k in row:
			var a := TAU * (k + turn) / sides
			vert(p + (side * cos(a) + up * sin(a)) * r, c, Vector2(_pong(i), float(k) / sides))
		_seams.append_array([verts.size() - row, verts.size() - 1])
	for i in pts.size() - 1:
		for k in sides:
			var a := first + i * row + k
			_quad(a, a + 1, a + row + 1, a + row)
	if ends >= 0:
		var keep := uv_rect
		tile(ends)
		for e in 2:
			var at := first + (0 if e == 0 else (pts.size() - 1) * row)
			var mid: Vector3 = pts[0] if e == 0 else pts[-1]
			var hub := vert(mid, Color.WHITE * col.v / 0.9, Vector2(0.5, 0.5))
			for k in row:
				var a := TAU * (k + turn) / sides
				vert(verts[at + k], Color.WHITE * col.v / 0.9, Vector2(0.5 + 0.5 * cos(a), 0.5 + 0.5 * sin(a)))
			for k in sides:
				if e == 0:
					tri(hub, hub + 2 + k, hub + 1 + k)
				else:
					tri(hub, hub + 1 + k, hub + 2 + k)
		uv_rect = keep


## A straight one, a little crooked if `bow` is over 0.
func rod(a: Vector3, b: Vector3, r0: float, r1: float, sides: int, col := Color.WHITE, ends := -1, bow := 0.0) -> void:
	if bow <= 0.0:
		tube([a, b], [r0, r1], sides, col, ends)
		return
	var off := Vector3(rng.randf_range(-bow, bow), rng.randf_range(-bow, bow) * 0.5, rng.randf_range(-bow, bow))
	tube([a, a.lerp(b, 0.36) + off, a.lerp(b, 0.7) + off * 0.6, b], [r0, lerpf(r0, r1, 0.36) * 1.04, lerpf(r0, r1, 0.7) * 0.97, r1], sides, col, ends)


## A flat plate cut into a grid, corners clockwise from the top left as seen
## from its front. Tiles run on without seams.
func plate(a: Vector3, b: Vector3, c: Vector3, d: Vector3, nx: int, ny: int, col := Color.WHITE) -> void:
	var first := verts.size()
	for j in ny + 1:
		var t := float(j) / ny
		var l := a.lerp(d, t)
		var r := b.lerp(c, t)
		var v := uv_rect.position.y + float(j % 2) * uv_rect.size.y
		for i in nx + 1:
			verts.append(l.lerp(r, float(i) / nx))
			colors.append(col)
			uvs.append(Vector2(uv_rect.position.x + float(i % 2) * uv_rect.size.x, v))
	_grid(first, nx, ny)


## Two triangles for every cell of a grid of points.
func _grid(first: int, nx: int, ny: int) -> void:
	for j in ny:
		for i in nx:
			var q := first + j * (nx + 1) + i
			indices.append(q)
			indices.append(q + 1)
			indices.append(q + nx + 2)
			indices.append(q)
			indices.append(q + nx + 2)
			indices.append(q + nx + 1)


## The same from both sides: cloth, sheet metal, netting.
func leaf(a: Vector3, b: Vector3, c: Vector3, d: Vector3, nx := 1, ny := 1, col := Color.WHITE, back := 0.8) -> void:
	plate(a, b, c, d, nx, ny, col)
	plate(b, a, d, c, nx, ny, col * back)


## A box with subdivided sides. `skip` leaves faces out: 1 top, 2 bottom.
func crate(center: Vector3, size: Vector3, col := Color.WHITE, basis := Basis.IDENTITY, every := 2.4, skip := 0) -> void:
	var h := size * 0.5
	var p := func(x: float, y: float, z: float) -> Vector3: return center + basis * Vector3(x * h.x, y * h.y, z * h.z)
	var nx := maxi(roundi(size.x / every), 1)
	var ny := maxi(roundi(size.y / every), 1)
	var nz := maxi(roundi(size.z / every), 1)
	if not skip & 1:
		plate(p.call(-1, 1, -1), p.call(1, 1, -1), p.call(1, 1, 1), p.call(-1, 1, 1), nx, nz, col)
	if not skip & 2:
		plate(p.call(-1, -1, 1), p.call(1, -1, 1), p.call(1, -1, -1), p.call(-1, -1, -1), nx, nz, col)
	plate(p.call(-1, 1, 1), p.call(1, 1, 1), p.call(1, -1, 1), p.call(-1, -1, 1), nx, ny, col)
	plate(p.call(1, 1, -1), p.call(-1, 1, -1), p.call(-1, -1, -1), p.call(1, -1, -1), nx, ny, col)
	plate(p.call(1, 1, 1), p.call(1, 1, -1), p.call(1, -1, -1), p.call(1, -1, 1), nz, ny, col)
	plate(p.call(-1, 1, -1), p.call(-1, 1, 1), p.call(-1, -1, 1), p.call(-1, -1, -1), nz, ny, col)


## A lattice of thin tubes between two points, `w` across, as gates and pylons
## are welded from. `w1` is its width at `b`.
func truss(a: Vector3, b: Vector3, w: float, w1: float, bays: int, r: float, col := Color.WHITE, x := Vector3.RIGHT) -> void:
	var z := (b - a).normalized()
	x = (x - z * x.dot(z)).normalized()
	var y := z.cross(x)
	var at := func(t: float, k: int) -> Vector3:
		var h := lerpf(w, w1, t) * 0.5
		return a.lerp(b, t) + x * h * (1.0 if k == 0 or k == 3 else -1.0) + y * h * (1.0 if k < 2 else -1.0)
	for k in 4:
		tube([at.call(0.0, k), at.call(1.0, k)], [r], 4, col)
	for i in bays:
		for k in 4:
			var from := i + (0 if (i + k) % 2 else 1)
			var to := i + (1 if (i + k) % 2 else 0)
			tube([at.call(float(from) / bays, k), at.call(float(to) / bays, (k + 1) % 4)], [r * 0.6], 3, col * 0.92)


## A blanket of snow lying on a slanting or level oblong: `o` is one corner, `x`
## and `z` its sides (z turning clockwise from x, seen from above). It bulges, thins out
## at the edges and hangs `over` past them.
func blanket(o: Vector3, x: Vector3, z: Vector3, thick: float, nx := 3, nz := 3, over := 0.12, col := Color(1.0, 1.0, 1.0)) -> void:
	tile(T.SNOW)
	var up := z.cross(x).normalized()
	if up.y < 0.0:
		up = -up
	var lx := x.length()
	var lz := z.length()
	var first := verts.size()
	var ex := over / lx
	var ez := over / lz
	var us := PackedFloat32Array([-ex * 0.6, -ex])
	var vs := PackedFloat32Array([-ez * 0.6, -ez])
	for i in nx + 1:
		us.append(lerpf(minf(0.10 / lx, 0.2), 1.0 - minf(0.10 / lx, 0.2), float(i) / nx))
	for i in nz + 1:
		vs.append(lerpf(minf(0.10 / lz, 0.2), 1.0 - minf(0.10 / lz, 0.2), float(i) / nz))
	us.append_array([1.0 + ex, 1.0 + ex * 0.6])
	vs.append_array([1.0 + ez, 1.0 + ez * 0.6])
	var wide := us.size()
	var deep := vs.size()
	var highs := PackedFloat32Array([-0.05 * thick, 0.30 * thick, thick])
	var tints := PackedColorArray([col * 0.70, col * 0.90, col])
	for j in deep:
		var v := uv_rect.position.y + float(j % 2) * uv_rect.size.y
		for i in wide:
			var rim := mini(mini(i, wide - 1 - i), mini(j, deep - 1 - j))
			var bump := rng.randf_range(0.78, 1.22)
			var ring := mini(rim, 2)
			var high := highs[ring] * bump - (0.03 if rim == 0 else 0.0)
			var wander := Vector2(rng.randf_range(-1, 1) / lx, rng.randf_range(-1, 1) / lz) * (over * 0.5 if rim < 2 else 0.0)
			verts.append(o + x * (us[i] + wander.x) + z * (vs[j] + wander.y) + up * high)
			colors.append(tints[ring])
			uvs.append(Vector2(uv_rect.position.x + float(i % 2) * uv_rect.size.x, v))
	_grid(first, wide - 1, deep - 1)
	_face_up(first, up)


## Turns the triangles made since vertex `first` so that they face `up`.
func _face_up(first: int, up: Vector3) -> void:
	var sum := 0.0
	var from := indices.size()
	while from > 0 and indices[from - 1] >= first:
		from -= 1
	for i in range(from, indices.size(), 3):
		sum += (verts[indices[i + 2]] - verts[indices[i]]).cross(verts[indices[i + 1]] - verts[indices[i]]).dot(up)
	if sum < 0.0:
		for i in range(from, indices.size(), 3):
			var b := indices[i + 1]
			indices[i + 1] = indices[i + 2]
			indices[i + 2] = b


## Snow lying along the top of something round or narrow, `r` half its width.
func ridge(a: Vector3, b: Vector3, r: float, thick: float, n := 3, col := Color.WHITE) -> void:
	tile(T.SNOW)
	var out := (b - a).cross(Vector3.UP).normalized() * r
	var up := out.cross(b - a).normalized()
	if up.y < 0.0:
		up = -up
	var first := verts.size()
	for i in n + 1:
		var t := float(i) / n
		var p := a.lerp(b, t)
		var h := thick * rng.randf_range(0.55, 1.15) * (0.35 if i == 0 or i == n else 1.0)
		var w := rng.randf_range(0.80, 1.0)
		vert(p - out * w, col * 0.82, Vector2(_pong(i), 0.0))
		vert(p + up * h, col, Vector2(_pong(i), 0.5))
		vert(p + out * w, col * 0.82, Vector2(_pong(i), 1.0))
	for i in n:
		for k in 2:
			var q := first + i * 3 + k
			tri(q, q + 1, q + 4)
			tri(q, q + 4, q + 3)
	_face_up(first, up)


## A row of icicles under an edge.
func icicles(a: Vector3, b: Vector3, count: int, long: float, col := Color(1.0, 1.0, 1.05)) -> void:
	tile(T.ICE)
	for i in count:
		var p := a.lerp(b, clampf((i + rng.randf_range(0.1, 0.9)) / count, 0.0, 1.0))
		var h := long * (0.25 + 0.75 * rng.randf() * rng.randf_range(0.4, 1.0))
		var r := 0.025 + h * 0.055
		var first := verts.size()
		for k in 3:
			var g := TAU * k / 3.0
			vert(p + Vector3(cos(g) * r, 0.02, sin(g) * r), col, Vector2(k * 0.5, 0.0))
		vert(p + Vector3.DOWN * h, col * 0.9, Vector2(0.5, 1.0))
		for k in 3:
			tri(first + k, first + 3, first + (k + 1) % 3)


## Directions and faces of a ball: an icosahedron, each face cut in four.
static var _ball_dirs: PackedVector3Array
static var _ball_tris: PackedInt32Array


static func _ball() -> void:
	if _ball_dirs.size():
		return
	var dirs := PackedVector3Array()
	var q := (1.0 + sqrt(5.0)) / 2.0
	for v: Vector3 in [Vector3(-1, q, 0), Vector3(1, q, 0), Vector3(-1, -q, 0), Vector3(1, -q, 0), Vector3(0, -1, q), Vector3(0, 1, q),
			Vector3(0, -1, -q), Vector3(0, 1, -q), Vector3(q, 0, -1), Vector3(q, 0, 1), Vector3(-q, 0, -1), Vector3(-q, 0, 1)]:
		dirs.append(v.normalized())
	var out := PackedInt32Array()
	var mids := {}
	var mid := func(a: int, b: int) -> int:
		var key := Vector2i(mini(a, b), maxi(a, b))
		if not mids.has(key):
			mids[key] = dirs.size()
			dirs.append((dirs[a] + dirs[b]).normalized())
		return mids[key]
	var base := [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8,
		3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]
	for i in range(0, base.size(), 3):
		var a: int = base[i]
		var b: int = base[i + 1]
		var c: int = base[i + 2]
		var ab: int = mid.call(a, b)
		var bc: int = mid.call(b, c)
		var ca: int = mid.call(c, a)
		for t: Array in [[a, ab, ca], [b, bc, ab], [c, ca, bc], [ab, bc, ca]]:
			out.append_array([t[0], t[2], t[1]])
	_ball_tris = out
	_ball_dirs = dirs


## A boulder: a ball cut by a few flat fracture planes, so it has broad faces
## and hard edges. Snow lies where it is level enough, thicker on one side.
## `size` is half its extent each way.
func stone(center: Vector3, size: Vector3, cuts: int, snow := 1.0, id := T.MOSS, col := Color.WHITE, low := -0.45) -> void:
	_ball()
	var planes: Array[Plane] = []
	for i in cuts:
		var n := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.55, 1.0), rng.randf_range(-1, 1)).normalized()
		planes.append(Plane(n, rng.randf_range(0.52, 0.88)))
	var pts := PackedVector3Array()
	for d in _ball_dirs:
		var r := 1.0
		for p in planes:
			var toward := p.normal.dot(d)
			if toward > 0.05:
				r = minf(r, p.d / toward)
		pts.append(center + d * r * size)
	var lie := Vector3(rng.randf_range(-0.5, 0.5), 1.0, rng.randf_range(-0.5, 0.5)).normalized()
	for i in range(0, _ball_tris.size(), 3):
		var a := pts[_ball_tris[i]]
		var b := pts[_ball_tris[i + 1]]
		var c := pts[_ball_tris[i + 2]]
		if maxf(a.y, maxf(b.y, c.y)) < center.y + low * size.y:
			continue                      # under the snow
		var n := (c - a).cross(b - a).normalized()
		var white := snow > 0.0 and n.dot(lie) > 0.80 - 0.22 * snow + rng.randf_range(-0.06, 0.06)
		tile(T.SNOW if white else id)
		var lift := Vector3.UP * (0.05 * size.y * snow if white else 0.0)
		var shade := 1.0 if white else rng.randf_range(0.86, 1.1)
		var first := verts.size()
		# Mapped flat from the side it faces most.
		for p: Vector3 in [a, b, c]:
			var q := (p - center) / size
			var uv := Vector2(q.x, q.z) if absf(n.y) > 0.7 else (Vector2(q.x, -q.y) if absf(n.z) > absf(n.x) else Vector2(q.z, -q.y))
			var fall := lerpf(0.66, 1.0, smoothstep(-0.4, 0.5, q.y))
			vert(p + lift, (Color.WHITE if white else col) * shade * fall, uv * 0.5 + Vector2(0.5, 0.5))
		tri(first, first + 1, first + 2)


## Leaves out the triangles that face `way`, where there is a wall behind.
func drop_facing(way: Vector3) -> void:
	var kept := PackedInt32Array()
	for i in range(0, indices.size(), 3):
		var a := verts[indices[i]]
		if (verts[indices[i + 2]] - a).cross(verts[indices[i + 1]] - a).normalized().dot(way) < 0.9:
			kept.append_array(indices.slice(i, i + 3))
	indices = kept


## A small raised head: a bolt, a rivet.
func stud(p: Vector3, n: Vector3, r: float, col := Color(0.6, 0.6, 0.62)) -> void:
	tile(T.STEEL, 0.4, 0.4, 0.6, 0.6)
	var x := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized() * r
	var y := n.cross(x)
	var first := verts.size()
	vert(p + n * r * 0.7, col * 1.3)
	for q: Vector3 in [x + y, y - x, -x - y, x - y]:
		vert(p + q, col * 0.7)
	for k in 4:
		tri(first, first + 1 + k, first + 1 + (k + 1) % 4)
	_face_up(first, n)
