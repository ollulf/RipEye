float cloud_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float cloud_shape(vec2 p, vec2 cell, float amount) {
	vec2 id = floor(p / cell);
	vec2 at = p - (id + 0.5) * cell;
	at -= (vec2(cloud_hash(id + 1.7), cloud_hash(id + 5.3)) - 0.5) * cell * vec2(0.3, 0.4);
	float size = cell.y * mix(0.16, 0.24, cloud_hash(id + 9.1));
	float d = length(at) - size;
	d = min(d, length(at - vec2(size * 1.25, -size * 0.25)) - size * 0.75);
	d = min(d, length(at + vec2(size * 1.3, size * 0.32)) - size * 0.68);
	d = min(d, length(at - vec2(size * 2.2, -size * 0.55)) - size * 0.45);
	d = max(d, -at.y - size * 0.7);
	return cloud_hash(id) < amount ? d : cell.y;
}

float paper_edge(float d) {
	float blur = max(fwidth(d), 0.0001);
	return 1.0 - smoothstep(-blur, blur, min(d, 1000.0));
}
