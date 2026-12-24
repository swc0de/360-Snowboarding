class_name HutPaint
extends RefCounted
## Everything painted for the hut: timber, stone, wool and paper, 32 to 64
## pixels a side like the rest of the game.

## What the room itself needs, painted all at once. The rest is painted when asked for.
const ROOM: Array[String] = ["log0", "log1", "log2", "log3", "log4", "chink", "end", "cut", "bark", "split", "crate", "floor", "roof", "beam", "pine", "table", "stone", "rock", "slab", "ash", "coal", "ski", "rug", "fringe", "mat", "blanket", "coat", "plain", "chain", "cork", "snow", "wool"]
## Metres covered by one turn of a texture: about 2 cm to the pixel, for all of them.
const SPAN := {
	"log": Vector2(2.56, 0.45), "chink": Vector2(1.28, 0.06), "floor": Vector2(2.56, 0.88), "roof": Vector2(2.56, 0.96), "beam": Vector2(2.4, 0.6), "pine": Vector2(1.2, 0.6),
	"stone": Vector2(2.2, 1.1), "rock": Vector2(1.0, 1.0), "slab": Vector2(1.5, 1.5), "ash": Vector2(1.0, 0.5),
	"wool": Vector2(0.64, 0.64), "blanket": Vector2(0.80, 0.80), "bark": Vector2(0.9, 0.45), "split": Vector2(0.9, 0.45),
}

const CARDS: Array[String] = ["RACE", "TIME", "TRICKS", "GATES", "TRAINING", "VERSUS", "CHAMPIONSHIP"]

static var _cache := {}
static var _words: Array[Image] = []      # The names on the cards, lettered.


static func get_tex(name: String) -> ImageTexture:
	if not _cache.has(name):
		_cache[name] = _paint(name).texture()
	return _cache[name]


## Paints the room's textures side by side, on as many threads as there are.
static func prepare() -> void:
	var cards: Array[String] = []
	for i in CARDS.size():
		cards.append("card%d" % i)
	_letter()
	var todo := (ROOM + HutPrints.NAMES + cards).filter(func(n: String) -> bool: return not _cache.has(n))
	if todo.is_empty():
		return
	var done: Array[Paint] = []
	done.resize(todo.size())
	var job := WorkerThreadPool.add_group_task(func(i: int) -> void: done[i] = _paint(todo[i]), todo.size(), -1, true, "hut textures")
	WorkerThreadPool.wait_for_group_task_completion(job)
	for i in todo.size():
		_cache[todo[i]] = done[i].texture()


## The lettering has textures of its own, so it is not for the threads.
static func _letter() -> void:
	if _words.is_empty():
		var ramp: Array[Color] = [BONE, BONE, BONE]
		for i in CARDS.size():
			_words.append(BitFont.image(CARDS[i], BitFont.SMALL if i == 4 else BitFont.MED, ramp))


static func _paint(name: String) -> Paint:
	match name:
		"chink": return _chink()
		"end": return _end()
		"cut": return _cut()
		"bark": return _bark()
		"split": return _split()
		"rock": return _rock()
		"ash": return _ash()
		"coal": return _coal()
		"ski": return _ski()
		"crate": return _crate()
		"floor": return _floor()
		"roof": return _roof()
		"beam": return _beam()
		"pine": return _pine()
		"table": return _table()
		"stone": return _stone()
		"slab": return _slab()
		"rug": return _rug()
		"fringe": return _fringe()
		"mat": return _mat()
		"blanket": return _blanket()
		"coat": return _coat()
		"plain": return _plain()
		"chain": return _chain()
		"cork": return _cork()
		"snow": return _snow()
		"wool": return _wool()
	if name.begins_with("log"):
		return _log(name.substr(3).to_int())
	if name.begins_with("card"):
		return _card(name.substr(4).to_int())
	return HutPrints.paint(name)


## Darkens a crack along `y`, wandering, thin at both ends, with a lit lower lip.
static func _crack(p: Paint, x: int, y: float, long: int, deep: float, sd: int, drift := 0.0) -> void:
	for i in long:
		var at := y + drift * i / long + (Textures.tile_noise(i / 9.0, 0.5, 64, 4, sd) - 0.5) * 3.0
		var a := minf(1.0, minf(i, long - i) / (long * 0.22)) * deep
		p.dot(x + i, roundi(at), Color(0.10, 0.06, 0.04), a)
		p.dot(x + i, roundi(at) + 1, Color(1.0, 0.92, 0.75), a * 0.16)


## Five kinds of log, 2.56 m of each. The wall shades them, so any of them can be
## turned end over end. Knots are [x, y, size]; cracks [x, y, length, depth].
const LOGS: Array[Dictionary] = [
	{pale = Color(0.85, 0.69, 0.45), dark = Color(0.60, 0.44, 0.27), knots = [], cracks = [[18, 11, 46, 0.55]]},
	{pale = Color(0.86, 0.68, 0.42), dark = Color(0.56, 0.38, 0.21), knots = [Vector3(30, 12, 3.6), Vector3(97, 22, 2.2)], cracks = [[52, 18, 34, 0.5]]},
	{pale = Color(0.77, 0.65, 0.46), dark = Color(0.53, 0.42, 0.29), knots = [], cracks = [[4, 20, 62, 0.8], [80, 9, 34, 0.55]]},
	{pale = Color(0.82, 0.63, 0.38), dark = Color(0.52, 0.34, 0.19), knots = [Vector3(66, 17, 4.6)], cracks = [[72, 17, 26, 0.6], [6, 7, 30, 0.45]]},
	{pale = Color(0.87, 0.72, 0.49), dark = Color(0.62, 0.47, 0.30), knots = [Vector3(14, 21, 1.8), Vector3(20, 9, 1.5), Vector3(108, 13, 2.6)], cracks = []},
]


static func _log(n: int) -> Paint:
	var kind := LOGS[n]
	var pale: Color = kind.pale
	var dark: Color = kind.dark
	var p := Paint.new(128, 32, pale, 201 + n * 11)
	var sd := 202 + n * 11
	for y in 32:
		for x in 128:
			var line := float(y)
			for k: Vector3 in kind.knots:       # the grain parts round a knot
				var far := fposmod(x - k.x + 64.0, 128.0) - 64.0
				var up := y - k.y
				line -= signf(up) * k.z * exp(-far * far / (k.z * k.z * 6.0)) * exp(-absf(up) / (k.z * 1.6))
			var grain := Textures.tile_noise(x / 32.0, line / 2.3, 4, 64, sd) * 0.62 + Textures.tile_noise(x / 8.0, line / 1.1, 16, 64, sd + 1) * 0.38
			var c := pale.lerp(dark, smoothstep(0.18, 0.88, grain))
			c = c.darkened(0.16 * smoothstep(0.55, 0.9, Textures.tile_noise(x / 21.3, y / 9.0, 6, 8, sd + 2)))    # weathered patches
			for k: Vector3 in kind.knots:
				var d := Vector2((fposmod(x - k.x + 64.0, 128.0) - 64.0) / 1.2, y - k.y).length() / k.z
				if d < 1.0:
					c = Color(0.46, 0.27, 0.14).lerp(Color(0.24, 0.13, 0.08), absf(sin(d * 4.6)) if d > 0.35 else 1.0)
				elif d < 1.5:
					c = c.lerp(Color(0.44, 0.27, 0.15), (1.5 - d) * 1.3)
			p.dot(x, y, c)
	for q: Array in kind.cracks:
		_crack(p, q[0], q[1], q[2], q[3], sd + q[0])
	return p


## Moss and lime packed between the logs: pale, lumpy, ragged where it meets them.
static func _chink() -> Paint:
	var p := Paint.new(64, 16, Color(0.62, 0.58, 0.51), 222)
	for y in 16:
		for x in 64:
			var lump := Textures.tile_noise(x / 5.33, y / 4.0, 12, 4, 223)
			var edge := absf(y - 7.5) / 7.5 + (Textures.tile_noise(x / 2.67, y / 8.0, 24, 2, 224) - 0.5) * 0.5
			var c := Color(0.62, 0.59, 0.53).lerp(Color(0.86, 0.83, 0.76), lump)
			p.dot(x, y, c.lerp(Color(0.13, 0.09, 0.06), smoothstep(0.62, 1.0, edge)))
	return p


const ENDS := 3        ## Sawn ends on a side of the "end" texture.


## Nine sawn log ends: rings round a heart that is never quite in the middle,
## bark outside, and the cracks they get as they dry. The table is one of them, big.
static func _end() -> Paint:
	var p := Paint.new(64, 64, Color(0.16, 0.10, 0.06), 204)
	var rng := RandomNumberGenerator.new()
	rng.seed = 204
	var cell := 64.0 / ENDS
	for n in ENDS * ENDS:
		var mid := Vector2(n % ENDS + 0.5, n / ENDS + 0.5) * cell - Vector2(0.5, 0.5)
		var heart := mid + Vector2(rng.randf_range(-1.6, 1.6), rng.randf_range(-1.6, 1.6))
		var pale: Color = [Color(0.86, 0.70, 0.46), Color(0.80, 0.60, 0.36), Color(0.76, 0.66, 0.50), Color(0.84, 0.62, 0.40)][rng.randi_range(0, 3)]
		var dark := pale.darkened(0.42)
		var pace := rng.randf_range(1.7, 2.3)
		for y in range(floori(mid.y - cell * 0.5), ceili(mid.y + cell * 0.5) + 1):
			for x in range(floori(mid.x - cell * 0.5), ceili(mid.x + cell * 0.5) + 1):
				var q := Vector2(x, y)
				var out := q.distance_to(mid) / (cell * 0.5)
				var ring := q.distance_to(heart) + 1.0 * Textures.tile_noise(x / 5.0, y / 5.0, 32, 32, 205 + n)
				var c := pale.lerp(dark, 0.5 + 0.5 * sin(ring * pace))
				c = c.lerp(Color(0.62, 0.40, 0.22), 0.55 * smoothstep(5.0, 1.5, ring))     # red heartwood
				if out > 0.86:
					c = Color(0.20, 0.13, 0.085)
				if out < 1.12 and y >= 0 and y < 64 and x >= 0 and x < 64:
					p.dot(x, y, c)
		for i in rng.randi_range(1, 3):
			var a := rng.randf() * TAU
			p.line(heart, heart + Vector2(cos(a), sin(a)) * cell * rng.randf_range(0.22, 0.42), Color(0.18, 0.10, 0.06), 0.8)
	return p


## End of a squared timber: rings curving across it, split from the heart.
static func _cut() -> Paint:
	var p := Paint.new(32, 32, Color(0.5, 0.36, 0.22), 206)
	for y in 32:
		for x in 32:
			var d := Vector2(x - 12.0, y - 21.0).length() + 1.6 * Textures.tile_noise(x / 6.4, y / 6.4, 5, 5, 207)
			var c := Color(0.62, 0.46, 0.29).lerp(Color(0.38, 0.25, 0.15), 0.5 + 0.5 * sin(d * 1.55))
			p.dot(x, y, c.darkened(0.25 * Textures.tile_noise(x / 2.0, y / 2.0, 16, 16, 208)))
	p.line(Vector2(12, 21), Vector2(25, 6), Color(0.12, 0.07, 0.05), 0.85)
	p.line(Vector2(12, 21), Vector2(3, 27), Color(0.12, 0.07, 0.05), 0.7)
	p.line(Vector2(12, 21), Vector2(5, 9), Color(0.12, 0.07, 0.05), 0.5)
	return p


## Bark: long broken plates with dark furrows between them.
static func _bark() -> Paint:
	var p := Paint.new(64, 32, Color(0.3, 0.22, 0.16), 209)
	for y in 32:
		for x in 64:
			var wander := 2.2 * Textures.tile_noise(x / 8.0, y / 8.0, 8, 4, 210)
			var furrow := absf(fposmod((y + wander) / 5.33, 1.0) - 0.5) * 2.0
			var plate := Textures.tile_noise(x / 5.33 + floorf((y + wander) / 5.33) * 3.7, 0.5, 12, 1, 211)
			var c := Color(0.46, 0.37, 0.29).lerp(Color(0.60, 0.51, 0.42), Textures.tile_noise(x / 3.2, y / 3.2, 20, 10, 212))
			p.dot(x, y, c.lerp(Color(0.12, 0.08, 0.06), maxf(smoothstep(0.62, 0.95, furrow), smoothstep(0.78, 0.92, plate))))
	return p


## Freshly split wood: pale, stringy, torn along the grain.
static func _split() -> Paint:
	var p := Paint.new(64, 32, Color(0.8, 0.6, 0.4), 213)
	for y in 32:
		for x in 64:
			var grain := Textures.tile_noise(x / 21.3, y / 1.2, 3, 27, 214) * 0.6 + Textures.tile_noise(x / 6.4, y / 1.0, 10, 32, 215) * 0.4
			p.dot(x, y, Color(0.90, 0.74, 0.50).lerp(Color(0.56, 0.38, 0.22), smoothstep(0.25, 0.85, grain)))
	return p


## Four sawn slats, cheap spruce gone brown, nailed at both ends.
static func _crate() -> Paint:
	var p := Paint.new(32, 32, Color(0.62, 0.48, 0.32), 271)
	for y in 32:
		var strip := y / 8
		for x in 32:
			var grain := Textures.tile_noise(x / 16.0, y / 1.6, 2, 20, 272 + strip) * 0.6 + Textures.tile_noise(x / 4.0, y / 1.0, 8, 32, 276) * 0.4
			var c: Color = [Color(0.78, 0.63, 0.44), Color(0.70, 0.58, 0.42), Color(0.80, 0.62, 0.40), Color(0.68, 0.54, 0.40)][strip]
			c = c.lerp(Color(0.40, 0.29, 0.19), smoothstep(0.25, 0.9, grain))
			if y % 8 == 0:
				c = c.lightened(0.16)
			elif y % 8 == 7:
				c = c.darkened(0.34)
			p.dot(x, y, c)
		if y % 8 == 2 or y % 8 == 5:
			for x: int in [1, 30]:
				p.dot(x, y, Color(0.13, 0.11, 0.11))
				p.dot(x, y + 1, Color(0.34, 0.19, 0.11), 0.7)       # rust
	_knot(p, 12, 11, 1.8)
	_knot(p, 21, 28, 1.6)
	_crack(p, 15, 3, 14, 0.7, 277)
	_crack(p, 2, 20, 12, 0.6, 278)
	return p


const STRIPS := 4      ## Boards painted side by side on "floor" and "roof".


## Four floorboards, scrubbed grey, with a joist and its nails every 64 cm. The
## gaps between boards are painted, so they fade with distance and do not crawl.
static func _floor() -> Paint:
	var p := Paint.new(128, 64, Color(0.44, 0.38, 0.32), 248)
	for y in 64:
		var strip := y / 16
		var v := y % 16
		for x in 128:
			var grain := Textures.tile_noise(x / 25.6, y / 1.7, 5, 38, 249 + strip) * 0.62 + Textures.tile_noise(x / 6.4, y / 1.0, 20, 64, 254) * 0.38
			var c: Color = [Color(0.66, 0.58, 0.49), Color(0.60, 0.54, 0.47), Color(0.68, 0.58, 0.46), Color(0.58, 0.52, 0.46)][strip]
			c = c.lerp(Color(0.33, 0.27, 0.22), smoothstep(0.22, 0.88, grain))
			if v == 0 or v == 15:
				c = Color(0.075, 0.055, 0.045)
			elif v == 1:
				c = c.lightened(0.10)
			elif v == 14:
				c = c.darkened(0.25)
			p.dot(x, y, c)
		if v == 4 or v == 11:
			for j in 4:
				p.dot(j * 32 + 1, y, Color(0.10, 0.09, 0.09))
				p.dot(j * 32 + 2, y, Color(0.22, 0.17, 0.14), 0.5)
				if (j + strip) % 2:
					p.dot(j * 32 + 30, y, Color(0.12, 0.10, 0.10))
	_knot(p, 44, 7, 2.4)
	_knot(p, 109, 40, 2.0)
	_crack(p, 0, 23, 30, 0.8, 255)
	_crack(p, 70, 53, 40, 0.65, 256, 2.0)
	return p


## Four roof boards, rough from the saw and brown with smoke.
static func _roof() -> Paint:
	var p := Paint.new(128, 64, Color(0.40, 0.30, 0.22), 257)
	for y in 64:
		var strip := y / 16
		var v := y % 16
		for x in 128:
			var grain := Textures.tile_noise(x / 18.3, y / 2.0, 7, 32, 258 + strip) * 0.7 + Textures.tile_noise(x / 4.0, y / 1.3, 32, 49, 263) * 0.3
			var c: Color = [Color(0.56, 0.43, 0.31), Color(0.50, 0.40, 0.30), Color(0.58, 0.42, 0.28), Color(0.48, 0.37, 0.28)][strip]
			c = c.lerp(Color(0.27, 0.195, 0.145), smoothstep(0.2, 0.9, grain))
			if strip != 1 and (x + y / 3) % 5 == 0:       # the marks of the saw
				c = c.darkened(0.10)
			if v == 0 or v == 15:
				c = Color(0.06, 0.045, 0.035)
			elif v == 14:
				c = c.darkened(0.3)
			p.dot(x, y, c)
	_knot(p, 22, 24, 2.6)
	_knot(p, 90, 7, 2.0)
	_knot(p, 61, 57, 2.2)
	_crack(p, 34, 40, 44, 0.7, 264, 2.0)
	return p


static func _knot(p: Paint, cx: int, cy: int, r: float) -> void:
	for y in range(-3, 4):
		for x in range(-5, 6):
			var d := Vector2(x / 1.4, y).length() / r
			if d < 1.0:
				p.dot(cx + x, cy + y, Color(0.20, 0.12, 0.08), 0.9 - 0.45 * absf(d - 0.4))


## Old beams, dark with smoke: squared with an adze, which leaves rows of shallow
## scoops, and split along the grain since.
static func _beam() -> Paint:
	var p := Paint.new(128, 32, Color(0.28, 0.21, 0.15), 209)
	for y in 32:
		for x in 128:
			var grain := Textures.tile_noise(x / 32.0, y / 2.0, 4, 16, 210) * 0.65 + Textures.tile_noise(x / 10.67, y / 1.0, 12, 32, 211) * 0.35
			var c := Color(0.43, 0.335, 0.25).lerp(Color(0.19, 0.135, 0.10), smoothstep(0.2, 0.85, grain))
			var row := y / 8
			var scoop := fposmod((x + row * 7 + 3.0 * Textures.tile_noise(x / 16.0, row, 8, 4, 212)) / 12.8, 1.0)
			c = c * (1.0 + 0.30 * (0.5 - scoop) * smoothstep(0.35, 0.7, Textures.tile_noise(x / 25.6, row * 1.7, 5, 8, 213)))
			p.dot(x, y, Color(c, 1.0))
	_crack(p, 8, 6, 58, 0.9, 214, 3.0)
	_crack(p, 74, 21, 46, 0.85, 215, -4.0)
	_crack(p, 40, 27, 30, 0.7, 216)
	return p


## Planed pine for frames, benches and shelves. Pale, so that it takes a stain.
static func _pine() -> Paint:
	var p := Paint.new(64, 32, Color(0.62, 0.50, 0.36), 217)
	for y in 32:
		for x in 64:
			var grain := Textures.tile_noise(x / 32.0, y / 2.0, 2, 16, 218) * 0.6 + Textures.tile_noise(x / 8.0, y / 1.0, 8, 32, 219) * 0.4
			p.dot(x, y, Color(0.74, 0.61, 0.45).lerp(Color(0.46, 0.35, 0.24), smoothstep(0.2, 0.85, grain)))
	_crack(p, 12, 11, 26, 0.45, 220)
	return p


## The top of the table: one slice of a big old spruce, split from the edge to the
## heart, ringed by mugs.
static func _table() -> Paint:
	var p := Paint.new(64, 64, Color(0.6, 0.44, 0.28), 245)
	for y in 64:
		for x in 64:
			var d := Vector2(x - 28.5, y - 33.5).length() + 2.6 * Textures.tile_noise(x / 10.67, y / 10.67, 6, 6, 246)
			var c := Color(0.80, 0.63, 0.42).lerp(Color(0.52, 0.36, 0.22), 0.5 + 0.5 * sin(d * 1.15 + 0.02 * d * d))
			c = c.lerp(Color(0.56, 0.34, 0.19), 0.5 * smoothstep(13.0, 4.0, d))
			p.dot(x, y, c.darkened(0.20 * Textures.tile_noise(x / 2.0, y / 2.0, 32, 32, 247)))
	for q: Array in [[28, 33, 60, 14, 0.95], [28, 34, 60, 15, 0.8], [28, 33, 8, 40, 0.7], [28, 33, 33, 56, 0.55], [30, 28, 24, 10, 0.45]]:
		p.line(Vector2(q[0], q[1]), Vector2(q[2], q[3]), Color(0.13, 0.08, 0.05), q[4])
	for q: Array in [[46, 42, 3.4], [44, 45, 3.4], [16, 24, 3.2]]:       # where mugs have stood
		for i in 26:
			var a := TAU * i / 26.0
			if i % 13 < 11:
				p.dot(q[0] + roundi(cos(a) * q[2]), q[1] + roundi(sin(a) * q[2]), Color(0.24, 0.14, 0.08), 0.55)
	return p


const GREY := [Color(0.40, 0.40, 0.41), Color(0.64, 0.62, 0.59), Color(0.50, 0.40, 0.32), Color(0.40, 0.45, 0.52), Color(0.56, 0.52, 0.45)]


## Field stones set in dark mortar, 2.2 m of wall.
static func _stone() -> Paint:
	return _stones(128, 64, 10, 7, 211)


## Bigger flat stones for the hearth.
static func _slab() -> Paint:
	return _stones(64, 64, 3, 3, 212)


static func _stones(w: int, h: int, nx: int, ny: int, sd: int) -> Paint:
	var p := Paint.new(w, h, Color(0.4, 0.38, 0.36), sd)
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var seeds := PackedVector2Array()
	var tones: Array[Color] = []
	for gy in ny:
		for gx in nx:
			seeds.append(Vector2(gx + rng.randf_range(0.15, 0.85) + (0.5 if gy % 2 else 0.0), gy + rng.randf_range(0.25, 0.75)))
			tones.append((GREY[rng.randi_range(0, 4)] as Color).lerp(GREY[rng.randi_range(0, 1)], rng.randf() * 0.7) * rng.randf_range(0.80, 1.10))
	var pitch := Vector2(float(w) / nx, float(h) / ny)
	for y in h:
		for x in w:
			var cell := Vector2i(floori(x / pitch.x), floori(y / pitch.y))
			var a := 1e9
			var b := 1e9
			var who := 0
			var top := 0.0
			for j in range(-1, 2):
				for i in range(-2, 2):       # every other row is shifted
					var g := Vector2i(posmod(cell.x + i, nx), posmod(cell.y + j, ny))
					var n := g.y * nx + g.x
					var at := (seeds[n] + Vector2(cell.x + i - g.x, cell.y + j - g.y)) * pitch
					var dy := y - at.y
					var d := Vector2(x - at.x, dy * 1.25).length()
					if d < a:
						b = a
						a = d
						who = n
						top = -dy
					elif d < b:
						b = d
			var c := tones[who]
			c = c.lightened(clampf(top * 0.030, 0.0, 0.18)) if top > 0.0 else c.darkened(clampf(-top * 0.055, 0.0, 0.32))
			c = c.darkened(0.30 * Textures.tile_noise(x / 2.0, y / 2.0, w / 2, h / 2, sd + 1))
			p.dot(x, y, c.lerp(Color(0.10, 0.085, 0.08), 1.0 - smoothstep(0.6, 2.4, b - a)))
	return p


## The face of one stone, without mortar: for those that stand out of the wall.
static func _rock() -> Paint:
	var p := Paint.new(64, 64, Color(0.6, 0.58, 0.56), 225)
	for y in 64:
		for x in 64:
			var n := Textures.tile_noise(x / 10.67, y / 8.0, 6, 8, 226) * 0.55 + Textures.tile_noise(x / 4.0, y / 3.2, 16, 20, 227) * 0.45
			var c := Color(0.42, 0.41, 0.41).lerp(Color(0.76, 0.74, 0.70), smoothstep(0.2, 0.8, n))
			c = c.lerp(Color(0.56, 0.46, 0.35), 0.5 * smoothstep(0.6, 0.85, Textures.tile_noise(x / 12.8, y / 12.8, 5, 5, 228)))
			p.dot(x, y, c.darkened(0.22 * Textures.tile_noise(x / 1.6, y / 1.6, 40, 40, 229)))
	_crack(p, 10, 14, 24, 0.5, 230, 9.0)
	_crack(p, 38, 44, 20, 0.45, 231, -7.0)
	return p


## Wood ash, with bits of charcoal in it.
static func _ash() -> Paint:
	var p := Paint.new(64, 32, Color(0.6, 0.58, 0.56), 232)
	for y in 32:
		for x in 64:
			var n := Textures.tile_noise(x / 6.4, y / 6.4, 10, 5, 233) * 0.6 + Textures.tile_noise(x / 2.0, y / 2.0, 32, 16, 234) * 0.4
			var c := Color(0.40, 0.38, 0.37).lerp(Color(0.80, 0.78, 0.76), n)
			p.dot(x, y, Color(0.09, 0.08, 0.08) if Textures.tile_noise(x / 1.6, y / 1.6, 40, 20, 235) > 0.86 else c)
	return p


## Shines by itself. The top half is a bed of coals, the lower half a log burnt
## into black squares, still glowing down the cracks.
static func _coal() -> Paint:
	var p := Paint.new(64, 64, Color.BLACK, 236)
	for y in 64:
		for x in 64:
			var heat: float
			if y < 32:
				var lump := absf(Textures.tile_noise(x / 5.33, y / 5.33, 12, 6, 237) - 0.5) * 2.0
				heat = smoothstep(0.42, 0.02, lump) * (0.55 + 0.6 * Textures.tile_noise(x / 10.67, y / 10.67, 6, 3, 238))
			else:
				var wx := x + 2.0 * Textures.tile_noise(x / 4.0, y / 4.0, 16, 16, 239)
				var wy := y + 2.0 * Textures.tile_noise(x / 4.0, y / 4.0, 16, 16, 240)
				var edge := minf(minf(fposmod(wx, 8.0), 8.0 - fposmod(wx, 8.0)), minf(fposmod(wy, 5.33), 5.33 - fposmod(wy, 5.33)))
				heat = smoothstep(1.1, 0.0, edge) * smoothstep(0.35, 0.75, Textures.tile_noise(x / 12.8, y / 8.0, 5, 8, 241))
			var c := Color(0.075, 0.055, 0.05).lerp(Color(0.17, 0.14, 0.13), Textures.tile_noise(x / 2.0, y / 2.0, 32, 32, 242) * 0.7)
			c = c.lerp(Color(0.85, 0.20, 0.02), smoothstep(0.1, 0.5, heat)).lerp(Color(1.0, 0.72, 0.22), smoothstep(0.5, 1.0, heat))
			p.dot(x, y, c)
	return p


## An old wooden ski, tail to tip: red lacquer worn through to the ash, a cream
## stripe, black edges and its maker's badge.
static func _ski() -> Paint:
	var p := Paint.new(128, 16, Color(0.66, 0.13, 0.09), 243)
	p.rect(0, 0, 128, 2, Color(0.12, 0.09, 0.08))
	p.rect(0, 14, 128, 2, Color(0.12, 0.09, 0.08))
	p.rect(0, 6, 128, 4, Color(0.90, 0.82, 0.62))
	p.rect(0, 7, 128, 1, Color(0.42, 0.10, 0.07))
	p.rect(96, 2, 14, 12, Color(0.10, 0.20, 0.42))
	p.rect(100, 4, 6, 8, Color(0.92, 0.84, 0.62))
	p.rect(102, 6, 2, 4, Color(0.66, 0.13, 0.09))
	for y in 16:
		for x in 128:
			if Textures.tile_noise(x / 8.0, y / 2.0, 16, 8, 244) > 0.74:
				p.dot(x, y, Color(0.74, 0.55, 0.34), 0.75)
	p.grime(0, 0, 128, 16, Vector2(6, 4), 0.4)
	return p


## Woven rug: bold zigzag bands inside a dark border. The left half is as it was
## bought; the right half has been walked on for thirty winters.
static func _rug() -> Paint:
	var p := Paint.new(64, 64, Color(0.52, 0.09, 0.08), 214)
	var band := [Color(0.62, 0.11, 0.09), Color(0.08, 0.16, 0.30), Color(0.80, 0.70, 0.50), Color(0.08, 0.16, 0.30), Color(0.62, 0.11, 0.09), Color(0.78, 0.36, 0.08), Color(0.09, 0.23, 0.15), Color(0.78, 0.36, 0.08)]
	for y in 64:
		for x in 64:
			var z := absi((x % 16) - 8)
			var c: Color = band[posmod((y + z) / 4, 8)]
			var edge := mini(y, 63 - y)
			if edge < 5:
				c = Color(0.07, 0.10, 0.16) if edge != 2 else Color(0.72, 0.60, 0.40)
			if x >= 32:
				var worn := smoothstep(15.0, 4.0, absf(x - 47.5)) * smoothstep(0, 9, edge + 2) + 0.9 * (Textures.tile_noise(x / 5.33, y / 5.33, 12, 12, 215) - 0.5)
				c = c.lerp(Color(0.50, 0.42, 0.34), 0.66 * clampf(worn, 0.0, 1.0) * smoothstep(16.0, 13.0, absf(x - 47.5)))
			if (x + y) % 2 == 0:
				c = c.darkened(0.16)
			p.dot(x, y, c)
	p.grime(0, 0, 64, 64, Vector2(7, 7), 0.35)
	return p


## Knotted tassels, clear between them.
static func _fringe() -> Paint:
	var p := Paint.new(32, 16, Color(0.74, 0.66, 0.50, 0.0), 279)
	for x in 32:
		var n := x % 4
		var long := 15 - (x / 4 * 5 % 4)
		if n < 3:
			p.rect(x, 0, 1, long, Color(0.86, 0.78, 0.60) if n else Color(0.62, 0.52, 0.38))
	p.rect(0, 0, 32, 2, Color(0.80, 0.70, 0.52))
	for x in range(0, 32, 4):
		p.rect(x, 4, 3, 1, Color(0.46, 0.36, 0.25))
	return p


## Two links of chain, one seen flat and one edge on. They nearly fill the
## picture, so that from far off there is still a line.
static func _chain() -> Paint:
	var p := Paint.new(8, 24, Color(0.5, 0.5, 0.5, 0.0), 280)
	for y in 16:
		for x in 8:
			var d := Vector2(x - 3.5, maxf(absf(y - 7.5) - 4.0, 0.0)).length()
			if d < 4.2 and d > 1.2:
				p.dot(x, y, Color(0.96, 0.94, 0.92) if x < 4 else Color(0.62, 0.60, 0.60))
	for y: int in [0, 1, 2, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23]:
		p.rect(2, y, 4, 1, Color(0.80, 0.78, 0.76))
	return p


## Coconut matting, with a darker border worn away where people stand.
static func _mat() -> Paint:
	var p := Paint.new(64, 32, Color(0.55, 0.43, 0.28), 265)
	for y in 32:
		for x in 64:
			var c := Color(0.62, 0.49, 0.32).lerp(Color(0.36, 0.27, 0.17), Textures.tile_noise(x / 1.6, y / 1.6, 40, 20, 266))
			if minf(minf(x, 63 - x), minf(y, 31 - y)) in [2.0, 3.0]:
				c = Color(0.16, 0.17, 0.20).lerp(c, 0.75 * smoothstep(0.35, 0.7, Textures.tile_noise(x / 8.0, y / 8.0, 8, 4, 267)))
			p.dot(x, y, c.darkened(0.35 * smoothstep(20.0, 4.0, Vector2(x - 32, (y - 16) * 1.6).length())))
	return p


## An old point blanket: cream wool with four broad stripes at each end.
static func _blanket() -> Paint:
	var p := Paint.new(32, 64, Color(0.86, 0.80, 0.66), 268)
	for q: Array in [[6, Color(0.10, 0.17, 0.33)], [13, Color(0.78, 0.55, 0.13)], [20, Color(0.62, 0.11, 0.09)], [27, Color(0.10, 0.30, 0.20)]]:
		p.rect(0, q[0], 32, 4, q[1])
	for y in 64:
		for x in 32:
			if (x + y) % 2:
				p._scale(x, y, 0.92)
	p.grime(0, 0, 32, 64, Vector2(5, 5), 0.30)
	return p


## Quilted nylon with creases in it, white so that the coats can be any colour.
static func _coat() -> Paint:
	var p := Paint.new(32, 32, Color(0.96, 0.96, 0.96), 269)
	for y: int in [7, 15, 23, 31]:
		p.rect(0, y, 32, 1, Color(0.62, 0.62, 0.64))
		p.rect(0, (y + 1) % 32, 32, 1, Color.WHITE)
	p.folds(0, 0, 32, 32, 9, 0.35)
	p.grime(0, 0, 32, 32, Vector2(4, 4), 0.25)
	return p


## Nearly white, a little worn: takes its colour from the vertices.
static func _plain() -> Paint:
	var p := Paint.new(32, 32, Color.WHITE, 215)
	p.grime(0, 0, 32, 32, Vector2(4, 4), 0.28)
	p.grime(0, 0, 32, 32, Vector2(1.5, 1.5), 0.12)
	return p


## Red and black check, for curtains and blankets.
static func _wool() -> Paint:
	var p := Paint.new(32, 32, Color(0.66, 0.10, 0.08), 221)
	for y in 32:
		for x in 32:
			var n := int(x % 16 < 8) + int(y % 16 < 8)
			var c := [Color(0.72, 0.12, 0.09), Color(0.36, 0.06, 0.06), Color(0.08, 0.06, 0.07)][n] as Color
			if x % 16 == 12 or y % 16 == 12:
				c = c.lerp(Color(0.90, 0.80, 0.55), 0.55)
			p.dot(x, y, c.darkened(0.10 * ((x + y) % 2)))
	p.grime(0, 0, 32, 32, Vector2(5, 5), 0.3)
	return p


static func _cork() -> Paint:
	var p := Paint.new(32, 32, Color(0.68, 0.48, 0.28), 216)
	p.grime(0, 0, 32, 32, Vector2(1.6, 1.6), 0.55)
	p.grime(0, 0, 32, 32, Vector2(8, 8), 0.3)
	return p


static func _snow() -> Paint:
	var p := Paint.new(32, 32, Color(0.95, 0.97, 1.0), 217)
	p.grime(0, 0, 32, 32, Vector2(5, 5), 0.16)
	return p


# --- The notices on the board --------------------------------------------

const PAPER: Array[Color] = [Color(0.76, 0.10, 0.08), Color(0.08, 0.22, 0.58), Color(0.92, 0.42, 0.06), Color(0.06, 0.32, 0.18), Color(0.90, 0.84, 0.68), Color(0.12, 0.12, 0.15)]
const BONE := Color(0.94, 0.90, 0.80)
const INK := Color(0.07, 0.07, 0.09)


## A screen-printed poster for one mode: a bold sign over its name.
static func _card(n: int) -> Paint:
	if n == 6:
		return _cup()
	var base := PAPER[n]
	var p := Paint.new(64, 80, base, 230 + n)
	p.rect(3, 3, 58, 54, base.lightened(0.10) if n != 4 else Color(0.97, 0.93, 0.80))
	match n:
		0:    # Race: a chequered flag
			p.line(Vector2(15, 8), Vector2(15, 54), BONE, 1.0, 2)
			for y in 24:
				for x in 36:
					var wave := int(2.5 * sin(x * 0.28))
					p.dot(17 + x, 11 + y + wave, BONE if (x / 6 + y / 6) % 2 else INK)
		1:    # Time attack: a stopwatch
			p.rect(29, 6, 6, 6, BONE)
			p.rect(26, 5, 12, 3, BONE)
			_disc(p, 32, 32, 20.0, BONE)
			_disc(p, 32, 32, 16.5, Color(0.96, 0.95, 0.90))
			for i in 12:
				var a := TAU * i / 12.0
				p.line(Vector2(32, 32) + Vector2(cos(a), sin(a)) * 13.0, Vector2(32, 32) + Vector2(cos(a), sin(a)) * 15.0, INK)
			p.line(Vector2(32, 32), Vector2(32, 20), Color(0.80, 0.10, 0.08), 1.0, 2)
			p.line(Vector2(32, 32), Vector2(41, 37), INK, 1.0, 2)
			_disc(p, 32, 32, 2.5, INK)
		2:    # Trick attack: off the lip and round
			for i in 40:
				var a := lerpf(2.5, 7.6, i / 39.0)
				_disc(p, 34 + int(cos(a) * 15.0), 26 + int(sin(a) * 15.0), 1.0 + i * 0.05, BONE)
			for i in 9:
				p.rect(43 - i, 34 + i, 1 + i * 2, 1, BONE)
			p.line(Vector2(20, 32), Vector2(47, 20), INK, 1.0, 4)
			for x in 26:
				p.rect(4 + x, 56 - x / 3, 1, 1 + x / 3, INK)
		3:    # Gates: a slalom line through the poles
			for i in 46:
				p.rect(31 + int(13.0 * sin(i * 0.17)), 9 + i, 3, 1, BONE)
			for g: Array in [[14, 12, 0], [44, 26, 1], [14, 40, 0]]:
				p.rect(g[0], g[1], 2, 14, INK)
				p.rect(g[0] + 2, g[1], 8, 6, Color(0.82, 0.12, 0.08) if g[2] == 0 else Color(0.16, 0.38, 0.86))
		4:    # Training: a rider's book of moves
			for i in 3:
				p.rect(9, 12 + i * 15, 9, 9, INK)
				p.rect(10, 13 + i * 15, 7, 7, Color(0.97, 0.93, 0.80))
				p.rect(22, 14 + i * 15, 30 - i * 6, 2, INK)
				p.rect(22, 18 + i * 15, 24 - i * 3, 2, Color(0.45, 0.42, 0.38))
				if i < 2:
					p.line(Vector2(10, 16 + i * 15), Vector2(13, 20 + i * 15), Color(0.80, 0.10, 0.08), 1.0, 2)
					p.line(Vector2(13, 20 + i * 15), Vector2(20, 10 + i * 15), Color(0.80, 0.10, 0.08), 1.0, 2)
		5:    # Versus: two boards crossed
			for q: Array in [[14, 50, Color(0.88, 0.14, 0.10)], [50, 14, Color(0.16, 0.38, 0.86)]]:
				p.line(Vector2(q[0], 9), Vector2(q[1], 52), BONE, 1.0, 10)
				p.line(Vector2(q[0], 10), Vector2(q[1], 51), q[2], 1.0, 7)
	p.rect(0, 58, 64, 22, INK)
	_letter()
	var word := _words[n].duplicate() as Image
	if word.get_width() > 62:
		word.resize(62, word.get_height(), Image.INTERPOLATE_BILINEAR)
	p.img.blend_rect(word, Rect2i(Vector2i.ZERO, word.get_size()), Vector2i(maxi((66 - word.get_width()) / 2, 1), 69 - word.get_height() / 2))
	p.grime(0, 0, 64, 80, Vector2(9, 9), 0.22)
	p.rect(0, 0, 64, 1, base.lightened(0.3))
	# Curled, thumbed corners.
	for i in 5:
		p.rect(0, 79 - i, 5 - i, 1, base.darkened(0.5))
	return p


## The championship's poster: a tall one, with the cup over the five slopes and
## its name running up the side.
static func _cup() -> Paint:
	var base := Color(0.07, 0.15, 0.36)
	var gold := Color(0.94, 0.70, 0.20)
	var p := Paint.new(48, 143, base, 236)
	p.rect(16, 3, 29, 137, base.lightened(0.08))
	# Rays behind the cup.
	for i in 9:
		var a := -PI + PI * i / 8.0
		p.line(Vector2(30, 40), Vector2(30, 40) + Vector2(cos(a), sin(a)) * 34.0, base.lightened(0.20), 1.0, 2)
	# Handles, bowl, stem and foot.
	for x: float in [21.0, 40.0]:
		for i in 14:
			var a := TAU * i / 14.0
			p.dot(int(x + cos(a) * 4.0), int(28 + sin(a) * 5.0), gold.darkened(0.15))
	for y in 22:
		var half := int(9.0 * sqrt(1.0 - pow(y / 22.0, 2.4))) + 1
		for x in range(-half, half + 1):
			p.dot(30 + x, 20 + y, gold.lightened(0.35) if x == -half + 3 else gold.darkened(0.30 * clampf(float(x) / half, 0.0, 1.0)))
	p.rect(20, 18, 21, 3, gold.lightened(0.25))
	p.rect(29, 41, 4, 8, gold.darkened(0.15))
	p.rect(24, 49, 14, 3, gold)
	p.rect(21, 52, 20, 5, INK)
	# A peak for each race, down to the finish.
	for i in 5:
		var top := 64 + i * 15
		var tint: Color = [Color(0.92, 0.42, 0.10), Color(0.70, 0.34, 0.62), Color(0.36, 0.70, 0.92), Color(0.20, 0.80, 0.66), BONE][i]
		for y in 11:
			p.rect(30 - y, top + y, y * 2 + 1, 1, tint.darkened(0.25) if y > 4 else BONE)
	p.rect(0, 0, 15, 143, INK)
	_letter()
	var word := _words[6].duplicate() as Image
	word.rotate_90(COUNTERCLOCKWISE)
	if word.get_height() > 137:
		word.resize(word.get_width(), 137, Image.INTERPOLATE_BILINEAR)
	p.img.blend_rect(word, Rect2i(Vector2i.ZERO, word.get_size()), Vector2i((15 - word.get_width()) / 2, (143 - word.get_height()) / 2))
	p.grime(0, 0, 48, 143, Vector2(9, 9), 0.18)
	p.rect(0, 0, 48, 1, base.lightened(0.3))
	for i in 5:
		p.rect(0, 142 - i, 5 - i, 1, base.darkened(0.5))
	return p


static func _disc(p: Paint, cx: int, cy: int, r: float, c: Color) -> void:
	for y in range(-int(r) - 1, int(r) + 2):
		for x in range(-int(r) - 1, int(r) + 2):
			if Vector2(x, y).length() <= r:
				p.dot(cx + x, cy + y, c)
