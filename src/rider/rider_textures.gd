class_name RiderTextures
extends RefCounted
## Paints a rider's outfit as small texture sheets, 32 or 64 pixels a side.
## Every limb wraps from its front (x = 0) round to the back (x = half way).
## Shading is painted in, as if copied from a photograph of real cloth.
## The last 4 x 4 block of each sheet is plain white, for flat-coloured parts.

const PLAIN := Rect2(0.97, 0.97, 0, 0)


static func make(c: Dictionary) -> Dictionary:
	return {
		torso = _torso(c), arm = _arm(c), fore = _fore(c), hips = _hips(c), thigh = _thigh(c),
		shin = _shin(c), boot = _boot(c), head = _head(c), board = _board(c),
	}


static func _done(p: Paint) -> ImageTexture:
	p.rect(p.w - 4, p.h - 4, 4, 4, Color.WHITE)
	return p.texture()


static func _dark(c: Color, by := 0.35) -> Color:
	return c.darkened(by)


## Soft cloth: broad folds, fine weave, a highlight down the front.
static func _cloth(p: Paint, amount: float, creases: int) -> void:
	p.grime(0, 0, p.w, p.h, Vector2(p.w / 5.0, p.h / 6.0), amount)
	p.folds(0, 1, p.w, p.h - 2, creases, amount * 0.9)
	p.grime(0, 0, p.w, p.h, Vector2(1.6, 1.6), 0.10)


static func _torso(c: Dictionary) -> ImageTexture:
	var p := Paint.new(64, 64, c.jacket, 3)
	# Pale shoulder yoke, square across the chest, dropping at the arms.
	for x in 64:
		var side := absf(sin(TAU * x / 64.0))       # 0 at front and back, 1 at the arms
		var y := 17 + int(13.0 * smoothstep(0.45, 0.95, side))
		p.rect(x, 0, 1, y, c.sleeve)
		p.rect(x, y, 1, 2, c.stripe)
	_cloth(p, 0.34, 15)
	p.round_off(0, 0, 64, 64, 0.24)
	# Stand-up collar and zip.
	p.rect(0, 0, 64, 7, _dark(c.jacket, 0.30))
	p.rect(0, 7, 64, 1, _dark(c.jacket, 0.65))
	p.rect(0, 0, 1, 60, _dark(c.jacket, 0.6))
	for y in range(8, 60, 2):
		p.dot(1, y, Color(0.70, 0.71, 0.74))
	# Slanted chest pocket on one side only, waist pockets on both.
	p.line(Vector2(6, 25), Vector2(11, 22), _dark(c.jacket, 0.6))
	p.line(Vector2(6, 26), Vector2(11, 23), (c.jacket as Color).lightened(0.25))
	for x: int in [7, 50]:
		p.rect(x, 47, 8, 1, _dark(c.jacket, 0.6))
		p.rect(x, 48, 8, 1, (c.jacket as Color).lightened(0.2))
	# Broken-peak mark across the back.
	for x in range(-10, 11):
		var top := 31 + absi(x) - (3 if x > 3 else 0)
		if x != 3:
			p.rect(32 + x, top, 1, 4, c.stripe if x > 3 else c.sleeve, 0.9)
	p.rect(0, 59, 64, 5, _dark(c.jacket, 0.45))
	return _done(p)


static func _arm(c: Dictionary) -> ImageTexture:
	var p := Paint.new(32, 32, c.sleeve, 5)
	_cloth(p, 0.36, 8)
	p.round_off(0, 0, 32, 32, 0.16)
	return _done(p)


## Sleeve in the top half, glove with a banded cuff in the bottom half.
static func _fore(c: Dictionary) -> ImageTexture:
	var p := Paint.new(32, 32, c.sleeve, 6)
	p.rect(0, 16, 32, 16, c.glove)
	_cloth(p, 0.36, 9)
	p.rect(0, 14, 32, 2, _dark(c.sleeve, 0.45))
	p.rect(0, 16, 32, 4, c.stripe)
	p.rect(0, 20, 32, 1, _dark(c.glove, 0.6))
	for x: int in [8, 13, 18, 23]:
		p.rect(x, 26, 1, 6, _dark(c.glove, 0.6))
	p.rect(9, 22, 13, 3, (c.glove as Color).lightened(0.12))
	return _done(p)


static func _hips(c: Dictionary) -> ImageTexture:
	var p := Paint.new(32, 32, c.pants, 7)
	_cloth(p, 0.42, 8)
	return _done(p)


## Trouser leg with one bold stripe down each outer seam.
static func _trousers(c: Dictionary, sd: int) -> Paint:
	var p := Paint.new(32, 32, c.pants, sd)
	for x: int in [7, 23]:
		p.rect(x, 0, 3, 32, c.stripe)
		p.rect(x - 1, 0, 1, 32, _dark(c.pants, 0.4))
		p.rect(x + 3, 0, 1, 32, _dark(c.pants, 0.4))
	_cloth(p, 0.46, 12)
	return p


static func _thigh(c: Dictionary) -> ImageTexture:
	return _done(_trousers(c, 8))


static func _shin(c: Dictionary) -> ImageTexture:
	var p := _trousers(c, 9)
	# Snow packed round the cuff.
	for x in 32:
		var up := 1 + int(4.0 * Textures.tile_noise(x / 3.2, 0.5, 10, 4, 91))
		p.rect(x, 32 - up, 1, up, Color(0.86, 0.89, 0.93), 0.75)
	p.round_off(0, 0, 32, 32, 0.12)
	return _done(p)


static func _boot(c: Dictionary) -> ImageTexture:
	var p := Paint.new(32, 32, c.boot, 10)
	p.grime(0, 0, 32, 32, Vector2(4, 4), 0.35)
	p.rect(-5, 0, 11, 20, _dark(c.boot, 0.45))
	for y in range(1, 20, 4):
		p.line(Vector2(-4, y), Vector2(4, y + 2), Color(0.85, 0.85, 0.84))
	p.rect(8, 8, 16, 3, _dark(c.boot, 0.5))
	p.rect(0, 26, 32, 6, Color(0.12, 0.12, 0.14))
	return _done(p)


## Face in the top 38 rows with the front quarter-turns stretched (see
## RiderModel._head), hat in the next 18, goggle lens in the last 8.
static func _head(c: Dictionary) -> ImageTexture:
	var p := Paint.new(64, 64, c.skin, 11)
	var skin: Color = c.skin
	var deep := skin.darkened(0.45).lerp(Color(0.40, 0.12, 0.06), 0.25)
	# Light from the upper left: one side of the face and the jaw fall away.
	for y in 38:
		for x in range(-26, 27):
			var turn := absf(x + 3) / 26.0
			p.dot(x, y, skin.lightened(0.10).lerp(deep, 0.75 * turn * turn + 0.35 * smoothstep(27.0, 38.0, y)))
	# Hair at the sides and back.
	for x in range(20, 45):
		for y in 34:
			var n := Textures.tile_noise(x / 1.6, y / 9.0, 40, 8, 92)
			if y < 30 + n * 6.0 and (absi(x - 32) < 10 or y < 20 + n * 8.0):
				p.dot(x, y, _dark(c.hair, 0.5).lerp((c.hair as Color).lightened(0.12), n))
	# Eye sockets, eyes and brows.
	for side: int in [-1, 1]:
		var cx := side * 7
		for y in range(-4, 5):
			for x in range(-5, 6):
				var d := Vector2(x / 5.5, y / 4.0).length()
				p.dot(cx + x, 17 + y, deep, 0.55 * clampf(1.2 - d, 0.0, 1.0))
		p.rect(cx - 2, 17, 5, 2, Color(0.88, 0.86, 0.83))
		p.rect(cx - 1, 17, 2, 2, Color(0.16, 0.10, 0.07))
		p.rect(cx - 3, 16, 7, 1, Color(0.18, 0.09, 0.06))
		p.rect(cx - 2, 19, 5, 1, deep, 0.6)
		p.line(Vector2(cx - side * 4, 13.5), Vector2(cx + side * 4, 12.4), _dark(c.hair, 0.45), 0.9, 2)
	# Nose: lit bridge, shaded side, nostrils.
	p.rect(-1, 14, 2, 9, skin.lightened(0.28), 0.8)
	p.rect(1, 15, 2, 8, deep, 0.5)
	p.rect(-3, 23, 6, 1, deep, 0.75)
	p.dot(-2, 24, deep.darkened(0.4))
	p.dot(2, 24, deep.darkened(0.4))
	# Mouth.
	p.rect(-5, 28, 10, 1, Color(0.36, 0.11, 0.09))
	p.rect(-3, 27, 6, 1, Color(0.66, 0.33, 0.28))
	p.rect(-4, 29, 8, 1, Color(0.76, 0.42, 0.36))
	p.rect(-3, 31, 6, 1, deep, 0.45)
	p.grime(0, 0, 64, 38, Vector2(2.4, 2.4), 0.10)
	p.rect(0, 0, 64, 11, Color(0.05, 0.04, 0.05), 0.55)   # shadow under the hat
	match c.get("head", "beanie"):
		"helmet":    # hard shell: broad stripe, bright rim, a shine near the top
			p.rect(0, 38, 64, 18, c.hat)
			p.rect(0, 38, 64, 5, (c.hat as Color).lightened(0.30))
			p.rect(0, 47, 64, 3, Color(0.10, 0.10, 0.12))
			p.rect(0, 53, 64, 3, Color(0.10, 0.10, 0.12))
			p.grime(0, 38, 64, 18, Vector2(9, 6), 0.15)
		"band":      # hair above a wide knitted headband
			for y in range(38, 56):
				for x in 64:
					var n := Textures.tile_noise(x / 1.6, y / 9.0, 40, 8, 93)
					p.dot(x, y, _dark(c.hair, 0.4).lerp((c.hair as Color).lightened(0.18), n))
			p.rect(0, 48, 64, 8, c.hat)
			p.rect(0, 50, 64, 3, c.stripe if c.stripe != c.hat and (c.stripe as Color).get_luminance() < 0.8 else c.jacket)
			p.grime(0, 48, 64, 8, Vector2(4, 4), 0.3)
		_:           # beanie: ribbed turn-up with two uneven bands
			p.rect(0, 38, 64, 18, c.hat)
			p.rect(0, 44, 64, 1, c.stripe)
			p.rect(0, 46, 64, 3, c.stripe)
			for x in range(0, 64, 2):
				p.rect(x, 38, 1, 18, Color(0.03, 0.03, 0.05), 0.30)
			p.rect(0, 51, 64, 1, Color(0.02, 0.02, 0.04))
			p.grime(0, 38, 64, 18, Vector2(8, 5), 0.4)
	# Goggle lens reflecting sky over a dark treeline.
	for y in 8:
		for x in 24:
			var sky := Color(0.96, 0.90, 0.78).lerp(c.goggles, y / 4.0) if y < 5 else Color(0.10, 0.07, 0.08)
			p.dot(x, 56 + y, sky)
	return _done(p)


## Topsheet in the board's own pattern, with a stomp pad and worn edges.
static func _board(c: Dictionary) -> ImageTexture:
	var p := Paint.new(32, 64, c.deck, 12)
	for y in 64:
		for x in 32:
			var mid := absf(x - 15.5)
			var on := 0.0      # 1 accent, 2 pale line, 3 dark accent
			match c.get("art", "flash"):
				"flash":
					var d := x + y * 0.9
					on = 1.0 if d > 22 and d < 30 else (2.0 if d > 31 and d < 33 else (3.0 if d > 62 and d < 70 else 0.0))
				"chevron":
					var d := fposmod(y - mid * 1.1, 21.0)
					on = 1.0 if d < 8.0 else (3.0 if d > 10.0 and d < 12.0 else 0.0)
				"blocks":
					var cell := (x / 11 + y / 11) % 3
					on = 1.0 if cell == 0 else (3.0 if cell == 1 and (x + y) % 11 < 4 else 0.0)
				"waves":
					var d := fposmod(y + 5.0 * sin(x * 0.30 + y * 0.05), 16.0)
					on = 1.0 if d < 4.0 else (2.0 if d > 6.0 and d < 7.2 else 0.0)
				"shards":
					var d := absf(fposmod(x * 1.6 + y * 0.5, 26.0) - 13.0) - fposmod(y * 0.7, 13.0)
					on = 1.0 if d < 0.0 else (2.0 if d < 1.4 else 0.0)
				"bars":
					on = 1.0 if mid < 5.0 and y % 32 > 3 else (3.0 if y % 32 < 2 else 0.0)
			if on == 1.0:
				p.dot(x, y, c.deck_accent)
			elif on == 2.0:
				p.dot(x, y, Color(0.85, 0.85, 0.83))
			elif on == 3.0:
				p.dot(x, y, _dark(c.deck_accent, 0.45))
	p.rect(11, 29, 10, 6, Color(0.05, 0.05, 0.06))
	p.grime(0, 0, 32, 64, Vector2(5, 6), 0.35)
	p.rect(0, 0, 1, 64, Color(0.62, 0.64, 0.68))
	p.rect(31, 0, 1, 64, Color(0.62, 0.64, 0.68))
	return _done(p)
