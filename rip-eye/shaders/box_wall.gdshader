shader_type spatial;
render_mode specular_disabled;

#include "paper_clouds.gdshaderinc"

uniform vec3 card : source_color = vec3(0.83, 0.64, 0.4);
uniform vec3 card_dark : source_color = vec3(0.76, 0.56, 0.33);
uniform vec3 sky_low : source_color = vec3(0.84, 0.94, 0.88);
uniform vec3 sky_mid : source_color = vec3(0.63, 0.86, 0.87);
uniform vec3 sky_high : source_color = vec3(0.45, 0.77, 0.84);
uniform vec3 cloud : source_color = vec3(1.0, 0.99, 0.94);
uniform vec3 cloud_shade : source_color = vec3(0.86, 0.94, 0.93);
uniform vec3 hill_near : source_color = vec3(0.44, 0.7, 0.38);
uniform vec3 hill_middle : source_color = vec3(0.47, 0.76, 0.58);
uniform vec3 hill_far : source_color = vec3(0.58, 0.82, 0.78);
uniform vec3 tree : source_color = vec3(0.34, 0.6, 0.36);
uniform vec3 sun : source_color = vec3(1.0, 0.82, 0.32);
uniform vec3 sun_face : source_color = vec3(0.62, 0.36, 0.2);
uniform vec2 sun_at = vec2(-70.0, 172.0);
uniform float torn_edge = 238.0;
uniform vec4 inside = vec4(-227.5, -237.5, 244.5, 245.5);

varying vec3 world;
varying vec3 facing;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float ridge(float x, float height, float size, float phase) {
	return height + size * (sin(x * 0.021 + phase) * 0.55 + sin(x * 0.047 + phase * 2.3) * 0.3 + sin(x * 0.011 + phase * 0.7) * 0.6);
}

float wobble(float x) {
	return sin(x * 0.21) * 1.1 + sin(x * 0.53 + 1.0) * 0.8 + sin(x * 1.37 + 2.0) * 0.45;
}

void fragment() {
	vec3 n = normalize(facing);
	bool sideways = abs(n.x) > 0.5;
	float x = sideways ? world.z * sign(n.x) + 600.0 * sign(n.x) : world.x * -sign(n.z);
	float y = world.y;
	float flute = smoothstep(0.42, 0.58, abs(fract(x * 0.2) - 0.5) * 2.0);
	vec3 board = mix(card, card_dark, flute * 0.55);

	vec3 color = mix(sky_low, sky_mid, paper_edge(ridge(x, 108.0, 7.0, 3.0) - y));
	color = mix(color, sky_high, paper_edge(ridge(x * 0.8, 168.0, 9.0, 5.0) - y));

	if (!sideways && n.z > 0.0) {
		vec2 p = vec2(world.x, y) - sun_at;
		float turn = atan(p.y, p.x) * 12.0 / TAU;
		float ray = abs(fract(turn) - 0.5) * 2.0;
		float far = length(p);
		float rays = max(ray - mix(0.75, 0.15, smoothstep(27.0, 41.0, far)), max(27.0 - far, far - 41.0) * 0.1);
		color = mix(color, sun, max(paper_edge(far - 23.0), paper_edge(rays)));
		float eyes = min(length(p - vec2(-7.5, 5.0)), length(p - vec2(7.5, 5.0))) - 2.2;
		float smile = max(abs(length(p - vec2(0.0, 1.0)) - 11.0) - 1.1, p.y + 3.5);
		color = mix(color, sun_face, paper_edge(min(eyes, smile)));
	}

	vec2 sky_place = vec2(x, y - 62.0);
	float puff = y > 62.0 ? cloud_shape(sky_place, vec2(118.0, 58.0), 0.62) : 50.0;
	color = mix(color, cloud_shade, paper_edge(puff));
	color = mix(color, cloud, paper_edge(puff + 1.0) * paper_edge(cloud_shape(sky_place - vec2(1.5, 3.0), vec2(118.0, 58.0), 0.62)));

	color = mix(color, hill_far, paper_edge(y - ridge(x, 72.0, 17.0, 1.0)));
	color = mix(color, hill_middle, paper_edge(y - ridge(x * 1.4, 55.0, 12.0, 4.0)));
	float id = floor(x / 17.0);
	float middle = (id + 0.5 + (cloud_hash(vec2(id, 3.0)) - 0.5) * 0.5) * 17.0;
	float size = mix(3.0, 5.5, cloud_hash(vec2(id, 8.0)));
	vec2 crown = vec2(x - middle, y - ridge(middle * 1.9, 41.0, 8.0, 2.2) - size * 1.5);
	float plant = min(length(crown) - size, max(abs(crown.x) - 0.6, abs(crown.y + size * 1.2) - size));
	color = mix(color, tree, cloud_hash(vec2(id, 1.0)) < 0.6 ? paper_edge(plant) : 0.0);
	color = mix(color, hill_near, paper_edge(y - ridge(x * 1.9, 41.0, 8.0, 2.2)));

	color *= 1.0 - flute * 0.03;
	float corner = sideways ? min(world.z - inside.y, inside.w - world.z) : min(world.x - inside.x, inside.z - world.x);
	float bare = min(torn_edge + wobble(x) - y, corner - 7.0 - wobble(y) * 0.5);
	color = mix(color, cloud, paper_edge(bare - 1.6));
	color = mix(color, board, paper_edge(bare));
	ALBEDO = vec3(0.0);
	EMISSION = color * (0.92 + 0.08 * dot(n, vec3(0.8, 0.0, -0.6)));
	ROUGHNESS = 1.0;
}

#include "flat_light.gdshaderinc"
