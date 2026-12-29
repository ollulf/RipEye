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
