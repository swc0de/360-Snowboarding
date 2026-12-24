class_name Courses
extends RefCounted
## Every course by name.

const NAMES: Array[String] = ["emberwood", "lanternfall", "glassthroat", "kilowatt", "whiteroom", "blackvent", "deadlode", "wreckwater", "scrapyard", "proving"]
const RACES: Array[String] = ["emberwood", "lanternfall", "glassthroat", "kilowatt", "whiteroom", "blackvent", "deadlode", "wreckwater"]


static func _new(name: String) -> CourseDef:
	match name:
		"lanternfall": return Lanternfall.new()
		"glassthroat": return Glassthroat.new()
		"kilowatt": return Kilowatt.new()
		"whiteroom": return WhiteRoom.new()
		"blackvent": return Blackvent.new()
		"deadlode": return Deadlode.new()
		"wreckwater": return Wreckwater.new()
		"scrapyard": return Scrapyard.new()
		"proving": return ProvingGround.new()
	return Emberwood.new()


## Title and subtitle, without building anything.
static func titles(name: String) -> Array[String]:
	var c := _new(name)
	return [c.title, c.subtitle]


static func make(name: String) -> CourseDef:
	var c := _new(name)
	c.bake()
	return c
