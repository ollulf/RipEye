shader_type spatial;
render_mode specular_disabled;

uniform vec3 white : source_color = vec3(1.0, 0.98, 0.94);
uniform vec3 dark : source_color = vec3(0.03, 0.022, 0.04);
uniform vec3 gaze = vec3(0.0, 0.1, -1.0);
uniform float pupil = 0.8;
uniform vec3 lid : source_color = vec3(0.42, 0.24, 0.14);
uniform float closed : hint_range(0.0, 1.0) = 0.0;

varying vec3 at;

float disc(vec3 p, vec3 center, float size) {
	float away = acos(clamp(dot(p, normalize(center)), -1.0, 1.0));
	float blur = fwidth(away) * 1.2;
	return smoothstep(size + blur, size - blur, away);
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec3 p = normalize(at);
	vec3 front = normalize(gaze);
	float shine = disc(p, front + vec3(0.24, 0.3, 0.0), pupil * 0.3);
	vec3 color = mix(white, dark, disc(p, front, pupil));
	ALBEDO = mix(color, white, shine);
	vec3 up = normalize(vec3(0.0, 1.0, 0.0) - front * front.y);
	float line = dot(p, up);
	float edge = mix(1.1, 0.0, closed);
	float shut = step(0.001, closed) * smoothstep(edge - 0.03, edge + 0.03, abs(line));
	float crease = smoothstep(0.9, 1.0, closed) * smoothstep(0.09, 0.05, abs(line));
	ALBEDO = mix(ALBEDO, mix(lid, dark, crease), max(shut, crease));
	EMISSION = (color * 0.12 + white * shine * 0.7) * (1.0 - max(shut, crease));
	ROUGHNESS = 1.0;
}
