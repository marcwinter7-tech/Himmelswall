shader_type spatial;
// Kleine fliegende Dinge: Steinsplitter, Moosfetzen, Staub, Münzen, Funken. Farbe je Stück, alpha = Glühen
#include "comic.gdshaderinc"
varying flat float v_glut;
varying vec3 v_farbe;

void vertex() {
	v_farbe = eckfarbe(COLOR.rgb);
	v_glut = 1.0 - COLOR.a;
}

void fragment() {
	ALBEDO = v_farbe * (1.0 - v_glut * 0.7);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = v_farbe * v_glut * 1.6 + himmel_rand * v_farbe * saum(NORMAL, VIEW, 0.42) * 0.5;
}

void light() {
	DIFFUSE_LIGHT += stufen(dot(NORMAL, LIGHT), ATTENUATION) * LIGHT_COLOR / PI;
}
