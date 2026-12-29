shader_type spatial;
render_mode specular_disabled;

uniform vec3 color : source_color = vec3(0.7);
uniform vec3 glow : source_color = vec3(0.0);
uniform vec3 hole_color : source_color = vec3(0.2, 0.12, 0.08);
uniform float holes = 0.0;

varying vec3 facing;

void vertex() {
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 n = normalize(facing);
	float side = mix(0.8, 1.08, n.y * 0.5 + 0.5) * mix(0.95, 1.05, abs(n.x));
	vec3 base = color * COLOR.rgb;
	float away = length(fract(UV) - 0.5);
	float blur = fwidth(away);
	base = mix(base, hole_color, holes * smoothstep(0.13 + blur, 0.13 - blur, away));
	ALBEDO = base * side;
	EMISSION = glow;
	ROUGHNESS = 1.0;
}

void light() {
	float n = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) {
		float lit = smoothstep(0.03, 0.09, n) * smoothstep(0.35, 0.65, ATTENUATION);
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * lit * mix(0.72, 1.0, smoothstep(0.5, 0.54, n));
	} else {
		float power = ATTENUATION * smoothstep(-0.1, 0.35, n);
		float steps = 0.25 * smoothstep(0.08, 0.1, power) + 0.3 * smoothstep(0.25, 0.28, power) + 0.45 * smoothstep(0.55, 0.59, power);
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * steps;
	}
}
