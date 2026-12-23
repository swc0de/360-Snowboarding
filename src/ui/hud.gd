class_name Hud
extends Control
## In-run display, laid out on a 240-line grid and scaled to the window.
## Stage 2 covers speed, time, distance, steadiness, callouts and telemetry.

const INK := Color(0.04, 0.07, 0.20)
const HOT := Color(1.0, 0.44, 0.08)
const SUN := Color(1.0, 0.88, 0.22)
const ICE := Color(0.35, 0.88, 0.98)
const PAPER := Color(0.97, 0.98, 1.0)
const RED := Color(0.96, 0.18, 0.28)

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
var _call_color := PAPER
var _call_age := 99.0
var _trace := PackedFloat32Array()


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trace.resize(150)


func shout(text: String, col: Color) -> void:
	_call = text
	_call_color = col
	_call_age = 0.0


func set_card(name: String) -> void:
	if card != name:
		card = name
		card_age = 0.0


func _process(dt: float) -> void:
	_call_age += dt
	card_age += dt
	hint_age += dt
	if rider and show_telemetry:
		_trace.remove_at(0)
		_trace.append(rider.speed * 3.6)
	queue_redraw()


static func clock(t: float) -> String:
	var cs := int(t * 100.0 + 0.0001)
	return "%d:%02d.%02d" % [cs / 6000, cs / 100 % 60, cs % 100]


func _slab(x: float, y: float, w: float, h: float, col: Color) -> void:
	var k := h * BlockType.SLANT
	draw_primitive(PackedVector2Array([Vector2(x + k, y), Vector2(x + w + k, y), Vector2(x + w, y + h), Vector2(x, y + h)]),
		PackedColorArray([col, col, col, col]), PackedVector2Array())


func _draw() -> void:
	if rider == null:
		return
	var unit := size.y / 240.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * unit)
	var w := size.x / unit
	_draw_time(w)
	_draw_speed(w)
	_draw_progress(w)
	_draw_steady()
	_draw_call(w)
	if hint_age < 9.0 and card == "":
		_draw_hint(w)
	if countdown > 0 and card == "":
		BlockType.draw(self, Vector2(w * 0.74, 118), str(countdown), 40, SUN, 0.5)
	if card in ["paused", "finish"]:
		_draw_card(w)
	if show_telemetry:
		_draw_telemetry(w)


func _draw_time(_w: float) -> void:
	_slab(10, 9, 74, 16, INK)
	_slab(10, 9, 4, 16, HOT)
	BlockType.draw(self, Vector2(20, 12.5), clock(time), 9, PAPER, 0.0, Color.TRANSPARENT)
	if best > 0.0:
		BlockType.draw(self, Vector2(15, 29), "BEST " + clock(best), 5.5, SUN)


func _draw_speed(w: float) -> void:
	var kmh := rider.speed * 3.6
	BlockType.draw(self, Vector2(w - 42, 205), "%d" % roundi(kmh), 21, PAPER, 1.0)
	BlockType.draw(self, Vector2(w - 33, 219), "KM/H", 6, SUN)
	# Segmented bar, blue through yellow to hot.
	var lit := clampf(kmh / 150.0, 0.0, 1.0) * 14.0
	for i in 14:
		var c := ICE.lerp(SUN, minf(i / 7.0, 1.0)).lerp(HOT, clampf((i - 7) / 6.0, 0.0, 1.0))
		_slab(w - 100 + i * 6.4, 230, 5.0, 4.0 + i * 0.0, c if i < lit else Color(INK, 0.65))


func _draw_progress(w: float) -> void:
	var c := rider.field.course
	var t := clampf((rider.progress.x - c.start_s) / (c.finish_s - c.start_s), 0.0, 1.0)
	var x := w - 13
	draw_rect(Rect2(x, 28, 3, 100), Color(INK, 0.75))
	draw_rect(Rect2(x, 28, 3, 100 * t), HOT)
	draw_primitive(PackedVector2Array([Vector2(x - 2, 28 + 100 * t), Vector2(x - 9, 24 + 100 * t), Vector2(x - 9, 32 + 100 * t)]),
		PackedColorArray([SUN, SUN, SUN]), PackedVector2Array())


func _draw_steady() -> void:
	var v := clampf(1.0 - rider.wobble / 1.25, 0.0, 1.0)
	if rider.state == RiderPhysics.State.CRASH:
		v = 0.0
	BlockType.draw(self, Vector2(15, 220), "BALANCE", 5.5, PAPER)
	_slab(12, 230, 66, 5, Color(INK, 0.75))
	_slab(12, 230, 66 * v, 5, ICE if v > 0.66 else (SUN if v > 0.33 else RED))
	if rider.charge > 0.01:
		_slab(12, 211, 66, 4, Color(INK, 0.75))
		_slab(12, 211, 66 * rider.charge, 4, SUN if rider.charge < 1.0 else HOT)


func _draw_call(w: float) -> void:
	if _call_age > 1.25:
		return
	# Slam in from the right, hold, shoot off to the left.
	var x := 0.0
	if _call_age < 0.14:
		x = (1.0 - ease(_call_age / 0.14, 0.4)) * w * 0.7
	elif _call_age > 1.05:
		x = -ease((_call_age - 1.05) / 0.2, 2.5) * w
	var tw := BlockType.width(_call, 15)
	var y := 176.0 if hint_age < 9.0 else 51.0  # below the rider while the hints are up
	_slab(w * 0.5 - tw * 0.5 - 14 + x, y, tw + 28, 23, INK)
	_slab(w * 0.5 - tw * 0.5 - 20 + x, y, 5, 23, _call_color)
	BlockType.draw(self, Vector2(w * 0.5 + x, y + 4), _call, 15, _call_color, 0.5, Color.TRANSPARENT)


func _draw_hint(w: float) -> void:
	var rows: Array[Array]
	if pad:
		rows = [["STICK", "CARVE. PUSH FULLY TO DIG"], ["RT", "TUCK"], ["A", "HOLD, THEN RELEASE TO JUMP"], ["STICK UP/DOWN", "PITCH IN THE AIR"], ["X + STICK", "SPIN IN THE AIR"], ["LT", "BRAKE"], ["VIEW", "RESTART"]]
	else:
		rows = [["A / D", "CARVE"], ["+ SHIFT", "DIG THE EDGE IN. IN THE AIR, SPIN"], ["W", "TUCK. IN THE AIR, NOSE DOWN"], ["SPACE", "HOLD, THEN RELEASE TO JUMP"], ["S", "BRAKE. IN THE AIR, NOSE UP"], ["R", "RESTART"]]
	var slide := 0.0
	if card == "" and hint_age > 8.6:
		slide = ease((hint_age - 8.6) / 0.4, 2.5) * w
	var x := w * 0.5 - 100 - slide
	_slab(x, 29, 206, rows.size() * 9.5 + 7, Color(INK, 0.86))
	for i in rows.size():
		var y := 34 + i * 9.5
		BlockType.draw(self, Vector2(x + 66, y), rows[i][0], 5.2, SUN, 1.0, Color.TRANSPARENT)
		BlockType.draw(self, Vector2(x + 74, y), rows[i][1], 5.2, PAPER, 0.0, Color.TRANSPARENT)


func _draw_card(w: float) -> void:
	var x := (1.0 - ease(minf(card_age / 0.22, 1.0), 0.35)) * -w
	var cx := w * 0.5 + x
	_slab(cx - 130, 84, 252, 62, INK)
	_slab(cx - 138, 84, 6, 62, HOT)
	if card == "paused":
		BlockType.draw(self, Vector2(cx, 92), "PAUSED", 20, PAPER, 0.5, HOT)
		var a := "START: RIDE ON     VIEW: RESTART" if pad else "ESC: RIDE ON     R: RESTART"
		BlockType.draw(self, Vector2(cx, 122), a, 6, SUN, 0.5, Color.TRANSPARENT)
		BlockType.draw(self, Vector2(cx, 133), "F2: PICTURE    F11: FULLSCREEN    F10: QUIT", 5, PAPER, 0.5, Color.TRANSPARENT)
	else:
		BlockType.draw(self, Vector2(cx, 90), clock(time), 22, PAPER, 0.5, HOT)
		BlockType.draw(self, Vector2(cx, 120), "NEW BEST TIME" if new_best else "BEST " + clock(best), 7, SUN, 0.5, Color.TRANSPARENT)
		BlockType.draw(self, Vector2(cx, 133), "A: RIDE AGAIN" if pad else "R OR SPACE: RIDE AGAIN", 6, PAPER, 0.5, Color.TRANSPARENT)


## F1. Numbers for tuning by feel.
func _draw_telemetry(w: float) -> void:
	var r := rider
	var snow := "ICE" if r.ground.ice > 0.5 else ("POWDER" if r.ground.powder > 0.5 else "PACKED")
	var rows := [
		"%s  %d FPS" % [snow, Engine.get_frames_per_second()],
		"STICK %+.2f  EDGE %+.2f" % [controls.steer, r.edge],
		"SLIP %d  LOAD %.1f" % [roundi(rad_to_deg(r.slip)), r.load],
		"SLOPE %d  %s" % [roundi(rad_to_deg(acos(clampf(r.ground.normal.y, -1, 1)))), RiderPhysics.State.keys()[r.state]],
		"LAST AIR %.2f" % r.airtime_last,
		"TILT %d YAW %d HIT %d" % [roundi(r.land_tilt), roundi(r.land_yaw), roundi(r.land_impact)],
		"SEVERITY %.2f" % r.land_severity,
		"S %d  U %+d" % [roundi(r.progress.x), roundi(r.progress.y)],
	]
	var x := w - 128
	draw_rect(Rect2(x - 4, 28, 112, 104), Color(INK, 0.80))
	for i in rows.size():
		BlockType.draw(self, Vector2(x, 32 + i * 8.5), rows[i], 4.8, PAPER, 0.0, Color.TRANSPARENT)
	var pts := PackedVector2Array()
	for i in _trace.size():
		pts.append(Vector2(x + i * 0.68, 128 - _trace[i] * 0.16))
	draw_polyline(pts, ICE, 0.8)
