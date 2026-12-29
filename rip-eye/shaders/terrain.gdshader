shader_type spatial;
render_mode specular_disabled;

uniform sampler2D height_map : filter_nearest, repeat_disable;
uniform sampler2D zones : filter_linear, repeat_disable;
uniform vec3 sand : source_color = vec3(0.95, 0.78, 0.5);
uniform vec3 sand_dark : source_color = vec3(0.89, 0.69, 0.41);
uniform vec3 path : source_color = vec3(0.93, 0.85, 0.69);
uniform vec3 grass : source_color = vec3(0.55, 0.76, 0.34);
uniform vec3 grass_dark : source_color = vec3(0.46, 0.69, 0.31);
uniform vec3 cliff : source_color = vec3(0.79, 0.53, 0.33);
uniform vec3 cliff_band : source_color = vec3(0.88, 0.66, 0.41);
uniform vec3 water : source_color = vec3(0.35, 0.72, 0.85);
uniform vec3 foam : source_color = vec3(0.93, 0.98, 0.96);
uniform float terrain_size = 500.0;
uniform vec2 terrain_corner = vec2(-246.5, -253.53);

varying vec3 ground;
varying vec3 facing;

float height_at(ivec2 cell) {
	return texelFetch(height_map, clamp(cell, ivec2(0), ivec2(int(terrain_size))), 0).r;
}

float above(float value, float edge) {
	float blur = max(fwidth(value), 0.0005);
	return smoothstep(edge - blur, edge + blur, value);
}

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ivec2 cell = ivec2(round(at.xz - terrain_corner));
	VERTEX.y = height_at(cell);
	vec2 slope = vec2(0.0);
	for (int i = 1; i <= 3; i++) {
		slope += vec2(
			height_at(cell - ivec2(i, 0)) - height_at(cell + ivec2(i, 0)),
			height_at(cell - ivec2(0, i)) - height_at(cell + ivec2(0, i))) / (float(i) * 2.0);
	}
	NORMAL = normalize(vec3(slope.x / 3.0, 1.0, slope.y / 3.0));
	facing = NORMAL;
	ground = vec3(float(cell.x), VERTEX.y, float(cell.y));
}

void fragment() {
	vec4 zone = texture(zones, (ground.xz + 0.5) / (terrain_size + 1.0));
	vec3 n = normalize(facing);
	vec3 color = mix(sand, sand_dark, above(zone.b, 0.56));
	vec3 lawn = mix(grass, grass_dark, above(zone.b, 0.5));
	color = mix(color, lawn, above(zone.r, 0.5));
	color = mix(color, path, above(zone.g, 0.5));
	float layer = fract((ground.y + sin(ground.x * 0.09) * 1.2 + sin(ground.z * 0.07) * 1.4) / 9.0);
	vec3 rock = mix(cliff, cliff_band, above(abs(layer - 0.5), 0.3));
	color = mix(color, rock, above(-n.y - (zone.b - 0.5) * 0.12, -0.8));
	color = mix(color, foam, above(zone.a, 0.42));
	color = mix(color, water, above(zone.a, 0.52));
	ALBEDO = color * mix(0.86, 1.02, n.y);
	ROUGHNESS = 1.0;
}

#include "flat_light.gdshaderinc"
