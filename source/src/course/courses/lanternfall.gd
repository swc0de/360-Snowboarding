class_name Lanternfall
extends CourseDef
## Course 2. A mountain village as the lamps come on: tight lanes, worn steps,
## and a way over the rooftops for anyone who can hold the line.

const TOWER_S := 652.0


func _init() -> void:
	title = "LANTERNFALL"
	subtitle = "VILLAGE  DUSK"
	seed_value = 31
	par = 74.0
	control = trace(Vector2(0, 30), [
		Vector2(200, -18), Vector2(180, 42), Vector2(180, -30), Vector2(110, 0),   # upper lanes, steps, square
		Vector2(230, -90), Vector2(180, 48), Vector2(170, -34), Vector2(180, 46), Vector2(200, 0),
	])
	slope_keys = PackedVector2Array([
		Vector2(0, 5), Vector2(30, 10), Vector2(80, 17), Vector2(240, 15), Vector2(430, 16), Vector2(590, 11),
		Vector2(690, 10), Vector2(730, 16), Vector2(920, 17), Vector2(1100, 15), Vector2(1240, 18),
		Vector2(1420, 15), Vector2(1500, 12), Vector2(1560, 3), Vector2(1640, 0),
	])
	width_keys = PackedVector2Array([
		Vector2(0, 15), Vector2(80, 15), Vector2(170, 11), Vector2(420, 11), Vector2(560, 13), Vector2(610, 24),
		Vector2(690, 24), Vector2(740, 13), Vector2(930, 13), Vector2(1000, 13), Vector2(1100, 13), Vector2(1240, 12),
		Vector2(1330, 15), Vector2(1500, 18), Vector2(1640, 22),
	])
	ramps = [
		Ramp.new(212, -4.5, 9.0, 6.0, 1.5),
		Ramp.new(630, 0.0, 11.0, 9.0, 2.3),
		Ramp.new(1108, 0.0, 9.0, 7.0, 1.4),
		Ramp.new(1370, -5.0, 11.0, 8.0, 2.2),
		Ramp.new(1370, 6.0, 13.0, 7.0, 3.0),
	]
	# Up over three snow-loaded roofs on the inside of the long bend.
	var roofs := Trail.new(
		PackedVector2Array([Vector2(684, -4), Vector2(785, -27), Vector2(870, -27), Vector2(964, -5)]),
		PackedVector2Array([Vector2(684, 5.5), Vector2(790, 6.5), Vector2(964, 5.5)]),
		PackedVector2Array([Vector2(684, 0), Vector2(744, 0.6), Vector2(774, 3.8), Vector2(800, 4.4), Vector2(806, 3.0), Vector2(812, 4.4),
			Vector2(842, 4.6), Vector2(848, 3.2), Vector2(854, 4.6), Vector2(884, 4.4), Vector2(916, 0.8), Vector2(964, 0)]))
	roofs.edge = 3.0
	roofs.powder = 0.0
	trails = [roofs]
	paints = ["clock"]
	start_s = 24.0
	finish_s = 1500.0
	splits = [510.0, 980.0]
	banks = [Vector4(196, 330, -1, 2.0), Vector4(1000, 1150, -1, 2.2)]
	fences = [Vector3(56, 180, -1), Vector3(56, 180, 1), Vector3(760, 930, 1), Vector3(1160, 1310, 1), Vector3(1440, 1510, -1), Vector3(1440, 1510, 1)]
	clear = [Vector2(600, 760)]
	forest_out = 34.0
	forest_rows = 3
	boulders = false
	lodge = false
	pole_colors = [Color(0.85, 0.16, 0.12), Color(0.95, 0.70, 0.18)]
	look = {
		sun_dir = Vector3(0.52, 0.17, -0.84),
		sun_color = Color(0.92, 0.50, 0.28),
		shade_color = Color(0.32, 0.36, 0.60),
		fog_color = Color(0.47, 0.37, 0.53),
		sky_low = Color(0.98, 0.52, 0.32),
		sky_mid = Color(0.50, 0.34, 0.55),
		sky_high = Color(0.14, 0.15, 0.36),
		ridge_far = Color(0.44, 0.34, 0.54),
		ridge_near = Color(0.20, 0.18, 0.36),
		ridge_light = Color(0.92, 0.55, 0.48),
		mist = Color(0.72, 0.48, 0.54),
		glow_light = Color(1.35, 0.86, 0.46),
		fill = Color(0.86, 0.82, 0.92),
		overcast = 0.45,
		stars = 0.5,
		glare = 0.7,
		flakes = 0.6,
		shadow_reach = 30.0,
		fog_near = 80.0,
		fog_far = 430.0,
	}


func shape(s: float, u: float) -> float:
	var h := 0.0
	# Four long steps between the upper houses.
	if s > 340.0 and s < 448.0:
		var k := fposmod((s - 340.0) / 27.0, 1.0)
		h += 1.05 * (k - smoothstep(0.70, 0.97, k)) * (1.0 - smoothstep(14.0, 22.0, absf(u)))
	# Humps where the lower lane crosses two cellars.
	if s > 1180.0 and s < 1250.0:
		h += sin((s - 1180.0) * TAU / 35.0) * 0.6 * (1.0 - smoothstep(12.0, 20.0, absf(u)))
	return h


func snow(s: float, u: float) -> Vector2:
	# Lanes polished by a day of boots and sledges.
	var ice := zone(s, 452, 520) * (1.0 - smoothstep(4.0, 7.0, absf(u + 1.0)))
	ice = maxf(ice, zone(s, 1000, 1075) * (1.0 - smoothstep(4.0, 7.0, absf(u - 1.0))))
	# Nobody has shovelled the lane below the roofs.
	var lane := 0.95 * zone(s, 750, 915) * smoothstep(-9.0, -5.0, u)
	var powder := lane + zone(s, 1255, 1360) * smoothstep(2.0, 5.0, absf(u))
	return Vector2(ice, powder)


func tree_density(s: float, u: float) -> float:
	var a := absf(u) - key_at(width_keys, s)
	if s < 5.0 or a < 24.0 or on_trail(s, u, 6.0):
		return 0.0
	return 0.5


## Lamp posts down both sides, closer together in the square.
func lamps() -> Array[Vector2]:
	var out: Array[Vector2] = []
	var s := 40.0
	var side := 1.0
	while s < 1500.0:
		var u := (key_at(width_keys, s) + 1.6) * side
		if not on_trail(s, u, 3.0):
			out.append(Vector2(s, u))
		s += 13.0 if s > 600.0 and s < 700.0 else 27.0
		side = -side
	return out


var _lamps: Array[Vector2] = []


func glow(s: float, u: float) -> float:
	if _lamps.is_empty():
		_lamps = lamps()
	var g := 0.0
	for l in _lamps:
		if absf(s - l.x) < 14.0:
			g += 0.8 * exp(-(pow((s - l.x) / 5.5, 2.0) + pow((u - l.y) / 5.5, 2.0)))
	return minf(g, 1.0)


func decorate(view: CourseView) -> void:
	for l in lamps():
		Scenery.lantern(view, l.x, l.y)
	Village.houses(view, 34.0, 1560.0)
	Village.rooftops(view, trails[0], 760.0, 900.0)
	Village.clock_tower(view, TOWER_S, 21.0)
	Village.strings(view, 602.0, 700.0)
	Village.square(view)
	Scenery.arrow_sign(view, 706.0, -21.5, -0.7)
	Scenery.crowd(view, 606.0, 640.0, 1)
	Scenery.crowd(view, 606.0, 690.0, -1)
	Scenery.crowd(view, 1446.0, 1506.0, -1)
	Scenery.crowd(view, 1446.0, 1506.0, 1)
