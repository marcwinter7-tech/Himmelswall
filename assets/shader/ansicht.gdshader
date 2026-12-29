shader_type spatial;
// Waffen, Hände und Ärmel, in der Ich-Ansicht und in den Händen der anderen. Auch Kiosk, Glocke und Turm benutzen ihn
#include "comic.gdshaderinc"
#include "ansicht.gdshaderinc"
uniform vec3 toenung : source_color = vec3(1.0);
uniform float glut = 1.0; // Stärke leuchtender Teile
varying float v_glut;
varying vec3 v_farbe;

void vertex() {
	v_glut = UV.x;
	v_farbe = mix(eckfarbe(COLOR.rgb), eckfarbe(COLOR.rgb) * toenung * 1.6, clamp(UV.y, 0.0, 1.0));
	biegen(VERTEX, NORMAL);
	POSITION = abbilden(MODELVIEW_MATRIX * vec4(VERTEX, 1.0), PROJECTION_MATRIX);
}

void fragment() {
	ALBEDO = v_farbe * (1.0 - v_glut * 0.7);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = v_farbe * v_glut * glut * 1.1 + himmel_rand * v_farbe * saum(NORMAL, VIEW, 0.42) * 0.5 * smoothstep(-0.4, 0.6, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
}

void light() {
	DIFFUSE_LIGHT += stufen(dot(NORMAL, LIGHT), ATTENUATION) * LIGHT_COLOR / PI;
}
