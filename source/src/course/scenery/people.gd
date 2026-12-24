class_name People
extends RefCounted
## The crowd. Sixteen people are built once as simple bodies. The front of a
## crowd is those bodies; everyone behind, and everyone far off, is their picture.

const T := SlopePaint.Tile
const COUNT := 16
const CARD := Vector2i(32, 64)
const PX := 30.0
const FOOT := 61

const SKIN: Array[Color] = [Color(0.93, 0.72, 0.60), Color(0.86, 0.62, 0.48), Color(0.60, 0.40, 0.28), Color(0.40, 0.26, 0.19), Color(0.95, 0.77, 0.67)]
const COATS: Array[Color] = [Color(0.72, 0.15, 0.13), Color(0.15, 0.29, 0.52), Color(0.82, 0.62, 0.15), Color(0.20, 0.38, 0.27), Color(0.55, 0.52, 0.48), Color(0.45, 0.17, 0.34),
	Color(0.15, 0.16, 0.22), Color(0.80, 0.40, 0.13), Color(0.24, 0.52, 0.58), Color(0.42, 0.29, 0.19)]

enum Hat { BOBBLE, BEANIE, TRAPPER, HOOD, NONE }

## coat, second colour, trousers, hat, skin, hair, height, breadth, elbow and hand of each arm
## (out, up, forward from the shoulder), long coat, extra.
const CAST := [
	[0, 2, 0, Hat.BOBBLE, 0, 0, 1.00, 1.00, [0.14, 0.10, 0.10], [0.10, 0.44, 0.10], [0.15, 0.08, 0.08], [0.18, 0.42, 0.05], false, ""],
	[1, 7, 1, Hat.TRAPPER, 1, 1, 1.05, 1.12, [0.06, -0.26, 0.02], [0.00, -0.30, 0.22], [0.06, -0.26, 0.02], [-0.02, -0.28, 0.22], false, ""],
	[2, 6, 0, Hat.BEANIE, 4, 2, 0.95, 0.90, [0.05, -0.25, 0.04], [-0.12, -0.02, 0.24], [0.05, -0.25, 0.04], [-0.10, -0.03, 0.26], true, ""],
	[3, 4, 2, Hat.HOOD, 2, 0, 1.02, 1.05, [0.10, -0.24, -0.04], [0.06, -0.48, 0.04], [0.16, 0.04, 0.08], [0.24, 0.36, 0.08], false, ""],
	[4, 0, 1, Hat.BEANIE, 1, 3, 0.97, 1.08, [0.08, -0.25, -0.02], [0.05, -0.48, 0.14], [0.06, -0.24, 0.05], [0.02, -0.34, 0.30], true, "stick"],
	[5, 2, 0, Hat.BOBBLE, 0, 2, 0.92, 0.92, [0.16, 0.05, 0.06], [0.12, 0.38, 0.12], [0.07, -0.25, 0.00], [0.06, -0.49, 0.06], false, ""],
	[7, 1, 1, Hat.BOBBLE, 4, 1, 0.66, 0.96, [0.15, 0.10, 0.05], [0.16, 0.42, 0.02], [0.15, 0.10, 0.05], [0.20, 0.40, 0.04], false, "child"],
	[6, 0, 0, Hat.BEANIE, 3, 0, 1.04, 1.10, [0.10, -0.20, 0.08], [-0.10, -0.12, 0.26], [0.10, -0.20, 0.08], [-0.08, -0.16, 0.24], false, ""],
	[8, 4, 2, Hat.NONE, 0, 1, 0.96, 0.92, [0.13, -0.18, 0.02], [0.00, -0.38, 0.12], [0.13, -0.18, 0.02], [0.00, -0.38, 0.12], false, ""],
	[9, 3, 1, Hat.TRAPPER, 1, 3, 0.99, 1.16, [0.06, -0.26, 0.00], [0.06, -0.50, 0.06], [0.05, -0.22, 0.08], [-0.05, 0.06, 0.22], true, "cup"],
	[0, 6, 2, Hat.HOOD, 2, 0, 0.94, 0.95, [0.16, 0.06, 0.00], [0.28, 0.30, 0.02], [0.08, -0.25, 0.00], [0.07, -0.49, 0.05], false, "flag"],
	[1, 4, 0, Hat.BOBBLE, 4, 2, 0.58, 1.00, [0.08, -0.24, 0.02], [0.05, -0.44, 0.10], [0.14, 0.06, 0.08], [0.12, 0.38, 0.10], false, "child"],
	[4, 5, 1, Hat.BEANIE, 0, 1, 1.07, 1.00, [0.07, -0.22, 0.10], [-0.12, 0.02, 0.22], [0.07, -0.22, 0.10], [-0.10, 0.03, 0.22], false, "camera"],
	[3, 7, 0, Hat.NONE, 1, 2, 0.93, 0.90, [0.15, 0.08, 0.06], [0.02, 0.36, 0.16], [0.15, 0.08, 0.06], [0.02, 0.36, 0.18], true, ""],
	[7, 6, 2, Hat.BEANIE, 3, 0, 1.01, 1.06, [0.10, -0.24, -0.02], [0.05, -0.47, 0.06], [0.18, 0.00, 0.10], [0.40, 0.08, 0.20], false, ""],
	[8, 0, 1, Hat.TRAPPER, 0, 3, 0.72, 0.98, [0.12, -0.14, 0.10], [0.02, 0.02, 0.22], [0.12, -0.14, 0.10], [0.02, 0.02, 0.24], false, "child"],
]
const TROUSERS: Array[Color] = [Color(0.17, 0.18, 0.25), Color(0.30, 0.25, 0.21), Color(0.36, 0.38, 0.42)]
const HAIR: Array[Color] = [Color(0.12, 0.09, 0.08), Color(0.36, 0.22, 0.13), Color(0.74, 0.55, 0.28), Color(0.74, 0.73, 0.72)]

static var _bodies: Array[SlopeKit] = []
static var _sheets: Array[Image] = []
static var _job := -1


## One of them, feet at the origin, looking along +Z.
static func _body(n: int) -> SlopeKit:
	var c: Array = CAST[n]
	var k := SlopeKit.new(900 + n)
	var coat := COATS[c[0]] * 1.12
	var trim := COATS[c[1]] * 1.12
	var legs := TROUSERS[c[2]] * 1.1
	var skin := SKIN[c[4]] * 1.05
	var hair := HAIR[c[5]]
	var child: bool = c[13] == "child"
	var fat: float = c[7]
	var hat: Color = trim if n % 2 else coat.lerp(trim, 0.7)
	k.tile(T.CLOTH)
	for x: float in [-1.0, 1.0]:
		var step := 0.05 * x * (1.0 if n % 2 else -1.0)
		k.tube([Vector3(0.09 * x, 0.90, 0), Vector3(0.115 * x, 0.50, 0.03 + step * 0.5), Vector3(0.125 * x, 0.10, step)], [0.098 * fat, 0.078, 0.070], 5, legs * (1.0 if x < 0 else 0.92))
		k.crate(Vector3(0.13 * x, 0.06, step + 0.05), Vector3(0.115, 0.15, 0.28), Color(0.17, 0.14, 0.13), Basis(Vector3.UP, 0.15 * x), 9.0, 2)
	# The coat hangs from the shoulders and is gathered at the waist, or not.
	var hem := 0.52 if c[12] else 0.80
	var row := []
	for r: Array in [[1.475, 0.105, 0.085, 1.05], [1.43, 0.205, 0.125, 1.05], [1.28, 0.215, 0.150, 1.0], [1.03, 0.185, 0.140, 0.86], [0.97, 0.190, 0.145, 0.94], [hem, 0.225, 0.170, 0.82]]:
		row.append([Vector3(0, r[0], 0.0), r[1] * fat, r[2] * fat, coat * (r[3] as float)])
	k.loft(row, 8, true, true)
	# Zip, pockets, a stripe across the chest on some.
	k.tile(T.CLOTH, 0.4, 0.4, 0.5, 0.5)
	k.face(Vector3(-0.012, 1.44, 0.135 * fat), Vector3(0.012, 1.44, 0.135 * fat), Vector3(0.012, hem + 0.02, 0.178 * fat), Vector3(-0.012, hem + 0.02, 0.178 * fat), coat * 0.45)
	if n % 3 == 0:
		k.tile(T.CLOTH)
		k.loft([[Vector3(0, 1.36, 0), 0.216 * fat, 0.146 * fat, trim], [Vector3(0, 1.24, 0), 0.218 * fat, 0.156 * fat, trim]], 8, false, false)
	# Arms: shoulder, elbow, hand.
	for side in 2:
		var x := -1.0 if side == 0 else 1.0
		var e: Array = c[8 + side * 2]
		var h: Array = c[9 + side * 2]
		var from := Vector3(0.195 * fat * x, 1.405, 0)
		var elbow := from + Vector3(e[0] * x, e[1], e[2])
		var hand := from + Vector3(h[0] * x, h[1], h[2])
		k.tile(T.CLOTH)
		k.tube([from - Vector3(0.05 * x, 0, 0), from + Vector3(0.02 * x, 0, 0), elbow, hand], [0.05, 0.075, 0.064, 0.050], 5, coat * (0.98 if side == 0 else 0.90))
		var way := (hand - elbow).normalized()
		k.tube([hand - way * 0.02, hand + way * 0.05, hand + way * 0.12], [0.056, 0.058, 0.026], 5, trim * 0.7)
		if side == 1:
			_extra(k, c[13], hand + way * 0.06)
	# Head, a little big on children.
	var first := k.verts.size()
	k.tile(T.CLOTH, 0.42, 0.42, 0.5, 0.5)
	k.loft([[Vector3(0, 1.80, -0.01), 0.035, 0.045, skin], [Vector3(0, 1.755, 0.0), 0.080, 0.092, skin], [Vector3(0, 1.67, 0.006), 0.092, 0.106, skin], [Vector3(0, 1.60, 0.016), 0.076, 0.096, skin * 0.96], [Vector3(0, 1.545, 0.018), 0.040, 0.066, skin * 0.88], [Vector3(0, 1.45, 0), 0.050, 0.055, skin * 0.7]], 8, true, false)
	k.face(Vector3(-0.013, 1.685, 0.112), Vector3(0.013, 1.685, 0.112), Vector3(0.018, 1.640, 0.130), Vector3(-0.018, 1.640, 0.130), skin * 1.06)
	k.face(Vector3(-0.026, 1.602, 0.116), Vector3(0.026, 1.602, 0.116), Vector3(0.022, 1.590, 0.114), Vector3(-0.022, 1.590, 0.114), Color(0.50, 0.22, 0.20))
	if n in [5, 10, 14]:            # snow goggles
		k.loft([[Vector3(0, 1.72, 0.012), 0.098, 0.112, Color(0.16, 0.14, 0.18)], [Vector3(0, 1.665, 0.016), 0.099, 0.114, Color(0.75, 0.45, 0.16)]], 8, false, false)
	else:
		for x: float in [-0.034, 0.034]:
			k.face(Vector3(x - 0.013, 1.694, 0.108), Vector3(x + 0.013, 1.694, 0.108), Vector3(x + 0.013, 1.676, 0.112), Vector3(x - 0.013, 1.676, 0.112), Color(0.10, 0.08, 0.08))
	if n in [4, 9]:                 # a beard
		k.loft([[Vector3(0, 1.625, 0.022), 0.086, 0.104, hair], [Vector3(0, 1.53, 0.045), 0.055, 0.082, hair * 0.95], [Vector3(0, 1.49, 0.055), 0.02, 0.03, hair * 0.9]], 7, false, true)
	# Hair, then whatever is over it.
	var long := n in [2, 5, 8, 13]
	k.loft([[Vector3(0, 1.825, -0.022), 0.04, 0.045, hair], [Vector3(0, 1.78, -0.024), 0.093, 0.098, hair], [Vector3(0, 1.68, -0.040), 0.104, 0.095, hair * 0.9], [Vector3(0, 1.42 if long else 1.58, -0.055), 0.098 if long else 0.07, 0.062, hair * 0.75]], 8, true, true)
	k.tile(T.CLOTH)
	match c[3]:
		Hat.BOBBLE, Hat.BEANIE:
			k.loft([[Vector3(0, 1.895, -0.012), 0.030, 0.035, hat * 1.08], [Vector3(0, 1.855, -0.008), 0.082, 0.092, hat * 1.05], [Vector3(0, 1.775, 0.0), 0.110, 0.122, hat], [Vector3(0, 1.774, 0.0), 0.120, 0.132, trim if c[3] == Hat.BOBBLE else hat * 0.85], [Vector3(0, 1.722, 0.002), 0.118, 0.130, trim if c[3] == Hat.BOBBLE else hat * 0.8]], 8, true, false)
			if c[3] == Hat.BOBBLE:
				k.loft([[Vector3(0, 1.965, -0.012), 0.018, 0.018, Color(1.0, 0.98, 0.94)], [Vector3(0, 1.930, -0.012), 0.046, 0.046, Color(1.0, 0.98, 0.94)], [Vector3(0, 1.890, -0.012), 0.022, 0.022, Color(0.8, 0.78, 0.75)]], 5, true, false)
		Hat.TRAPPER:
			var fur := Color(0.50, 0.38, 0.27)
			k.loft([[Vector3(0, 1.880, -0.01), 0.055, 0.06, hat], [Vector3(0, 1.845, -0.008), 0.106, 0.116, hat], [Vector3(0, 1.765, 0.0), 0.114, 0.126, hat * 0.9], [Vector3(0, 1.764, 0.004), 0.132, 0.144, fur * 1.25], [Vector3(0, 1.705, 0.004), 0.130, 0.142, fur]], 8, true, false)
			for x: float in [-1.0, 1.0]:
				k.crate(Vector3(0.108 * x, 1.625, -0.012), Vector3(0.036, 0.17, 0.10), fur * 1.1, Basis(Vector3.BACK, 0.10 * x), 9.0)
		Hat.HOOD:
			k.loft([[Vector3(0, 1.880, -0.035), 0.04, 0.05, coat], [Vector3(0, 1.840, -0.030), 0.104, 0.110, coat], [Vector3(0, 1.700, -0.040), 0.132, 0.110, coat * 0.92], [Vector3(0, 1.520, -0.040), 0.128, 0.105, coat * 0.8], [Vector3(0, 1.440, -0.02), 0.150, 0.125, coat * 0.8]], 8, true, false)
	if c[3] != Hat.HOOD:
		k.loft([[Vector3(0, 1.550, 0.010), 0.078, 0.092, trim * 1.05], [Vector3(0, 1.505, 0.012), 0.112, 0.118, trim], [Vector3(0, 1.440, 0.008), 0.104, 0.108, trim * 0.8]], 7, false, false)
		if n % 2 == 0:
			k.leaf(Vector3(0.02, 1.49, 0.128), Vector3(0.10, 1.48, 0.118), Vector3(0.115, 1.13, 0.175 * fat), Vector3(0.035, 1.12, 0.185 * fat), 1, 1, trim)
	if child:
		for i in range(first, k.verts.size()):
			k.verts[i] = (k.verts[i] - Vector3(0, 1.47, 0)) * 1.32 + Vector3(0, 1.47, 0)
	if c[13] == "stick":        # bent with age
		for i in k.verts.size():
			var v := k.verts[i]
			if v.y > 0.95:
				k.verts[i] = Vector3(v.x, v.y - 0.10 * (v.y - 0.95), v.z + 0.22 * (v.y - 0.95))
	for i in k.verts.size():
		k.verts[i] *= c[6] as float
		k.colors[i] = k.colors[i] * lerpf(0.72, 1.0, smoothstep(0.0, 0.9, k.verts[i].y))
	return k


static func _extra(k: SlopeKit, what: String, at: Vector3) -> void:
	match what:
		"stick":
			k.tile(T.PLANK).tube([at + Vector3(0, 0.08, 0), Vector3(at.x + 0.04, 0.0, at.z + 0.10)], [0.018, 0.014], 4, Color(0.8, 0.62, 0.45))
		"cup":
			k.tile(T.PAINT, 0.4, 0.4, 0.5, 0.5).loft([[at + Vector3(0, 0.10, 0.02), 0.042, 0.042, Color(0.9, 0.9, 0.92)], [at + Vector3(0, 0.0, 0.02), 0.034, 0.034, Color(0.7, 0.2, 0.15)]], 6)
		"camera":
			k.tile(T.TREAD).crate(at + Vector3(-0.12, 0.05, 0.02), Vector3(0.15, 0.09, 0.07), Color(0.7, 0.7, 0.75), Basis.IDENTITY, 9.0)
		"flag":
			var tip := at + Vector3(0.10, 0.55, 0.02)
			k.tile(T.PLANK).tube([at - Vector3(0.03, 0.10, 0), tip], [0.012, 0.010], 4, Color(1.0, 0.85, 0.65))
			k.tile(T.CLOTH).leaf(tip, tip + Vector3(0.34, -0.03, 0.06), tip + Vector3(0.30, -0.25, 0.02), tip - Vector3(0.04, 0.24, 0), 2, 1, Color(0.95, 0.42, 0.10))


## Builds them and takes their pictures on other threads.
static func prepare() -> void:
	if _job != -1 or _bodies.size():
		return
	_bodies.resize(COUNT)
	_sheets.resize(COUNT)
	SlopeKit._ball()
	var sheet := (Textures.get_tex("kit") as ImageTexture).get_image()
	sheet.clear_mipmaps()
	var data := sheet.get_data()
	_job = WorkerThreadPool.add_group_task(func(n: int) -> void:
		_bodies[n] = _body(n)
		_sheets[n] = Portrait.take(_bodies[n], data, 128, CARD, PX, FOOT, Rect2(), 0.38, Color(0.2, 0.2, 0.24)), COUNT, -1, true)


static func _finish() -> void:
	if _job == -1:
		return
	WorkerThreadPool.wait_for_group_task_completion(_job)
	_job = -1
	for half in 2:
		var img := Image.create(CARD.x * 4, CARD.y * 2, false, Image.FORMAT_RGBA8)
		for i in 8:
			img.blit_rect(_sheets[half * 8 + i], Rect2i(Vector2i.ZERO, CARD), Vector2i(i % 4 * CARD.x, i / 4 * CARD.y))
		Textures.adopt("crowd%d" % half, img)


## Puts person `n` at `xf`. Close to the rope they are bodies, unless `card`.
static func stand(view: CourseView, xf: Transform3D, n: int, scale: float, card: bool) -> void:
	prepare()
	_finish()
	var p := Prop.new(view, xf, n)
	p.tier = "people"
	p.fine_drift = true
	p.soil = 0.3
	p.damp = 0.2
	if not card:
		p.fine.append(_bodies[n], Transform3D(Basis.from_scale(Vector3.ONE * scale), Vector3(0, -0.05, 0)))
	p.mound(0, 0, 0.20, 0.05, 0.35, 6, 0.9, 0.55)
	p.done()
	var kit := view.stock("crowd%d%s" % [n / 8, "" if card else "_far"], xf.origin)
	kit.uv_rect = Rect2((n % 4) / 4.0, (n % 8 / 4) / 2.0, 0.25, 0.5)
	var w := CARD.x / PX * 0.5 * scale
	var top := FOOT / PX * scale - 0.05
	var low := (FOOT - CARD.y) / PX * scale - 0.05
	kit.face(xf * Vector3(-w, top, 0), xf * Vector3(w, top, 0), xf * Vector3(w, low, 0), xf * Vector3(-w, low, 0), p.tone)
