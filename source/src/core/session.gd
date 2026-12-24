class_name Session
extends RefCounted
## What the players chose on the setup screen. Kept while scenes change, and
## saved as the next session's starting point.

enum Mode { RACE, TIME, TRICKS, GATES, TRAINING, VERSUS, CHAMPIONSHIP }

const PATH := "user://settings.cfg"
const MODES: Array[Dictionary] = [
	{name = "RACE", key = "race", note = "BEAT THREE RIVALS TO THE LINE"},
	{name = "TIME ATTACK", key = "time", note = "THREE RIVALS FLAT OUT, AND YOUR OWN GHOST"},
	{name = "TRICK ATTACK", key = "tricks", note = "90 SECONDS, HIGHEST SCORE OF FOUR"},
	{name = "GATE CHALLENGE", key = "gates", note = "FOUR RIDERS, EVERY GATE, TWO SECONDS A MISS"},
	{name = "TRAINING", key = "training", note = "LEARN EVERY MOVE, ONE AT A TIME"},
	{name = "VERSUS", key = "versus", note = "TWO PLAYERS, SPLIT SCREEN"},
	{name = "CHAMPIONSHIP", key = "championship", note = "ALL FIVE RACES, POINTS FOR EVERY PLACE"},
]

static var mode := Mode.RACE
static var course := "emberwood"
static var riders: Array[int] = [0, 2]
static var boards: Array[int] = [0, 0]
static var duo := false              ## Championship: two players rather than one.
static var alone := false            ## No rivals in any mode. For tests and tools.
static var tour: Tour                ## The championship being ridden, between its races.


static func players() -> int:
	return 2 if mode == Mode.VERSUS or mode == Mode.CHAMPIONSHIP and duo else 1


## How many of the others ride along: enough to make four.
static func rivals() -> int:
	return 0 if alone or mode == Mode.TRAINING else 4 - players()


## Courses that make sense for a mode.
static func courses_for(m: Mode) -> Array[String]:
	match m:
		Mode.TRAINING:
			var slope: Array[String] = ["proving"]
			return slope
		Mode.RACE, Mode.GATES, Mode.VERSUS, Mode.CHAMPIONSHIP: return Courses.RACES
		Mode.TRICKS:
			var park: Array[String] = ["scrapyard"]
			park.append_array(Courses.RACES)
			return park
	return Courses.NAMES


## Makes sure the course and the mode go together.
static func settle() -> void:
	var fine := courses_for(mode)
	if not course in fine:
		course = fine[0]


static func read_saved() -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	mode = clampi(cfg.get_value("session", "mode", mode), 0, MODES.size() - 1) as Mode
	course = cfg.get_value("session", "course", course)
	duo = cfg.get_value("session", "duo", duo)
	for i in 2:
		riders[i] = clampi(cfg.get_value("session", "rider%d" % i, riders[i]), 0, Roster.LIST.size() - 1)
		boards[i] = clampi(cfg.get_value("session", "board%d" % i, boards[i]), 0, Boards.LIST.size() - 1)
	settle()


static func save() -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value("session", "mode", mode)
	cfg.set_value("session", "course", course)
	cfg.set_value("session", "duo", duo)
	for i in 2:
		cfg.set_value("session", "rider%d" % i, riders[i])
		cfg.set_value("session", "board%d" % i, boards[i])
	cfg.save(PATH)


## course=, mode=, players=, rider= and board= on the command line. True if any was there.
static func read_args() -> bool:
	var found := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("course=") and a.substr(7) in Courses.NAMES:
			course = a.substr(7)
			found = true
		elif a.begins_with("mode="):
			for i in MODES.size():
				if MODES[i].key == a.substr(5):
					mode = i as Mode
					found = true
		elif a.begins_with("players="):
			duo = a.substr(8) == "2"
		elif a.begins_with("rider="):
			riders[0] = clampi(a.substr(6).to_int(), 0, Roster.LIST.size() - 1)
		elif a.begins_with("board="):
			boards[0] = clampi(a.substr(6).to_int(), 0, Boards.LIST.size() - 1)
	return found
