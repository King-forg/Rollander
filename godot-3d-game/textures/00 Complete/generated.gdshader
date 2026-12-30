shader_type spatial;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roughness_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ao_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D height_tex : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

uniform float tile_scale = 0.8;
uniform float noise_scale = 0.05;
uniform float patch_strength : hint_range(0.0, 1.0) = 0.45;
uniform float macro_tint_strength : hint_range(0.0, 1.0) = 0.25;
uniform vec3 macro_tint_color : source_color = vec3(0.45, 0.42, 0.35);

uniform float ao_light_affect : hint_range(0.0, 1.0) = 0.5;
uniform float height_scale = 0.1;

varying vec3 world_pos;

vec2 rotate_uv(vec2 uv, float angle) {
	float s = sin(angle);
	float c = cos(angle);
	return mat2(vec2(c, -s), vec2(s, c)) * uv;
}

// Shared helper so vertex() and fragment() sample the exact same rotated/blended UVs
void get_anti_tile_uvs(
	vec2 xz,
	out vec2 uv_a, out vec2 uv_b,
	out float ang_a, out float ang_b,
	out float blend, out float macro_b
) {
	vec2 uv = xz * tile_scale;

	float n1 = texture(noise_tex, xz * noise_scale).r;
	float n2 = texture(noise_tex, xz * noise_scale * 0.137 + vec2(0.37, 0.71)).r;
	float k = (n1 * 0.65 + n2 * 0.35) * 8.0;

	float id_a = floor(k);
	float id_b = id_a + 1.0;
	blend = smoothstep(0.15, 0.85, fract(k));

	ang_a = id_a * 2.39996;
	ang_b = id_b * 2.39996;

	uv_a = rotate_uv(uv, ang_a) + sin(vec2(3.0, 7.0) * id_a);
	uv_b = rotate_uv(uv, ang_b) + sin(vec2(3.0, 7.0) * id_b);

	macro_b = texture(noise_tex, xz * noise_scale * 0.061).r;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;

	vec2 uv_a, uv_b;
	float ang_a, ang_b, blend, macro_b;
	get_anti_tile_uvs(world_pos.xz, uv_a, uv_b, ang_a, ang_b, blend, macro_b);

	float h_a = texture(height_tex, uv_a).r;
	float h_b = texture(height_tex, uv_b).r;
	float height = mix(h_a, h_b, blend);

	// Displace vertex along its normal
	VERTEX += NORMAL * (height * height_scale);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = world_pos.xz * tile_scale;
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);

	vec2 uv_a, uv_b;
	float ang_a, ang_b, blend, macro_b;
	get_anti_tile_uvs(world_pos.xz, uv_a, uv_b, ang_a, ang_b, blend, macro_b);

	vec2 dx_a = rotate_uv(dx, ang_a);
	vec2 dy_a = rotate_uv(dy, ang_a);
	vec2 dx_b = rotate_uv(dx, ang_b);
	vec2 dy_b = rotate_uv(dy, ang_b);

	// Macro shading
	float macro_a = texture(noise_tex, world_pos.xz * noise_scale * 0.23).r;
	float patches = macro_a * 0.5 + macro_b * 0.5;
	float shade = mix(1.0 - patch_strength, 1.0 + (patch_strength * 0.2), patches);

	// Albedo
	vec3 alb_a = textureGrad(albedo_tex, uv_a, dx_a, dy_a).rgb;
	vec3 alb_b = textureGrad(albedo_tex, uv_b, dx_b, dy_b).rgb;
	vec3 base_albedo = mix(alb_a, alb_b, blend) * shade;
	ALBEDO = mix(base_albedo, base_albedo * macro_tint_color * 2.0, macro_b * macro_tint_strength);

	// Roughness
	ROUGHNESS = mix(
		textureGrad(roughness_tex, uv_a, dx_a, dy_a).r,
		textureGrad(roughness_tex, uv_b, dx_b, dy_b).r,
		blend
	);

	// Ambient Occlusion
	AO = mix(
		textureGrad(ao_tex, uv_a, dx_a, dy_a).r,
		textureGrad(ao_tex, uv_b, dx_b, dy_b).r,
		blend
	);
	AO_LIGHT_AFFECT = ao_light_affect;

	// Normal Map
	vec3 norm_a = textureGrad(normal_tex, uv_a, dx_a, dy_a).rgb;
	vec3 norm_b = textureGrad(normal_tex, uv_b, dx_b, dy_b).rgb;
	vec2 n_xy_a = rotate_uv(norm_a.xy * 2.0 - 1.0, -ang_a);
	vec2 n_xy_b = rotate_uv(norm_b.xy * 2.0 - 1.0, -ang_b);
	vec2 n_xy = mix(n_xy_a, n_xy_b, blend);
	float n_z = mix(norm_a.z, norm_b.z, blend);
	NORMAL_MAP = vec3(n_xy * 0.5 + 0.5, n_z);

	TANGENT = normalize((VIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
	BINORMAL = normalize((VIEW_MATRIX * vec4(0.0, 0.0, -1.0, 0.0)).xyz);
}
