class_name Rockwork
extends RefCounted
## Rock that is built instead of grown from the hill: arches, crags, blocks and
## broken faces. Everything is cut into flat facets with hard edges, takes a rock
## texture of its own by the metre, and carries snow wherever it is level enough.

const T := SlopePaint.Tile


## One facet, corners clockwise from its front. Level ones turn to snow.
static func facet(p: Prop, rock: SlopeKit, a: Vector3, b: Vector3, c: Vector3, col: Color, scale: float, snow: float, foot := -1e6) -> void:
	var n := (c - a).cross(b - a)
	if n.length_squared() < 1e-8:
		return
	n = n.normalized()
	if n.y > snow + p.rng.randf_range(-0.07, 0.07):
		p.k.tile(T.SNOW)
		var f := p.k.verts.size()
		var v := p.rng.randf_range(0.94, 1.04)
		p.k.vert(a, SlopeKit.grey(v), Vector2(0, 0))
		p.k.vert(b, SlopeKit.grey(v), Vector2(1, 0))
		p.k.vert(c, SlopeKit.grey(v), Vector2(0.5, 1))
		p.k.tri(f, f + 1, f + 2)
		return
	var own := col * p.tone * p.rng.randf_range(0.82, 1.14)
	var first := rock.verts.size()
	var flat := absf(n.y) > 0.72
	var across := absf(n.x) > absf(n.z)
	for q: Vector3 in [a, b, c]:
		var uv := Vector2(q.x, q.z) if flat else (Vector2(q.z, -q.y) if across else Vector2(q.x, -q.y))
		rock.vert(p.xf * q, own * lerpf(0.62, 1.0, smoothstep(foot, foot + 2.2, q.y)), uv * scale)
	rock.tri(first, first + 1, first + 2)


## Skins a grid of points, `rows` one behind the other. Each cell becomes two
## facets, turned to face away from the middle of its rows, or along `way`.
static func skin(p: Prop, mat: String, rows: Array[PackedVector3Array], closed: bool, col: Color, scale := 0.09, snow := 0.62, way := Vector3.ZERO, foot := -1e6) -> void:
	var rock := p.ground(mat)
	var n := rows[0].size()
	var mids := PackedVector3Array()
	for r in rows:
		var sum := Vector3.ZERO
		for q in r:
			sum += q / n
		mids.append(sum)
	for i in rows.size() - 1:
		for j in (n if closed else n - 1):
			var a := rows[i][j]
			var b := rows[i][(j + 1) % n]
			var c := rows[i + 1][(j + 1) % n]
			var d := rows[i + 1][j]
			var out := way if way != Vector3.ZERO else (a + b + c + d) * 0.25 - (mids[i] + mids[i + 1]) * 0.5
			if (c - a).cross(b - a).dot(out) + (d - a).cross(c - a).dot(out) < 0.0:
				var t := b
				b = d
				d = t
			if (i + j) % 2:
				facet(p, rock, a, b, c, col, scale, snow, foot)
				facet(p, rock, a, c, d, col, scale, snow, foot)
			else:
				facet(p, rock, a, b, d, col, scale, snow, foot)
				facet(p, rock, b, c, d, col, scale, snow, foot)


## A broken block: a ball cut by fracture planes, roughened if `jag` is over 0.
## `size` is half its extent each way. What lies under the snow is left out.
static func block(p: Prop, mat: String, at: Vector3, size: Vector3, cuts: int, col: Color, snow := 0.62, jag := 0.0, basis := Basis.IDENTITY, scale := 0.13) -> void:
	SlopeKit._ball()
	var rng := p.rng
	var planes: Array[Plane] = []
	for i in cuts:
		planes.append(Plane(Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.5, 1.0), rng.randf_range(-1, 1)).normalized(), rng.randf_range(0.50, 0.86)))
	var pts := PackedVector3Array()
	for d in SlopeKit._ball_dirs:
		var r := 1.0 + rng.randf_range(-jag, jag)
		for q in planes:
			var toward := q.normal.dot(d)
			if toward > 0.05:
				r = minf(r, q.d / toward * (1.0 + rng.randf_range(-jag, jag) * 0.4))
		pts.append(at + basis * (d * r * size))
	var rock := p.ground(mat)
	var low := at.y - size.y * 0.55
	for i in range(0, SlopeKit._ball_tris.size(), 3):
		var a := pts[SlopeKit._ball_tris[i]]
		var b := pts[SlopeKit._ball_tris[i + 1]]
		var c := pts[SlopeKit._ball_tris[i + 2]]
		if maxf(a.y, maxf(b.y, c.y)) > low:
			facet(p, rock, a, b, c, col, scale, snow, at.y - size.y * 0.7)


## A standing splinter of rock: a leaning, tapering prism broken off at the top.
static func spike(p: Prop, mat: String, foot: Vector3, tip: Vector3, r: float, sides: int, col: Color, snow := 0.66) -> void:
	var rng := p.rng
	var rows: Array[PackedVector3Array] = []
	var turn := rng.randf() * TAU
	for i in 4:
		var t: float = [0.0, 0.35, 0.72, 1.0][i]
		var fat: float = r * [1.25, 0.95, 0.62, 0.20][i]
		var ring := PackedVector3Array()
		for j in sides:
			var a := turn + TAU * j / sides
			var out := fat * rng.randf_range(0.74, 1.22)
			ring.append(foot.lerp(tip, t) + Vector3(cos(a) * out, rng.randf_range(-0.12, 0.12) * r * (1.0 if i else 0.0), sin(a) * out * 0.8))
		rows.append(ring)
	skin(p, mat, rows, true, col, 0.13, snow, Vector3.ZERO, foot.y)
	var top := rows[3]
	var hub := tip + Vector3(0, r * 0.12, 0)
	for j in sides:
		var a := top[j]
		var b := top[(j + 1) % sides]
		if (b - hub).cross(a - hub).y < 0.0:
			facet(p, p.ground(mat), hub, b, a, col, 0.13, snow)
		else:
			facet(p, p.ground(mat), hub, a, b, col, 0.13, snow)
