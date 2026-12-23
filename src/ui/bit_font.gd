class_name BitFont
extends RefCounted
## Coldline's own lettering as small bitmaps: chunky, bevelled, outlined, with a
## colour ramp down each letter. Glyphs are plotted pixel by pixel from the
## stroke table below, so nothing is ever finer than one HUD pixel.

const GLYPHS := {
	"A": "0,6 0,1 1,0 3,0 4,1 4,6|0,3.6 4,3.6", "B": "0,0 3,0 4,1 4,2 3,3 0,3|3,3 4,4 4,5 3,6 0,6 0,0",
	"C": "4,1 3,0 1,0 0,1 0,5 1,6 3,6 4,5", "D": "0,0 3,0 4,1 4,5 3,6 0,6 0,0", "E": "4,0 0,0 0,6 4,6|0,3 3,3",
	"F": "4,0 0,0 0,6|0,3 3,3", "G": "4,1 3,0 1,0 0,1 0,5 1,6 3,6 4,5 4,3.2 2.2,3.2", "H": "0,0 0,6|4,0 4,6|0,3 4,3",
	"I": "0,0 0,6", "J": "4,0 4,5 3,6 1,6 0,5", "K": "0,0 0,6|4,0 0,3.6|1.5,2.6 4,6", "L": "0,0 0,6 4,6",
	"M": "0,6 0,0 2.5,3 5,0 5,6", "N": "0,6 0,0 4,6 4,0", "O": "1,0 3,0 4,1 4,5 3,6 1,6 0,5 0,1 1,0",
	"P": "0,6 0,0 3,0 4,1 4,2.4 3,3.4 0,3.4", "Q": "1,0 3,0 4,1 4,5 3,6 1,6 0,5 0,1 1,0|2.4,4.2 4.2,6.4",
	"R": "0,6 0,0 3,0 4,1 4,2.4 3,3.4 0,3.4|2,3.4 4,6", "S": "4,1 3,0 1,0 0,1 0,2 1,3 3,3 4,4 4,5 3,6 1,6 0,5",
	"T": "0,0 4,0|2,0 2,6", "U": "0,0 0,5 1,6 3,6 4,5 4,0", "V": "0,0 2,6 4,0", "W": "0,0 1,6 2.5,2.5 4,6 5,0",
	"X": "0,0 4,6|4,0 0,6", "Y": "0,0 2,3 4,0|2,3 2,6", "Z": "0,0 4,0 0,6 4,6",
	"0": "1,0 3,0 4,1 4,5 3,6 1,6 0,5 0,1 1,0", "1": "0.6,1.2 2,0 2,6", "2": "0,1 1,0 3,0 4,1 4,2.2 0,6 4,6",
	"3": "0,0 4,0 2,2.6 3,2.6 4,3.6 4,5 3,6 1,6 0,5", "4": "3,6 3,0 0,4 4,4", "5": "4,0 0,0 0,2.6 3,2.6 4,3.6 4,5 3,6 0,6",
	"6": "3.6,0 1.4,0 0,1.6 0,5 1,6 3,6 4,5 4,3.8 3,2.8 0,2.8", "7": "0,0 4,0 1.4,6",
	"8": "1,0 3,0 4,1 4,2 3,3 1,3 0,2 0,1 1,0|1,3 0,4 0,5 1,6 3,6 4,5 4,4 3,3", "9": "4,3.2 1,3.2 0,2.2 0,1 1,0 3,0 4,1 4,4.4 2.6,6 0.4,6",
	".": "0,5.9 0,6", ",": "0.3,5.6 0,6.8", ":": "0,1.9 0,2|0,4.9 0,5", "-": "0,3 2.4,3", "+": "0,3 3,3|1.5,1.5 1.5,4.5",
	"/": "0,6 3,0", "%": "0,6 4,0|0.4,0.6 0.4,1.2|3.6,4.8 3.6,5.4", "'": "0,0 0,1.4", "!": "0,0 0,4|0,5.9 0,6",
	"?": "0,1 1,0 3,0 4,1 4,2 2,3.4 2,4|2,5.9 2,6", "(": "1.2,0 0,1.4 0,4.6 1.2,6", ")": "0,0 1.2,1.4 1.2,4.6 0,6",
	"<": "2.4,1 0,3 2.4,5", ">": "0,1 2.4,3 0,5", "=": "0,2 3,2|0,4 3,4", "*": "0,1.5 3,4.5|3,1.5 0,4.5",
}
const NARROW := {"I": 0.0, ".": 0.0, ",": 0.3, ":": 0.0, "'": 0.0, "!": 0.0, "1": 2.0, "-": 2.4, "+": 3.0, "/": 3.0, "(": 1.2, ")": 1.2, "<": 2.4, ">": 2.4, "M": 5.0, "W": 5.0, "=": 3.0, "*": 3.0}

## Per size: pixels per grid unit, brush size, slant (pixels of shift per row).
const SMALL := {name = "s", k = 1.0, brush = 1, slant = 0.0, gap = 2}
const MED := {name = "m", k = 2.0, brush = 3, slant = 0.22, gap = 2}
const LARGE := {name = "l", k = 2.7, brush = 5, slant = 0.22, gap = 2}
const HUGE := {name = "h", k = 5.0, brush = 9, slant = 0.22, gap = 1}

## Colour ramps, top to bottom.
const GOLD: Array[Color] = [Color(1.0, 0.97, 0.55), Color(1.0, 0.70, 0.10), Color(0.90, 0.30, 0.02)]
const SNOW: Array[Color] = [Color(1.0, 1.0, 1.0), Color(0.80, 0.90, 1.0), Color(0.42, 0.58, 0.92)]
const FROST: Array[Color] = [Color(0.85, 1.0, 1.0), Color(0.25, 0.85, 0.95), Color(0.05, 0.40, 0.80)]
const FIRE: Array[Color] = [Color(1.0, 0.75, 0.45), Color(0.98, 0.25, 0.15), Color(0.62, 0.02, 0.12)]
const EDGE := Color(0.05, 0.05, 0.20)

static var _cache := {}


static func height(style: Dictionary) -> int:
	return int(6.0 * style.k) + int(style.brush)


static func _cell(ch: String, style: Dictionary) -> int:
	if ch == " ":
		return int(3.0 * style.k) + 1
	return int((NARROW.get(ch, 4.0) as float) * style.k) + int(style.brush) + int(style.gap)


static func width(text: String, style: Dictionary) -> int:
	var w := 0
	for ch in text.to_upper():
		w += _cell(ch, style)
	return w


## Draws with the top-left of the letters at `at`. `align`: 0 left, 0.5 centre, 1 right.
static func draw(ci: CanvasItem, at: Vector2, text: String, style: Dictionary, ramp: Array[Color], align := 0.0) -> void:
	text = text.to_upper()
	var x := int(at.x - width(text, style) * align)
	for ch in text:
		if ch != " ":
			ci.draw_texture(_glyph(ch, style, ramp), Vector2(x - 1, int(at.y) - 1))
		x += _cell(ch, style)


## The same lettering as an image, for signs in the world.
static func image(text: String, style: Dictionary, ramp: Array[Color]) -> Image:
	text = text.to_upper()
	var out := Image.create(width(text, style) + 8 + int(height(style) * style.slant), height(style) + 3, false, Image.FORMAT_RGBA8)
	var x := 0
	for ch in text:
		if ch != " ":
			var g := _glyph(ch, style, ramp).get_image()
			out.blend_rect(g, Rect2i(Vector2i.ZERO, g.get_size()), Vector2i(x, 0))
		x += _cell(ch, style)
	return out


static func _glyph(ch: String, style: Dictionary, ramp: Array[Color]) -> ImageTexture:
	var key := "%s%s%s" % [style.name, ch, ramp[1].to_html()]
	if not _cache.has(key):
		_cache[key] = ImageTexture.create_from_image(_plot(ch, style, ramp))
	return _cache[key]


static func _plot(ch: String, style: Dictionary, ramp: Array[Color]) -> Image:
	var k: float = style.k
	var brush: int = style.brush
	var h := height(style)
	var lean := int(h * style.slant)
	var w := int((NARROW.get(ch, 4.0) as float) * k) + brush + lean + int(k)
	var on := {}
	for part in (GLYPHS.get(ch, GLYPHS["?"]) as String).split("|"):
		var pts := part.split(" ")
		for i in pts.size() - 1:
			var p := pts[i].split(",")
			var q := pts[i + 1].split(",")
			var a := Vector2(p[0].to_float(), p[1].to_float()) * k
			var b := Vector2(q[0].to_float(), q[1].to_float()) * k
			var steps := maxi(int(a.distance_to(b) * 3.0), 1)
			for n in steps + 1:
				var c := a.lerp(b, float(n) / steps).round()
				for by in brush:
					for bx in brush:
						# Knock the corners off big brushes for a cast-metal look.
						if brush >= 5 and (bx == 0 or bx == brush - 1) and (by == 0 or by == brush - 1):
							continue
						on[Vector2i(int(c.x) + bx, int(c.y) + by)] = true
	var lit := {}
	for c: Vector2i in on:
		lit[Vector2i(c.x + int((h - 1 - c.y) * style.slant) + 1, c.y + 1)] = true
	var img := Image.create(w + 5, h + 5, false, Image.FORMAT_RGBA8)
	# Outline first, one pixel thicker below and right.
	for c: Vector2i in lit:
		for dy in range(-1, 3 if brush > 3 else 2):
			for dx in range(-1, 3 if brush > 3 else 2):
				_dot(img, c.x + dx, c.y + dy, EDGE)
	for c: Vector2i in lit:
		var t := float(c.y - 1) / maxf(h - 1, 1.0)
		var col := ramp[0].lerp(ramp[1], t * 2.0) if t < 0.5 else ramp[1].lerp(ramp[2], t * 2.0 - 1.0)
		if brush == 1:
			col = ramp[0].lerp(ramp[1], t)
		elif not lit.has(c + Vector2i(0, -1)) or not lit.has(c + Vector2i(-1, 0)):
			col = col.lerp(Color.WHITE, 0.55)
		elif not lit.has(c + Vector2i(0, 1)) or not lit.has(c + Vector2i(1, 0)):
			col = col.darkened(0.30)
		_dot(img, c.x, c.y, col)
	return img


static func _dot(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)
