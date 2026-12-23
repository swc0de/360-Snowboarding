class_name Hud
extends Control
## In-run display. Lives in its own 240-line picture that is enlarged over the
## game. Slanted smoked-grey strips carry the numbers; the route runs down the right.

const RED := BitFont.FIRE
const HOT := BitFont.GOLD
const SUN := BitFont.GOLD
const ICE := BitFont.FROST
const PAPER := BitFont.SNOW
const INK := Color(0.03, 0.03, 0.05)
const ORANGE := Color(0.94, 0.42, 0.08)
const BONE := Color(0.90, 0.90, 0.86)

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
		BitFont.draw(self, Vector2(w * 0.70, 130), n, BitFont.HUGE, SUN, 0.5)
	if card in ["paused", "finish"]:
		_draw_card(w)
	if show_telemetry:
		_draw_telemetry(w)


## Smoked-glass strip with one leaning end; the other melts into the picture.
## Painted once per size.
func _strip(r: Rect2, flip := false, solid := false) -> void:
	var key := Vector4i(int(r.size.x), int(r.size.y), int(flip), int(solid))
	if not _strips.has(key):
		var img := Image.create(key.x, key.y, false, Image.FORMAT_RGBA8)
		for y in key.y:
			for x in key.x:
				var along := float(key.x - 1 - x if flip else x)
				var lean := y * 0.45 if not flip else (key.y - y) * 0.45
				var a := clampf(key.x - lean - along, 0.0, 1.0)
				if solid:
					a *= clampf(along - (key.y - y if not flip else y) * 0.45, 0.0, 1.0)
				else:
					a *= smoothstep(-0.15, 0.55, along / key.x)
				var v := lerpf(0.42, 0.16, float(y) / key.y) + (Textures._hash(x, y, 120) - 0.5) * 0.08
				if y == 0:
					v = 0.62
				elif y == key.y - 1:
					v = 0.06
				img.set_pixel(x, y, Color(v, v, v * 1.03, a * (0.84 if solid else 0.66)))
		_strips[key] = ImageTexture.create_from_image(img)
	draw_texture(_strips[key], r.position.round())


func _draw_time() -> void:
	_strip(Rect2(0, 17, 186, 14))
	BitFont.draw(self, Vector2(26, 18), "TIME", BitFont.MED, PAPER)
	BitFont.draw(self, Vector2(176, 18), clock(time), BitFont.MED, SUN, 1.0)
	if best_text != "" or best > 0.0:
		BitFont.draw(self, Vector2(28, 72), best_text if best_text != "" else "BEST  " + clock(best), BitFont.SMALL, PAPER)


## Leaning cells that turn from bone to orange, left to right.
func _draw_damage() -> void:
	_strip(Rect2(0, 35, 206, 14))
	var hurt := rider.wobble > 0.25 or rider.state == RiderPhysics.State.CRASH
	BitFont.draw(self, Vector2(26, 36), "DAMAGE", BitFont.MED, RED if hurt and fmod(card_age, 0.24) < 0.12 else PAPER)
	const CELLS := 12
	for i in CELLS:
		var fill := clampf(_shown * CELLS - i, 0.0, 1.0)
		var c := Color(0.50, 0.74, 0.90).lerp(Color(0.95, 0.30, 0.05), fill)
		for y in 9:
			var x := 112.0 + i * 7 + (8 - y) * 0.45
			draw_rect(Rect2(roundf(x), 38 + y, 5, 1), c.lightened(0.25) if y < 2 else c.darkened(0.06 * y))
			draw_rect(Rect2(roundf(x) + 5, 38 + y, 1, 1), Color(INK, 0.7))


## Course name, sliding in from the right and out again as the run starts.
func _draw_title(w: int) -> void:
	if title_age > 2.9 or card != "" or not panel.is_empty():
		return
	var course := rider.field.course
	var wide := BitFont.width(course.title, BitFont.LARGE) + 44
	var x := float(w)
	if title_age < 0.25:
		x += (1.0 - ease(title_age / 0.25, 0.4)) * wide
	elif title_age > 2.6:
		x += ease((title_age - 2.6) / 0.3, 2.5) * wide
	_strip(Rect2(x - wide, 12, wide, 24), true)
	BitFont.draw(self, Vector2(x - 12, 15), course.title, BitFont.LARGE, SUN, 1.0)
	BitFont.draw(self, Vector2(x - 12, 38), course.subtitle, BitFont.MED, PAPER, 1.0)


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
	_strip(Rect2(w - 118, 12, 118, 18), true)
	var lift := roundf(4.0 * sin(clampf(_place_age / 0.3, 0.0, 1.0) * PI))
	var ramp := SUN if now == 1 else PAPER
	BitFont.draw(self, Vector2(w - 40, 9 - lift), ordinal(now), BitFont.LARGE, ramp, 1.0)
	BitFont.draw(self, Vector2(w - 12, 17), "/%d" % race.entries.size(), BitFont.MED, PAPER, 1.0)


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
		BitFont.draw(self, Vector2(p.x, p.y - 8).round(), race.entries[i].label, BitFont.SMALL, ramp, 0.5)


func _draw_split(w: int) -> void:
	if _split_age > 2.4 or card != "":
		return
	var wide := BitFont.width(_split_text, BitFont.MED) + 34
	_strip(Rect2(w - wide, 40, wide, 14), true)
	BitFont.draw(self, Vector2(w - 12, 41), _split_text, BitFont.MED, ICE if _split_good else RED, 1.0)


func _draw_score() -> void:
	_strip(Rect2(0, 53, 176, 14))
	BitFont.draw(self, Vector2(26, 54), third[0] if third.size() else "TRICKS", BitFont.MED, PAPER)
	BitFont.draw(self, Vector2(166, 54), third[1] if third.size() else str(roundi(_points)), BitFont.MED, SUN, 1.0)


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
	var wide := BitFont.width(text, BitFont.MED) + 40
	_strip(Rect2((w - wide) / 2, 184, wide, 14), false, true)
	BitFont.draw(self, Vector2(w * 0.5, 185), text, BitFont.MED, ICE if square else SUN, 0.5)


## Only on screen while a jump is being charged.
func _draw_power() -> void:
	if rider.charge <= 0.01:
		return
	_strip(Rect2(0, 208, 152, 14))
	BitFont.draw(self, Vector2(26, 209), "POP", BitFont.MED, PAPER)
	var full := rider.charge >= 1.0 and fmod(card_age, 0.2) < 0.1
	var n := int(70 * clampf(rider.charge, 0.0, 1.0))
	for y in 6:
		var x := 72.0 + roundf((5 - y) * 0.45)
		draw_rect(Rect2(x, 212 + y, 70, 1), Color(INK, 0.7))
		draw_rect(Rect2(x, 212 + y, n, 1), Color.WHITE if full else Color(0.98, 0.80, 0.20).lerp(ORANGE, y / 6.0))
	# Shoulders wound up for a spin, and which way.
	var arrows := ceili(absf(rider.wind) * 3.0)
	if arrows > 0:
		BitFont.draw(self, Vector2(156, 209), (">" if rider.wind > 0.0 else "<").repeat(arrows), BitFont.MED, SUN if absf(rider.wind) >= 1.0 else PAPER)


func _draw_speed(w: int) -> void:
	_strip(Rect2(w - 150, 206, 150, 18), true)
	BitFont.draw(self, Vector2(w - 66, 203), "%d" % roundi(rider.speed * 3.6), BitFont.LARGE, SUN, 1.0)
	BitFont.draw(self, Vector2(w - 60, 211), "KM/H", BitFont.MED, PAPER)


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
	var img := Image.create(int((hi.x - lo.x) * _map_scale) + 10, int((hi.y - lo.y) * _map_scale) + 8, false, Image.FORMAT_RGBA8)
	for size_px: int in [6, 4, 2]:
		var c: Color = {6: INK, 4: Color(0.62, 0.64, 0.66), 2: BONE}[size_px]
		for p in def.line:
			var q := Vector2i(((p - lo) * _map_scale).round()) + Vector2i.ONE * (4 - size_px / 2 + (1 if size_px < 6 else 0) - 1)
			img.fill_rect(Rect2i(q, Vector2i.ONE * size_px), c)
	# Chequered finish.
	var end := Vector2i(((def.to_world_xz(def.finish_s, 0) - lo) * _map_scale).round())
	for y in 4:
		for x in 10:
			img.set_pixel(clampi(end.x - 1 + x, 0, img.get_width() - 1), end.y + y + 2, INK if (x / 2 + y / 2) % 2 else Color.WHITE)
	img.flip_y()  # downhill is -Z: put the start at the top
	_map = ImageTexture.create_from_image(img)


func _draw_map(w: int) -> void:
	var at := Vector2(w - 26 - _map.get_width(), 66)
	draw_texture(_map, at)
	for i in race.entries.size() if race else 0:
		if race.entries[i] == me:
			continue
		var dot := _on_map(at, race.entries[i].rider)
		draw_rect(Rect2(dot - Vector2(2, 2), Vector2(5, 5)), INK)
		draw_rect(Rect2(dot - Vector2(1, 1), Vector2(3, 3)), race.entries[i].who.tag)
	var tip := _on_map(at, rider)
	# Arrow tag pointing at the rider's place on the line.
	for i in range(-1, 9):
		var half := mini(i + 1, 5)
		draw_rect(Rect2(tip.x - 3 - i, tip.y - half, 1, half * 2 + 1), INK)
	for i in 8:
		var half := mini(i, 4)
		draw_rect(Rect2(tip.x - 3 - i, tip.y - half, 1, half * 2 + 1), ORANGE.lightened(0.15 if i < 4 else 0.0))


func _on_map(at: Vector2, r: RiderPhysics) -> Vector2:
	var p := (Vector2(r.pos.x, r.pos.z) - _map_lo) * _map_scale
	return (at + Vector2(p.x + 3, _map.get_height() - p.y - 5)).round()


# --- Callouts and boxes -----------------------------------------------------

## Letters drop in one after another, bounce, then fall away.
func _draw_call(w: int) -> void:
	if _call_age > 1.45:
		return
	var y := 40.0 if compact else 84.0
	var x := w * 0.5 - BitFont.width(_call, BitFont.LARGE) * 0.5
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
			BitFont.draw(self, Vector2(x, y + roundf(off)), ch, BitFont.LARGE, _call_ramp)
		x += BitFont._cell(ch, BitFont.LARGE)
	if _call_sub != "" and _call_age > 0.25 and _call_age < 1.4:
		BitFont.draw(self, Vector2(w * 0.5, y + 27), _call_sub, BitFont.MED, PAPER, 0.5)


func _draw_hint(w: int) -> void:
	var rows: Array[Array]
	if pad:
		rows = [["STICK", "CARVE, FULL TO DIG IN"], ["RT / LT", "TUCK / BRAKE"], ["A", "HOLD, LET GO: JUMP"], ["UP / DOWN", "TILT IN THE AIR"], ["X + STICK", "SPIN IN THE AIR"], ["LB / RB", "GRAB IN THE AIR"], ["VIEW", "RESTART"]]
	else:
		rows = [["A / D", "CARVE"], ["+ SHIFT", "DIG IN, SPIN IN AIR"], ["W", "TUCK, NOSE DOWN"], ["S", "BRAKE, NOSE UP"], ["SPACE", "HOLD, LET GO: JUMP"], ["J / K", "GRAB IN THE AIR"], ["R", "RESTART"]]
	# Down the left side, clear of the rider.
	var slide := 0.0
	if hint_age > 8.6:
		slide = ease((hint_age - 8.6) / 0.4, 2.5) * w
	for i in rows.size():
		var y := 122 + i * 12
		_strip(Rect2(-slide, y, 212 - i * 4, 11))
		BitFont.draw(self, Vector2(66 - slide, y + 1), rows[i][0], BitFont.SMALL, SUN, 1.0)
		BitFont.draw(self, Vector2(72 - slide, y + 1), rows[i][1], BitFont.SMALL, PAPER)


## Final standings. Riders still on the hill fill in as they cross the line.
func _draw_results(w: int) -> void:
	var cx := w * 0.5 + roundf((1.0 - ease(minf(card_age / 0.22, 1.0), 0.35)) * -w)
	var mine := race.place_of(me)
	_strip(Rect2(cx - 130, 58, 270, 28), false, true)
	BitFont.draw(self, Vector2(cx, 62), "YOU WIN!" if mine == 1 else ordinal(mine) + " PLACE", BitFont.LARGE, SUN if mine <= 1 else PAPER, 0.5)
	var rows := race.order
	for i in rows.size():
		var e := rows[i]
		# Rows arrive one after another, last place first.
		var slide := ease(clampf((card_age - 0.25 - (rows.size() - 1 - i) * 0.12) / 0.25, 0.0, 1.0), 0.35)
		var x := cx + roundf((1.0 - slide) * w)
		var y := 91 + i * 18
		var own := e == me
		_strip(Rect2(x - 128, y, 260, 15), false, true)
		draw_rect(Rect2(x - 86, y + 3, 4, 9), e.who.tag)
		BitFont.draw(self, Vector2(x - 94, y + 2), str(i + 1), BitFont.MED, SUN if own else PAPER, 1.0)
		BitFont.draw(self, Vector2(x - 76, y + 2), e.label, BitFont.MED, SUN if own else PAPER)
		BitFont.draw(self, Vector2(x + 108, y + 2), clock(e.time) if e.time > 0.0 else "RIDING", BitFont.MED, SUN if own else PAPER, 1.0)
	var y2 := 91 + rows.size() * 18 + 2
	_strip(Rect2(cx - 140, y2, 270, 30), false, true)
	var line := "NEW BEST TIME!" if new_best else "BEST " + clock(best)
	if score:
		line += "   TRICKS %d" % score.total
	BitFont.draw(self, Vector2(cx, y2 + 5), line, BitFont.SMALL, SUN if new_best else PAPER, 0.5)
	BitFont.draw(self, Vector2(cx, y2 + 17), "A: RACE AGAIN    Y: MENU" if pad else "SPACE: RACE AGAIN    M: MENU", BitFont.SMALL, ICE, 0.5)


func _draw_card(w: int) -> void:
	if card == "finish" and racing():
		_draw_results(w)
		return
	var cx := w * 0.5 + roundf((1.0 - ease(minf(card_age / 0.22, 1.0), 0.35)) * -w)
	_strip(Rect2(cx - 130, 82, 270, 28), false, true)
	_strip(Rect2(cx - 146, 113, 270, 46), false, true)
	if card == "paused":
		BitFont.draw(self, Vector2(cx, 86), "PAUSED", BitFont.LARGE, SUN, 0.5)
		BitFont.draw(self, Vector2(cx, 118), "START: RIDE ON   VIEW: RESTART" if pad else "ESC: RIDE ON   R: RESTART", BitFont.SMALL, PAPER, 0.5)
		BitFont.draw(self, Vector2(cx, 132), "Y: MENU   F2: PICTURE" if pad else "M: MENU   F2: PICTURE", BitFont.SMALL, ICE, 0.5)
		BitFont.draw(self, Vector2(cx, 146), "F11: FULLSCREEN   F1: NUMBERS", BitFont.SMALL, ICE, 0.5)
	else:
		BitFont.draw(self, Vector2(cx, 86), headline, BitFont.LARGE, PAPER, 0.5)
		for i in lines.size():
			if i > 0 or not new_best or fmod(card_age, 0.6) < 0.42:
				BitFont.draw(self, Vector2(cx, 118 + i * 12), lines[i][0], BitFont.SMALL, lines[i][1], 0.5)
		_strip(Rect2(cx - 160, 162, 270, 14), false, true)
		BitFont.draw(self, Vector2(cx - 10, 165), "A: AGAIN    Y: MENU" if pad else "SPACE: AGAIN    M: MENU", BitFont.SMALL, ICE, 0.5)


## Training: what to do now, top right, where it hides neither rider nor slope.
func _draw_panel(w: int) -> void:
	if card != "":
		return
	var x := w + roundf((1.0 - ease(minf(panel_age / 0.25, 1.0), 0.35)) * w)
	var text: String = panel[2] if pad else panel[1]
	_strip(Rect2(x - 210, 11, 210, 17), true)
	BitFont.draw(self, Vector2(x - 12, 13), panel[0], BitFont.MED, SUN, 1.0)
	_strip(Rect2(x - BitFont.width(text, BitFont.SMALL) - 34, 30, BitFont.width(text, BitFont.SMALL) + 34, 12), true)
	BitFont.draw(self, Vector2(x - 12, 32), text, BitFont.SMALL, PAPER, 1.0)
	if panel[3]:
		BitFont.draw(self, Vector2(x - 12, 46), "Y: SKIP" if pad else "N: SKIP", BitFont.SMALL, ICE, 1.0)


## Half a screen: place, time and speed, with the rest boiled down.
func _draw_half(w: int) -> void:
	var h := int(size.y)
	_draw_names(w)
	if card != "finish":
		_strip(Rect2(0, 6, 150, 14))
		BitFont.draw(self, Vector2(14, 7), clock(time), BitFont.MED, SUN)
		_strip(Rect2(w - 118, 6, 118, 18), true)
		var now := race.place_of(me)
		if now != _place:
			_place = now
			_place_age = 0.0
		var lift := roundf(3.0 * sin(clampf(_place_age / 0.3, 0.0, 1.0) * PI))
		BitFont.draw(self, Vector2(w - 40, 3 - lift), ordinal(now), BitFont.LARGE, SUN if now == 1 else PAPER, 1.0)
		BitFont.draw(self, Vector2(w - 12, 11), "/%d" % race.entries.size(), BitFont.MED, PAPER, 1.0)
		_strip(Rect2(w - 126, h - 24, 126, 18), true)
		BitFont.draw(self, Vector2(w - 62, h - 27), "%d" % roundi(rider.speed * 3.6), BitFont.LARGE, SUN, 1.0)
		BitFont.draw(self, Vector2(w - 58, h - 19), "KM/H", BitFont.MED, PAPER)
		# Damage along the bottom, jump power above it while it charges.
		_strip(Rect2(0, h - 18, 126, 12))
		for i in 12:
			var fill := clampf(_shown * 12.0 - i, 0.0, 1.0)
			draw_rect(Rect2(14 + i * 7, h - 15, 5, 6), Color(0.50, 0.74, 0.90).lerp(Color(0.95, 0.30, 0.05), fill))
		if rider.charge > 0.01:
			draw_rect(Rect2(14, h - 26, 82, 5), Color(INK, 0.7))
			draw_rect(Rect2(14, h - 26, 82 * clampf(rider.charge, 0.0, 1.0), 5), Color.WHITE if rider.charge >= 1.0 else Color(0.98, 0.80, 0.20))
		if _points > 0.0:
			BitFont.draw(self, Vector2(16, 24), "TRICKS %d" % roundi(_points), BitFont.SMALL, PAPER)
		var name := TrickScore.name_of(rider) if rider.state == RiderPhysics.State.AIR else ""
		if name != "":
			BitFont.draw(self, Vector2(w * 0.5, h - 20), name, BitFont.MED, SUN, 0.5)
		if _split_age < 2.0 and card == "":
			BitFont.draw(self, Vector2(w - 14, 28), _split_text, BitFont.MED, ICE if _split_good else RED, 1.0)
	_draw_call(w)
	if countdown > 0 and card == "":
		BitFont.draw(self, Vector2(w * 0.68, 44), str(countdown), BitFont.HUGE, SUN, 0.5)
	if title_age < 2.6 and card == "":
		BitFont.draw(self, Vector2(w * 0.5, h - 22), me.label + "  " + me.who.name, BitFont.MED, PAPER, 0.5)
	if card == "paused":
		_strip(Rect2(w * 0.5 - 150, 44, 300, 44), false, true)
		BitFont.draw(self, Vector2(w * 0.5, 47), "PAUSED", BitFont.LARGE, SUN, 0.5)
		BitFont.draw(self, Vector2(w * 0.5, 74), "START: RIDE ON   VIEW: RESTART   Y: MENU" if pad else "ESC: RIDE ON   R: RESTART   M: MENU", BitFont.SMALL, PAPER, 0.5)
	elif card == "finish":
		var mine := race.place_of(me)
		var over := race.entries.slice(0, race.humans).all(func(e: Race.Entry) -> bool: return e.time > 0.0)
		_strip(Rect2(w * 0.5 - 150, 34, 300, 60), false, true)
		BitFont.draw(self, Vector2(w * 0.5, 37), ordinal(mine) + " PLACE", BitFont.LARGE, SUN if mine == 1 else PAPER, 0.5)
		BitFont.draw(self, Vector2(w * 0.5, 64), clock(me.time) + "   TRICKS %d" % score.total, BitFont.SMALL, PAPER, 0.5)
		BitFont.draw(self, Vector2(w * 0.5, 79), ("A: AGAIN    Y: MENU" if pad else "JUMP: AGAIN    M: MENU") if over else "WAITING FOR THE OTHER RIDER", BitFont.SMALL, ICE, 0.5)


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
	draw_rect(Rect2(8, 84, 104, 106), Color(0.12, 0.12, 0.13, 0.7))
	for i in rows.size():
		BitFont.draw(self, Vector2(14, 88 + i * 10), rows[i], BitFont.SMALL, PAPER)
