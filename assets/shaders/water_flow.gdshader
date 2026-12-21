shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform sampler2D ripple : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec4 deep_color : source_color = vec4(0.07, 0.22, 0.24, 0.88);
uniform vec4 shallow_color : source_color = vec4(0.18, 0.42, 0.38, 0.62);
uniform vec4 foam_color : source_color = vec4(0.82, 0.86, 0.78, 1.0);
uniform float flow_speed = 0.045;
uniform float foam_amount = 0.35;

varying vec3 world_pos;
varying vec3 world_n;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float wave = sin(world_pos.x * 0.55 + TIME * 1.3) * 0.02 + cos(world_pos.z * 0.4 + TIME * 0.9) * 0.016;
	VERTEX.y += wave;
}

void fragment() {
	vec2 uv_a = world_pos.xz * 0.18 + vec2(TIME * flow_speed, TIME * flow_speed * 0.35);
	vec2 uv_b = world_pos.xz * 0.31 + vec2(-TIME * flow_speed * 0.7, TIME * flow_speed * 0.55);
	vec3 n1 = texture(ripple, uv_a).xyz * 2.0 - 1.0;
	vec3 n2 = texture(ripple, uv_b).xyz * 2.0 - 1.0;
	vec3 nmap = normalize(vec3((n1.xy + n2.xy) * 0.65, 1.0));

	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.2);
	vec3 water = mix(shallow_color.rgb, deep_color.rgb, 0.62);
	// A colored sky tint, not a mirror of the bright cloud HDR, so the river
	// stays teal instead of turning into a gray stone ribbon.
	vec3 sky = vec3(0.42, 0.66, 0.62);
	water = mix(water, sky, fres * 0.22);

	float foam_n = texture(ripple, uv_a * 2.1).g;
	float foam = smoothstep(0.66, 0.94, foam_n) * foam_amount * 0.4 * fres;
	water = mix(water, foam_color.rgb, foam);

	ALBEDO = water;
	NORMAL_MAP = nmap * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.28;
	ROUGHNESS = mix(0.32, 0.5, foam);
	METALLIC = 0.0;
	SPECULAR = 0.28;
	ALPHA = 1.0;
	EMISSION = water * 0.2;
}
