class_name JetSkiControls
extends RefCounted
## Per-frame command set for [JetSki].
##
## A player-controlled ski fills this structure from the input map every
## physics frame. An AI controller writes the same fields directly, so both use
## exactly the same thrust, steering, boost, jump, buoyancy and collision code.

## Forward thrust in the 0-1 range.
var throttle: float = 0.0
## Reverse thrust / brake in the 0-1 range.
var brake: float = 0.0
## Steering input, -1 = left, +1 = right.
var steer: float = 0.0
## Extra yaw input from dedicated yaw buttons, -1 = left, +1 = right.
var yaw: float = 0.0
## Wave Race style pitch lean, -1 = nose up, +1 = nose down.
var lean: float = 0.0
## Whether the boost tank should fire this frame.
var boost: bool = false
## Whether the jump button is held. [JetSki] detects the rising edge.
var jump: bool = false
## Powerslide / free-roll input in the 0-1 range.
var handbrake: float = 0.0
## Air roll input, -1 = left, +1 = right.
var air_roll: float = 0.0
## Air yaw input, -1 = left, +1 = right.
var air_yaw: float = 0.0


## Clears every field to neutral so a controller can rebuild a fresh frame.
func reset() -> void:
	throttle = 0.0
	brake = 0.0
	steer = 0.0
	yaw = 0.0
	lean = 0.0
	boost = false
	jump = false
	handbrake = 0.0
	air_roll = 0.0
	air_yaw = 0.0
