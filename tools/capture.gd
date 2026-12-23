extends Node
## Dev only. Saves window pictures at chosen moments of the demo ride.
## godot --path . --fixed-fps 30 res://tools/capture.tscn -- --demo out=/dir t=3,8,20
## Extra: from=S:KMH:U starts there, steer=X holds the stick, keys=charge,tuck,brake holds buttons,
## trick=DEGREES:GRAB lets the demo rider do one on every jump, air starts 5 m up, spin and grab=NAME do tricks,
## paused and f1 open those panels, crash starts with a fall, clean hides the HUD, view=SIDE,UP,BACK,FOV sets a fixed camera around the rider.

var _times: Array[float] = []
var _out := "user://"
var _t := 0.0
var _main: Node
var _from := PackedStringArray()
var _view := PackedStringArray()
var _clean := false


func _ready() -> void:
	process_priority = 100  # after the game has placed its camera
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("t="):
			for v in a.substr(2).split(","):
				_times.append(v.to_float())
		elif a.begins_with("from="):
			_from = a.substr(5).split(":")
		elif a.begins_with("view="):
			_view = a.substr(5).split(",")
		elif a == "clean":
			_clean = true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("course="):
			Courses.current = a.substr(7)
	_main = (load("res://src/core/main.tscn") as PackedScene).instantiate()
	add_child(_main)
	_main._hud_screen.visible = not _clean
	for a in OS.get_cmdline_user_args():
		if a.begins_with("steer=") or a.begins_with("keys=") or a == "crash" or a.begins_with("grab=") or a == "spin":
			if not _main.pilot is Held:
				_main.pilot = Held.new()
			if a.begins_with("steer="):
				_main.pilot.steer = a.substr(6).to_float()
			elif a.begins_with("keys="):
				_main.pilot.keys = a.substr(5).split(",")
			elif a.begins_with("grab="):
				_main.pilot.grab = a.substr(5)
			elif a == "spin":
				_main.pilot.spin = true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("trick="):
			_main.pilot.trick_spin = a.substr(6).get_slice(":", 0).to_int()
			_main.pilot.trick_grab = a.get_slice(":", 1)
	if not _from.is_empty():
		_main._phase = 1
		_main._hud.hint_age = 99.0
		_main._hud.title_age = 99.0
		_main._splits.assign(_main.field.course.splits)  # none left to announce
		_main.race.running = true
		for i in range(1, _main.race.entries.size()):   # rivals close by
			var o: RiderPhysics = _main.race.entries[i].rider
			o.locked = false
			o.place(_from[0].to_float() + [7.0, 13.0, 3.5][(i - 1) % 3], (_from[2].to_float() if _from.size() > 2 else 0.0) + [-2.2, 1.5, 2.6][(i - 1) % 3], _from[1].to_float() / 3.6)
		_main.rider.locked = false
		_main.rider.place(_from[0].to_float(), _from[2].to_float() if _from.size() > 2 else 0.0, _from[1].to_float() / 3.6)
		_main._store()
		_main._camera.snap(_main.rider, _main.rider.pos)
	if "air" in OS.get_cmdline_user_args():
		_main.rider.pos.y += 5.0
		_main.rider._take_off()
		_main._store()
	for kind: String in RiderPhysics.Fall.keys():
		if "fall=" + kind in OS.get_cmdline_user_args():
			_main.rider._crash(9.0, RiderPhysics.Fall[kind])
	if "paused" in OS.get_cmdline_user_args():
		_main._set_paused(true)
	if "f1" in OS.get_cmdline_user_args():
		_main._hud.show_telemetry = true
	if "crash" in OS.get_cmdline_user_args():
		_main.rider._crash(9.0)


## Keeps the stick and buttons where the command line put them.
class Held extends Pilot:
	var steer := 0.0
	var keys := PackedStringArray()
	var grab := ""
	var spin := false

	func drive(_r: RiderPhysics, c: RiderControls) -> void:
		c.clear()
		c.steer = steer
		c.charge = "charge" in keys
		c.tuck = "tuck" in keys
		c.brake = "brake" in keys
		c.spin = spin
		if grab != "":
			c.grab = Grabs.LIST[grab].hand
			c.lean = Grabs.LIST[grab].lean


func _process(dt: float) -> void:
	_t += dt
	if _times.is_empty():
		get_tree().quit()
		return
	if _t >= _times[0]:
		var at: float = _times.pop_front()
		if not _view.is_empty():
			var m: Node3D = _main._model
			var cam: Camera3D = _main._camera
			var up := m.global_position + Vector3.UP * 0.85
			cam.fov = _view[3].to_float()
			cam.look_at_from_position(m.to_global(Vector3(_view[0].to_float(), _view[1].to_float(), _view[2].to_float())), up)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/f_%05.2f.png" % [_out, at])
		print("saved ", at, "  s=", roundi(_main.rider.progress.x), " v=", roundi(_main.rider.speed * 3.6))
