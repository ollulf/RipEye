shader_type spatial;
render_mode unshaded, blend_mul, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

uniform float clock = 0.0;
uniform vec3 core : source_color = vec3(0.34, 0.29, 0.29);
uniform vec3 burnt : source_color = vec3(0.56, 0.48, 0.44);
uniform vec3 dust : source_color = vec3(0.82, 0.76, 0.7);
uniform float fade_time = 4.0;
uniform float pull = 0.12;

varying float shown;

void vertex() {
	float age = clock - UV2.x;
	shown = clamp((UV2.y - age) / fade_time, 0.0, 1.0);
	vec3 seen = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(seen * (0.997 - min(pull / length(seen), 0.2)), 1.0);
}

float edge(float size, float away) {
	float blur = fwidth(away) + 0.004;
	return smoothstep(size + blur, size - blur, away);
}

void fragment() {
	float away = length(UV);
	float turn = atan(UV.y, UV.x);
	float seed = COLOR.r * 40.0;
	float wave = sin(turn * 5.0 + seed) * 0.5 + sin(turn * 9.0 - seed * 1.7) * 0.3 + sin(turn * 3.0 + seed * 2.3) * 0.4;
	float spikes = pow(abs(sin(turn * 7.0 + seed + sin(turn * 3.0 + seed) * 0.8)), 6.0);
	vec3 mark = mix(vec3(1.0), dust, edge(0.68 + wave * 0.07 + spikes * 0.2, away));
	mark = mix(mark, burnt, edge(0.5 + wave * 0.07 + spikes * 0.12, away));
	mark = mix(mark, core, edge(0.27 + wave * 0.05, away));
	ALBEDO = mix(vec3(1.0), mark, shown);
}
