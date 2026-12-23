class_name Courses
extends RefCounted
## Every course by name. The first is the default.

const NAMES: Array[String] = ["emberwood", "lanternfall", "glassthroat", "kilowatt", "whiteroom", "scrapyard", "proving"]
const RACES: Array[String] = ["emberwood", "lanternfall", "glassthroat", "kilowatt", "whiteroom"]

static var current := NAMES[0]
static var chosen := false      ## True once the command line has been read.


static func _new(name: String) -> CourseDef:
	match name:
		"lanternfall": return Lanternfall.new()
		"glassthroat": return Glassthroat.new()
		"kilowatt": return Kilowatt.new()
		"whiteroom": return WhiteRoom.new()
		"scrapyard": return Scrapyard.new()
		"proving": return ProvingGround.new()
	return Emberwood.new()


static func next(name: String) -> String:
	return NAMES[(NAMES.find(name) + 1) % NAMES.size()]


## Title and subtitle, without building anything.
static func titles(name: String) -> Array[String]:
	var c := _new(name)
	return [c.title, c.subtitle]


static func make(name: String) -> CourseDef:
	var c := _new(name)
	c.bake()
	return c
