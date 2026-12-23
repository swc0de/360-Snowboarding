class_name Hud
extends Control
## In-run display. Lives in its own 240-line picture that is enlarged over the
## game, so every letter and gauge is made of big, honest pixels.

const RED := BitFont.FIRE
const HOT := BitFont.GOLD
const SUN := BitFont.GOLD
const ICE := BitFont.FROST
const PAPER := BitFont.SNOW
const INK := Color(0.05, 0.05, 0.20)

var rider: RiderPhysics
var controls: RiderControls
var time := 0.0
var best := 0.0
var show_telemetry := false
var card := ""            ## "", "paused" or "finish"
var card_age := 0.0
var hint_age := 0.0
var countdown := 0
var new_best := false
var pad := false

var _call := ""
var _call_ramp: Array[Color] = PAPER
var _call_age := 99.0
var _dial: ImageTexture
var _bar: ImageTexture
var _map: ImageTexture
var _map_lo := Vector2.ZERO
var _map_scale := 1.0
var _boxes := {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func shout(text: String, ramp: Array[Color]) -> void:
	_call = text
	_call_ramp = ramp
	_call_age = 0.0


func set_card(name: String) -> void:
	if card != name:
		card = name
		card_age = 0.0


func _process(dt: float) -> void:
	_call_age += dt
	card_age += dt
	hint_age += dt
	queue_redraw()


static func clock(t: float) -> String:
	var cs := int(t * 100.0 + 0.0001)
	return "%d'%02d:%02d" % [cs / 6000, cs / 100 % 60, cs % 100]


func _draw() -> void:
	if rider == null:
		return
	if _dial == null:
		_dial = _paint_dial()
		_bar = _paint_bar()
		_paint_map()
	var w := int(size.x)
	_draw_time()
	_draw_speed(w)
	_draw_map(w)
	_draw_balance()
	if hint_age < 9.0 and card == "":
		_draw_hint(w)
	_draw_call(w)
	if countdown > 0 and card == "":
		var n := str(countdown)
		BitFont.draw(self, Vector2(w * 0.70, 116), n, BitFont.HUGE, SUN, 0.5)
	if card in ["paused", "finish"]:
		_draw_card(w)
	if show_telemetry:
		_draw_telemetry(w)


func _draw_time() -> void:
	BitFont.draw(self, Vector2(12, 10), "TIME", BitFont.SMALL, SUN)
	BitFont.draw(self, Vector2(12, 20), clock(time), BitFont.MED, PAPER)
	if best > 0.0:
		BitFont.draw(self, Vector2(12, 40), "BEST " + clock(best), BitFont.SMALL, ICE)


# --- Speedometer ------------------------------------------------------------

const DIAL_R := 31

## Round gauge face: steel rim, navy glass, coloured arc and ticks.
func _paint_dial() -> ImageTexture:
	var n := DIAL_R * 2 + 3
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var v := Vector2(x - DIAL_R - 1, y - DIAL_R - 1)
			var r := v.length()
			if r > DIAL_R + 0.5:
				continue
			var c := INK
			if r > DIAL_R - 0.8:
				c = INK
			elif r > DIAL_R - 4.0:
				var shine := clampf(-(v.normalized().dot(Vector2(0.55, 0.83))) * 0.5 + 0.5, 0.0, 1.0)
				c = Color(0.28, 0.32, 0.48).lerp(Color(0.95, 0.97, 1.0), shine)
			elif r > DIAL_R - 5.0:
				c = Color(0.02, 0.02, 0.10)
			else:
				c = Color(0.07, 0.10, 0.34).lerp(Color(0.13, 0.24, 0.62), clampf(0.5 - v.y / 50.0, 0.0, 1.0))
				var t := _dial_t(v)
				if t >= 0.0 and t <= 1.0:
					if r > DIAL_R - 9.0:
						c = BitFont.FROST[1].lerp(BitFont.GOLD[1], minf(t * 1.8, 1.0)).lerp(Color(0.95, 0.12, 0.10), clampf(t * 3.0 - 1.9, 0.0, 1.0))
						if fposmod(t * 8.0 + 0.06, 1.0) < 0.12:
							c = Color.WHITE
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


## 0 to 1 round the scale, starting lower left.
static func _dial_t(v: Vector2) -> float:
	return fposmod(rad_to_deg(v.angle()) - 135.0, 360.0) / 270.0


func _draw_speed(w: int) -> void:
	var kmh := rider.speed * 3.6
	var c := Vector2(w - 46, 196)
	draw_texture(_dial, c - Vector2.ONE * (DIAL_R + 1))
	var a := deg_to_rad(135.0 + 270.0 * clampf(kmh / 160.0, 0.0, 1.0))
	var d := Vector2(cos(a), sin(a))
	# Needle stamped as pixels, not a smooth line.
	for i in range(2, DIAL_R - 6):
		var p := (c + d * i).round()
		draw_rect(Rect2(p, Vector2(2, 2)), INK)
	for i in range(2, DIAL_R - 7):
		var p := (c + d * i).round()
		draw_rect(Rect2(p, Vector2(1, 1)), Color(1.0, 0.30, 0.12))
	draw_rect(Rect2(c - Vector2(2, 2), Vector2(5, 5)), Color(0.85, 0.88, 0.98))
	draw_rect(Rect2(c - Vector2(1, 1), Vector2(3, 3)), Color(0.45, 0.50, 0.70))
	BitFont.draw(self, c + Vector2(17, 8), "%d" % roundi(kmh), BitFont.LARGE, PAPER, 1.0)
	BitFont.draw(self, c + Vector2(0, 30), "KM/H", BitFont.SMALL, SUN, 0.5)


# --- Course map -------------------------------------------------------------

## The real line of the course, shrunk to a strip.
func _paint_map() -> void:
	var def := rider.field.course
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in def.line:
		lo = lo.min(p)
		hi = hi.max(p)
	_map_scale = 104.0 / (hi.y - lo.y)
	_map_lo = lo
	var img := Image.create(int((hi.x - lo.x) * _map_scale) + 8, 112, false, Image.FORMAT_RGBA8)
	for size_px: int in [5, 3, 1]:
		var c: Color = {5: INK, 3: Color(0.62, 0.74, 0.96), 1: Color.WHITE}[size_px]
		for p in def.line:
			var q := Vector2i(((p - lo) * _map_scale).round()) + Vector2i.ONE * (4 - size_px / 2)
			img.fill_rect(Rect2i(q, Vector2i.ONE * size_px), c)
	for s: float in [def.start_s, def.finish_s]:
		var q := Vector2i(((def.to_world_xz(s, 0) - lo) * _map_scale).round()) + Vector2i(1, 3)
		img.fill_rect(Rect2i(q, Vector2i(7, 2)), Color(1.0, 0.30, 0.12))
	img.flip_y()  # downhill is -Z: put the start at the top
	_map = ImageTexture.create_from_image(img)


func _draw_map(w: int) -> void:
	var at := Vector2(w - 14 - _map.get_width(), 14)
	draw_texture(_map, at)
	var p := (Vector2(rider.pos.x, rider.pos.z) - _map_lo) * _map_scale
	var dot := (at + Vector2(p.x + 4, _map.get_height() - p.y - 5)).round()
	draw_rect(Rect2(dot - Vector2(3, 3), Vector2(7, 7)), INK)
	draw_rect(Rect2(dot - Vector2(2, 2), Vector2(5, 5)), Color(1.0, 0.45, 0.05) if fmod(time, 0.5) < 0.35 else Color(1.0, 0.95, 0.4))


# --- Balance meter ----------------------------------------------------------

func _paint_bar() -> ImageTexture:
	var img := Image.create(82, 13, false, Image.FORMAT_RGBA8)
	img.fill_rect(Rect2i(1, 0, 80, 13), INK)
	img.fill_rect(Rect2i(0, 1, 82, 11), INK)
	img.fill_rect(Rect2i(1, 1, 80, 11), Color(0.60, 0.66, 0.84))
	img.fill_rect(Rect2i(1, 1, 80, 1), Color(0.96, 0.98, 1.0))
	img.fill_rect(Rect2i(1, 11, 80, 1), Color(0.28, 0.32, 0.50))
	img.fill_rect(Rect2i(3, 3, 76, 7), Color(0.03, 0.03, 0.14))
	return ImageTexture.create_from_image(img)


func _meter(at: Vector2, v: float, ramp: Array[Color]) -> void:
	draw_texture(_bar, at)
	var n := int(76.0 * clampf(v, 0.0, 1.0))
	if n <= 0:
		return
	for y in 7:
		var t := y / 6.0
		var c := ramp[0].lerp(ramp[1], t * 2.0) if t < 0.5 else ramp[1].lerp(ramp[2], t * 2.0 - 1.0)
		draw_rect(Rect2(at + Vector2(3, 3 + y), Vector2(n, 1)), c)
	for x in range(7, n, 8):
		draw_rect(Rect2(at + Vector2(3 + x, 3), Vector2(1, 7)), Color(INK, 0.55))


func _draw_balance() -> void:
	var v := clampf(1.0 - rider.wobble / 1.25, 0.0, 1.0)
	if rider.state == RiderPhysics.State.CRASH:
		v = 0.0
	if rider.charge > 0.01:
		BitFont.draw(self, Vector2(12, 178), "JUMP", BitFont.SMALL, SUN)
		_meter(Vector2(11, 188), rider.charge, SUN if rider.charge < 1.0 or fmod(card_age, 0.2) < 0.1 else RED)
	BitFont.draw(self, Vector2(12, 206), "BALANCE", BitFont.SMALL, PAPER)
	_meter(Vector2(11, 216), v, ICE if v > 0.66 else (SUN if v > 0.33 else RED))


# --- Callouts and boxes -----------------------------------------------------

## Letters drop in one after another, bounce, then fall away.
func _draw_call(w: int) -> void:
	if _call_age > 1.45:
		return
	var y := 160.0 if hint_age < 9.0 else 46.0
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


## Bevelled blue box with a dithered fade, painted once per size.
func _box(r: Rect2) -> void:
	var key := Vector2i(r.size)
	if not _boxes.has(key):
		var img := Image.create(key.x, key.y, false, Image.FORMAT_RGBA8)
		for y in key.y:
			for x in key.x:
				var e := mini(mini(x, key.x - 1 - x), mini(y, key.y - 1 - y))
				if (x == 0 or x == key.x - 1) and (y == 0 or y == key.y - 1):
					continue
				var top_left := x + y < key.x - 1 - x + key.y - 1 - y
				var c := INK
				if e == 1:
					c = Color(0.80, 0.88, 1.0) if top_left else Color(0.30, 0.36, 0.62)
				elif e == 2:
					c = Color(0.52, 0.62, 0.90) if top_left else Color(0.20, 0.24, 0.48)
				elif e > 2:
					# Eight bands of blue, broken up with a checkerboard.
					var band := floorf(float(y) / key.y * 8.0 + (0.5 if (x + y) % 2 else 0.0)) / 8.0
					c = Color(Color(0.13, 0.24, 0.66).lerp(Color(0.04, 0.05, 0.28), band), 0.86)
				img.set_pixel(x, y, c)
		_boxes[key] = ImageTexture.create_from_image(img)
	draw_texture(_boxes[key], r.position.round())


func _draw_hint(w: int) -> void:
	var rows: Array[Array]
	if pad:
		rows = [["STICK", "CARVE. PUSH FULLY TO DIG"], ["RT / LT", "TUCK / BRAKE"], ["A", "HOLD, RELEASE TO JUMP"], ["UP / DOWN", "PITCH IN THE AIR"], ["X + STICK", "SPIN IN THE AIR"], ["VIEW", "RESTART"]]
	else:
		rows = [["A / D", "CARVE"], ["+ SHIFT", "DIG IN. IN THE AIR, SPIN"], ["W", "TUCK. IN THE AIR, NOSE DOWN"], ["S", "BRAKE. IN THE AIR, NOSE UP"], ["SPACE", "HOLD, RELEASE TO JUMP"], ["R", "RESTART"]]
	var slide := 0.0
	if hint_age > 8.6:
		slide = ease((hint_age - 8.6) / 0.4, 2.5) * w
	var x := w * 0.5 - 129 - slide
	_box(Rect2(x, 36, 258, 74))
	for i in rows.size():
		BitFont.draw(self, Vector2(x + 72, 43 + i * 11), rows[i][0], BitFont.SMALL, SUN, 1.0)
		BitFont.draw(self, Vector2(x + 78, 43 + i * 11), rows[i][1], BitFont.SMALL, PAPER)


func _draw_card(w: int) -> void:
	var cx := w * 0.5 + roundf((1.0 - ease(minf(card_age / 0.22, 1.0), 0.35)) * -w)
	_box(Rect2(cx - 120, 78, 240, 84))
	if card == "paused":
		BitFont.draw(self, Vector2(cx, 90), "PAUSED", BitFont.LARGE, SUN, 0.5)
		BitFont.draw(self, Vector2(cx, 120), "START: RIDE ON   VIEW: RESTART" if pad else "ESC: RIDE ON   R: RESTART", BitFont.SMALL, PAPER, 0.5)
		BitFont.draw(self, Vector2(cx, 133), "F2: PICTURE   F11: FULLSCREEN", BitFont.SMALL, ICE, 0.5)
		BitFont.draw(self, Vector2(cx, 146), "F10: QUIT", BitFont.SMALL, ICE, 0.5)
	else:
		BitFont.draw(self, Vector2(cx, 90), clock(time), BitFont.LARGE, PAPER, 0.5)
		if not new_best or fmod(card_age, 0.6) < 0.42:
			BitFont.draw(self, Vector2(cx, 121), "NEW BEST TIME!" if new_best else "BEST " + clock(best), BitFont.SMALL, SUN, 0.5)
		BitFont.draw(self, Vector2(cx, 142), "A: RIDE AGAIN" if pad else "SPACE: RIDE AGAIN", BitFont.SMALL, ICE, 0.5)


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
	_box(Rect2(8, 50, 104, 112))
	for i in rows.size():
		BitFont.draw(self, Vector2(14, 55 + i * 10), rows[i], BitFont.SMALL, PAPER)
