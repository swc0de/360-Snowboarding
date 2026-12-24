class_name SegFont
extends RefCounted
## The lettering on the screen: letters built of bars, like the figures on a
## microwave clock, with a hair of dark where two bars meet. Plotted square by
## square with a slight lean, a dark outline and a drop shadow.
## Signs out in the world have BitFont, in larger squares.

## Pages are laid out as if the picture were 240 lines tall, and drawn with this
## many squares to the line: 360 to the height of the picture.
const GRID := 1.5

## The bars that make each letter:
##    aaa        i, l   upper and lower half of a middle upright
##   f   b       1, 2   left and right half of g
##    ggg        #      straight back and round shoulders, so that B and D
##   e   c              do not pass for 8 and 0
##    ddd        |x,y x,y   a sloping bar, 0 to 1 across and down
const BARS := {
	"A": "abcefg", "B": "abcdefg#", "C": "adef", "D": "abcdef#", "E": "adefg", "F": "aefg", "G": "acdef2", "H": "bcefg", "I": "ef", "J": "bcde",
	"K": "ef1|.5,.5 1,0|.5,.5 1,1", "L": "def", "M": "bcef|0,0 .5,.55|1,0 .5,.55", "N": "bcef|0,0 1,1", "O": "abcdef", "P": "abefg",
	"Q": "abcdef|.55,.6 1,1", "R": "abefg|.45,.5 1,1", "S": "acdfg", "T": "ail", "U": "bcdef", "V": "|0,0 .5,1|1,0 .5,1",
	"W": "bcef|0,1 .5,.45|1,1 .5,.45", "X": "|0,0 1,1|1,0 0,1", "Y": "l|0,0 .5,.55|1,0 .5,.55", "Z": "ad|1,0 0,1",
	"0": "abcdef", "1": "bc", "2": "abdeg", "3": "abcdg", "4": "bcfg", "5": "acdfg", "6": "acdefg", "7": "abc", "8": "abcdefg", "9": "abcdfg",
}
## Where each bar runs from and to: left, centre or right, then top, middle or bottom.
const ENDS := {
	"a": ["LT", "RT"], "b": ["RT", "RM"], "c": ["RM", "RB"], "d": ["LB", "RB"], "e": ["LM", "LB"], "f": ["LT", "LM"],
	"g": ["LM", "RM"], "1": ["LM", "CM"], "2": ["CM", "RM"], "i": ["CT", "CM"], "l": ["CM", "CB"],
}

## Per size: `line` is the height it takes up on a page. The rest are in squares:
## height, width, width of M and W, thickness of a bar, dark between bars (0: only
## a corner left out), outline, and the gap between letters.
const SMALL := {name = "s", line = 7, tall = 8, wide = 5, broad = 7, bar = 1, cut = 0, rim = 1, gap = 2}
const MED := {name = "m", line = 12, tall = 12, wide = 8, broad = 11, bar = 2, cut = 1, rim = 1, gap = 3}
const TITLE := {name = "t", line = 18, tall = 19, wide = 12, broad = 17, bar = 3, cut = 1, rim = 1, gap = 3}
const LARGE := {name = "l", line = 22, tall = 21, wide = 13, broad = 17, bar = 3, cut = 1, rim = 1, gap = 3}
const BIG := {name = "b", line = 30, tall = 29, wide = 18, broad = 25, bar = 5, cut = 1, rim = 1, gap = 4}
const HUGE := {name = "h", line = 54, tall = 57, wide = 34, broad = 44, bar = 9, cut = 2, rim = 2, gap = 6}
const LEAN := 0.13

## Colours from top to bottom, shared with the signs.
const GOLD := BitFont.GOLD
const SNOW := BitFont.SNOW
const FROST := BitFont.FROST
const FIRE := BitFont.FIRE
const EDGE := BitFont.EDGE

static var _cache := {}


static func height(style: Dictionary) -> int:
	return style.line


static func width(text: String, style: Dictionary) -> int:
	return ceili(_long(text.to_upper(), style) / GRID)


## From the start of one letter to the start of the next, on the page.
static func step(ch: String, style: Dictionary) -> float:
	return _long(ch.to_upper(), style) / GRID


## Draws with the top left of the line at `at`. `align`: 0 left, 0.5 centre, 1 right.
## Letters always land on whole squares.
static func draw(ci: CanvasItem, at: Vector2, text: String, style: Dictionary, ramp: Array[Color], align := 0.0) -> void:
	text = text.to_upper()
	var x := roundi(at.x * GRID - _long(text, style) * align) - (style.rim as int)
	var y := roundi((at.y + style.line * 0.5) * GRID - style.tall * 0.5) - (style.rim as int)
	for ch in text:
		if ch != " ":
			var t := _glyph(ch, style, ramp)
			ci.draw_texture_rect(t, Rect2(Vector2(x, y) / GRID, t.get_size() / GRID), false)
		x += _long(ch, style)


## Length in squares.
static func _long(text: String, style: Dictionary) -> int:
	var w := 0
	for ch in text:
		w += (maxi(3, roundi(style.wide * 0.55)) if ch == " " else _columns(ch, style)) + (style.gap as int)
	return w


static func _columns(ch: String, style: Dictionary) -> int:
	var bar: int = style.bar
	if ch in "MW":
		return style.broad
	if ch in "I.,:'!":
		return bar
	if BARS.has(ch) or ch == "?":
		return style.wide      # a 1 is as wide as an 8, so a running clock stands still
	return bar + roundi((BitFont.NARROW.get(ch, 4.0) as float) / 4.0 * (style.wide - bar))


static func _glyph(ch: String, style: Dictionary, ramp: Array[Color]) -> ImageTexture:
	var key := "%s%s%s" % [style.name, ch, ramp[1].to_html()]
	if not _cache.has(key):
		_cache[key] = ImageTexture.create_from_image(_plot(ch, style, ramp))
	return _cache[key]


## The letter in colour over its outline and shadow.
static func _plot(ch: String, style: Dictionary, ramp: Array[Color]) -> Image:
	var tall: int = style.tall
	var rim: int = style.rim
	var lit := {}
	var squares := _face(ch, style)
	for v: Vector2i in squares:
		lit[v + Vector2i(int((tall - 1 - v.y) * LEAN), 0)] = squares[v]
	var face := Image.create(_columns(ch, style) + int(tall * LEAN) + rim * 3 + 2, tall + rim * 3 + 2, false, Image.FORMAT_RGBA8)
	var dark := face.duplicate() as Image
	for v: Vector2i in lit:
		var at := v + Vector2i.ONE * rim
		if not Rect2i(Vector2i.ZERO, face.get_size()).has_point(at):
			continue
		if not lit[v]:
			face.set_pixelv(at, EDGE)
			continue
		# Seven flat bands of colour. Thick bars get a lit and a shaded edge.
		var k := clampf(floorf(float(v.y) / tall * 7.0) / 6.0, 0.0, 1.0)
		var col := ramp[0].lerp(ramp[1], clampf(k * 2.0, 0.0, 1.0)).lerp(ramp[2], clampf(k * 2.0 - 1.0, 0.0, 1.0))
		if style.bar >= 5:
			if not lit.get(v + Vector2i.UP, false) or not lit.get(v + Vector2i.LEFT, false):
				col = col.lerp(Color.WHITE, 0.45)
			elif not lit.get(v + Vector2i.DOWN, false) or not lit.get(v + Vector2i.RIGHT, false):
				col = col.darkened(0.22)
		face.set_pixelv(at, col)
		dark.set_pixelv(at, EDGE)
	var all := Rect2i(Vector2i.ZERO, face.get_size())
	var out := Image.create(all.size.x, all.size.y, false, Image.FORMAT_RGBA8)
	for y in range(-rim, rim * 2 + 1):
		for x in range(-rim, rim * 2 + 1):
			if (x <= rim and y <= rim) or (x >= 0 and y >= 0):   # all round, then again a step down and right
				out.blend_rect(dark, all, Vector2i(x, y))
	out.blend_rect(face, all, Vector2i.ZERO)
	return out


## The squares of a letter standing straight: true where lit, false in the dark
## between two bars.
static func _face(ch: String, style: Dictionary) -> Dictionary:
	var out := {}
	var bar: int = style.bar
	var tall: int = style.tall
	var w := _columns(ch, style)
	var col := {"L": 0, "C": (w - bar) / 2, "R": w - bar}
	if ch == "1":
		col.R = (w - bar) * 2 / 3      # nearer the middle, or it would leave a hole before it
	var row := {"T": 0, "M": (tall - bar) / 2, "B": tall - bar}
	match ch:
		".": _fill(out, 0, tall - bar, bar, tall)
		",": _fill(out, 0, tall - bar, bar, tall + maxi(1, bar / 2))
		"'": _fill(out, 0, 0, bar, maxi(2, tall / 4))
		"-": _fill(out, 0, row.M, w, row.M + bar)
		":":
			var up: int = tall / 3 - bar / 2
			_fill(out, 0, up, bar, up + bar)
			_fill(out, 0, tall - up - bar, bar, tall - up)
		"!":
			_fill(out, 0, 0, bar, tall - bar * 2)
			_fill(out, 0, tall - bar, bar, tall)
		"?":
			_bars("ab2", out, col, row, style)
			_fill(out, col.C, row.M, col.C + bar, tall - bar * 2)
			_fill(out, col.C, tall - bar, col.C + bar, tall)
		_:
			if not BARS.has(ch):
				return _pen(ch, style, w)
			var parts := (BARS[ch] as String).split("|")
			_bars(parts[0], out, col, row, style)
			for i in range(1, parts.size()):
				_slope(parts[i], out, w, style)
	return out


static func _fill(out: Dictionary, x0: int, y0: int, x1: int, y1: int) -> void:
	for y in range(y0, y1):
		for x in range(x0, x1):
			out[Vector2i(x, y)] = true


static func _bars(names: String, out: Dictionary, col: Dictionary, row: Dictionary, style: Dictionary) -> void:
	var bar: int = style.bar
	var solid := "#" in names
	var meet := {}            # which ways bars leave each corner
	for c in names:
		if not ENDS.has(c):
			continue
		var from: String = ENDS[c][0]
		var to: String = ENDS[c][1]
		_fill(out, col[from[0]], row[from[1]], col[to[0]] + bar, row[to[1]] + bar)
		var flat := from[1] == to[1]
		meet[from] = meet.get(from, "") + ("R" if flat else "D")
		meet[to] = meet.get(to, "") + ("L" if flat else "U")
	if names.begins_with("ai"):
		meet["CT"] = "LRD"    # the stem of a T hangs from the middle of a bar
	for k: String in meet:
		_part(out, Vector2i(col[k[0]], row[k[1]]), meet[k], style, solid and k[0] == "L")
	if solid and bar > 1:
		var bite := ceili(bar * 0.9) + 1
		var right: int = col.R + bar - 1
		for v: Vector2i in out.keys():
			var side := right - v.x
			var waist: bool = "g" in names and side + absi(v.y - ((style.tall as int) - 1) / 2) < bite - 1
			if side + v.y < bite or side + (style.tall as int) - 1 - v.y < bite or waist:
				out.erase(v)


## Leaves a line dark where bars meet: straight across, on the slant round a
## corner, or both where three come together.
static func _part(out: Dictionary, at: Vector2i, ways: String, style: Dictionary, solid: bool) -> void:
	var bar: int = style.bar
	var cut: int = ((style.cut as int) - 1) * 2
	if ways.length() < 2:
		return
	var flat := "L" in ways and "R" in ways
	var upright := "U" in ways and "D" in ways
	for v in bar:
		for u in bar:
			var a := u * 2 - (bar - 1)      # twice the way from the middle
			var c := v * 2 - (bar - 1)
			var dark := false
			if ways.length() == 3:
				# Along the side with no bar, and slanting to the two corners facing it.
				var away := (a * (-1 if not "L" in ways else 1)) if upright else (c * (-1 if not "U" in ways else 1))
				dark = bar > 2 and (absi(c if upright else a) <= cut and not solid if away > 0 else absi(absi(a) - absi(c)) <= cut and not (solid and away == 0))
			elif flat or upright:
				var across := c if upright else a
				dark = not solid and (across < 0 if bar == 2 else absi(across) <= cut)
			else:
				a *= 1 if "R" in ways else -1
				c *= 1 if "D" in ways else -1
				if bar == 1:
					dark = not solid
				elif bar == 2:
					dark = a < 0 and c < 0 and not solid
				else:
					dark = absi(a - c) <= cut and not (solid and a <= 0)
			if dark:
				out[at + Vector2i(u, v)] = false


## A sloping bar, stopping a square short of the ones already there.
static func _slope(ends: String, out: Dictionary, w: int, style: Dictionary) -> void:
	var bar: int = style.bar
	var q := ends.replace(" ", ",").split(",")
	var from := Vector2(q[0].to_float() * (w - bar), q[1].to_float() * ((style.tall as int) - 1))
	var to := Vector2(q[2].to_float() * (w - bar), q[3].to_float() * ((style.tall as int) - 1))
	if from.y > to.y:
		var swap := from
		from = to
		to = swap
	var thick := bar + (1 if bar > 2 and absf(to.x - from.x) > 0.45 * (to.y - from.y) else 0)
	var got := {}
	for y in range(roundi(from.y), roundi(to.y) + 1):
		var x := roundi(lerpf(from.x, to.x, (y - from.y) / maxf(to.y - from.y, 1.0))) - (thick - bar) / 2
		for d in thick:
			var v := Vector2i(clampi(x + d, 0, w - 1), y)
			var free := not out.has(v)
			if bar > 2:
				for n: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					free = free and not out.get(v + n, false)
			if free:
				got[v] = true
	out.merge(got)


## Odd signs: a square pen along the strokes the signs in the world use.
static func _pen(ch: String, style: Dictionary, w: int) -> Dictionary:
	var out := {}
	var bar: int = style.bar
	var across := (w - bar) / maxf(BitFont.NARROW.get(ch, 4.0), 0.1)
	var down := ((style.tall as int) - bar) / 6.0
	for part in (BitFont.GLYPHS.get(ch, BitFont.GLYPHS["-"]) as String).split("|"):
		var pts := PackedVector2Array()
		for q in part.split(" "):
			var v := q.split(",")
			pts.append(Vector2(v[0].to_float() * across, v[1].to_float() * down))
		for i in pts.size() - 1:
			var steps := maxi(1, ceili(pts[i].distance_to(pts[i + 1]) * 2.0))
			for n in steps + 1:
				var at := Vector2i(pts[i].lerp(pts[i + 1], float(n) / steps).round())
				_fill(out, at.x, at.y, at.x + bar, at.y + bar)
	return out
