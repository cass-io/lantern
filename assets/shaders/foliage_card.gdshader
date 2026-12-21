shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, diffuse_burley, specular_disabled;

uniform sampler2D card : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(0.78, 0.92, 0.62, 1.0);
uniform float sway = 0.08;

void vertex() {
	float wave = sin(TIME * 1.4 + NODE_POSITION_WORLD.x * 0.35 + NODE_POSITION_WORLD.z * 0.27);
	VERTEX.x += wave * sway * UV.y;
	VERTEX.z += cos(TIME * 1.1 + NODE_POSITION_WORLD.z * 0.3) * sway * 0.6 * UV.y;
}

void fragment() {
	vec4 tex = texture(card, UV);
	if (tex.a < 0.18) {
		discard;
	}
	// Cards sit inside their own canopy shadow. A bright albedo plus a little
	// transmission keeps the boughs green instead of collapsing to black spikes.
	ALBEDO = tex.rgb * tint.rgb * vec3(1.05, 1.22, 0.78);
	ROUGHNESS = 0.92;
	BACKLIGHT = vec3(0.42, 0.55, 0.2);
	EMISSION = ALBEDO * 0.07;
	ALPHA = tex.a;
}
