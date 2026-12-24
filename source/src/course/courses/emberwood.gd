class_name Emberwood
extends CourseDef
## Course 1. An old forest at first light. A lightning strike split the great
## pine in the middle of the run, and its heart still smoulders.

const PINE_S := 1365.0
const CREEK_S := 488.0


func _init() -> void:
	title = "EMBERWOOD"
	subtitle = "FOREST  DAWN"
	seed_value = 73
	control = trace(Vector2(0, 30), [
		Vector2(260, 12), Vector2(170, -30), Vector2(150, 14),   # warm-up, rollers, creek
		Vector2(380, 108),                                       # the long bend, glade on the inside
		Vector2(150, -10), Vector2(200, -62), Vector2(120, 0),   # jumps, copses, run-in to the pine
		Vector2(130, -40), Vector2(130, 38), Vector2(130, -30), Vector2(110, 0),
	])
	slope_keys = PackedVector2Array([
		Vector2(0, 5), Vector2(30, 9), Vector2(80, 17), Vector2(260, 15), Vector2(400, 14),
		Vector2(520, 17), Vector2(620, 14), Vector2(880, 14), Vector2(1000, 15), Vector2(1040, 21),
		Vector2(1130, 14), Vector2(1280, 14), Vector2(1360, 17), Vector2(1470, 20), Vector2(1620, 15),
		Vector2(1720, 20), Vector2(1790, 12), Vector2(1850, 3), Vector2(1930, 0),
	])
	width_keys = PackedVector2Array([
		Vector2(0, 14), Vector2(60, 20), Vector2(270, 20), Vector2(450, 14), Vector2(540, 17),
		Vector2(640, 17), Vector2(900, 20), Vector2(985, 28), Vector2(1120, 30), Vector2(1260, 25),
		Vector2(1335, 10), Vector2(1395, 10), Vector2(1450, 17), Vector2(1640, 18), Vector2(1700, 24),
		Vector2(1930, 28),
	])
	ramps = [
		Ramp.new(190, -7.0, 9.0, 8.0, 1.4),
		Ramp.new(1010, -9.0, 11.0, 9.0, 2.3),
		Ramp.new(1010, 9.0, 14.0, 9.0, 3.5),
		Ramp.new(1690, 0.0, 12.0, 13.0, 2.6),
	]
	trails = [Trail.new(
		PackedVector2Array([Vector2(586, 9), Vector2(762, 48), Vector2(952, 9)]),
		PackedVector2Array([Vector2(586, 7), Vector2(680, 8.5), Vector2(860, 8.5), Vector2(952, 7)]),
		PackedVector2Array([Vector2(586, 0), Vector2(660, 1.0), Vector2(730, 3.4), Vector2(800, 2.6), Vector2(890, 0.4), Vector2(952, 0)]))]
	trails[0].powder = 0.2
	paints = ["bark", "ember"]
	start_s = 24.0
	finish_s = 1790.0
	splits = [580.0, 1190.0]
	banks = [Vector4(425, 575, -1, 3.4), Vector4(425, 575, 1, 3.0), Vector4(1442, 1562, 1, 3.8), Vector4(1566, 1680, -1, 3.6)]
	fences = [Vector3(44, 250, -1), Vector3(70, 180, 1), Vector3(290, 420, 1), Vector3(600, 950, -1),
		Vector3(1285, 1350, -1), Vector3(1285, 1350, 1), Vector3(1382, 1436, -1), Vector3(1382, 1436, 1),
		Vector3(1450, 1560, -1), Vector3(1572, 1680, 1), Vector3(1730, 1800, -1), Vector3(1730, 1800, 1)]
	# First light: low amber sun ahead, blue shade, peach mist between black trees.
	look = {
		sun_dir = Vector3(-0.50, 0.29, -0.82),
		sun_color = Color(0.98, 0.71, 0.34),
		shade_color = Color(0.36, 0.44, 0.65),
		fog_color = Color(0.74, 0.63, 0.61),
		sky_low = Color(0.98, 0.75, 0.52),
		sky_mid = Color(0.64, 0.59, 0.66),
		sky_high = Color(0.36, 0.41, 0.56),
		ridge_far = Color(0.62, 0.57, 0.65),
		ridge_near = Color(0.33, 0.33, 0.45),
		ridge_light = Color(0.98, 0.78, 0.64),
		overcast = 0.62,
		glare = 1.0,
		flakes = 0.3,
		shadow_reach = 38.0,
		mist = Color(0.93, 0.80, 0.74),
		fog_near = 90.0,
		fog_far = 470.0,
	}


func shape(s: float, u: float) -> float:
	var h := 0.0
	# Rolling piste after the first jump.
	if s > 285.0 and s < 415.0:
		var fade := smoothstep(285.0, 300.0, s) * (1.0 - smoothstep(398.0, 415.0, s))
		h += sin((s - 285.0) * TAU / 36.0) * 0.75 * fade * (1.0 - smoothstep(16.0, 26.0, absf(u)))
	# The creek has cut a dip across the run.
	h -= 1.7 * exp(-pow((s - CREEK_S) / 9.0, 2.0)) * (1.0 - smoothstep(18.0, 34.0, absf(u)))
	# A wooded knoll keeps the glade out of sight until you know it is there.
	h += 6.5 * exp(-pow((s - 775.0) / 62.0, 2.0) - pow((u - 29.0) / 7.0, 2.0))
	# Table between the big jumps' lips and their landing.
	if s > 1024.0 and s < 1100.0:
		h += 1.4 * smoothstep(1024.0, 1040.0, s) * (1.0 - smoothstep(1052.0, 1100.0, s)) * (1.0 - smoothstep(20.0, 30.0, absf(u)))
	return h


func snow(s: float, u: float) -> Vector2:
	var ice := zone(s, CREEK_S - 13.0, CREEK_S + 11.0)
	# Meltwater refrozen in the shade of the chute.
	ice = maxf(ice, zone(s, 1488, 1548) * smoothstep(-3.0, 1.0, u))
	ice = maxf(ice, zone(s, 1590, 1640) * (1.0 - smoothstep(-1.0, 3.0, u)))
	# Powder glades on both sides of a groomed middle.
	var powder := zone(s, 1115, 1280) * smoothstep(7.0, 11.0, absf(u))
	powder = maxf(powder, zone(s, 700, 860) * (1.0 - smoothstep(-13.0, -9.0, u)))
	return Vector2(ice, powder)


func tree_density(s: float, u: float) -> float:
	if s < 5.0 or on_trail(s, u, 2.5):
		return 0.0
	var w := key_at(width_keys, s)
	var a := absf(u)
	# Copses standing out in the powder.
	if s > 1125.0 and s < 1270.0 and a > 14.0 and a < w:
		return 0.22
	if a < w + 7.0 or (absf(s - PINE_S) < 26.0 and a < 24.0):
		return 0.0
	return clampf((a - w - 4.0) / 20.0, 0.18, 0.9)


## Firelight on the snow: the pine, and lanterns by the hut and the glade.
func glow(s: float, u: float) -> float:
	var g := 0.0
	if absf(s - PINE_S) < 40.0:
		g = 0.8 * exp(-(pow((s - PINE_S) / 13.0, 2.0) + pow(u / 11.0, 2.0)))
	for l in LANTERNS:
		if absf(s - l.x) < 12.0:
			g += 0.65 * exp(-(pow((s - l.x) / 3.6, 2.0) + pow((u - l.y) / 3.6, 2.0)))
	return minf(g, 1.0)


const LANTERNS: Array[Vector2] = [Vector2(20, -11.5), Vector2(20, 11.5), Vector2(612, 22.0), Vector2(652, 32.0), Vector2(1325, -14.5), Vector2(1325, 14.5)]


func decorate(view: CourseView) -> void:
	for l in LANTERNS:
		Scenery.lantern(view, l.x, l.y)
	Forest.great_pine(view, PINE_S)
	Scenery._sparks(view, view.frame(PINE_S, 0))
	Scenery.footbridge(view, 330.0)
	Scenery.watchtower(view, 566.0, -33.0)
	Scenery.arrow_sign(view, 604.0, 24.0, 0.7)
	Scenery.crowd(view, 30.0, 92.0, -1)
	Scenery.crowd(view, 72.0, 110.0, 1)
	Scenery.crowd(view, 1742.0, 1796.0, -1)
	Scenery.crowd(view, 1742.0, 1796.0, 1)
	Scenery.log_pile(view, 262.0, 27.0)
	Scenery.log_pile(view, 966.0, -31.0)
	Scenery.log_pile(view, 1712.0, -31.0)
	Forest.creek(view, CREEK_S)
	Forest.floor_litter(view, 110.0, 1330.0, 15.0, 4)
	Forest.floor_litter(view, 1400.0, 1780.0, 15.0, 5)
