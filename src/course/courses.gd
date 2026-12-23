class_name Courses
extends RefCounted
## Every course by name. The first is the default.

const NAMES: Array[String] = ["emberwood", "proving"]

static var current := NAMES[0]
static var chosen := false      ## True once the command line has been read.


static func _new(name: String) -> CourseDef:
	return ProvingGround.new() as CourseDef if name == "proving" else Emberwood.new() as CourseDef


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
