class_name Textures
extends RefCounted
## Paints every texture in code: 64 pixels a side, or up to 128 for trees, house
## fronts, bark, rock and landmarks (docs/DESIGN.md).

static var _cache := {}
static var _jobs := {}         ## Being painted: name -> [task, [the picture]]
## Pictures with lettering on them. They are painted on the main thread, when asked
## for: BitFont's letters are shared with it, and drawing them from two threads at
## once could lock both for good.
const LETTERED: Array[String] = ["gas", "signs", "harbour"]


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
		if _cache.has(name) or _jobs.has(name) or name in LETTERED:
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
		"clock": return _clock()
		"icefall": return _icefall()
		"concrete": return _concrete()
		"plate": return _plate()
		"strata": return _strata()
		"strip": return _strip()
		"basalt": return _basalt()
		"hexed": return _hexed()
		"gas": return _gas_sign()
		"barnwood": return _barnwood()
		"tin": return _tin()
		"signs": return _signs()
		"quarry": return _quarry()
		"hull": return _hull()
		"skerry": return _skerry()
		"harbour": return _harbour()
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


## River ice: clear and dark below, scored along the piste by edges, with cracks
## that show white where they catch the light, and bubbles trapped as it froze.
static func _ice() -> Image:
	const N := 64
	var img := _new(N, N)
	for y in N:
		for x in N:
			var body := tile_noise(x / 16.0, y / 21.4, 4, 3, 21) * 0.6 + _grain(x, y, N, N, 25) * 0.4
			var score := tile_noise(x / 1.4, y / 32.0, 46, 2, 22)
			var c := Color(0.34, 0.53, 0.62).lerp(Color(0.74, 0.87, 0.92), body)
			c = c.lerp(Color(0.93, 0.97, 1.0), smoothstep(0.72, 0.94, score) * 0.6)
			img.set_pixel(x, y, c)
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var put := func(x: int, y: int, c: Color, a: float) -> void:
		img.set_pixel(posmod(x, N), posmod(y, N), img.get_pixel(posmod(x, N), posmod(y, N)).lerp(c, a))
	# Cracks: each wanders off one way, forks, and has depth on one side.
	for i in 5:
		var at := Vector2(rng.randf(), rng.randf()) * N
		var way := rng.randf() * TAU
		var arms := [[at, way, rng.randi_range(22, 40)]]
		while arms.size():
			var arm: Array = arms.pop_back()
			var p: Vector2 = arm[0]
			var dir: float = arm[1]
			for step in arm[2]:
				put.call(roundi(p.x), roundi(p.y), Color(0.95, 0.99, 1.0), 0.50)
				put.call(roundi(p.x) + 1, roundi(p.y) + 1, Color(0.24, 0.42, 0.54), 0.26)
				if step % 6 == 5:
					dir += rng.randf_range(-0.55, 0.55)
				if arms.size() < 2 and arm[2] > 20 and rng.randf() < 0.045:
					arms.append([p, dir + (0.9 if rng.randf() < 0.5 else -0.9), rng.randi_range(6, 14)])
				p += Vector2.from_angle(dir)
	# Bubbles, in strings, the biggest lowest.
	for i in 9:
		var at := Vector2(rng.randf(), rng.randf()) * N
		for j in rng.randi_range(3, 7):
			var q := at + Vector2(rng.randf_range(-3.5, 3.5), rng.randf_range(-3.0, 3.0))
			put.call(roundi(q.x), roundi(q.y), Color(0.95, 0.99, 1.0), rng.randf_range(0.45, 0.85))
			put.call(roundi(q.x), roundi(q.y) + 1, Color(0.30, 0.48, 0.58), 0.30)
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


## A lit clock face: hour marks, a minute track, and hands at ten to twelve.
static func _clock() -> Image:
	var p := Paint.new(128, 128, Color(0.34, 0.27, 0.26), 89)
	p.grime(0, 0, 128, 128, Vector2(6, 6), 0.4)
	var img := p.img
	var ink := Color(0.12, 0.08, 0.08)
	for y in 128:
		for x in 128:
			var d := Vector2(x - 63.5, y - 63.5)
			var r := d.length()
			if r > 62.0:
				continue
			if r > 59.0:
				img.set_pixel(x, y, Color(0.62, 0.46, 0.22))
				continue
			var turn := fposmod(d.angle() / TAU + 0.25, 1.0)
			var hour := roundi(turn * 12.0) % 12
			var off := (turn * 12.0 - roundf(turn * 12.0)) * TAU / 12.0 * r      # pixels to the side of the mark
			var c := Color(1.0, 0.90, 0.62, 0.0).lerp(Color(0.96, 0.64, 0.28, 0.0), smoothstep(16.0, 59.0, r))
			var strokes := 3 if hour % 3 == 0 else 1
			if r > 40.0 and r < 53.0:
				for i in strokes:
					if absf(off - (i - (strokes - 1) * 0.5) * 4.2) < 1.2:
						c = ink
			elif r > 55.0 and r < 57.5 and absf(fposmod(turn * 60.0 + 0.5, 1.0) - 0.5) < 0.16:
				c = ink
			elif (r > 54.0 and r < 55.0) or (r > 38.0 and r < 38.8):
				c = Color(0.52, 0.34, 0.16)
			img.set_pixel(x, y, c)
	for hand: Array in [[-1.05, 30.0, 6], [-0.10, 46.0, 4]]:
		var way := Vector2(sin(hand[0]), -cos(hand[0]))
		p.line(Vector2(63, 63) - way * 9.0, Vector2(63, 63) + way * (hand[1] as float), ink, 1.0, hand[2])
	p.rect(59, 59, 9, 9, ink)
	return img


## Water frozen as it fell: strands that run together, blue where it is thick and
## clear, chalk white where it froze full of air, and ripples where it froze in waves.
static func _icefall() -> Image:
	const N := 128
	var img := _new(N, N)
	for y in N:
		for x in N:
			var sway := 2.4 * tile_noise(x / 32.0, y / 32.0, 4, 4, 153)
			var a := tile_noise((x + sway) / 4.0, y / 42.67, 32, 3, 150)
			var b := tile_noise((x + sway) / 12.8, y / 32.0, 10, 4, 151)
			var ripple := tile_noise(x / 16.0, y / 3.2, 8, 40, 154)
			var v := clampf(a * 0.62 + b * 0.55 + (ripple - 0.5) * 0.22 - 0.14, 0.0, 1.0)
			var c := Color(0.22, 0.50, 0.70).lerp(Color(0.66, 0.86, 0.95), smoothstep(0.10, 0.55, v)).lerp(Color(0.96, 0.99, 1.0), smoothstep(0.48, 0.82, v))
			# Opaque patches.
			c = c.lerp(Color(0.90, 0.95, 0.98), 0.75 * smoothstep(0.60, 0.74, tile_noise(x / 21.33, y / 25.6, 6, 5, 155) + 0.10 * (a - 0.5)))
			var seam := absf(a - 0.36)
			c = c.darkened(0.22 * (1.0 - smoothstep(0.0, 0.05, seam)))
			img.set_pixel(x, y, c.darkened((_hash(x, y, 152) - 0.4) * 0.10))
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


## Gorge rock, lying in beds: thick and thin, each a little undercut by the next,
## split by joints that stop where the bed does and by a few cracks that do not.
## Alpha is 1 on the ledges, where snow can lie.
static func _strata() -> Image:
	const N := 128
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 180
	var tops: Array[int] = [0, 17, 24, 41, 47, 66, 74, 93, 99, 116]
	var tone: Array[float] = []
	var shelf: Array[float] = []
	var joints := []
	for i in tops.size():
		tone.append(rng.randf_range(0.30, 0.52))
		shelf.append([1.0, 0.0, 0.75, 0.0, 1.0, 0.25, 0.85, 0.0, 0.6, 0.0][i])
		var at := []
		var x := rng.randf_range(0.0, 14.0)
		while x < N - 6:
			at.append([x, rng.randf_range(-0.25, 0.25), rng.randf_range(0.9, 2.0)])
			x += rng.randf_range(9.0, 34.0)
		joints.append(at)
	for y in N:
		for x in N:
			var wave := 5.0 * tile_noise(x / 32.0, 0.0, 4, 8, 181) + 1.6 * tile_noise(x / 5.33, 0.0, 24, 8, 182)
			var h := fposmod(y + wave, N)
			var n := tops.size() - 1
			while tops[n] > h:
				n -= 1
			var end := tops[n + 1] if n + 1 < tops.size() else N
			var into := h - tops[n]
			var left := end - h
			var v := tone[n] + 0.10 * (tile_noise(x / 16.0, h / 4.0, 8, 32, 183) - 0.5) + 0.20 * (_grain(x, y, N, N, 184) - 0.5)
			# Thin partings within the bed.
			v *= 0.90 + 0.10 * smoothstep(0.30, 0.50, tile_noise(x / 21.33, h / 2.0, 6, 64, 185))
			# The upper edge catches light, the foot is cut back into shade.
			v += 0.12 * (1.0 - smoothstep(0.0, 2.5, into))
			v *= lerpf(0.42, 1.0, smoothstep(0.0, 3.6, left + 1.2 * tile_noise(x / 4.0, 0.0, 32, 8, 186)))
			for j: Array in joints[n]:
				var d := absf(x - (j[0] as float) - into * (j[1] as float) - 1.4 * (tile_noise(x / 8.0, y / 4.0, 16, 32, 187) - 0.5))
				d = minf(d, N - d)
				if d < j[2]:
					v *= lerpf(0.42, 1.0, d / (j[2] as float))
			var long := absf(fposmod(x + 13.0 * tile_noise(1.0, y / 16.0, 4, 8, 188), 64.0) - 32.0 + (9.0 if y > 64 else 0.0))
			v *= lerpf(0.70, 1.0, smoothstep(0.0, 1.5, long))
			var c := Color(v * 0.96, v, v * 1.08)
			# Rust and lichen, in stains that run down from the joints.
			c = c.lerp(Color(v * 1.16, v * 1.0, v * 0.82), 0.6 * smoothstep(0.62, 0.85, tile_noise(x / 8.0, y / 32.0, 16, 4, 189)))
			var lie := shelf[n] * (2.6 + 5.0 * tile_noise(x / 12.8, n * 1.0, 10, 16, 190)) * smoothstep(0.30, 0.55, tile_noise(x / 21.33, n + 0.5, 6, 16, 191) + shelf[n] * 0.18)
			c.a = 1.0 if into < lie else 0.0
			img.set_pixel(x, y, c)
	return img


## Old lava: black crust broken into blocks, pitted by gas, baked red where air got
## in, with a skin that wrinkled as it flowed. Alpha is 1 on the ledges, where snow
## can lie.
static func _basalt() -> Image:
	const N := 128
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	# Clinker: lumps of every size, wedged together. Each pixel belongs to the lump
	# whose middle is nearest, counted in that lump's own size.
	var rng := RandomNumberGenerator.new()
	rng.seed = 210
	var lumps := []
	for i in 92:
		var r := 4.0 + 15.0 * pow(rng.randf(), 2.4)
		lumps.append([Vector2(rng.randf(), rng.randf()) * N, r, rng.randf(), Vector2.from_angle(rng.randf() * TAU), rng.randf_range(0.7, 1.5)])
	for y in N:
		for x in N:
			var q := Vector2(x + 7.0 * tile_noise(x / 10.67, y / 10.67, 12, 12, 211), y + 7.0 * tile_noise(x / 10.67, y / 10.67, 12, 12, 212))
			var best := 99.0
			var next := 99.0
			var who := 0
			var lie := Vector2.ZERO
			for i in lumps.size():
				var l: Array = lumps[i]
				var d: Vector2 = q - l[0]
				d.x = fposmod(d.x + N * 0.5, N) - N * 0.5
				d.y = fposmod(d.y + N * 0.5, N) - N * 0.5
				var m := Vector2(d.x, d.y * (l[4] as float)).length() / (l[1] as float)
				if m < best:
					next = best
					best = m
					who = i
					lie = d / (l[1] as float)
				elif m < next:
					next = m
			var own: Array = lumps[who]
			var v := 0.15 + 0.12 * (own[2] as float) + 0.18 * (_grain(x, y, N, N, 216) - 0.45)
			v += 0.07 * lie.dot(own[3]) - 0.09 * lie.y        # tilted its own way, lit from above
			v *= lerpf(0.26, 1.0, smoothstep(0.02, 0.30, next - best))
			# Wrinkles in the bigger pieces, where the skin was still soft.
			if own[1] > 11.0:
				v += 0.035 * sin(lie.dot(own[3]) * 21.0 + 5.0 * tile_noise(x / 16.0, y / 16.0, 8, 8, 217))
			var pit := _hash(x, y, 218)
			if pit > 0.92:
				v *= 0.5
			elif pit < 0.05:
				v *= 1.4
			var c := Color(v * 1.0, v * 0.99, v * 1.04)
			var red := smoothstep(0.64, 0.92, tile_noise(x / 18.29, y / 18.29, 7, 7, 219) * 0.7 + 0.3 * (own[2] as float))
			c = c.lerp(Color(v * 1.45, v * 0.95, v * 0.80), 0.55 * red)
			c.a = 1.0 if lie.y < -0.30 and own[1] > 7.0 and own[2] > 0.35 else 0.0
			img.set_pixel(x, y, c)
	return img


## The sides of basalt columns: long flat faces, chiselled across where each length
## cooled, streaked by meltwater. One picture is one face wide.
static func _hexed() -> Image:
	var img := _new(32, 128)
	for y in 128:
		for x in 32:
			var joint := fposmod(y + 2.0 * tile_noise(x / 8.0, 0.5, 4, 4, 230), 16.0)
			var v := 0.25 + 0.10 * _hash(0, y / 16, 231) + 0.15 * (_grain(x, y, 32, 128, 232) - 0.45)
			v *= lerpf(0.5, 1.0, smoothstep(0.0, 1.4, minf(joint, 16.0 - joint)))
			v *= lerpf(0.45, 1.0, smoothstep(-0.5, 2.6, minf(x, 31 - x)))
			v += 0.05 * smoothstep(3.5, 1.5, absf(x - 3.0))
			var c := Color(v * 0.98, v * 0.99, v * 1.05)
			c = c.lerp(Color(v * 1.5, v * 1.08, v * 0.74), 0.55 * smoothstep(0.62, 0.86, tile_noise(x / 4.0, y / 32.0, 8, 4, 233)))
			c = c.lerp(Color(0.62, 0.64, 0.66), 0.35 * smoothstep(0.80, 0.95, tile_noise(x / 2.0, y / 42.67, 16, 3, 234)))
			img.set_pixel(x, y, c)
	return img


## A warning in any language: a black triangle, wavy fumes, and the word.
static func _gas_sign() -> Image:
	var p := Paint.new(64, 64, Color(0.95, 0.74, 0.08), 91)
	var ink := Color(0.10, 0.09, 0.08)
	p.rect(0, 0, 64, 64, ink)
	p.rect(2, 2, 60, 60, Color(0.95, 0.74, 0.08))
	for i in 30:
		for t in 4:
			p.dot(32 - i * 7 / 10 - t, 7 + i, ink)
			p.dot(32 + i * 7 / 10 + t, 7 + i, ink)
	p.rect(10, 36, 45, 4, ink)
	for w in 3:
		for y in 15:
			p.rect(23 + w * 7 + roundi(1.6 * sin(y * 0.75 + w)), 19 + y, 3, 1, ink)
	var word := BitFont.image("GAS", BitFont.MED, [ink, ink, ink] as Array[Color])
	p.img.blend_rect(word, Rect2i(Vector2i.ZERO, word.get_size()), Vector2i((64 - word.get_width()) / 2, 44))
	p.grime(0, 0, 64, 64, Vector2(7, 9), 0.35)
	for i in 14:
		p.rect(int(_hash(i, 0, 92) * 62), int(_hash(i, 1, 92) * 62), 2, 1 + i % 3, Color(0.42, 0.24, 0.14), 0.8)
	return p.img


## Boards nailed up a lifetime ago: silver where the sun gets at them, brown under
## the splits, with rust running from every nail. Eight boards across.
static func _barnwood() -> Image:
	const N := 128
	var img := _new(N, N)
	for y in N:
		for x in N:
			var b := x / 16
			var i := x % 16
			var own := _hash(b, 1, 301)
			var v := 0.36 + 0.17 * own
			v += 0.15 * (tile_noise(x / 1.6, y / 25.6 + own * 5.0, 80, 5, 302) - 0.5) + 0.07 * (_hash(x, y, 303) - 0.5)
			var c := Color(v * 1.03, v * 1.0, v * 0.97).lerp(Color(v * 1.12, v * 0.86, v * 0.66), 0.75 * smoothstep(0.42, 0.8, tile_noise(x / 16.0 + 0.5, y / 21.33, 8, 6, 304)))
			# Splits run up from the ends, along the grain.
			var at := 3.0 + 10.0 * _hash(b, 2, 305) + 0.9 * tile_noise(b * 3.0, y / 12.8, 24, 10, 306)
			var far := 128.0 * (0.22 + 0.5 * _hash(b, 3, 305))
			if absf(i - at) < 0.8 and (y > N - far if b % 2 else y < far):
				c = c * 0.38
			# A knot here and there.
			var k := Vector2(i - 8.0, (y - 128.0 * _hash(b, 4, 305)) * 0.55)
			if own > 0.45 and k.length() < 2.6:
				c = c * lerpf(0.45, 0.85, k.length() / 2.6)
			# Nails, and what has run down from them.
			for row: int in [10, 74]:
				var d := posmod(y - row, N)
				for n: int in [3, 12]:
					if d < 2 and absi(i - n) < 1:
						c = Color(0.20, 0.13, 0.10)
					elif d < 22 and absi(i - n) < 2:
						c = c.lerp(Color(0.40, 0.22, 0.12), 0.62 * (1.0 - d / 22.0) * (1.0 if i == n else 0.5))
			if i == 0:
				c = c * 0.30
			elif i == 15:
				c = c * 0.72
			elif i == 1:
				c = c * 1.14
			img.set_pixel(x, y, c)
	return img


## Corrugated iron, rusting from its laps and its nail holes.
static func _tin() -> Image:
	const N := 64
	var img := _new(N, N)
	for y in N:
		for x in N:
			var wave := 0.5 + 0.5 * cos(x * TAU / 8.0)
			var v := 0.40 + 0.26 * wave + 0.07 * (_hash(x, y, 311) - 0.5)
			var c := Color(v * 0.96, v * 1.0, v * 1.06)
			var r := tile_noise(x / 8.0, y / 16.0, 8, 4, 312) * 0.6 + 0.4 * tile_noise(x / 3.2, y / 8.0, 20, 8, 313)
			r += 0.40 * smoothstep(12.0, 0.0, float(posmod(y - 32, 64))) + 0.40 * smoothstep(9.0, 0.0, float(y)) + 0.10 * (1.0 - wave)
			c = c.lerp(Color(0.52, 0.27, 0.13) * (0.62 + 0.55 * wave + 0.3 * (_hash(x, y, 314) - 0.5)), smoothstep(0.50, 0.74, r))
			if y == 0 or y == 32:
				c = c * 0.45
			if x % 16 == 0 and (y == 4 or y == 36):
				c = Color(0.14, 0.09, 0.07)
			img.set_pixel(x, y, c)
	return img


## What the town had to say for itself, one board under another, in paint that
## has mostly gone. The last one is still being taken seriously.
const TOWN: Array[String] = ["SALOON", "GENERAL STORE", "ASSAY OFFICE", "GRAND HOTEL", "MINERS BANK", "SILVER QUEEN MILL", "DEADLODE", "DANGER DYNAMITE"]

static func _signs() -> Image:
	var p := Paint.new(192, 192, Color(0.42, 0.40, 0.38), 320)
	var paints := [Color(0.42, 0.13, 0.10), Color(0.15, 0.26, 0.20), Color(0.34, 0.24, 0.13), Color(0.16, 0.22, 0.34), Color(0.13, 0.12, 0.12), Color(0.26, 0.17, 0.13), Color(0.20, 0.25, 0.24), Color(0.66, 0.12, 0.08)]
	var inks := [Color(0.94, 0.80, 0.48), Color(0.90, 0.84, 0.66), Color(0.94, 0.84, 0.58), Color(0.92, 0.86, 0.70), Color(0.90, 0.72, 0.34), Color(0.96, 0.92, 0.82), Color(0.92, 0.90, 0.82), Color(0.96, 0.92, 0.84)]
	for i in 8:
		var y0 := i * 24
		p.rect(0, y0, 192, 24, paints[i])
		p.rect(2, y0 + 2, 188, 1, inks[i], 0.7)
		p.rect(2, y0 + 21, 188, 1, inks[i], 0.7)
		var ink: Color = inks[i]
		var word := BitFont.image(TOWN[i], BitFont.MED, [ink, ink, ink.darkened(0.12)] as Array[Color])
		p.img.blend_rect(word, Rect2i(Vector2i.ZERO, word.get_size()), Vector2i((192 - word.get_width()) / 2, y0 + (24 - word.get_height()) / 2))
	for y in 192:
		for x in 192:
			var bare := tile_noise(x / 12.0, y / 1.6, 16, 120, 321) * 0.55 + tile_noise(x / 16.0, y / 12.0, 12, 16, 322) * 0.45
			var c := p.img.get_pixel(x, y)
			var v := 0.40 + 0.14 * tile_noise(x / 24.0, y / 1.5, 8, 128, 323)
			c = c.lerp(Color(v * 1.04, v, v * 0.94), smoothstep(0.54, 0.70, bare) * 0.85)
			c = c * (0.90 + 0.18 * _hash(x, y, 324))
			if y % 12 == 11:
				c = c * 0.62
			c.a = 1.0
			p.img.set_pixel(x, y, c)
	for i in 8:
		for x: int in [6, 60, 130, 185]:
			p.rect(x, i * 24 + 4, 1, 10, Color(0.36, 0.20, 0.12), 0.6)
			p.dot(x, i * 24 + 4, Color(0.12, 0.09, 0.08))
	return p.img


## Rock that was cut, not weathered: beds split off along lines of drill holes,
## warm ochre with rust seeping out between them.
static func _quarry() -> Image:
	const N := 128
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var bed := y / 32
			var down := y % 32
			var shift := bed * 23
			var bx := posmod(x + shift, N)
			var block := bx / 43
			var v := 0.40 + 0.10 * _hash(block, bed, 331) + 0.16 * (_grain(x, y, N, N, 332) - 0.45)
			v += 0.10 * (tile_noise(x / 21.33, y / 9.14, 6, 14, 333) - 0.5)
			# Half-round grooves where it was drilled, one every eighth of a block.
			var groove := absf(posmod(bx, 11) - 5.0)
			if groove < 1.6 and _hash(bx / 11, bed, 334) > 0.35 and down < 12 + 18 * _hash(bx / 11, bed, 335):
				v *= 0.74 + 0.14 * groove
			v *= lerpf(0.58, 1.0, smoothstep(0.0, 2.2, minf(down, 31.0 - down * 0.5)))
			v *= lerpf(0.74, 1.0, smoothstep(0.0, 1.6, float(posmod(bx, 43))))
			var c := Color(v * 0.98, v * 0.99, v * 1.02)
			var rust := smoothstep(0.66, 0.95, tile_noise(x / 9.14, y / 42.67, 14, 3, 336) + 0.22 * (1.0 - down / 32.0))
			c = c.lerp(Color(v * 1.12, v * 0.88, v * 0.68), 0.6 * rust)
			c.a = 1.0 if down < 4 and _hash(bx / 6, bed, 337) > 0.3 else 0.0
			img.set_pixel(x, y, c)
	return img


## Rock the sea has worked on: grey gneiss, banded, split along its beds and
## across them, frost and old snow in every crack.
static func _skerry() -> Image:
	const N := 128
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var warp := (tile_noise(x / 16.0, y / 16.0, 8, 8, 371) - 0.5) * 22.0 + (tile_noise(x / 5.33, y / 5.33, 24, 24, 372) - 0.5) * 5.0
			var bed := y + warp
			var band := tile_noise(x / 32.0, bed / 4.0, 4, 32, 373)
			var v := 0.30 + 0.26 * band + 0.16 * (tile_noise(x / 4.0, y / 4.0, 32, 32, 374) - 0.5) + 0.09 * (_hash(x, y, 375) - 0.5)
			# Beds stand out one over the next: lit on top, dark beneath.
			var step := fposmod(bed + 6.0 * tile_noise(x / 21.33, y / 32.0, 6, 4, 376), 16.0)
			v += 0.17 * smoothstep(3.0, 0.0, step) - 0.20 * smoothstep(12.5, 15.5, step)
			# And joints run down through them, from bed to bed.
			var layer := floori(posmod(int(bed), N) / 16.0)
			var joint := posmod(x + int(_hash(layer, 3, 377) * 90.0) + int(warp * 0.4), 32 if layer % 2 else 64)
			if joint < 2:
				v *= 0.55
			var c := Color(v * 0.94, v * 0.98, v * 1.06)
			c = c.lerp(Color(0.86, 0.91, 0.98), 0.85 * smoothstep(0.58, 0.72, tile_noise(x / 10.67, bed / 4.0, 12, 32, 378)) * smoothstep(6.0, 0.0, step))
			c.a = 1.0
			img.set_pixel(x, y, c)
	return img


## Ship's plating, 6.4 m to a side: strakes lapped and riveted, rust weeping from
## every seam. Pale grey, to be painted by whoever uses it.
static func _hull() -> Image:
	const N := 128
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var row := y / 32
			var down := y % 32
			var along := posmod(x + row * 27, 64)
			var v := 0.56 + 0.10 * _hash(posmod(x + row * 27, N) / 64, row, 351) + 0.10 * (tile_noise(x / 16.0, y / 16.0, 8, 8, 352) - 0.5) + 0.05 * (_hash(x, y, 353) - 0.5)
			if down == 0 or along == 0:
				v *= 0.52
			elif down == 1 or along == 1:
				v *= 1.18
			var c := Color(v, v, v)
			# Rust starts at the seams and runs down from them.
			var run := tile_noise(x / 2.56, y / 32.0, 50, 4, 354) * 0.62 + 0.38 * tile_noise(x / 10.67, y / 21.33, 12, 6, 355)
			run += 0.24 * smoothstep(20.0, 0.0, float(down)) + 0.10 * smoothstep(5.0, 0.0, float(along))
			c = c.lerp(Color(0.46, 0.27, 0.17) * (0.70 + 0.55 * _hash(x, y, 356)), smoothstep(0.66, 0.86, run))
			if (down == 3 or down == 29) and x % 4 == 1 or (along == 3 or along == 61) and y % 4 == 1:
				c = c * 0.55
			c.a = 1.0
			img.set_pixel(x, y, c)
	return img


## What is painted on boats, stores and the ship herself, one name to a row.
const PORT: Array[String] = ["HALVARD", "FISK", "ICE", "HAVN"]

static func _harbour() -> Image:
	var p := Paint.new(128, 96, Color(0.10, 0.11, 0.13), 360)
	var paints := [Color(0.10, 0.11, 0.14), Color(0.88, 0.84, 0.74), Color(0.12, 0.30, 0.46), Color(0.62, 0.13, 0.10)]
	var inks := [Color(0.90, 0.90, 0.86), Color(0.80, 0.24, 0.16), Color(0.90, 0.94, 0.96), Color(0.96, 0.90, 0.76)]
	for i in 4:
		p.rect(0, i * 24, 128, 24, paints[i])
		var word := BitFont.image(PORT[i], BitFont.MED, [inks[i], inks[i], (inks[i] as Color).darkened(0.12)] as Array[Color])
		p.img.blend_rect(word, Rect2i(Vector2i.ZERO, word.get_size()), Vector2i((128 - word.get_width()) / 2, i * 24 + (24 - word.get_height()) / 2))
	for y in 96:
		for x in 128:
			var c := p.img.get_pixel(x, y)
			var worn := tile_noise(x / 8.0, y / 6.0, 16, 16, 361) * 0.6 + 0.4 * _hash(x, y, 362)
			c = c.lerp(Color(0.34, 0.24, 0.18), smoothstep(0.66, 0.82, worn) * 0.8) * (0.90 + 0.16 * _hash(x, y, 363))
			c.a = 1.0
			p.img.set_pixel(x, y, c)
	return p.img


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
	var gaps: float = look.get("cloud_gaps", 0.55)      # how bright the breaks in it are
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
			c = c.darkened(0.42 * smoothstep(0.50, 0.72, n)).lightened(gaps * smoothstep(0.46, 0.24, n))
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return img
