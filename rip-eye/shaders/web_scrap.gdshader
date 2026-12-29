shader_type spatial;
render_mode specular_disabled, cull_disabled, shadows_disabled, depth_draw_never;

uniform float clock = 0.0;
uniform vec3 color : source_color = vec3(0.95, 0.96, 1.0);
uniform float fade_time = 4.0;
uniform float pull = 0.12;

varying float shown;

void vertex() {
	float age = clock - UV2.x;
	shown = clamp((UV2.y - age) / fade_time, 0.0, 1.0);
	vec3 seen = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(seen * (0.997 - min(pull / length(seen), 0.2)), 1.0);
}

float thread(float away, float size, float blur) {
	return smoothstep(size + blur, size - blur, abs(away));
}

void fragment() {
	float away = length(UV);
	float blur = fwidth(away) + 0.002;
	float seed = COLOR.r * 40.0;
	float turn = atan(UV.y, UV.x) + sin(away * 5.0 + seed) * 0.12;
	float count = 9.0;
	float slot = (turn / TAU + 0.5) * count;
	float cell = floor(slot);
	float across = fract(slot) - 0.5;
	float torn = fract(sin(cell * 12.9898 + seed) * 43758.5453);
	float reach = 0.5 + 0.48 * torn;
	float spoke = thread(across * TAU / count * away, 0.016, blur) * step(away, reach);
	float sag = away * (1.0 + (0.25 - across * across) * 0.55);
	float ring = floor(sag * 6.0);
	float hole = fract(sin((cell + 1.0) * 78.233 + ring * 37.719 + seed) * 24634.6345);
	float rung = thread((fract(sag * 6.0) - 0.5) / 6.0, 0.012, blur) * step(hole, 0.72) * step(away, reach * 0.92);
	float clot = smoothstep(0.13 + blur, 0.13 - blur, away * (1.0 + 0.25 * sin(turn * 5.0 + seed)));
	ALBEDO = color;
	EMISSION = color * 0.15;
	ROUGHNESS = 1.0;
	ALPHA = max(max(spoke, rung), clot) * 0.92 * shown;
}
