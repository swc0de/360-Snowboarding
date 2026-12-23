class_name BitFont
extends RefCounted
## Coldline's own lettering as small bitmaps: heavy, wide, leaning, with a hard
## drop shadow. Glyphs are drawn at HUD size from the stroke table below, with
## soft edges, so they blur slightly when enlarged as on an old television.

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

## Per size: pixels per grid unit across (k) and down (tall), half stroke width,
## slant (pixels of shift per row), gap and drop shadow in pixels.
const SMALL := {name = "s", k = 1.12, tall = 1.08, r = 0.66, slant = 0.0, gap = 1.5, drop = 0.7}
const MED := {name = "m", k = 1.95, tall = 1.45, r = 1.28, slant = 0.30, gap = 1.6, drop = 1.0}
const LARGE := {name = "l", k = 3.0, tall = 2.55, r = 2.15, slant = 0.30, gap = 1.8, drop = 1.6}
const BIG := {name = "b", k = 4.4, tall = 4.0, r = 3.0, slant = 0.28, gap = 2.0, drop = 2.0}
const HUGE := {name = "h", k = 6.0, tall = 6.0, r = 4.4, slant = 0.26, gap = 2.0, drop = 2.4}

## Colour ramps, top to bottom.
const GOLD: Array[Color] = [Color(1.0, 0.93, 0.50), Color(0.98, 0.78, 0.16), Color(0.84, 0.54, 0.05)]
const SNOW: Array[Color] = [Color(1.0, 1.0, 1.0), Color(0.92, 0.93, 0.94), Color(0.70, 0.72, 0.75)]
const FROST: Array[Color] = [Color(0.90, 0.97, 1.0), Color(0.60, 0.80, 0.94), Color(0.32, 0.52, 0.74)]
const FIRE: Array[Color] = [Color(1.0, 0.70, 0.35), Color(0.93, 0.36, 0.08), Color(0.66, 0.12, 0.04)]
const EDGE := Color(0.03, 0.03, 0.05)

static var _cache := {}


static func height(style: Dictionary) -> int:
	return int(ceilf(6.0 * style.tall + 2.0 * style.r))


static func _cell(ch: String, style: Dictionary) -> int:
	if ch == " ":
		return int(2.6 * style.k) + 1
	return roundi((NARROW.get(ch, 4.0) as float) * style.k + 2.0 * style.r + style.gap)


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
	var r: float = style.r
	var h := height(style)
	var segs := PackedVector2Array()
	for part in (GLYPHS.get(ch, GLYPHS["?"]) as String).split("|"):
		var pts := part.split(" ")
		for i in pts.size() - 1:
			for q: String in [pts[i], pts[i + 1]]:
				var v := q.split(",")
				segs.append(Vector2(v[0].to_float() * style.k + r, v[1].to_float() * style.tall + r))
	var drop: float = style.drop
	var w := int((NARROW.get(ch, 4.0) as float) * style.k + 2.0 * r + h * style.slant + drop) + 4
	var img := Image.create(w, h + 4, false, Image.FORMAT_RGBA8)
	for y in h + 4:
		var t := clampf((y - 1.0) / maxf(h - 1.0, 1.0), 0.0, 1.0)
		var col := ramp[0].lerp(ramp[1], t * 2.0) if t < 0.5 else ramp[1].lerp(ramp[2], t * 2.0 - 1.0)
		for x in w:
			var face := _cover(Vector2(x - 0.5, y - 0.5), segs, r, h, style.slant)
			var back := maxf(_cover(Vector2(x - 0.5 - drop, y - 0.5 - drop), segs, r + 0.35, h, style.slant), _cover(Vector2(x - 0.5, y - 0.5), segs, r + 0.7, h, style.slant) * 0.75)
			var a := face + back * (1.0 - face)
			if a > 0.004:
				img.set_pixel(x, y, Color(EDGE.lerp(col, face / a), a))
	return img


## How much of a pixel the strokes cover. `at` is in leaning glyph space.
static func _cover(at: Vector2, segs: PackedVector2Array, r: float, h: int, slant: float) -> float:
	at.x -= (h - at.y) * slant
	var best := 1e9
	for i in range(0, segs.size(), 2):
		best = minf(best, at.distance_squared_to(Geometry2D.get_closest_point_to_segment(at, segs[i], segs[i + 1])))
	return clampf(r - sqrt(best) + 0.5, 0.0, 1.0)
