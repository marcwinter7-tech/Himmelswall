shader_type spatial;
// Umrisslinie für Waffen und Hände
render_mode unshaded, cull_front, shadows_disabled;
#include "ansicht.gdshaderinc"
uniform float dicke = 2.4; // Bildpunkte bei 1080 Zeilen
uniform vec3 farbe : source_color = vec3(0.10, 0.07, 0.13);

void vertex() {
	biegen(VERTEX, NORMAL);
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 nv = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	float weit = max(-v.z, 0.05);
	float punkt = 2.0 * weit * (ich ? sicht : 1.0 / abs(PROJECTION_MATRIX[1][1])) / 1080.0;
	v.xyz += nv * dicke * clamp(10.0 / weit, 0.3, 1.0) * punkt;
	v.z -= punkt * 1.5;
	POSITION = abbilden(v, PROJECTION_MATRIX);
}

void fragment() { ALBEDO = farbe; }
