class_name SlopePaint
extends RefCounted
## The painted textures of everything that stands on the slopes.
##
## Most things share one sheet, "kit": sixteen materials, 32 pixels a side each,
## so that a whole stretch of hill full of different things is drawn in one go.
## SlopeKit.tile picks a square of it. LIGHT has alpha 0, which makes it glow
## (lamp.gdshader).

enum Tile { PLANK, BARK, GRAIN, SNOW, STEEL, RUST, CONCRETE, STONE, CLOTH, TREAD, PAINT, GLASS, ROPE, ICE, MOSS, LIGHT }

const SIDE := 32


static func noise(x: float, y: float, px: int, py: int, sd: int) -> float:
	return Textures.tile_noise(x, y, px, py, sd)


static func speck(x: int, y: int, sd: int) -> float:
	return Textures._hash(x, y, sd)


static func grain(x: int, y: int, w: int, h: int, sd: int) -> float:
	return Textures._grain(x, y, w, h, sd)


static func kit() -> Image:
	var img := Image.create(SIDE * 4, SIDE * 4, false, Image.FORMAT_RGBA8)
	for id in 16:
		var ox := (id % 4) * SIDE
		var oy := (id / 4) * SIDE
		for y in SIDE:
			for x in SIDE:
				img.set_pixel(ox + x, oy + y, _texel(id, x, y))
	return img


static func _texel(id: int, x: int, y: int) -> Color:
	var g := grain(x, y, 32, 32, 300 + id)
	match id:
		Tile.PLANK:
			var warp := noise(x / 8.0, y / 8.0, 4, 4, 320) * 3.0
			var line := noise(x / 16.0, (y + warp) / 1.6, 2, 20, 321)
			var c := Color(0.60, 0.47, 0.34).lerp(Color(0.38, 0.29, 0.21), smoothstep(0.35, 0.80, line))
			c = c.lerp(Color(0.56, 0.53, 0.49), 0.45 * noise(x / 8.0, y / 4.0, 4, 8, 322))
			for k: Vector2 in [Vector2(8, 9), Vector2(23, 22)]:
				var d := Vector2((x - k.x) * 0.6, y - k.y).length()
				c = c.lerp(Color(0.20, 0.13, 0.09), 1.0 - smoothstep(0.7, 2.0, d))
			if noise(x / 10.7, y / 1.2, 3, 27, 323) > 0.86:
				c = c.darkened(0.5)
			return c.darkened(0.22 * g)
		Tile.BARK:
			var warp := noise(x / 8.0, y / 5.33, 4, 6, 330) * 4.0
			var ridge := absf(fposmod(y + warp, 5.333) / 5.333 - 0.5) * 2.0
			var c := Color(0.17, 0.13, 0.11).lerp(Color(0.50, 0.41, 0.34), smoothstep(0.85, 0.30, ridge) * (0.55 + 0.6 * g))
			if noise(x / 3.2, (y + warp) / 5.33, 10, 6, 331) > 0.80:
				c = c.darkened(0.45)
			if speck(x, y, 332) > 0.93 and ridge < 0.5:
				c = c.lerp(Color(0.62, 0.66, 0.58), 0.55)
			return c
		Tile.GRAIN:
			var d := Vector2(x - 15.0, y - 16.5)
			var r := d.length() + 1.6 * noise(d.angle() * 1.3 + 9.0, 0.5, 16, 4, 340)
			var c := Color(0.80, 0.63, 0.42).lerp(Color(0.56, 0.38, 0.23), smoothstep(0.3, 0.9, absf(fposmod(r, 2.7) - 1.35)))
			c = c.lerp(Color(0.60, 0.40, 0.25), 0.5 * smoothstep(8.0, 2.0, r))
			var split := absf(sin(d.angle() * 1.5 + 0.7)) * r
			if split < 0.7 and r > 1.5:
				c = c.darkened(0.55)
			if r > 14.0:
				c = Color(0.24, 0.17, 0.13)
			return c.darkened(0.18 * g)
		Tile.SNOW:
			var n := noise(x / 8.0, y / 8.0, 4, 4, 350) * 0.6 + noise(x / 4.0, y / 4.0, 8, 8, 351) * 0.4
			return Color(0.83, 0.88, 0.95).lerp(Color.WHITE, smoothstep(0.25, 0.60, n)).darkened(0.07 * speck(x, y, 352))
		Tile.STEEL:
			var v := 0.66 + 0.18 * g - 0.14 * smoothstep(0.60, 0.9, noise(x / 2.0, y / 16.0, 16, 2, 360))
			var c := Color(v * 0.97, v, v * 1.03)
			return c.lerp(Color(0.45, 0.30, 0.20), 0.6 * smoothstep(0.76, 0.92, noise(x / 5.33, y / 8.0, 6, 4, 361)))
		Tile.RUST:
			var n := noise(x / 8.0, y / 8.0, 4, 4, 370) * 0.6 + g * 0.5
			var c := Color(0.27, 0.15, 0.10).lerp(Color(0.62, 0.36, 0.19), smoothstep(0.25, 0.80, n))
			return c.lerp(Color(0.74, 0.50, 0.30), 0.5) if speck(x, y, 371) > 0.94 else c
		Tile.CONCRETE:
			var v := 0.50 + 0.22 * g - 0.14 * smoothstep(0.5, 0.85, noise(x / 4.0, y / 16.0, 8, 2, 380))
			var hole := speck(x / 2, y / 2, 381) > 0.965
			return Color(v, v * 0.985, v * 0.96).darkened(0.35 if hole else 0.0)
		Tile.STONE:
			var v := 0.36 + 0.34 * noise(x / 8.0, y / 8.0, 4, 4, 390) + 0.22 * g - 0.08
			var crack := absf(noise(x / 8.0, y / 8.0, 4, 4, 391) - 0.5)
			v *= 0.62 + 0.38 * smoothstep(0.0, 0.045, crack)
			return Color(v * 1.02, v * 0.97, v * 0.92)
		Tile.CLOTH:
			var fold := noise(x / 5.33, y / 16.0, 6, 2, 400)
			var v := 0.80 + 0.20 * smoothstep(0.3, 0.7, fold) - 0.10 * speck(x, y, 401)
			if (x + y) % 2 == 0:
				v -= 0.03
			return Color(v, v, v)
		Tile.TREAD:
			var v := 0.20 + 0.14 * g
			if y % 8 < 3:
				v += 0.17
			elif y % 8 == 3:
				v *= 0.4
			return Color(v * 1.04, v, v * 0.97)
		Tile.PAINT:
			# Pale, so that the tint paints it. Chipped, and dirty in streaks.
			var v := 0.90 - 0.14 * g - 0.12 * smoothstep(0.55, 0.9, noise(x / 2.0, y / 16.0, 16, 2, 410))
			var c := Color(v, v, v)
			if noise(x / 2.67, y / 2.67, 12, 12, 411) > 0.88:
				c = Color(0.50, 0.36, 0.28)
			return c
		Tile.GLASS:
			var slope := smoothstep(0.42, 0.50, noise((x + y) / 10.67, 0.5, 6, 2, 420))
			var c := Color(0.11, 0.15, 0.21).lerp(Color(0.36, 0.45, 0.54), slope * 0.7)
			var rim := minf(minf(x, 31 - x), minf(y * 1.4, (31 - y) * 0.7)) + 4.0 * noise(x / 4.0, y / 4.0, 8, 8, 421)
			return c.lerp(Color(0.80, 0.87, 0.93), 0.75 * (1.0 - smoothstep(2.0, 6.0, rim)))
		Tile.ROPE:
			var t := fposmod(x + y * 1.0, 8.0) / 8.0
			return Color(0.34, 0.26, 0.18).lerp(Color(0.78, 0.68, 0.52), sin(t * PI)).darkened(0.2 * g)
		Tile.ICE:
			var a := noise(x / 2.67, y / 16.0, 12, 2, 430)
			var v := clampf(a * 0.7 + g * 0.45, 0.0, 1.0)
			return Color(0.46, 0.68, 0.84).lerp(Color(0.95, 0.99, 1.0), v)
		Tile.MOSS:
			var v := 0.36 + 0.40 * noise(x / 6.4, y / 6.4, 5, 5, 440) + 0.15 * g
			var crack := absf(noise(x / 10.67, y / 5.33, 3, 6, 441) - 0.5)
			v *= 0.55 + 0.45 * smoothstep(0.0, 0.05, crack)
			var c := Color(v * 0.98, v * 0.96, v * 0.95)
			var spot := noise(x / 4.0, y / 4.0, 8, 8, 442)
			if spot > 0.72:
				c = c.lerp(Color(0.60, 0.62, 0.42) if spot < 0.84 else Color(0.70, 0.46, 0.22), 0.55)
			return c
	return Color(1, 1, 1, 0)
