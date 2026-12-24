class_name Trees
extends RefCounted
## The forest, at three distances. Near by, trees have a trunk and drooping
## boughs. Further off each is three crossed cards, and the solid treeline is
## cards with a whole stand on each. The cards show pictures of the near trees,
## taken from the very same meshes, and the shaders dissolve one into the other
## tree by tree, so the change is hard to catch.

enum Kind { FULL, THIN, YOUNG, BENT, SNAG }

const PX := 15.5                 ## Pixels to a metre in a tree's picture.
const PIC := Vector2i(96, 128)
const FOOT := 124                ## The row of the picture that lies on the snow.
const STAND := Vector2i(128, 88)
const STAND_WIDE := 13.0
const STAND_TALL := 8.94
## Who stands at -4, 0 and 4 m on each kind of stand, and how big: the same trees near and far.
const STANDS := [
	[[Kind.FULL, 1.02], [Kind.THIN, 1.06], [Kind.FULL, 0.90]],
	[[Kind.THIN, 0.98], [Kind.FULL, 1.10], [Kind.BENT, 1.04]],
	[[Kind.FULL, 0.94], [Kind.FULL, 1.08], [Kind.THIN, 1.08]],
]

const NEAR := 46.0               ## Metres at which a lone tree turns into cards.
const NEAR_STAND := 37.0         ## And a stand.
const YARD := 24.0

static var _meshes: Array[SlopeKit] = []
static var _pics: Array[Image] = []
static var _built: Array[ArrayMesh] = []
static var _lone: Texture2DArray
static var _stands: Texture2DArray
static var _job := -1


# --- Shapes ------------------------------------------------------------------

## Parts of the "boughs" sheet.
const LIMB_A := Rect2(0.0, 0.0, 0.5, 0.5)
const LIMB_B := Rect2(0.5, 0.0, 0.5, 0.5)
const BARK := Rect2(0.01, 0.51, 0.48, 0.23)
const SNOW := Rect2(0.02, 0.77, 0.21, 0.21)
const TWIGS := Rect2(0.5, 0.5, 0.5, 0.5)


## One drooping bough: a leaf folded along its middle.
static func _bough(k: SlopeKit, root: Vector3, out: Vector3, long: float, wide: float, droop: float, col: Color) -> void:
	k.uv_rect = LIMB_A if k.rng.randf() < 0.55 else LIMB_B
	var side := out.cross(Vector3.UP).normalized() * wide * 0.5
	var mid := root + out * long * 0.52 + Vector3.DOWN * long * droop * 0.40
	var tip := root + out * long + Vector3.DOWN * long * droop + Vector3.UP * long * 0.05
	var sag := Vector3.DOWN * wide * 0.17
	var n := verts_of(k, [root, mid - side + sag, mid, mid + side + sag, tip],
		[col * 0.50, col * 0.92, col * 0.86, col * 0.92, col * 1.06],
		[Vector2(0.5, 0.99), Vector2(0.01, 0.45), Vector2(0.5, 0.45), Vector2(0.99, 0.45), Vector2(0.5, 0.01)])
	k.tri(n, n + 1, n + 2)
	k.tri(n, n + 2, n + 3)
	k.tri(n + 1, n + 4, n + 2)
	k.tri(n + 2, n + 4, n + 3)


static func verts_of(k: SlopeKit, pts: Array, cols: Array, uv: Array) -> int:
	var first := k.verts.size()
	for i in pts.size():
		k.vert(pts[i], cols[i], uv[i])
	return first


## The middle of the trunk at a height, for trees the wind has bent.
static func _lean(kind: int, t: float) -> Vector3:
	return Vector3(1.35, 0, 0.3) * t * t if kind == Kind.BENT else Vector3.ZERO


static func _shape(kind: int) -> SlopeKit:
	var k := SlopeKit.new(400 + kind * 17)
	var rng := k.rng
	var tall: float = [7.0, 7.7, 3.7, 6.5, 5.6][kind]
	var reach: float = [2.45, 1.62, 1.40, 2.1, 1.1][kind]
	var tiers: int = [8, 9, 6, 7, 5][kind]
	var base: float = [0.75, 0.85, 0.28, 1.1, 1.3][kind]
	# Trunk, flaring where it enters the snow.
	k.uv_rect = BARK
	var r: float = [0.20, 0.17, 0.09, 0.19, 0.21][kind]
	var pts := []
	var radii := []
	var tints := []
	for t: float in ([-0.09, 0.02, 0.22, 0.62, 1.0] if kind == Kind.SNAG else [-0.09, 0.03, 0.30, 0.96]):
		pts.append(Vector3.UP * tall * t + _lean(kind, maxf(t, 0.0)))
		radii.append(r * (1.45 if t < 0.0 else lerpf(1.0, 0.45 if kind == Kind.SNAG else 0.12, t)))
		tints.append(SlopeKit.grey(0.62 if t < 0.1 else (1.35 if kind == Kind.SNAG else 0.8)))
	k.tube(pts, radii, 5, Color.WHITE, -1, 0.0, tints)
	if kind == Kind.SNAG:
		_snag(k, tall)
	else:
		for i in tiers:
			var t := float(i) / tiers
			var y := lerpf(base, tall * 0.90, pow(t, 0.90))
			var span := reach * pow(1.0 - t * 0.80, 0.85) * rng.randf_range(0.88, 1.12)
			var n := 7 if i < 2 else (6 if i < tiers - 3 else (5 if i < tiers - 1 else 4))
			var turn := rng.randf() * TAU
			for j in n:
				var az := turn + TAU * (j + rng.randf_range(-0.22, 0.22)) / n
				var out := Vector3(cos(az), 0, sin(az))
				var long := span * rng.randf_range(0.74, 1.20)
				if kind == Kind.BENT:       # stripped on the side the wind comes from
					long *= 1.0 + 0.38 * out.x
				var at := Vector3.UP * (y + rng.randf_range(-0.16, 0.16)) + _lean(kind, y / tall)
				_bough(k, at, out, long, long * rng.randf_range(0.72, 0.95) + 0.12, rng.randf_range(0.50, 0.74) + 0.10 * (1.0 - t) + (0.25 if kind == Kind.THIN else 0.0), SlopeKit.grey(lerpf(0.72, 1.12, t) * rng.randf_range(0.88, 1.1)))
		# The leader: two crossed slips of green at the very top.
		k.uv_rect = LIMB_B
		var top := Vector3.UP * tall * 0.86 + _lean(kind, 0.86)
		var end := Vector3.UP * tall * 1.02 + _lean(kind, 1.02)
		for a: float in [0.3, 1.9]:
			var w := Vector3(cos(a), 0, sin(a)) * tall * 0.022
			var q := verts_of(k, [end, top + w, top - w], [Color.WHITE, SlopeKit.grey(0.85), SlopeKit.grey(0.85)], [Vector2(0.5, 0.02), Vector2(0.85, 0.7), Vector2(0.15, 0.7)])
			k.tri(q, q + 1, q + 2)
	# The snow it stands in, heaped a little. It reaches far enough down to meet any slope.
	k.uv_rect = SNOW
	var foot: float = [1.0, 0.8, 0.7, 0.95, 0.8][kind]
	var hub := k.vert(Vector3(0, 0.34, 0), Color(0.62, 0.66, 0.74), Vector2(0.5, 0.5))
	for i in 9:
		var a := TAU * (i % 8) / 8.0
		var d := Vector3(cos(a), 0, sin(a))
		k.vert(d * foot * 0.62 + Vector3.UP * 0.20, Color(0.90, 0.92, 0.96), Vector2(0.5 + 0.3 * cos(a), 0.5 + 0.3 * sin(a)))
		k.vert(d * foot * 1.45 + Vector3.DOWN * 0.62, Color.WHITE, Vector2(0.5 + 0.5 * cos(a), 0.5 + 0.5 * sin(a)))
	for i in 8:
		var a := hub + 1 + i * 2
		k.tri(hub, a, a + 2)
		k.tri(a, a + 1, a + 3)
		k.tri(a, a + 3, a + 2)
	return k


## A dead one: grey, barkless, its top gone and a few broken limbs left.
static func _snag(k: SlopeKit, tall: float) -> void:
	var rng := k.rng
	for i in 9:
		var y := lerpf(1.1, tall * 0.93, i / 8.0)
		var az := i * 2.4 + rng.randf_range(-0.4, 0.4)
		var out := Vector3(cos(az), rng.randf_range(-0.25, 0.30), sin(az)).normalized()
		var long := rng.randf_range(0.35, 1.25) * (1.15 - 0.6 * i / 8.0)
		var root := Vector3.UP * y
		k.uv_rect = BARK
		k.tube([root, root + out * long], [0.055, 0.018], 3, SlopeKit.grey(1.3))
		if i % 2 == 0 and long > 0.5:
			k.uv_rect = TWIGS
			var up := Vector3.UP * long * 0.45
			var q := verts_of(k, [root + out * long * 0.15 - up, root + out * long * 0.15 + up, root + out * long * 1.5 + up, root + out * long * 1.5 - up],
				[Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE], [Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)])
			k.tri(q, q + 1, q + 2)
			k.tri(q, q + 2, q + 3)
	# Splintered where it snapped.
	k.uv_rect = BARK
	for i in 3:
		var a := i * 2.1
		k.tube([Vector3(cos(a) * 0.06, tall * 0.97, sin(a) * 0.06), Vector3(cos(a) * 0.10, tall + rng.randf_range(0.15, 0.5), sin(a) * 0.10)], [0.05, 0.008], 3, SlopeKit.grey(1.6))


# --- Pictures ----------------------------------------------------------------

## Paints and photographs all of it on other threads. Safe to call twice.
static func prepare() -> void:
	if _job != -1 or _lone:
		return
	SlopeKit._ball()
	for kind in Kind.size():
		_meshes.append(_shape(kind))
		_pics.append(null)
	var sheet := SlopePaint.boughs()
	var small := sheet.duplicate() as Image
	small.resize(64, 64, Image.INTERPOLATE_BILINEAR)
	Textures.adopt("boughs", sheet)
	var data := small.get_data()
	_job = WorkerThreadPool.add_group_task(func(kind: int) -> void: _pics[kind] = Portrait.take(_meshes[kind], data, 64, PIC, PX, FOOT, SNOW), Kind.size(), -1, true)


static func _finish() -> void:
	if _job == -1:
		return
	WorkerThreadPool.wait_for_group_task_completion(_job)
	_job = -1
	for m in _meshes:
		_built.append(m.build(true))
	var stands: Array[Image] = []
	for i in STANDS.size():
		stands.append(_stand(i))
	for list: Array in [_pics, stands]:
		for img: Image in list:
			img.generate_mipmaps()
	_lone = Texture2DArray.new()
	_lone.create_from_images(_pics)
	_stands = Texture2DArray.new()
	_stands.create_from_images(stands)


## A stand of trees on one card: the three that are really there, and darker
## ones behind them to close the gaps, their feet higher up the bank so that the
## stand does not end in a straight line.
static func _stand(which: int) -> Image:
	var img := Image.create(STAND.x, STAND.y, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.10, 0.13, 0.13, 0.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 90 + which
	var px := STAND.x / STAND_WIDE
	var put := func(kind: int, x: float, big: float, dark: float, flip: bool, back := 0.0) -> void:
		var one := _pics[kind].duplicate() as Image
		one.clear_mipmaps()
		if dark > 0.0:
			one.adjust_bcs(1.0 - dark, 0.92, 0.8)
		if flip:
			one.flip_x()
		var size := Vector2i(roundi(PIC.x * big * px / PX), roundi(PIC.y * big * px / PX))
		one.resize(size.x, size.y, Image.INTERPOLATE_TRILINEAR)
		img.blend_rect(one, Rect2i(Vector2i.ZERO, size), Vector2i(roundi((x + STAND_WIDE * 0.5) * px - size.x * 0.5), roundi(STAND.y - 1 - back * px - size.y * FOOT / float(PIC.y))))
	for i in 7:
		var big := rng.randf_range(0.76, 1.0)
		var room := STAND_WIDE * 0.5 - 1.55 * big
		put.call(Kind.THIN if i % 3 else Kind.FULL, clampf(-5.2 + i * 1.73 + rng.randf_range(-0.5, 0.5), -room, room), big, 0.46, i % 2 == 0, [1.3, 0.8, 1.5, 0.9, 1.2, 0.7, 1.4][i])
	for i in 4:
		put.call(Kind.FULL if i in [1, 2] else Kind.YOUNG, -4.9 + i * 3.27 + rng.randf_range(-0.5, 0.5), rng.randf_range(0.60, 0.78), 0.24, i % 2 == 1, [0.5, 0.9, 0.4, 0.8][i])
	for i in 3:
		put.call(STANDS[which][i][0], -4.0 + i * 4.0, STANDS[which][i][1], 0.0, false)
	return img


static func pictures() -> Array[Image]:
	return _pics


# --- Planting ----------------------------------------------------------------

static func _material(name: String, near: float, tex: Texture) -> ShaderMaterial:
	var m := Materials.shader(name)
	m.set_shader_parameter("tex", tex)
	m.set_shader_parameter("near", near)
	return m


static func _dice(p: Vector3) -> float:
	return Textures._hash(roundi(p.x * 8.0), roundi(p.z * 8.0), 611)


## Puts up a MultiMesh for each square and kind. `rows` holds [transform, colour, custom, kind].
static func _group(view: CourseView, rows: Array, yard: float, meshes: Array, mat: Material, reach: float) -> void:
	var bins := {}
	for r: Array in rows:
		var o: Vector3 = r[0].origin
		var key := Vector3i(floori(o.x / yard), floori(o.z / yard), r[3])
		if not bins.has(key):
			bins[key] = []
		bins[key].append(r)
	for key: Vector3i in bins:
		var list: Array = bins[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = meshes[key.z]
		mm.instance_count = list.size()
		var box := AABB(list[0][0].origin, Vector3.ZERO)
		for i in list.size():
			mm.set_instance_transform(i, list[i][0])
			mm.set_instance_color(i, list[i][1])
			mm.set_instance_custom_data(i, list[i][2])
			box = box.expand(list[i][0].origin)
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = mat
		node.visibility_range_end = reach + box.size.length() * 0.5 + (6.0 if reach < 100.0 else 0.0)
		view.add_child(node)


## Three crossed cards.
static func _cards() -> ArrayMesh:
	var k := MeshKit.new()
	var half := PIC.x / PX * 0.5
	var top := FOOT / PX
	var low := (FOOT - PIC.y) / PX
	for i in 3:
		var d := Vector3(cos(PI * i / 3.0), 0, sin(PI * i / 3.0)) * half
		k.face(-d + Vector3.UP * top, d + Vector3.UP * top, d + Vector3.UP * low, -d + Vector3.UP * low, Color.WHITE)
	return k.build()


static func _stand_card() -> ArrayMesh:
	var k := MeshKit.new()
	var x := STAND_WIDE * 0.5
	k.face(Vector3(-x, STAND_TALL, 0), Vector3(x, STAND_TALL, 0), Vector3(x, 0, 0), Vector3(-x, 0, 0), Color.WHITE)
	return k.build()


## What to multiply a tree's own tint by, for the snow round its foot.
static func _snow(view: CourseView, at: Vector3, tint: Color) -> float:
	return view.light_at(at.x, at.z, Vector3.UP).get_luminance() / maxf(tint.get_luminance(), 0.05)


## Which kind of tree stands here. Most are spruces; the odd one is young, bent or dead.
static func _kind(at: Vector3, thin: bool) -> int:
	var d := _dice(at)
	if d < 0.13:
		return Kind.YOUNG
	if d < 0.21:
		return Kind.BENT
	if d < 0.26:
		return Kind.SNAG
	return Kind.THIN if thin else Kind.FULL


## `lone` holds [transform, thin?, shade], `stands` holds [transform, shade, close enough to be ridden up to?].
static func plant(view: CourseView, lone: Array, stands: Array) -> void:
	prepare()
	_finish()
	var near := []
	var near_stand := []
	var cards := []
	var walls := []
	for t: Array in lone:
		var xf: Transform3D = t[0]
		var kind := _kind(xf.origin, t[1])
		if kind == Kind.BENT:          # they all lean the same way
			var s := xf.basis.get_scale()
			xf.basis = Basis(Vector3.UP, view.wind_turn() + _dice(xf.origin * 1.7) * 0.5).scaled(s)
		var c := view.tree_light(xf.origin, t[2])
		near.append([xf, c, Color(0, 0, _snow(view, xf.origin, c)), kind])
		cards.append([xf, c, Color(kind, 0, 0), 0])
	for t: Array in stands:
		var xf: Transform3D = t[0]
		var which := int(_dice(xf.origin) * 2.999)
		var c := view.tree_light(xf.origin, t[1])
		# The card is sheared, not turned, so that its foot follows the hill and the trees stay upright.
		var l := xf * Vector3(-4.5, 0, 0)
		var r := xf * Vector3(4.5, 0, 0)
		var hl := view.field.height(l.x, l.z)
		var hr := view.field.height(r.x, r.z)
		var skew := xf
		skew.basis.x.y = (hr - hl) / 9.0
		skew.origin.y = minf(xf.origin.y + 0.3, (hl + hr) * 0.5 - 0.35)
		walls.append([skew, c, Color(which, 0, 0), 0])
		if not t[2]:
			continue
		var tall := xf.basis.y.length()
		for i in 3:
			var one: Array = STANDS[which][i]
			var at := xf * Vector3(i * 4.0 - 4.0, 0, 0)
			at.y = view.field.height(at.x, at.z) - 0.2
			# Not turned: their pictures show them from the front.
			var b := Basis(xf.basis.x, xf.basis.y, xf.basis.z).orthonormalized().scaled_local(Vector3(one[1], one[1] * tall, one[1]))
			near_stand.append([Transform3D(b, at), c, Color(xf.origin.x - at.x, xf.origin.z - at.z, _snow(view, at, c)), one[0]])
	var sheet := Textures.get_tex("boughs")
	_group(view, near, YARD, _built, _material("tree", NEAR, sheet), NEAR)
	_group(view, near_stand, YARD, _built, _material("tree", NEAR_STAND, sheet), NEAR_STAND + 6.0)
	var far: float = view.course.look.fog_far + 90.0
	_group(view, cards, 96.0, [_cards()], _material("treecard", NEAR, _lone), far)
	var wall := _material("treecard", NEAR_STAND, _stands)
	wall.set_shader_parameter("flat_card", true)
	_group(view, walls, 96.0, [_stand_card()], wall, far)
