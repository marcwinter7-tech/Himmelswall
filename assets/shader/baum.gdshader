shader_type spatial;
// Bäume, Büsche, Schilf: Aussehen und Wind genau wie comic.gdshader, dazu biegen sie sich beim Hochbau unter der Druckwelle
render_mode cull_back;
#include "comic.gdshaderinc"
#include "druckwelle.gdshaderinc"
uniform vec3 toenung : source_color = vec3(1.0);
uniform float glut = 1.0;
uniform vec3 glut_farbe : source_color = vec3(1.0);
uniform float wind = 0.0;
uniform float biegsam = 0.1; // Neigung je Meter Höhe, wenn die Welle voll trifft
uniform float schwingen = 5.5; // wie schnell es zurückschwingt
varying float v_glut;
varying vec3 v_farbe;

void vertex() {
	v_glut = UV.x;
	v_farbe = mix(eckfarbe(COLOR.rgb), eckfarbe(COLOR.rgb) * toenung * 1.6, clamp(UV.y, 0.0, 1.0));
	if (wind > 0.0) {
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float s = sin(TIME * 1.3 + w.x * 0.15 + w.z * 0.2) + 0.5 * sin(TIME * 2.9 + w.x * 0.6);
		VERTEX.x += s * wind * max(VERTEX.y, 0.0) * max(VERTEX.y, 0.0) * 0.01;
	}
	if (druckwelle.w + beben.w > 0.0) {
		vec3 o = MODEL_MATRIX[3].xyz;
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float h = max(w.y - o.y, 0.0);
		float eigen = fract(sin(dot(o.xz, vec2(12.98, 78.23))) * 437.58); // jeder Baum schwingt etwas anders
		vec3 fort = vec3(0.0);
		vec2 weg = wellenweg(o.xz);
		float alter = wellenalter(weg);
		float laub = zittern(o.xz) * 0.5;
		if (druckwelle.w * alter > 0.0) {
			float bogen = druckwelle.w * exp(-1.5 * alter) * sin(alter * schwingen * (0.88 + 0.24 * eigen));
			fort = geneigt(wellenrichtung(weg), h, clamp(bogen * biegsam * h, -0.9, 1.1));
			v_farbe *= 1.0 + 0.55 * bogen * min(h * biegsam, 1.0); // das Laub zeigt seine helle Seite, so läuft die Welle sichtbar durch den Wald
			laub += druckwelle.w * exp(-2.2 * alter) * smoothstep(0.0, 0.1, alter);
		}
		fort.xz += vec2(sin(bauzeit * 61.0 + w.y * 2.3 + w.z * 1.7 + eigen * 6.0), cos(bauzeit * 53.0 + w.y * 1.9 + w.x * 1.7)) * laub * min(h * biegsam, 1.0) * 0.16;
		VERTEX += (inverse(MODEL_MATRIX) * vec4(fort, 0.0)).xyz;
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
