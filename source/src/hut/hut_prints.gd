class_name HutPrints
extends RefCounted
## Everything in the hut with a picture or lettering on it: what hangs on the
## walls, the magazine, stencils on crates, the face of the radio, the bunting.

const NAMES: Array[String] = ["summit", "team", "poster", "map", "lift", "home", "cover", "stencil", "radio", "bunting"]
## Shape of each picture, width over height.
const SHAPE := {"summit": 64.0 / 44.0, "team": 64.0 / 44.0, "poster": 44.0 / 64.0, "map": 64.0 / 48.0, "lift": 44.0 / 60.0, "home": 40.0 / 32.0, "cover": 32.0 / 44.0}

const INK := Color(0.08, 0.08, 0.11)
const PAPER := Color(0.92, 0.87, 0.74)
const SNOW := Color(0.93, 0.95, 0.99)

## Three by five letters, a row of three bits at a time from the top.
const LETTERS := {
	"A": 0b010101111101101, "B": 0b110101110101110, "C": 0b011100100100011, "D": 0b110101101101110, "E": 0b111100110100111, "F": 0b111100110100100,
	"G": 0b011100101101011, "H": 0b101101111101101, "I": 0b111010010010111, "K": 0b101101110101101, "L": 0b100100100100111, "M": 0b101111111101101,
	"N": 0b110101101101101, "O": 0b010101101101010, "P": 0b110101110100100, "R": 0b110101110101101, "S": 0b011100010001110, "T": 0b111010010010010,
	"U": 0b101101101101111, "V": 0b101101101101010, "W": 0b101101111111101, "X": 0b101101010101101, "Y": 0b101101010010010,
	"0": 0b111101101101111, "1": 0b010110010010111, "3": 0b111001011001111, "4": 0b101101111001001, "6": 0b111100111101111, "7": 0b111001010010010, "8": 0b111101111101111, "9": 0b111101111001111,
	"^": 0b010111010010010, ".": 0b000000000000010, "-": 0b000000111000000,
}


static func paint(name: String) -> Paint:
	match name:
		"summit": return _summit()
		"team": return _team()
		"poster": return _poster()
		"map": return _map()
		"lift": return _lift()
		"home": return _home()
		"cover": return _cover()
		"stencil": return _stencil()
		"radio": return _radio()
	return _bunting()


static func _write(p: Paint, x: int, y: int, text: String, c: Color, size := 1, a := 1.0) -> void:
	for i in text.length():
		var bits: int = LETTERS.get(text[i], 0)
		for n in 15:
			if bits >> (14 - n) & 1:
				p.rect(x + (i * 4 + n % 3) * size, y + n / 3 * size, size, size, c, a)


## Height of a ridge at x: broad shoulders with teeth on them.
static func _ridge(x: float, sd: int, rough := 1.0) -> float:
	return Textures.tile_noise(x / 16.0, 0.5, 64, 4, sd) * 0.70 + Textures.tile_noise(x / 5.0, 0.5, 64, 4, sd + 1) * 0.22 * rough + Textures.tile_noise(x / 2.0, 0.5, 64, 4, sd + 2) * 0.08 * rough


## A dark spruce with its foot at (x, y).
static func _spruce(p: Paint, x: int, y: int, tall: int, c: Color, white := 0.0) -> void:
	for i in tall:
		var half := int((i % 4 + 1) * 0.45 + i * 0.26)
		for dx in range(-half, half + 1):
			p.dot(x + dx, y - tall + i, c.lerp(SNOW, white if dx < 0 and i % 4 == 0 else 0.0))


## The paper round a photograph, gone yellow, and the years on all of it.
static func _aged(p: Paint, edge: int, tint: Color, fade := 0.0) -> Paint:
	for y in p.h:
		for x in p.w:
			var c := p.img.get_pixel(x, y)
			var at := mini(mini(x, p.w - 1 - x), mini(y, p.h - 1 - y))
			if at < edge:
				c = PAPER
			elif fade > 0.0:
				c = c.lerp(tint * (c.r * 0.35 + c.g * 0.5 + c.b * 0.15) * 1.25, fade)
			p.dot(x, y, Color(c, 1.0))
	p.grime(0, 0, p.w, p.h, Vector2(9, 9), 0.18)
	return p


## The mountain at sundown, taken from across the valley.
static func _summit() -> Paint:
	var p := Paint.new(64, 44, Color.WHITE, 301)
	for y in 44:
		p.rect(0, y, 64, 1, Color(0.16, 0.26, 0.52).lerp(Color(0.98, 0.70, 0.42), smoothstep(0.05, 0.62, y / 44.0)))
	for x in 64:
		var far := 25 - int(9.0 * _ridge(x, 302))
		p.rect(x, far, 1, 44 - far, Color(0.50, 0.44, 0.58))
	# The peak, lit from the right.
	for y in range(5, 44):
		var d := y - 5
		var mid := 36.0 + sin(y * 0.55) * 1.6
		for x in range(int(mid - d * 0.92 - 1), int(mid + d * 0.78 + 2)):
			var rock := Textures.tile_noise((x + y * 0.6) / 3.2, y / 6.0, 20, 8, 304)
			var lit := x > mid + 2.0 * sin(y * 0.9) + d * 0.08 * sin(y * 0.33)
			var c := Color(1.0, 0.86, 0.70) if lit else Color(0.40, 0.48, 0.74)
			if rock > (0.66 if d > 5 else 0.85):
				c = Color(0.58, 0.36, 0.28) if lit else Color(0.20, 0.22, 0.36)
			if x >= 0 and x < 64:
				p.dot(x, y, c)
	for x in 64:
		var near := 38 - int(7.0 * _ridge(x + 20.0, 306, 2.0))
		p.rect(x, near, 1, 44 - near, Color(0.09, 0.13, 0.20))
	p.line(Vector2(36, 1), Vector2(36, 5), INK)
	p.rect(37, 1, 3, 2, Color(0.86, 0.12, 0.08))
	return _aged(p, 2, Color(1.0, 0.92, 0.78), 0.10)


## Seven riders and their boards, squinting into the sun.
static func _team() -> Paint:
	var p := Paint.new(64, 44, Color(0.44, 0.62, 0.84), 311)
	for x in 64:
		var far := 17 - int(12.0 * _ridge(x + 5.0, 312))
		p.rect(x, far, 1, 30, Color(0.80, 0.86, 0.95) if x % 7 > 2 else Color(0.56, 0.64, 0.80))
	p.rect(0, 27, 64, 17, Color(0.90, 0.93, 0.98))
	for x in 64:
		p.dot(x, 27 + x % 3 / 2, Color(0.72, 0.79, 0.92))
	var kit := [Color(0.80, 0.14, 0.10), Color(0.12, 0.26, 0.62), Color(0.92, 0.48, 0.08), Color(0.08, 0.36, 0.22), Color(0.86, 0.72, 0.16)]
	for i in 4:            # standing, boards beside them
		var x := 9 + i * 14
		var top := 12 + [1, 0, 2, 0][i] as int
		p.rect(x + 7, top - 2, 3, 23, kit[(i + 2) % 5])
		p.rect(x + 7, top + 6, 3, 4, SNOW)
		p.rect(x - 2, 33, 11, 1, Color(0.62, 0.70, 0.86))
		p.rect(x + 1, top + 13, 2, 20 - top, INK)
		p.rect(x + 4, top + 13, 2, 20 - top, INK)
		p.rect(x, top + 5, 7, 9, kit[i])
		p.rect(x + 3, top + 5, 1, 9, kit[i].darkened(0.4))
		p.rect(x + 2, top, 3, 5, Color(0.86, 0.62, 0.46))
		p.rect(x + 1, top - 1, 5, 2, kit[(i + 1) % 5])
		p.rect(x + 2, top + 2, 3, 1, INK)
	for i in 3:            # and kneeling in front
		var x := 15 + i * 14
		p.rect(x, 30, 8, 8, kit[(i + 3) % 5])
		p.rect(x - 1, 36, 10, 4, INK)
		p.rect(x + 2, 25, 4, 5, Color(0.84, 0.60, 0.44))
		p.rect(x + 1, 24, 6, 2, kit[(i * 2 + 1) % 5])
		p.rect(x + 2, 27, 4, 1, INK)
	return _aged(p, 2, Color(1.0, 0.90, 0.74), 0.22)


## A travel poster from before the lifts: flat colour, one skier, a low sun.
static func _poster() -> Paint:
	var p := Paint.new(44, 64, Color(0.95, 0.80, 0.50), 321)
	for y in 50:
		for x in 44:
			var d := Vector2(x - 30, y - 15).length()
			if d < 9.0:
				p.dot(x, y, Color(0.90, 0.26, 0.12))
			elif int(d / 4.0) % 2 == 0 and d < 34.0:
				p.dot(x, y, Color(0.98, 0.87, 0.60))
	for y in range(12, 50):       # two peaks cut from paper
		var d := y - 12
		for x in 44:
			var a := x - 14
			if absf(a) < d * 0.62:
				p.dot(x, y, Color(0.16, 0.36, 0.56) if a < 2 - (d % 9) * 0.4 else Color(0.94, 0.93, 0.86))
			elif absf(x - 34) < (d - 9) * 0.55:
				p.dot(x, y, Color(0.12, 0.27, 0.45) if x < 34 else Color(0.80, 0.84, 0.84))
	for x in 44:                  # the slope the skier is on
		var top := 34 + x * 14 / 44
		p.rect(x, top, 1, 50 - mini(top, 50), Color(0.97, 0.95, 0.88))
	p.line(Vector2(7, 37), Vector2(35, 46), INK, 1.0, 1)
	p.line(Vector2(9, 40), Vector2(37, 49), INK, 1.0, 1)
	p.line(Vector2(35, 46), Vector2(38, 44), INK)
	p.line(Vector2(17, 40), Vector2(23, 34), INK, 1.0, 3)          # legs
	p.line(Vector2(23, 34), Vector2(21, 39), INK, 1.0, 3)
	p.line(Vector2(19, 35), Vector2(24, 26), Color(0.82, 0.16, 0.10), 1.0, 5)
	p.line(Vector2(18, 35), Vector2(23, 26), Color(0.82, 0.16, 0.10), 1.0, 5)
	p.rect(23, 21, 5, 5, Color(0.90, 0.66, 0.48))
	p.rect(22, 20, 6, 2, Color(0.12, 0.27, 0.45))
	p.line(Vector2(22, 24), Vector2(12, 21), Color(0.82, 0.16, 0.10), 1.0, 2)       # scarf
	p.line(Vector2(24, 30), Vector2(31, 32), Color(0.82, 0.16, 0.10), 1.0, 2)
	p.line(Vector2(31, 29), Vector2(27, 42), INK)
	p.rect(0, 50, 44, 14, Color(0.10, 0.20, 0.34))
	_write(p, 10, 52, "SKI", Color(0.98, 0.87, 0.60), 2)
	p.rect(2, 50, 40, 1, Color(0.90, 0.26, 0.12))
	for x: int in [0, 1, 42, 43]:
		p.rect(x, 0, 1, 64, PAPER)
	for y: int in [0, 1, 62, 63]:
		p.rect(0, y, 44, 1, PAPER)
	for x in 44:                  # folded in four for years
		p.dot(x, 31, Color.WHITE, 0.35)
	p.grime(0, 0, 44, 64, Vector2(7, 7), 0.28)
	return p


## The mountain with its runs, as handed out at the ticket window.
static func _map() -> Paint:
	var p := Paint.new(64, 48, Color(0.62, 0.78, 0.86), 331)
	for x in 64:
		var top := 8 + int(absf(x - 24) * 0.42 + 5.0 * _ridge(x + 9.0, 332))
		var side := 10 + int(absf(x - 49) * 0.62)
		for y in range(mini(top, side), 48):
			var c := Color(0.95, 0.96, 0.97).lerp(Color(0.74, 0.83, 0.86), smoothstep(8.0, 44.0, y))
			if Textures.tile_noise((x + y) / 4.0, y / 9.0, 16, 8, 334) > 0.68 and y < 26:
				c = Color(0.66, 0.74, 0.82)
			p.dot(x, y, c)
	var rng := RandomNumberGenerator.new()
	rng.seed = 335
	for i in 58:
		var x := rng.randi_range(2, 61)
		var y := rng.randi_range(25, 42)
		p.rect(x, y, 1, 2, Color(0.20, 0.42, 0.28))
	var runs := [[25, 11, 14, 41, Color(0.10, 0.52, 0.22), 5.0], [24, 11, 30, 41, Color(0.80, 0.10, 0.08), -4.0], [25, 12, 41, 41, Color(0.10, 0.26, 0.72), 5.0], [49, 13, 53, 41, INK, 3.0], [48, 14, 44, 41, Color(0.80, 0.10, 0.08), -3.0]]
	for r: Array in runs:
		for i in 40:
			var t := i / 39.0
			p.rect(roundi(lerpf(r[0], r[2], t) + r[5] * sin(t * 7.0) * sin(PI * t)), roundi(lerpf(r[1], r[3], t)), 2, 1, r[4])
	for q: Array in [[8, 42, 23, 11], [58, 42, 50, 13]]:       # lifts
		for i in 32:
			if i % 4 < 3:
				p.dot(roundi(lerpf(q[0], q[2], i / 31.0)), roundi(lerpf(q[1], q[3], i / 31.0)), INK)
		for j in 2:
			p.rect((q[j * 2] as int) - 1, (q[j * 2 + 1] as int) - 1, 3, 3, Color(0.92, 0.70, 0.10))
	p.rect(0, 0, 64, 8, Color(0.76, 0.12, 0.09))
	_write(p, 11, 1, "THE HILL 360", PAPER)
	p.rect(0, 43, 64, 5, PAPER)
	for i in 5:
		p.rect(4 + i * 12, 44, 3, 3, [Color(0.10, 0.52, 0.22), Color(0.10, 0.26, 0.72), Color(0.80, 0.10, 0.08), INK, Color(0.92, 0.70, 0.10)][i])
		p.rect(8 + i * 12, 45, 5, 1, Color(0.45, 0.42, 0.38))
	for x: int in [16, 32, 48]:       # creases
		p.rect(x, 0, 1, 48, Color.WHITE, 0.30)
		p.rect(x + 1, 0, 1, 48, INK, 0.16)
	p.rect(0, 24, 64, 1, Color.WHITE, 0.28)
	p.grime(0, 0, 64, 48, Vector2(8, 8), 0.20)
	return p


## The old chairlift, going up into cloud.
static func _lift() -> Paint:
	var p := Paint.new(44, 60, Color.WHITE, 341)
	for y in 60:
		p.rect(0, y, 44, 1, Color(0.40, 0.58, 0.78).lerp(Color(0.88, 0.90, 0.92), smoothstep(0.0, 0.55, y / 60.0)))
	for x in 44:
		var top := 47 - x * 16 / 44
		p.rect(x, top, 1, 60 - top, Color(0.92, 0.94, 0.98) if (x + top) % 11 > 2 else Color(0.74, 0.80, 0.92))
	for q: Array in [[41, 32, 15], [35, 35, 18], [4, 47, 22], [10, 45, 16]]:
		_spruce(p, q[0], q[1], q[2], Color(0.10, 0.20, 0.20), 0.7)
	p.rect(24, 12, 3, 30, Color(0.20, 0.22, 0.26))                  # pylon
	p.rect(26, 12, 1, 30, Color(0.42, 0.44, 0.48))
	p.rect(18, 11, 15, 2, Color(0.20, 0.22, 0.26))
	for o: int in [0, 1]:                                             # rope up, rope down
		p.line(Vector2(0, 24 + o * 6), Vector2(43, 2 + o * 6), INK)
	for q: Array in [[7, 21, Color(0.82, 0.14, 0.10)], [36, 6, Color(0.10, 0.28, 0.66)], [17, 21, Color(0.90, 0.56, 0.10)]]:
		var x: int = q[0]
		var y: int = q[1]
		p.rect(x, y, 1, 7, INK)
		p.rect(x - 3, y + 11, 8, 1, INK)
		p.rect(x - 3, y + 7, 1, 5, INK)
		for i in 2:
			p.rect(x - 2 + i * 3, y + 7, 2, 4, q[2] if i == 0 else (q[2] as Color).darkened(0.35))
			p.rect(x - 2 + i * 3, y + 5, 2, 2, Color(0.85, 0.62, 0.46))
			p.rect(x - 2 + i * 3, y + 12, 1, 3, INK)
		p.line(Vector2(x - 4, y + 16), Vector2(x + 4, y + 14), INK)
	return _aged(p, 2, Color(1.0, 0.94, 0.82), 0.25)


## The hut itself, the winter it was built.
static func _home() -> Paint:
	var p := Paint.new(40, 32, Color(0.80, 0.78, 0.74), 351)
	for x in 40:
		var top := 15 - int(12.0 * _ridge(x + 30.0, 352))
		p.rect(x, top, 1, 20, Color(0.62, 0.61, 0.60))
	p.rect(0, 23, 40, 9, Color(0.93, 0.92, 0.90))
	_spruce(p, 5, 25, 17, Color(0.20, 0.20, 0.20), 0.5)
	_spruce(p, 35, 24, 14, Color(0.24, 0.24, 0.24), 0.5)
	p.rect(11, 15, 19, 10, Color(0.30, 0.28, 0.27))
	for y: int in [17, 19, 21, 23]:
		p.rect(11, y, 19, 1, Color(0.44, 0.42, 0.40))
	for i in 7:
		p.rect(20 - i * 2, 8 + i, 1 + i * 4, 1, Color(0.96, 0.95, 0.93))
	p.rect(25, 5, 3, 7, Color(0.36, 0.34, 0.33))
	p.rect(26, 1, 2, 3, Color(0.92, 0.91, 0.90))
	p.rect(18, 18, 4, 7, Color(0.12, 0.11, 0.11))
	p.rect(13, 18, 3, 3, Color(0.95, 0.94, 0.90))
	p.rect(25, 18, 3, 3, Color(0.95, 0.94, 0.90))
	for x: int in [15, 23]:
		p.rect(x, 21, 2, 6, Color(0.14, 0.13, 0.13))
		p.dot(x, 20, Color(0.76, 0.74, 0.72))
	return _aged(p, 2, Color(1.0, 0.82, 0.58), 0.85)


## This month's magazine: somebody very high up.
static func _cover() -> Paint:
	var p := Paint.new(32, 44, Color(0.16, 0.50, 0.82), 361)
	for y in 44:
		p.rect(0, y, 32, 1, Color(0.10, 0.34, 0.72).lerp(Color(0.62, 0.84, 0.96), y / 40.0))
	for x in 32:
		var top := 40 - x * 12 / 32
		p.rect(x, top, 1, 44 - top, SNOW)
	p.rect(0, 0, 32, 12, Color(0.94, 0.80, 0.10))
	_write(p, 1, 1, "RIDE", Color(0.80, 0.08, 0.08), 2)
	p.line(Vector2(9, 32), Vector2(25, 24), INK, 1.0, 3)
	p.line(Vector2(10, 32), Vector2(24, 25), Color(0.94, 0.30, 0.08))
	p.line(Vector2(14, 28), Vector2(16, 23), Color(0.20, 0.18, 0.24), 1.0, 3)
	p.line(Vector2(20, 26), Vector2(17, 22), Color(0.20, 0.18, 0.24), 1.0, 3)
	p.rect(14, 17, 6, 6, Color(0.86, 0.14, 0.10))
	p.line(Vector2(14, 18), Vector2(8, 15), Color(0.86, 0.14, 0.10), 1.0, 2)
	p.line(Vector2(19, 19), Vector2(23, 26), Color(0.86, 0.14, 0.10), 1.0, 2)
	p.rect(15, 13, 4, 4, INK)
	p.rect(1, 37, 12, 1, INK)
	p.rect(1, 39, 9, 1, INK)
	p.rect(1, 41, 11, 1, INK)
	p.rect(26, 38, 5, 5, Color.WHITE)
	for x: int in [27, 29]:
		p.rect(x, 39, 1, 3, INK)
	return p


## Stencilled on crates, sprayed a little unevenly. Clear where there is no paint.
static func _stencil() -> Paint:
	var p := Paint.new(64, 48, Color(0.10, 0.08, 0.07, 0.0), 371)
	_write(p, 1, 3, "WAX NO.4", Color(0.10, 0.08, 0.07), 2)
	_write(p, 1, 19, "^ LAMPS^", Color(0.52, 0.08, 0.05), 2)
	_write(p, 5, 35, "ROPE 60", Color(0.08, 0.12, 0.24), 2)
	for y in 48:
		for x in 64:
			if Textures.tile_noise(x / 2.0, y / 2.0, 32, 24, 372) > 0.93:
				p.dot(x, y, Color(0, 0, 0, 0))
	return p


## A valve set: cloth over the speaker, a lit dial, the maker's name.
static func _radio() -> Paint:
	var p := Paint.new(64, 40, Color(0.96, 0.95, 0.92), 381)
	p.rect(3, 4, 32, 32, Color(0.12, 0.09, 0.08))
	for y in range(5, 35):
		for x in range(4, 34):
			p.dot(x, y, Color(0.50, 0.40, 0.26) if (x + y) % 2 else Color(0.34, 0.26, 0.17))
	for y: int in [10, 16, 22, 28]:
		p.rect(3, y, 32, 2, Color(0.86, 0.72, 0.44))
		p.rect(3, y + 2, 32, 1, Color(0.14, 0.10, 0.08))
	p.rect(38, 4, 23, 13, Color(0.12, 0.09, 0.08))
	p.rect(39, 5, 21, 11, Color(1.0, 0.86, 0.52))
	for i in 10:
		p.rect(40 + i * 2, 6, 1, 3 if i % 3 == 0 else 2, Color(0.30, 0.16, 0.08))
		p.rect(40 + i * 2, 13, 1, 2, Color(0.30, 0.16, 0.08))
	p.rect(52, 5, 1, 11, Color(0.80, 0.08, 0.05))
	p.rect(39, 20, 20, 1, Color(0.86, 0.72, 0.44))
	return p


const FLAGS := 4      ## Pennants across the "bunting" texture; it has two rows.

## Eight pennants, no two the same.
static func _bunting() -> Paint:
	var p := Paint.new(64, 32, Color.WHITE, 391)
	var red := Color(0.77, 0.14, 0.10)
	var blue := Color(0.09, 0.26, 0.60)
	var gold := Color(0.90, 0.46, 0.08)
	var green := Color(0.06, 0.34, 0.20)
	var ink := Color(0.12, 0.12, 0.15)
	for i in 8:
		var x := i % 4 * 16
		var y := i / 4 * 16
		p.rect(x, y, 16, 16, [red, blue, gold, green, ink, red, PAPER, blue][i])
		match i:
			0, 3: p.rect(x, y + 5, 16, 3, PAPER)
			1:
				for j in 16:
					p.rect(x + j, y + 3 + absi(j - 8) / 2, 1, 3, PAPER)
			2: p.rect(x + 6, y, 4, 16, ink)
			4: p.rect(x, y + 5, 16, 3, gold)
			5: p.rect(x + 6, y + 3, 4, 4, PAPER)
			6: p.rect(x, y + 3, 16, 5, red)
			7:
				p.rect(x, y + 2, 16, 2, gold)
				p.rect(x, y + 7, 16, 2, gold)
		p.rect(x, y, 16, 1, Color(PAPER).darkened(0.2))
	p.folds(0, 0, 64, 32, 9, 0.30)
	return p
