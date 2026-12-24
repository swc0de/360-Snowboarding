class_name Sounds
extends RefCounted
## The recorded sound effects in art/sound. Where they come from is in
## art/CREDITS.md. A sound with several takes, such as land_1 and land_2, plays
## a different one each time.

const FOLDER := "res://art/sound/"
const TAKES := 8

static var _made := {}


## One take, or a shuffled set of them.
static func shot(name: String) -> AudioStream:
	if _made.has(name):
		return _made[name]
	var out: AudioStream
	if ResourceLoader.exists(FOLDER + name + ".ogg"):
		out = load(FOLDER + name + ".ogg")
	else:
		var set_of := AudioStreamRandomizer.new()
		set_of.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
		for i in range(1, TAKES + 1):
			if ResourceLoader.exists("%s%s_%d.ogg" % [FOLDER, name, i]):
				set_of.add_stream(-1, load("%s%s_%d.ogg" % [FOLDER, name, i]))
		if set_of.streams_count == 0:
			push_error("No sound called " + name)
		out = set_of
	_made[name] = out
	return out


static func loop(name: String) -> AudioStream:
	var s: AudioStreamOggVorbis = shot(name)
	s.loop = true
	return s
