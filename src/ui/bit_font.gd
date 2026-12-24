class_name BitFont
extends RefCounted
## The game's own lettering: chiselled blocks in hard square pixels, leaning a
## little, with a dark outline and drop shadow. Letters are plotted square by
## square from the stroke table below. Larger sizes use larger squares.

const GLYPHS := {
	"A": "0,6 0,1 1,0 3,0 4,1 4,6|0,3.6 4,3.6", "B": "0,0 3,0 4,1 4,2 3,3 0,3|3,3 4,4 4,5 3,6 0,6 0,0",
	"C": "4,1 3,0 1,0 0,1 0,5 1,6 3,6 4,5", "D": "0,0 3,0 4,1 4,5 3,6 0,6 0,0", "E": "4,0 0,0 0,6 4,6|0,3 3,3",
	"F": "4,0 0,0 0,6|0,3 3,3", "G": "4,1 3,0 1,0 0,1 0,5 1,6 3,6 4,5 4,3.2 2.2,3.2", "H": "0,0 0,6|4,0 4,6|0,3 4,3",
	"I": "0,0 0,6", "J": "4,0 4,5 3,6 1,6 0,5", "K": "0,0 0,6|4,0 0,3.6|1.5,2.6 4,6", "L": "0,0 0,6 4,6",
	"M": "0,6 0,0 3,3 6,0 6,6", "N": "0,6 0,0 4,6 4,0", "O": "1,0 3,0 4,1 4,5 3,6 1,6 0,5 0,1 1,0",
	"P": "0,6 0,0 3,0 4,1 4,2.4 3,3.4 0,3.4", "Q": "1,0 3,0 4,1 4,5 3,6 1,6 0,5 0,1 1,0|2.4,4.2 4.2,6.4",
	"R": "0,6 0,0 3,0 4,1 4,2.4 3,3.4 0,3.4|2,3.4 4,6", "S": "4,1 3,0 1,0 0,1 0,2 1,3 3,3 4,4 4,5 3,6 1,6 0,5",
	"T": "0,0 4,0|2,0 2,6", "U": "0,0 0,5 1,6 3,6 4,5 4,0", "V": "0,0 2,6 4,0", "W": "0,0 0,6 3,3 6,6 6,0",
	"X": "0,0 4,6|4,0 0,6", "Y": "0,0 2,3 4,0|2,3 2,6", "Z": "0,0 4,0 0,6 4,6",
	"0": "1,0 3,0 4,1 4,5 3,6 1,6 0,5 0,1 1,0", "1": "0.6,1.2 2,0 2,6", "2": "0,1 1,0 3,0 4,1 4,2 3,3 1,3 0,4 0,6 4,6",
	"3": "0,0 3,0 4,1 4,2 3,3 1.2,3|3,3 4,4 4,5 3,6 0,6", "4": "3,6 3,0 0,4 4,4", "5": "4,0 0,0 0,2.6 3,2.6 4,3.6 4,5 3,6 0,6",
	"6": "3.6,0 1.4,0 0,1.6 0,5 1,6 3,6 4,5 4,3.8 3,2.8 0,2.8", "7": "0,0 4,0 1.4,6",
	"8": "1,0 3,0 4,1 4,2 3,3 1,3 0,2 0,1 1,0|1,3 0,4 0,5 1,6 3,6 4,5 4,4 3,3", "9": "4,3.2 1,3.2 0,2.2 0,1 1,0 3,0 4,1 4,4.4 2.6,6 0.4,6",
	".": "0,5.9 0,6", ",": "0.3,5.6 0,6.8", ":": "0,1.9 0,2|0,4.9 0,5", "-": "0,3 2.4,3", "+": "0,3 3,3|1.5,1.5 1.5,4.5",
	"/": "0,6 3,0", "%": "0,6 4,0|0.4,0.6 0.4,1.2|3.6,4.8 3.6,5.4", "'": "0,0 0,1.4", "!": "0,0 0,4|0,5.9 0,6",
	"?": "0,1 1,0 3,0 4,1 4,2 2,3.4 2,4|2,5.9 2,6", "(": "1.2,0 0,1.4 0,4.6 1.2,6", ")": "0,0 1.2,1.4 1.2,4.6 0,6",
	"<": "2.4,1 0,3 2.4,5", ">": "0,1 2.4,3 0,5", "=": "0,2 3,2|0,4 3,4", "*": "0,1.5 3,4.5|3,1.5 0,4.5",
}
const NARROW := {"I": 0.0, ".": 0.0, ",": 0.3, ":": 0.0, "'": 0.0, "!": 0.0, "1": 2.0, "-": 2.4, "+": 3.0, "/": 3.0, "(": 1.2, ")": 1.2, "<": 2.4, ">": 2.4, "M": 6.0, "W": 6.0, "=": 3.0, "*": 3.0}

## Per size: `cell` is how many picture pixels one square of the lettering covers.
## The rest are in those squares: grid unit across (k) and down (tall), half the
## stroke across (rx) and down (ry), lean per row, and the gap between letters.
const SMALL := {name = "s", cell = 1, k = 1.0, tall = 1.0, rx = 0.5, ry = 0.5, slant = 0.0, gap = 2}
const MED := {name = "m", cell = 1, k = 2.0, tall = 1.6667, rx = 1.0, ry = 1.0, slant = 0.13, gap = 2}
const TITLE := {name = "t", cell = 1, k = 2.5, tall = 2.5, rx = 1.5, ry = 1.5, slant = 0.13, gap = 2}
const LARGE := {name = "l", cell = 2, k = 1.5, tall = 1.5, rx = 1.0, ry = 1.0, slant = 0.13, gap = 1}
const BIG := {name = "b", cell = 2, k = 2.25, tall = 2.0, rx = 1.5, ry = 1.5, slant = 0.13, gap = 1}
const HUGE := {name = "h", cell = 3, k = 2.25, tall = 2.5, rx = 2.0, ry = 1.5, slant = 0.13, gap = 1}

## Colour bands, top to bottom.
const GOLD: Array[Color] = [Color(1.0, 0.94, 0.59), Color(1.0, 0.81, 0.20), Color(0.94, 0.55, 0.08)]
const SNOW: Array[Color] = [Color(1.0, 1.0, 1.0), Color(0.86, 0.90, 0.95), Color(0.70, 0.77, 0.88)]
const FROST: Array[Color] = [Color(0.92, 0.97, 1.0), Color(0.63, 0.83, 0.96), Color(0.31, 0.55, 0.84)]
const FIRE: Array[Color] = [Color(1.0, 0.75, 0.35), Color(1.0, 0.47, 0.12), Color(0.80, 0.20, 0.08)]
const EDGE := Color(0.055, 0.063, 0.157)

static var _cache := {}


static func height(style: Dictionary) -> int:
	return _rows(style) * (style.cell as int)


static func _rows(style: Dictionary) -> int:
	return roundi(6.0 * style.tall + 2.0 * style.ry)


static func _cell(ch: String, style: Dictionary) -> int:
	if ch == " ":
		return (roundi(2.4 * style.k) + 1) * (style.cell as int)
	return (_columns(ch, style) + (style.gap as int)) * (style.cell as int)


static func _columns(ch: String, style: Dictionary) -> int:
	return roundi((NARROW.get(ch, 4.0) as float) * style.k + 2.0 * style.rx)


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
			ci.draw_texture(_glyph(ch, style, ramp), Vector2(x - (style.cell as int), int(at.y) - (style.cell as int)))
		x += _cell(ch, style)


## The same lettering as an image, for signs in the world.
static func image(text: String, style: Dictionary, ramp: Array[Color]) -> Image:
	text = text.to_upper()
	var out := Image.create(width(text, style) + 4 * (style.cell as int) + int(height(style) * style.slant), height(style) + 3 * (style.cell as int), false, Image.FORMAT_RGBA8)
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


## The letter in hard squares: three flat bands of colour, a lit and a shaded edge
## on the larger sizes, a dark outline all round and a shadow one square down.
static func _plot(ch: String, style: Dictionary, ramp: Array[Color]) -> Image:
	var rows := _rows(style)
	var face := _face(ch, style)
	var wide := _columns(ch, style) + int((rows - 1) * style.slant) + 3
	var img := Image.create(wide, rows + 3, false, Image.FORMAT_RGBA8)
	for y in rows + 3:
		for x in wide:
			var at := Vector2i(x - 1, y - 1)
			if face.has(at):
				var col := ramp[clampi(at.y * 3 / rows, 0, 2)]
				if style.cell > 1:
					if not face.has(at + Vector2i.UP) or not face.has(at + Vector2i.LEFT):
						col = col.lerp(Color.WHITE, 0.65)
					elif not face.has(at + Vector2i.DOWN) or not face.has(at + Vector2i.RIGHT):
						col = col.darkened(0.20 if style.rx < 1.5 else 0.40)   # thin strokes are half shade
				img.set_pixel(x, y, col)
			elif _near(face, at) or _near(face, at - Vector2i.ONE):
				img.set_pixel(x, y, EDGE)
	if style.cell > 1:
		img.resize(wide * (style.cell as int), (rows + 3) * (style.cell as int), Image.INTERPOLATE_NEAREST)
	return img


static func _near(face: Dictionary, at: Vector2i) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if face.has(at + Vector2i(dx, dy)):
				return true
	return false


## The squares a letter fills: a flat-ended pen drawn along its strokes, then
## whole rows pushed sideways for the lean.
static func _face(ch: String, style: Dictionary) -> Dictionary:
	var pen := Vector2(style.rx, style.ry)
	var rows := _rows(style)
	var out := {}
	for part in (GLYPHS.get(ch, GLYPHS["?"]) as String).split("|"):
		var pts := PackedVector2Array()
		for q in part.split(" "):
			var v := q.split(",")
			pts.append(Vector2(v[0].to_float() * style.k, v[1].to_float() * style.tall) + pen)
		for i in pts.size() - 1:
			var run := (pts[i + 1] - pts[i]).abs()
			var long: bool = run.x > 0.4 * style.k and run.y > 1.5 * style.tall   # a thinner pen keeps N and W open
			var steps := maxi(1, ceili(pts[i].distance_to(pts[i + 1]) * 8.0))
			for n in steps + 1:
				var p := pts[i].lerp(pts[i + 1], float(n) / steps)
				# Squares whose middle is under the pen. The nudge settles ties one way.
				var deep := 0.5 if long and n > 0 and n < steps else pen.y
				for y in range(roundi(p.y - deep + 0.001), roundi(p.y + deep + 0.001)):
					for x in range(roundi(p.x - pen.x + 0.001), roundi(p.x + pen.x + 0.001)):
						out[Vector2i(x + int((rows - 1 - y) * style.slant), y)] = true
	return out
