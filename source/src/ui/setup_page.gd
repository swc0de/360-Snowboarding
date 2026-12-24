class_name SetupPage
extends Control
## The lettering over the hut. Laid out at 240 lines and drawn at 360, like the HUD.

const INK := Color(0.05, 0.04, 0.06)
const ORANGE := Color(0.90, 0.38, 0.06)
const BLUE := Color(0.10, 0.26, 0.66)
const HEADS := {"mode": "PICK A MODE", "party": "HOW MANY RIDING?", "course": "PICK A SLOPE", "rider": "WHO'S RIDING?", "board": "GRAB A BOARD", "ready": "READY TO DROP?"}
const RIDER_BARS: Array[String] = ["SPEED", "TURN", "JUMP", "BALANCE"]
const BAR_COLORS: Array[Color] = [Color(0.92, 0.20, 0.10), Color(0.98, 0.56, 0.08), Color(0.24, 0.50, 0.98), Color(0.16, 0.68, 0.34), Color(0.50, 0.84, 0.94)]
const ARROW_Y := 116.0

var menu: Setup


func _init(m: Setup) -> void:
	menu = m
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _slab(x: float, y: float, w: float, h: float, c: Color) -> void:
	var lean := h * 0.30
	draw_colored_polygon(PackedVector2Array([Vector2(x + lean, y), Vector2(x + w + lean, y), Vector2(x + w, y + h), Vector2(x, y + h)]), c)


## A band that is solid at one end and fades out at the other.
func _fade(r: Rect2, a: Color, b: Color, upright := true) -> void:
	var p := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	draw_polygon(p, PackedColorArray([a, a, b, b] if upright else [a, b, b, a]))


func _text(x: float, y: float, text: String, style: Dictionary, ramp: Array[Color], align := 0.0) -> void:
	SegFont.draw(self, Vector2(x, y), text, style, ramp, align)


## -1 or 1 if a click landed on an arrow, otherwise 0.
func side_of(at: Vector2) -> int:
	if absf(at.y - ARROW_Y) > 34.0:
		return 0
	return -1 if at.x < 46.0 else (1 if at.x > size.x - 46.0 else 0)


func _draw() -> void:
	var at := menu.station()
	if menu.leaving >= 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.94, 0.97, 1.0, smoothstep(0.75, 1.25, menu.leaving)))
		return
	if at == "title":
		_draw_title()
		return
	_draw_head(at)
	_draw_name(at)
	if menu.count() > 1:
		_draw_arrow(-1)
		_draw_arrow(1)
	match at:
		"rider":
			_draw_bars(RIDER_BARS, rider_bars(Session.riders[menu.turn()]))
		"board":
			_draw_bars(Boards.BARS, Boards.LIST[Session.boards[menu.turn()]].bars)
		"ready":
			if Session.players() == 2:
				_draw_two_player_keys()
	_draw_foot(at)


## Middle of each of the title's choices, with the same gap between them all.
func _front_x() -> Array[float]:
	var room := size.x - 28.0
	for word in Setup.FRONT:
		room -= SegFont.width(word, SegFont.MED)
	var out: Array[float] = []
	var x := 14.0
	for word in Setup.FRONT:
		var wide := SegFont.width(word, SegFont.MED)
		out.append(x + room / Setup.FRONT.size() * 0.5 + wide * 0.5)
		x += wide + room / Setup.FRONT.size()
	return out


## Which of them is under a point, or -1.
func front_at(at: Vector2) -> int:
	var mids := _front_x()
	for i in mids.size():
		if at.y > 197.0 and at.y < 225.0 and absf(at.x - mids[i]) < SegFont.width(Setup.FRONT[i], SegFont.MED) * 0.5 + 8.0:
			return i
	return -1


func _draw_title() -> void:
	var w := size.x
	_fade(Rect2(0, 0, w, 104), Color(INK, 0.72), Color(INK, 0.0))
	var long := 19.0 + SegFont.width("SNOWBOARDING", SegFont.TITLE)
	_slab(-20, 59, long - 12.0, 3.4, ORANGE)
	_slab(long - 28.0, 59, 17, 3.4, BLUE)
	_slab(long - 7.0, 59, 6, 3.4, SegFont.SNOW[0])
	_text(18, 6, "360", SegFont.HUGE, SegFont.SNOW)
	_text(19, 65, "SNOWBOARDING", SegFont.TITLE, SegFont.FIRE)
	_fade(Rect2(0, 190, w, 50), Color(INK, 0.0), Color(INK, 0.80))
	for i in Setup.FRONT.size():
		var on := i == menu.front
		var c := _front_x()[i]
		var wide := SegFont.width(Setup.FRONT[i], SegFont.MED)
		if on:
			_slab(c - wide * 0.5 - 8, 204, wide + 12, 14, ORANGE)
		_text(c, 205, Setup.FRONT[i], SegFont.MED, SegFont.SNOW if on else SegFont.FROST, 0.5)
	if fmod(Time.get_ticks_msec() / 1000.0, 1.1) < 0.78:
		_text(w * 0.5, 227, "PRESS A" if menu.pad else "PRESS SPACE", SegFont.SMALL, SegFont.GOLD, 0.5)


## Heading on the left, and the five steps on the right so you can see how far
## along you are.
func _draw_head(at: String) -> void:
	_fade(Rect2(0, 0, size.x, 46), Color(INK, 0.70), Color(INK, 0.0))
	var text: String = HEADS[at]
	var who := "PLAYER %d" % (menu.turn() + 1) if Session.players() == 2 and at in ["rider", "board"] else ""
	var wide := SegFont.width(text, SegFont.MED)
	_slab(-14, 13, wide + 36, 14, ORANGE)
	_slab(wide + 26, 13, 5, 14, BLUE if menu.turn() == 0 else SegFont.GOLD[1])
	_text(14, 14, text, SegFont.MED, SegFont.SNOW)
	if who != "":
		_text(16, 31, who, SegFont.SMALL, SegFont.GOLD)
	var x := size.x - 14.0
	for i in range(menu.steps.size() - 1, -1, -1):
		x -= 10.0
		_slab(x, 16.5, 7, 7, SegFont.GOLD[1] if i == menu.step else (Color(0.86, 0.84, 0.80) if i < menu.step else Color(INK, 0.75)))


func _draw_name(at: String) -> void:
	_fade(Rect2(0, 168, size.x, 72), Color(INK, 0.0), Color(INK, 0.86))
	var title := ""
	var note := ""
	match at:
		"mode":
			title = Session.MODES[Session.mode].name
			note = Session.MODES[Session.mode].note
		"party":
			title = "VERSUS" if Session.duo else "SINGLE"
			note = "TWO PLAYERS, SPLIT SCREEN, TWO RIVALS" if Session.duo else "YOU AGAINST THREE RIVALS"
			note += "" if menu.best == "" else "     " + menu.best
		"course":
			var t := Courses.titles(Session.course)
			title = t[0]
			note = t[1].replace("  ", ", ") + ("" if menu.best == "" else "     " + menu.best)
		"rider":
			var who := Roster.LIST[Session.riders[menu.turn()]]
			title = who.name
			note = who.full
		"board":
			var b := Boards.LIST[Session.boards[menu.turn()]]
			title = b.name
			note = b.note
		"ready":
			var tour := Session.mode == Session.Mode.CHAMPIONSHIP
			title = "CHAMPIONSHIP" if tour else Courses.titles(Session.course)[0]
			note = "ALL %d RACES" % Courses.RACES.size() if tour else Session.MODES[Session.mode].name
			for i in Session.players():
				note += ("     P%d  " % (i + 1) if Session.players() == 2 else "     ") + "%s ON %s" % [Roster.LIST[Session.riders[i]].name, Boards.LIST[Session.boards[i]].name]
	var style := SegFont.BIG if SegFont.width(title, SegFont.BIG) < size.x - 40.0 else SegFont.LARGE
	var x := size.x * 0.5 + roundf(ease(menu.flick, 2.0) * 26.0 * menu.flick_side)
	_text(x - 4, 203 - SegFont.height(style), title, style, SegFont.GOLD, 0.5)
	_text(size.x * 0.5, 205, note, SegFont.SMALL, SegFont.SNOW, 0.5)


## Big arrows either side of whatever is being chosen.
func _draw_arrow(side: int) -> void:
	var push := menu.flick * 7.0 if menu.flick_side == side else 0.0
	var beat := 2.0 * absf(sin(Time.get_ticks_msec() * 0.0035))
	var x := (22.0 if side < 0 else size.x - 22.0) + side * (push + beat)
	var c := Vector2(x, ARROW_Y)
	var shape := func(grow: float, off: Vector2) -> PackedVector2Array:
		var out := PackedVector2Array()
		for q: Vector2 in [Vector2(12, 0), Vector2(-7, -18), Vector2(-7, -8), Vector2(-12, -8), Vector2(-12, 8), Vector2(-7, 8), Vector2(-7, 18)]:
			var p := (q + q.normalized() * grow) * 0.72
			out.append(c + off + Vector2(p.x * side, p.y))
		return out
	draw_colored_polygon(shape.call(2.6, Vector2(0.8, 1.2)), Color(INK, 0.9))
	var pts: PackedVector2Array = shape.call(0.0, Vector2.ZERO)
	var cols := PackedColorArray()
	for p in pts:
		cols.append(SegFont.GOLD[0].lerp(SegFont.FIRE[1], clampf((p.y - ARROW_Y + 18.0) / 36.0, 0.0, 1.0)) if push < 1.0 else Color.WHITE)
	draw_polygon(pts, cols)


## Rider stats sit within about 20 % of each other: stretch that over the bars.
static func rider_bars(i: int) -> Array:
	return (Roster.LIST[i].stats as Array).map(func(v: float) -> int: return clampi(roundi(3.0 + (v - 1.0) * 14.0), 1, 5))


func _draw_bars(names: Array[String], values: Array) -> void:
	var x := size.x - (146.0 if size.x > 380.0 else 138.0)
	var y := 56.0
	var tall := names.size() * 14.0 + 8.0
	draw_colored_polygon(PackedVector2Array([Vector2(x - 4, y), Vector2(x + 104, y), Vector2(x + 104 - tall * 0.12, y + tall), Vector2(x - 4 - tall * 0.12, y + tall)]), Color(INK, 0.62))
	for i in names.size():
		var at := y + 7.0 + i * 14
		var left := x + 4 - (at - y) * 0.12
		_text(left, at + 0.4, names[i], SegFont.SMALL, SegFont.SNOW)
		for k in 5:
			var on: bool = k < values[i]
			_slab(left + 44 + k * 10, at, 7.5, 7.6, BAR_COLORS[i] if on else Color(0.20, 0.18, 0.20, 0.9))
			if on:
				_slab(left + 45.9 + k * 10, at + 0.8, 5.6, 2.1, BAR_COLORS[i].lightened(0.45))


func _draw_two_player_keys() -> void:
	var pads := Input.get_connected_joypads().size()
	var first := "PAD 1, OR WASD + SPACE" if pads > 1 else "WASD, SPACE, SHIFT, Q, E"
	var second := "PAD, OR ARROWS + N" if pads == 1 else ("PAD 2, OR ARROWS + N" if pads > 1 else "ARROWS, N, B, COMMA, PERIOD")
	_text(16, 34, "P1  " + first, SegFont.SMALL, SegFont.SNOW)
	_text(16, 43, "P2  " + second, SegFont.SMALL, SegFont.SNOW)
	_text(16, 52, "KEYS: MOVE, JUMP, DIG IN, GRABS", SegFont.SMALL, SegFont.FROST)


func _draw_foot(at: String) -> void:
	var go := "GO" if at == "ready" else "OK"
	_text(14, 227, ("A: %s   B: BACK" if menu.pad else "SPACE: %s   ESC: BACK") % go, SegFont.SMALL, SegFont.FROST)
	if at != "ready":
		_text(size.x - 14, 227, "START: SKIP" if menu.pad else "TAB: SKIP", SegFont.SMALL, SegFont.FROST, 1.0)
