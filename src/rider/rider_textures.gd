class_name RiderTextures
extends RefCounted
## Paints a rider's outfit as small texture sheets, 32 or 64 pixels a side.
## Every limb wraps from its front (x = 0) round to the back (x = half way).
## Shading is painted in, as if copied from a photograph of real cloth.
## Sheets that also colour flat parts keep a plain white 4 x 4 block in the corner.

const PLAIN := Rect2(0.97, 0.97, 0, 0)
const BONE := Color(0.88, 0.86, 0.78)

## 3 x 5 numerals for the back of the jacket, five rows of three bits each.
const DIGITS := [[7, 5, 5, 5, 7], [2, 6, 2, 2, 7], [7, 1, 7, 4, 7], [7, 1, 7, 1, 7], [5, 5, 7, 1, 1],
	[7, 4, 7, 1, 7], [7, 4, 7, 5, 7], [7, 1, 1, 2, 2], [7, 5, 7, 5, 7], [7, 5, 7, 1, 7]]


static var _cache := {}


## Painted once for each outfit and each board, however often they are worn.
static func make(c: Dictionary) -> Dictionary:
	var cloth := c.duplicate()
	for key: String in ["deck", "deck_accent", "base", "shape", "art"]:
		cloth.erase(key)
	var k := cloth.hash()
	if not _cache.has(k):
		_cache[k] = _paint(c)
	var out: Dictionary = (_cache[k] as Dictionary).duplicate()
	var b := [c.deck, c.deck_accent, c.base, c.get("shape"), c.get("art")].hash()
	if not _cache.has(b):
		_cache[b] = board(c)
	out.board = _cache[b]
	return out


static func _paint(c: Dictionary) -> Dictionary:
	return {
		"torso": _torso(c), "arm-1": _arm(c, 0), "arm1": _arm(c, 1), "hips": _hips(c), "leg": _leg(c),
		"boot": _boot(c), "head": _head(c),
	}


## `patch` adds the white block. Leave it out where cloth runs to the last row.
static func _done(p: Paint, patch := false) -> ImageTexture:
	if patch:
		p.rect(p.w - 4, p.h - 4, 4, 4, Color.WHITE)
	return p.texture()


static func _dark(c: Color, by := 0.35) -> Color:
	return c.darkened(by)


## Soft cloth: broad folds, fine weave, a highlight down the front.
static func _cloth(p: Paint, amount: float, creases: int) -> void:
	p.grime(0, 0, p.w, p.h, Vector2(p.w / 5.0, p.h / 6.0), amount)
	p.folds(0, 1, p.w, p.h - 2, creases, amount * 0.9)
	p.grime(0, 0, p.w, p.h, Vector2(1.6, 1.6), 0.10)


## Colour-blocked shell. Each cut is a pattern of its own, piped in bone.
## Seen from outside the texture runs right to left, so text is drawn mirrored.
static func _torso(c: Dictionary) -> ImageTexture:
	var p := Paint.new(64, 64, c.jacket, 3)
	for y in 64:
		for x in 64:
			var turn := absf(x - 32) / 32.0              # 0 at the back, 1 at the front
			var side := absf(sin(TAU * x / 64.0))
			match c.cut:
				"slash":     # a broad diagonal from one shoulder to the other hip
					var d := y - 22.0 - 20.0 * sin(TAU * x / 64.0) * (1.0 if x < 16 or x > 48 else -1.0)
					if d > 13.0:
						p.dot(x, y, c.panel)
					elif d > 11.0:
						p.dot(x, y, BONE)
					elif d > 0.0:
						p.dot(x, y, c.trim)
				"zigzag":    # dark yoke with a saw-tooth edge
					var edge := 25.0 + absf(fposmod(x + 4.0, 16.0) - 8.0) - 3.0 * side
					if y < edge:
						p.dot(x, y, c.panel)
					elif y < edge + 5.0:
						p.dot(x, y, c.trim)
					elif y < edge + 6.5:
						p.dot(x, y, BONE)
				"quarters":  # harlequin panels, swapped front to back
					var left := x < 32
					if (y < 34) == left:
						p.dot(x, y, c.panel)
					if absi(y - 34) < 2 or x % 32 < 1:
						p.dot(x, y, c.trim)
				"bands":     # wide chest hoops
					if y >= 22 and y < 34:
						p.dot(x, y, c.panel)
					elif y >= 36 and y < 41:
						p.dot(x, y, c.trim)
					elif (y >= 20 and y < 22) or (y >= 34 and y < 36):
						p.dot(x, y, BONE)
	# Race number on the back, with a hard drop shadow.
	var text := str(c.number)
	var left := 32 + text.length() * 4 - 1
	for n in text.length():
		var rows: Array = DIGITS[text.unicode_at(n) - 48]
		for pass_ in 2:
			for y in 5:
				for x in 3:
					if int(rows[y]) & (4 >> x):
						p.rect(left - n * 8 - x * 2 - 1 - (0 if pass_ else 1), 22 + y * 3 + (0 if pass_ else 1), 2, 3, BONE if pass_ else Color(0.04, 0.04, 0.05))
	_cloth(p, 0.34, 15)
	p.round_off(0, 0, 64, 64, 0.24)
	# Stand-up collar, zip, and a maker's patch on the chest.
	p.rect(0, 0, 64, 8, c.panel)
	p.rect(0, 1, 64, 1, c.trim)
	p.rect(0, 8, 64, 1, Color(0.03, 0.03, 0.04))
	p.rect(0, 0, 1, 58, Color(0.05, 0.05, 0.06))
	for y in range(2, 58, 2):
		p.dot(1, y, Color(0.74, 0.75, 0.78))
	p.rect(5, 23, 6, 4, BONE)
	p.rect(6, 24, 4, 1, c.trim)
	p.rect(7, 25, 2, 1, Color(0.06, 0.06, 0.08))
	# Pocket flaps and an elastic hem.
	for x: int in [6, 51]:
		p.rect(x, 47, 8, 3, _dark(c.jacket, 0.25))
		p.rect(x, 50, 8, 1, Color(0.04, 0.04, 0.05))
	p.rect(0, 56, 64, 8, c.panel)
	for x in range(0, 64, 2):
		p.rect(x, 56, 1, 8, Color(0.0, 0.0, 0.0), 0.35)
	return _done(p)


## Sleeve in the top 45 rows, gauntlet and glove below. The two arms differ.
static func _arm(c: Dictionary, which: int) -> ImageTexture:
	var base: Color = c.sleeves[which]
	var p := Paint.new(32, 64, base, 5 + which)
	match c.cut:
		"slash":
			p.rect(0, 26, 32, 19, c.cuff)
			p.rect(0, 24, 32, 2, BONE)
		"zigzag":
			for x in 32:
				var edge := 14 + absi(x % 16 - 8)
				p.rect(x, edge, 1, 4, c.trim)
				p.rect(x, edge + 4, 1, 1, BONE)
				p.rect(x, edge + 5, 1, 45 - edge - 5, c.jacket)
		"quarters":
			p.rect(0, 22, 32, 23, c.jacket if base == c.panel else c.panel)
			p.rect(0, 21, 32, 3, c.trim)
		"bands":
			for y: int in [10, 18]:
				p.rect(0, y, 32, 5, c.panel)
			p.rect(0, 15, 32, 3, BONE)
			p.rect(0, 34, 32, 11, c.trim)
	# A stripe from the shoulder down the outside of the arm.
	if c.cut == "slash":
		p.rect(14, 0, 4, 24, BONE)
		p.rect(15, 0, 2, 24, c.panel)
	_cloth(p, 0.36, 12)
	# Creases inside the elbow.
	for y: int in [28, 31, 34]:
		p.rect(11, y, 10, 1, Color(0.0, 0.0, 0.0), 0.35)
	p.rect(0, 43, 32, 2, Color(0.04, 0.04, 0.05))
	# Glove: strapped cuff, padded knuckles, finger seams.
	p.rect(0, 45, 32, 19, c.glove)
	p.rect(0, 47, 32, 5, c.trim)
	p.rect(0, 49, 32, 1, BONE)
	p.rect(8, 55, 14, 3, (c.glove as Color).lightened(0.16))
	for x: int in [8, 13, 18, 23]:
		p.rect(x, 58, 1, 6, Color(0.03, 0.03, 0.04))
	p.grime(0, 45, 32, 19, Vector2(4, 4), 0.25)
	return _done(p)


static func _hips(c: Dictionary) -> ImageTexture:
	var p := Paint.new(32, 32, c.pants, 7)
	_cloth(p, 0.42, 8)
	return _done(p)


## Whole trouser leg: a bold side panel, padded knee, packed snow on the cuff.
static func _leg(c: Dictionary) -> ImageTexture:
	var p := Paint.new(32, 64, c.pants, 8)
	for x: int in [8, 24]:
		match c.cut:
			"slash", "bands":      # straight panel, piped both sides
				p.rect(x - 4, 0, 8, 64, c.pants_panel)
				p.rect(x - 4, 0, 1, 64, c.stripe)
				p.rect(x + 3, 0, 1, 64, c.stripe)
				if c.cut == "bands":
					p.rect(x - 1, 0, 2, 64, BONE)
			"zigzag":              # one thick stripe and a contrasting shin
				p.rect(x - 2, 0, 5, 64, c.stripe)
				p.rect(x - 3, 0, 1, 64, BONE)
			"quarters":            # lightning down the thigh
				for y in 64:
					p.rect(x - 4 + absi(posmod(y, 20) - 10) / 2, y, 5, 1, c.pants_panel)
					p.rect(x + 1 + absi(posmod(y, 20) - 10) / 2, y, 1, 1, c.stripe)
	if c.cut == "zigzag":
		p.rect(0, 42, 32, 22, c.pants_panel)
		p.rect(0, 40, 32, 2, c.stripe)
	_cloth(p, 0.42, 20)
	# Knee patch, stitched round the edge.
	p.rect(-4, 25, 9, 14, c.pants_panel if c.cut != "slash" else _dark(c.pants, 0.2).lightened(0.12))
	for y: int in [25, 38]:
		p.rect(-4, y, 9, 1, Color(0.03, 0.03, 0.04))
	for x: int in [-4, 4]:
		p.rect(x, 25, 1, 14, Color(0.03, 0.03, 0.04))
	p.rect(-2, 27, 4, 4, Color.WHITE, 0.12)
	# Creases behind the knee.
	for y: int in [28, 31, 34]:
		p.rect(12, y, 9, 1, Color(0.0, 0.0, 0.0), 0.35)
	for x in 32:
		var up := 1 + int(5.0 * Textures.tile_noise(x / 3.2, 0.5, 10, 4, 91))
		p.rect(x, 62 - up, 1, up + 2, Color(0.86, 0.89, 0.93), 0.75)
	p.round_off(0, 0, 32, 64, 0.12)
	return _done(p)


static func _boot(c: Dictionary) -> ImageTexture:
	var p := Paint.new(32, 32, c.boot, 10)
	p.rect(8, 0, 16, 26, c.boot_trim)
	p.rect(10, 2, 12, 10, c.boot)
	p.grime(0, 0, 32, 32, Vector2(4, 4), 0.35)
	p.rect(-4, 0, 9, 20, _dark(c.boot, 0.4))
	for y in range(1, 20, 4):
		p.line(Vector2(-3, y), Vector2(3, y + 2), BONE)
	p.rect(0, 21, 32, 2, BONE)
	p.rect(0, 23, 32, 9, Color(0.10, 0.10, 0.12))
	return _done(p, true)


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
		p.line(Vector2(cx - side * 4, 14.2), Vector2(cx + side * 4, 13.0), _dark(c.hair, 0.35), 0.95, 2)
	# Nose: lit bridge, shaded side, nostrils.
	p.rect(-1, 14, 2, 9, skin.lightened(0.28), 0.8)
	p.rect(1, 15, 2, 8, deep, 0.5)
	p.rect(-3, 23, 6, 1, deep, 0.75)
	p.dot(-2, 24, deep.darkened(0.4))
	p.dot(2, 24, deep.darkened(0.4))
	# Cheekbones above a hollow, then a jaw line.
	for side: int in [-1, 1]:
		p.line(Vector2(side * 8, 22), Vector2(side * 14, 20), skin.lightened(0.18), 0.45, 2)
		p.line(Vector2(side * 8, 26), Vector2(side * 13, 24), deep, 0.30, 2)
	# Stubble or beard: jaw, chin and upper lip.
	for y in range(20, 38):
		for x in range(-20, 21):
			var n := Textures.tile_noise((x + 32) / 1.3, y / 1.3, 49, 40, 94)
			var low := smoothstep(27.0, 31.0, y + absf(x) * 0.42)
			p.dot(x, y, _dark(c.hair, 0.25), clampf(low * c.beard * (0.65 + 0.6 * n), 0.0, 0.95))
	if c.tache > 0.0:
		p.rect(-5, 25, 11, 2, _dark(c.hair, 0.15), c.tache)
		p.rect(-6, 27, 2, 3, _dark(c.hair, 0.15), c.tache)
		p.rect(5, 27, 2, 3, _dark(c.hair, 0.15), c.tache)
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
			p.rect(0, 38, 64, 2, c.hat_trim)
			p.rect(0, 41, 64, 1, (c.hat as Color).lightened(0.25))
			p.rect(0, 46, 64, 4, c.hat_trim)
			p.rect(0, 53, 64, 3, Color(0.10, 0.10, 0.12))
			p.grime(0, 38, 64, 18, Vector2(9, 6), 0.15)
		"band":      # hair above a wide knitted headband
			for y in range(38, 56):
				for x in 64:
					var n := Textures.tile_noise(x / 1.6, y / 9.0, 40, 8, 93)
					p.dot(x, y, _dark(c.hair, 0.4).lerp((c.hair as Color).lightened(0.18), n))
			p.rect(0, 48, 64, 8, c.hat)
			p.rect(0, 50, 64, 3, c.hat_trim)
			p.grime(0, 48, 64, 8, Vector2(4, 4), 0.3)
		_:           # beanie: ribbed turn-up with two uneven bands
			p.rect(0, 38, 64, 18, c.hat)
			p.rect(0, 43, 64, 1, BONE)
			p.rect(0, 45, 64, 4, c.hat_trim)
			for x in range(0, 64, 2):
				p.rect(x, 38, 1, 18, Color(0.03, 0.03, 0.05), 0.30)
			p.rect(0, 51, 64, 1, Color(0.02, 0.02, 0.04))
			p.grime(0, 38, 64, 18, Vector2(8, 5), 0.4)
	# Goggle lens reflecting sky over a dark treeline.
	for y in 8:
		for x in 24:
			var sky := Color(0.96, 0.90, 0.78).lerp(c.goggles, y / 4.0) if y < 5 else Color(0.10, 0.07, 0.08)
			p.dot(x, 56 + y, sky)
	return _done(p, true)


## Topsheet in the board's own pattern, with a stomp pad and worn edges.
static func board(c: Dictionary) -> ImageTexture:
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
	return _done(p, true)
