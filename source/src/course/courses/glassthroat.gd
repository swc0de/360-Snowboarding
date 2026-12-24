class_name Glassthroat
extends CourseDef
## Course 3. A deep gorge with a frozen river for a floor. The walls are steep
## enough to ride and too steep to leave.

const FALLS_S := 1176.0


func _init() -> void:
	title = "GLASSTHROAT"
	subtitle = "ICE  GORGE"
	seed_value = 52
	par = 72.0
	band = 58.0
	control = trace(Vector2(0, 30), [
		Vector2(180, 22), Vector2(170, -52), Vector2(150, 56), Vector2(180, -34),
		Vector2(190, -66), Vector2(200, 86), Vector2(150, -20), Vector2(170, 44), Vector2(230, -10),
	])
	slope_keys = PackedVector2Array([
		Vector2(0, 5), Vector2(30, 10), Vector2(80, 17), Vector2(240, 15), Vector2(520, 16), Vector2(720, 15),
		Vector2(900, 15), Vector2(1080, 18), Vector2(1190, 15), Vector2(1320, 18), Vector2(1440, 14), Vector2(1510, 3), Vector2(1620, 0),
	])
	width_keys = PackedVector2Array([
		Vector2(0, 14), Vector2(100, 14), Vector2(220, 11), Vector2(520, 12), Vector2(700, 11), Vector2(880, 12),
		Vector2(1080, 14), Vector2(1150, 12), Vector2(1200, 12), Vector2(1300, 14), Vector2(1620, 18),
	])
	drops = [Vector2(560, 1.6), Vector2(1260, 2.2)]
	ramps = [
		Ramp.new(150, 4.0, 9.0, 7.0, 1.6),
		Ramp.new(690, -3.0, 9.0, 7.0, 1.7),
		Ramp.new(1122, 0.0, 11.0, 9.0, 2.3),
		Ramp.new(1390, 0.0, 12.0, 11.0, 2.6),
	]
	# A ledge cut into the wall on the inside of the big right-hander.
	var ledge := Trail.new(
		PackedVector2Array([Vector2(872, 7), Vector2(936, 28), Vector2(1036, 28), Vector2(1100, 5)]),
		PackedVector2Array([Vector2(876, 4.5), Vector2(960, 4.2), Vector2(1096, 4.5)]),
		PackedVector2Array([Vector2(876, 0), Vector2(900, 0.8), Vector2(944, 5.4), Vector2(1010, 5.0), Vector2(1050, 2.6), Vector2(1096, 0)]))
	ledge.edge = 3.5
	ledge.powder = 0.0
	trails = [ledge]
	paints = ["icefall"]
	start_s = 24.0
	finish_s = 1452.0
	splits = [530.0, 1100.0]
	clear = [Vector2(1140, 1210)]
	forest_out = 32.0
	forest_rows = 1
	hoardings = false
	boulders = false
	pole_gap = 16.0
	look = {
		sun_dir = Vector3(-0.42, 0.62, -0.66),
		sun_color = Color(0.56, 0.56, 0.50),
		shade_color = Color(0.36, 0.49, 0.70),
		fog_color = Color(0.62, 0.76, 0.87),
		sky_low = Color(0.86, 0.93, 0.96),
		sky_mid = Color(0.52, 0.70, 0.86),
		sky_high = Color(0.24, 0.42, 0.70),
		ridge_far = Color(0.58, 0.70, 0.82),
		ridge_near = Color(0.30, 0.40, 0.54),
		ridge_light = Color(0.95, 0.97, 0.98),
		glow_light = Color(0.72, 1.02, 1.18),
		glow_flicker = 0.0,
		rock = "strata",
		rock_scale = Vector2(0.045, 0.075),
		rock_beds = 1.0,
		overcast = 0.25,
		glare = 0.5,
		flakes = 0.25,
		fog_near = 70.0,
		fog_far = 400.0,
	}


func river(s: float) -> float:
	return 3.2 * sin(s * 0.021)


func snow(s: float, u: float) -> Vector2:
	var off := absf(u - river(s))
	var frozen := maxf(maxf(zone(s, 205, 400), zone(s, 575, 680)), maxf(zone(s, 740, 1000) * (1.0 - smoothstep(10.0, 13.0, u)), zone(s, 1205, 1380)))
	return Vector2(frozen * 0.8 * (1.0 - smoothstep(3.6, 5.6, off)), zone(s, 1015, 1090) * smoothstep(4.0, 7.0, -u) * 0.8)


func flank(s: float, d: float, side: float) -> float:
	var tall := 24.0 + 5.0 * sin(s * 0.021 + side * 2.0)
	var from := 1.5 + 1.2 * sin(s * 0.037 + side)
	return tall * smoothstep(from, from + 16.0, d) + 0.10 * maxf(d - 18.0, 0.0)


func rock(s: float, u: float) -> float:
	var w := key_at(width_keys, s)
	var d := absf(u) - w
	if u > 0.0 and s > 905.0 and s < 1075.0:      # the face the ledge was cut into
		var in_from := u - trails[0].centre_at(s) - 4.2
		if in_from > 0.0:
			return smoothstep(0.7, 1.7, in_from + 0.4 * sin(s * 0.11)) * (1.0 - smoothstep(3.6, 5.0, in_from + 0.7 * sin(s * 0.07)))
	if d < 1.0 or on_trail(s, u, 1.0):
		return 0.0
	# Drifts reach higher in some places, and the rim is rounded off with snow.
	var foot := 3.4 + 1.3 * sin(s * 0.083) + 0.8 * sin(s * 0.21 + signf(u))
	if u > 0.0:      # room for the crowd at the start
		foot += 7.0 * zone(s, 24.0, 78.0)
	var rim := 17.0 + 1.6 * sin(s * 0.061 + signf(u) * 2.0) + 0.7 * sin(s * 0.19)
	return smoothstep(foot - 1.0, foot + 1.6, d) * (1.0 - smoothstep(rim - 1.6, rim + 1.6, d))


func tree_density(s: float, u: float) -> float:
	var d := absf(u) - key_at(width_keys, s)
	return 0.45 if s > 5.0 and d > 23.0 else 0.0


## Daylight coming through the ice.
func glow(s: float, u: float) -> float:
	return 0.55 * exp(-(pow((s - FALLS_S) / 11.0, 2.0) + pow(u / 13.0, 2.0)))


func decorate(view: CourseView) -> void:
	Gorge.great_falls(view, FALLS_S)
	for at: Vector2 in [Vector2(270, -1), Vector2(430, 1), Vector2(610, -1), Vector2(790, -1), Vector2(1310, 1)]:
		Gorge.wall_falls(view, at.x, at.y)
	Gorge.shards(view, 200.0, 1400.0)
	Gorge.outcrops(view, 60.0, 1440.0)
	for z: Vector2 in [Vector2(210, 396), Vector2(580, 676), Vector2(745, 865), Vector2(1210, 1376)]:
		Gorge.pressure_ridge(view, z.x, z.y)
	Scenery.footbridge(view, 480.0)
	Scenery.arrow_sign(view, 868.0, 16.5, 0.7)
	Scenery.crowd(view, 30.0, 70.0, 1)
