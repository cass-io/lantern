class_name DamageNumber
extends Node3D
## A short-lived billboard that floats up from a hit and fades.
## Spawned by [Hurtbox] so every damage source gets the same feedback.


static func spawn(at: Vector3, amount: float, host: Node) -> void:
	if host == null or amount <= 0.0:
		return
	var number := DamageNumber.new()
	host.add_child(number)
	number.global_position = at
	number._play(amount)


func _play(amount: float) -> void:
	add_to_group("damage_number")
	var label := Label3D.new()
	label.text = str(roundi(amount))
	label.font_size = 72
	label.pixel_size = 0.0045
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.outline_size = 10
	label.outline_modulate = Color(0.05, 0.03, 0.02, 0.92)
	label.modulate = Color(1.0, 0.94, 0.78)
	label.position = Vector3(randf_range(-0.12, 0.12), 0.0, 0.0)
	add_child(label)

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "position:y", position.y + 1.15, 0.7) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.28).set_delay(0.38)
	tween.chain().tween_callback(queue_free)
