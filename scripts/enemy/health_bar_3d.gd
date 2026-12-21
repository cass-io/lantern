class_name HealthBar3D
extends Node3D
## A small world-space bar above a fighter. It is not a Control, so it
## never steals mouse clicks from combat.

@export var stats: StatsComponent
@export var hide_when_full := true
@export var bar_width := 0.92
@export var bar_height := 0.09

var _fill: MeshInstance3D
var _back: MeshInstance3D
var _shown := false


func _ready() -> void:
	_build()
	if stats == null:
		stats = get_parent().get_node_or_null("Stats") as StatsComponent
	if stats != null:
		stats.health_changed.connect(_on_health_changed)
		stats.died.connect(_on_died)
		_on_health_changed(stats.current_health, stats.max_health)
	visible = not hide_when_full


func reveal() -> void:
	_shown = true
	visible = true


func _on_health_changed(current: float, maximum: float) -> void:
	var ratio := 0.0 if maximum <= 0.0 else clampf(current / maximum, 0.0, 1.0)
	if _fill != null:
		_fill.scale.x = maxf(ratio, 0.001)
		_fill.position.x = -bar_width * 0.5 * (1.0 - ratio)
		var mat := _fill.material_override as StandardMaterial3D
		if mat != null:
			mat.albedo_color = Color(0.82, 0.28, 0.22).lerp(Color(0.42, 0.78, 0.38), ratio)
			mat.emission = mat.albedo_color
	if current < maximum - 0.05:
		reveal()
	elif hide_when_full and not _shown:
		visible = false


func _on_died() -> void:
	visible = false


func _build() -> void:
	_back = _quad("Back", Color(0.08, 0.06, 0.05, 0.82), bar_width + 0.06, bar_height + 0.04)
	_back.position = Vector3(0.0, 0.0, 0.01)
	add_child(_back)
	_fill = _quad("Fill", Color(0.42, 0.78, 0.38, 0.95), bar_width, bar_height)
	add_child(_fill)


func _quad(node_name: String, color: Color, width: float, height: float) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = node_name
	var quad := QuadMesh.new()
	quad.size = Vector2(width, height)
	mesh.mesh = quad
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = Color(color.r, color.g, color.b)
	mat.emission_energy_multiplier = 0.55
	mat.no_depth_test = true
	mesh.material_override = mat
	return mesh
