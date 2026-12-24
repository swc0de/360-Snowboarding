extends SceneTree
## Every sound the game asks for exists, every piece of music has its loop, and
## each is credited.
## godot --headless --path . --script res://tests/sounds.gd

var _bad := 0


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool, more: Variant = "") -> void:
	print("  %s  %s %s" % ["ok  " if ok else "FAIL", what, "" if ok else str(more)])
	_bad += 0 if ok else 1


func _run() -> void:
	await process_frame
	var ride := RiderAudio.new()
	var hut := HutAudio.new()
	root.add_child(ride)
	root.add_child(hut)
	for set: Dictionary in [ride._loops, ride._shots, hut._shots]:
		for key: String in set:
			var s: AudioStream = (set[key] as AudioStreamPlayer).stream
			var fine := s != null
			if s is AudioStreamRandomizer:
				fine = s.streams_count > 1
				for i in s.streams_count:
					fine = fine and s.get_stream(i) is AudioStreamOggVorbis
			_check(key, fine and (s is AudioStreamRandomizer or s.get_length() > 0.1), s)
	var credits := FileAccess.get_file_as_string("res://art/CREDITS.md")
	for name: String in ["hut"] + Courses.NAMES:
		var piece: String = Music.PIECES.get(name, name)
		var s: AudioStreamOggVorbis = load("res://art/music/%s.ogg" % piece)
		_check("music for " + name, s.get_length() - float(Music.STARTS[piece]) > 40.0, s.get_length())
	for line: Array in Sheet.TUNES:
		_check("credit for " + line[1], credits.to_upper().contains(line[1]) and credits.to_upper().contains(line[2]))
	quit(1 if _bad else 0)
