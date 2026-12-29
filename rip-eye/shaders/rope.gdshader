shader_type spatial;
render_mode cull_disabled;

uniform vec3 light_color : source_color = vec3(0.93, 0.9, 0.8);
uniform vec3 dark_color : source_color = vec3(0.6, 0.54, 0.42);
uniform float slack = 0.0;
uniform float rope_length = 10.0;

varying float along;

void vertex() {
	along = (VERTEX.y + 0.5) * rope_length;
	float ends = smoothstep(0.0, 0.12, VERTEX.y + 0.5) * smoothstep(0.0, 0.12, 0.5 - VERTEX.y);
	VERTEX.x += sin(along * 0.55 - TIME * 38.0) * slack * ends;
	VERTEX.z += cos(along * 0.41 - TIME * 31.0) * slack * ends;
}

void fragment() {
	float strand = sin(along * 14.0 + UV.x * 6.2832);
	ALBEDO = mix(dark_color, light_color, smoothstep(-0.6, 0.4, strand));
	ROUGHNESS = 0.9;
}
