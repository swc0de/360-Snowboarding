class_name BlockType
extends RefCounted
## Coldline's own typeface: chamfered block capitals on a 4 x 6 grid, always
## slanted. Drawn from strokes, so it is sharp at any size.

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
const SLANT := 0.20

static var _strokes := {}


static func _advance(ch: String) -> float:
	if ch == " ":
		return 3.2
	return (NARROW.get(ch, 4.0) as float) + 2.0


static func width(text: String, size: float) -> float:
	var w := 0.0
	for ch in text.to_upper():
		w += _advance(ch)
	return maxf(w - 2.0, 0.0) * size / 6.0


static func _paths(ch: String) -> Array:
	if not _strokes.has(ch):
		var out := []
		for part in (GLYPHS.get(ch, GLYPHS["?"]) as String).split("|"):
			var line := PackedVector2Array()
			for pt in part.split(" "):
				var xy := pt.split(",")
				line.append(Vector2(xy[0].to_float(), xy[1].to_float()))
			out.append(line)
		_strokes[ch] = out
	return _strokes[ch]


## Draws text with its top-left at `at`. `size` is cap height. `align` 0 left, 0.5 centre, 1 right.
static func draw(ci: CanvasItem, at: Vector2, text: String, size: float, col: Color, align := 0.0, shade := Color(0.03, 0.05, 0.16), weight := 1.15) -> void:
	text = text.to_upper()
	at.x -= width(text, size) * align
	if shade.a > 0.0:
		_pass(ci, at + Vector2(size, size) * 0.10, text, size, shade, weight * 1.25)
	_pass(ci, at, text, size, col, weight)


static func _pass(ci: CanvasItem, at: Vector2, text: String, size: float, col: Color, weight: float) -> void:
	var u := size / 6.0
	var half := weight * 0.5
	var quad := PackedVector2Array()
	quad.resize(4)
	for ch in text:
		if ch != " ":
			for line: PackedVector2Array in _paths(ch):
				var last := line.size() - 1
				var closed := line[0] == line[last]
				for i in last:
					var a := line[i]
					var b := line[i + 1]
					var d := (b - a).normalized() * half
					var n := Vector2(-d.y, d.x)
					# Run each end on just far enough to meet its neighbour in a clean mitre.
					var before := line[i - 1] if i > 0 else (line[last - 1] if closed else a)
					var after := line[i + 2] if i + 2 <= last else (line[1] if closed else b)
					var e0 := d * _mitre(before, a, b)
					var e1 := d * _mitre(a, b, after)
					quad[0] = a - e0 + n
					quad[1] = b + e1 + n
					quad[2] = b + e1 - n
					quad[3] = a - e0 - n
					for k in 4:
						var p := quad[k]
						quad[k] = at + Vector2(p.x + (6.0 - p.y) * SLANT, p.y) * u
					ci.draw_primitive(quad, PackedColorArray([col, col, col, col]), PackedVector2Array())
		at.x += _advance(ch) * u


static func _mitre(a: Vector2, b: Vector2, c: Vector2) -> float:
	if a == b or b == c:
		return 0.5
	return minf(tan(absf((b - a).angle_to(c - b)) * 0.5), 1.0)
