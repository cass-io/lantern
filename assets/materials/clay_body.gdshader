shader_type spatial;

// Recolors a KayKit gradient atlas toward clay while keeping the value
// of each texel, so folds, seams, and the face still read as sculpture.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform vec3 clay_dark : source_color = vec3(0.42, 0.26, 0.16);
uniform vec3 clay_light : source_color = vec3(0.80, 0.55, 0.38);
uniform float roughness_value = 0.84;

void fragment() {
	vec3 tex = texture(albedo_tex, UV).rgb;
	float shade = clamp(dot(tex, vec3(0.299, 0.587, 0.114)) * 1.2, 0.0, 1.0);
	ALBEDO = mix(clay_dark, clay_light, shade);
	ROUGHNESS = roughness_value;
	METALLIC = 0.0;
}
