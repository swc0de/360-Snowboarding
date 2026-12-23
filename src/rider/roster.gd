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
	{
		name = "JUNO", full = "JUNO VARGA", tag = Color(0.25, 0.48, 1.0), build = Vector3.ONE,
		stats = [1.0, 1.0, 1.0, 1.0], look = RiderModel.DEFAULT_LOOK,
		head = "beanie", board = 0, pace = 0.50, nerve = 0.7, carve = 2.2, slips = 4.5, show = 0.5, gamble = 0.5,
	},
	{
		name = "BRICK", full = "TOBIAS OKAFOR", tag = Color(1.0, 0.80, 0.10), build = Vector3(1.16, 1.04, 1.12),
		stats = [1.05, 0.92, 0.93, 1.18],
		look = {
			jacket = Color(0.92, 0.66, 0.06), sleeve = Color(0.13, 0.14, 0.17), stripe = Color(0.90, 0.90, 0.86),
			pants = Color(0.16, 0.24, 0.20), glove = Color(0.10, 0.10, 0.12), boot = Color(0.26, 0.22, 0.20),
			skin = Color(0.40, 0.25, 0.18), hat = Color(0.80, 0.52, 0.05), hair = Color(0.08, 0.06, 0.06),
			goggles = Color(0.20, 0.55, 0.50), deck = Color(0.86, 0.60, 0.06), deck_accent = Color(0.10, 0.10, 0.12),
			base = Color(0.90, 0.66, 0.10),
		},
		head = "helmet", board = 5, pace = 0.52, nerve = 0.9, carve = 1.3, slips = 3.6, show = 0.15, gamble = 0.15,
	},
	{
		name = "MIKA", full = "MIKA SORREL", tag = Color(1.0, 0.35, 0.75), build = Vector3(0.93, 0.95, 0.94),
		stats = [0.97, 1.10, 1.10, 0.92],
		look = {
			jacket = Color(0.80, 0.12, 0.48), sleeve = Color(0.60, 0.80, 0.16), stripe = Color(0.95, 0.92, 0.86),
			pants = Color(0.30, 0.20, 0.42), glove = Color(0.60, 0.80, 0.16), boot = Color(0.86, 0.84, 0.82),
			skin = Color(0.92, 0.72, 0.58), hat = Color(0.58, 0.78, 0.14), hair = Color(0.16, 0.10, 0.10),
			goggles = Color(0.75, 0.25, 0.60), deck = Color(0.52, 0.74, 0.12), deck_accent = Color(0.80, 0.12, 0.48),
			base = Color(0.80, 0.12, 0.48),
		},
		head = "bobble", board = 2, pace = 0.55, nerve = 0.45, carve = 3.4, slips = 6.0, show = 0.8, gamble = 0.75,
	},
	{
		name = "INES", full = "INES HALLORAN", tag = Color(1.0, 0.25, 0.18), build = Vector3(0.97, 1.02, 0.97),
		stats = [1.0, 1.0, 0.97, 1.10],
		look = {
			jacket = Color(0.76, 0.09, 0.09), sleeve = Color(0.92, 0.91, 0.88), stripe = Color(0.96, 0.95, 0.92),
			pants = Color(0.78, 0.77, 0.74), glove = Color(0.60, 0.08, 0.08), boot = Color(0.16, 0.16, 0.18),
			skin = Color(0.78, 0.54, 0.40), hat = Color(0.92, 0.91, 0.88), hair = Color(0.42, 0.16, 0.08),
			goggles = Color(0.25, 0.45, 0.75), deck = Color(0.90, 0.89, 0.86), deck_accent = Color(0.76, 0.09, 0.09),
			base = Color(0.76, 0.09, 0.09),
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
