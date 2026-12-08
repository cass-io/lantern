shader_type spatial;
render_mode blend_mix, cull_disabled, unshaded, depth_draw_always;

uniform vec4 tint : source_color = vec4(0.62, 0.82, 0.95, 0.42);
uniform float fresnel_power = 2.4;
uniform float hex_scale = 3.4;
uniform float shatter = 0.0;
uniform vec3 ripple0 = vec3(0.0);
uniform vec3 ripple1 = vec3(0.0);
uniform vec3 ripple2 = vec3(0.0);
uniform vec3 ripple3 = vec3(0.0);
uniform vec4 ripple_age = vec4(-1.0, -1.0, -1.0, -1.0);

varying vec3 world_pos;
varying vec3 local_pos;

float hex_metric(vec2 p) {
	p = abs(p);
	return max(dot(p, vec2(0.8660254, 0.5)), p.x);
}

float hex_grid(vec2 uv) {
	uv *= hex_scale;
	vec2 cell = vec2(1.0, 1.7320508);
	vec2 half_cell = cell * 0.5;
	vec2 a = mod(uv, cell) - half_cell;
	vec2 b = mod(uv - half_cell, cell) - half_cell;
	vec2 gv = dot(a, a) < dot(b, b) ? a : b;
	float edge = hex_metric(gv);
	return smoothstep(0.36, 0.46, edge);
}

float ripple_at(vec3 center, float age) {
	if (age < 0.0) {
		return 0.0;
	}
	float dist = distance(world_pos, center);
	float radius = age * 5.5;
	float ring = smoothstep(0.22, 0.0, abs(dist - radius));
	return ring * clamp(1.0 - age / 0.65, 0.0, 1.0);
}

void vertex() {
	local_pos = VERTEX;
	float cell = fract(sin(dot(floor(VERTEX * hex_scale), vec3(12.9898, 78.233, 45.164))) * 43758.5453);
	vec3 displaced = VERTEX + NORMAL * (0.015 * sin(TIME * 1.7 + VERTEX.y * 3.0));
	displaced += NORMAL * shatter * (0.2 + cell * 1.1);
	world_pos = (MODEL_MATRIX * vec4(displaced, 1.0)).xyz;
	VERTEX = displaced;
}

void fragment() {
	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - world_pos);
	float facing = clamp(dot(normalize(NORMAL), view_dir), 0.0, 1.0);
	float fresnel = pow(1.0 - facing, fresnel_power);

	float hue = facing * 4.2 + dot(view_dir, vec3(0.15, 0.9, 0.25));
	vec3 pearl = vec3(
		0.55 + 0.45 * sin(hue),
		0.62 + 0.38 * sin(hue + 2.094),
		0.78 + 0.22 * sin(hue + 4.188)
	);
	vec3 color = mix(tint.rgb, pearl, 0.72);

	vec2 hex_uv = local_pos.xy * 0.55 + local_pos.xz * 0.45;
	float hex = hex_grid(hex_uv);

	float ripple = ripple_at(ripple0, ripple_age.x);
	ripple += ripple_at(ripple1, ripple_age.y);
	ripple += ripple_at(ripple2, ripple_age.z);
	ripple += ripple_at(ripple3, ripple_age.w);

	float alpha = tint.a * (0.12 + fresnel * 0.9) + hex * 0.42 + ripple * 0.55;
	alpha *= clamp(1.0 - shatter, 0.0, 1.0);

	ALBEDO = color + vec3(hex * 0.18 + ripple);
	EMISSION = color * (fresnel * 0.65 + hex * 0.25) + vec3(0.75, 0.92, 1.0) * ripple * 1.4;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
