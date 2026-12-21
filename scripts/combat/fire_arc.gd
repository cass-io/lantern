class_name FireArc
extends Area3D
## A crescent of flame that travels along the aim and keeps going through
## enemies. Each body burns once. Walls stop it. The mesh is built in code.

var damage := 14.0
var burn_dps := 5.0
var burn_duration := 2.4
var speed := 13.0
var max_range := 10.0
var leave_embers := false
var _ember_step := 0.0

var _direction := Vector3.FORWARD
var _attacker: Node
var _traveled := 0.0
var _hit: Dictionary = {}


func _ready() -> void:
	add_to_group("fire_arc")
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = PhysicsLayers.ENEMY_HURT
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.5, 1.1, 0.45)
	shape.shape = box
	add_child(shape)
	_build_crescent()


func launch(origin: Vector3, direction: Vector3, arc_damage: float, arc_speed: float, arc_range: float, attacker: Node, dps: float, duration: float, tint: Color) -> void:
	global_position = origin
	_direction = direction.normalized() if direction.length_squared() > 0.0001 else Vector3.FORWARD
	damage = arc_damage
	speed = arc_speed
	max_range = arc_range
	burn_dps = dps
	burn_duration = duration
	_attacker = attacker
	_tint(tint)
	_face(_direction)


func _physics_process(delta: float) -> void:
	var step := _direction * speed * delta
	var to := global_position + step
	var space := get_world_3d().direct_space_state
	var exclude: Array[RID] = []
	if is_instance_valid(_attacker) and _attacker is CollisionObject3D:
		exclude = [(_attacker as CollisionObject3D).get_rid()]
	var world_query := PhysicsRayQueryParameters3D.create(global_position, to, PhysicsLayers.WORLD)
	world_query.collide_with_bodies = true
	world_query.collide_with_areas = false
	world_query.exclude = exclude
	var world_hit := space.intersect_ray(world_query)
	if not world_hit.is_empty():
		global_position = world_hit.position
		queue_free()
		return
	var hurt_query := PhysicsRayQueryParameters3D.create(global_position, to, PhysicsLayers.ENEMY_HURT)
	hurt_query.collide_with_areas = true
	hurt_query.collide_with_bodies = false
	hurt_query.exclude = exclude
	var hurt_hit := space.intersect_ray(hurt_query)
	if not hurt_hit.is_empty() and hurt_hit.collider is Hurtbox:
		_burn(hurt_hit.collider)
	global_position = to
	_traveled += step.length()
	_ember_step += step.length()
	if leave_embers and _ember_step > 1.1:
		_ember_step = 0.0
		_drop_ember()
	_face(_direction)
	for area in get_overlapping_areas():
		_burn(area)
	if _traveled >= max_range:
		queue_free()


func _burn(area: Area3D) -> void:
	if not area is Hurtbox:
		return
	var hurt := area as Hurtbox
	if hurt.get_body() == _attacker or _hit.has(hurt):
		return
	_hit[hurt] = true
	hurt.receive_hit(damage, _attacker)
	var stats := hurt.stats
	if stats == null:
		return
	var existing := stats.get_node_or_null("Burn") as BurnStatus
	if existing == null:
		existing = BurnStatus.new()
		existing.name = "Burn"
		stats.add_child(existing)
	existing.setup(stats, burn_dps, burn_duration)


func _drop_ember() -> void:
	CombatJuice.ember(global_position)
	for node in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(node) or not node is Node3D:
			continue
		if (node as Node3D).global_position.distance_to(global_position) > 1.6:
			continue
		var hurt := node.get_node_or_null("Hurtbox") as Hurtbox
		if hurt != null and hurt.stats != null:
			hurt.stats.take_damage(burn_dps * 0.45)


func _face(direction: Vector3) -> void:
	if direction.length_squared() < 0.0001:
		return
	var up := Vector3.UP
	if absf(direction.normalized().dot(Vector3.UP)) > 0.98:
		up = Vector3.FORWARD
	look_at(global_position + direction, up)


func _build_crescent() -> void:
	var immediate := ImmediateMesh.new()
	var inner := 0.2
	var outer := 1.2
	var segments := 10
	var sweep := deg_to_rad(140.0)
	immediate.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segments:
		var a0 := -sweep * 0.5 + sweep * (float(i) / float(segments))
		var a1 := -sweep * 0.5 + sweep * (float(i + 1) / float(segments))
		var d0 := Vector3(sin(a0), 0.0, -cos(a0))
		var d1 := Vector3(sin(a1), 0.0, -cos(a1))
		var inner0 := d0 * inner + Vector3(0.0, -0.55, 0.0)
		var outer0 := d0 * outer + Vector3(0.0, 0.55, 0.0)
		var outer1 := d1 * outer + Vector3(0.0, 0.55, 0.0)
		var inner1 := d1 * inner + Vector3(0.0, -0.55, 0.0)
		immediate.surface_add_vertex(inner0)
		immediate.surface_add_vertex(outer0)
		immediate.surface_add_vertex(outer1)
		immediate.surface_add_vertex(inner0)
		immediate.surface_add_vertex(outer1)
		immediate.surface_add_vertex(inner1)
	immediate.surface_end()
	var mesh := MeshInstance3D.new()
	mesh.name = "Crescent"
	mesh.mesh = immediate
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.45, 0.12)
	glow.light_energy = 2.0
	glow.omni_range = 4.0
	glow.shadow_enabled = false
	add_child(glow)


func _tint(tint: Color) -> void:
	var mesh := get_node_or_null("Crescent") as MeshInstance3D
	if mesh == null:
		return
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Color(tint.r, tint.g, tint.b, 0.85)
	material.emission_enabled = true
	material.emission = tint
	material.emission_energy_multiplier = 2.2
	mesh.material_override = material
