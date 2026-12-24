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
const BEAM := 12.5                        ## Half the width of the ship's deck.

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
		Vector2(1230, 16), Vector2(1400, 15), Vector2(1560, 15), Vector2(1636, 17), Vector2(1750, 11), Vector2(1820, 3), Vector2(1960, 0),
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
		PackedVector2Array([Vector2(790, 7), Vector2(896, 5.0), Vector2(1096, 5.0), Vector2(1176, 7)]),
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
	hoardings = false
	boulders = false
	lodge = false
	pole_gap = 11.0
	pole_colors = [Color(1.0, 0.36, 0.10), Color(0.95, 0.90, 0.30)]
	look = {
		sun_dir = Vector3(-0.72, 0.40, -0.56),
		sun_color = Color(0.30, 0.40, 0.46),
		shade_color = Color(0.17, 0.31, 0.42),
		fog_color = Color(0.09, 0.19, 0.27),
		sky_low = Color(0.10, 0.27, 0.34),
		sky_mid = Color(0.04, 0.13, 0.22),
		sky_high = Color(0.02, 0.05, 0.12),
		ridge_far = Color(0.12, 0.24, 0.32),
		ridge_near = Color(0.04, 0.09, 0.14),
		ridge_light = Color(0.36, 0.52, 0.58),
		mist = Color(0.13, 0.27, 0.34),
		glow_light = Color(1.40, 0.92, 0.50),
		glow_flicker = 0.0,
		fill = Color(0.80, 0.92, 1.0),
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


## 1 on the after half's deck, 0 off it.
func deck(s: float, u: float) -> float:
	if s < SHIP.x - 60.0 or s > SHIP.y + 40.0 or u > 0.0 or u < -80.0:
		return 0.0
	var q := aboard(to_world_xz(s, u))
	return smoothstep(-hull_long - 1.0, -hull_long + 3.0, q.x) * (1.0 - smoothstep(hull_long - 0.5, hull_long + 2.5, q.x)) * (1.0 - smoothstep(BEAM - 0.5, BEAM + 2.0, absf(q.y)))


static func rough(x: float) -> float:
	return Blackvent.rough(x)


## How far the open ice lies below the piste here.
func to_sea(s: float) -> float:
	return height_at(s) - base_height[-1]


func flank(s: float, d: float, side: float) -> float:
	var h := super.flank(s, d, side)
	# Cliff tops: a lip of drifted snow, and then nothing but air and the ice below.
	var open := smoothstep(HEADLAND.x, HEADLAND.x + 60.0, s) * (1.0 - smoothstep(HEADLAND.y - 30.0, HEADLAND.y + 40.0, s))
	if side > 0.0:
		open *= 1.0 - 0.85 * zone(s, 330, 440)
	var lip := 13.0 + 3.0 * rough(s * 0.42 + side * 6.0)
	var fall := 1.1 * smoothstep(1.0, 7.0, d) - 1.25 * maxf(d - lip, 0.0)
	h = lerpf(h, fall, open)
	# The village stands on a shelf.
	var shelf := smoothstep(VILLAGE.x - 40.0, VILLAGE.x + 10.0, s) * (1.0 - smoothstep(VILLAGE.y - 10.0, VILLAGE.y + 40.0, s))
	h = lerpf(h, 0.3 * smoothstep(2.0, 9.0, d) + 0.42 * maxf(d - 26.0, 0.0), shelf)
	# Low ground for the ship to lie on, inside the bend.
	if side < 0.0:
		var low := smoothstep(826.0, 890.0, s) * (1.0 - smoothstep(1150.0, 1210.0, s))
		h = lerpf(h, 0.4 * smoothstep(2.0, 12.0, d) + 0.5 * maxf(d - 58.0, 0.0), low)
	else:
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
	var h := 0.0
	var w := key_at(width_keys, s)
	var mid := 1.0 - smoothstep(w - 1.0, w + 7.0, absf(u))
	if s > 640.0 and s < 742.0:       # drifts between the houses
		h += sin((s - 640.0) * TAU / 34.0) * 0.55 * zone(s, 640, 742) * mid
	if s > 1420.0 and s < 1540.0:     # and where the wind drops what it carried
		h += sin((s - 1420.0) * TAU / 30.0) * 0.55 * zone(s, 1420, 1540) * mid
	if s > 1606.0 and s < 1682.0:
		h += 1.2 * smoothstep(1606.0, 1620.0, s) * (1.0 - smoothstep(1628.0, 1678.0, s)) * mid
	var on := deck(s, u)
	if on > 0.0:
		h += on * (key_at(trails[0].lift, clampf(s, SHIP.x, SHIP.y - 8.0)) - flank(s, maxf(-u - w, 0.0), -1.0))
	return h


func snow(s: float, u: float) -> Vector2:
	var w := key_at(width_keys, s)
	# Wind has polished the headlands. It comes over the left-hand cliff first, so
	# the lee of the right-hand lip keeps a strip of good snow.
	var ice := 0.9 * zone(s, 214, 476) * smoothstep(5.0, 1.5, u + 3.5 * sin(s * 0.045)) * smoothstep(-w - 3.0, -w + 1.0, u)
	# Black ice again where the sea has come up through the cracks near the end.
	ice = maxf(ice, 0.75 * zone(s, 1690, 1776) * (1.0 - smoothstep(3.0, 5.5, absf(u - 9.0))))
	var powder := 0.0
	if u < 0.0 and not on_trail(s, u) and deck(s, u) < 0.5:       # drifted deep along the ship
		powder = 0.95 * smoothstep(826.0, 890.0, s) * (1.0 - smoothstep(1150.0, 1210.0, s)) * smoothstep(w - 5.0, w + 1.0, -u)
	powder = maxf(powder, 0.85 * zone(s, 1414, 1546) * smoothstep(w - 7.0, w - 3.0, absf(u)))
	powder = maxf(powder, 0.8 * zone(s, 546, 772) * smoothstep(w - 1.5, w + 1.5, absf(u)))
	return Vector2(ice, minf(powder, 1.0 - ice))


func rock(s: float, u: float) -> float:
	var side := signf(u)
	var d := absf(u) - key_at(width_keys, s)
	if d < 0.4 or deck(s, u) > 0.0:
		return 0.0
	var steep := absf(flank(s, d + 1.2, side) - flank(s, maxf(d - 1.2, 0.0), side)) / 2.4
	return smoothstep(0.62, 1.0, steep + 0.14 * rough(s * 2.1 + d)) * smoothstep(0.2, 1.2, d)


func decorate(view: CourseView) -> void:
	Scenery.arrow_sign(view, 830.0, -21.5, -0.7)
