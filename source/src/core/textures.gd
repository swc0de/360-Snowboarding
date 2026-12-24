class_name Textures
extends RefCounted
## Paints every texture in code, 32 to 64 pixels a side.

static var _cache := {}
static var _jobs := {}         ## Being painted: name -> [task, [the picture]]


static func get_tex(name: String) -> ImageTexture:
	if not _cache.has(name):
		var img: Image
		if _jobs.has(name):
			WorkerThreadPool.wait_for_task_completion(_jobs[name][0])
			img = _jobs[name][1][0]
			_jobs.erase(name)
		else:
			img = _paint(name)
			img.generate_mipmaps()
		_cache[name] = ImageTexture.create_from_image(img)
	return _cache[name]


## Starts painting these on other threads, for whoever asks for them later.
static func prepare(names: Array) -> void:
	for name: String in names:
		if _cache.has(name) or _jobs.has(name):
			continue
		var out := [null]
		var id := WorkerThreadPool.add_task(func() -> void:
			var img := _paint(name)
			img.generate_mipmaps()
			out[0] = img, true)
		_jobs[name] = [id, out]


static func _paint(name: String) -> Image:
	match name:
		"kit": return SlopePaint.kit()
		"packed": return _packed()
		"powder": return _powder()
		"ice": return _ice()
		"puff": return _puff()
		"clouds": return _clouds()
		"cliff": return _cliff()
		"ramp": return _ramp()
		"stripes": return _stripes()
		"bark": return _bark()
		"ember": return _ember()
		"arrow": return _arrow()
		"facade": return _facade()
		"clock": return _clock()
		"icefall": return _icefall()
		"concrete": return _concrete()
		"plate": return _plate()
		"strata": return _strata()
		"strip": return _strip()
		_: push_error("No texture named " + name)
	return null


## Takes in a picture painted elsewhere.
static func adopt(name: String, img: Image) -> void:
	img.generate_mipmaps()
	_cache[name] = ImageTexture.create_from_image(img)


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


## A bank of field stones, big and small, laid dry. Each stone is a polygon with
## a lit upper edge; what shows between them is black gap, or snow blown into it.
static func _cliff() -> Image:
	const N := 128
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	# Stones are dropped in from the biggest down, wherever there is room.
	var stones: Array = []
	var radius := 15.0
	for i in 1500:
		radius = maxf(radius * 0.9965, 2.6)
		var at := Vector2(rng.randf() * N, rng.randf() * N)
		var room := true
		for q: Array in stones:
			var d: Vector2 = (at - q[0]).abs()
			d = d.min(Vector2(N, N) - d)
			if Vector2(d.x * 0.78, d.y * 1.22).length() < (radius + q[1]) * 0.94:
				room = false
				break
		if room:
			var cuts := []
			var sides := rng.randi_range(5, 7)
			for k in sides:
				cuts.append([Vector2.from_angle(TAU * (k + rng.randf_range(-0.22, 0.22)) / sides), rng.randf_range(0.86, 1.12)])
			stones.append([at, radius, cuts, rng.randf(), rng.randf()])
	var best := PackedFloat32Array()
	best.resize(N * N)
	best.fill(9.0)
	var owner := PackedInt32Array()
	owner.resize(N * N)
	for n in stones.size():
		var q: Array = stones[n]
		var reach := int((q[1] as float) * 1.9) + 1
		for dy in range(-reach, reach + 1):
			for dx in range(-reach, reach + 1):
				var x: int = int(q[0].x) + dx
				var y: int = int(q[0].y) + dy
				var off := Vector2((x + 0.5 - q[0].x) * 0.78, (y + 0.5 - q[0].y) * 1.22) / (q[1] as float)
				var m := 0.0
				for c: Array in q[2]:
					m = maxf(m, off.dot(c[0]) / (c[1] as float))
				var k := posmod(y, N) * N + posmod(x, N)
				# The one it is deepest inside has the pixel.
				if m < best[k]:
					best[k] = m
					owner[k] = n
	var img := _new(N, N)
	for y in N:
		for x in N:
			var k := y * N + x
			var q: Array = stones[owner[k]]
			var m := best[k]
			var tone: float = q[3]
			var up := fposmod((q[0] as Vector2).y - y + N * 0.5, N) - N * 0.5
			up /= q[1]
			var g := _grain(x, y, N, N, 76)
			var c := Color(0.33, 0.29, 0.25).lerp(Color(0.60, 0.55, 0.49), tone)
			if q[4] > 0.62:
				c = Color(0.38, 0.39, 0.40).lerp(Color(0.56, 0.57, 0.58), tone)
			c = c.lightened(clampf(up * 0.20, 0.0, 0.20)) if up > 0.0 else c.darkened(clampf(-up * 0.34, 0.0, 0.42))
			c = c.darkened(0.40 * (g - 0.25))
			var crack := absf(tile_noise(x / 12.8, y / 9.14, 10, 14, 79) - 0.5)
			if q[1] > 9.0 and crack < 0.022:
				c = c.darkened(0.45)
			c = c.lerp(Color(0.06, 0.055, 0.06), smoothstep(1.02, 1.22, m))
			# Snow on ledges and packed into the wider gaps.
			var lie := tile_noise(x / 6.4, y / 6.4, 20, 20, 77)
			if (up > 0.72 and lie > 0.34) or (m > 1.10 and lie > 0.50):
				c = Color(0.80, 0.85, 0.93).lerp(Color.WHITE, lie)
			img.set_pixel(x, y, c)
	return img


## Ramp face, lip at the top of the picture: snow beaten flat with shovels, a
## worn track up the middle, blue dye down the sides and across the last metre.
static func _ramp() -> Image:
	var img := _new(64, 128)
	for y in 128:
		for x in 64:
			# Each blow of the shovel leaves a shallow square with one raised edge.
			var row := y / 9
			var sx := posmod(x + row * 5 + int(4.0 * _hash(row, 0, 82)), 11)
			var v := 0.97 - 0.07 * tile_noise(x / 4.0, y / 4.0, 16, 32, 79) - 0.05 * _hash(x, y, 80)
			v -= 0.07 * float(sx == 0) + 0.08 * float(y % 9 == 0)
			v += 0.03 * float(sx == 1) + 0.03 * float(y % 9 == 1)
			v -= 0.07 * _hash((x + row * 5) / 11, row, 83)
			# Boards have scraped the middle grey and left lines.
			var worn := (1.0 - smoothstep(8.0, 22.0, absf(x - 31.5))) * smoothstep(0.30, 0.75, tile_noise(x / 2.0, y / 32.0, 32, 4, 84))
			v -= 0.17 * worn
			var c := Color(v * 0.965, v * 0.985, v)
			var dye := 0.0
			if x in [3, 4, 59, 60]:
				dye = 0.75
			if y > 10 and y < 28 and posmod(y - 11 + absi(x - 32) / 2, 18) < 3 and absi(x - 32) < 24:
				dye = 0.55
			if dye > 0.0:
				c = c.lerp(Color(0.16, 0.34, 0.80), dye * (0.55 + 0.6 * tile_noise(x / 2.0, y / 2.0, 32, 64, 85)))
			img.set_pixel(x, y, c)
	for y in 9:
		for x in 64:
			var c := Color(0.96, 0.40, 0.07) if y < 7 else Color(0.36, 0.17, 0.10)
			img.set_pixel(x, y, c.darkened(0.30 * smoothstep(0.55, 0.9, tile_noise(x / 2.0, y / 3.0, 32, 42, 86))))
	return img


## Old pine bark: long broken plates with deep black gaps.
static func _bark() -> Image:
	# Thick plates with deep furrows between them, flaking in layers.
	var img := _new(128, 128)
	for y in 128:
		for x in 128:
			var warp := tile_noise(x / 16.0, y / 16.0, 8, 8, 130) * 11.0 + tile_noise(x / 5.33, y / 8.0, 24, 16, 134) * 3.0
			var col := floori(fposmod(x + warp, 128.0) / 18.29)
			var across := absf(fposmod(x + warp, 18.29) / 18.29 - 0.5) * 2.0
			# Each strip is cracked across at its own heights.
			var row := fposmod(y + _hash(col, 3, 135) * 128.0 + 5.0 * tile_noise(x / 5.33, 0.5, 24, 4, 136), 128.0) / 25.6
			var along := absf(row - floorf(row) - 0.5) * 2.0
			var plate := smoothstep(1.0, 0.62, across) * smoothstep(1.0, 0.80, along)
			var flake := tile_noise(x / 4.0, y / 10.67, 32, 12, 131)
			var v := 0.12 + plate * (0.38 + 0.26 * flake + 0.16 * _grain(x, y, 128, 128, 132))
			v += 0.10 * plate * (1.0 if fposmod(row, 1.0) < 0.5 and along > 0.55 else 0.0)
			var c := Color(0.72, 0.56, 0.46).lerp(Color(0.60, 0.57, 0.54), _hash(col, floori(row), 137) * 0.7) * v
			img.set_pixel(x, y, Color(c.r, c.g, c.b))
	return img


## Wood burnt to charcoal: checked into blocks, with fire left in the deepest
## cracks. It glows by itself where alpha is low (the lamp shader).
static func _ember() -> Image:
	var img := Image.create(64, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 64:
			var wx := x + 5.0 * tile_noise(x / 8.0, y / 16.0, 8, 8, 140)
			var wy := y + 7.0 * tile_noise(x / 8.0, y / 16.0, 8, 8, 141)
			var col := floori(wx / 10.67)
			var ax := absf(fposmod(wx, 10.67) / 10.67 - 0.5) * 2.0
			var ay := absf(fposmod(wy + _hash(posmod(col, 6), 1, 142) * 16.0, 16.0) / 16.0 - 0.5) * 2.0
			var gap := maxf(smoothstep(0.72, 1.0, ax), smoothstep(0.80, 1.0, ay) * 0.8)
			var hot := smoothstep(0.42, 0.72, tile_noise(x / 16.0, y / 21.33, 4, 6, 143))
			var v := (0.13 + 0.10 * _grain(x, y, 64, 128, 144)) * (1.0 - 0.8 * gap)
			var c := Color(v * 1.02, v, v * 1.02)
			if _hash(x, y, 145) > 0.95 and gap < 0.2:
				c = Color(0.46, 0.44, 0.44)          # ash
			var heat := gap * hot * 1.25 + 0.25 * hot * (1.0 - gap) * tile_noise(x / 4.0, y / 4.0, 16, 32, 146)
			var fire := Color(0.75, 0.13, 0.02).lerp(Color(1.0, 0.45, 0.06), smoothstep(0.30, 0.75, heat)).lerp(Color(1.0, 0.86, 0.42), smoothstep(0.80, 1.15, heat))
			var on := smoothstep(0.16, 0.42, heat)
			c = c.lerp(fire, on)
			img.set_pixel(x, y, Color(c, 1.0 - on))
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


## Yellow and black vinyl: stitched along the seams, scuffed, creased.
static func _stripes() -> Image:
	var p := Paint.new(32, 32, Color(1.0, 0.78, 0.08), 78)
	for y in 32:
		for x in 32:
			if posmod(x + y, 32) < 16:
				p.dot(x, y, Color(0.12, 0.12, 0.18))
	p.grime(0, 0, 32, 32, Vector2(8, 8), 0.22)
	p.folds(0, 0, 32, 32, 5, 0.16)
	for i in 32:
		p.dot(i, 0, Color(0.07, 0.07, 0.10), 0.7)
		p.dot(i, 31, Color(0.07, 0.07, 0.10), 0.7)
		if i % 4 < 2:
			p.dot(i, 2, Color(0.85, 0.85, 0.80), 0.6)
	for i in 10:
		p.rect(int(_hash(i, 0, 87) * 32), int(_hash(i, 1, 87) * 32), 3, 1, Color(0.75, 0.75, 0.74), 0.45)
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
	var from := (wide - word.get_width()) / 2 + 2
	p.rect(from - 3, 0, word.get_width() + 6, 32, base)        # nothing behind the letters
	p.img.blend_rect(word, Rect2i(Vector2i.ZERO, word.get_size()), Vector2i((wide - word.get_width()) / 2 + 2, (32 - word.get_height()) / 2 + 1))
	p.rect(0, 0, wide, 2, Color(0.95, 0.96, 1.0))
	p.rect(0, 30, wide, 2, Color(0.10, 0.10, 0.22))
	p.grime(0, 0, wide, 32, Vector2(8, 8), 0.16)
	# Sewn in widths, with eyelets along both hems, scuffed, and rimed at the foot.
	for x in range(0, wide, 32):
		p.rect(x, 2, 1, 28, Color(0.05, 0.05, 0.12), 0.35)
		p.rect(x + 1, 2, 1, 28, Color.WHITE, 0.10)
	for x in range(5, wide, 11):
		for y: int in [0, 31]:
			p.dot(x, y, Color(0.10, 0.10, 0.14))
	for x in wide:
		var high := 4.5 * tile_noise(x / 5.33, 0.5, 24, 4, 88) + 2.0 * _hash(x, 1, 88) - 1.6
		for y in range(int(31 - high), 32):
			p.dot(x, y, Color(0.88, 0.93, 1.0), 0.75)
	return p.texture()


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
