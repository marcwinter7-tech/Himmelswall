shader_type spatial;
// Menschen mit freier Haltung: Mitspieler und Helferin im Turm
#include "comic.gdshaderinc"
#include "mensch.gdshaderinc"
uniform vec3 toenung : source_color = vec3(1.0);
varying float v_glut;
varying vec3 v_farbe;

void vertex() {
	v_glut = UV.x;
	v_farbe = mix(eckfarbe(COLOR.rgb), eckfarbe(COLOR.rgb) * toenung * 1.6, clamp(UV.y, 0.0, 1.0));
	haltung(UV2, VERTEX, NORMAL);
}

void fragment() {
	ALBEDO = v_farbe * (1.0 - v_glut * 0.7);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = v_farbe * v_glut * 1.1 + himmel_rand * v_farbe * saum(NORMAL, VIEW, 0.45) * 0.6;
}

void light() {
	DIFFUSE_LIGHT += stufen(dot(NORMAL, LIGHT), ATTENUATION) * LIGHT_COLOR / PI;
}
