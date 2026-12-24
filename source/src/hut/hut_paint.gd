class_name HutPaint
extends RefCounted
## Everything painted for the hut: timber, stone, wool and paper, 32 to 64
## pixels a side like the rest of the game.

static var _cache := {}


static func get_tex(name: String) -> ImageTexture:
	if not _cache.has(name):
		var p: Paint
		match name:
			"log": p = _log()
			"end": p = _end()
			"plank": p = _plank()
			"beam": p = _beam()
			"stone": p = _stone()
			"slab": p = _slab()
			"rug": p = _rug()
			"plain": p = _plain()
			"cork": p = _cork()
			"snow": p = _snow()
			"mail": p = _mail()
			"wool": p = _wool()
			_:
				if name.begins_with("card"):
					p = _card(name.substr(4).to_int())
				else:
					p = _flag(name.substr(4))
		_cache[name] = p.texture()
	return _cache[name]


## One log, lit from above, dark where it meets the next. Tiles along its length.
static func _log() -> Paint:
	var p := Paint.new(64, 32, Color(0.62, 0.38, 0.19), 201)
	for y in 32:
		for x in 64:
			var grain := Textures.tile_noise(x / 16.0, y / 1.6, 4, 20, 202) * 0.7 + Textures.tile_noise(x / 5.0, y / 1.0, 13, 32, 203) * 0.3
			var c := Color(0.92, 0.62, 0.34).lerp(Color(0.56, 0.32, 0.16), grain)
			var edge := absf(y - 14.0) / 17.0
			c = c.darkened(0.55 * edge * edge)
			if y > 29 or y < 1:
				c = Color(0.10, 0.055, 0.035)
			p.dot(x, y, c)
	for k: Vector2i in [Vector2i(41, 15)]:
		for y in range(-3, 4):
			for x in range(-4, 5):
				var d := Vector2(x / 4.0, y / 3.0).length()
				if d < 1.0:
					p.dot(k.x + x, k.y + y, Color(0.30, 0.16, 0.08), 0.62 - 0.5 * absf(d - 0.4))
	return p


## Sawn end of a log, with rings.
static func _end() -> Paint:
	var p := Paint.new(32, 32, Color(0.16, 0.09, 0.05), 204)
	for y in 32:
		for x in 32:
			var d := Vector2(x - 15.5, y - 15.5).length() + 1.2 * Textures.tile_noise(x / 6.0, y / 6.0, 6, 6, 205)
			if d < 15.0:
				p.dot(x, y, Color(0.80, 0.58, 0.33).lerp(Color(0.58, 0.36, 0.18), 0.5 + 0.5 * sin(d * 2.1)).darkened(0.35 if d > 13.4 else 0.0))
	p.line(Vector2(15, 15), Vector2(24, 9), Color(0.25, 0.14, 0.08), 0.8)
	return p


static func _plank() -> Paint:
	var p := Paint.new(64, 64, Color(0.42, 0.25, 0.14), 206)
	for y in 64:
		for x in 64:
			var board := y / 16
			var gx := x + board * 23
			var grain := Textures.tile_noise(gx / 16.0, y / 1.5, 4, 43, 207 + board) * 0.75 + 0.25 * Textures.tile_noise(gx / 3.0, y / 2.0, 21, 32, 208)
			var c := Color(0.76, 0.50, 0.29).lerp(Color(0.44, 0.26, 0.15), grain).darkened(0.12 * (board % 3))
			if y % 16 == 0 or posmod(gx, 64) == 0:
				c = Color(0.08, 0.045, 0.03)
			elif y % 16 == 1:
				c = c.lightened(0.14)
			p.dot(x, y, c)
	for b in 4:
		for dx: int in [2, 62]:
			p.dot(dx - b * 23, b * 16 + 4, Color(0.06, 0.05, 0.05))
			p.dot(dx - b * 23, b * 16 + 12, Color(0.06, 0.05, 0.05))
	return p


static func _beam() -> Paint:
	var p := Paint.new(64, 32, Color(0.30, 0.18, 0.10), 209)
	for y in 32:
		for x in 64:
			var grain := Textures.tile_noise(x / 21.0, y / 1.8, 3, 18, 210)
			p.dot(x, y, Color(0.42, 0.25, 0.14).lerp(Color(0.17, 0.09, 0.05), grain))
	p.grime(0, 0, 64, 32, Vector2(3, 3), 0.3)
	return p


## River stones set in dark mortar.
static func _stone() -> Paint:
	return _stones(8, 7, Color(0.42, 0.38, 0.34), Color(0.66, 0.60, 0.52), 211)


## Bigger flat stones for the hearth.
static func _slab() -> Paint:
	return _stones(4, 4, Color(0.36, 0.33, 0.32), Color(0.58, 0.53, 0.48), 212)


static func _stones(nx: int, ny: int, dark: Color, pale: Color, sd: int) -> Paint:
	var p := Paint.new(64, 64, dark, sd)
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var seeds: Array[Vector3] = []
	for gy in ny:
		for gx in nx:
			seeds.append(Vector3((gx + (0.5 if gy % 2 else 0.0) + rng.randf_range(0.2, 0.8)) * 64.0 / nx, (gy + rng.randf_range(0.3, 0.7)) * 64.0 / ny, rng.randf()))
	for y in 64:
		for x in 64:
			var a := 1e9
			var b := 1e9
			var tone := 0.0
			var top := 0.0
			for q in seeds:
				var dx := fposmod(x - q.x + 32.0, 64.0) - 32.0
				var dy := fposmod(y - q.y + 32.0, 64.0) - 32.0
				var d := Vector2(dx, dy * 1.25).length()
				if d < a:
					b = a
					a = d
					tone = q.z
					top = -dy
				elif d < b:
					b = d
			var c := dark.lerp(pale, tone)
			if tone > 0.75:
				c = c.lerp(Color(0.52, 0.38, 0.28), 0.6)
			c = c.lightened(clampf(top * 0.035, 0.0, 0.2)) if top > 0.0 else c.darkened(clampf(-top * 0.06, 0.0, 0.35))
			c = c.darkened(0.35 * Textures.tile_noise(x / 2.0, y / 2.0, 32, 32, sd + 1))
			p.dot(x, y, c.lerp(Color(0.09, 0.075, 0.07), 1.0 - smoothstep(0.6, 2.4, b - a)))
	return p


## Woven rug: bold zigzag bands, fringe at the short ends.
static func _rug() -> Paint:
	var p := Paint.new(64, 64, Color(0.52, 0.09, 0.08), 214)
	var band := [Color(0.62, 0.11, 0.09), Color(0.08, 0.16, 0.30), Color(0.80, 0.70, 0.50), Color(0.08, 0.16, 0.30), Color(0.62, 0.11, 0.09), Color(0.78, 0.36, 0.08), Color(0.09, 0.23, 0.15), Color(0.78, 0.36, 0.08)]
	for y in 64:
		for x in 64:
			var z := absi((x % 16) - 8)
			var c: Color = band[posmod((y + z) / 4, 8)]
			if (x + y) % 2 == 0:
				c = c.darkened(0.16)
			p.dot(x, y, c)
	for x in 64:
		for y: int in [0, 1, 62, 63]:
			p.dot(x, y, Color(0.82, 0.75, 0.60) if x % 3 else Color(0.25, 0.15, 0.12))
	p.grime(0, 0, 64, 64, Vector2(7, 7), 0.35)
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


## Holiday postcards and snapshots, for tucking round the room.
static func _mail() -> Paint:
	var p := Paint.new(32, 32, Color(0.90, 0.86, 0.76), 218)
	p.rect(2, 2, 28, 18, Color(0.45, 0.62, 0.82))
	for x in range(2, 30):
		var top := 17 - int(9.0 * Textures.tile_noise(x / 5.0, 0.0, 9, 4, 219))
		p.rect(x, top, 1, 20 - top, Color(0.93, 0.95, 0.98) if top < 13 else Color(0.25, 0.32, 0.30))
	for y: int in [23, 26]:
		p.rect(3, y, 20, 1, Color(0.35, 0.30, 0.30), 0.7)
	return p


## Cloth pennant in one colour, with a pale band.
static func _flag(html: String) -> Paint:
	var p := Paint.new(32, 32, Color(html), 220)
	p.rect(0, 10, 32, 4, Color(0.90, 0.86, 0.76))
	p.folds(0, 0, 32, 32, 5, 0.35)
	return p


# --- The six notices on the board --------------------------------------------

const PAPER: Array[Color] = [Color(0.76, 0.10, 0.08), Color(0.08, 0.22, 0.58), Color(0.92, 0.42, 0.06), Color(0.06, 0.32, 0.18), Color(0.90, 0.84, 0.68), Color(0.12, 0.12, 0.15)]
const BONE := Color(0.94, 0.90, 0.80)
const INK := Color(0.07, 0.07, 0.09)


## A screen-printed poster for one mode: a bold sign over its name.
static func _card(n: int) -> Paint:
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
	var text := Array(String(["RACE", "TIME", "TRICKS", "GATES", "TRAINING", "VERSUS"][n]).split("|"))
	var ramp: Array[Color] = [BONE, BONE, BONE]
	var word := BitFont.image(text[0], BitFont.SMALL if n == 4 else BitFont.MED, ramp)
	if word.get_width() > 62:
		word.resize(62, word.get_height(), Image.INTERPOLATE_BILINEAR)
	p.img.blend_rect(word, Rect2i(Vector2i.ZERO, word.get_size()), Vector2i(maxi((66 - word.get_width()) / 2, 1), 69 - word.get_height() / 2))
	p.grime(0, 0, 64, 80, Vector2(9, 9), 0.22)
	p.rect(0, 0, 64, 1, base.lightened(0.3))
	# Curled, thumbed corners.
	for i in 5:
		p.rect(0, 79 - i, 5 - i, 1, base.darkened(0.5))
	return p


static func _disc(p: Paint, cx: int, cy: int, r: float, c: Color) -> void:
	for y in range(-int(r) - 1, int(r) + 2):
		for x in range(-int(r) - 1, int(r) + 2):
			if Vector2(x, y).length() <= r:
				p.dot(cx + x, cy + y, c)
