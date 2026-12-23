class_name PlayerInput
extends RefCounted
## Turns devices into RiderControls. A stick is used as it is; keys are ramped,
## so a tap is a gentle carve and a hold is a full one.

const CARVE := 0.74     ## Where a held key settles: the strongest clean carve.

var digital := true
var controls := RiderControls.new()


func note_event(e: InputEvent) -> void:
	if e is InputEventKey or e is InputEventJoypadButton:
		if e.is_action("steer_left") or e.is_action("steer_right"):
			digital = true
	elif e is InputEventJoypadMotion and e.axis == JOY_AXIS_LEFT_X and absf(e.axis_value) > 0.2:
		digital = false


func read(dt: float) -> RiderControls:
	var raw := Input.get_axis("steer_left", "steer_right")
	if digital:
		var want := raw * (1.0 if Input.is_action_pressed("dig") else CARVE)
		var rate := 3.4 if absf(want) > absf(controls.steer) and want * controls.steer >= 0.0 else 7.5
		controls.steer = move_toward(controls.steer, want, rate * dt)
	else:
		# Slightly softened centre for fine line choices.
		controls.steer = signf(raw) * pow(absf(raw), 1.25)
		if Input.is_action_pressed("dig") and absf(raw) > 0.3:
			controls.steer = signf(raw)
	controls.lean = Input.get_axis("lean_back", "lean_forward")
	controls.tuck = Input.get_action_strength("tuck") > 0.35
	controls.brake = Input.get_action_strength("brake") > 0.35
	controls.charge = Input.is_action_pressed("jump")
	controls.spin = Input.is_action_pressed("dig")
	controls.grab = Grabs.REAR if Input.is_action_pressed("grab_rear") else (Grabs.FRONT if Input.is_action_pressed("grab_front") else 0)
	return controls
