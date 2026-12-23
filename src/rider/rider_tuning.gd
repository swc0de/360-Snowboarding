class_name RiderTuning
extends RefCounted
## Every number that decides how the board feels, in one place.
## Accelerations are m/s^2, angles are radians unless the name says degrees.

# World
var gravity := 13.0          ## A bit over 1 g: jumps feel heavy, not floaty.
var stick := 7.0             ## Knee absorption: extra pull that holds the board over crests.

# Glide
var drag_stand := 0.0031
var drag_low := 0.0019
var glide_packed := 0.040
var glide_ice := 0.014
var glide_powder := 0.060
var powder_drag := 0.95      ## Constant plough force in powder.
var powder_drag_v := 0.030   ## Plough force per m/s.

# Edge
const CARVE_END := 0.75      ## Stick position where carving ends and digging starts.
var carve_acc := 17.0        ## Sideways pull of a full carve.
var carve_v0 := 7.0          ## Softens steering at low speed.
var dig_rate := 1.35         ## Extra nose swing of a full dig.
var align := 2.6             ## How strongly a slipping board swings back into line.
var edge_rate := 4.2         ## Edge changes per second.
var edge_rate_powder := 2.7
var grip_packed := 18.5
var grip_ice := 5.2
var grip_powder := 13.5
var slip_ref := 1.5          ## Slip speed at which grip is mostly used up.
var low_turn := 0.55         ## Turning left when low.
var brake_acc := 10.5

# Jump
var charge_time := 0.65
var jump_min := 2.4
var jump_max := 6.4
var late_pop := 0.12         ## Grace after leaving a lip to still get the jump.

# Air
var air_yaw := 4.2           ## Spin speed while the spin button is held.
var air_yaw_acc := 11.0
var air_steer := 0.42        ## Board angle from plain steering in the air.
var air_straighten := 1.3    ## How fast the board drifts back into line.
var air_pitch := 1.9
var air_assist := 0.22       ## Fraction per second the rider self-levels to the landing.

var air_kick := 1.05          ## Backward rotation picked up from a steep lip.

# Landing limits: the value at which each error alone means a crash.
var crash_tilt_deg := 42.0
var crash_yaw_deg := 62.0
var crash_impact := 42.0     ## Speed into the snow no landing survives.
var heavy_impact := 10.0     ## Impact at which angle errors start costing extra.
var clean := 0.46            ## Severity under this is clean.

# Rider and board multipliers.
var stat_speed := 1.0
var stat_turn := 1.0
var stat_jump := 1.0
var stat_balance := 1.0
