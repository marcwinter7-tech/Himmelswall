shader_type spatial;
// Für alles Feste: Häuser, Mauerteile, Bäume, Waffen
render_mode cull_back;
#include "comic.gdshaderinc"
uniform vec3 toenung : source_color = vec3(1.0);
uniform float glut = 1.0;
uniform vec3 glut_farbe : source_color = vec3(1.0);
uniform float wind = 0.0;
varying float v_glut;
varying vec3 v_farbe;

void vertex() {
	v_glut = UV.x;
	v_farbe = mix(eckfarbe(COLOR.rgb), eckfarbe(COLOR.rgb) * toenung * 1.6, clamp(1.0 - UV.y, 0.0, 1.0));
	if (wind > 0.0) {
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float s = sin(TIME * 1.3 + w.x * 0.15 + w.z * 0.2) + 0.5 * sin(TIME * 2.9 + w.x * 0.6);
		VERTEX.x += s * wind * max(VERTEX.y, 0.0) * max(VERTEX.y, 0.0) * 0.01;
	}
}

void fragment() {
	ALBEDO = v_farbe * (1.0 - v_glut * 0.7);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = v_farbe * v_glut * glut * 1.1 * glut_farbe + himmel_rand * v_farbe * saum(NORMAL, VIEW, 0.42) * 0.55 * smoothstep(-0.4, 0.6, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
}

void light() {
	DIFFUSE_LIGHT += stufen(dot(NORMAL, LIGHT), ATTENUATION) * LIGHT_COLOR / PI;
}
