shader_type spatial;
// Dunkle Umrisslinie: dieselbe Figur, etwas aufgeblasen und von innen gesehen
render_mode unshaded, cull_front, shadows_disabled;
#include "figur.gdshaderinc"
uniform float dicke = 2.6; // Bildpunkte bei 1080 Zeilen
uniform vec3 farbe : source_color = vec3(0.10, 0.07, 0.13);
instance uniform float wachsen : instance_index(10) = 1.0;

void vertex() {
	bewegen(UV2.x, VERTEX, NORMAL);
	VERTEX *= wachsen;
	// Im Blickraum nach außen schieben, in Bildpunkten gemessen
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 nv = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	float weit = max(-v.z, 0.05);
	float punkt = 2.0 * weit / (abs(PROJECTION_MATRIX[1][1]) * 1080.0);
	v.xyz += nv * dicke * clamp(14.0 / weit, 0.45, 1.0) * punkt;
	v.z -= punkt * 1.5; // etwas nach hinten, damit keine Linien auf die Vorderseite rutschen
	POSITION = PROJECTION_MATRIX * v;
	if (IN_SHADOW_PASS) POSITION = vec4(2.0, 2.0, 2.0, 1.0); // Linien werfen keinen Schatten
}

void fragment() {
	ALBEDO = farbe;
}
