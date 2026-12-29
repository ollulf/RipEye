shader_type spatial;
render_mode cull_disabled;

uniform vec3 web_color : source_color = vec3(0.95, 0.97, 1.0);
uniform float slack = 0.0;
uniform float rope_length = 10.0;

const float HALF_WIDTH = 0.42;
const float STEP = 1.1;
const float THREAD = 0.035;
const float CORE = 0.06;

varying float along;

float thread(float distance_to_line, float thickness, float pixel) {
	return 1.0 - step(max(thickness, pixel), abs(distance_to_line));
}

void vertex() {
	along = (VERTEX.y + 0.5) * rope_length;
	float from_end = min(along, rope_length - along);
	float width = mix(0.15, 1.0, smoothstep(0.0, 3.0, from_end));
	VERTEX.x *= width;
	VERTEX.z *= width;
	float ends = smoothstep(0.0, 0.12, VERTEX.y + 0.5) * smoothstep(0.0, 0.12, 0.5 - VERTEX.y);
	VERTEX.x += sin(along * 0.55 - TIME * 38.0) * slack * ends;
	VERTEX.z += cos(along * 0.41 - TIME * 31.0) * slack * ends;
}

void fragment() {
	float across = UV.x * 2.0 - 1.0;
	float side = across * HALF_WIDTH;
	float side_pixel = fwidth(side) * 0.6;
	float sag = along + 0.45 * across * across;
	float rung = (fract(sag / STEP) - 0.5) * STEP;
	float rung_pixel = min(fwidth(sag) * 0.6, STEP * 0.2);
	float web = thread(side, CORE, side_pixel);
	web = max(web, thread(abs(side) - HALF_WIDTH * 0.9, THREAD, side_pixel));
	web = max(web, thread(rung, THREAD, rung_pixel));
	if (web < 0.5) {
		discard;
	}
	ALBEDO = web_color;
	EMISSION = web_color * 0.25;
	ROUGHNESS = 0.3;
}
