class_name RiderControls
extends RefCounted
## One tick of rider intent. Filled in by a player, an AI, a ghost or a test.

var steer := 0.0     ## -1 left to 1 right. Past about 0.75 the edge digs in.
var lean := 0.0      ## -1 back (nose up) to 1 forward (nose down). Used in the air.
var tuck := false    ## Low stance without charging a jump.
var charge := false  ## Hold to crouch and load, release to jump.
var brake := false
var spin := false    ## In the air, turns steering into rotation. While charging, winds it up.
var grab := 0        ## Grabs.REAR or Grabs.FRONT hand reaching for the board, 0 for neither.


func clear() -> void:
	steer = 0.0
	lean = 0.0
	tuck = false
	charge = false
	brake = false
	spin = false
	grab = 0
