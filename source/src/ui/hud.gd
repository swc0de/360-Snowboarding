class_name Hud
extends Control
## In-run display. Laid out at 240 lines, drawn at 360 (see SegFont) in a picture
## of its own that is enlarged over the game. Slanted smoked-grey strips carry the numbers; the route runs down the right.

const RED := SegFont.FIRE
const HOT := SegFont.GOLD
const SUN := SegFont.GOLD
const ICE := SegFont.FROST
const PAPER := SegFont.SNOW
const INK := Color(0.03, 0.03, 0.05)
const ORANGE := Color(0.94, 0.42, 0.08)
const BONE := Color(0.90, 0.90, 0.86)
const MAP_RIM := 6           ## Squares round the line of the map.

var rider: RiderPhysics
var race: Race
var me: Race.Entry         ## Whose display this is.
var compact := false      ## Half a screen: a shorter picture with less on it.
var views: Array[RiderView] = []
var camera: Camera3D
var controls: RiderControls
var time := 0.0
var best := 0.0
var show_telemetry := false
var card := ""            ## "", "paused" or "finish"
var card_age := 0.0
var hint_age := 0.0
var title_age := 0.0
var countdown := 0
var new_best := false
var pad := false
var third := []           ## Label and value replacing the TRICKS row, or empty.
var best_text := ""       ## Replaces the BEST line when a mode has its own.
var headline := ""        ## Results: the big line, then [text, colours] rows.
var lines := []
var panel := []           ## Training: title, text for keys, text for a pad, can be skipped.
var panel_age := 0.0
var score: TrickScore
var result := Callable()   ## Race entry -> what the standings say about it.
var next_word := "RACE AGAIN"   ## What the button does after the results.
var restarts := true

var _place := 0            ## Position as drawn, and when it last changed.
var _place_age := 9.0
var _call := ""
var _call_ramp: Array[Color] = PAPER
var _call_sub := ""
var _split_text := ""
var _split_good := true
var _split_age := 99.0
var _points := 0.0         ## Score as drawn; counts up to the real value.
var _call_age := 99.0
var _map: ImageTexture
var _map_lo := Vector2.ZERO
var _map_scale := 1.0
var _strips := {}
var _shown := 0.0          ## Damage as drawn; slides towards the real value.


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func shout(text: String, ramp: Array[Color], sub := "") -> void:
	_call = text
	_call_sub = sub
	_call_ramp = ramp
	_call_age = 0.0


func split(text: String, good: bool) -> void:
	_split_text = text
	_split_good = good
	_split_age = 0.0


func restart() -> void:
	set_card("")
	hint_age = 0.0
	title_age = 0.0
	new_best = false
	_split_age = 99.0
	_place_age = 9.0
	headline = ""
	lines = []


func set_card(name: String) -> void:
	if card != name:
		card = name
		card_age = 0.0


func _process(dt: float) -> void:
	_call_age += dt
	card_age += dt
	hint_age += dt
	title_age += dt
	_split_age += dt
	_place_age += dt
	panel_age += dt
	if rider:
		if score:
			_points = move_toward(_points, score.total, maxf(absf(score.total - _points) * 4.0, 60.0) * dt)
		_shown = lerpf(_shown, rider.damage, 1.0 - exp(-7.0 * dt))
	queue_redraw()


static func clock(t: float) -> String:
	var cs := int(t * 100.0 + 0.0001)
	return "%d'%02d:%02d" % [cs / 6000, cs / 100 % 60, cs % 100]


func _draw() -> void:
	if rider == null:
		return
	if _map == null:
		_paint_map()
	var w := int(size.x)
	if compact:
		_draw_half(w)
		return
	if racing():
		_draw_names(w)
		_draw_place(w)
	if not (card == "finish" and racing()):   # the standings need the room
		_draw_time()
		_draw_damage()
		_draw_score()
		_draw_power()
		_draw_trick(w)
		_draw_speed(w)
		_draw_map(w)
	if not panel.is_empty():
		_draw_panel(w)
	elif hint_age < 9.0 and card == "":
		_draw_hint(w)
	_draw_call(w)
	_draw_title(w)
	_draw_split(w)
	if countdown > 0 and card == "":
		var n := str(countdown)
		SegFont.draw(self, Vector2(w * 0.70, 130), n, SegFont.HUGE, SUN, 0.5)
	if card == "finish":
		_draw_card(w)
	if show_telemetry:
		_draw_telemetry(w)


## Smoked-glass strip with one leaning end; the other melts into the picture.
## Worked out once per size.
func _strip(r: Rect2, flip := false, solid := false) -> void:
	var key := [r.size, flip, solid]
	if not _strips.has(key):
		_strips[key] = _make_strip(r.size, flip, solid)
	draw_mesh(_strips[key], null, Transform2D(0.0, r.position))


## A lit top edge, a slab of grey darkening downwards, a dark bottom edge.
func _make_strip(box: Vector2, flip: bool, solid: bool) -> ArrayMesh:
	const PARTS := 8
	var lean := box.y * 0.45
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var line := 0.667 / box.y
	for row: Array in [[0.0, line, 0.62, 0.62], [line, 1.0 - line, 0.42, 0.16], [1.0 - line, 1.0, 0.06, 0.06]]:
		for i in PARTS:
			var quad: Array[Vector2] = []
			var tint: Array[Color] = []
			for corner: Vector2 in [Vector2(i, 0), Vector2(i + 1, 0), Vector2(i + 1, 1), Vector2(i, 1)]:
				var t := corner.x / PARTS
				var v: float = row[int(corner.y)]
				var grey: float = row[2 + int(corner.y)]
				var in_by := lean * (1.0 - v)
				var x := in_by + t * (box.x - lean)
				if not solid:
					x = lerpf(in_by, box.x, t) if flip else t * (box.x - lean + in_by)
				quad.append(Vector2(x, v * box.y))
				tint.append(Color(grey, grey, grey * 1.03, 0.84 if solid else 0.66 * smoothstep(-0.15, 0.55, 1.0 - t if flip else t)))
			for k: int in [0, 1, 2, 0, 2, 3]:
				pts.append(quad[k])
				cols.append(tint[k])
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = pts
	data[Mesh.ARRAY_COLOR] = cols
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	return mesh


## Width that holds the longest of some small lines, with room for the leaning ends.
func _room(texts: Array, least: float) -> float:
	for t: String in texts:
		least = maxf(least, SegFont.width(t, SegFont.SMALL) + 36.0)
	return least


func _draw_time() -> void:
	_strip(Rect2(0, 14, 132, 11))
	SegFont.draw(self, Vector2(20, 13.5), "TIME", SegFont.MED, PAPER)
	SegFont.draw(self, Vector2(120, 13.5), clock(time), SegFont.MED, SUN, 1.0)
	if best_text != "" or best > 0.0:
		SegFont.draw(self, Vector2(20, 56), best_text if best_text != "" else "BEST  " + clock(best), SegFont.SMALL, PAPER)


## Leaning cells that turn from bone to orange, left to right.
func _draw_damage() -> void:
	_strip(Rect2(0, 28, 144, 11))
	var hurt := rider.wobble > 0.25 or rider.state == RiderPhysics.State.CRASH
	SegFont.draw(self, Vector2(20, 27.5), "DAMAGE", SegFont.MED, RED if hurt and fmod(card_age, 0.24) < 0.12 else PAPER)
	_cells(Vector2(73, 30.667))


## One row of square pixels at a time, so that the slant is stepped like the letters'.
func _cells(at: Vector2) -> void:
	const CELLS := 12
	for i in CELLS:
		var fill := clampf(_shown * CELLS - i, 0.0, 1.0)
		var c := Color(0.50, 0.74, 0.90).lerp(Color(0.95, 0.30, 0.05), fill)
		for y in 9:
			var x := at.x * SegFont.GRID + i * 7.5 + roundf((8 - y) * 0.45)
			var p := Vector2(roundf(x), roundf(at.y * SegFont.GRID) + y) / SegFont.GRID
			draw_rect(Rect2(p, Vector2(5, 1) / SegFont.GRID), c.lightened(0.25) if y < 2 else c.darkened(0.06 * y))
			draw_rect(Rect2(p + Vector2(5, 0) / SegFont.GRID, Vector2.ONE / SegFont.GRID), Color(INK, 0.7))


## Course name, sliding in from the right and out again as the run starts.
func _draw_title(w: int) -> void:
	if title_age > 2.9 or card != "" or not panel.is_empty():
		return
	var course := rider.field.course
	var wide := SegFont.width(course.title, SegFont.LARGE) + 44
	var x := float(w)
	if title_age < 0.25:
		x += (1.0 - ease(title_age / 0.25, 0.4)) * wide
	elif title_age > 2.6:
		x += ease((title_age - 2.6) / 0.3, 2.5) * wide
	_strip(Rect2(x - wide, 12, wide, 18), true)
	SegFont.draw(self, Vector2(x - 12, 10), course.title, SegFont.LARGE, SUN, 1.0)
	SegFont.draw(self, Vector2(x - 12, 31), course.subtitle, SegFont.MED, PAPER, 1.0)


func racing() -> bool:
	return race != null and race.entries.size() > 1


static func ordinal(n: int) -> String:
	return ["1ST", "2ND", "3RD", "4TH"][n - 1] if n <= 4 else "%dTH" % n


## Race position, top right once the course name has gone. Swells when it changes.
func _draw_place(w: int) -> void:
	if title_age < 2.9 or card == "finish":
		return
	var now := race.place_of(me)
	if now != _place:
		_place = now
		_place_age = 0.0
	_strip(Rect2(w - 80, 13, 80, 13), true)
	var lift := roundf(4.0 * sin(clampf(_place_age / 0.3, 0.0, 1.0) * PI))
	var ramp := SUN if now == 1 else PAPER
	SegFont.draw(self, Vector2(w - 29, 8 - lift), ordinal(now), SegFont.LARGE, ramp, 1.0)
	SegFont.draw(self, Vector2(w - 12, 16), "/%d" % race.entries.size(), SegFont.MED, PAPER, 1.0)


## Small name over each rival close enough to race.
func _draw_names(_w: int) -> void:
	if camera == null or card != "" or title_age < 2.9:
		return
	var scale_by := size.y / camera.get_viewport().get_visible_rect().size.y
	var mine := race.entries.find(me)
	for i in views.size():
		if i == mine:
			continue
		var v := views[i]
		var d := v.at.distance_to(views[mine].at)
		if d > 55.0 or d < 2.5 or not v.visible or camera.is_position_behind(v.at):
			continue
		var p := camera.unproject_position(v.at + Vector3.UP * 2.15) * scale_by
		if p.x < 20.0 or p.x > size.x - 20.0 or p.y < (30.0 if compact else 70.0):
			continue
		var tag: Color = race.entries[i].who.tag
		var ramp: Array[Color] = [tag.lightened(0.5), tag.lightened(0.15), tag.darkened(0.1)]
		SegFont.draw(self, Vector2(p.x, p.y - 8).round(), race.entries[i].label, SegFont.SMALL, ramp, 0.5)


func _draw_split(w: int) -> void:
	if _split_age > 2.4 or card != "":
		return
	var wide := SegFont.width(_split_text, SegFont.MED) + 34
	_strip(Rect2(w - wide, 31, wide, 11), true)
	SegFont.draw(self, Vector2(w - 12, 30.5), _split_text, SegFont.MED, ICE if _split_good else RED, 1.0)


func _draw_score() -> void:
	_strip(Rect2(0, 42, 126, 11))
	SegFont.draw(self, Vector2(20, 41.5), third[0] if third.size() else "TRICKS", SegFont.MED, PAPER)
	SegFont.draw(self, Vector2(114, 41.5), third[1] if third.size() else str(roundi(_points)), SegFont.MED, SUN, 1.0)


## Names the trick while it is still in the air. Turns blue when the board is
## square enough to land.
func _draw_trick(w: int) -> void:
	if rider.state != RiderPhysics.State.AIR:
		return
	var text := TrickScore.name_of(rider)
	if text == "":
		return
	var off := fposmod(absf(rider.spin_total) + PI * 0.5, PI) - PI * 0.5
	var square := absf(off) < 0.42 and rider.up.angle_to(rider.land_normal) < 0.33 and rider.grab_reach <= 0.0
	var wide := SegFont.width(text, SegFont.MED) + 40
	_strip(Rect2((w - wide) / 2.0, 186, wide, 11), false, true)
	SegFont.draw(self, Vector2(w * 0.5, 185.5), text, SegFont.MED, ICE if square else SUN, 0.5)


## Only on screen while a jump is being charged.
func _draw_power() -> void:
	if rider.charge <= 0.01:
		return
	_strip(Rect2(0, 213, 112, 11))
	SegFont.draw(self, Vector2(20, 212.5), "POP", SegFont.MED, PAPER)
	var full := rider.charge >= 1.0 and fmod(card_age, 0.2) < 0.1
	for y in 4:
		var x := 50.0 + (3 - y) * 0.45
		draw_rect(Rect2(x, 216.5 + y, 50, 1), Color(INK, 0.7))
		draw_rect(Rect2(x, 216.5 + y, 50.0 * clampf(rider.charge, 0.0, 1.0), 1), Color.WHITE if full else Color(0.98, 0.80, 0.20).lerp(ORANGE, y / 4.0))
	# Shoulders wound up for a spin, and which way.
	var arrows := ceili(absf(rider.wind) * 3.0)
	if arrows > 0:
		SegFont.draw(self, Vector2(116, 212.5), (">" if rider.wind > 0.0 else "<").repeat(arrows), SegFont.MED, SUN if absf(rider.wind) >= 1.0 else PAPER)


func _draw_speed(w: int) -> void:
	_strip(Rect2(w - 104, 212, 104, 13), true)
	SegFont.draw(self, Vector2(w - 46, 207), "%d" % roundi(rider.speed * 3.6), SegFont.LARGE, SUN, 1.0)
	SegFont.draw(self, Vector2(w - 42, 215), "KM/H", SegFont.MED, PAPER)


# --- Course map -------------------------------------------------------------

## The real line of the course, shrunk to a strip.
func _paint_map() -> void:
	var def := rider.field.course
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in def.line:
		lo = lo.min(p)
		hi = hi.max(p)
	_map_scale = minf(104.0 / (hi.y - lo.y), 84.0 / maxf(hi.x - lo.x, 1.0))
	_map_lo = lo
	var fine := _map_scale * SegFont.GRID
	var img := Image.create(int((hi.x - lo.x) * fine) + MAP_RIM * 2 + 1, int((hi.y - lo.y) * fine) + MAP_RIM * 2 + 1, false, Image.FORMAT_RGBA8)
	for size_px: int in [7, 5, 3]:
		var c: Color = {7: INK, 5: Color(0.62, 0.64, 0.66), 3: BONE}[size_px]
		for p in def.line:
			var q := Vector2i(((p - lo) * fine).round()) + Vector2i.ONE * (MAP_RIM - size_px / 2)
			img.fill_rect(Rect2i(q, Vector2i.ONE * size_px), c)
	# Chequered finish.
	var end := Vector2i(((def.to_world_xz(def.finish_s, 0) - lo) * fine).round()) + Vector2i.ONE * MAP_RIM
	for y in 4:
		for x in 12:
			var v := Vector2i(clampi(end.x - 6 + x, 0, img.get_width() - 1), clampi(end.y - 2 + y, 0, img.get_height() - 1))
			img.set_pixelv(v, INK if (x / 2 + y / 2) % 2 else Color.WHITE)
	img.flip_y()  # downhill is -Z: put the start at the top
	_map = ImageTexture.create_from_image(img)


func _draw_map(w: int) -> void:
	var box := _map.get_size() / SegFont.GRID
	var at := (Vector2(w - 26 - box.x, 52) * SegFont.GRID).round() / SegFont.GRID
	draw_texture_rect(_map, Rect2(at, box), false)
	for i in race.entries.size() if race else 0:
		if race.entries[i] == me:
			continue
		var dot := _on_map(at, race.entries[i].rider)
		_dots(dot, Rect2(-3, -3, 7, 7), INK)
		_dots(dot, Rect2(-2, -2, 5, 5), race.entries[i].who.tag)
	var tip := _on_map(at, rider)
	# Arrow tag pointing at the rider's place on the line.
	for i in range(-1, 12):
		var half := mini(i + 1, 7)
		_dots(tip, Rect2(-4 - i, -half, 1, half * 2 + 1), INK)
	for i in 11:
		var half := mini(i, 6)
		_dots(tip, Rect2(-4 - i, -half, 1, half * 2 + 1), ORANGE.lightened(0.15 if i < 6 else 0.0))


## A block of squares of the lettering's size.
func _dots(at: Vector2, r: Rect2, c: Color) -> void:
	draw_rect(Rect2(at + r.position / SegFont.GRID, r.size / SegFont.GRID), c)


func _on_map(at: Vector2, r: RiderPhysics) -> Vector2:
	var p := ((Vector2(r.pos.x, r.pos.z) - _map_lo) * _map_scale * SegFont.GRID).round()
	return at + Vector2(p.x + MAP_RIM, _map.get_height() - 1 - p.y - MAP_RIM) / SegFont.GRID


# --- Callouts and boxes -----------------------------------------------------

## Letters drop in one after another, bounce, then fall away.
func _draw_call(w: int) -> void:
	if _call_age > 1.45:
		return
	var y := 40.0 if compact else 84.0
	var x := w * 0.5 - SegFont.width(_call, SegFont.LARGE) * 0.5
	for i in _call.length():
		var ch := _call[i]
		var t := _call_age - i * 0.035
		var off := 0.0
		if t < 0.0:
			off = -300.0
		elif t < 0.12:
			off = -60.0 * (1.0 - t / 0.12)
		elif t < 0.34:
			off = -7.0 * sin((t - 0.12) / 0.22 * PI)
		elif t > 1.0:
			off = 900.0 * (t - 1.0) * (t - 1.0)
		if off > -200.0:
			SegFont.draw(self, Vector2(x, y + roundf(off)), ch, SegFont.LARGE, _call_ramp)
		x += SegFont.step(ch, SegFont.LARGE)
	if _call_sub != "" and _call_age > 0.25 and _call_age < 1.4:
		SegFont.draw(self, Vector2(w * 0.5, y + 21), _call_sub, SegFont.MED, PAPER, 0.5)


## What to press once it is over.
func again(what: String) -> String:
	return "%s: %s    %s: %s" % [Bindings.name_of("jump", pad), what, Bindings.name_of("menu", pad), "MENU" if restarts else "GIVE UP"]


func _draw_hint(w: int) -> void:
	var k := func(action: String) -> String: return Bindings.name_of(action, pad)
	var both := func(a: String, b: String) -> String: return "STICK" if pad and k.call(a).begins_with("STICK") else "%s / %s" % [k.call(a), k.call(b)]
	var rows: Array[Array] = [[both.call("steer_left", "steer_right"), "CARVE, FULL TO DIG IN" if pad else "CARVE"],
		["+ " + k.call("dig"), "DIG IN, SPIN IN AIR"], [k.call("tuck"), "TUCK" if pad else "TUCK, NOSE DOWN"], [k.call("brake"), "BRAKE" if pad else "BRAKE, NOSE UP"],
		[k.call("jump"), "HOLD, LET GO: JUMP"], [both.call("grab_front", "grab_rear"), "GRAB IN THE AIR"]]
	if restarts:
		rows.append([k.call("restart"), "RESTART"])
	# Down the left side, clear of the rider.
	var slide := 0.0
	if hint_age > 8.6:
		slide = ease((hint_age - 8.6) / 0.4, 2.5) * w
	var edge := 56
	for q in rows:
		edge = maxi(edge, SegFont.width(q[0], SegFont.SMALL) + 20)
	for i in rows.size():
		var y := 128 + i * 10
		_strip(Rect2(-slide, y, edge + 116 - i * 4, 9))
		SegFont.draw(self, Vector2(edge - 5 - slide, y + 1), rows[i][0], SegFont.SMALL, SUN, 1.0)
		SegFont.draw(self, Vector2(edge - slide, y + 1), rows[i][1], SegFont.SMALL, PAPER)


## Final standings. Riders still on the hill fill in as they cross the line.
func _draw_results(w: int) -> void:
	var cx := w * 0.5 + roundf((1.0 - ease(minf(card_age / 0.22, 1.0), 0.35)) * -w)
	var mine := race.place_of(me)
	var foot := again(next_word)
	var wide := _room(lines.map(func(l: Array) -> String: return l[0]) + [foot], 190.0)
	_strip(Rect2(cx - wide * 0.5, 66, wide, 20), false, true)
	SegFont.draw(self, Vector2(cx, 65), "YOU WIN!" if mine == 1 else ordinal(mine) + " PLACE", SegFont.LARGE, SUN if mine <= 1 else PAPER, 0.5)
	var rows := race.order
	for i in rows.size():
		var e := rows[i]
		# Rows arrive one after another, last place first.
		var slide := ease(clampf((card_age - 0.25 - (rows.size() - 1 - i) * 0.12) / 0.25, 0.0, 1.0), 0.35)
		var x := cx + roundf((1.0 - slide) * w)
		var y := 89 + i * 15
		var own := e == me
		_strip(Rect2(x - 95, y, 190, 13), false, true)
		draw_rect(Rect2(x - 65, y + 3, 3, 7), e.who.tag)
		SegFont.draw(self, Vector2(x - 71, y + 0.5), str(i + 1), SegFont.MED, SUN if own else PAPER, 1.0)
		SegFont.draw(self, Vector2(x - 56, y + 0.5), e.label, SegFont.MED, SUN if own else PAPER)
		SegFont.draw(self, Vector2(x + 80, y + 0.5), result.call(e), SegFont.MED, SUN if own else PAPER, 1.0)
	var y2 := 89 + rows.size() * 15 + 1
	_strip(Rect2(cx - wide * 0.5, y2, wide, 14 + lines.size() * 10), false, true)
	for i in lines.size():
		SegFont.draw(self, Vector2(cx, y2 + 4 + i * 10), lines[i][0], SegFont.SMALL, lines[i][1] if i > 0 or new_best else PAPER, 0.5)
	SegFont.draw(self, Vector2(cx, y2 + 4 + lines.size() * 10), foot, SegFont.SMALL, ICE, 0.5)


func _draw_card(w: int) -> void:
	if card == "finish" and racing():
		_draw_results(w)
		return
	var cx := w * 0.5 + roundf((1.0 - ease(minf(card_age / 0.22, 1.0), 0.35)) * -w)
	var foot := again("AGAIN")
	var wide := _room(lines.map(func(l: Array) -> String: return l[0]) + [foot], maxf(180.0, SegFont.width(headline, SegFont.LARGE) + 40.0))
	var tall := lines.size() * 10.0 + 7.0
	_strip(Rect2(cx - wide * 0.5, 86, wide, 20), false, true)
	_strip(Rect2(cx - wide * 0.5, 109, wide, tall), false, true)
	SegFont.draw(self, Vector2(cx, 85), headline, SegFont.LARGE, PAPER, 0.5)
	for i in lines.size():
		if i > 0 or not new_best or fmod(card_age, 0.6) < 0.42:
			SegFont.draw(self, Vector2(cx, 114 + i * 10), lines[i][0], SegFont.SMALL, lines[i][1], 0.5)
	_strip(Rect2(cx - wide * 0.5, 112 + tall, wide, 11), false, true)
	SegFont.draw(self, Vector2(cx, 114 + tall), foot, SegFont.SMALL, ICE, 0.5)


## Training: what to do now, top right, where it hides neither rider nor slope.
func _draw_panel(w: int) -> void:
	if card != "":
		return
	var x := w + roundf((1.0 - ease(minf(panel_age / 0.25, 1.0), 0.35)) * w)
	var text: String = panel[2] if pad else panel[1]
	var wide := SegFont.width(panel[0], SegFont.MED) + 44
	_strip(Rect2(x - wide, 13, wide, 13), true)
	SegFont.draw(self, Vector2(x - 12, 13.5), panel[0], SegFont.MED, SUN, 1.0)
	wide = SegFont.width(text, SegFont.SMALL) + 34
	_strip(Rect2(x - wide, 28, wide, 10), true)
	SegFont.draw(self, Vector2(x - 12, 29.5), text, SegFont.SMALL, PAPER, 1.0)
	if panel[3]:
		SegFont.draw(self, Vector2(x - 12, 41), Bindings.name_of("skip", pad) + ": SKIP", SegFont.SMALL, ICE, 1.0)


## Half a screen: place, time and speed, with the rest boiled down.
func _draw_half(w: int) -> void:
	var h := int(size.y)
	_draw_names(w)
	if card != "finish":
		_strip(Rect2(0, 7, 96, 11))
		SegFont.draw(self, Vector2(14, 6.5), clock(time), SegFont.MED, SUN)
		_strip(Rect2(w - 80, 7, 80, 13), true)
		var now := race.place_of(me)
		if now != _place:
			_place = now
			_place_age = 0.0
		var lift := roundf(3.0 * sin(clampf(_place_age / 0.3, 0.0, 1.0) * PI))
		SegFont.draw(self, Vector2(w - 29, 2 - lift), ordinal(now), SegFont.LARGE, SUN if now == 1 else PAPER, 1.0)
		SegFont.draw(self, Vector2(w - 12, 10), "/%d" % race.entries.size(), SegFont.MED, PAPER, 1.0)
		_strip(Rect2(w - 98, h - 20, 98, 13), true)
		SegFont.draw(self, Vector2(w - 46, h - 25), "%d" % roundi(rider.speed * 3.6), SegFont.LARGE, SUN, 1.0)
		SegFont.draw(self, Vector2(w - 42, h - 17), "KM/H", SegFont.MED, PAPER)
		# Damage along the bottom, jump power above it while it charges.
		_strip(Rect2(0, h - 18, 92, 11))
		_cells(Vector2(14, h - 15.333))
		if rider.charge > 0.01:
			draw_rect(Rect2(14, h - 25, 62, 4), Color(INK, 0.7))
			draw_rect(Rect2(14, h - 25, 62 * clampf(rider.charge, 0.0, 1.0), 4), Color.WHITE if rider.charge >= 1.0 else Color(0.98, 0.80, 0.20))
		if _points > 0.0:
			SegFont.draw(self, Vector2(14, 21), "TRICKS %d" % roundi(_points), SegFont.SMALL, PAPER)
		var name := TrickScore.name_of(rider) if rider.state == RiderPhysics.State.AIR else ""
		if name != "":
			SegFont.draw(self, Vector2(w * 0.5, h - 18.5), name, SegFont.MED, SUN, 0.5)
		if _split_age < 2.0 and card == "":
			SegFont.draw(self, Vector2(w - 12, 22), _split_text, SegFont.MED, ICE if _split_good else RED, 1.0)
	_draw_call(w)
	if countdown > 0 and card == "":
		SegFont.draw(self, Vector2(w * 0.68, 44), str(countdown), SegFont.HUGE, SUN, 0.5)
	if title_age < 2.6 and card == "":
		SegFont.draw(self, Vector2(w * 0.5, h - 18.5), me.label + "  " + me.who.name, SegFont.MED, PAPER, 0.5)
	if card == "finish":
		var mine := race.place_of(me)
		var over := race.entries.slice(0, race.humans).all(func(e: Race.Entry) -> bool: return e.time > 0.0)
		var foot := again("AGAIN" if restarts else next_word) if over else "WAITING FOR THE OTHER RIDER"
		var wide := _room([foot], 190.0) + 14.0
		_strip(Rect2((w - wide) * 0.5, 40, wide, 45), false, true)
		SegFont.draw(self, Vector2(w * 0.5, 41), ordinal(mine) + " PLACE", SegFont.LARGE, SUN if mine == 1 else PAPER, 0.5)
		SegFont.draw(self, Vector2(w * 0.5, 63), clock(me.time) + "   TRICKS %d" % score.total, SegFont.SMALL, PAPER, 0.5)
		SegFont.draw(self, Vector2(w * 0.5, 73), foot, SegFont.SMALL, ICE, 0.5)


## F1. Numbers for tuning by feel.
func _draw_telemetry(w: int) -> void:
	var r := rider
	var snow := "ICE" if r.ground.ice > 0.5 else ("POWDER" if r.ground.powder > 0.5 else "PACKED")
	var rows := [
		"%s %d FPS" % [snow, Engine.get_frames_per_second()],
		"S %d  U %+d" % [roundi(r.progress.x), roundi(r.progress.y)],
		"STICK %+.2f" % controls.steer,
		"EDGE %+.2f" % r.edge,
		"SLIP %d" % roundi(rad_to_deg(r.slip)),
		"LOAD %.1f" % r.load,
		"AIR %.2f" % r.airtime_last,
		"TILT %d YAW %d" % [roundi(r.land_tilt), roundi(r.land_yaw)],
		"HIT %d" % roundi(r.land_impact),
		"SEVERITY %.2f" % r.land_severity,
	]
	draw_rect(Rect2(14, 68, 84, 88), Color(0.12, 0.12, 0.13, 0.7))
	for i in rows.size():
		SegFont.draw(self, Vector2(20, 71 + i * 8.4), rows[i], SegFont.SMALL, PAPER)
