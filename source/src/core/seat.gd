class_name Seat
extends RefCounted
## One human player's share of the game: controls, camera, picture, HUD, sound
## and trick score. Split-screen is simply two of these on the same hill.

const SPLIT_HUD := 136      ## HUD height of half a screen.

var index := 0
var entry: Race.Entry
var rider: RiderPhysics
var view: RiderView
var input: PlayerInput
var world := SubViewport.new()
var hud := Hud.new()
var hud_view := SubViewport.new()
var screen := TextureRect.new()
var hud_screen := TextureRect.new()
var camera := ChaseCamera.new()
var audio := RiderAudio.new()
var score: TrickScore
var done := false           ## This player's run is over.
var done_for := 0.0
var _snow: Snowfall
var _glare := SunGlare.new()
var _mat: ShaderMaterial
var _held := false          # A grab is on, so its sound has played.


func _init(i: int, e: Race.Entry, players: int) -> void:
	index = i
	entry = e
	rider = e.rider
	input = PlayerInput.new("" if i == 0 else "p2_")
	hud.compact = players > 1
	audio.share = 1.0 if players == 1 else 0.7


## Everything that has to live in the tree. All seats look into `space`.
func build(parent: Node, space: World3D, race: Race, views: Array[RiderView]) -> void:
	var course := rider.field.course
	view = views[index]
	world.world_3d = space
	world.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	world.positional_shadow_atlas_size = 0
	parent.add_child(world)
	# Each camera sees its own flakes, which streak with its own speed.
	var mine := 1 << (10 + index)
	_snow = Snowfall.new(int(420 * course.look.get("flakes", 1.0)))
	_snow.layers = mine
	_snow.set_wind(course.look.get("wind", Vector3(0.8, -1.7, 0.4)))
	_snow.set_size(course.look.get("flake_size", 1.0))
	_snow.set_ash(course.look.get("ash", 0.0))
	world.add_child(_snow)
	camera.cull_mask = 1 | mine
	camera.field = rider.field
	camera.wide = 0.74 if hud.compact else 1.0
	world.add_child(camera)
	camera.make_current()
	_glare.camera = camera
	_glare.field = rider.field
	_glare.strength = course.look.get("glare", 0.0)
	world.add_child(_glare)

	_mat = Materials.shader("screen")
	screen.texture = world.get_texture()
	screen.material = _mat
	hud_view.transparent_bg = true
	hud_view.disable_3d = true
	hud_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	parent.add_child(hud_view)
	hud_view.add_child(hud)
	hud_screen.texture = hud_view.get_texture()
	hud_screen.material = Materials.shader("hud")
	for r: TextureRect in [screen, hud_screen]:
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_SCALE
		parent.add_child(r)

	score = TrickScore.new(rider)    # listens before _on_landed, so tricks are named first
	score.scored.connect(_on_scored)
	hud.rider = rider
	hud.race = race
	hud.me = entry
	hud.views = views
	hud.camera = camera
	hud.controls = input.controls
	hud.score = score
	parent.add_child(audio)
	rider.landed.connect(_on_landed)
	rider.crashed.connect(_on_crashed)
	rider.jumped.connect(func(power: float) -> void: audio.play("jump", 0.35 + 0.5 * power))
	rider.bumped.connect(func(hit: float) -> void:
		audio.play("bump", clampf(hit / 8.0, 0.2, 1.0))
		camera.kick(hit))


## The world is drawn at `tall` lines over the whole window and scaled up. The
## lowest setting is a true 320 x 240.
func layout(area: Rect2, share: float, tall_world: int) -> void:
	var low_res := tall_world <= 240
	var lines := int(tall_world * share)
	var aspect := area.size.x / area.size.y
	world.size = Vector2i(roundi(lines * aspect), lines)
	_mat.set_shader_parameter("dither", 1.0 if low_res else 0.0)
	_mat.set_shader_parameter("soft", 0.55 if low_res else 1.0)
	var tall := SPLIT_HUD if hud.compact else 240
	hud_view.size = Vector2i(roundi(tall * SegFont.GRID * aspect), roundi(tall * SegFont.GRID))
	hud.scale = Vector2.ONE * SegFont.GRID
	hud.size = Vector2(hud_view.size) / SegFont.GRID
	for r: TextureRect in [screen, hud_screen]:
		r.position = area.position
		r.size = area.size


func reset() -> void:
	done = false
	done_for = 0.0
	score.reset()
	hud.restart()
	camera.snap(rider, rider.pos)


## After the rider has been moved by hand.
func snap() -> void:
	view.reset()
	camera.snap(rider, rider.pos)


func draw(dt: float, views: Array[RiderView], race: Race) -> void:
	camera.follow(rider, view.at, dt)
	var near := INF
	var who: RiderPhysics = null
	for i in views.size():
		if i != index:
			var d := views[i].at.distance_to(view.at)
			if d < near:
				near = d
				who = race.entries[i].rider
	audio.update_rival(who, near, dt)
	audio.update(rider, dt)
	_snow.set_view_velocity(rider.vel)
	_glare.update(dt)
	if rider.grab_reach >= 1.0 and not _held:
		audio.play("grab", 0.6)
	_held = rider.grab_reach >= 1.0


func _shake_pad(weak: float, strong: float, time: float) -> void:
	if input.pad >= 0 and Settings.rumble:
		Input.start_joy_vibration(input.pad, weak, strong, time)


func _on_landed(q: RiderPhysics.Landing, impact: float) -> void:
	if impact > 2.5:
		audio.play("land", clampf(impact / 13.0, 0.15, 1.0), 1.15 - impact * 0.02)
		camera.kick(impact)
	if TrickScore.name_of(rider) != "":
		pass   # _on_scored calls it out
	elif q == RiderPhysics.Landing.CLEAN and rider.airtime_last > 0.55:
		hud.shout("CLEAN", Hud.ICE)
	elif q == RiderPhysics.Landing.SKETCHY:
		hud.shout("SKETCHY", Hud.HOT)
	if q != RiderPhysics.Landing.NONE:
		_shake_pad(0.2, clampf(impact / 14.0, 0.1, 1.0), 0.18)


func _on_scored(name: String, points: int, note: String) -> void:
	var clean := note.ends_with("CLEAN")
	hud.shout(name, Hud.SUN if clean else Hud.HOT, "%s  +%d" % [note, points])
	if clean:
		audio.play("cheer", clampf(0.25 + points / 3000.0, 0.25, 0.8))


func _on_crashed(impact: float) -> void:
	audio.play("crash", 1.0)
	camera.kick(maxf(impact, 9.0))
	var call: String = {
		RiderPhysics.Fall.WALL: "WIPEOUT", RiderPhysics.Fall.EDGE: "CAUGHT AN EDGE",
		RiderPhysics.Fall.NOSE: "OVER THE NOSE", RiderPhysics.Fall.TAIL: "SLAMMED"}[rider.fall]
	hud.shout("KNOCKED OUT" if rider.knocked_out else call, Hud.RED, "TAP %s TO GET UP" % Bindings.name_of(input.prefix + "jump", input.pad >= 0))
	_shake_pad(0.7, 1.0, 0.45)
