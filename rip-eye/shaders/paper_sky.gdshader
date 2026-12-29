shader_type sky;

#include "paper_clouds.gdshaderinc"

uniform vec3 low : source_color = vec3(0.63, 0.86, 0.87);
uniform vec3 high : source_color = vec3(0.4, 0.73, 0.83);
uniform vec3 cloud : source_color = vec3(1.0, 0.99, 0.94);

void sky() {
	vec2 at = EYEDIR.xz / max(EYEDIR.y + 0.25, 0.05);
	vec3 color = mix(low, high, smoothstep(0.1, 0.7, EYEDIR.y));
	float puff = cloud_shape(at * 100.0, vec2(110.0, 60.0), 0.6);
	COLOR = mix(color, cloud, (1.0 - smoothstep(-0.4, 0.4, puff)) * step(0.05, EYEDIR.y));
}
