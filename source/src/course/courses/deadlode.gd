class_name Deadlode
extends CourseDef
## Course 7. A silver town whose silver ran out. From the mouth of the mine, down
## the benches of the quarry, through the great mill and along the only street to
## the railway that carried it all away.

const CONVEYOR_S := 268.0
const QUARRY := Vector2(312, 622)        ## The benches.
const MILL := Vector2(1072, 1166)        ## The mill, from the sorting floor to the loading doors.
const STREET := Vector2(1214, 1500)
const GAP := Vector2(852, 872)           ## Where the trestle has fallen.
const BENCH := 5.0                       ## How high each step of the quarry's walls stands.


func _init() -> void:
	title = "DEADLODE"
	subtitle = "GHOST MINE  SUNSET"
	seed_value = 73
	par = 84.0
	control = trace(Vector2(0, 30), [
		Vector2(300, -14), Vector2(120, 52), Vector2(130, -74), Vector2(110, 30),
		Vector2(350, 98), Vector2(60, 0), Vector2(120, 0), Vector2(150, -34), Vector2(170, 34), Vector2(420, -12),
	])
	slope_keys = PackedVector2Array([
		Vector2(0, 5), Vector2(30, 10), Vector2(80, 16), Vector2(300, 15), Vector2(620, 14), Vector2(1010, 14.5),
		Vector2(1064, 16), Vector2(1100, 18), Vector2(1166, 17), Vector2(1220, 14), Vector2(1500, 14), Vector2(1590, 15), Vector2(1660, 17),
		Vector2(1780, 11), Vector2(1840, 3), Vector2(1960, 0),
	])
	width_keys = PackedVector2Array([
		Vector2(0, 14), Vector2(90, 18), Vector2(290, 16), Vector2(340, 14), Vector2(600, 14), Vector2(680, 16),
		Vector2(1000, 15), Vector2(1056, 12.5), Vector2(1172, 12.5), Vector2(1226, 14), Vector2(1490, 14), Vector2(1580, 20), Vector2(1780, 21), Vector2(1960, 24),
	])
	drops = [Vector2(352, 1.8), Vector2(446, 2.0), Vector2(540, 1.8)]
	ramps = [
		Ramp.new(182, -4.0, 9.0, 8.0, 1.8),
		Ramp.new(622, 3.0, 10.0, 9.0, 2.0),
		Ramp.new(1012, 0.0, 10.0, 11.0, 2.2),
		Ramp.new(1312, 4.5, 10.0, 8.0, 2.2),
		Ramp.new(1612, 8.0, 12.0, 9.0, 2.7), Ramp.new(1612, -8.0, 14.0, 9.0, 3.6),
	]
	# Along the raised ore line inside the long right-hander, over the gap in it.
	var line := Cutoff.new(Vector2(650, 7), Vector2(1036, 2), Vector2(0.38, 0.38),
		PackedVector2Array([Vector2(650, 7), Vector2(756, 5.0), Vector2(956, 5.0), Vector2(1036, 7)]),
		PackedVector2Array([Vector2(650, 0), Vector2(738, 0.4), Vector2(786, 4.4), Vector2(838, 4.0), Vector2(GAP.x, 5.3), Vector2(GAP.x + 3.0, 1.8),
			Vector2(GAP.y - 4.0, 1.8), Vector2(GAP.y + 2.0, 3.4), Vector2(930, 3.2), Vector2(944, 3.6), Vector2(954, 0.5), Vector2(1036, 0)]))
	line.drift = -5.5
	line.powder = 0.0
	line.edge = 3.4
	trails = [line]
	start_s = 24.0
	finish_s = 1784.0
	splits = [636.0, 1196.0]
	clear = [Vector2(1040, 1186)]
	forest_rows = 0
	hoardings = false
	boulders = false
	lodge = false
	pole_gap = 11.0
	pole_colors = [Color(0.92, 0.16, 0.12), Color(0.12, 0.34, 0.86)]
	look = {
		sun_dir = Vector3(0.80, 0.26, 0.44),
		sun_color = Color(0.86, 0.56, 0.26),
		shade_color = Color(0.36, 0.44, 0.72),
		fog_color = Color(0.80, 0.66, 0.60),
		sky_low = Color(1.0, 0.72, 0.42),
		sky_mid = Color(0.62, 0.60, 0.74),
		sky_high = Color(0.20, 0.32, 0.62),
		ridge_far = Color(0.66, 0.56, 0.64),
		ridge_near = Color(0.32, 0.32, 0.46),
		ridge_light = Color(1.0, 0.72, 0.48),
		mist = Color(0.86, 0.70, 0.60),
		glow_light = Color(1.32, 1.0, 0.62),
		glow_flicker = 0.0,
		fill = Color(0.90, 0.88, 0.96),
		shadow_reach = 44.0,
		flakes = 0.15,
		fog_near = 130.0,
		fog_far = 480.0,
	}


func bake() -> void:
	super()
	(trails[0] as Cutoff).lay(self)


static func rough(x: float) -> float:
	return Blackvent.rough(x)


## 1 inside the quarry, 0 out of it.
static func pit(s: float) -> float:
	return smoothstep(QUARRY.x - 16.0, QUARRY.x + 18.0, s) * (1.0 - smoothstep(QUARRY.y - 24.0, QUARRY.y + 26.0, s))


func flank(s: float, d: float, side: float) -> float:
	var h := super.flank(s, d, side)
	# Sheer benches of cut stone, one behind another, each a road wide.
	var cut := pit(s)
	if cut > 0.0:
		var from := 3.2 + 1.4 * rough(s * 0.5 + side * 4.0)
		var x := maxf(d - from, 0.0) / 10.5
		var step := floorf(x)
		h = lerpf(h, BENCH * minf(step + smoothstep(0.0, 0.34, x - step), 4.0 if side > 0.0 else 3.0) + 0.25 * maxf(d - 46.0, 0.0), cut)
	# Low ground inside the long bend, for the trestle to cross.
	if side > 0.0:
		var low := smoothstep(690.0, 752.0, s) * (1.0 - smoothstep(972.0, 1022.0, s))
		h = lerpf(h, 0.4 * smoothstep(2.0, 12.0, d) + 0.55 * maxf(d - 54.0, 0.0), low)
	# The mill stands in a cut of its own; the street and the yard on made ground.
	var made := smoothstep(1040.0, 1070.0, s) * (1.0 - smoothstep(1880.0, 1940.0, s))
	h = lerpf(h, 0.35 * smoothstep(1.5, 5.0, d) + 0.50 * maxf(d - lerpf(20.0, 30.0, smoothstep(1500.0, 1600.0, s)), 0.0), made)
	return h


func shape(s: float, u: float) -> float:
	var h := 0.0
	var w := key_at(width_keys, s)
	var mid := 1.0 - smoothstep(w - 1.0, w + 7.0, absf(u))
	if s > 1376.0 and s < 1496.0:     # drifts across the street
		h += sin((s - 1376.0) * TAU / 30.0) * 0.55 * zone(s, 1376, 1496) * mid
	if s > 1626.0 and s < 1700.0:     # a landing for the last jump
		h += 1.2 * smoothstep(1626.0, 1640.0, s) * (1.0 - smoothstep(1648.0, 1696.0, s)) * mid
	return h


func snow(s: float, u: float) -> Vector2:
	var w := key_at(width_keys, s)
	# The sun never gets to the right-hand side of the quarry: hard blue ice there.
	var ice := 0.9 * zone(s, 330, 606) * smoothstep(0.5, 4.0, u + 2.5 * sin(s * 0.05)) * (1.0 - smoothstep(w, w + 3.0, u))
	# Wind packs the street hard; between the houses it lies deep.
	var powder := 0.9 * zone(s, 1206, 1506) * smoothstep(w - 1.5, w + 1.5, absf(u))
	powder = maxf(powder, 0.8 * zone(s, 330, 606) * smoothstep(w - 5.0, w - 1.5, -u))
	if u > 0.0 and not on_trail(s, u):
		powder = maxf(powder, 0.95 * smoothstep(690.0, 752.0, s) * (1.0 - smoothstep(972.0, 1022.0, s)) * smoothstep(w - 5.0, w + 1.0, u))
	return Vector2(ice, minf(powder, 1.0 - ice))


func rock(s: float, u: float) -> float:
	var side := signf(u)
	var d := absf(u) - key_at(width_keys, s)
	if d < 0.4:
		return 0.0
	var steep := absf(flank(s, d + 1.2, side) - flank(s, maxf(d - 1.2, 0.0), side)) / 2.4
	return smoothstep(0.62, 1.0, steep + 0.10 * rough(s * 2.1 + d)) * smoothstep(0.2, 1.2, d)


func tree_density(_s: float, _u: float) -> float:
	return 0.0


func decorate(view: CourseView) -> void:
	Scenery.arrow_sign(view, 690.0, 21.5, 0.7)
