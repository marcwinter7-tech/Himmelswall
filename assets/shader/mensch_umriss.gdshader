shader_type spatial;
// Umrisslinie zu mensch.gdshader
render_mode unshaded, cull_front, shadows_disabled;
#include "mensch.gdshaderinc"
uniform float dicke = 2.4; // Bildpunkte bei 1080 Zeilen
uniform vec3 farbe : source_color = vec3(0.10, 0.07, 0.13);

void vertex() {
	haltung(UV2, VERTEX, NORMAL);
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 nv = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	float weit = max(-v.z, 0.05);
	float punkt = 2.0 * weit / (abs(PROJECTION_MATRIX[1][1]) * 1080.0);
	v.xyz += nv * dicke * clamp(10.0 / weit, 0.3, 1.0) * punkt;
	v.z -= punkt * 1.5;
	POSITION = PROJECTION_MATRIX * v;
}

void fragment() { ALBEDO = farbe; }
