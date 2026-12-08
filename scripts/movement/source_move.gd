class_name SourceMove
extends RefCounted
## Quake / Source air and ground acceleration.
##
## Ground movement accelerates up to a wish speed, then friction bleeds
## speed when you release the keys. In the air there is no friction. The
## air wish is capped per axis, but the cap is only on the component along
## the input — turning while strafing adds that component sideways, so the
## total speed climbs. That is the bunny hop.


static func horizontal_speed(velocity: Vector3) -> float:
	return Vector2(velocity.x, velocity.z).length()


static func apply_friction(velocity: Vector3, delta: float, friction: float, stop_speed: float) -> Vector3:
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	var speed := flat.length()
	if speed < 0.01:
		return Vector3(0.0, velocity.y, 0.0)
	var control := maxf(speed, stop_speed)
	var drop := control * friction * delta
	var new_speed := maxf(speed - drop, 0.0)
	flat *= new_speed / speed
	return Vector3(flat.x, velocity.y, flat.z)


static func accelerate(velocity: Vector3, wishdir: Vector3, wishspeed: float, accel: float, delta: float) -> Vector3:
	if wishdir.length_squared() < 0.0001 or wishspeed <= 0.0 or accel <= 0.0:
		return velocity
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	var current := flat.dot(wishdir)
	var add_speed := wishspeed - current
	if add_speed <= 0.0:
		return velocity
	var accel_speed := minf(accel * wishspeed * delta, add_speed)
	flat += wishdir * accel_speed
	return Vector3(flat.x, velocity.y, flat.z)


## [param air_wish_cap] limits how much speed can point along the input.
## [param accel] still uses the full [param wishspeed], matching Source's
## AirAccelerate: the extra is what lets a strafe push you past the cap.
static func air_accelerate(velocity: Vector3, wishdir: Vector3, wishspeed: float, air_wish_cap: float, accel: float, delta: float) -> Vector3:
	if wishdir.length_squared() < 0.0001 or wishspeed <= 0.0 or accel <= 0.0:
		return velocity
	var capped := minf(wishspeed, maxf(air_wish_cap, 0.0))
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	var current := flat.dot(wishdir)
	var add_speed := capped - current
	if add_speed <= 0.0:
		return velocity
	var accel_speed := minf(accel * wishspeed * delta, add_speed)
	flat += wishdir * accel_speed
	return Vector3(flat.x, velocity.y, flat.z)


## Bleeds only the part of the speed above [param cap]. You can cross the
## cap; you just don't hold the extra forever.
static func soft_cap(velocity: Vector3, cap: float, brake: float, delta: float) -> Vector3:
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	var speed := flat.length()
	if speed <= cap or speed < 0.001 or brake <= 0.0:
		return velocity
	var excess := speed - cap
	var new_speed := cap + excess * exp(-brake * delta)
	flat *= new_speed / speed
	return Vector3(flat.x, velocity.y, flat.z)
