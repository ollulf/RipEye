shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;

uniform float fur_length = 0.2;
uniform float density = 40.0;
uniform float comb = 0.55;
uniform vec3 main_color : source_color = vec3(0.47, 0.28, 0.16);
uniform vec3 light_color : source_color = vec3(0.96, 0.84, 0.66);
uniform vec3 dark_color : source_color = vec3(0.17, 0.09, 0.06);

varying vec3 rest;
varying float shell;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

vec3 pattern(vec3 p, float jitter) {
	float side = abs(p.x);
	float leg = smoothstep(0.85, 1.0, side);
	float wobble = (jitter - 0.5) * 0.1;
	float y = p.y + wobble;
	float z = p.z + wobble;
	float rings = smoothstep(0.1, 0.16, abs(fract(y * 1.7 + 0.1) - 0.5) - 0.12);
	vec3 legs = mix(light_color, main_color, rings);
	legs = mix(legs, dark_color, smoothstep(-1.3, -1.45, y));
	vec3 body = mix(main_color, light_color, smoothstep(0.05, -0.35, y) * smoothstep(-0.7, -1.0, z));
	body = mix(body, light_color, smoothstep(0.07, 0.03, abs(z - 0.55 - side * 0.35)) * smoothstep(-0.5, -0.2, y));
	float spots = min(length(vec2(side - 0.42, z - 1.15)), length(vec2(side - 0.36, (z - 1.62))));
	body = mix(body, light_color, smoothstep(0.16, 0.11, spots) * step(0.0, y));
	body = mix(body, dark_color, smoothstep(0.1, 0.05, abs(side - 0.08 - (z + 1.3) * 0.25)) * smoothstep(0.55, 0.7, y) * smoothstep(-0.2, -0.4, z) * 0.7);
	return mix(body, legs, leg);
}

void vertex() {
	rest = CUSTOM0.xyz;
	shell = UV2.x;
	float reach = fur_length * UV2.y;
	vec3 lean = vec3(0.0, -0.45, 0.8) * comb;
	lean -= NORMAL * dot(lean, NORMAL);
	VERTEX += (NORMAL * shell + lean * shell * shell) * reach;
}

void fragment() {
	vec3 q = rest * density;
	vec3 cell = floor(q);
	float jitter = hash(cell);
	vec3 center = vec3(0.5) + (vec3(hash(cell + 7.0), hash(cell + 13.0), hash(cell + 29.0)) - 0.5) * 0.4;
	float away = length(fract(q) - center);
	float blur = clamp(length(fwidth(q)) * 0.7 - 0.35, 0.0, 1.0);
	float strand = (1.3 - away / 0.62) * (0.55 + 0.45 * jitter);
	strand = mix(strand, 0.62, blur);
	if (shell > 0.0 && strand < shell) {
		discard;
	}
	vec3 color = pattern(rest, jitter) * mix(0.42, 1.12, shell) * (0.86 + 0.28 * jitter);
	float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
	ALBEDO = color * (1.0 + rim * 0.5);
	ROUGHNESS = 1.0;
}
