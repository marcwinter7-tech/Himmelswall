shader_type spatial;
// Häuser: jedes bekommt über seine Zusatzwerte eigene Dach-, Putz- und Ladenfarben. "licht" dunkelt die Fenster mit der Dorfstimmung ab.
render_mode cull_back;
#include "comic.gdshaderinc"
#include "malerei.gdshaderinc"
uniform float licht = 1.0;
varying float v_glut;
varying vec3 v_farbe;
varying vec3 v_ort;
varying vec3 v_achse;
varying vec3 v_welt;
varying float v_hell;

const vec3 DACH[5] = { vec3(0.552, 0.090, 0.042), vec3(0.420, 0.120, 0.055), vec3(0.330, 0.085, 0.075), vec3(0.560, 0.200, 0.060), vec3(0.170, 0.200, 0.290) };
const vec3 PUTZ[5] = { vec3(0.862, 0.745, 0.527), vec3(0.800, 0.560, 0.290), vec3(0.760, 0.480, 0.390), vec3(0.560, 0.660, 0.640), vec3(0.850, 0.800, 0.680) };
const vec3 LADEN[5] = { vec3(0.080, 0.212, 0.254), vec3(0.420, 0.070, 0.050), vec3(0.110, 0.260, 0.100), vec3(0.560, 0.360, 0.080), vec3(0.120, 0.130, 0.300) };

void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	v_glut = UV.x;
	v_farbe = eckfarbe(COLOR.rgb);
	int teil = int(UV2.x + 0.5);
	if (teil == 1) v_farbe *= DACH[int(c.x * 4.99)] / DACH[0];
	else if (teil == 2) v_farbe = PUTZ[int(c.y * 4.99)] * mix(1.0, v_farbe.r / PUTZ[0].r, 0.3); // große Wände: nur ein Hauch der eingerechneten Ecken
	else if (teil == 4) v_farbe = vec3(0.392, 0.332, 0.238) * mix(1.0, v_farbe.r / 0.392, 0.3);
	else if (teil == 5) v_farbe = vec3(0.686, 0.610, 0.456) * mix(1.0, v_farbe.r / 0.686, 0.3);
	else if (teil == 3) v_farbe *= LADEN[int(c.z * 4.99)] / LADEN[0];
	v_hell = smoothstep(0.0, 0.25, licht * 1.35 - c.w * 0.95); // bei schlechter Stimmung geht Haus für Haus das Licht aus
	v_welt = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_ort = VERTEX;
	v_achse = NORMAL;
}

void fragment() {
	if (weggeschnitten(v_welt)) discard;
	vec3 f = bemalt(v_farbe, flaeche_uv(v_ort, v_achse) + v_welt.xz * 0.02, 0.75);
	ALBEDO = mix(f, mix(vec3(0.10, 0.12, 0.20), vec3(0.45, 0.22, 0.05), v_hell), v_glut);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = vec3(1.0, 0.60, 0.20) * v_glut * v_hell * 0.85
		+ himmel_rand * f * saum(NORMAL, VIEW, 0.4) * 0.35 * smoothstep(-0.2, 0.6, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
}

void light() {
	DIFFUSE_LIGHT += stufen(dot(NORMAL, LIGHT), ATTENUATION) * LIGHT_COLOR / PI;
}
