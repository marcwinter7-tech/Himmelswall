shader_type spatial;
// Umrisslinie für feste Dinge nah am Spieler (Waffen, Stand, Glocke)
render_mode unshaded, cull_front, shadows_disabled;
uniform float dicke = 2.4;
uniform vec3 farbe : source_color = vec3(0.10, 0.07, 0.13);

void vertex() {
	// Im Blickraum nach außen schieben, in Bildpunkten gemessen
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 nv = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	float weit = max(-v.z, 0.05);
	float punkt = 2.0 * weit / (abs(PROJECTION_MATRIX[1][1]) * 1080.0);
	v.xyz += nv * dicke * clamp(10.0 / weit, 0.3, 1.0) * punkt;
	v.z -= punkt * 1.5; // etwas nach hinten, damit keine Linien auf die Vorderseite rutschen
	POSITION = PROJECTION_MATRIX * v;
	if (IN_SHADOW_PASS) POSITION = vec4(2.0, 2.0, 2.0, 1.0); // Linien werfen keinen Schatten
}

void fragment() { ALBEDO = farbe; }
