shader_type spatial;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roughness_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

uniform float tile_scale = 0.8;
uniform float noise_scale = 0.05;
uniform float patch_strength : hint_range(0.0, 1.0) = 0.3;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = world_pos.xz * tile_scale;
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);

	float k = texture(noise_tex, world_pos.xz * noise_scale).r * 8.0;
	float blend = smoothstep(0.2, 0.8, fract(k));
	vec2 uv_a = uv + sin(vec2(3.0, 7.0) * floor(k));
	vec2 uv_b = uv + sin(vec2(3.0, 7.0) * (floor(k) + 1.0));

	float patches = texture(noise_tex, world_pos.xz * noise_scale * 0.37).r;
	float shade = mix(1.0 - patch_strength, 1.0, patches);

	ALBEDO = mix(textureGrad(albedo_tex, uv_a, dx, dy), textureGrad(albedo_tex, uv_b, dx, dy), blend).rgb * shade;
	ROUGHNESS = mix(textureGrad(roughness_tex, uv_a, dx, dy), textureGrad(roughness_tex, uv_b, dx, dy), blend).r;
	NORMAL_MAP = mix(textureGrad(normal_tex, uv_a, dx, dy), textureGrad(normal_tex, uv_b, dx, dy), blend).rgb;
	TANGENT = normalize((VIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
	BINORMAL = normalize((VIEW_MATRIX * vec4(0.0, 0.0, -1.0, 0.0)).xyz);
}