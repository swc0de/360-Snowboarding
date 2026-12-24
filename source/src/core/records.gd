class_name Records
extends RefCounted
## Best results per mode and course, and the ghost of the best run on each course.

const PATH := "user://records.cfg"
const TOUR := "championship"      ## Holds "points" and "titles" rather than courses.


## 0 when there is no record yet.
static func best(mode: String, course: String) -> float:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	return cfg.get_value(mode, course, 0.0)


## Keeps the result if it beats the old one. Times want to be low, scores high.
static func submit(mode: String, course: String, value: float, high := false) -> bool:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	var old: float = cfg.get_value(mode, course, 0.0)
	if value <= 0.0 or (old > 0.0 and (value <= old if high else value >= old)):
		return false
	cfg.set_value(mode, course, value)
	cfg.save(PATH)
	return true


## One more of something.
static func count(mode: String, what: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value(mode, what, cfg.get_value(mode, what, 0) + 1)
	cfg.save(PATH)


## Forgets every result and every ghost.
static func erase() -> void:
	DirAccess.remove_absolute(PATH)
	for course: String in Courses.NAMES:
		if FileAccess.file_exists(ghost_path(course)):
			DirAccess.remove_absolute(ghost_path(course))


static func ghost_path(course: String) -> String:
	return "user://ghost_%s.dat" % course


static func save_ghost(course: String, run: Dictionary) -> void:
	var f := FileAccess.open_compressed(ghost_path(course), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f:
		f.store_var(run)


## An empty dictionary when there is none, or when it cannot be read.
static func load_ghost(course: String) -> Dictionary:
	if not FileAccess.file_exists(ghost_path(course)):
		return {}
	var f := FileAccess.open_compressed(ghost_path(course), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return {}
	var run: Variant = f.get_var()
	if not run is Dictionary or run.get("version", 0) != Ghost.VERSION or not run.get("data") is PackedFloat32Array:
		return {}
	return run
