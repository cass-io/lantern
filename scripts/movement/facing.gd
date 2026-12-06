class_name Facing
extends RefCounted
## Yaw helpers for nodes whose nose points along -Z, which is Godot's default forward.


## Radians of yaw that make [param body] look along [param direction].
static func yaw_toward(direction: Vector3) -> float:
	# rotation.y = 0 faces -Z. A positive yaw turns that nose toward -X,
	# so the angle is atan2(-x, -z), not atan2(x, z).
	return atan2(-direction.x, -direction.z)


## Smoothly yaw [param body] toward [param direction]. [param speed] is higher = snappier.
## The weight uses an exponential so the turn feels the same at any frame rate.
static func rotate_toward(body: Node3D, direction: Vector3, speed: float, delta: float) -> void:
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() < 0.0001:
		return
	var weight := 1.0 - exp(-speed * delta)
	body.rotation.y = lerp_angle(body.rotation.y, yaw_toward(flat), weight)
