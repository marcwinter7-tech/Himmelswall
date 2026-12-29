shader_type spatial;
// Bach: gemalte Wellen, die mit der Strömung (UV.x in Metern) ziehen, Schaum am Ufer (UV.y -1 bis 1)
render_mode cull_disabled;
#include "comic.gdshaderinc"
#include "druckwelle.gdshaderinc"
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
varying vec2 v_ort;

void vertex() { v_ort = VERTEX.xz; }

void fragment() {
	vec2 p = vec2(UV.x * 0.035 - TIME * 0.055, UV.y * 0.14);
	float a = texture(rauschen, p).r;
	float b = texture(rauschen, p * 2.1 + vec2(-TIME * 0.05, a * 0.2)).g;
	vec3 f = mix(vec3(0.055, 0.300, 0.440), vec3(0.130, 0.490, 0.600), smoothstep(0.42, 0.55, a));
	f = mix(f, vec3(0.70, 0.90, 0.95), smoothstep(0.07, 0.03, b) * 0.7);
	float ufer = abs(UV.y) + (a - 0.5) * 0.22;
	if (druckwelle.w > 0.0) { // die Druckwelle wirft Ringe auf und drückt Schaum an die Ufer
		vec2 weg = wellenweg(v_ort);
		float alter = wellenalter(weg);
		float wucht = druckwelle.w * smoothstep(0.0, 0.05, alter) * exp(-1.5 * max(alter, 0.0));
		float ringe = sin(length(weg) * 3.4 - alter * 16.0 + a * 5.0);
		f = mix(f, vec3(0.78, 0.94, 0.97), smoothstep(0.30, 0.55, ringe) * min(wucht, 1.0));
		ufer += wucht * 0.22;
	}
	f = mix(f, vec3(0.80, 0.94, 0.96), smoothstep(0.80, 0.86, ufer));
	ALBEDO = f;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = f * 0.12;
}

void light() {
	DIFFUSE_LIGHT += smoothstep(0.08, 0.72, ATTENUATION) * LIGHT_COLOR / PI;
}
