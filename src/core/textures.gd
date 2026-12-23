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
			"pine": img = _pine(0)
			"pine_thin": img = _pine(1)
			"rock": img = _rock()
			"logs": img = _logs()
			"roof": img = _roof()
			"ramp": img = _ramp()
			"stripes": img = _stripes()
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


## Groomed corduroy: broad ridges, scuffs and dents. Texels are 15 cm wide.
static func _packed() -> Image:
	var img := _new(32, 64)
	for y in 64:
		for x in 32:
			var ridge := 1.0 if x % 4 < 2 else 0.0
			var scuff := tile_noise(x / 6.4, y / 8.0, 5, 8, 3) * 0.6 + tile_noise(x / 2.0, y / 2.0, 16, 32, 4) * 0.4
			var v := 0.78 + 0.13 * ridge * (1.0 - smoothstep(0.50, 0.72, scuff)) + 0.16 * scuff
			if _hash(x, y, 5) > 0.97:
				v += 0.10
			img.set_pixel(x, y, Color(v * 0.95, v * 0.985, v * 1.04))
	return img


## Untouched powder: soft lumps, blue hollows and the odd bright crystal.
static func _powder() -> Image:
	var img := _new(32, 32)
	for y in 32:
		for x in 32:
			var n := tile_noise(x / 8.0, y / 8.0, 4, 4, 11) * 0.6 + tile_noise(x / 3.2, y / 3.2, 10, 10, 12) * 0.4
			var c := Color(0.72, 0.81, 0.97).lerp(Color(1.0, 1.0, 1.0), smoothstep(0.25, 0.70, n))
			if _hash(x, y, 14) > 0.975:
				c = Color.WHITE
			img.set_pixel(x, y, c)
	return img


## Polished ice: cold blue, long scratches, pale fracture lines.
static func _ice() -> Image:
	var img := _new(32, 32)
	for y in 32:
		for x in 32:
			var body := tile_noise(x / 8.0, y / 10.7, 4, 3, 21)
			var scratch := tile_noise(x / 1.4, y / 16.0, 23, 2, 22)
			var crack := absf(tile_noise(x / 6.4, y / 6.4, 5, 5, 23) - 0.5)
			var c := Color(0.42, 0.70, 0.92).lerp(Color(0.72, 0.92, 1.0), body)
			c = c.lerp(Color(0.94, 0.99, 1.0), smoothstep(0.70, 0.95, scratch) * 0.6)
			c = c.lerp(Color(0.97, 1.0, 1.0), (1.0 - smoothstep(0.0, 0.05, crack)) * 0.75)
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


## Snow-laden conifer card. Ragged tiers of drooping branches.
static func _pine(kind: int) -> Image:
	var p := Paint.new(64, 64, Color(0.10, 0.20, 0.22, 0.0), 60 + kind)
	var tier := 9.0 if kind == 0 else 7.0
	var spread := 27.0 if kind == 0 else 17.0
	p.rect(30, 52, 4, 12, Color(0.30, 0.20, 0.16))
	p.rect(30, 52, 1, 12, Color(0.45, 0.32, 0.25))
	for y in range(1, 58):
		var phase := fmod(y, tier) / tier
		var grow := pow(y / 57.0, 0.85)
		var half := spread * grow * (0.55 + 0.45 * phase) + 0.8
		for x in range(-31, 32):
			# Tips droop, so the edge of each tier is a row of points.
			var edge := half + (_hash(x + 40, int(y / 2.0), 61 + kind) - 0.5) * 5.0 * grow
			if absf(x) > edge:
				continue
			var n := _hash(x + 40, y, 62 + kind)
			var deep := phase * 0.55 + n * 0.45
			var c := Color(0.07, 0.17, 0.20).lerp(Color(0.20, 0.42, 0.34), deep)
			var load := 1.0 - smoothstep(0.30, 0.62, phase + (n - 0.5) * 0.5 + absf(x) / 90.0)
			if load > 0.45:
				c = Color(0.72, 0.82, 0.96).lerp(Color(1.0, 1.0, 1.0), clampf(1.2 - phase * 2.0 - (0.25 if x > 3 else 0.0), 0.0, 1.0))
			c = c.darkened(0.22) if x > 5 else c
			p.dot(32 + x, y, c)
	return p.img


static func _rock() -> Image:
	var img := _new(32, 32)
	for y in 32:
		for x in 32:
			var n := tile_noise(x / 5.3, y / 4.0, 6, 8, 71) * 0.6 + tile_noise(x / 2.0, y / 2.0, 16, 16, 72) * 0.4
			var c := Color(0.26, 0.27, 0.36).lerp(Color(0.60, 0.58, 0.64), n)
			var strata := tile_noise(x / 16.0, y / 2.0, 2, 16, 73)
			c = c.darkened(0.30 * smoothstep(0.6, 0.8, strata))
			if y < 9 + int(5.0 * tile_noise(x / 4.0, 3.0, 8, 8, 74)):
				c = Color(0.93, 0.96, 1.0).darkened(0.08 * n)
			img.set_pixel(x, y, c)
	return img


## Log wall with a lit window.
static func _logs() -> Image:
	var p := Paint.new(32, 32, Color(0.50, 0.31, 0.20), 75)
	for y in 32:
		var k := y % 5
		p.rect(0, y, 32, 1, [Color(0.62, 0.41, 0.27), Color(0.55, 0.35, 0.23), Color(0.48, 0.29, 0.19), Color(0.38, 0.22, 0.15), Color(0.18, 0.10, 0.09)][k])
	p.grime(0, 0, 32, 32, Vector2(6, 1), 0.35)
	p.rect(10, 10, 12, 11, Color(0.22, 0.13, 0.11))
	p.rect(11, 11, 10, 9, Color(1.0, 0.80, 0.38))
	p.rect(11, 11, 10, 3, Color(1.0, 0.93, 0.62))
	p.rect(15, 11, 1, 9, Color(0.30, 0.17, 0.12))
	p.rect(11, 15, 10, 1, Color(0.30, 0.17, 0.12))
	p.rect(9, 21, 14, 2, Color(0.96, 0.98, 1.0))
	return p.img


static func _roof() -> Image:
	var p := Paint.new(32, 32, Color(0.96, 0.98, 1.0), 76)
	p.grime(0, 0, 32, 32, Vector2(5, 5), 0.14)
	return p.img


## Ramp face: blue dye edges and chevrons pointing at the lip (top of the image).
static func _ramp() -> Image:
	var p := Paint.new(32, 64, Color(0.95, 0.97, 1.0), 77)
	var dye := Color(0.12, 0.36, 0.92)
	for c in 3:
		for x in 32:
			var y := 12 + c * 17 + int(absf(x - 15.5) * 0.55)
			p.rect(x, y, 1, 4, dye, 0.55)
	p.rect(0, 0, 3, 64, dye, 0.85)
	p.rect(29, 0, 3, 64, dye, 0.85)
	p.rect(0, 0, 32, 5, dye)
	p.grime(0, 0, 32, 64, Vector2(4, 4), 0.22)
	return p.img


## Yellow and black safety stripes.
static func _stripes() -> Image:
	var p := Paint.new(16, 16, Color(1.0, 0.78, 0.08), 78)
	for y in 16:
		for x in 16:
			if posmod(x + y, 16) < 8:
				p.dot(x, y, Color(0.12, 0.12, 0.20))
	p.grime(0, 0, 16, 16, Vector2(4, 4), 0.25)
	return p.img


## A sign: flat colours, a slash, and bitmap lettering. 64 or 128 x 32.
static func sign_tex(text: String, base: Color, slash: Color, ramp: Array[Color], wide := 128) -> ImageTexture:
	var p := Paint.new(wide, 32, base, 80 + text.length())
	for y in 32:
		p.rect(wide - 34 - y / 2, y, 14, 1, slash)
		p.rect(6 + (32 - y) / 2, y, 6, 1, slash)
	var word := BitFont.image(text, BitFont.LARGE if wide > 64 else BitFont.MED, ramp)
	p.img.blend_rect(word, Rect2i(Vector2i.ZERO, word.get_size()), Vector2i((wide - word.get_width()) / 2 + 2, (32 - word.get_height()) / 2 + 1))
	p.rect(0, 0, wide, 2, Color(0.95, 0.96, 1.0))
	p.rect(0, 30, wide, 2, Color(0.10, 0.10, 0.22))
	p.grime(0, 0, wide, 32, Vector2(8, 8), 0.16)
	return p.texture()


## Two ranges of peaks painted into one strip: rock and snow lit from one side,
## forest at their feet, haze below. Covers half the horizon, then repeats.
static func mountains(look: Dictionary) -> ImageTexture:
	const W := 512
	const H := 96
	var haze: Color = look.fog_color
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(look.ridge_far, 0.0))
	for layer in 2:
		var col: Color = look.ridge_far if layer == 0 else look.ridge_near
		var sd := 90 + layer * 10
		var tops := PackedFloat32Array()
		for x in W:
			var big := 1.0 - absf(tile_noise(x / 64.0, 0.5, 8, 4, sd) * 2.0 - 1.0)
			var mid := 1.0 - absf(tile_noise(x / 25.6, 1.5, 20, 4, sd + 1) * 2.0 - 1.0)
			var fine := tile_noise(x / 6.4, 2.5, 80, 4, sd + 2)
			var v := big * 0.50 + mid * 0.34 + fine * 0.16
			tops.append(6.0 + (1.0 - v) * 62.0 if layer == 0 else 34.0 + (1.0 - v) * 50.0)
		for x in W:
			for y in range(int(tops[x]), H):
				var d := y - tops[x]
				# Spurs run down from the crest; their left sides face the sun.
				var fall := d * 0.55
				var spur := tile_noise((x + fall) / 12.8, y / 34.0, 40, 8, sd + 3) - tile_noise((x + 4.0 + fall) / 12.8, y / 34.0, 40, 8, sd + 3)
				spur += (tile_noise((x - fall) / 5.12, y / 14.0, 100, 16, sd + 4) - tile_noise((x + 2.0 - fall) / 5.12, y / 14.0, 100, 16, sd + 4)) * 0.6
				spur += (tops[(x + 5) % W] - tops[posmod(x - 5, W)]) * -0.012
				var sunny := smoothstep(-0.10, 0.12, -spur)
				var snowy := smoothstep(0.20, 0.55, 1.0 - d / 46.0 + (tile_noise(x / 3.2, y / 3.0, 160, 32, sd + 5) - 0.5) * 0.9)
				var rock := col.darkened(0.28).lerp(col.lerp(Color(0.85, 0.68, 0.60), 0.45), sunny)
				var snow := col.lerp(Color(0.80, 0.86, 1.0), 0.45).lerp(Color(1.0, 0.95, 0.88), sunny)
				var c := rock.lerp(snow, snowy)
				if layer == 1 and y > 70 + int(tile_noise(x / 2.0, 9.5, 256, 16, sd + 6) * 7.0):
					c = col.darkened(0.35)
				c = c.lerp(haze, minf(smoothstep(0.45, 0.93, float(y) / H) + (0.16 if layer == 0 else 0.0), 1.0))
				img.set_pixel(x, y, Color(c, 1.0))
	return ImageTexture.create_from_image(img)
