class_name Grabs
extends RefCounted
## The grab list. A hand button picks the hand, the stick picks the grab.
##
## reach: seconds to get hold of the board. Harder grabs are further away.
## Pose, in rider space: at = hand on the board (x to the toes, y up, z towards
## the front foot), lift = board pulled up, back = board pulled behind,
## tip = board tilted on edge, bend/side/twist = upper body.

const REAR := 1
const FRONT := 2

const LIST := {
	"INDY": {hand = REAR, lean = 0, points = 100, reach = 0.20, at = Vector3(0.15, 0.05, -0.02), lift = 0.10, back = 0.0, tip = 0.15, bend = 1.05, side = 0.0, twist = 0.1},
	"TAIL": {hand = REAR, lean = -1, points = 180, reach = 0.30, at = Vector3(0.02, 0.13, -0.74), lift = 0.12, back = 0.0, tip = 0.0, bend = 0.75, side = -0.75, twist = -0.2},
	"CRAIL": {hand = REAR, lean = 1, points = 260, reach = 0.38, at = Vector3(0.14, 0.05, 0.48), lift = 0.12, back = 0.05, tip = 0.20, bend = 1.15, side = 0.45, twist = 0.9},
	"MELON": {hand = FRONT, lean = 0, points = 110, reach = 0.20, at = Vector3(-0.15, 0.05, 0.05), lift = 0.14, back = -0.02, tip = -0.20, bend = 0.85, side = 0.1, twist = -0.1},
	"NOSE": {hand = FRONT, lean = 1, points = 180, reach = 0.30, at = Vector3(0.02, 0.13, 0.74), lift = 0.12, back = 0.0, tip = 0.0, bend = 0.75, side = 0.75, twist = 0.1},
	"METHOD": {hand = FRONT, lean = -1, points = 280, reach = 0.40, at = Vector3(-0.14, 0.06, 0.16), lift = 0.30, back = 0.24, tip = -0.95, bend = 0.10, side = 0.25, twist = -0.5},
}


static func pick(hand: int, lean: float) -> String:
	var want := 0 if absf(lean) < 0.4 else int(signf(lean))
	for id: String in LIST:
		if LIST[id].hand == hand and LIST[id].lean == want:
			return id
	return ""
