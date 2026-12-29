shader_type spatial;
// Wie comic.gdshader, aber mit gemalter Oberfläche für Stein und Holz, das man von nahem sieht
render_mode cull_back;
#include "comic.gdshaderinc"
#include "malerei.gdshaderinc"
uniform float glut = 1.0;
uniform float koernung = 1.0;
uniform float massstab = 1.6; // Pinselstriche je Meter, für Riesiges kleiner
varying float v_glut;
varying vec3 v_farbe;
varying vec3 v_ort;
varying vec3 v_achse;
varying vec3 v_welt;

void vertex() {
	v_glut = UV.x;
	v_farbe = eckfarbe(COLOR.rgb);
	v_welt = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_ort = VERTEX + MODEL_MATRIX[3].xyz * vec3(0.73, 0.0, 0.91); // jedes Stück bekommt eigene Flecken
	v_achse = NORMAL;
}

void fragment() {
	if (weggeschnitten(v_welt)) discard;
	vec3 f = bemalt(v_farbe, flaeche_uv(v_ort, v_achse) * massstab, koernung);
	ALBEDO = f * (1.0 - v_glut * 0.7);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float auf = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	EMISSION = v_farbe * v_glut * glut * 1.5 + himmel_rand * f * saum(NORMAL, VIEW, 0.34) * 0.35 * smoothstep(-0.2, 0.7, auf);
}

void light() {
	DIFFUSE_LIGHT += stufen(dot(NORMAL, LIGHT), ATTENUATION) * LIGHT_COLOR / PI;
}
