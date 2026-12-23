class_name Boards
extends RefCounted
## Six boards. Each one is better at something and pays for it somewhere else.
##
## tune: multipliers on RiderTuning fields. bars: what the player is shown, 1 to 5,
## for speed, edge, air, powder and ice. shape: length, width, and how far the
## tail is drawn in.

const BARS: Array[String] = ["SPEED", "EDGE", "AIR", "POWDER", "ICE"]

const LIST: Array[Dictionary] = [
	{
		name = "NOMAD", note = "GOES ANYWHERE", bars = [3, 3, 3, 3, 3], shape = Vector3(1.0, 1.0, 1.0), art = "flash",
		deck = Color(0.10, 0.10, 0.13), accent = Color(0.93, 0.40, 0.07), base = Color(0.07, 0.07, 0.09), tune = {},
	},
	{
		name = "ARROW", note = "LONG, FAST, HATES TO SPIN", bars = [5, 4, 1, 2, 3], shape = Vector3(1.10, 0.90, 0.80), art = "chevron",
		deck = Color(0.84, 0.85, 0.86), accent = Color(0.78, 0.08, 0.10), base = Color(0.78, 0.08, 0.10),
		tune = {stat_speed = 1.06, carve_acc = 1.06, stat_jump = 0.88, air_yaw = 0.82, air_yaw_wound = 0.82, powder_drag = 1.25},
	},
	{
		name = "HOPPER", note = "SHORT AND SPRINGY", bars = [2, 3, 5, 3, 2], shape = Vector3(0.90, 1.02, 1.0), art = "blocks",
		deck = Color(0.96, 0.78, 0.10), accent = Color(0.10, 0.46, 0.44), base = Color(0.10, 0.46, 0.44),
		tune = {stat_speed = 0.95, stat_jump = 1.14, air_yaw = 1.16, air_yaw_wound = 1.12, crash_yaw_deg = 1.08, grip_ice = 0.88},
	},
	{
		name = "DRIFTER", note = "FLOATS OVER DEEP SNOW", bars = [3, 2, 3, 5, 1], shape = Vector3(1.04, 1.16, 0.62), art = "waves",
		deck = Color(0.12, 0.34, 0.50), accent = Color(0.80, 0.88, 0.86), base = Color(0.80, 0.88, 0.86),
		tune = {powder_drag = 0.35, powder_drag_v = 0.40, grip_powder = 1.20, edge_rate_powder = 1.35, edge_rate = 0.90, carve_acc = 0.95, grip_ice = 0.80},
	},
	{
		name = "RAZOR", note = "BITES INTO ICE", bars = [3, 5, 2, 1, 5], shape = Vector3(1.05, 0.84, 0.92), art = "shards",
		deck = Color(0.16, 0.14, 0.22), accent = Color(0.42, 0.86, 0.92), base = Color(0.42, 0.86, 0.92),
		tune = {stat_speed = 0.985, grip_ice = 1.60, edge_rate = 1.12, powder_drag = 1.60, powder_drag_v = 1.35, stat_jump = 0.95, stat_balance = 0.94},
	},
	{
		name = "ANVIL", note = "HEAVY, HARD TO KNOCK DOWN", bars = [4, 2, 2, 3, 3], shape = Vector3(1.0, 1.12, 1.04), art = "bars",
		deck = Color(0.24, 0.26, 0.20), accent = Color(0.86, 0.60, 0.06), base = Color(0.86, 0.60, 0.06),
		tune = {stat_balance = 1.22, stat_speed = 1.035, edge_rate = 0.84, stat_turn = 0.95, stat_jump = 0.92, air_yaw = 0.92},
	},
]


static func fit(board: Dictionary, t: RiderTuning) -> void:
	for key: String in board.tune:
		t.set(key, t.get(key) * board.tune[key])
