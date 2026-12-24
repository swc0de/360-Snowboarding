class_name Village
extends RefCounted
## Lanternfall's buildings: chalets down both sides, rooftops you can ride, the
## clock tower in its square, and the strings of lanterns round it.

const T := SlopePaint.Tile

enum Style { TIMBERED, LOG, STONE, SHOP, PAINTED, BARN }

## For each: how high the stone goes over the door sill, what the wall above is
## made of, its colour, the timber's colour, and the shutters'.
const LOOKS := [
	[0.30, T.PAINT, Color(1.18, 1.05, 0.86), Color(0.52, 0.36, 0.27), Color(0.42, 0.62, 0.48)],
	[0.95, T.PLANK, Color(1.10, 0.76, 0.52), Color(0.92, 0.62, 0.42), Color(0.92, 0.30, 0.22)],
	[2.45, T.PLANK, Color(0.90, 0.62, 0.46), Color(0.66, 0.46, 0.34), Color(0.34, 0.46, 0.66)],
	[0.45, T.PAINT, Color(1.16, 0.86, 0.52), Color(0.48, 0.32, 0.24), Color(0.36, 0.54, 0.40)],
	[0.55, T.PAINT, Color(0.98, 0.72, 0.64), Color(0.60, 0.44, 0.34), Color(0.95, 0.90, 0.80)],
	[1.30, T.PLANK, Color(0.82, 0.66, 0.56), Color(0.70, 0.52, 0.42), Color(0.60, 0.42, 0.32)],
]


static func _solid(view: CourseView, at: Vector3, r: float) -> void:
	view.field.add_obstacle(at.x, at.z, r)


static func houses(view: CourseView, from: float, to: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var jobs: Array[Callable] = []
	var last := -1
	for side: float in [-1.0, 1.0]:
		var s := from + (6.0 if side > 0.0 else 0.0)
		while s < to:
			var wide := rng.randf_range(7.5, 10.5)
			var deep := rng.randf_range(7.0, 9.0)
			var tall := rng.randf_range(4.6, 7.4)
			var edge := CourseDef.key_at(view.course.width_keys, s)
			var u := (edge + rng.randf_range(4.6, 6.4) + deep * 0.5) * side
			if not (view.course.on_trail(s, u, deep * 0.5 + 6.0) or (absf(s - Lanternfall.TOWER_S) < 13.0 and side > 0.0)):
				last = _house(view, s, u, side, Vector3(deep, tall, wide), rng, true, last, jobs)
			# Another row behind, seen over the roofs.
			if rng.randf() < 0.8:
				var back := (edge + rng.randf_range(20.0, 27.0)) * side
				if not view.course.on_trail(s, back, 10.0):
					_house(view, s + 4.0, back, side, Vector3(8.0, rng.randf_range(5.5, 9.0), 9.0), rng, false, -1, jobs)
			s += wide + rng.randf_range(2.5, 7.0)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(i: int) -> void: jobs[i].call(), jobs.size(), -1, true))


## `size` is depth from the lane, height and width along it. Gives back its style,
## so that the next one can differ.
static func _house(view: CourseView, s: float, u: float, side: float, size: Vector3, rng: RandomNumberGenerator, front: bool, last: int, jobs: Array[Callable]) -> int:
	var xf := view.frame(s, u)
	xf.basis = xf.basis * Basis(Vector3.UP, rng.randf_range(-0.10, 0.10))
	var shade := Color(rng.randf_range(0.75, 1.0), rng.randf_range(0.70, 0.95), rng.randf_range(0.65, 0.9))
	var chimney := rng.randf() < 0.6
	var h := size * 0.5
	var r := minf(h.x, h.z)
	for z: float in [-1.0, 0.0, 1.0]:
		_solid(view, xf * Vector3(0, 0, z * (h.z - r)), r)
	view.field.add_obstacle(xf.origin.x, xf.origin.z, r)

	# Looks only, from here on.
	var p := Prop.new(view, xf, 5000 + int(s * 3.0) + (7 if side > 0.0 else 0))
	# The whole house is a near thing. From further off a plain one stands in for it.
	p.k = p.fine
	p.tier = "house"
	p.fine_drift = true
	var own := p.rng
	var style := own.randi_range(0, 5)
	if style == last:
		style = (style + own.randi_range(1, 5)) % 6
	jobs.append(_raise.bind(p, side, size, h, shade, chimney, front, style))
	return style


## Puts the house up. Runs on a worker thread.
static func _raise(p: Prop, side: float, size: Vector3, h: Vector3, shade: Color, chimney: bool, front: bool, style: int) -> void:
	var own := p.rng
	var look: Array = LOOKS[style]
	var wall: Color = (look[2] as Color) * Color.WHITE.lerp(shade, 0.55)
	var wood: Color = look[3]
	var k := p.k
	var top := size.y
	var low := p.span_y(h.x, h.z)
	# The floor is level: the hill climbs past it at one end and falls away at the other.
	var door_at := h.z * (-0.42 if style != Style.SHOP else -0.10)
	var sill := maxf(p.snow_y(-h.x * side, door_at), p.snow_y(-(h.x + 0.9) * side, door_at)) + 0.32
	var stone_top := minf(sill + (look[0] as float), top - 1.2)
	var upper := sill + 2.62
	var jut := 0.28 if style in [Style.STONE, Style.TIMBERED] and top - upper > 1.3 else 0.0
	var sides := []       # [out, right, half length, distance]
	sides.append([Vector3(-side, 0, 0), h.z, h.x])
	sides.append([Vector3(0, 0, 1), h.x, h.z])
	sides.append([Vector3(0, 0, -1), h.x, h.z])
	sides.append([Vector3(side, 0, 0), h.z, h.x])
	var rock := p.ground("cliff_fine")
	for i in 4:
		var out: Vector3 = sides[i][0]
		var right := Vector3.UP.cross(out)
		var half: float = sides[i][1]
		var dist: float = sides[i][2]
		_stone_wall(rock, p, out * (dist + 0.10), right * (half + 0.10), low.x - 0.5, stone_top, Color(1.05, 0.96, 0.92))
		var cell := 2.6 if i < 2 else 9.0      # nobody rides past the other two
		if stone_top < upper and jut > 0.0:
			_wall(k, look[1], out * dist, right * half, stone_top, upper, wall, 0.75, cell)
			_wall(k, look[1], out * (dist + jut), right * (half + jut), upper, top, wall, 0.62, cell)
		else:
			_wall(k, look[1], out * (dist + jut), right * (half + jut), stone_top, top, wall, 0.62, cell)
		# Timbers stand proud of the wall: corner posts, sills and plates.
		var d := dist + jut
		var w := half + jut
		k.tile(T.PLANK)
		if i < 2:
			for y: float in ([stone_top + 0.08, upper, top - 0.12] if style != Style.LOG and front else [stone_top + 0.08, top - 0.12]):
				if y < top - 0.6 or y == top - 0.12:
					k.bar(out * (d if y >= upper else dist) - right * (w if y >= upper else half) + Vector3.UP * y, out * (d if y >= upper else dist) + right * (w if y >= upper else half) + Vector3.UP * y, 0.16, 0.24, wood, Vector3.UP, 0, 5.0)
		if i == 0 and front:
			for e: float in [-1.0, 1.0]:
				k.bar(out * d + right * w * e + Vector3.UP * maxf(stone_top, upper if jut > 0.0 else stone_top), out * d + right * w * e + Vector3.UP * top, 0.26, 0.26, wood * 0.95, out, 0, 6.0)
		if front and i < 2 and style in [Style.TIMBERED, Style.SHOP]:
			# Studs and struts, near by.
			var n := maxi(int(half * 2.0 / 2.3), 2)      # one between each two windows
			for j in range(1, n):
				var x := right * lerpf(-w, w, float(j) / n)
				p.fine.tile(T.PLANK).bar(out * d + x + Vector3.UP * upper, out * d + x + Vector3.UP * top, 0.12, 0.18, wood * 0.95, out, 0, 6.0)
			for e: float in [-1.0, 1.0]:
				p.fine.bar(out * d + right * (w - 0.1) * e + Vector3.UP * (upper + 0.80), out * d + right * (w - 0.80) * e + Vector3.UP * (upper + 0.08), 0.10, 0.17, wood * 0.9, out, 0, 6.0)
	_far_house(p, h, top, low.x - 0.5, stone_top, look[1], wall, chimney)
	if front:
		_far_front(p, h, side, top, upper, stone_top, wood, style, jut)
	_gables(p, h, top, size.x * 0.42, jut, wall if style == Style.LOG else (Color(0.95, 0.68, 0.50) * wall.get_luminance() * 1.1), wood, front)
	Trackside.roof(p, Vector3(0, top, 0), h.x + jut, h.z + jut, size.x * 0.42, 0.95, own.randf_range(0.36, 0.60), 8 if front else 0, wood * 1.1, 3 if front else 2)
	if chimney:
		_chimney(p, Vector3(h.x * 0.4, top + size.x * 0.42 * 0.6 - 0.5, h.z * 0.4), 0.42, size.x * 0.42 * 0.4 + 1.6, front)

	# Windows. Not everyone is at home.
	var lit := func() -> bool: return own.randf() < 0.56
	for i in 3:
		var out: Vector3 = sides[i][0]
		var right := Vector3.UP.cross(out)
		var half: float = sides[i][1]
		var dist: float = sides[i][2]
		var n := maxi(int(half * 2.0 / 2.3), 2)
		for level in 3:
			var y := sill + 1.42 if level == 0 else upper + 1.28 + 2.5 * (level - 1)
			if level > 0:
				y = minf(y, maxf(top - 0.85, upper + 0.75))
			if y + 0.75 > top + 0.1 or (level == 2 and y < upper + 3.0):
				continue
			var d := dist + (jut if level > 0 else (0.10 if stone_top > y else 0.0))
			for j in n:
				var x := lerpf(-half, half, (j + 0.5) / n)
				var at := out * d + right * x + Vector3.UP * y
				if p.snow_y(at.x, at.z) > y - 0.85:
					continue
				if i == 0 and level == 0 and front:
					var z := right.z * x
					if absf(z - door_at) < 1.45 or (style == Style.SHOP and absf(z - door_at) < 3.4) or style == Style.BARN:
						continue
				_window(p, at, right, out, 0.40, 0.52 if level == 0 or top - upper > 1.9 else 0.42, lit.call(), wood, look[4], front and i < 2, level == 1 and i == 0 and style in [Style.TIMBERED, Style.STONE, Style.PAINTED])
	if not front:
		p.done()
		return

	# The front door, on the lane, and the way up to it.
	var out := Vector3(-side, 0, 0)
	var right := Vector3.UP.cross(out)
	var mid := out * (h.x + 0.14) + Vector3(0, sill, door_at)
	Trackside._door(k, p.near, mid, right, out, 0.50, [Color(0.55, 0.75, 0.62), Color(0.95, 0.40, 0.30), Color(0.50, 0.62, 0.90), Color(0.85, 0.62, 0.42), Color(0.45, 0.62, 0.78), Color(0.80, 0.58, 0.42)][style])
	_steps(p, mid, right, out, 0.72, sill)
	# A little roof over it.
	if style != Style.SHOP:
		var a := mid + Vector3.UP * 2.62 + out * 0.05
		k.tile(T.PLANK).plate(a - right * 0.95, a + right * 0.95, a + right * 0.95 + out * 0.95 + Vector3.DOWN * 0.34, a - right * 0.95 + out * 0.95 + Vector3.DOWN * 0.34, 1, 1, wood * 0.9)
		for e: float in [-0.75, 0.75]:
			p.fine.tile(T.PLANK).bar(mid + right * e + Vector3.UP * 1.95, mid + right * e + out * 0.80 + Vector3.UP * 2.32, 0.08, 0.10, wood, Vector3.UP, 2)
		var o := a + Vector3.UP * 0.03 - right * 0.95
		p.fine.blanket(o, right * 1.9, out * 0.92 + Vector3.DOWN * 0.33, 0.17, 2, 1, 0.07)
		p.near.icicles(a - right * 0.9 + out * 0.95 + Vector3.DOWN * 0.34, a + right * 0.9 + out * 0.95 + Vector3.DOWN * 0.34, 5, 0.35)
	match style:
		Style.SHOP: _shop(p, mid, right, out, sill, own)
		Style.BARN: _barn(p, out * h.x, right, out, h.z, door_at, sill, top, wood)
	if style in [Style.LOG, Style.PAINTED] and top - upper > 1.4:
		_balcony(p, Vector3(0, upper, h.z + jut), Vector3.RIGHT, Vector3.BACK, h.x * 0.86, wood)
	elif style == Style.STONE and top - upper > 1.4:
		_balcony(p, out * (h.x + jut) + Vector3.UP * upper, right, out, h.z * 0.72, wood)
	if style in [Style.LOG, Style.BARN, Style.TIMBERED]:
		var z := h.z * 0.30
		var foot := out * (h.x + 0.42) + Vector3(0, 0, z)
		p.near.append(_logs(own.randi_range(0, 2)), Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI), Vector3(foot.x, p.snow_y(foot.x, z + 1.4) - 0.1, z + 0.15)))
		p.fine.tile(T.BARK).crate(Vector3(foot.x, p.snow_y(foot.x, z + 1.4) + 0.38, z + 0.15), Vector3(0.34, 0.90, 2.0), SlopeKit.grey(0.6), Basis.IDENTITY, 9.0, 2)
	p.skirt(0, 0, h.x + 0.12, h.z + 0.12, 0.42, 1.0, 0.75, 3.0)
	p.done()


## What a house is from a hundred metres: walls, a stone foot, a roof with snow on.
static func _far_house(p: Prop, h: Vector3, top: float, low: float, stone_top: float, id: int, wall: Color, chimney: bool) -> void:
	var f := p.far
	var rise := h.x * 0.84
	for i in 4:
		var b := Basis(Vector3.UP, i * PI * 0.5)
		var out := b * Vector3.BACK
		var right := b * Vector3.RIGHT * (h.x if i % 2 == 0 else h.z)
		var at := out * (h.z if i % 2 == 0 else h.x)
		f.tile(id).face(at - right + Vector3.UP * top, at + right + Vector3.UP * top, at + right + Vector3.UP * stone_top, at - right + Vector3.UP * stone_top, wall * 0.86)
		f.tile(T.STONE).face(at - right + Vector3.UP * stone_top, at + right + Vector3.UP * stone_top, at + right + Vector3.UP * low, at - right + Vector3.UP * low, SlopeKit.grey(0.80))
		if i % 2 == 0:
			var n := f.tile(T.PLANK).vert(at - right + Vector3.UP * top, wall * 0.7)
			f.vert(at + Vector3.UP * (top + rise), wall * 0.5, Vector2(0.5, 1))
			f.vert(at + right + Vector3.UP * top, wall * 0.7, Vector2(1, 0))
			f.tri(n, n + 1, n + 2)
	var e := h.x + 0.95
	var z := h.z + 0.85
	var y := top - 0.95 * rise / h.x
	for way: float in [-1.0, 1.0]:
		var r0 := Vector3(0, top + rise + 0.62, -z * way)
		var r1 := Vector3(0, top + rise + 0.62, z * way)
		var e0 := Vector3(e * way, y + 0.52, -z * way)
		var e1 := Vector3(e * way, y + 0.52, z * way)
		var d := Vector3.DOWN * 0.55
		f.tile(T.SNOW).face(r0, e0, e1, r1, Color.WHITE)
		f.face(e1, e0, e0 + d, e1 + d, SlopeKit.grey(0.62))
		f.face(r1, e1, e1 + d, r1 + d, SlopeKit.grey(0.72))
		f.tile(T.PLANK).face(e1 + d, e0 + d, r0 + d, r1 + d, wall * 0.35)
	if chimney:
		f.tile(T.STONE).crate(Vector3(h.x * 0.4, top + rise * 0.9 + 0.5, h.z * 0.4), Vector3(0.84, 2.4, 0.84), Color(1.0, 0.84, 0.76), Basis.IDENTITY, 9.0, 2)


## Its timbers and balcony, flat, so that nothing seems to vanish as it changes over.
static func _far_front(p: Prop, h: Vector3, side: float, top: float, upper: float, stone_top: float, wood: Color, style: int, jut: float) -> void:
	var f := p.far
	for i in 2:
		var out := Vector3(-side, 0, 0) if i == 0 else Vector3.BACK
		var right := Vector3.UP.cross(out)
		var w := h.z if i == 0 else h.x
		var at := out * ((h.x if i == 0 else h.z) + 0.03)
		f.tile(T.PLANK)
		var strip := func(x0: float, y0: float, x1: float, y1: float, c: Color) -> void:
			f.face(at + right * x0 + Vector3.UP * y1, at + right * x1 + Vector3.UP * y1, at + right * x1 + Vector3.UP * y0, at + right * x0 + Vector3.UP * y0, c)
		if style != Style.LOG:
			strip.call(-w, upper - 0.13, w, upper + 0.13, wood * 0.9)
		strip.call(-w, stone_top - 0.04, w, stone_top + 0.2, wood * 0.9)
		if style in [Style.TIMBERED, Style.SHOP]:
			var n := maxi(int(w * 2.0 / 2.3), 2)
			for j in n + 1:
				var x := lerpf(-w + 0.1, w - 0.1, float(j) / n)
				strip.call(x - 0.1, upper, x + 0.1, top, wood * 0.85)
	if top - upper > 1.4 and style in [Style.LOG, Style.PAINTED, Style.STONE]:
		var out := Vector3(-side, 0, 0) if style == Style.STONE else Vector3.BACK
		var right := Vector3.UP.cross(out)
		var half := h.z * 0.72 if style == Style.STONE else h.x * 0.86
		var a := out * ((h.x if style == Style.STONE else h.z) + jut + 1.0) + Vector3.UP * upper
		f.tile(T.PLANK).face(a - right * half + Vector3.UP * 0.95, a + right * half + Vector3.UP * 0.95, a + right * half - Vector3.UP * 0.15, a - right * half - Vector3.UP * 0.15, wood * 0.85)


## A length of wall, darker up under the eaves. `at` is its middle, `right` half of it.
static func _wall(k: SlopeKit, id: int, at: Vector3, right: Vector3, y0: float, y1: float, col: Color, eaves: float, cell := 2.6) -> void:
	if y1 - y0 < 0.05:
		return
	k.tile(id)
	var n := maxi(roundi(right.length() * 2.0 / cell), 1)
	var first := k.verts.size()
	var ys := [y1, lerpf(y1, y0, minf(0.9 / (y1 - y0), 0.5)), y0]
	for j in 3:
		for i in n + 1:
			k.vert(at + right * (2.0 * i / n - 1.0) + Vector3.UP * (ys[j] as float), col * ([eaves, 0.95, 1.0][j] as float), Vector2(i % 2, [0.0, 0.35, 1.0][j]))
	for j in 2:
		for i in n:
			var q := first + j * (n + 1) + i
			k.tri(q, q + 1, q + n + 2)
			k.tri(q, q + n + 2, q + n + 1)


## Rough masonry, on the stone banks' own texture. Lit and dirtied here, as it
## goes straight into the shared stock.
static func _stone_wall(rock: SlopeKit, p: Prop, at: Vector3, right: Vector3, y0: float, y1: float, col: Color) -> void:
	var first := rock.verts.size()
	var n := maxi(roundi(right.length() * 2.0 / 3.0), 1)
	var off := at.x * 0.13 + at.z * 0.17
	for j in 3:
		var y: float = [y1, (y0 + y1) * 0.5, y0][j]
		for i in n + 1:
			var v := at + right * (2.0 * i / n - 1.0) + Vector3.UP * y
			var up := y - p.snow_y(v.x, v.z)
			rock.vert(p.xf * v, col * p.tone * lerpf(0.55, 1.0, smoothstep(-0.2, 1.3, up)), Vector2(right.length() * 2.0 * i / n / 5.0 + off, -y / 5.0))
	for j in 2:
		for i in n:
			var q := first + j * (n + 1) + i
			rock.tri(q, q + 1, q + n + 2)
			rock.tri(q, q + n + 2, q + n + 1)


static func _gables(p: Prop, h: Vector3, top: float, rise: float, jut: float, col: Color, wood: Color, front: bool) -> void:
	var k := p.k
	for z: float in [1.0, -1.0]:
		var zz := (h.z + jut) * z
		var hx := h.x + jut
		k.tile(T.PLANK)
		# Boards on end, their feet cut to a point.
		var n := 6 if front and z > 0.0 else 2
		for i in n:
			var x0 := lerpf(-hx, hx, float(i) / n)
			var x1 := lerpf(-hx, hx, float(i + 1) / n)
			var c := col * p.rng.randf_range(0.82, 1.0)
			var first := k.verts.size()
			for q: Array in [[x0, rise * (1.0 - absf(x0) / hx), 1.0, 0.0, 0.55], [x1, rise * (1.0 - absf(x1) / hx), 1.0, 0.9, 0.55], [x1, -0.02, 0.0, 0.9, 0.95], [x0, -0.02, 0.0, 0.0, 0.95]]:
				k.vert(Vector3(q[0], top + q[1], zz), c * (q[4] as float), Vector2(q[2], q[3]))
			if z > 0.0:
				k.tri(first, first + 1, first + 2)
				k.tri(first, first + 2, first + 3)
			else:
				k.tri(first, first + 2, first + 1)
				k.tri(first, first + 3, first + 2)
		if front and z > 0.0:
			_window(p, Vector3(0, top + rise * 0.36, zz), Vector3.RIGHT, Vector3.BACK, 0.36, 0.42, p.rng.randf() < 0.45, wood, Color.TRANSPARENT, front, false)


## The pane is seen from afar; frame, bars, sill, shutters and flowers only near by.
static func _window(p: Prop, at: Vector3, right: Vector3, out: Vector3, hw: float, hh: float, lit: bool, wood: Color, shutters: Color, full: bool, box: bool) -> void:
	var k := p.k
	var up := Vector3.UP
	var pane := at + out * 0.025
	var first := k.verts.size()
	if lit:
		var warm := Color(1.0, 0.72, 0.36).lerp(Color(1.0, 0.56, 0.24), p.rng.randf())
		k.tile(T.LIGHT, 0.4, 0.4, 0.6, 0.6)
		for q: Array in [[-1, 1, 0.72], [1, 1, 0.72], [1, -1, 1.05], [-1, -1, 1.05]]:
			k.vert(pane + right * hw * q[0] + up * hh * q[1], warm * (q[2] as float))
	else:
		k.tile(T.GLASS)
		for q: Array in [[-1, 1], [1, 1], [1, -1], [-1, -1]]:
			k.vert(pane + right * hw * q[0] + up * hh * q[1], SlopeKit.grey(0.85), Vector2(0.5 + 0.5 * q[0], 0.5 - 0.5 * q[1]))
	k.tri(first, first + 1, first + 2)
	k.tri(first, first + 2, first + 3)
	if k == p.fine and (lit or full):       # the one far away is a little proud of its wall
		p.far.uv_rect = k.uv_rect
		p.far.face(pane + out * 0.05 - right * hw + up * hh, pane + out * 0.05 + right * hw + up * hh, pane + out * 0.05 + right * hw - up * hh, pane + out * 0.05 - right * hw - up * hh, k.colors[first + 2] * 0.92)
	# The casing, flat; close to, its boards stand out from it.
	var pale := wood.lerp(Color(1.1, 1.0, 0.88), 0.45)
	var w := right * (hw + 0.10)
	var h := up * (hh + 0.10)
	k.tile(T.PLANK, 0, 0, 1, 0.5).face(at + out * 0.012 - w + h, at + out * 0.012 + w + h, at + out * 0.012 + w - h, at + out * 0.012 - w - h, pale * 0.85)
	if not full:
		return
	if shutters.a > 0.0:
		for x: float in [-1.0, 1.0]:
			var a := at + right * (hw * (1.0 if x > 0.0 else 1.95) + 0.13) * x + out * 0.05
			var b := a + right * hw * 0.95
			k.tile(T.PLANK, 0, 0, 1, 0.8).face(a + up * (hh + 0.03), b + up * (hh + 0.03), b - up * (hh + 0.03), a - up * (hh + 0.03), shutters * p.rng.randf_range(0.8, 1.0))
	if box:
		var b := at - up * (hh + 0.24) + out * 0.17
		k.tile(T.PLANK).crate(b, Vector3(absf(right.x) * hw * 2.2 + absf(out.x) * 0.24, 0.20, absf(right.z) * hw * 2.2 + absf(out.z) * 0.24), wood * 0.9, Basis.IDENTITY, 9.0, 2)
	p.near.append(_trim(hw, hh, wood, shutters, box), Transform3D(Basis(right, up, out), at))


## Three stacks of firewood to choose from, cut ends towards -X.
static func _logs(which: int) -> SlopeKit:
	_trim_lock.lock()
	if not _trims.has(which):
		var kit := SlopeKit.new(40 + which)
		Trackside.wood_stack(kit, Vector3(0, 0, -1.05), Vector3.BACK, 2.1, 0.85 + 0.12 * which, 0.42, 1.0)
		_trims[which] = kit
	var out: SlopeKit = _trims[which]
	_trim_lock.unlock()
	return out


## What stands out round a window, made once for each kind and stamped wherever
## it is wanted: casing, sill, glazing bars, the ledges of the shutters, flowers.
static var _trims := {}
static var _trim_lock := Mutex.new()


static func _trim(hw: float, hh: float, wood: Color, shutters: Color, box: bool) -> SlopeKit:
	var key := [hw, hh, wood, shutters, box]
	_trim_lock.lock()
	if not _trims.has(key):
		_trims[key] = _make_trim(hw, hh, wood, shutters, box)
	var kit: SlopeKit = _trims[key]
	_trim_lock.unlock()
	return kit


static func _make_trim(hw: float, hh: float, wood: Color, shutters: Color, box: bool) -> SlopeKit:
	var f := SlopeKit.new(7)
	var up := Vector3.UP
	var right := Vector3.RIGHT
	var out := Vector3.BACK
	var pane := out * 0.025
	var pale := wood.lerp(Color(1.1, 1.0, 0.88), 0.45)
	f.tile(T.PLANK, 0, 0, 1, 0.5)
	for x: float in [-1.0, 1.0]:
		f.bar(right * (hw + 0.05) * x - up * (hh + 0.05), right * (hw + 0.05) * x + up * (hh + 0.05), 0.11, 0.16, pale, out, 0)
	f.bar(-right * (hw + 0.14) + up * (hh + 0.05), right * (hw + 0.14) + up * (hh + 0.05), 0.20, 0.12, pale)
	f.bar(-right * (hw + 0.14) - up * (hh + 0.05) + out * 0.04, right * (hw + 0.14) - up * (hh + 0.05) + out * 0.04, 0.26, 0.09, pale * 0.9)
	f.bar(pane - right * hw, pane + right * hw, 0.05, 0.045, pale * 0.8, up, 0)
	f.bar(pane - up * hh, pane + up * hh, 0.045, 0.05, pale * 0.8, out, 0)
	f.ridge(-right * (hw + 0.12) - up * hh + out * 0.10, right * (hw + 0.12) - up * hh + out * 0.10, 0.10, 0.11, 2)
	if shutters.a > 0.0:
		for x: float in [-1.0, 1.0]:
			for y: float in [-0.6, 0.6]:
				var a := right * (hw + 0.13) * x + out * 0.07 + up * hh * y
				f.tile(T.PLANK, 0, 0, 1, 0.3).bar(a, a + right * hw * 0.95 * x, 0.04, 0.08, shutters * 0.7, up, 0)
	if box:
		var b := -up * (hh + 0.24) + out * 0.17
		for i in 5:
			var q := b + right * hw * (i - 2) * 0.42 + up * 0.08
			f.tile(T.CLOTH, 0.3, 0.3, 0.6, 0.6).tube([q, q + up * f.rng.randf_range(0.14, 0.26) + right * f.rng.randf_range(-0.06, 0.06)], [0.09, 0.02], 3, Color(0.22, 0.36, 0.22))
		f.ridge(b - right * hw + up * 0.10, b + right * hw + up * 0.10, 0.09, 0.09, 3)
	f.drop_facing(-out)
	return f


static func _steps(p: Prop, mid: Vector3, right: Vector3, out: Vector3, half: float, sill: float) -> void:
	var low := p.snow_y(mid.x + out.x * 1.0, mid.z)
	var n := clampi(ceili((sill - low) / 0.21), 1, 9)
	for i in n:
		var top := sill - 0.04 - i * 0.21
		var at := mid + out * (0.42 + i * 0.27)
		at.y = top - 0.35
		p.k.tile(T.STONE).crate(at, Vector3(0.32 if absf(out.x) > 0.5 else half * 2.0, 0.70, half * 2.0 if absf(out.x) > 0.5 else 0.32), SlopeKit.grey(p.rng.randf_range(0.95, 1.2)), Basis.IDENTITY, 9.0, 2)
		if i > 0:
			p.near.ridge(at + Vector3.UP * 0.35 + right * half * (0.5 if i % 2 else -0.95), at + Vector3.UP * 0.35 + right * half * (0.95 if i % 2 else -0.5), 0.13, 0.07, 1)


static func _balcony(p: Prop, at: Vector3, right: Vector3, out: Vector3, half: float, wood: Color) -> void:
	var k := p.k
	var deep := 1.0
	var c := wood * 1.15
	k.tile(T.PLANK)
	k.plate(at - right * half + out * 0.04, at + right * half + out * 0.04, at + right * half + out * deep, at - right * half + out * deep, 3, 1, c * 0.9)
	k.plate(at - right * half + out * deep + Vector3.DOWN * 0.16, at + right * half + out * deep + Vector3.DOWN * 0.16, at + right * half + Vector3.DOWN * 0.16, at - right * half + Vector3.DOWN * 0.16, 3, 1, c * 0.45)
	k.bar(at - right * half + out * deep + Vector3.DOWN * 0.08, at + right * half + out * deep + Vector3.DOWN * 0.08, 0.10, 0.20, c)
	k.bar(at - right * half + out * deep + Vector3.UP * 0.94, at + right * half + out * deep + Vector3.UP * 0.94, 0.12, 0.09, c * 1.05)
	k.ridge(at - right * half + out * deep + Vector3.UP * 0.98, at + right * half + out * deep + Vector3.UP * 0.98, 0.10, 0.15, 5)
	# Sawn boards for a balustrade, with gaps between.
	var n := int(half * 2.0 / 0.30)
	var back := out * (deep - 0.05)      # the shade between them, and all there is to see from far off
	p.fine.tile(T.PLANK).leaf(at - right * half + back + Vector3.UP * 0.88, at + right * half + back + Vector3.UP * 0.88, at + right * half + back, at - right * half + back, 3, 1, c * 0.72, 0.7)
	for i in n:
		var x := right * lerpf(-half, half, (i + 0.5) / n) + out * deep
		p.near.tile(T.PLANK, 0, 0.1, 0.5, 0.5).leaf(at + x - right * 0.105 + Vector3.UP * 0.90, at + x + right * 0.105 + Vector3.UP * 0.90, at + x + right * 0.105, at + x - right * 0.105, 1, 1, c * p.rng.randf_range(0.80, 1.05), 0.6)
	for e: float in [-1.0, 1.0]:
		var x := right * half * e
		p.fine.tile(T.PLANK).bar(at + x + Vector3.UP * 0.94, at + x + out * deep + Vector3.UP * 0.94, 0.10, 0.08, c)
		p.fine.leaf(at + x + Vector3.UP * 0.85, at + x + out * deep + Vector3.UP * 0.85, at + x + out * deep, at + x, 1, 1, c * 0.8, 1.0)
		k.tile(T.PLANK).bar(at + x * 0.94 + Vector3.DOWN * 1.05, at + x * 0.94 + out * deep * 0.9 + Vector3.DOWN * 0.16, 0.13, 0.15, c * 0.85, Vector3.UP, 0)
	p.near.icicles(at - right * half + out * (deep + 0.03) + Vector3.DOWN * 0.17, at + right * half + out * (deep + 0.03) + Vector3.DOWN * 0.17, int(half * 3.0), 0.45)


## A stack of stone with a slab on top, pots, and snow melted back round the flue.
static func _chimney(p: Prop, at: Vector3, half: float, tall: float, full: bool) -> void:
	var k := p.k
	var y := 0.0
	while y < tall:
		var deep := minf(0.62, tall - y + 0.02)
		k.tile(T.STONE).crate(at + Vector3.UP * (y + deep * 0.5), Vector3(half * 2.0, deep, half * 2.0) * Vector3(p.rng.randf_range(0.95, 1.04), 1, p.rng.randf_range(0.95, 1.04)), Color(1.05, 0.88, 0.80) * p.rng.randf_range(0.8, 1.1), Basis.IDENTITY, 9.0, 3)
		y += 0.62
	k.tile(T.STONE).crate(at + Vector3.UP * (tall + 0.06), Vector3(half * 2.5, 0.13, half * 2.5), SlopeKit.grey(1.1), Basis.IDENTITY, 9.0)
	if full:
		for x: float in [-0.4, 0.4]:
			k.tile(T.CLOTH, 0.3, 0.3, 0.6, 0.6).tube([at + Vector3(half * x, tall + 0.1, 0), at + Vector3(half * x, tall + 0.48, 0)], [0.13, 0.10], 5, Color(0.62, 0.34, 0.24), T.TREAD)
		p.fine.blanket(at + Vector3(-half * 1.2, tall + 0.12, -half * 1.2), Vector3(half * 2.4, 0, 0), Vector3(0, 0, half * 0.75), 0.14, 1, 1, 0.04)


## A broad lit window with goods in it, an awning, and a sign on an iron arm.
static func _shop(p: Prop, door: Vector3, right: Vector3, out: Vector3, sill: float, own: RandomNumberGenerator) -> void:
	var at := door + right * 2.15 + Vector3.UP * 1.25
	_window(p, at, right, out, 1.05, 0.72, true, Color(0.6, 0.42, 0.3), Color.TRANSPARENT, true, false)
	for i in 6:       # what is for sale, dark against the light
		var q := at + right * (-0.85 + i * 0.34) + out * 0.035
		var w := own.randf_range(0.07, 0.14)
		var tall := own.randf_range(0.18, 0.5)
		p.near.tile(T.CLOTH, 0.4, 0.4, 0.6, 0.6).face(q - right * w + Vector3.UP * (tall - 0.70), q + right * w + Vector3.UP * (tall - 0.70), q + right * w * 1.2 + Vector3.DOWN * 0.70, q - right * w * 1.2 + Vector3.DOWN * 0.70, Color(0.42, 0.20, 0.14))
	# Striped cloth, weighed down.
	var a := door + right * 0.60 + Vector3.UP * 2.62
	for i in 8:
		var x0 := right * 3.0 * i / 8.0
		var x1 := right * 3.0 * (i + 1) / 8.0
		var c := Color(0.92, 0.24, 0.20) if i % 2 else Color(1.1, 1.04, 0.95)
		var hang := out * 1.05 + Vector3.DOWN * 0.55
		p.k.tile(T.CLOTH).leaf(a + x0, a + x1, a + x1 + hang, a + x0 + hang, 1, 1, c, 0.6)
		p.fine.tile(T.CLOTH).leaf(a + x0 + hang, a + x1 + hang, a + x1 + hang + Vector3.DOWN * 0.20, a + x0 + hang + Vector3.DOWN * 0.20, 1, 1, c * 0.85, 0.8)
	p.k.blanket(a + right * 0.1 + out * 0.10 + Vector3.DOWN * 0.03, right * 2.8, out * 0.70 + Vector3.DOWN * 0.37, 0.15, 3, 1, 0.06)
	var s := door + right * -0.95 + Vector3.UP * 2.75
	p.near.tile(T.STEEL).rod(s, s + out * 1.1, 0.025, 0.02, 4, SlopeKit.grey(0.35))
	p.near.rod(s + Vector3.UP * 0.4, s + out * 0.9, 0.015, 0.015, 3, SlopeKit.grey(0.35))
	p.fine.tile(T.PLANK).crate(s + out * 0.68 + Vector3.DOWN * 0.42, Vector3(absf(out.x) * 0.72 + 0.05, 0.62, absf(out.z) * 0.72 + 0.05), Color(1.15, 0.80, 0.42))
	p.near.ridge(s + out * 0.32 + Vector3.DOWN * 0.11, s + out * 1.04 + Vector3.DOWN * 0.11, 0.05, 0.08, 2)


## Wide doors on strap hinges, and a hay loft over them with a hoist.
static func _barn(p: Prop, at: Vector3, right: Vector3, out: Vector3, half: float, door_at: float, sill: float, top: float, wood: Color) -> void:
	var z := door_at + 3.1
	var mid := at + out * 0.13 + Vector3(0, sill - 0.1, z)
	if p.snow_y(mid.x + out.x * 0.5, z) < sill + 0.6:
		for x: float in [-1.0, 1.0]:
			var a := mid + right * (1.05 if x > 0.0 else 0.0)
			p.k.tile(T.PLANK)
			var first := p.k.verts.size()
			for q: Array in [[-1.05, 2.3, 1, 0], [-0.02, 2.3, 1, 1], [-0.02, 0.0, 0, 1], [-1.05, 0.0, 0, 0]]:
				p.k.vert(a + right * (q[0] as float) + Vector3.UP * (q[1] as float), Color(0.95, 0.52, 0.38), Vector2(q[2], q[3]))
			p.k.tri(first, first + 1, first + 2)
			p.k.tri(first, first + 2, first + 3)
			p.fine.tile(T.PLANK).bar(a + right * -1.0 + Vector3.UP * 0.15 + out * 0.03, a + right * -0.08 + Vector3.UP * 2.1 + out * 0.03, 0.05, 0.13, wood, out, 0)
			for y: float in [0.2, 2.05]:
				p.fine.bar(a + right * -1.03 + Vector3.UP * y + out * 0.04, a + right * -0.04 + Vector3.UP * y + out * 0.04, 0.05, 0.14, wood * 1.1, Vector3.UP, 0)
	if top - sill > 4.4:
		var loft := at + out * 0.02 + Vector3(0, sill + 3.6, door_at + 1.5)
		p.k.tile(T.TREAD, 0.1, 0.45, 0.2, 0.5).face(loft - right * 0.7 + Vector3.UP * 0.7, loft + right * 0.7 + Vector3.UP * 0.7, loft + right * 0.7 - Vector3.UP * 0.6, loft - right * 0.7 - Vector3.UP * 0.6, SlopeKit.grey(0.7))
		for i in 7:
			var q := loft + right * (-0.6 + i * 0.2) + Vector3.DOWN * 0.5
			p.near.tile(T.ROPE).tube([q, q + out * p.rng.randf_range(0.08, 0.28) + Vector3.DOWN * p.rng.randf_range(-0.2, 0.2)], [0.12, 0.05], 3, Color(1.3, 1.05, 0.55))
		p.fine.tile(T.PLANK).bar(loft + Vector3.UP * 0.95 - out * 0.1, loft + Vector3.UP * 0.95 + out * 1.0, 0.14, 0.16, wood)
		p.fine.tile(T.ROPE).rod(loft + Vector3.UP * 0.9 + out * 0.9, loft + Vector3.DOWN * 0.7 + out * 0.9, 0.02, 0.02, 3)


# --- The rooftops -------------------------------------------------------------------

## House fronts under a raised trail, so the riding line reads as three roofs:
## snow slumped down over courses of tiles, a gutter, rafters, and lit windows below.
static func rooftops(view: CourseView, trail: Trail, from: float, to: float) -> void:
	var course := view.course
	var dice := RandomNumberGenerator.new()
	dice.seed = 806
	for side: float in [-1.0, 1.0]:
		var s := from
		while s < to:
			var next := minf(s + 6.0, to)
			var top: Array[Vector3] = []
			var foot: Array[Vector3] = []
			for at: float in [s, next]:
				var half := CourseDef.key_at(trail.half, at)
				var a := course.to_world_xz(at, trail.centre_at(at) + side * (half + 0.5))
				var b := course.to_world_xz(at, trail.centre_at(at) + side * (half + trail.edge + 0.1))
				top.append(Vector3(a.x, view.field.height(a.x, a.y), a.y))
				foot.append(Vector3(b.x, view.field.height(b.x, b.y), b.y))
			if top[0].y - foot[0].y > 0.8 and top[1].y - foot[1].y > 0.8:
				var house := 0 if s < 806.0 else (1 if s < 848.0 else 2)
				_eave(view, top, foot, side, house, int(s), dice)
			s = next
	# Chimneys to dodge, on the outer edge.
	for at: float in [788.0, 830.0, 872.0]:
		var u := trail.centre_at(at) - CourseDef.key_at(trail.half, at) + 0.5
		var p := view.prop(at, u, 0.0, int(at))
		_chimney(p, Vector3(0, -0.4, 0), 0.50, 2.2, true)
		p.k.tile(T.STEEL).crate(Vector3(0, 0.10, 0), Vector3(1.25, 0.16, 1.25), SlopeKit.grey(0.5))
		p.skirt(0, 0, 0.5, 0.5, 0.26, 0.6, 0.7)
		p.done()
		_solid(view, p.xf.origin, 0.6)


static func _eave(view: CourseView, top: Array[Vector3], foot: Array[Vector3], side: float, house: int, s: int, dice: RandomNumberGenerator) -> void:
	var o := (foot[0] + foot[1]) * 0.5
	var p := Prop.new(view, Transform3D(Basis.IDENTITY, o), s + int(side))
	p.soil = 0.8
	# From left to right, as seen by someone standing out in the lane.
	var l := 0 if side < 0.0 else 1
	var tl := top[l] - o
	var tr := top[1 - l] - o
	var fl := foot[l] - o
	var fr := foot[1 - l] - o
	var flat := Vector3(fr.x - fl.x, 0, fr.z - fl.z)
	var right := flat.normalized()
	var out := right.cross(Vector3.UP).normalized()
	if out.dot(fl - tl) < 0.0:
		var t := tl; tl = tr; tr = t
		t = fl; fl = fr; fr = t
		l = 1 - l
		right = -right
		out = -out
	const DROP := 0.50
	var el := Vector3(fl.x, tl.y - DROP, fl.z) + out * 0.55
	var er := Vector3(fr.x, tr.y - DROP, fr.z) + out * 0.55
	var k := p.k
	var wood := Color(0.82, 0.58, 0.44)
	# Tiles in courses, each lapped over the one below.
	const ROWS := 5
	for j in ROWS:
		var a := tl.lerp(el, float(j) / ROWS) + Vector3.DOWN * 0.02
		var b := tr.lerp(er, float(j) / ROWS) + Vector3.DOWN * 0.02
		var c := tr.lerp(er, float(j + 1) / ROWS) + Vector3.UP * 0.05
		var d := tl.lerp(el, float(j + 1) / ROWS) + Vector3.UP * 0.05
		k.tile(T.TREAD, 0, 0.0, 1, 0.5).plate(a, b, c, d, 6, 1, [Color(1.35, 0.80, 0.66), Color(1.1, 1.0, 1.05), Color(1.30, 0.92, 0.72)][house] * dice.randf_range(0.85, 1.1))
	k.tile(T.PLANK).plate(er + Vector3.DOWN * 0.10, el + Vector3.DOWN * 0.10, Vector3(fl.x, el.y + 0.1, fl.z), Vector3(fr.x, er.y + 0.1, fr.z), 2, 1, wood * 0.4)
	k.bar(el + Vector3.DOWN * 0.06, er + Vector3.DOWN * 0.06, 0.06, 0.20, wood * 0.9)
	# Snow, slumped by its own weight: a ragged edge, thick at the lip.
	k.tile(T.SNOW)
	var first := k.verts.size()
	const N := 8
	for i in N + 1:
		var a := tl.lerp(tr, float(i) / N)
		var b := el.lerp(er, float(i) / N)
		var along := s + 6.0 * (float(i) / N if l == 0 else 1.0 - float(i) / N)      # so that one stretch runs on into the next
		var reach := 0.70 + 0.17 * sin(along * 0.9) + 0.09 * sin(along * 2.3 + 1.0)
		var lie := view.light_at(a.x + o.x, a.z + o.z, Vector3.UP)
		for q: Array in [[-0.04, 0.03, 1.0], [0.5, 0.20, 1.0], [0.92, 0.24, 0.97], [1.03, 0.10, 0.80], [0.98, 0.0, 0.6]]:
			k.vert(a.lerp(b, clampf(reach * q[0], -0.02, 1.08)) + Vector3.UP * (q[1] as float), Color.WHITE * lie * (q[2] as float), Vector2(i % 2, fposmod(q[0] * 1.6, 1.0)))
	for i in N:
		for j in 4:
			var a := first + i * 5 + j
			k.tri(a, a + 5, a + 6)
			k.tri(a, a + 6, a + 1)
	k._face_up(first, Vector3.UP)
	# Ridge tiles showing through at the top.
	if posmod(s / 6, 3) != 1:
		for i in 7:
			var a := tl.lerp(tr, (i + 0.1) / 7.0) + Vector3.UP * 0.02
			p.fine.tile(T.STONE).rod(a, tl.lerp(tr, (i + 1.05) / 7.0) + Vector3.UP * 0.05, 0.12, 0.14, 5, Color(1.25, 0.82, 0.68))
	# Gutter on its brackets, and what drips from it.
	p.fine.tile(T.STEEL).tube([el + out * 0.09, er + out * 0.09], [0.085], 5, SlopeKit.grey(0.62))
	p.near.icicles(el + out * 0.10 + Vector3.DOWN * 0.06, er + out * 0.10 + Vector3.DOWN * 0.06, 17, 0.75)
	for i in 6:
		var q := (i + 0.5) / 6.0
		p.fine.tile(T.PLANK).bar(fl.lerp(fr, q) * Vector3(1, 0, 1) + Vector3.UP * (lerpf(el.y, er.y, q) + 0.06), el.lerp(er, q) + Vector3.DOWN * 0.12, 0.10, 0.15, wood * 0.8, Vector3.UP, 2)
	# The wall below.
	var low := minf(fl.y, fr.y) - 0.7
	var wl := Vector3(fl.x, 0, fl.z)
	var wr := Vector3(fr.x, 0, fr.z)
	var tall := minf(el.y, er.y) - maxf(fl.y, fr.y)
	var tint: Color = [Color(1.12, 1.0, 0.82), Color(1.05, 0.74, 0.62), Color(1.12, 0.86, 0.56)][house]
	k.tile(T.PAINT)
	var w := k.verts.size()
	for i in 4:
		var q := wl.lerp(wr, i / 3.0)
		k.vert(q + Vector3.UP * (lerpf(el.y, er.y, i / 3.0) + 0.12), tint * 0.55, Vector2(i % 2, 0))
		k.vert(q + Vector3.UP * (lerpf(el.y, er.y, i / 3.0) - 0.9), tint, Vector2(i % 2, 0.35))
		k.vert(q + Vector3.UP * low, tint * 0.9, Vector2(i % 2, 1))
	for i in 3:
		for j in 2:
			var a := w + i * 3 + j
			k.tri(a, a + 3, a + 4)
			k.tri(a, a + 4, a + 1)
	for i in 2:      # the stone steps down with the hill
		var a := wl.lerp(wr, i * 0.5)
		var b := wl.lerp(wr, i * 0.5 + 0.5)
		_stone_wall(p.ground("cliff"), p, (a + b) * 0.5 + out * 0.08, (b - a) * 0.5, low, maxf(p.snow_y(a.x, a.z), p.snow_y(b.x, b.z)) + 0.25, Color(1.05, 0.96, 0.92))
	var beam := Color(0.52, 0.36, 0.27)
	k.tile(T.PLANK).bar(wr + Vector3.UP * low, wr + Vector3.UP * (er.y + 0.1), 0.22, 0.24, beam, out, 0, 6.0)
	if tall > 0.4:
		for i in 2:
			var q := 0.33 + 0.34 * i
			var at := wl.lerp(wr, q) + Vector3.UP * (lerpf(el.y, er.y, q) - 0.92)
			var ground := p.snow_y(at.x, at.z)
			if i == 1 and lerpf(el.y, er.y, q) - ground > 2.75 and posmod(s / 6, 2) == 0:
				var sill := ground + 0.25
				var mid := wl.lerp(wr, q) + Vector3.UP * sill + out * 0.14
				Trackside._door(k, p.fine, mid, right, out, 0.48, [Color(0.55, 0.75, 0.62), Color(0.95, 0.40, 0.30), Color(0.50, 0.62, 0.90)][house])
				p.k.tile(T.STONE).crate(mid + out * 0.4 + Vector3.DOWN * 0.3, Vector3(1.0, 0.55, 1.0), SlopeKit.grey(1.1), Basis(Vector3.UP, atan2(out.x, out.z)), 9.0)
			elif at.y - ground > 0.55:
				_window(p, at, right, out, 0.42, 0.44, dice.randf() < 0.62, beam, LOOKS[house][4], true, i == 0)
		p.fine.tile(T.PLANK).bar(wl.lerp(wr, 0.02) + Vector3.UP * (el.y - 1.9), wl.lerp(wr, 0.22) + Vector3.UP * (el.y - 0.1), 0.10, 0.16, beam, out, 0, 6.0)
		p.fine.bar(wl.lerp(wr, 0.98) + Vector3.UP * (er.y - 1.9), wl.lerp(wr, 0.78) + Vector3.UP * (er.y - 0.1), 0.10, 0.16, beam, out, 0, 6.0)
	p.done()


# --- The square ------------------------------------------------------------------------

## The landmark: a stone clock tower. Dressed corners, ledges with snow on them,
## four lit faces, an open belfry with its bell and the great lantern, and a spire.
static func clock_tower(view: CourseView, s: float, u: float) -> void:
	var xf := view.frame(s, u)
	xf.basis = xf.basis * Basis(Vector3.UP, -0.35)
	var p := Prop.new(view, xf, 652)
	p.soil = 3.0
	p.damp = 0.3
	var k := p.k
	var rng := p.rng
	var rock := SlopeKit.new(3)
	var dressed := Color(1.42, 1.30, 1.18)
	var low := p.span_y(3.9, 3.9).x - 0.6
	var ledge := func(y: float, half: float, deep: float) -> void:
		k.tile(T.CONCRETE).crate(Vector3(0, y, 0), Vector3(half * 2.0, deep, half * 2.0), dressed, Basis.IDENTITY, 2.6)
		k.crate(Vector3(0, y - deep * 0.5 - 0.10, 0), Vector3(half * 2.0 - 0.35, 0.22, half * 2.0 - 0.35), dressed * 0.72, Basis.IDENTITY, 2.6, 1)
		for i in 4:
			var b := Basis(Vector3.UP, i * PI * 0.5)
			k.ridge(b * Vector3(-half + 0.1, y + deep * 0.5, half - 0.20), b * Vector3(half - 0.1, y + deep * 0.5, half - 0.20), 0.22, 0.26, 6)
			p.fine.icicles(b * Vector3(-half, y - deep * 0.5, half - 0.02), b * Vector3(half, y - deep * 0.5, half - 0.02), 12, 0.9)
	for i in 4:
		var b := Basis(Vector3.UP, i * PI * 0.5)
		# A battered foot, then the shaft.
		for q: Array in [[low, 5.4, 4.0, 3.65], [5.4, 23.4, 3.2, 3.2]]:
			var n := maxi(roundi((q[1] - q[0]) / 3.0), 1)
			var first := rock.verts.size()
			for j in n + 1:
				var t := float(j) / n
				var y := lerpf(q[1], q[0], t)
				var hw := lerpf(q[3], q[2], t)
				for x in 4:
					rock.vert(b * Vector3(lerpf(-hw, hw, x / 3.0), y, hw), Color(1.55, 1.38, 1.24) * lerpf(0.72, 1.0, smoothstep(0.0, 0.12, t)) * p.tone, Vector2(lerpf(-hw, hw, x / 3.0) / 4.6 + i * 0.37, -y / 4.6))
			for j in n:
				for x in 3:
					var a := first + j * 4 + x
					rock.tri(a, a + 1, a + 5)
					rock.tri(a, a + 5, a + 4)
		# Corner stones, long and short in turn.
		var y := low + 0.6
		var j := 0
		while y < 23.0:
			var hw := lerpf(4.0, 3.65, clampf((y - low) / (5.4 - low), 0.0, 1.0)) if y < 5.2 else 3.2
			var tall := rng.randf_range(0.62, 0.74)
			var long := 1.15 if j % 2 else 0.70
			var other := 0.70 if j % 2 else 1.15
			k.tile(T.CONCRETE).crate(b * Vector3(hw + 0.07 - long * 0.5, y + tall * 0.5, hw + 0.07 - other * 0.5), Vector3(long, tall - 0.05, other) if i % 2 == 0 else Vector3(other, tall - 0.05, long), dressed * rng.randf_range(0.78, 1.0), Basis.IDENTITY, 9.0, 0)
			y += tall
			j += 1
		# Slits, dark or lit from the stair.
		for q: Array in [[8.2, i % 2 == 0], [12.6, i % 2 == 1]]:
			var at := b * Vector3(0, q[0], 3.21)
			var right := b * Vector3.RIGHT
			var out := b * Vector3.BACK
			_window(p, at, right, out, 0.17, 0.80, q[1], Color(0.6, 0.6, 0.6), Color.TRANSPARENT, false, false)
			for x: float in [-1.0, 1.0]:
				k.tile(T.CONCRETE).bar(at + right * 0.30 * x - Vector3.UP * 0.85, at + right * 0.30 * x + Vector3.UP * 0.85, 0.24, 0.20, dressed, out, 0, 6.0)
			k.bar(at - right * 0.48 + Vector3.UP * 0.95, at + right * 0.48 + Vector3.UP * 0.95, 0.22, 0.24, dressed)
			k.bar(at - right * 0.48 - Vector3.UP * 0.92, at + right * 0.48 - Vector3.UP * 0.92, 0.30, 0.18, dressed)
			k.ridge(at - right * 0.45 - Vector3.UP * 0.84 + out * 0.08, at + right * 0.45 - Vector3.UP * 0.84 + out * 0.08, 0.10, 0.12, 2)
		# A moulded ring round each clock.
		k.tile(T.PAINT, 0.4, 0.4, 0.6, 0.6)
		var ring := k.verts.size()
		for q in 25:
			var a := TAU * q / 24.0
			for e: Array in [[2.42, 0.10, 0.55], [2.62, 0.34, 1.25], [2.92, 0.30, 1.0], [3.02, 0.0, 0.6]]:
				k.vert(b * Vector3(sin(a) * e[0], 19.7 + cos(a) * e[0], 3.2 + e[1]), Color(0.96, 0.70, 0.36) * (e[2] as float))
		for q in 24:
			for e in 3:
				var v := ring + q * 4 + e
				k.tri(v, v + 1, v + 5)
				k.tri(v, v + 5, v + 4)
		for q in 5:      # snow caught on the top of the ring
			var a0 := lerpf(-0.7, 0.7, q / 5.0)
			var a1 := lerpf(-0.7, 0.7, (q + 1) / 5.0)
			k.ridge(b * Vector3(sin(a0) * 2.88, 19.7 + cos(a0) * 2.88, 3.38), b * Vector3(sin(a1) * 2.88, 19.7 + cos(a1) * 2.88, 3.38), 0.18, 0.20, 1)
		# The belfry: a pier at each corner, an arch between, a parapet across its foot.
		k.tile(T.CONCRETE)
		for part in 3:
			k.crate(b * Vector3(3.0, 25.1 + part * 2.1, 3.0), Vector3(1.25 - part * 0.06, 2.04, 1.25 - part * 0.06), dressed * [0.95, 1.05, 0.9][part])
		var arch := []
		for q in 9:
			var a := lerpf(-PI * 0.5, PI * 0.5, q / 8.0)
			arch.append(Vector3(sin(a) * 2.42, 28.4 + cos(a) * 2.2, 3.0))
		for q in 8:
			var a0: Vector3 = arch[q]
			var a1: Vector3 = arch[q + 1]
			k.bar(b * a0, b * a1, 0.50, 0.95, dressed * (1.08 if q % 2 else 0.88), b * Vector3.BACK, 0)
			# The spandrel over it.
			for f: float in [1.0, -1.0]:
				var z := Vector3(0, 0, 0.35 * f)
				var c0 := b * (Vector3(a0.x, 31.8, 3.0) + z)
				var c1 := b * (Vector3(a1.x, 31.8, 3.0) + z)
				if f > 0.0:
					k.face(c0, c1, b * (a1 + z), b * (a0 + z), dressed * 0.92)
				else:
					k.face(c1, c0, b * (a0 + z), b * (a1 + z), dressed * 0.55)
		for q in 7:
			k.tile(T.CONCRETE).rod(b * Vector3(-2.0 + q * 0.66, 24.2, 3.0), b * Vector3(-2.0 + q * 0.66, 25.2, 3.0), 0.12, 0.12, 5, dressed * 0.85)
		k.bar(b * Vector3(-2.5, 25.3, 3.0), b * Vector3(2.5, 25.3, 3.0), 0.40, 0.22, dressed)
		k.ridge(b * Vector3(-2.4, 25.41, 3.0), b * Vector3(2.4, 25.41, 3.0), 0.18, 0.18, 4)
	ledge.call(5.55, 3.95, 0.42)
	ledge.call(15.6, 3.55, 0.36)
	ledge.call(23.8, 3.85, 0.70)
	ledge.call(32.2, 3.95, 0.80)
	# A door at the foot, facing the square, and its steps.
	var out := Vector3.LEFT
	var right := Vector3.UP.cross(out)
	var sill := p.snow_y(-4.6, 0) + 0.45
	var mid := Vector3(-4.06, sill, 0)
	Trackside._door(k, p.fine, mid, right, out, 0.62, Color(0.90, 0.42, 0.30))
	_steps(p, mid, right, out, 1.0, sill)
	for x: float in [-1.0, 1.0]:
		k.tile(T.CONCRETE).bar(mid + right * 0.86 * x + Vector3.DOWN * 0.4, mid + right * 0.86 * x + Vector3.UP * 2.2, 0.34, 0.40, dressed, out)
	k.bar(mid - right * 1.15 + Vector3.UP * 2.38, mid + right * 1.15 + Vector3.UP * 2.38, 0.46, 0.38, dressed)
	k.ridge(mid - right * 1.1 + Vector3.UP * 2.57, mid + right * 1.1 + Vector3.UP * 2.57, 0.20, 0.20, 3)

	# The bell on its headstock, and under it the great lantern, burning.
	k.tile(T.PLANK).bar(Vector3(-3.0, 31.2, 0), Vector3(3.0, 31.2, 0), 0.36, 0.42, Trackside.WOOD * 0.7)
	k.tile(T.PAINT, 0.3, 0.3, 0.7, 0.7)
	var bronze := Color(0.95, 0.62, 0.30)
	k.loft([[Vector3(0, 31.0, 0), 0.16, 0.16, bronze], [Vector3(0, 30.85, 0), 0.46, 0.46, bronze * 1.2], [Vector3(0, 30.2, 0), 0.62, 0.62, bronze], [Vector3(0, 29.7, 0), 0.92, 0.92, bronze * 1.2], [Vector3(0, 29.6, 0), 0.98, 0.98, bronze * 0.9]], 10, true, false)
	k.loft([[Vector3(0, 29.62, 0), 0.94, 0.94, bronze * 0.25], [Vector3(0, 30.6, 0), 0.40, 0.40, bronze * 0.15]], 10, false, true)
	k.tile(T.STEEL).rod(Vector3(0, 30.4, 0), Vector3(0, 29.45, 0), 0.05, 0.13, 6, SlopeKit.grey(0.5))
	k.tile(T.STEEL)
	k.crate(Vector3(0, 25.35, 0), Vector3(2.3, 0.35, 2.3), SlopeKit.grey(0.45))
	k.loft([[Vector3(0, 29.05, 0), 0.10, 0.10, SlopeKit.grey(0.5)], [Vector3(0, 28.45, 0), 1.45, 1.45, SlopeKit.grey(0.42)]], 8, true, true)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		k.rod(Vector3(cos(a) * 1.16, 25.5, sin(a) * 1.16), Vector3(cos(a) * 1.30, 28.5, sin(a) * 1.30), 0.05, 0.05, 3, SlopeKit.grey(0.35))
	k.tile(T.LIGHT, 0.4, 0.4, 0.6, 0.6)
	k.loft([[Vector3(0, 28.45, 0), 1.18, 1.18, Color(1.0, 0.58, 0.20)], [Vector3(0, 26.9, 0), 1.10, 1.10, Color(1.05, 0.86, 0.50)], [Vector3(0, 25.5, 0), 1.02, 1.02, Color(1.0, 0.50, 0.16)]], 8, false, false)

	# The spire: slates with snow lying in broken sheets, a finial and a weathercock.
	k.tile(T.STONE)
	var rows := [[32.6, 4.6], [33.6, 3.9], [36.0, 2.72], [39.0, 1.62], [42.0, 0.72], [44.2, 0.12]]
	for i in 4:
		var b := Basis(Vector3.UP, i * PI * 0.5)
		for j in rows.size() - 1:
			var y0: float = rows[j][0]
			var y1: float = rows[j + 1][0]
			var w0: float = rows[j][1]
			var w1: float = rows[j + 1][1]
			k.tile(T.STONE).plate(b * Vector3(-w1, y1, w1), b * Vector3(w1, y1, w1), b * Vector3(w0, y0, w0), b * Vector3(-w0, y0, w0), maxi(roundi(w0), 1), 1, Color(0.78, 0.80, 0.95) * rng.randf_range(0.85, 1.05))
			if j < 4:
				# Lies thicker towards the foot of each course, and leaves an edge bare.
				var cut := rng.randf_range(0.06, 0.24)
				var skew := rng.randf_range(-0.2, 0.2)
				var o := b * Vector3(-w1 * (0.96 - cut), y1 - 0.05, w1 + 0.03)
				k.blanket(o, b * Vector3(w1 * 1.9 * (0.94 - cut), skew * 0.3, 0), b * Vector3(-(w0 - w1) * 0.75, (y0 - y1) * rng.randf_range(0.74, 0.96), (w0 - w1) * 0.92), 0.17, 2, 2, 0.12)
		p.fine.icicles(b * Vector3(-4.4, 32.6, 4.6), b * Vector3(4.4, 32.6, 4.6), 20, 1.0)
	k.tile(T.STONE).plate(Vector3(-4.6, 32.6, 4.6), Vector3(4.6, 32.6, 4.6), Vector3(4.6, 32.6, -4.6), Vector3(-4.6, 32.6, -4.6), 1, 1, SlopeKit.grey(0.35))
	k.tile(T.STEEL).rod(Vector3(0, 44.0, 0), Vector3(0, 46.6, 0), 0.07, 0.03, 4, SlopeKit.grey(0.6))
	k.tile(T.PAINT, 0.4, 0.4, 0.6, 0.6).loft([[Vector3(0, 45.0, 0), 0.05, 0.05, bronze], [Vector3(0, 44.7, 0), 0.24, 0.24, bronze * 1.3], [Vector3(0, 44.4, 0), 0.05, 0.05, bronze]], 6)
	k.leaf(Vector3(-0.7, 46.5, 0), Vector3(0.5, 46.35, 0), Vector3(0.55, 45.85, 0), Vector3(-0.6, 45.95, 0), 1, 1, bronze * 1.1)
	k.leaf(Vector3(0.4, 46.75, 0), Vector3(0.75, 46.55, 0), Vector3(0.6, 46.2, 0), Vector3(0.35, 46.2, 0), 1, 1, bronze * 1.1)
	p.skirt(0, 0, 3.95, 3.95, 0.6, 1.4, 0.55, 1.6)

	var faces := MeshKit.new()
	for i in 4:
		var b := Basis(Vector3.UP, i * PI * 0.5)
		faces.face(b * Vector3(-2.5, 22.2, 3.26), b * Vector3(2.5, 22.2, 3.26), b * Vector3(2.5, 17.2, 3.26), b * Vector3(-2.5, 17.2, 3.26), Color.WHITE)
	p.done()
	view.place(rock, Materials.textured(Textures.get_tex("cliff"), 0.3), xf)
	view.place(faces, Materials.shader_tex("lamp", Textures.get_tex("clock")), xf)
	LiftLine.halo(view, xf * Vector3(0, 27.4, 0), Color(1.0, 0.58, 0.22), 1.6)
	_solid(view, xf.origin, 4.6)


## Paper lanterns sagging across the square from the tower to poles by the houses.
static func strings(view: CourseView, from: float, to: float) -> void:
	var course := view.course
	var hub := view.frame(Lanternfall.TOWER_S, 21.0).origin + Vector3.UP * 24.0
	var tints := [Color(1.0, 0.42, 0.16), Color(1.0, 0.76, 0.30), Color(0.95, 0.25, 0.22), Color(1.0, 0.60, 0.25)]
	var n := 0
	var s := from
	while s <= to:
		var p := view.prop(s, -(CourseDef.key_at(course.width_keys, s) + 2.6), 0.0, int(s))
		p.k.tile(T.BARK).tube([Vector3(0, -0.8, 0), Vector3(0.02, 4.0, 0), Vector3(0, 8.8, 0)], [0.15, 0.13, 0.10], 6, Trackside.WOOD * 0.9, T.GRAIN)
		Trackside._cap(p.k, Vector3(0, 8.8, 0), 0.11, 0.18)
		p.fine.tile(T.STEEL).tube([Vector3(0, 8.45, 0), Vector3(0, 8.62, 0)], [0.13], 6, SlopeKit.grey(0.4))
		p.mound(0, 0, 0.15, 0.24, 0.6, 7)
		p.done()
		_solid(view, p.xf.origin, 0.25)
		var end := p.xf.origin + Vector3.UP * 8.7
		var line := Prop.new(view, Transform3D(Basis.IDENTITY, hub.lerp(end, 0.5)), int(s))
		line.tone = Color.WHITE
		line.soil = -100.0
		var pts := []
		const SEGS := 14
		for i in SEGS + 1:
			var t := float(i) / SEGS
			pts.append(hub.lerp(end, t) + Vector3.DOWN * sin(t * PI) * 3.0 - line.xf.origin)
		line.k.tile(T.ROPE).tube(pts, [0.035], 3, Color(0.45, 0.38, 0.36))
		for i in range(1, SEGS):
			_lantern(line, pts[i], tints[(n + i) % 4], i)
		line.done()
		n += 1
		s += 24.0


## Paper on hoops, between two turned caps, with a tassel.
static func _lantern(p: Prop, at: Vector3, c: Color, i: int) -> void:
	var wide := 0.34 + 0.05 * (i % 3)
	var tall := 0.80 - 0.10 * (i % 3)
	p.fine.tile(T.ROPE).rod(at, at + Vector3.DOWN * 0.14, 0.014, 0.014, 3)
	for y: Array in [[0.12, 0.13], [0.13 + tall, 0.11]]:
		p.k.tile(T.TREAD, 0.1, 0.1, 0.3, 0.2).loft([[at + Vector3.DOWN * (y[0] as float), y[1], y[1], SlopeKit.grey(0.8)], [at + Vector3.DOWN * (y[0] + 0.06), y[1] * 1.15, y[1] * 1.15, SlopeKit.grey(0.6)]], 6)
	p.k.tile(T.LIGHT, 0.4, 0.4, 0.6, 0.6)
	var rows := []
	for j in 9:       # hoops pull it in, and are darker than the paper between
		var t := j / 8.0
		var r := wide * (0.40 + 0.60 * sin(PI * lerpf(0.10, 0.90, t))) * (0.93 if j % 2 == 0 else 1.0)
		rows.append([at + Vector3.DOWN * (0.17 + (tall - 0.03) * t), r, r, c.lerp(Color(1.0, 0.86, 0.55), 0.55 * sin(PI * t)) * (0.62 if j % 2 == 0 else 1.05)])
	p.fine.tile(T.LIGHT, 0.4, 0.4, 0.6, 0.6).loft(rows, 7, false, false)
	p.far.tile(T.LIGHT, 0.4, 0.4, 0.6, 0.6).loft([rows[0], [rows[4][0], wide, wide, c.lightened(0.2)], rows[8]], 5)
	p.fine.tile(T.ROPE).tube([at + Vector3.DOWN * (0.18 + tall), at + Vector3.DOWN * (0.48 + tall)], [0.02, 0.05], 3, Color(1.4, 0.5, 0.3))


## What stands about in the square: a well, a market stall, sledges and barrels,
## on the plot either side of the tower, back from the riding.
static func square(view: CourseView) -> void:
	var edge := CourseDef.key_at(view.course.width_keys, Lanternfall.TOWER_S)
	_well(view, Lanternfall.TOWER_S + 10.0, edge + 6.0)
	_stall(view, Lanternfall.TOWER_S - 9.5, edge + 6.4)
	sledge(view, Lanternfall.TOWER_S + 6.6, edge + 5.2, 0.7, 1)
	sledge(view, Lanternfall.TOWER_S - 5.6, edge + 9.0, 2.4, 2)
	barrels(view, Lanternfall.TOWER_S - 6.0, edge + 5.4, 3)
	barrels(view, Lanternfall.TOWER_S + 12.8, edge + 8.0, 4)


static func _well(view: CourseView, s: float, u: float) -> void:
	var p := view.prop(s, u, 0.4, 9)
	var k := p.k
	var rng := p.rng
	for row in 4:
		for i in 12:
			var a := TAU * (i + 0.5 * (row % 2)) / 12.0
			var y := -0.25 + row * 0.32
			k.tile(T.STONE, rng.randf() * 0.4, rng.randf() * 0.4, 1, 1).crate(Vector3(cos(a) * 1.02, y, sin(a) * 1.02), Vector3(0.34, 0.31, 0.55), Color(1.1, 1.02, 0.96) * rng.randf_range(0.8, 1.15), Basis(Vector3.UP, -a), 9.0)
	k.tile(T.TREAD, 0.1, 0.1, 0.2, 0.2).loft([[Vector3(0, 0.62, 0), 0.88, 0.88, SlopeKit.grey(0.3)], [Vector3(0, 0.6, 0), 0.05, 0.05, SlopeKit.grey(0.2)]], 10, false, false)
	for i in 9:
		var a := TAU * i / 9.0
		if i % 4 != 1:
			k.ridge(Vector3(cos(a) * 1.02, 0.86, sin(a) * 1.02), Vector3(cos(a + 0.7) * 1.02, 0.86, sin(a + 0.7) * 1.02), 0.18, 0.15, 2)
	for x: float in [-1.0, 1.0]:
		k.tile(T.PLANK).bar(Vector3(1.0 * x, 0.6, 0), Vector3(1.0 * x, 2.55, 0), 0.15, 0.15, Trackside.WOOD * 0.95)
	k.tile(T.BARK).rod(Vector3(-1.2, 1.85, 0), Vector3(1.2, 1.85, 0), 0.11, 0.11, 7, Trackside.WOOD, T.GRAIN)
	k.tile(T.STEEL).tube([Vector3(1.2, 1.85, 0), Vector3(1.32, 1.85, 0), Vector3(1.32, 1.50, 0.15), Vector3(1.55, 1.50, 0.15)], [0.02], 4, SlopeKit.grey(0.6))
	k.tile(T.ROPE).rod(Vector3(0.1, 1.85, 0.1), Vector3(0.1, 1.15, 0.1), 0.02, 0.02, 3)
	k.tile(T.PLANK).loft([[Vector3(0.1, 1.15, 0.1), 0.19, 0.19, Trackside.WOOD], [Vector3(0.1, 0.80, 0.1), 0.15, 0.15, Trackside.WOOD * 0.8]], 8)
	Trackside.roof(p, Vector3(0, 2.5, 0), 0.62, 1.15, 0.62, 0.35, 0.22, 0, Trackside.WOOD * 0.9, 2)
	p.mound(0, 0, 1.22, 0.30, 0.9, 12)
	p.done()
	view.solid(p.xf.origin, 1.3)


static func _stall(view: CourseView, s: float, u: float) -> void:
	# It looks out on the piste.
	var p := view.prop(s, u, -PI * 0.5, 10)
	var k := p.k
	var rng := p.rng
	var wood := Trackside.WOOD
	var base := maxf(p.snow_y(-1.6, 0), p.snow_y(1.6, 0))
	for x: float in [-1.6, 1.6]:
		for z: float in [-0.9, 0.9]:
			k.tile(T.PLANK).bar(Vector3(x, p.snow_y(x, z) - 0.4, z), Vector3(x, base + (2.55 if z > 0.0 else 2.15), z), 0.11, 0.11, wood * 0.9, Vector3.BACK, 0)
	k.tile(T.PLANK).crate(Vector3(0, base + 0.92, 0.55), Vector3(3.5, 0.07, 0.95), wood)
	for i in 9:
		var x := lerpf(-1.62, 1.62, i / 8.0)
		k.tile(T.PLANK, 0, 0.1, 0.5, 0.6).face(Vector3(x - 0.17, base + 0.88, 1.0), Vector3(x + 0.17, base + 0.88, 1.0), Vector3(x + 0.17, base - 0.4, 1.0), Vector3(x - 0.17, base - 0.4, 1.0), Color(1.0, 0.70, 0.50) * rng.randf_range(0.75, 1.0))
	# Crates of bread, apples, cheeses, and a lamp over them.
	for i in 4:
		var at := Vector3(-1.25 + i * 0.82, base + 1.04, 0.62)
		k.tile(T.PLANK).crate(at, Vector3(0.62, 0.18, 0.60), wood * 1.1, Basis(Vector3.RIGHT, 0.25), 9.0)
		for j in 7:
			var q := at + Vector3((j % 4 - 1.5) * 0.14, 0.12, (j / 4 - 0.5) * 0.24)
			p.fine.tile(T.CLOTH, 0.4, 0.4, 0.6, 0.6).loft([[q + Vector3.UP * 0.08, 0.03, 0.03, Color.WHITE], [q, 0.075, 0.075, Color.WHITE], [q + Vector3.DOWN * 0.07, 0.03, 0.03, Color.WHITE]], 5, true, false)
			p.fine.dye(p.fine.verts.size() - 15, func(_v: Vector3) -> Color: return [Color(0.86, 0.20, 0.14), Color(0.85, 0.58, 0.28), Color(1.0, 0.80, 0.36), Color(0.45, 0.60, 0.22)][i])
	k.tile(T.LIGHT, 0.4, 0.4, 0.6, 0.6).loft([[Vector3(0, base + 1.95, 0.4), 0.07, 0.07, Color(1.0, 0.7, 0.3)], [Vector3(0, base + 1.82, 0.4), 0.13, 0.13, Color(1.0, 0.9, 0.6)], [Vector3(0, base + 1.66, 0.4), 0.08, 0.08, Color(1.0, 0.6, 0.2)]], 6)
	p.fine.tile(T.ROPE).rod(Vector3(0, base + 2.4, 0.4), Vector3(0, base + 1.95, 0.4), 0.012, 0.012, 3)
	# A striped awning that has bellied under its snow.
	for i in 10:
		var x0 := lerpf(-1.85, 1.85, i / 10.0)
		var x1 := lerpf(-1.85, 1.85, (i + 1) / 10.0)
		var c := Color(0.90, 0.24, 0.20) if i % 2 else Color(1.12, 1.06, 0.96)
		var sag0 := Vector3.DOWN * 0.12 * sin(PI * i / 10.0)
		var sag1 := Vector3.DOWN * 0.12 * sin(PI * (i + 1) / 10.0)
		var back := base + 2.18
		var fore := base + 2.58
		k.tile(T.CLOTH).leaf(Vector3(x0, back, -1.15) + sag0, Vector3(x1, back, -1.15) + sag1, Vector3(x1, fore, 1.05) + sag1, Vector3(x0, fore, 1.05) + sag0, 1, 1, c, 0.55)
		k.leaf(Vector3(x0, fore, 1.05) + sag0, Vector3(x1, fore, 1.05) + sag1, Vector3(x1, fore - 0.26, 1.42) + sag1, Vector3(x0, fore - 0.26, 1.42) + sag0, 1, 1, c * 0.92, 0.55)
	k.blanket(Vector3(-1.7, base + 2.12, -1.05), Vector3(3.4, 0, 0), Vector3(0, 0.33, 1.85), 0.22, 4, 2, 0.10)
	p.skirt(0, 0, 1.75, 1.05, 0.26, 0.8, 0.7, 1.2)
	p.done()
	for x: float in [-1.0, 1.0]:
		view.solid(p.xf * Vector3(x, 0, 0), 1.25)


## A wooden sledge, its runners turned up in front.
static func sledge(view: CourseView, s: float, u: float, turn: float, dice: int) -> void:
	var p := view.prop(s, u, turn, dice)
	var k := p.fine
	p.fine_drift = true
	var wood := Color(1.25, 0.88, 0.58)
	var lift := (p.snow_y(0, 0.6) - p.snow_y(0, -0.6)) / 1.2
	var at := func(x: float, y: float, z: float) -> Vector3: return Vector3(x, p.snow_y(0, 0) + lift * z + y, z)
	for x: float in [-0.30, 0.30]:
		k.tile(T.PLANK).tube([at.call(x, 0.03, 0.75), at.call(x, 0.02, -0.45), at.call(x, 0.12, -0.72), at.call(x, 0.36, -0.82)], [0.032], 4, wood * 0.9)
		k.bar(at.call(x, 0.30, 0.70), at.call(x, 0.32, -0.80), 0.05, 0.05, wood)
		for z: float in [-0.4, 0.1, 0.6]:
			k.bar(at.call(x, 0.02, z), at.call(x, 0.30, z), 0.05, 0.05, wood * 0.9, Vector3.RIGHT, 0)
	for i in 5:
		k.tile(T.PLANK).bar(at.call(-0.36, 0.34, 0.62 - i * 0.28), at.call(0.36, 0.34, 0.62 - i * 0.28), 0.11, 0.03, wood * p.rng.randf_range(0.85, 1.05))
	k.tile(T.ROPE).tube([at.call(-0.28, 0.33, -0.78), at.call(0.05, 0.06, -1.25), at.call(0.28, 0.33, -0.78)], [0.014], 3)
	k.blanket(at.call(-0.26, 0.36, 0.02), Vector3(0.5, 0, 0), Vector3(0, lift * 0.5, 0.5), 0.10, 1, 1, 0.05)
	p.mound(0, 0, 0.45, 0.05, 0.6, 7, 1.5, 0.7)
	p.done()
	view.solid(p.xf.origin, 0.6)


static func barrels(view: CourseView, s: float, u: float, dice: int) -> void:
	var p := view.prop(s, u, dice * 0.7, dice)
	for q: Vector2 in [Vector2(0, 0), Vector2(0.74, 0.18), Vector2(0.30, -0.68)]:
		barrel(p, p.on_snow(q.x, q.y, -0.06), Vector3.UP, Trackside.WOOD * p.rng.randf_range(0.85, 1.1))
	barrel(p, p.on_snow(1.45, -0.55, 0.30) , Vector3(0.9, 0.0, 0.45).normalized(), Trackside.WOOD * 0.9)
	p.mound(0.35, -0.2, 0.85, 0.18, 0.7, 9)
	p.done()
	view.solid(p.xf * Vector3(0.5, 0, -0.2), 1.1)


## Staves held by iron hoops. `at` is the middle of its foot, or of its end if it lies.
static func barrel(p: Prop, at: Vector3, up: Vector3, c: Color, tall := 0.92, r := 0.31) -> void:
	var k := p.k
	k.tile(T.PLANK).tube([at, at + up * tall * 0.25, at + up * tall * 0.5, at + up * tall * 0.75, at + up * tall], [r * 0.86, r * 0.98, r * 1.04, r * 0.98, r * 0.86], 10, c, T.GRAIN)
	for t: float in [0.10, 0.32, 0.68, 0.90]:
		p.fine.tile(T.RUST).tube([at + up * tall * (t - 0.03), at + up * tall * (t + 0.03)], [r * (0.90 + 0.17 * sin(PI * t))], 10, SlopeKit.grey(0.75))
	if up.y > 0.8:
		k.tile(T.SNOW).loft([[at + up * (tall + 0.13), r * 0.25, r * 0.25, Color.WHITE], [at + up * (tall + 0.10), r * 0.65, r * 0.65, Color.WHITE], [at + up * tall, r * 0.84, r * 0.84, SlopeKit.grey(0.85)]], 8, true, false)
	else:
		k.ridge(at + Vector3.UP * r * 0.85, at + up * tall + Vector3.UP * r * 0.85, r * 0.6, 0.14, 3)
