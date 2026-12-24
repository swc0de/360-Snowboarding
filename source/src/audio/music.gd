class_name Music
extends Node
## Plays the soundtrack. Lives on the root, so a piece carries on while scenes
## change, and one piece fades into the next.

const FADE := 0.8             ## Seconds to change piece.
const LEVEL := -3.0
## The practice slope borrows the park's tune.
const PIECES := {"proving": "scrapyard"}
## Seconds of introduction: a piece repeats from here. Printed by tools/cut_music.py.
const STARTS := {hut = 9.5674, emberwood = 18.2257, lanternfall = 32.7395, glassthroat = 1.6783, kilowatt = 3.4106, whiteroom = 7.1959, blackvent = 11.5378, deadlode = 11.4039, wreckwater = 5.6981, scrapyard = 18.2181}

static var _me: Music
static var _want := ""
static var _duck := 1.0       ## 1 at full, lower under a pause or the results.

var _decks: Array[AudioStreamPlayer] = []
var _names: Array[String] = ["", ""]
var _gain: Array[float] = [0.0, 0.0]
var _on := 0
var _low := 1.0
var _sting := AudioStreamPlayer.new()


static func _here() -> Music:
	if not is_instance_valid(_me):
		_me = Music.new()
		_me.name = "Music"
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_me)
	return _me


## "hut", or the name of a course. Nothing happens if it is already playing.
static func play(name: String) -> void:
	_want = PIECES.get(name, name)
	_duck = 1.0
	_here()


static func duck(level: float) -> void:
	_duck = level


## The few notes at the end of a run.
static func sting(win: bool) -> void:
	var m := _here()
	_duck = 0.35
	m._low = 0.0
	m._sting.stream = load("res://art/music/%s.ogg" % ("win" if win else "place"))
	if m.is_inside_tree():
		m._sting.play()


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var p := AudioStreamPlayer.new()
		_decks.append(p)
		add_child(p)
	add_child(_sting)
	for p: AudioStreamPlayer in [_decks[0], _decks[1], _sting]:
		p.bus = &"Music"
		p.volume_db = LEVEL


func _process(dt: float) -> void:
	if _want != _names[_on]:
		_on = 1 - _on
		if _names[_on] != _want:
			_names[_on] = _want
			var s: AudioStreamOggVorbis = load("res://art/music/%s.ogg" % _want)
			s.loop = true
			s.loop_offset = STARTS[_want]
			_decks[_on].stream = s
			_gain[_on] = 0.0
		_decks[_on].play()
	# Comes back slowly after a sting, quickly after a pause.
	_low = move_toward(_low, 0.0 if _sting.playing else _duck, dt * (0.6 if _duck < 0.4 else 2.5))
	for i in 2:
		_gain[i] = move_toward(_gain[i], 1.0 if i == _on else 0.0, dt / FADE)
		_decks[i].volume_db = LEVEL + linear_to_db(maxf(sqrt(_gain[i]) * _low, 0.0001))
		if i != _on and _gain[i] <= 0.0 and _decks[i].playing:
			_decks[i].stop()
