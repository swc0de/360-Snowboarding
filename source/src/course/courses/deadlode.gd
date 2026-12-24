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
## The houses of the street: middle, width, and side (-1 left, 1 right).
const HOUSES: Array[Vector3] = [
	Vector3(1224, 13, -1), Vector3(1241, 9, -1), Vector3(1257, 11, -1), Vector3(1282, 12, -1), Vector3(1298, 9, -1), Vector3(1319, 10, -1),
	Vector3(1345, 13, -1), Vector3(1362, 9, -1), Vector3(1386, 12, -1), Vector3(1408, 9, -1), Vector3(1427, 11, -1), Vector3(1456, 12, -1), Vector3(1474, 9, -1),
	Vector3(1231, 11, 1), Vector3(1248, 9, 1), Vector3(1268, 13, 1), Vector3(1290, 9, 1), Vector3(1309, 12, 1), Vector3(1336, 10, 1),
	Vector3(1353, 9, 1), Vector3(1375, 13, 1), Vector3(1398, 10, 1), Vector3(1419, 9, 1), Vector3(1441, 13, 1), Vector3(1463, 10, 1), Vector3(1484, 9, 1),
]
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
	paints = ["barnwood", "tin", "signs", "quarry"]
	look = {
		rock = "quarry",
		rock_scale = Vector2(0.16, 0.16),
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
		fog_far = 430.0,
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
	# The hill the mine was driven into.
	if side < 0.0 and s < 76.0:
		h += 9.5 * smoothstep(13.5, 25.0, d) * (1.0 - smoothstep(40.0, 76.0, s))
	# Low ground inside the long bend, for the trestle to cross.
	if side > 0.0 and s > 690.0 and s < 1022.0:
		var low := smoothstep(690.0, 752.0, s) * (1.0 - smoothstep(972.0, 1022.0, s))
		h = lerpf(h, 0.4 * smoothstep(2.0, 12.0, d) + 0.55 * maxf(d - 54.0, 0.0), low)
	# The mill stands in a cut of its own; the street and the yard on made ground.
	if s <= 1040.0:
		return h
	var made := smoothstep(1040.0, 1070.0, s) * (1.0 - smoothstep(1880.0, 1940.0, s))
	h = lerpf(h, 0.35 * smoothstep(1.5, 5.0, d) + 0.50 * maxf(d - lerpf(20.0, 30.0, smoothstep(1500.0, 1600.0, s)), 0.0), made)
	return h


func shape(s: float, u: float) -> float:
	if s < 1376.0:
		return 0.0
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
	var ice := 0.0
	var powder := 0.0
	if s > 330.0 and s < 606.0:
		ice = 0.9 * zone(s, 330, 606) * smoothstep(0.5, 4.0, u + 2.5 * sin(s * 0.05)) * (1.0 - smoothstep(w, w + 3.0, u))
		powder = 0.8 * zone(s, 330, 606) * smoothstep(w - 5.0, w - 1.5, -u)
	# Wind packs the street hard; between the houses it lies deep.
	if s > 1206.0 and s < 1506.0:
		powder = 0.9 * zone(s, 1206, 1506) * smoothstep(w - 1.5, w + 1.5, absf(u))
	if u > 0.0 and s > 690.0 and s < 1022.0 and not on_trail(s, u):
		powder = maxf(powder, 0.95 * smoothstep(690.0, 752.0, s) * (1.0 - smoothstep(972.0, 1022.0, s)) * smoothstep(w - 5.0, w + 1.0, u))
	return Vector2(ice, minf(powder, 1.0 - ice))


func rock(s: float, u: float) -> float:
	var side := signf(u)
	var d := absf(u) - key_at(width_keys, s)
	if d < 0.4:
		return 0.0
	var steep := absf(flank(s, d + 1.2, side) - flank(s, maxf(d - 1.2, 0.0), side)) / 2.4
	return smoothstep(0.62, 1.0, steep + 0.10 * rough(s * 2.1 + d)) * smoothstep(0.2, 1.2, d)


## Pit props took the woods. A few firs were too far up to be worth the haul.
func tree_density(s: float, u: float) -> float:
	if s < 90.0 or absf(u) < 48.0 or pit(s) > 0.0:
		return 0.0
	return 0.17


## The big things, for the long shadows of a low sun: the mill, headframe and town.
func casters() -> Array[Vector3]:
	var out: Array[Vector3] = [Vector3(66, 31, 22), Vector3(CONVEYOR_S, 33, 15), Vector3(CONVEYOR_S, -33, 12), Vector3(1700, -34, 9)]
	# Each house of the street, along its front, and the dimness inside the mill.
	for h in HOUSES:
		var x := h.x - h.y * 0.5
		while x <= h.x + h.y * 0.5:
			out.append(Vector3(x, (key_at(width_keys, x) + 8.0) * h.z, 12.0))
			x += 2.4
	var s := MILL.x + 1.0
	while s < MILL.y:
		for u: float in [-17.5, -14.0, -10.5, -7.0, -3.5, 0.0, 3.5, 7.0, 10.5, 14.0, 17.5]:
			out.append(Vector3(s, u, 1.5))
		s += 3.0
	return out


## Sun through the gaps in the mill's right-hand wall, lying in bars on the snow.
func glow(s: float, u: float) -> float:
	if s < MILL.x + 3.0 or s > MILL.y - 2.0 or absf(u) > 19.0:
		return 0.0
	var bar := fposmod(s - 0.35 * u, 6.7) / 6.7
	var lit := smoothstep(0.30, 0.42, bar) * (1.0 - smoothstep(0.58, 0.70, bar))
	return 0.62 * lit * (0.55 + 0.45 * sin(floorf((s - 0.35 * u) / 6.7) * 2.4))


func decorate(view: CourseView) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 1866
	# The mine.
	Mine.portal(view, 30.0, -27.0, 1.05, 11)
	Mine.headframe(view, 66.0, 31.0, 0.35, 12)
	Mine.siding(view, 66.0, -24.5, 0.25, 3, 3)
	Mine.boiler(view, 104.0, 28.0, 0.9, 4)
	Mine.ore(view, 96.0, -29.0, 2.4, 5)
	Mine.ore(view, 128.0, -33.0, 3.2, 6)
	Mine.ruin(view, 150.0, 33.0, -0.4, 7)
	Mine.ruin(view, 214.0, -33.0, 0.5, 8)
	Mine.siding(view, 224.0, 28.0, -0.3, 2, 9)
	Mine.telegraph(view, 92.0, 250.0, 1.0, 4.6, 30)
	Mine.conveyor(view, CONVEYOR_S)
	Mine.ore(view, 296.0, 31.0, 3.4, 13)
	Mine.ore(view, 290.0, -30.0, 2.8, 14)
	# The quarry: work left where it stood, on every bench.
	for q: Array in [[344, -21.5, 0.2], [430, 21.6, -0.2], [524, -21.8, 0.1], [586, 21.8, -0.3]]:
		Mine.blocks(view, q[0], q[1], q[2], int(q[0]))
	Mine.derrick(view, 392.0, -33.0, 0.4, 15)
	Mine.derrick(view, 496.0, 33.0, PI - 0.4, 16)
	Mine.powder_house(view, 470.0, -23.5, 0.9, 17)
	Mine.boiler(view, 556.0, -23.5, 0.35, 18)
	Mine.siding(view, 384.0, 22.8, 0.1, 2, 19)
	for q: Array in [[368, -22.5, 1.7], [408, -23.5, 2.2], [452, 23.2, 2.0], [548, 23.0, 2.3], [604, -24.5, 2.6]]:
		Mine.ore(view, q[0], q[1], q[2], int(q[0]))
	# The ore line, and what stands about inside the long bend.
	Mine.trestle(view, trails[0] as Cutoff, 746.0, 950.0, GAP)
	Mine.siding(view, 716.0, 31.0, 0.5, 2, 21)
	Mine.ruin(view, 676.0, -27.0, 0.6, 22)
	Mine.ruin(view, 822.0, -26.5, -0.3, 23)
	Mine.ruin(view, 930.0, -28.0, 0.4, 24)
	Mine.ore(view, 760.0, -26.0, 2.6, 25)
	Mine.ore(view, 884.0, -27.0, 3.0, 26)
	Mine.water_tower(view, 712.0, -29.0, 1.0, 27)
	Mine.boiler(view, 1000.0, 27.0, 0.7, 28)
	Mine.telegraph(view, 660.0, 1040.0, -1.0, 5.0, 40)
	Mine.ore(view, 986.0, -28.0, 2.4, 29)
	Mine.ore(view, 1030.0, 26.0, 2.8, 31)
	# The mill.
	Mine.mill(view, MILL.x, MILL.y)
	# The street.
	var signs := [Mine.Sign.HOTEL, Mine.Sign.ASSAY, Mine.Sign.STORE, Mine.Sign.SALOON, -1, Mine.Sign.BANK]
	for i in HOUSES.size():
		var h := HOUSES[i]
		var grand := h.y > 11.5
		var sign: int = signs[(i * 5 + (2 if h.z > 0.0 else 0)) % 6]
		if grand:
			sign = Mine.Sign.SALOON if i % 2 else Mine.Sign.HOTEL
		Mine.store(view, h.x, h.z, h.y, dice.randf_range(7.4, 8.6) if grand else dice.randf_range(5.4, 6.9), sign, i % 3 == 0, 60 + i * 7)
	Mine.telegraph(view, 1206.0, 1500.0, -1.0, 3.6, 50)
	for q: Array in [[1250, 43, 0.3], [1330, -44, -0.5], [1420, 45, 0.7], [1520, -46, 0.4], [1528, 45, -0.4]]:
		Mine.ruin(view, q[0], q[1], q[2], int(q[0]))
	# The yard.
	Mine.engine(view, 1672.0, 30.5, 0.16, 61)
	Mine.boxcar(view, 1646.0, 34.0, 0.2, 62)
	Mine.boxcar(view, 1752.0, -36.5, -0.12, 63)
	Mine.boxcar(view, 1738.0, -36.0, -0.14, 64)
	Mine.water_tower(view, 1700.0, -34.0, 1.0, 65)
	Mine.boiler(view, 1584.0, -44.0, 0.5, 66)
	Mine.siding(view, 1606.0, 30.0, 0.1, 3, 67)
	Mine.ore(view, 1622.0, -43.0, 3.2, 68)
	Mine.ore(view, 1566.0, 31.0, 2.6, 69)
	Mine.ruin(view, 1812.0, 36.0, 0.3, 71)
	Mine.telegraph(view, 1560.0, 1800.0, -1.0, 5.4, 70)
	# Waste tipped from the mine, and what is left of the woods it was propped with.
	for q: Array in [[158, -43, 6.0], [196, 47, 7.5], [640, -46, 7.0], [702, -52, 8.5], [770, -47, 6.4], [858, -50, 8.0], [936, -46, 6.6], [806, 58, 6.5], [1010, -44, 6.0], [1560, 50, 6.0], [1660, -52, 7.0], [1770, 54, 7.5]]:
		Mine.ore(view, q[0], q[1], q[2], int(q[0]) + 5)
	var s := 88.0
	while s < 1880.0:
		for side: float in [-1.0, 1.0]:
			if s > 300.0 and s < 640.0 or s > 1056.0 and s < 1186.0 or side > 0.0 and s > 700.0 and s < 1030.0:
				continue
			var out := dice.randf_range(24.0, 32.0) if s > 1200.0 and s < 1510.0 else dice.randf_range(9.0, 34.0)
			var turn := dice.randf() * TAU
			if s < 1190.0 or s > 1510.0:      # nobody would see them behind the shops
				Forest.stump(view, s, (key_at(width_keys, s) + out) * side, turn, int(s))
		s += dice.randf_range(16.0, 30.0)
	Scenery.arrow_sign(view, 690.0, 21.5, 0.7)
	Scenery.crowd(view, 1716.0, 1800.0, 1)
	Scenery.crowd(view, 1770.0, 1800.0, -1)
	Scenery.crowd(view, 34.0, 56.0, 1)
