shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

uniform sampler2D floor_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D floor_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D floor_rough : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D moss_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D moss_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D moss_rough : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D dirt_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D dirt_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D dirt_rough : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_rough : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float uv_scale = 0.085;
uniform float city_flatten = 0.0;

varying vec3 world_pos;
varying vec3 world_n;
varying vec4 splat;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	splat = COLOR;
}

vec3 triplanar_sample(sampler2D tex, vec3 p, vec3 n, float scale) {
	vec3 bw = pow(abs(n), vec3(4.0));
	bw /= max(bw.x + bw.y + bw.z, 0.0001);
	vec3 x = texture(tex, p.zy * scale).rgb;
	vec3 y = texture(tex, p.xz * scale).rgb;
	vec3 z = texture(tex, p.xy * scale).rgb;
	return x * bw.x + y * bw.y + z * bw.z;
}

vec3 triplanar_normal(sampler2D tex, vec3 p, vec3 n, float scale) {
	vec3 bw = pow(abs(n), vec3(4.0));
	bw /= max(bw.x + bw.y + bw.z, 0.0001);
	vec3 nx = texture(tex, p.zy * scale).xyz * 2.0 - 1.0;
	vec3 ny = texture(tex, p.xz * scale).xyz * 2.0 - 1.0;
	vec3 nz = texture(tex, p.xy * scale).xyz * 2.0 - 1.0;
	nx = vec3(nx.xy + n.zy, abs(nx.z) * n.x);
	ny = vec3(ny.xy + n.xz, abs(ny.z) * n.y);
	nz = vec3(nz.xy + n.xy, abs(nz.z) * n.z);
	return normalize(nx.zyx * bw.x + ny.xzy * bw.y + nz.xyz * bw.z);
}

void fragment() {
	float dirt = clamp(splat.r, 0.0, 1.0);
	float moss = clamp(splat.g, 0.0, 1.0);
	float rock = clamp(splat.b, 0.0, 1.0);
	float slope = clamp(1.0 - world_n.y, 0.0, 1.0);
	rock = max(rock, smoothstep(0.28, 0.62, slope));
	// North of the walls is redwood country even if a vertex was painted as trail.
	float forest = smoothstep(-10.0, -32.0, world_pos.z);
	moss = max(moss, forest * 0.8);

	vec3 n = normalize(world_n);
	vec3 floor_c = triplanar_sample(floor_albedo, world_pos, n, uv_scale);
	vec3 moss_c = triplanar_sample(moss_albedo, world_pos, n, uv_scale * 1.15);
	vec3 dirt_c = triplanar_sample(dirt_albedo, world_pos, n, uv_scale * 0.9);
	vec3 rock_c = triplanar_sample(rock_albedo, world_pos, n, uv_scale * 0.7);

	vec3 albedo = mix(floor_c, moss_c, clamp(moss, 0.0, 0.94));
	albedo = mix(albedo, dirt_c, clamp(dirt, 0.0, 0.8) * mix(1.0, 0.3, forest));
	albedo = mix(albedo, rock_c, rock);
	albedo *= mix(vec3(0.94, 0.96, 0.9), vec3(0.78, 1.05, 0.72), forest * (1.0 - dirt * 0.65));

	vec3 n_floor = triplanar_normal(floor_normal, world_pos, n, uv_scale);
	vec3 n_moss = triplanar_normal(moss_normal, world_pos, n, uv_scale * 1.15);
	vec3 n_dirt = triplanar_normal(dirt_normal, world_pos, n, uv_scale * 0.9);
	vec3 n_rock = triplanar_normal(rock_normal, world_pos, n, uv_scale * 0.7);
	vec3 blended_n = mix(n_floor, n_moss, moss * 0.82);
	blended_n = mix(blended_n, n_dirt, dirt);
	blended_n = mix(blended_n, n_rock, rock);

	float r_floor = triplanar_sample(floor_rough, world_pos, n, uv_scale).r;
	float r_moss = triplanar_sample(moss_rough, world_pos, n, uv_scale * 1.15).r;
	float r_dirt = triplanar_sample(dirt_rough, world_pos, n, uv_scale * 0.9).r;
	float r_rock = triplanar_sample(rock_rough, world_pos, n, uv_scale * 0.7).r;
	float rough = mix(r_floor, r_moss, moss * 0.82);
	rough = mix(rough, r_dirt, dirt);
	rough = mix(rough, r_rock, rock);

	ALBEDO = albedo;
	NORMAL = normalize((VIEW_MATRIX * vec4(blended_n, 0.0)).xyz);
	ROUGHNESS = clamp(rough, 0.42, 0.98);
	SPECULAR = 0.18;
}
