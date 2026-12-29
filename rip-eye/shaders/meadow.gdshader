shader_type spatial;
render_mode specular_disabled, cull_disabled;

uniform float sway = 0.12;

varying vec3 tint;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float bend = sin(TIME * 1.7 + root.x * 0.13 + root.z * 0.17) * sway * UV.y;
	VERTEX.x += bend;
	VERTEX.z += bend * 0.6;
	tint = mix(COLOR.rgb, INSTANCE_CUSTOM.rgb, UV.x);
}

void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = tint;
	ROUGHNESS = 1.0;
}

#include "flat_light.gdshaderinc"
