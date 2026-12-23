class_name RiderTextures
extends RefCounted
## Paints a rider's outfit as small texture sheets, 32 or 64 pixels a side.
## Every limb wraps from its front (x = 0) round to the back (x = half way).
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


static func _torso(c: Dictionary) -> ImageTexture:
	var p := Paint.new(64, 64, c.jacket, 3)
	# Yoke and stripe break into a peak on the chest and on the back.
	for x in 64:
		var y := 20 + int(absf(fposmod(x + 16.0, 32.0) - 16.0) * 0.55)
		p.rect(x, 0, 1, y, c.yoke)
		p.rect(x, y, 1, 5, c.stripe)
		p.rect(x, y + 5, 1, 1, _dark(c.jacket, 0.45))
	p.grime(0, 0, 64, 64, Vector2(8, 5), 0.26)
	p.folds(0, 26, 64, 34, 16, 0.30)
	p.round_off(0, 0, 64, 64, 0.26)
	# Collar.
	p.rect(0, 0, 64, 6, _dark(c.yoke, 0.25))
	p.rect(0, 6, 64, 1, _dark(c.yoke, 0.6))
	# Zip and pockets on the front.
	p.rect(-1, 5, 2, 57, _dark(c.jacket, 0.65))
	for y in range(6, 62, 3):
		p.dot(0, y, Color(0.92, 0.92, 0.80))
	for x: int in [7, 49]:
		p.rect(x, 46, 9, 1, (c.jacket as Color).lightened(0.35))
		p.rect(x, 47, 9, 2, _dark(c.jacket, 0.55))
	# Crest on the back: white peak on a dark roundel.
	for y in range(-9, 10):
		for x in range(-9, 10):
			if x * x + y * y < 78:
				p.dot(32 + x, 45 + y, Color(0.10, 0.12, 0.34))
			if x * x + y * y < 60 and y > absi(x) - 6 + (2 if x > 2 else 0) and y < 5:
				p.dot(32 + x, 45 + y, Color(0.97, 0.98, 1.0) if x < 1 else Color(0.62, 0.74, 0.98))
	# Seams under the arms, elastic hem.
	for x: int in [16, 47]:
		p.rect(x, 24, 1, 36, _dark(c.jacket, 0.5), 0.8)
	p.rect(0, 59, 64, 5, _dark(c.jacket, 0.40))
	for x in range(0, 64, 2):
		p.rect(x, 60, 1, 4, _dark(c.jacket, 0.60))
	return _done(p)


static func _arm(c: Dictionary) -> ImageTexture:
	var p := Paint.new(32, 32, c.jacket, 5)
	p.rect(0, 0, 32, 17, c.yoke)
	p.rect(0, 17, 32, 3, c.stripe)
	p.grime(0, 0, 32, 32, Vector2(5, 4), 0.26)
	p.folds(0, 6, 32, 26, 9, 0.34)
	p.rect(0, 20, 32, 1, _dark(c.jacket, 0.5))
	return _done(p)


## Sleeve in the top half, mitten in the bottom half.
static func _fore(c: Dictionary) -> ImageTexture:
	var p := Paint.new(32, 32, c.jacket, 6)
	p.grime(0, 0, 32, 16, Vector2(5, 4), 0.26)
	p.folds(0, 0, 32, 11, 5, 0.34)
	p.rect(0, 11, 32, 4, c.stripe)
	p.rect(0, 13, 32, 1, _dark(c.stripe, 0.35))
	p.rect(0, 15, 32, 1, _dark(c.stripe, 0.7))
	var g: Color = (c.glove as Color).lightened(0.14)
	p.rect(0, 16, 32, 16, g)
	p.grime(0, 16, 32, 16, Vector2(4, 4), 0.5)
	p.rect(10, 18, 12, 5, g.lightened(0.28))      # knuckle pad
	p.rect(10, 22, 12, 1, _dark(g, 0.5))
	for x: int in [8, 13, 18, 23]:
		p.rect(x, 25, 1, 7, _dark(g, 0.6))
	return _done(p)


static func _hips(c: Dictionary) -> ImageTexture:
	var p := Paint.new(32, 32, c.pants, 7)
	p.grime(0, 0, 32, 32, Vector2(6, 5), 0.4)
	p.folds(0, 4, 32, 26, 9, 0.35)
	return _done(p)


static func _trousers(c: Dictionary, sd: int) -> Paint:
	var p := Paint.new(32, 32, c.pants, sd)
	p.grime(0, 0, 32, 32, Vector2(5, 6), 0.40)
	p.folds(0, 0, 32, 32, 11, 0.42)
	# Piping down both side seams.
	for x: int in [8, 24]:
		p.rect(x, 0, 1, 32, (c.pants as Color).lightened(0.35))
		p.rect(x + 1, 0, 1, 32, _dark(c.pants, 0.5))
	return p


static func _thigh(c: Dictionary) -> ImageTexture:
	var p := _trousers(c, 8)
	# Cargo pocket on each side.
	for x: int in [5, 21]:
		p.rect(x, 13, 7, 8, (c.pants as Color).lightened(0.10))
		p.rect(x, 13, 7, 2, (c.pants as Color).lightened(0.25))
		p.rect(x, 15, 7, 1, _dark(c.pants, 0.6))
	return _done(p)


static func _shin(c: Dictionary) -> ImageTexture:
	var p := _trousers(c, 9)
	# Stitched knee patch across the front seam, snow-caked cuff.
	p.rect(-5, 1, 11, 9, c.stripe)
	p.rect(-5, 9, 11, 1, _dark(c.stripe, 0.5))
	for x in range(-4, 6, 2):
		p.dot(x, 2, _dark(c.stripe, 0.45))
		p.dot(x, 7, _dark(c.stripe, 0.45))
	for x in 32:
		var up := 3 + int(3.0 * Textures.tile_noise(x / 3.2, 0.5, 10, 4, 91))
		p.rect(x, 32 - up, 1, up, Color(0.92, 0.95, 1.0), 0.85)
	return _done(p)


static func _boot(c: Dictionary) -> ImageTexture:
	var p := Paint.new(32, 32, c.boot, 10)
	p.grime(0, 0, 32, 32, Vector2(4, 4), 0.22)
	p.rect(-5, 0, 11, 20, _dark(c.boot, 0.35))    # tongue
	for y in range(1, 20, 4):
		p.line(Vector2(-4, y), Vector2(4, y + 2), Color(0.98, 0.98, 0.98))
		p.line(Vector2(4, y), Vector2(-4, y + 2), Color(0.98, 0.98, 0.98))
	p.rect(6, 6, 20, 2, c.stripe)
	p.rect(0, 26, 32, 6, Color(0.14, 0.14, 0.20))
	p.rect(0, 25, 32, 1, _dark(c.boot, 0.5))
	return _done(p)


## Face on the left edge, wrapping; hat below it; goggle lens at the bottom.
static func _head(c: Dictionary) -> ImageTexture:
	var p := Paint.new(64, 64, c.skin, 11)
	var skin: Color = c.skin
	p.grime(0, 0, 64, 28, Vector2(8, 6), 0.10)
	p.rect(13, 0, 39, 28, c.hair)
	for x in range(13, 52):
		p.rect(x, 0, 1, 28, _dark(c.hair, 0.35) if (x * 7) % 5 < 2 else (c.hair as Color).lightened(0.10), 0.8)
	for x: int in [12, 52]:
		p.rect(x, 0, 1, 24, _dark(skin, 0.4))
	# Cheeks, nose shadow and a small determined mouth.
	for x: int in [-8, 5]:
		p.rect(x, 12, 4, 4, Color(0.95, 0.45, 0.38), 0.45)
	p.rect(-2, 10, 5, 1, _dark(skin, 0.30))
	p.rect(-1, 9, 3, 1, skin.lightened(0.25))
	p.rect(-3, 17, 7, 1, Color(0.42, 0.12, 0.12))
	p.rect(-2, 18, 5, 1, Color(0.85, 0.42, 0.38))
	p.rect(-2, 20, 5, 1, _dark(skin, 0.22))
	p.rect(0, 24, 64, 4, _dark(skin, 0.42))
	# Hat: ribbed band, knitted zigzag.
	p.rect(0, 28, 64, 24, c.hat)
	for x in 64:
		var z := 37 + absi(x % 8 - 4)
		p.rect(x, z, 1, 2, c.hat_band)
		if x % 2 == 0:
			p.rect(x, 28, 1, 17, _dark(c.hat, 0.35), 0.35)
	p.rect(0, 44, 64, 8, c.hat_band)
	for x in range(0, 64, 3):
		p.rect(x, 44, 1, 8, _dark(c.hat_band, 0.40))
	p.rect(0, 44, 64, 1, _dark(c.hat_band, 0.6))
	# Mirrored lens: sky, horizon and mountains in a few pixels.
	for y in 10:
		for x in 24:
			var sky := Color(1.0, 0.92, 0.45).lerp(c.goggles, y / 5.0) if y < 5 else Color(0.55, 0.10, 0.30).lerp(Color(0.25, 0.05, 0.30), (y - 5) / 5.0)
			p.dot(x, 53 + y, sky)
	p.line(Vector2(3, 57), Vector2(8, 54), Color.WHITE)
	p.line(Vector2(5, 57), Vector2(10, 54), Color.WHITE, 0.6)
	return _done(p)


## Topsheet, nose at the top: split colours, peaks and a stomp pad.
static func _board(c: Dictionary) -> ImageTexture:
	var p := Paint.new(32, 64, c.deck, 12)
	for y in 64:
		for x in 32:
			if x > 38 - y * 0.75 + (3 if y % 8 < 4 else 0):
				p.dot(x, y, c.deck_accent)
	for i in 3:
		var y := 8 + i * 5
		for x in 32:
			p.rect(x, y + absi(x - 16) / 2, 1, 2, Color(0.98, 0.98, 1.0) if i != 1 else c.base)
	for y in 11:
		p.rect(16 - y / 2, 44 + y, y + 1, 1, c.base)
		p.rect(16 - y / 2, 44 + y, maxi(y / 2, 1), 1, Color(0.98, 0.98, 1.0))
	p.rect(11, 29, 10, 6, Color(0.14, 0.14, 0.22))
	for x in range(12, 21, 2):
		p.rect(x, 30, 1, 4, Color(0.45, 0.45, 0.55))
	p.grime(0, 0, 32, 64, Vector2(5, 6), 0.20)
	p.rect(0, 0, 1, 64, c.base)
	p.rect(31, 0, 1, 64, c.base)
	return _done(p)
