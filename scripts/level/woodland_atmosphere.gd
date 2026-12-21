class_name WoodlandAtmosphere
extends Node
## Blends Lantern's daylight into the redwood golden hour as the player
## walks north of the walls. Particles and ambience stay off in headless.

var _world_env: WorldEnvironment
var _sun: DirectionalLight3D
var _fog_base := 0.0
var _blend := 0.0
var _motes: GPUParticles3D
var _player: Node3D


func _ready() -> void:
	var level := get_tree().get_first_node_in_group("piazza_level")
	if level != null:
		_world_env = level.get_node_or_null("WorldEnvironment") as WorldEnvironment
		_sun = level.get_node_or_null("Sun") as DirectionalLight3D
	if _world_env != null and _world_env.environment != null:
		_world_env.environment = _world_env.environment.duplicate()
		_world_env.environment.fog_enabled = true
		_world_env.environment.fog_light_color = Color(0.78, 0.84, 0.72)
		_world_env.environment.fog_density = 0.0016
		_fog_base = 0.0016
	_build_motes()
	Sfx.set_woodland_mix(0.0)


func _process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
	if _player == null:
		return
	var want := 0.0
	if _player.global_position.z < -20.0:
		want = clampf((-20.0 - _player.global_position.z) / 28.0, 0.0, 1.0)
	_blend = move_toward(_blend, want, delta * 0.55)
	_apply()
	if _motes != null:
		_motes.global_position = _player.global_position + Vector3(0.0, 2.2, 0.0)
		_motes.emitting = _blend > 0.15
	Sfx.set_woodland_mix(_blend)


func _apply() -> void:
	if _sun != null:
		_sun.light_color = Color(1.0, 0.86, 0.66).lerp(Color(1.0, 0.8, 0.55), _blend)
		_sun.light_energy = lerpf(1.12, 1.22, _blend)
		# Stay high enough to light trunks and boughs. A horizon sun turned the stand into silhouettes.
		_sun.rotation_degrees = Vector3(lerpf(-50.0, -44.0, _blend), lerpf(-32.0, -50.0, _blend), 0.0)
	if _world_env == null or _world_env.environment == null:
		return
	var env := _world_env.environment
	env.fog_density = lerpf(_fog_base, 0.0042, _blend)
	env.fog_light_color = Color(0.78, 0.84, 0.72).lerp(Color(0.86, 0.78, 0.55), _blend)
	env.ambient_light_energy = lerpf(0.78, 0.9, _blend)
	env.tonemap_exposure = lerpf(0.84, 0.88, _blend)
	env.glow_intensity = lerpf(0.32, 0.4, _blend)


func _build_motes() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_motes = GPUParticles3D.new()
	_motes.name = "SunMotes"
	_motes.amount = 48
	_motes.lifetime = 6.0
	_motes.emitting = false
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(10.0, 4.0, 10.0)
	mat.direction = Vector3(0.2, 0.15, 0.1)
	mat.spread = 40.0
	mat.initial_velocity_min = 0.05
	mat.initial_velocity_max = 0.18
	mat.gravity = Vector3(0.0, 0.02, 0.0)
	mat.scale_min = 0.04
	mat.scale_max = 0.09
	mat.color = Color(1.0, 0.86, 0.45, 0.55)
	_motes.process_material = mat
	var draw := SphereMesh.new()
	draw.radius = 0.05
	draw.height = 0.1
	_motes.draw_pass_1 = draw
	add_child(_motes)
