class_name Kilowatt
extends CourseDef
## Course 4. A dead ski-lift line, lit up again for one night. Rollers and
## kickers between pools of floodlight, with proper dark in between.

const STATION_S := 948.0


func _init() -> void:
	title = "KILOWATT"
	subtitle = "NIGHT  FLOODLIT"
	seed_value = 88
	par = 68.0
	control = trace(Vector2(0, 30), [
		Vector2(250, -14), Vector2(190, 44), Vector2(170, -22), Vector2(240, -88),
		Vector2(205, 0), Vector2(190, 44), Vector2(80, -14), Vector2(280, 0),
	])
	slope_keys = PackedVector2Array([
		Vector2(0, 5), Vector2(30, 10), Vector2(80, 17), Vector2(260, 15), Vector2(420, 16), Vector2(640, 15), Vector2(880, 14),
		Vector2(990, 16), Vector2(1200, 15), Vector2(1310, 19), Vector2(1430, 13), Vector2(1490, 3), Vector2(1600, 0),
	])
	width_keys = PackedVector2Array([
		Vector2(0, 15), Vector2(90, 20), Vector2(400, 21), Vector2(620, 17), Vector2(880, 17), Vector2(918, 11.5),
		Vector2(980, 11.5), Vector2(1030, 20), Vector2(1270, 24), Vector2(1400, 24), Vector2(1600, 26),
	])
	ramps = [
		Ramp.new(140, -7.0, 9.0, 8.0, 1.6), Ramp.new(140, 7.0, 10.0, 8.0, 2.2),
		Ramp.new(455, -6.0, 10.0, 9.0, 2.2),
		Ramp.new(548, 6.0, 11.0, 9.0, 2.6),
		Ramp.new(988, 0.0, 10.0, 12.0, 2.1),
		Ramp.new(1318, -8.0, 12.0, 9.0, 2.8), Ramp.new(1318, 8.0, 15.0, 9.0, 3.9),
	]
	# Straight down under the old pylons, inside the long left-hander.
	var line := Trail.new(
		PackedVector2Array([Vector2(590, -5), Vector2(740, -38), Vector2(902, -3)]),
		PackedVector2Array([Vector2(590, 6), Vector2(745, 8), Vector2(830, 9), Vector2(902, 7)]),
		PackedVector2Array([Vector2(590, 0), Vector2(690, 0.8), Vector2(706, 2.0), Vector2(724, 0.8), Vector2(744, 2.2), Vector2(764, 0.8),
			Vector2(784, 1.0), Vector2(902, 0)]))
	line.powder = 0.15
	trails = [line]
	start_s = 24.0
	finish_s = 1430.0
	splits = [540.0, 1010.0]
	fences = [Vector3(44, 230, -1), Vector3(44, 230, 1), Vector3(300, 440, -1), Vector3(640, 860, 1), Vector3(1080, 1240, -1), Vector3(1380, 1440, -1), Vector3(1380, 1440, 1)]
	clear = [Vector2(900, 1000)]
	pole_colors = [Color(0.20, 0.95, 0.75), Color(0.98, 0.25, 0.55)]
	look = {
		sun_dir = Vector3(-0.38, 0.50, -0.78),
		sun_color = Color(0.13, 0.17, 0.27),
		shade_color = Color(0.17, 0.21, 0.40),
		fog_color = Color(0.07, 0.09, 0.20),
		sky_low = Color(0.17, 0.18, 0.36),
		sky_mid = Color(0.07, 0.08, 0.20),
		sky_high = Color(0.03, 0.03, 0.10),
		ridge_far = Color(0.13, 0.15, 0.29),
		ridge_near = Color(0.06, 0.07, 0.15),
		ridge_light = Color(0.30, 0.36, 0.55),
		mist = Color(0.13, 0.15, 0.28),
		glow_light = Color(1.00, 1.02, 0.96),
		glow_flicker = 0.0,
		fill = Color(0.80, 0.84, 0.98),
		overcast = 0.0,
		stars = 1.0,
		sun_disc = 0.35,
		flakes = 0.7,
		fog_near = 90.0,
		fog_far = 400.0,
	}


func shape(s: float, u: float) -> float:
	var h := 0.0
	var mid := 1.0 - smoothstep(18.0, 28.0, absf(u))
	if s > 250.0 and s < 390.0:
		h += sin((s - 250.0) * TAU / 35.0) * 0.85 * zone(s, 250, 390) * mid
	if s > 1110.0 and s < 1240.0:
		h += sin((s - 1110.0) * TAU / 32.5) * 0.45 * zone(s, 1110, 1240) * mid
	if s > 1333.0 and s < 1400.0:
		h += 1.4 * smoothstep(1333.0, 1348.0, s) * (1.0 - smoothstep(1356.0, 1398.0, s)) * mid
	return h


func snow(s: float, u: float) -> Vector2:
	return Vector2(zone(s, 480, 545) * (1.0 - smoothstep(4.0, 8.0, absf(u - 6.0))), maxf(zone(s, 1100, 1250) * smoothstep(8.0, 11.0, u), 0.7 * zone(s, 665, 845) * smoothstep(-16.0, -10.0, u)))


func tree_density(s: float, u: float) -> float:
	var w := key_at(width_keys, s)
	var a := absf(u)
	if s < 5.0 or a < w + 7.0 or on_trail(s, u, 7.0) or (absf(s - STATION_S) < 30.0 and a < 34.0):
		return 0.0
	return clampf((a - w - 4.0) / 24.0, 0.15, 0.8)


## Flood towers, left and right in turn: (s, side).
static func towers() -> Array[Vector2]:
	var out: Array[Vector2] = []
	var s := 40.0
	var side := 1.0
	while s < 1470.0:
		if absf(s - STATION_S) > 40.0:
			out.append(Vector2(s, side))
		s += 56.0
		side = -side
	return out


var _towers := towers()


func glow(s: float, u: float) -> float:
	var g := 0.0
	for t in _towers:
		var ds := s - t.x - 8.0
		if absf(ds) < 40.0:
			g += 0.98 * exp(-(pow(ds / 17.0, 2.0) + pow((u - t.y * 5.0) / 14.0, 2.0)))
	if absf(s - STATION_S) < 40.0:
		g += exp(-pow((s - STATION_S) / 19.0, 4.0)) * (1.0 - smoothstep(12.0, 16.0, absf(u)))
	return minf(g, 1.0)


func decorate(view: CourseView) -> void:
	for t in _towers:
		LiftLine.flood_tower(view, t.x, (key_at(width_keys, t.x) + 5.5) * t.y)
	LiftLine.station(view, STATION_S, 32.0)
	LiftLine.cableway(view, trails[0], STATION_S)
	Scenery.arrow_sign(view, 600.0, -19.5, -0.7)
	Scenery.crowd(view, 50.0, 130.0, -1)
	Scenery.crowd(view, 50.0, 130.0, 1)
	Scenery.crowd(view, 1384.0, 1436.0, -1)
	Scenery.crowd(view, 1384.0, 1436.0, 1)
