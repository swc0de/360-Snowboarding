class_name PlayerInput
extends RefCounted
## Turns devices into RiderControls. A stick is used as it is; keys are ramped,
## so a tap is a gentle carve and a hold is a full one.

const CARVE := 0.74     ## Where a held key settles: the strongest clean carve.

var digital := true
var prefix := ""        ## "p2_" for the second player's actions.
var pad := -1           ## The controller in use, or -1 for keys.
var controls := RiderControls.new()


func _init(action_prefix := "") -> void:
	prefix = action_prefix


func note_event(e: InputEvent) -> void:
	for a: String in Bindings.RIDING:
		if e.is_action(prefix + a) and not (e is InputEventJoypadMotion and absf(e.axis_value) < 0.4):
			pad = -1 if e is InputEventKey else e.device
			break
	if e is InputEventKey or e is InputEventJoypadButton:
		if e.is_action(prefix + "steer_left") or e.is_action(prefix + "steer_right"):
			digital = true
	elif e is InputEventJoypadMotion and absf(e.axis_value) > 0.2 and (e.is_action(prefix + "steer_left") or e.is_action(prefix + "steer_right")):
		digital = false


func read(dt: float) -> RiderControls:
	var raw := Input.get_axis(prefix + "steer_left", prefix + "steer_right")
	if digital:
		var want := raw * (1.0 if Input.is_action_pressed(prefix + "dig") else CARVE)
		var rate := 3.4 if absf(want) > absf(controls.steer) and want * controls.steer >= 0.0 else 7.5
		controls.steer = move_toward(controls.steer, want, rate * dt)
	else:
		# Slightly softened centre for fine line choices.
		controls.steer = signf(raw) * pow(absf(raw), 1.25)
		if Input.is_action_pressed(prefix + "dig") and absf(raw) > 0.3:
			controls.steer = signf(raw)
	controls.lean = Input.get_axis(prefix + "lean_back", prefix + "lean_forward")
	controls.tuck = Input.get_action_strength(prefix + "tuck") > 0.35
	controls.brake = Input.get_action_strength(prefix + "brake") > 0.35
	controls.charge = Input.is_action_pressed(prefix + "jump")
	controls.spin = Input.is_action_pressed(prefix + "dig")
	controls.grab = Grabs.REAR if Input.is_action_pressed(prefix + "grab_rear") else (Grabs.FRONT if Input.is_action_pressed(prefix + "grab_front") else 0)
	return controls
