class_name Roster
extends RefCounted
## The four riders: outfit, build, handling and how each one races when the
## computer rides them.
##
## stats: multipliers on RiderTuning (speed, turn, jump, balance).
## pace: how hard they push, 0 to 1. nerve: how well that holds under pressure.
## carve: metres they swing each side of their line. slips: mistakes a minute.
## board: the one they race on. show: chance of a trick on a jump. gamble: chance of taking a shortcut.

const LIST: Array[Dictionary] = [
	{    # blue, black and red
		name = "JONAS", full = "JONAS VARGA", tag = Color(0.25, 0.48, 1.0), build = Vector3.ONE,
		stats = [1.0, 1.0, 1.0, 1.0], look = RiderModel.DEFAULT_LOOK,
		head = "beanie", board = 0, pace = 0.50, nerve = 0.7, carve = 2.2, slips = 4.5, show = 0.5, gamble = 0.5,
	},
	{    # dark green, black and orange
		name = "BRICK", full = "TOBIAS BRICKLEY", tag = Color(0.15, 0.80, 0.38), build = Vector3(1.14, 1.04, 1.12),
		stats = [1.05, 0.92, 0.93, 1.18],
		look = {
			cut = "zigzag", jacket = Color(0.04, 0.21, 0.12), panel = Color(0.07, 0.07, 0.09), trim = Color(0.92, 0.38, 0.05),
			sleeves = [Color(0.07, 0.07, 0.09), Color(0.07, 0.07, 0.09)], cuff = Color(0.04, 0.21, 0.12),
			pants = Color(0.04, 0.21, 0.12), pants_panel = Color(0.07, 0.07, 0.09), stripe = Color(0.92, 0.38, 0.05), number = 44,
			glove = Color(0.07, 0.07, 0.09), boot = Color(0.07, 0.07, 0.09), boot_trim = Color(0.92, 0.38, 0.05),
			skin = Color(0.86, 0.60, 0.48), hat = Color(0.92, 0.38, 0.05), hat_trim = Color(0.07, 0.07, 0.09), hair = Color(0.24, 0.13, 0.08),
			beard = 1.0, tache = 0.9, goggles = Color(0.20, 0.55, 0.50),
		},
		head = "helmet", board = 5, pace = 0.52, nerve = 0.9, carve = 1.3, slips = 3.6, show = 0.15, gamble = 0.15,
	},
	{    # orange, black and blue
		name = "MIKA", full = "MIKA SORREL", tag = Color(1.0, 0.78, 0.18), build = Vector3(0.95, 0.96, 0.95),
		stats = [0.97, 1.10, 1.10, 0.92],
		look = {
			cut = "quarters", jacket = Color(0.92, 0.38, 0.05), panel = Color(0.07, 0.07, 0.09), trim = Color(0.06, 0.20, 0.62),
			sleeves = [Color(0.92, 0.38, 0.05), Color(0.07, 0.07, 0.09)], cuff = Color(0.06, 0.20, 0.62),
			pants = Color(0.07, 0.07, 0.09), pants_panel = Color(0.92, 0.38, 0.05), stripe = Color(0.06, 0.20, 0.62), number = 18,
			glove = Color(0.06, 0.20, 0.62), boot = Color(0.92, 0.38, 0.05), boot_trim = Color(0.07, 0.07, 0.09),
			skin = Color(0.94, 0.74, 0.62), hat = Color(0.06, 0.20, 0.62), hat_trim = Color(0.92, 0.38, 0.05), hair = Color(0.74, 0.55, 0.28),
			beard = 0.0, tache = 0.0, goggles = Color(0.80, 0.30, 0.10),
		},
		head = "bobble", board = 2, pace = 0.55, nerve = 0.45, carve = 3.4, slips = 6.0, show = 0.8, gamble = 0.75,
	},
	{    # red, blue and black
		name = "GRANT", full = "GRANT HALLORAN", tag = Color(1.0, 0.25, 0.18), build = Vector3(0.99, 1.03, 0.99),
		stats = [1.0, 1.0, 0.97, 1.10],
		look = {
			cut = "bands", jacket = Color(0.80, 0.09, 0.08), panel = Color(0.07, 0.07, 0.09), trim = Color(0.06, 0.20, 0.62),
			sleeves = [Color(0.80, 0.09, 0.08), Color(0.80, 0.09, 0.08)], cuff = Color(0.06, 0.20, 0.62),
			pants = Color(0.06, 0.20, 0.62), pants_panel = Color(0.80, 0.09, 0.08), stripe = Color(0.07, 0.07, 0.09), number = 3,
			glove = Color(0.07, 0.07, 0.09), boot = Color(0.07, 0.07, 0.09), boot_trim = Color(0.80, 0.09, 0.08),
			skin = Color(0.91, 0.66, 0.54), hat = Color(0.80, 0.09, 0.08), hat_trim = Color(0.06, 0.20, 0.62), hair = Color(0.46, 0.19, 0.08),
			beard = 0.25, tache = 1.0, goggles = Color(0.25, 0.45, 0.75),
		},
		head = "band", board = 1, pace = 0.53, nerve = 0.8, carve = 1.9, slips = 3.2, show = 0.35, gamble = 0.45,
	},
]


static func tuning(who: Dictionary) -> RiderTuning:
	var t := RiderTuning.new()
	t.stat_speed = who.stats[0]
	t.stat_turn = who.stats[1]
	t.stat_jump = who.stats[2]
	t.stat_balance = who.stats[3]
	if who.has("ride"):
		Boards.fit(who.ride, t)
	return t


## A rider ready to go out: the profile, the chosen board and its colours.
static func kitted(rider: int, board := -1) -> Dictionary:
	var who := LIST[rider].duplicate()
	who.ride = Boards.LIST[board if board >= 0 else who.board]
	who.look = (who.look as Dictionary).duplicate()
	who.look.merge({deck = who.ride.deck, deck_accent = who.ride.accent, base = who.ride.base,
		shape = who.ride.shape, art = who.ride.art, head = who.head}, true)
	return who


## Everyone except the riders the players have picked, on their own boards.
static func rivals(picked: Array[int], count := 3) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in LIST.size():
		if not i in picked and out.size() < count:
			out.append(kitted(i))
	return out
