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

#include "flat_light.gdshaderinc"
