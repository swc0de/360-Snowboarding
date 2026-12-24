class_name Settings
extends RefCounted
## What the options screen changes. Saved in the same file as the bindings and
## the last session.

const PATH := "user://settings.cfg"
const PICTURES: Array[String] = ["240 LINES", "520 LINES", "HD"]

static var music := 7            ## 0 to 10.
static var sound := 8
static var picture := 1          ## Index into PICTURES.
static var fullscreen := false
static var rumble := true
static var _read := false


## Reads the file once per launch. Safe to call from anywhere.
static func read() -> void:
	if _read:
		return
	_read = true
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	music = clampi(cfg.get_value("audio", "music", music), 0, 10)
	sound = clampi(cfg.get_value("audio", "sound", sound), 0, 10)
	picture = clampi(cfg.get_value("video", "picture", 0 if cfg.get_value("video", "low_res", false) else picture), 0, PICTURES.size() - 1)
	fullscreen = cfg.get_value("video", "fullscreen", fullscreen)
	rumble = cfg.get_value("input", "rumble", rumble)
	for name: String in ["Music", "Sound"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, name)
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	apply()


static func apply() -> void:
	for q: Array in [["Music", music], ["Sound", sound]]:
		var bus := AudioServer.get_bus_index(q[0])
		AudioServer.set_bus_mute(bus, q[1] == 0)
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(pow(q[1] / 10.0, 2.0), 0.0001)))
	var win: Window = (Engine.get_main_loop() as SceneTree).root
	if fullscreen != (win.mode == Window.MODE_FULLSCREEN):
		win.mode = Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED


static func save() -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value("audio", "music", music)
	cfg.set_value("audio", "sound", sound)
	cfg.set_value("video", "picture", picture)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.set_value("input", "rumble", rumble)
	cfg.save(PATH)


## How many lines to draw the world at, for a picture this tall on the screen.
static func lines(tall: float) -> int:
	return [240, 520, clampi(roundi(tall), 520, 1080)][picture]
