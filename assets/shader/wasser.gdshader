shader_type spatial;
// Bach: gemalte Wellen, die mit der Strömung (UV.x in Metern) ziehen, Schaum am Ufer (UV.y -1 bis 1)
render_mode cull_disabled;
#include "comic.gdshaderinc"
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;

void fragment() {
	vec2 p = vec2(UV.x * 0.035 - TIME * 0.055, UV.y * 0.14);
	float a = texture(rauschen, p).r;
	float b = texture(rauschen, p * 2.1 + vec2(-TIME * 0.05, a * 0.2)).g;
	vec3 f = mix(vec3(0.055, 0.300, 0.440), vec3(0.130, 0.490, 0.600), smoothstep(0.42, 0.55, a));
	f = mix(f, vec3(0.70, 0.90, 0.95), smoothstep(0.07, 0.03, b) * 0.7);
	f = mix(f, vec3(0.80, 0.94, 0.96), smoothstep(0.80, 0.86, abs(UV.y) + (a - 0.5) * 0.22));
	ALBEDO = f;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = f * 0.12;
}

void light() {
	DIFFUSE_LIGHT += smoothstep(0.08, 0.72, ATTENUATION) * LIGHT_COLOR / PI;
}
