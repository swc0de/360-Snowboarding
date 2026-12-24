class_name Textures
extends RefCounted
## Paints every texture in code, 32 to 64 pixels a side.

static var _cache := {}


static func get_tex(name: String) -> ImageTexture:
	if not _cache.has(name):
		var img: Image
		match name:
			"kit": img = SlopePaint.kit()
			"packed": img = _packed()
			"powder": img = _powder()
			"ice": img = _ice()
			"puff": img = _puff()
			"clouds": img = _clouds()
			"pine": img = _pine(0)
			"pine_thin": img = _pine(1)
			"forest": img = _forest()
			"cliff": img = _cliff()
			"fence": img = _fence()
			"rock": img = _rock()
			"logs": img = _logs()
			"roof": img = _roof()
			"ramp": img = _ramp()
			"stripes": img = _stripes()
			"bark": img = _bark()
			"ember": img = _ember()
			"arrow": img = _arrow()
			"facade": img = _facade()
			"clock": img = _clock()
			"icefall": img = _icefall()
			"concrete": img = _concrete()
			"plate": img = _plate()
			"strata": img = _strata()
			"strip": img = _strip()
			"crowd": img = _crowd()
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


## Photo-like grain: three scales of noise plus single-pixel speckle.
static func _grain(x: int, y: int, w: int, h: int, sd: int) -> float:
	var n := tile_noise(x / 8.0, y / 8.0, w / 8, h / 8, sd) * 0.42
	n += tile_noise(x / 3.2, y / 3.2, int(w / 3.2), int(h / 3.2), sd + 1) * 0.30
	return n + _hash(x, y, sd + 2) * 0.28


## Ridden snow: white, streaked grey along the direction of travel.
static func _packed() -> Image:
	var img := _new(64, 64)
	for y in 64:
		for x in 64:
			var streak := tile_noise(x / 2.0, y / 21.4, 32, 3, 3) * 0.5 + tile_noise(x / 6.4, y / 32.0, 10, 2, 4) * 0.5
			var v := 0.99 - 0.30 * smoothstep(0.52, 0.86, streak) - 0.10 * _grain(x, y, 64, 64, 5)
			if tile_noise(x / 1.6, y / 12.8, 40, 5, 6) > 0.86:
				v = 1.0
			img.set_pixel(x, y, Color(v * 0.965, v * 0.985, v))
	return img


## Untouched powder: rounded lumps with cool hollows and sparkle.
static func _powder() -> Image:
	var img := _new(64, 64)
	for y in 64:
		for x in 64:
			var n := tile_noise(x / 12.8, y / 12.8, 5, 5, 11) * 0.6 + tile_noise(x / 5.3, y / 5.3, 12, 12, 12) * 0.4
			var c := Color(0.70, 0.76, 0.84).lerp(Color.WHITE, smoothstep(0.22, 0.62, n))
			c = c.darkened(0.12 * _hash(x, y, 13))
			img.set_pixel(x, y, Color.WHITE if _hash(x, y, 14) > 0.98 else c)
	return img


## Old ice: grey-green, cloudy, scored along the piste and cracked across it.
static func _ice() -> Image:
	var img := _new(64, 64)
	for y in 64:
		for x in 64:
			var body := tile_noise(x / 16.0, y / 21.4, 4, 3, 21) * 0.6 + _grain(x, y, 64, 64, 25) * 0.4
			var score := tile_noise(x / 1.4, y / 32.0, 46, 2, 22)
			var crack := absf(tile_noise(x / 12.8, y / 12.8, 5, 5, 23) - 0.5)
			var c := Color(0.36, 0.54, 0.62).lerp(Color(0.76, 0.88, 0.92), body)
			c = c.lerp(Color(0.95, 0.98, 1.0), smoothstep(0.68, 0.92, score) * 0.7)
			c = c.lerp(Color(0.97, 1.0, 1.0), (1.0 - smoothstep(0.0, 0.03, crack)) * 0.8)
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


## One dark spruce painted into `p`, rooted at (cx, foot). Nearly black, with
## snow caught on the branch tips as grey speckle.
static func _spruce(p: Paint, cx: int, foot: int, tall: int, spread: float, sd: int, shade: float) -> void:
	for y in tall:
		var t := float(y) / tall
		var tier := fmod(y + sd, 5.0) / 5.0
		var half := spread * pow(t, 0.8) * (0.55 + 0.45 * tier) + 0.7
		for x in range(-int(spread) - 3, int(spread) + 4):
			if absf(x) > half + (_hash(x + 90, y + sd * 7, sd) - 0.5) * (1.5 + 4.0 * t):
				continue
			var n := _hash(x + 90, y, sd + 1)
			var c := Color(0.035, 0.05, 0.06).lerp(Color(0.17, 0.21, 0.20), n * 0.55 + tier * 0.35)
			var snow := (1.0 - tier) * 0.5 + _hash(x + 90, y, sd + 2) * 0.6 + (0.10 if x < 0 else -0.08)
			if snow > 0.80:
				c = Color(0.46, 0.50, 0.54).lerp(Color(0.88, 0.91, 0.94), n)
			p.dot(cx + x, foot - tall + y, c.darkened(shade))


## Single tree card.
static func _pine(kind: int) -> Image:
	var p := Paint.new(64, 64, Color(0.08, 0.10, 0.10, 0.0), 60 + kind)
	p.rect(31, 54, 3, 10, Color(0.16, 0.12, 0.10))
	_spruce(p, 32, 60, 59, 19.0 if kind == 0 else 12.0, 61 + kind * 9, 0.0)
	return p.img


## A stand of trees on one card, so the hillside reads as solid forest.
static func _forest() -> Image:
	var p := Paint.new(128, 64, Color(0.08, 0.10, 0.10, 0.0), 65)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for row in 2:
		for i in 9:
			var tall := rng.randi_range(44, 60) if row == 0 else rng.randi_range(30, 46)
			_spruce(p, i * 14 + rng.randi_range(0, 7), 64, tall, tall * 0.17, 70 + i + row * 20, 0.35 if row == 0 else 0.0)
	return p.img


## Loose boulder, snow on top.
static func _rock() -> Image:
	var img := _cliff()
	for y in 64:
		for x in 64:
			if y < 16 + int(12.0 * tile_noise(x / 8.0, 3.0, 8, 8, 74)):
				var v := 0.98 - 0.16 * _grain(x, y, 64, 64, 75)
				img.set_pixel(x, y, Color(v * 0.97, v * 0.985, v))
	return img


## Rubble-stone bank: irregular brown and grey stones, dark joints, dusted ledges.
static func _cliff() -> Image:
	var img := _new(64, 64)
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	var seeds: Array[Vector3] = []
	for gy in 9:
		for gx in 8:
			seeds.append(Vector3(gx * 8 + rng.randf_range(1, 7), gy * 7.1 + rng.randf_range(1, 6), rng.randf()))
	for y in 64:
		for x in 64:
			var d1 := 1e9
			var d2 := 1e9
			var tone := 0.0
			var top := 0.0
			for q in seeds:
				var dx := absf(x - q.x)
				dx = minf(dx, 64.0 - dx)
				var dy := absf(y - q.y)
				dy = minf(dy, 64.0 - dy)
				var d := dx * dx * 0.7 + dy * dy * 1.4
				if d < d1:
					d2 = d1
					d1 = d
					tone = q.z
					top = q.y - y
				elif d < d2:
					d2 = d
			var joint := sqrt(d2) - sqrt(d1)
			var c := Color(0.30, 0.25, 0.20).lerp(Color(0.56, 0.49, 0.40), tone)
			if tone > 0.7:
				c = Color(0.44, 0.44, 0.43)
			c = c.lightened(clampf(top * 0.05, -0.1, 0.22)) if top > 0.0 else c.darkened(clampf(-top * 0.09, 0.0, 0.4))
			c = c.darkened(0.45 * (_grain(x, y, 64, 64, 76) - 0.2))
			c = c.lerp(Color(0.07, 0.06, 0.06), 1.0 - smoothstep(0.3, 1.4, joint))
			if top > 1.8 and _hash(x, y, 77) > 0.45:
				c = c.lerp(Color(0.90, 0.93, 0.96), 0.75)
			img.set_pixel(x, y, c)
	return img


## Weathered log, snow lying along the top edge.
static func _fence() -> Image:
	var p := Paint.new(32, 16, Color(0.42, 0.29, 0.15), 78)
	for y in 16:
		p.rect(0, y, 32, 1, Color(0.62, 0.45, 0.24).lerp(Color(0.13, 0.08, 0.05), absf(y - 5) / 10.0))
	p.grime(0, 0, 32, 16, Vector2(8, 1), 0.9)
	for x: int in [7, 21]:
		p.rect(x, 7, 3, 2, Color(0.12, 0.07, 0.05))
	return p.img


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
	var p := Paint.new(32, 64, Color(0.93, 0.95, 0.97), 77)
	for y in 64:
		for x in 32:
			p.dot(x, y, Color(0.96, 0.98, 1.0).darkened(0.26 * tile_noise(x / 2.0, y / 16.0, 16, 4, 79) + 0.10 * _hash(x, y, 80)))
	# Timber edges and a burnt-orange lip, so the take-off reads from far away.
	for x: int in [0, 1, 2, 29, 30, 31]:
		for y in 64:
			p.dot(x, y, Color(0.34, 0.25, 0.17).darkened(0.35 * _hash(x, y / 7, 81)))
	p.rect(0, 0, 32, 4, Color(0.88, 0.36, 0.08))
	p.rect(0, 4, 32, 1, Color(0.30, 0.16, 0.10))
	return p.img


## Old pine bark: long broken plates with deep black gaps.
static func _bark() -> Image:
	var img := _new(64, 64)
	for y in 64:
		for x in 64:
			var warp := tile_noise(x / 8.0, y / 16.0, 8, 4, 130) * 5.0
			var plate := absf(fposmod(x + warp, 8.0) - 4.0) / 4.0
			var gap := tile_noise((x + warp) / 8.0, y / 9.14, 8, 7, 131)
			var v := 0.30 + 0.55 * smoothstep(0.95, 0.45, plate) * (0.6 + 0.4 * _grain(x, y, 64, 64, 132))
			if gap > 0.78:
				v *= 0.45
			var c := Color(0.42, 0.33, 0.28) * v
			if plate < 0.4 and _hash(x, y, 133) > 0.86:
				c = c.lerp(Color(0.80, 0.84, 0.90), 0.6)
			img.set_pixel(x, y, Color(c.r, c.g, c.b))
	return img


## Charred wood split by glowing cracks.
static func _ember() -> Image:
	var img := _new(32, 64)
	for y in 64:
		for x in 32:
			var a := absf(tile_noise(x / 4.0, y / 10.67, 8, 6, 140) - 0.5)
			var b := absf(tile_noise(x / 2.67, y / 5.33, 12, 12, 141) - 0.5)
			var heat := clampf(1.15 - a * 5.0, 0.0, 1.0) * 0.75 + clampf(1.0 - b * 7.0, 0.0, 1.0) * 0.45
			heat *= 1.0 - 0.45 * absf(x - 15.5) / 16.0
			var c := Color(0.10, 0.03, 0.02).lerp(Color(0.95, 0.26, 0.03), smoothstep(0.15, 0.60, heat))
			img.set_pixel(x, y, c.lerp(Color(1.0, 0.90, 0.45), smoothstep(0.62, 1.05, heat)))
	return img


## Weathered plank with a hand-painted arrow to the right.
static func _arrow() -> Image:
	var p := Paint.new(64, 32, Color(0.50, 0.36, 0.22), 85)
	p.grime(0, 0, 64, 32, Vector2(16, 2), 0.6)
	for y: int in [10, 21]:
		p.rect(0, y, 64, 1, Color(0.16, 0.10, 0.07))
	var c := Color(0.96, 0.50, 0.12)
	p.rect(10, 13, 28, 6, c)
	for i in 14:
		p.rect(38 + i, 2 + i, 1, 28 - i * 2, c)
	p.grime(0, 0, 64, 32, Vector2(5, 4), 0.25)
	return p.img


## Timber-framed house front. Alpha 0 marks lit glass (see lamp.gdshader).
static func _facade() -> Image:
	var p := Paint.new(64, 64, Color(0.74, 0.66, 0.56), 88)
	p.grime(0, 0, 64, 64, Vector2(9, 7), 0.45)
	var wood := Color(0.30, 0.18, 0.12)
	for y: int in [0, 27, 60]:
		p.rect(0, y, 64, 4, wood)
	for x: int in [0, 31]:
		p.rect(x, 0, 3, 64, wood)
	p.line(Vector2(3, 27), Vector2(12, 4), wood, 1.0, 2)
	p.line(Vector2(61, 27), Vector2(52, 4), wood, 1.0, 2)
	p.rect(0, 48, 64, 12, Color(0.42, 0.40, 0.42))
	p.grime(0, 48, 64, 16, Vector2(5, 4), 0.5)
	var img := p.img
	for w: Array in [[11, 8, true], [42, 8, false], [11, 34, false], [42, 34, true]]:
		for y in 13:
			for x in 13:
				var at := Vector2i(w[0] + x, w[1] + y)
				var frame := x < 2 or x > 10 or y < 2 or y > 10 or x == 6 or y == 6
				if frame:
					img.set_pixelv(at, Color(0.88, 0.84, 0.76) if x < 1 or y < 1 or x > 11 or y > 11 else wood)
				elif w[2] or y > 6:
					img.set_pixelv(at, Color(1.0, 0.80 - y * 0.018, 0.36 + _hash(x, y, 7) * 0.08, 0.0))
				else:
					img.set_pixelv(at, Color(0.95, 0.62, 0.28, 0.0) if w[1] > 20 else Color(0.16, 0.17, 0.30))
	return img


static func _clock() -> Image:
	var p := Paint.new(64, 64, Color(0.30, 0.24, 0.24), 89)
	p.grime(0, 0, 64, 64, Vector2(6, 6), 0.4)
	var img := p.img
	for y in 64:
		for x in 64:
			var d := Vector2(x - 31.5, y - 31.5)
			var r := d.length()
			if r < 28.0:
				img.set_pixel(x, y, Color(1.0, 0.90, 0.62, 0.0).lerp(Color(0.96, 0.66, 0.30, 0.0), smoothstep(8.0, 28.0, r)))
				var tick := absf(fposmod(d.angle() / TAU * 12.0 + 0.5, 1.0) - 0.5)
				if r > 21.0 and r < 26.0 and tick < 0.09:
					img.set_pixel(x, y, Color(0.12, 0.08, 0.08))
			elif r < 30.5:
				img.set_pixel(x, y, Color(0.62, 0.46, 0.22))
	p.line(Vector2(31, 32), Vector2(20, 21), Color(0.10, 0.07, 0.08), 1.0, 3)
	p.line(Vector2(31, 32), Vector2(37, 11), Color(0.10, 0.07, 0.08), 1.0, 2)
	return img


## Water frozen as it fell: long pale strands over blue.
static func _icefall() -> Image:
	var img := _new(64, 64)
	for y in 64:
		for x in 64:
			var a := tile_noise(x / 3.2, y / 32.0, 20, 2, 150)
			var b := tile_noise(x / 8.0, y / 16.0, 8, 4, 151)
			var v := clampf(a * 0.75 + b * 0.45 - 0.12, 0.0, 1.0)
			var c := Color(0.34, 0.60, 0.80).lerp(Color(0.93, 0.98, 1.0), v)
			img.set_pixel(x, y, c.darkened((_hash(x, y, 152) - 0.4) * 0.12))
	return img


## Stained poured concrete with board marks.
static func _concrete() -> Image:
	var img := _new(64, 64)
	for y in 64:
		for x in 64:
			var v := 0.40 + 0.26 * _grain(x, y, 64, 64, 160)
			v -= 0.16 * smoothstep(0.55, 0.85, tile_noise(x / 4.0, y / 21.3, 16, 3, 161))
			if y % 16 == 0 or x == 0:
				v *= 0.72
			img.set_pixel(x, y, Color(v, v * 0.99, v * 1.02))
	return img


## Riveted sheet with rust creeping in. Pale, so vertex colour paints it.
static func _plate() -> Image:
	var img := _new(64, 64)
	for y in 64:
		for x in 64:
			var v := 0.74 + 0.16 * _grain(x, y, 64, 64, 170)
			var c := Color(v, v, v)
			var rust := smoothstep(0.58, 0.78, tile_noise(x / 9.14, y / 9.14, 7, 7, 171) + 0.16 * tile_noise(x / 2.0, y / 8.0, 32, 8, 172))
			c = c.lerp(Color(0.46, 0.26, 0.16) * (0.7 + 0.5 * _hash(x, y, 173)), rust * 0.85)
			if x % 32 == 0 or y % 32 == 0:
				c = c.darkened(0.45)
			elif (x % 32 == 3 or x % 32 == 29) and y % 8 == 4:
				c = c.lightened(0.35)
			img.set_pixel(x, y, c)
	return img


## Slabby gorge rock: uneven layers, split by a few long cracks.
static func _strata() -> Image:
	var img := _new(64, 64)
	for y in 64:
		for x in 64:
			var wave := 5.0 * tile_noise(x / 16.0, 0.0, 4, 8, 180)
			var bed := tile_noise(3.0, (y + wave) / 5.33, 8, 12, 181)
			var v := 0.22 + 0.30 * bed + 0.22 * _grain(x, y, 64, 64, 182)
			var crack := absf(fposmod(x + 9.0 * tile_noise(x / 32.0, y / 10.7, 2, 6, 183), 32.0) - 16.0)
			v *= 0.55 + 0.45 * smoothstep(0.0, 1.6, crack)
			v += 0.16 * smoothstep(0.72, 0.9, tile_noise(x / 5.33, (y + wave) / 2.67, 12, 24, 184))
			img.set_pixel(x, y, Color(v * 0.94, v, v * 1.10))
	return img


## Fluorescent tubes behind dirty glass.
static func _strip() -> Image:
	var p := Paint.new(64, 32, Color(0.16, 0.18, 0.20), 90)
	for y in range(2, 30):
		for x in range(2, 62):
			if x % 12 < 2:
				continue
			var v := 0.80 + 0.2 * _hash(x / 12, 0, 91) - 0.25 * _hash(x, y, 92) * float(y > 18)
			p.img.set_pixel(x, y, Color(0.86 * v, 0.98 * v, 0.92 * v, 0.0))
	return p.img


## Eight people in winter coats, side by side, 16 x 32 each.
static func _crowd() -> Image:
	var p := Paint.new(128, 32, Color(0.2, 0.2, 0.22, 0.0), 86)
	var coats := [Color(0.72, 0.16, 0.12), Color(0.16, 0.30, 0.52), Color(0.80, 0.62, 0.16), Color(0.22, 0.40, 0.28),
		Color(0.62, 0.62, 0.60), Color(0.46, 0.18, 0.36), Color(0.14, 0.15, 0.20), Color(0.78, 0.38, 0.12)]
	for i in 8:
		var x := i * 16 + 8
		var coat: Color = coats[i]
		var hat: Color = coats[(i * 3 + 2) % 8]
		p.rect(x - 2, 21, 2, 10, Color(0.13, 0.13, 0.17))
		p.rect(x + 1, 21, 2, 10, Color(0.10, 0.10, 0.14))
		p.rect(x - 4, 10, 8, 12, coat)
		p.rect(x + 1, 10, 3, 12, coat.darkened(0.3))
		p.rect(x - 1, 11, 1, 10, coat.darkened(0.5))
		if i % 3 == 0:                      # arms up
			p.rect(x - 6, 3, 2, 9, coat)
			p.rect(x + 4, 3, 2, 9, coat.darkened(0.2))
		else:
			p.rect(x - 6, 11, 2, 9, coat.darkened(0.1))
			p.rect(x + 4, 11, 2, 9, coat.darkened(0.35))
		p.rect(x - 2, 4, 5, 6, Color(0.84, 0.62, 0.50))
		p.rect(x + 1, 5, 2, 5, Color(0.62, 0.42, 0.34))
		p.rect(x - 3, 2, 7, 3, hat)
		p.rect(x - 2, 1, 5, 1, hat.lightened(0.2))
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
	# The biggest lettering that fits.
	var word: Image
	for style: Dictionary in [BitFont.LARGE, BitFont.TITLE, BitFont.MED, BitFont.SMALL]:
		word = BitFont.image(text, style, ramp)
		if word.get_width() <= wide - 4 and word.get_height() <= 28:
			break
	p.img.blend_rect(word, Rect2i(Vector2i.ZERO, word.get_size()), Vector2i((wide - word.get_width()) / 2 + 2, (32 - word.get_height()) / 2 + 1))
	p.rect(0, 0, wide, 2, Color(0.95, 0.96, 1.0))
	p.rect(0, 30, wide, 2, Color(0.10, 0.10, 0.22))
	p.grime(0, 0, wide, 32, Vector2(8, 8), 0.16)
	return p.texture()


## Two ranges of peaks painted into one strip: rock and snow lit from one side,
## forest at their feet, haze below. Covers half the horizon, then repeats.
static func mountains(look: Dictionary) -> Image:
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
				var rock := col.darkened(0.28).lerp(col.lerp(look.ridge_light, 0.35), sunny)
				var snow := col.lerp(Color(0.80, 0.86, 0.94), 0.30).lerp(look.ridge_light, sunny)
				var c := rock.lerp(snow, snowy)
				if layer == 1 and y > 70 + int(tile_noise(x / 2.0, 9.5, 256, 16, sd + 6) * 7.0):
					c = col.darkened(0.35)
				c = c.lerp(haze, minf(smoothstep(0.45, 0.93, float(y) / H) + (0.16 if layer == 0 else 0.0), 1.0))
				img.set_pixel(x, y, Color(c, 1.0))
	return img


## Overcast sky: heavy layered cloud, pale breaks near the horizon. The layers
## tighten towards the horizon, which is what makes a flat bitmap read as depth.
static func overcast(look: Dictionary) -> Image:
	const W := 256
	const H := 128
	var img := _new(W, H)
	var low: Color = look.sky_low
	var mid: Color = look.sky_mid
	var high: Color = look.sky_high
	for y in H:
		var up := 1.0 - float(y) / H        # 1 at the top
		var far := 1.0 / (0.12 + up)         # cloud layers squeeze together with distance
		for x in W:
			var warp := tile_noise(x / 32.0, far * 2.0, 8, 64, 200) * 1.6
			var n := tile_noise(x / 32.0, far * 1.9 + warp, 8, 64, 201) * 0.48
			n += tile_noise(x / 12.8, far * 4.6 + warp, 20, 64, 202) * 0.28
			n += tile_noise(x / 5.12, far * 9.0 + warp, 50, 64, 203) * 0.16
			n += _hash(x, y, 204) * 0.08
			var c := low.lerp(mid, smoothstep(0.02, 0.35, up)).lerp(high, smoothstep(0.35, 1.0, up))
			c = c.darkened(0.42 * smoothstep(0.50, 0.72, n)).lightened(0.55 * smoothstep(0.46, 0.24, n))
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return img
