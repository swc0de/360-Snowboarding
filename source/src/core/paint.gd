class_name Paint
extends RefCounted
## A tiny pixel-art canvas for painting textures in code. X wraps, because most
## textures go round a limb, a body or the horizon.

var w: int
var h: int
var img: Image
var _seed := 1


func _init(width: int, height: int, base := Color.WHITE, seed_value := 1) -> void:
	w = width
	h = height
	_seed = seed_value
	img = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(base)


func dot(x: int, y: int, c: Color, a := 1.0) -> void:
	if y < 0 or y >= h:
		return
	x = posmod(x, w)
	img.set_pixel(x, y, img.get_pixel(x, y).lerp(c, a) if a < 1.0 else c)


func rect(x: int, y: int, rw: int, rh: int, c: Color, a := 1.0) -> void:
	for j in rh:
		for i in rw:
			dot(x + i, y + j, c, a)


func line(a: Vector2, b: Vector2, c: Color, alpha := 1.0, thick := 1) -> void:
	var n := maxi(int(maxf(absf(b.x - a.x), absf(b.y - a.y))), 1)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		for t in thick:
			dot(roundi(p.x), roundi(p.y) + t, c, alpha)


## Multiplies a block by light and dark blotches: worn cloth, wood, rock.
func grime(x: int, y: int, rw: int, rh: int, size: Vector2, amount: float) -> void:
	for j in rh:
		for i in rw:
			var n := Textures.tile_noise(i / size.x, j / size.y, maxi(int(rw / size.x), 1), 64, _seed) - 0.5
			n += (Textures.tile_noise(i / size.x * 2.0, j / size.y * 2.0, maxi(int(rw / size.x * 2.0), 1), 64, _seed + 7) - 0.5) * 0.6
			_scale(x + i, y + j, 1.0 + n * amount)


## Diagonal cloth creases, dark with a lit edge.
func folds(x: int, y: int, rw: int, rh: int, count: int, amount: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed * 31 + x + y * 7
	for n in count:
		var p := Vector2(rng.randi_range(0, rw - 1), rng.randi_range(1, rh - 2))
		var run := rng.randi_range(rw / 8, rw / 3)
		var tilt := rng.randf_range(-0.5, 0.5)
		for i in run:
			var fade := sin(PI * i / run) * amount
			var yy := int(p.y + i * tilt)
			if yy >= 0 and yy < rh - 1:
				_scale(x + (int(p.x) + i) % rw, y + yy, 1.0 - fade)
				_scale(x + (int(p.x) + i) % rw, y + yy + 1, 1.0 + fade * 0.6)


## Darkens towards the bottom and at the two sides away from the light.
func round_off(x: int, y: int, rw: int, rh: int, down: float) -> void:
	for j in rh:
		for i in rw:
			_scale(x + i, y + j, 1.0 + 0.05 - down * j / rh)


func _scale(x: int, y: int, f: float) -> void:
	if y < 0 or y >= h:
		return
	x = posmod(x, w)
	var c := img.get_pixel(x, y)
	img.set_pixel(x, y, Color(minf(c.r * f, 1.0), minf(c.g * f, 1.0), minf(c.b * f, 1.0), c.a))


func texture() -> ImageTexture:
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
