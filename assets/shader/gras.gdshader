shader_type spatial;
// Grasbüschel und Blumen: unten wie der Boden, Spitzen heller, wiegen sich im Wind
render_mode cull_disabled, shadows_disabled;
#include "comic.gdshaderinc"
#include "wiese.gdshaderinc"
#include "druckwelle.gdshaderinc"
uniform float wind = 1.0;
varying vec3 v_farbe;

void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float hoch = UV2.y;
	float bluete = UV.y;
	vec3 boden = wiesenfarbe(o.xz) * (1.0 - 0.20 * wolkenschatten(o.xz, TIME));
	vec3 halm = boden * mix(0.80, 1.55, clamp(hoch * 1.5, 0.0, 1.0)) + vec3(0.03, 0.02, 0.0) * hoch;
	v_farbe = mix(halm, COLOR.rgb * COLOR.rgb, step(0.5, bluete));
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float welle = sin(TIME * 1.6 + w.x * 0.22 + w.z * 0.13) + 0.6 * sin(TIME * 3.7 + w.x * 0.9);
	VERTEX.x += welle * hoch * hoch * 0.13 * wind;
	if (druckwelle.w + beben.w > 0.0) {
		vec3 fort = vec3(0.0);
		vec2 weg = wellenweg(o.xz);
		float alter = wellenalter(weg);
		if (druckwelle.w * alter > 0.0) { // die Front legt das Gras flach, dann federt es zurück
			float bogen = druckwelle.w * smoothstep(0.0, 0.07, alter) * exp(-2.3 * alter) * cos(5.2 * alter);
			fort = geneigt(wellenrichtung(weg), max(w.y - o.y, 0.0), clamp(bogen * 1.6, -0.7, 1.4));
			v_farbe *= 1.0 + 0.55 * bogen * hoch; // die helle Unterseite der Halme
		}
		fort.xz += vec2(sin(bauzeit * 71.0 + o.x * 5.0 + o.z * 3.0), cos(bauzeit * 63.0 + o.x * 3.0)) * zittern(o.xz) * hoch * 0.10;
		VERTEX += (inverse(MODEL_MATRIX) * vec4(fort, 0.0)).xyz;
	}
	NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(0.0, 1.0, 0.0, 0.0)).xyz); // wie der Boden beleuchtet
}

void fragment() {
	ALBEDO = v_farbe;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}

void light() {
	DIFFUSE_LIGHT += smoothstep(0.0, 0.35, dot(NORMAL, LIGHT)) * smoothstep(0.08, 0.72, ATTENUATION) * LIGHT_COLOR / PI;
}
