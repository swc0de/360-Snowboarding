class_name Textures
extends RefCounted
## Paints every texture in code, 32 to 64 pixels a side.

static var _cache := {}


static func get_tex(name: String) -> ImageTexture:
	if not _cache.has(name):
		var img: Image
		match name:
			"packed": img = _packed()
			"powder": img = _powder()
			"ice": img = _ice()
			"puff": img = _puff()
			"clouds": img = _clouds()
			"bark": img = _bark()
			_: push_error("No texture named " + name)
		img.generate_mipmaps()
		_cache[name] = ImageTexture.create_from_image(img)
	return _cache[name]


## Value noise that tiles over `period` cells.
static func tile_noise(x: float, y: float, px: int, py: int, seed_value: int) -> float:
	var ix := floori(x)
	var iy := floori(y)
	var fx := x - ix
	var fy := y - iy
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	var a := _hash(posmod(ix, px), posmod(iy, py), seed_value)
	var b := _hash(posmod(ix + 1, px), posmod(iy, py), seed_value)
	var c := _hash(posmod(ix, px), posmod(iy + 1, py), seed_value)
	var d := _hash(posmod(ix + 1, px), posmod(iy + 1, py), seed_value)
	return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fy)


static func _hash(x: int, y: int, s: int) -> float:
	var h := (x * 374761393 + y * 668265263 + s * 1274126177) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1103515245) & 0x7fffffff
	return float((h ^ (h >> 16)) & 0xffff) / 65535.0


static func _new(w: int, h: int) -> Image:
	return Image.create(w, h, false, Image.FORMAT_RGB8)


## Groomed corduroy: ridges running down the piste, scuffed by noise.
static func _packed() -> Image:
	var img := _new(64, 64)
	for y in 64:
		for x in 64:
			var ridge := 0.5 + 0.5 * sin(x / 64.0 * TAU * 8.0)
			var scuff := tile_noise(x / 8.0, y / 16.0, 8, 4, 3) * 0.6 + tile_noise(x / 2.0, y / 4.0, 32, 16, 4) * 0.4
			var v := 0.90 + 0.10 * lerpf(ridge, scuff, 0.45) - 0.05 * smoothstep(0.62, 0.85, scuff)
			img.set_pixel(x, y, Color(v * 0.975, v * 0.99, v))
	return img


## Untouched powder: soft lumps and the odd bright crystal.
static func _powder() -> Image:
	var img := _new(64, 64)
	for y in 64:
		for x in 64:
			var n := tile_noise(x / 16.0, y / 16.0, 4, 4, 11) * 0.55 + tile_noise(x / 6.4, y / 6.4, 10, 10, 12) * 0.3
			n += tile_noise(x / 2.0, y / 2.0, 32, 32, 13) * 0.15
			var v := 0.90 + 0.13 * n
			if _hash(x, y, 14) > 0.987:
				v = 1.0
			img.set_pixel(x, y, Color(v * 0.985, v * 0.993, v))
	return img


## Polished ice: cold blue, long scratches, pale fracture lines.
static func _ice() -> Image:
	var img := _new(64, 64)
	for y in 64:
		for x in 64:
			var body := tile_noise(x / 16.0, y / 21.4, 4, 3, 21)
			var scratch := tile_noise(x / 1.4, y / 32.0, 46, 2, 22)
			var crack := absf(tile_noise(x / 12.8, y / 12.8, 5, 5, 23) - 0.5)
			var c := Color(0.52, 0.76, 0.92).lerp(Color(0.72, 0.90, 0.99), body)
			c = c.lerp(Color(0.92, 0.98, 1.0), smoothstep(0.72, 0.95, scratch) * 0.6)
			c = c.lerp(Color(0.95, 0.99, 1.0), (1.0 - smoothstep(0.0, 0.025, crack)) * 0.7)
			img.set_pixel(x, y, c)
	return img


static func _puff() -> Image:
	var img := _new(32, 32)
	for y in 32:
		for x in 32:
			var d := Vector2(x - 15.5, y - 15.5).length() / 15.5
			var n := tile_noise(x / 5.0, y / 5.0, 64, 64, 31)
			var v := clampf(1.0 - smoothstep(0.15, 1.0, d + (n - 0.5) * 0.22), 0.0, 1.0)
			img.set_pixel(x, y, Color(v, v, v))
	return img


## Streaky brushwork: noise stretched sideways, with ragged ends.
static func _clouds() -> Image:
	var img := _new(64, 64)
	for y in 64:
		for x in 64:
			var warp := tile_noise(x / 16.0, y / 16.0, 4, 4, 40) * 5.0
			var v := tile_noise(x / 16.0, (y + warp) / 6.4, 4, 10, 41) * 0.6
			v += tile_noise(x / 6.4, (y + warp) / 3.2, 10, 20, 42) * 0.28
			v += tile_noise(x / 3.2, y / 1.6, 20, 40, 43) * 0.12
			img.set_pixel(x, y, Color(v, v, v))
	return img


static func _bark() -> Image:
	var img := _new(32, 32)
	for y in 32:
		for x in 32:
			var v := 0.75 + 0.25 * tile_noise(x / 2.0, y / 8.0, 16, 4, 51)
			img.set_pixel(x, y, Color(v, v, v))
	return img
