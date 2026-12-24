class_name Wreckwater
extends CourseDef
## Course 8. A coast in the long night. From the radar station on the cliffs, down
## the bare headlands and through a fishing village, between the two halves of a
## ship the ice broke, and out onto the sea.

const HEADLAND := Vector2(70, 500)        ## Bare cliff tops, the sea on both hands.
const VILLAGE := Vector2(536, 780)
const SHIP := Vector2(932, 1092)          ## Where the shortcut runs along the after half's deck.
const GAP_S := 1168.0                     ## Where the piste goes between the halves.
const SHORE := 1250.0                     ## Below here the ground runs down to the ice.
const BEAM := 11.5                        ## Half the width of the ship's deck.

const FORE := 63.5                        ## Metres of ice between the halves, and how far the fore half has swung.
const FORE_TURN := -0.22
## The village: where each house stands, on the left if it is under 0, and how far off the piste.
const HOUSES: Array[Vector2] = [
	Vector2(-556, 9), Vector2(-590, 8), Vector2(-608, 14), Vector2(-642, 8), Vector2(-664, 10), Vector2(-706, 8), Vector2(-726, 14), Vector2(-764, 9),
	Vector2(544, 9), Vector2(566, 13), Vector2(586, 8), Vector2(616, 9), Vector2(654, 12), Vector2(690, 8), Vector2(708, 13), Vector2(734, 8), Vector2(772, 10),
]

var hull_at := Vector2.ZERO               ## The middle of the deck, on the map,
var hull_way := Vector2.RIGHT             ## which way it points, torn end first,
var hull_long := 0.0                      ## and how far it reaches either way from there.


func _init() -> void:
	title = "WRECKWATER"
	subtitle = "FROZEN COAST  AURORA"
	seed_value = 74
	par = 84.0
	control = trace(Vector2(0, 30), [
		Vector2(200, 10), Vector2(160, -44), Vector2(150, 58), Vector2(120, -54), Vector2(120, 46), Vector2(50, 0),
		Vector2(350, -98), Vector2(60, 0), Vector2(140, 26), Vector2(150, -22), Vector2(460, 0),
	])
	slope_keys = PackedVector2Array([
		Vector2(0, 5), Vector2(30, 10), Vector2(80, 16), Vector2(300, 14.5), Vector2(500, 15.5), Vector2(780, 14), Vector2(1150, 14.5),
		Vector2(1230, 16), Vector2(1400, 15), Vector2(1560, 15), Vector2(1636, 17), Vector2(1750, 11), Vector2(1802, 3), Vector2(1846, 0.4), Vector2(1960, 0),
	])
	width_keys = PackedVector2Array([
		Vector2(0, 14), Vector2(90, 18), Vector2(290, 17), Vector2(480, 16), Vector2(560, 14), Vector2(740, 14), Vector2(820, 16),
		Vector2(1140, 15), Vector2(1180, 14), Vector2(1260, 16), Vector2(1400, 18), Vector2(1560, 20), Vector2(1780, 21), Vector2(1960, 24),
	])
	drops = [Vector2(286, 1.7), Vector2(420, 1.9)]
	ramps = [
		Ramp.new(172, 4.0, 9.0, 8.0, 1.8),
		Ramp.new(508, -2.0, 10.0, 9.0, 2.1),
		Ramp.new(1240, 3.0, 10.0, 10.0, 2.2),
		Ramp.new(1366, -5.0, 10.0, 8.0, 2.3),
		Ramp.new(1592, -8.0, 12.0, 9.0, 2.7), Ramp.new(1592, 8.0, 14.0, 9.0, 3.6),
	]
	# Up the drift and along the deck, inside the long left-hander, and off the end.
	var line := Cutoff.new(Vector2(790, -7), Vector2(1176, -2), Vector2(0.38, 0.38),
		PackedVector2Array([Vector2(790, 7), Vector2(896, 5.0), Vector2(930, 5.0), Vector2(944, 1.6), Vector2(1040, 1.6), Vector2(1054, 5.0), Vector2(1090, 5.0), Vector2(1176, 7)]),
		PackedVector2Array([Vector2(790, 0), Vector2(878, 0.5), Vector2(932, 5.0), Vector2(1040, 4.6), Vector2(1084, 4.6), Vector2(1092, 5.0), Vector2(1097, 0.5), Vector2(1176, 0)]))
	line.drift = 5.5
	line.powder = 0.0
	line.edge = 3.4
	trails = [line]
	start_s = 24.0
	finish_s = 1784.0
	splits = [770.0, 1290.0]
	clear = [Vector2(1100, 1230)]
	forest_rows = 0
	beyond = -2.0
	hoardings = false
	boulders = false
	lodge = false
	pole_gap = 11.0
	pole_colors = [Color(2.7, 0.86, 0.22), Color(2.2, 2.1, 0.62)]      # reflecting, as they must at night
	paints = ["barnwood", "tin", "hull", "icefall"]
	look = {
		rock = "skerry",
		rock_scale = Vector2(0.10, 0.10),
		sun_dir = Vector3(-0.72, 0.40, -0.56),
		sun_color = Color(0.40, 0.49, 0.54),
		shade_color = Color(0.14, 0.26, 0.38),
		fog_color = Color(0.09, 0.19, 0.27),
		sky_low = Color(0.08, 0.22, 0.32),
		sky_mid = Color(0.04, 0.13, 0.22),
		sky_high = Color(0.02, 0.05, 0.12),
		ridge_far = Color(0.12, 0.24, 0.32),
		ridge_near = Color(0.04, 0.09, 0.14),
		ridge_light = Color(0.36, 0.52, 0.58),
		mist = Color(0.13, 0.27, 0.34),
		glow_light = Color(1.40, 0.92, 0.50),
		glow_flicker = 0.0,
		fill = Color(0.80, 0.92, 1.0),
		aurora = 1.35,
		sea = Color(0.13, 0.25, 0.32),
		coast = true,
		stars = 1.0,
		sun_disc = 0.22,
		flakes = 0.35,
		wind = Vector3(3.4, -1.2, 1.4),
		fog_near = 120.0,
		fog_far = 460.0,
	}


func bake() -> void:
	super()
	var trail := trails[0] as Cutoff
	trail.lay(self)
	# The hull is straight and the trail on it is not: fit one along the other.
	var pts := PackedVector2Array()
	var s := SHIP.x
	while s <= SHIP.y + 0.1:
		pts.append(to_world_xz(s, trail.bed_at(s)))
		s += 4.0
	hull_way = (pts[-1] - pts[0]).normalized()
	var side := Vector2(-hull_way.y, hull_way.x)
	var lo := INF
	var hi := -INF
	for p in pts:
		var x := (p - pts[0]).dot(side)
		lo = minf(lo, x)
		hi = maxf(hi, x)
	hull_long = pts[0].distance_to(pts[-1]) * 0.5
	hull_at = (pts[0] + pts[-1]) * 0.5 + side * (lo + hi) * 0.5


## Metres along the hull and across it from the middle of the deck, for a point on the map.
func aboard(p: Vector2) -> Vector2:
	var q := p - hull_at
	return Vector2(q.dot(hull_way), q.dot(Vector2(-hull_way.y, hull_way.x)))


## How far along the hull the deck reaches: she broke on a slant, sooner on the piste side.
func torn_at(across: float) -> float:
	return hull_long - 2.9 * maxf(across, 0.0)


## 1 on the after half's deck, 0 off it.
func deck(s: float, u: float) -> float:
	if s < SHIP.x - 60.0 or s > SHIP.y + 40.0 or u > 0.0 or u < -80.0:
		return 0.0
	var q := aboard(to_world_xz(s, u))
	return smoothstep(-hull_long - 1.4, -hull_long + 0.8, q.x) * (1.0 - smoothstep(torn_at(q.y) - 0.5, torn_at(q.y) + 2.0, q.x)) * (1.0 - smoothstep(BEAM - 0.5, BEAM + 2.0, absf(q.y)))


static func rough(x: float) -> float:
	return Blackvent.rough(x)


## How far the open ice lies below the piste here.
func to_sea(s: float) -> float:
	return height_at(s) - base_height[-1]


func flank(s: float, d: float, side: float) -> float:
	var h := super.flank(s, d, side)
	# Cliff tops: a lip of drifted snow, and then nothing but air and the ice below.
	if s > HEADLAND.x and s < HEADLAND.y + 40.0:
		var open := smoothstep(HEADLAND.x, HEADLAND.x + 60.0, s) * (1.0 - smoothstep(HEADLAND.y - 30.0, HEADLAND.y + 40.0, s))
		if side > 0.0:
			open *= 1.0 - 0.85 * zone(s, 330, 440)
		var lip := 13.0 + 3.0 * rough(s * 0.42 + side * 6.0)
		var fall := 1.1 * smoothstep(1.0, 7.0, d) - 1.25 * maxf(d - lip, 0.0)
		h = lerpf(h, fall, open)
	# The village stands on a shelf.
	if s > VILLAGE.x - 40.0 and s < VILLAGE.y + 40.0:
		var shelf := smoothstep(VILLAGE.x - 40.0, VILLAGE.x + 10.0, s) * (1.0 - smoothstep(VILLAGE.y - 10.0, VILLAGE.y + 40.0, s))
		h = lerpf(h, 0.3 * smoothstep(2.0, 9.0, d) + 0.42 * maxf(d - 26.0, 0.0), shelf)
	# Low ground for the ship to lie on, inside the bend.
	if s <= 730.0:
		return h
	if side < 0.0 and s < 1250.0:
		var low := smoothstep(826.0, 890.0, s) * (1.0 - smoothstep(1150.0, 1210.0, s))
		h = lerpf(h, 0.4 * smoothstep(2.0, 12.0, d) + 0.12 * maxf(d - 58.0, 0.0), low)
		# Both arms of the bend look into the same hollow, so they agree on how deep it is.
		h = lerpf(h, height_at(1010.0) - height_at(s), smoothstep(34.0, 86.0, d) * smoothstep(730.0, 805.0, s) * (1.0 - smoothstep(1180.0, 1250.0, s)))
	elif side > 0.0 and s > 1130.0 and s < 1290.0:
		var room := smoothstep(1130.0, 1160.0, s) * (1.0 - smoothstep(1240.0, 1290.0, s))
		h = lerpf(h, 0.3 * smoothstep(2.0, 12.0, d) + 0.3 * maxf(d - 60.0, 0.0), room)
	# And the shore, running down to the ice and flat along it.
	# The bank outside the bend after the wreck stays, for whoever comes off the deck too fast.
	var from := SHORE if side > 0.0 else SHORE + 190.0
	var shore := smoothstep(from, from + 80.0, s)
	if shore > 0.0:
		var fell := 1.5 * smoothstep(1.5, 8.0, d) - 0.34 * maxf(d - (20.0 if side < 0.0 else 34.0), 0.0)
		h = lerpf(h, maxf(fell, -to_sea(s)), shore)
	return h


func shape(s: float, u: float) -> float:
	if s < 640.0 or s > 1682.0:
		return 0.0
	var h := 0.0
	var w := key_at(width_keys, s)
	var mid := 1.0 - smoothstep(w - 1.0, w + 7.0, absf(u))
	if s > 640.0 and s < 742.0:       # drifts between the houses
		h += sin((s - 640.0) * TAU / 34.0) * 0.55 * zone(s, 640, 742) * mid
	if s > 1420.0 and s < 1540.0:     # and where the wind drops what it carried
		h += sin((s - 1420.0) * TAU / 30.0) * 0.55 * zone(s, 1420, 1540) * mid
	if s > 1606.0 and s < 1682.0:
		h += 1.2 * smoothstep(1606.0, 1620.0, s) * (1.0 - smoothstep(1628.0, 1678.0, s)) * mid
	return h


## The after half's deck is one plane from side to side, whatever the bank under it does.
func surface(s: float, u: float) -> float:
	var h := super(s, u)
	var on := deck(s, u)
	if on > 0.0:
		var bed := (trails[0] as Cutoff).bed_at(s)
		var w := key_at(width_keys, s)
		var level := height_at(s) - clampf(bed, -w - 8.0, w + 8.0) * clampf(curvature_at(s) * 14.0, -0.24, 0.24)
		h = lerpf(h, level + key_at(trails[0].lift, clampf(s, SHIP.x, SHIP.y - 8.0)), on)
	return h


func snow(s: float, u: float) -> Vector2:
	var w := key_at(width_keys, s)
	# Wind has polished the headlands. It comes over the left-hand cliff first, so
	# the lee of the right-hand lip keeps a strip of good snow.
	var ice := 0.0
	if s > 214.0 and s < 476.0:
		ice = 0.9 * zone(s, 214, 476) * smoothstep(5.0, 1.5, u + 3.5 * sin(s * 0.045)) * smoothstep(-w - 3.0, -w + 1.0, u)
	# Black ice again where the sea has come up through the cracks near the end.
	if s > 1690.0 and s < 1776.0:
		ice = maxf(ice, 0.75 * zone(s, 1690, 1776) * (1.0 - smoothstep(3.0, 5.5, absf(u - 9.0))))
	var powder := 0.0
	if u < 0.0 and s > 826.0 and s < 1210.0 and not on_trail(s, u) and deck(s, u) < 0.5:       # drifted deep along the ship
		powder = 0.95 * smoothstep(826.0, 890.0, s) * (1.0 - smoothstep(1150.0, 1210.0, s)) * smoothstep(w - 5.0, w + 1.0, -u)
	if s > 1414.0 and s < 1546.0:
		powder = maxf(powder, 0.85 * zone(s, 1414, 1546) * smoothstep(w - 7.0, w - 3.0, absf(u)))
	if s > 546.0 and s < 772.0:
		powder = maxf(powder, 0.8 * zone(s, 546, 772) * smoothstep(w - 1.5, w + 1.5, absf(u)))
	return Vector2(ice, minf(powder, 1.0 - ice))


func rock(s: float, u: float) -> float:
	var side := signf(u)
	var d := absf(u) - key_at(width_keys, s)
	if d < 0.4 or deck(s, u) > 0.0:
		return 0.0
	var steep := absf(flank(s, d + 1.2, side) - flank(s, maxf(d - 1.2, 0.0), side)) / 2.4
	var bare := smoothstep(0.62, 1.0, steep + 0.14 * rough(s * 2.1 + d)) * smoothstep(0.2, 1.2, d)
	# The wind keeps the ribs of the hillsides clear.
	var rib := sin(s * 0.071 + 2.0 * sin(d * 0.06 + side)) * sin(d * 0.115 + 1.7 * sin(s * 0.043)) + 0.42 * rough(s * 1.3 - d * 0.7)
	return maxf(bare, smoothstep(0.50, 0.86, rib) * smoothstep(15.0, 24.0, d) * (1.0 - smoothstep(1300.0, 1420.0, s)))


## Lamps on posts, in turn on either hand: through the village, and by the harbour.
static func lamps() -> Array[Vector2]:
	var out: Array[Vector2] = []
	var side := 1.0
	for run: Vector3 in [Vector3(552, 780, 30), Vector3(1306, 1490, 36)]:
		var s := run.x
		while s < run.y:
			out.append(Vector2(s, side))
			side = -side
			s += run.z
	return out


var _lamps := lamps()


func glow(s: float, u: float) -> float:
	var g := 0.0
	for l in _lamps:
		if absf(s - l.x) < 30.0:
			var at := (key_at(width_keys, l.x) + (1.8 if l.x < 1000.0 else 7.0)) * l.y
			g += 0.46 * exp(-(pow((s - l.x) / 7.5, 2.0) + pow((u - at) / 8.0, 2.0)))
	# What spills out of the fore half, from whoever has a fire in there.
	g += 0.50 * exp(-(pow((s - 1138.0) / 11.0, 2.0) + pow((u - 22.0) / 9.0, 2.0)))
	return minf(g, 0.8)


## The moon throws the ship's shadow over the ice, and the houses'.
func casters() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var hull := hull_way.rotated(FORE_TURN)
	var from := hull_at + hull_way * (hull_long + FORE)
	for i in 28:
		var p := from + hull * i * 2.2
		var k := to_course(p, nearest_index_global(p))
		out.append(Vector3(k.x, k.y, 13.0))
	for i in 16:
		var p := hull_at + hull_way * (-22.0 + i * 2.6) + Vector2(-hull_way.y, hull_way.x) * -8.0
		var k := to_course(p, nearest_index_global(p))
		out.append(Vector3(k.x, k.y, 9.0))
	for h in HOUSES:
		for d: float in [-2.0, 0.0, 2.0]:
			out.append(Vector3(absf(h.x) + d, (key_at(width_keys, absf(h.x)) + h.y + 3.0) * signf(h.x), 5.5))
	return out


func decorate(view: CourseView) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 1931
	# The cliff tops.
	Coast.radar(view, 44.0, 34.0, -0.8, 1)
	Coast.boxes(view, 30.0, -30.0, 0.5, 2, 21)
	Coast.lighthouse(view, 392.0, 36.0, 2)
	Coast.gear(view, 128.0, 25.0, 3)
	Coast.anchor(view, 470.0, -26.0, 0.5, 4)
	Coast.boats(view, 486.0, 27.0, 0.4, 2, 5)
	Coast.berg(view, 120.0, -150.0, 60.0, 26.0, 81)
	# The village, houses on either hand and what they work with between them.
	var paint: Array[Color] = [Color(1.75, 0.62, 0.52), Color(1.80, 1.30, 0.62), Color(1.85, 1.90, 1.90), Color(0.95, 1.25, 1.45)]
	for i in HOUSES.size():
		var h := HOUSES[i]
		Coast.house(view, absf(h.x), signf(h.x), h.y, 5.2 + 1.4 * (i % 3) * 0.5, 6.4, paint[[0, 2, 0, 1, 0, 3, 1, 2, 0][i % 9]], i % 3 != 2, [-1, Coast.Name.FISK, -1, -1, Coast.Name.ICE][i % 5], 40 + i)
	for l in _lamps:
		Coast.lamp_post(view, l.x, (key_at(width_keys, l.x) + (3.4 if l.x < 1000.0 else 9.0)) * l.y, int(l.x))
	Coast.rack(view, 600.0, 42.0, 0.2, 13.0, 6)
	Coast.rack(view, 690.0, -41.0, -0.2, 13.0, 7)
	Coast.rack(view, 806.0, 31.0, 0.1, 15.6, 8)
	Coast.rack(view, 846.0, 34.0, 0.2, 13.0, 9)
	Coast.boats(view, 574.0, -20.0, 0.3, 2, 10)
	Coast.boats(view, 668.0, 21.0, -0.3, 2, 11)
	Coast.boats(view, 792.0, -30.0, 0.2, 3, 12)
	Coast.gear(view, 624.0, -19.5, 13)
	Coast.gear(view, 716.0, 20.0, 14)
	Coast.gear(view, 742.0, -20.0, 15)
	Coast.jetty(view, 636.0, 32.0, -PI * 0.5, 17.0, false, 16)
	Coast.held(view, 884.0, 30.0, 0.7, 17)
	Coast.anchor(view, 866.0, 27.0, -0.4, 18)
	# The Halvard, and what came out of her.
	Coast.after_half(view, self)
	Coast.fore_half(view, self, FORE, FORE_TURN)
	Coast.boxes(view, 960.0, 28.0, 0.7, 3, 22)
	Coast.boxes(view, 1022.0, 31.0, -0.4, 2, 23)
	Coast.boxes(view, 1096.0, 34.0, 0.9, 2, 24)
	Coast.boxes(view, 1192.0, -32.0, 0.4, 3, 26)
	Coast.boxes(view, 1236.0, -33.0, -0.5, 1, 27)
	Coast.anchor(view, 1216.0, 25.0, 0.8, 19)
	for q: Array in [[930, 30, 0.4, 13.0, 1.5], [990, 28, -0.3, 16.0, 1.9], [1064, 29, 0.3, 14.0, 1.7], [1206, -30, -0.4, 15.0, 1.6], [1256, 27, 0.3, 14.0, 1.8], [1290, -36, -0.2, 16.0, 1.7]]:
		Coast.ridge(view, q[0], q[1], q[2], q[3], q[4], int(q[0]))
	# The harbour, down the right-hand side, with the ice on the left.
	Coast.jetty(view, 1326.0, 28.0, -PI * 0.5, 24.0, true, 31)
	Coast.jetty(view, 1452.0, 30.0, -PI * 0.5, 28.0, true, 32)
	Coast.jetty(view, 1560.0, 34.0, -PI * 0.5, 24.0, true, 33)
	Coast.crane(view, 1396.0, 42.0, PI, 34)
	Coast.crane(view, 1510.0, 47.0, PI + 0.4, 35)
	Coast.boxes(view, 1364.0, 38.0, 0.0, 3, 28)
	Coast.boxes(view, 1424.0, 41.0, 0.1, 3, 30)
	Coast.boxes(view, 1534.0, 45.0, -0.1, 3, 25)
	for q: Array in [[1342, 1.0, 16.0], [1478, 1.0, 16.0], [1586, 1.0, 16.5], [1350, -1.0, 15.0], [1404, -1.0, 17.0], [1440, -1.0, 16.0]]:
		Coast.house(view, q[0], q[1], q[2], 6.4, 6.6, paint[int(q[0]) % 4], int(q[0]) % 3 != 0, -1, int(q[0]))
	for q: Array in [[1318, 30.0, 0], [1372, 28.5, 1], [1416, -31.0, 0], [1466, -31.0, 1]]:
		Coast.buoy(view, q[0], q[1], q[2], int(q[0]))
	for q: Array in [[1330, -28.0], [1400, 31.0], [1462, 33.0], [1580, -34.0]]:
		Coast.gear(view, q[0], q[1], int(q[0]))
	Coast.held(view, 1474.0, 50.0, 0.4, 36)
	Coast.held(view, 1500.0, -40.0, -0.6, 37)
	Coast.held(view, 1650.0, 42.0, 0.3, 38)
	Coast.gear(view, 1434.0, 31.0, 39)
	Coast.gear(view, 1382.0, -30.0, 40)
	Coast.boats(view, 1486.0, -34.0, 0.2, 2, 41)
	Coast.rack(view, 1300.0, 38.0, 0.1, 13.0, 42)
	Coast.anchor(view, 1612.0, 36.0, 0.3, 43)
	for q: Array in [[1546, -31, 0], [1622, -34, 1], [1700, 35, 0], [1744, -38, 1], [1830, 34, 0], [1860, -40, 1]]:
		Coast.buoy(view, q[0], q[1], q[2], int(q[0]))
	for q: Array in [[1520, -42, 9.0, 6.0], [1590, -50, 13.0, 8.0], [1666, -46, 9.0, 5.5], [1700, 56, 12.0, 7.0], [1770, 52, 9.0, 5.0], [1800, -54, 14.0, 9.0], [1880, 46, 13.0, 7.5], [1926, -34, 11.0, 6.0], [1940, 42, 14.0, 8.0],
			[1330, -140, 46.0, 24.0], [1500, -190, 60.0, 28.0], [1660, -130, 38.0, 17.0], [1600, 160, 48.0, 22.0], [1780, 135, 34.0, 15.0], [1900, -165, 52.0, 24.0], [1958, 120, 44.0, 20.0], [1100, 190, 60.0, 30.0]]:
		Coast.berg(view, q[0], q[1], q[2], q[3], int(q[0]))
	var s := 1560.0
	while s < 1940.0:
		for side: float in [-1.0, 1.0]:
			var w := key_at(width_keys, s)
			if dice.randf() < 0.55:
				Coast.ridge(view, s, (w + dice.randf_range(12.0, 24.0)) * side, dice.randf_range(-0.7, 0.7), dice.randf_range(8.0, 17.0), dice.randf_range(0.8, 1.7), int(s))
			elif s > 1660.0:
				Coast.crack(view, s, (w + dice.randf_range(7.0, 26.0)) * side, dice.randf_range(-1.2, 1.2), dice.randf_range(16.0, 30.0), dice.randf_range(0.5, 1.2), int(s))
		s += dice.randf_range(18.0, 30.0)
	Gorge.pressure_ridge(view, 1296.0, 1700.0)
	Scenery.arrow_sign(view, 826.0, -27.0, -0.7)
	Scenery.crowd(view, 1716.0, 1800.0, 1)
	Scenery.crowd(view, 1764.0, 1800.0, -1)
	Scenery.crowd(view, 36.0, 74.0, -1)
