class_name WhiteRoom
extends CourseDef
## Course 5. The summit in a blizzard. Deep snow with one packed ribbon through
## it, ridges that fall away at the side, and drops you hear before you see.

const DOME_S := 1000.0


func _init() -> void:
	title = "THE WHITE ROOM"
	subtitle = "SUMMIT  BLIZZARD"
	seed_value = 17
	par = 82.0
	control = trace(Vector2(0, 30), [
		Vector2(220, 18), Vector2(210, -46), Vector2(200, 30), Vector2(250, -94),
		Vector2(170, 26), Vector2(210, 58), Vector2(190, -34), Vector2(220, 0),
	])
	slope_keys = PackedVector2Array([
		Vector2(0, 6), Vector2(30, 12), Vector2(80, 19), Vector2(300, 17), Vector2(440, 18), Vector2(660, 17),
		Vector2(900, 17), Vector2(1080, 19), Vector2(1280, 18), Vector2(1450, 19), Vector2(1530, 13), Vector2(1580, 3), Vector2(1700, 0),
	])
	width_keys = PackedVector2Array([
		Vector2(0, 16), Vector2(100, 19), Vector2(430, 16), Vector2(620, 14), Vector2(700, 18), Vector2(900, 18),
		Vector2(1060, 22), Vector2(1300, 18), Vector2(1700, 24),
	])
	drops = [Vector2(296, 2.6), Vector2(420, 2.0), Vector2(1120, 3.2), Vector2(1400, 2.6)]
	ramps = [
		Ramp.new(170, 5.0, 9.0, 8.0, 1.7),
		Ramp.new(1210, -6.0, 11.0, 9.0, 2.4),
		Ramp.new(1486, 0.0, 12.0, 12.0, 2.5),
	]
	# Along the top of a cornice and off its end.
	var cornice := Trail.new(
		PackedVector2Array([Vector2(560, -4), Vector2(770, -40), Vector2(960, -4)]),
		PackedVector2Array([Vector2(560, 6), Vector2(780, 7), Vector2(950, 7)]),
		PackedVector2Array([Vector2(560, 0), Vector2(680, 0.6), Vector2(768, 3.0), Vector2(800, 3.6), Vector2(810, 0.2), Vector2(950, 0)]))
	cornice.powder = 0.0
	trails = [cornice]
	start_s = 24.0
	finish_s = 1530.0
	splits = [560.0, 1080.0]
	fences = [Vector3(700, 900, 1), Vector3(1490, 1540, -1), Vector3(1490, 1540, 1)]
	clear = [Vector2(1100, 1140)]
	forest_rows = 0
	hoardings = false
	pole_gap = 9.0
	pole_colors = [Color(0.95, 0.12, 0.10), Color(0.98, 0.80, 0.05)]
	look = {
		sun_dir = Vector3(-0.35, 0.55, -0.75),
		sun_color = Color(0.20, 0.21, 0.22),
		shade_color = Color(0.66, 0.71, 0.79),
		fog_color = Color(0.76, 0.80, 0.85),
		sky_low = Color(0.76, 0.80, 0.85),
		sky_mid = Color(0.72, 0.76, 0.81),
		sky_high = Color(0.64, 0.69, 0.75),
		ridge_far = Color(0.74, 0.78, 0.83),
		ridge_near = Color(0.66, 0.70, 0.76),
		ridge_light = Color(0.82, 0.85, 0.89),
		glow_light = Color(1.15, 0.86, 0.55),
		rock = "strata",
		rock_scale = Vector2(0.06, 0.10),
		overcast = 0.0,
		whiteout = true,
		flake_size = 1.9,
		sun_disc = 0.0,
		flakes = 3.6,
		wind = Vector3(9.0, -3.2, 3.0),
		fog_near = 22.0,
		fog_far = 180.0,
	}


func ribbon(s: float) -> float:
	return 4.5 * sin(s * 0.017)


func snow(s: float, u: float) -> Vector2:
	var powder := 0.85 * smoothstep(4.0, 7.5, absf(u - ribbon(s))) * (1.0 - zone(s, 420, 610)) * smoothstep(60.0, 100.0, s)
	# The ribbon drifts over in the lee of the cornice.
	powder = maxf(powder, 0.95 * zone(s, 670, 890) * smoothstep(-18.0, -12.0, u))
	# The wind has scoured the saddle down to ice.
	var ice := zone(s, 450, 545) * smoothstep(-1.0, 3.0, u) * (1.0 - smoothstep(9.0, 12.0, u)) * 0.85
	return Vector2(ice, minf(powder, 1.0 - ice))


## The ridge falls away on the outside, then rises again far enough out that
## anyone who drops off can still ride back.
func flank(s: float, d: float, side: float) -> float:
	var ridge := 0.0
	if side > 0.0:
		ridge = zone(s, 330, 640)
	else:
		ridge = zone(s, 400, 600) + zone(s, 1160, 1390)
	var rise := super.flank(s, d, side)
	var fall := -6.0 * smoothstep(1.0, 18.0, d) + 17.0 * smoothstep(24.0, 56.0, d)
	return lerpf(rise, fall, minf(ridge, 1.0))


func rock(s: float, u: float) -> float:
	for drop in drops:
		if absf(s - drop.x) < 5.0 and absf(u) > 9.0:
			return 0.55
	return 0.0


func tree_density(_s: float, _u: float) -> float:
	return 0.0


func glow(s: float, u: float) -> float:
	return 0.9 * exp(-(pow((s - DOME_S + 9.0) / 11.0, 2.0) + pow((u - 21.0) / 9.0, 2.0)))


func decorate(view: CourseView) -> void:
	Summit.dome(view, DOME_S, 36.0)
	Summit.beacons(view)
	for at: Vector2 in [Vector2(130, -30), Vector2(380, 34), Vector2(560, -30), Vector2(845, 34), Vector2(1190, 36), Vector2(1330, -34), Vector2(1450, 36)]:
		Summit.crag(view, at.x, at.y)
	Summit.cairns(view)
	Summit.mast(view, 92.0, -27.0)
	Summit.mast(view, 1036.0, 28.0)
	Scenery.arrow_sign(view, 572.0, -18.5, -0.7)
