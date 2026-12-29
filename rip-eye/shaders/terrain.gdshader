shader_type spatial;

uniform sampler2D height_map : filter_nearest, repeat_disable;
uniform sampler2D splat_map : filter_linear, repeat_disable;
uniform sampler2D ground_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_b : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float terrain_size = 500.0;
uniform vec2 terrain_corner = vec2(-246.5, -253.53);
uniform float tile_size = 15.0;

varying vec2 ground_position;

float height_at(ivec2 cell) {
	return texelFetch(height_map, clamp(cell, ivec2(0), ivec2(int(terrain_size))), 0).r;
}

void vertex() {
	ivec2 cell = ivec2(round((MODEL_MATRIX * vec4(VERTEX, 1.0)).xz - terrain_corner));
	VERTEX.y = height_at(cell);
	NORMAL = normalize(vec3(
		height_at(cell - ivec2(1, 0)) - height_at(cell + ivec2(1, 0)),
		2.0,
		height_at(cell - ivec2(0, 1)) - height_at(cell + ivec2(0, 1))));
	ground_position = vec2(cell);
}

void fragment() {
	vec2 uv = ground_position / terrain_size;
	vec4 weight = texture(splat_map, vec2(uv.x, 1.0 - uv.y));
	vec2 tile = ground_position / tile_size;
	ALBEDO = texture(ground_a, tile).rgb * weight.r
		+ texture(ground_b, tile).rgb * weight.g
		+ texture(ground_c, tile).rgb * weight.b
		+ texture(ground_d, tile).rgb * weight.a;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
