shader_type spatial;
// Grasbüschel und Blumen: unten wie der Boden, Spitzen heller, wiegen sich im Wind
render_mode cull_disabled, shadows_disabled;
#include "comic.gdshaderinc"
#include "wiese.gdshaderinc"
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
	float front = wellenfront(o.xz);
	if (front > 0.0) { // von der Druckwelle weggedrückt
		vec2 fort = normalize(o.xz - druckwelle.xy);
		VERTEX += (inverse(MODEL_MATRIX) * vec4(fort.x, -0.45, fort.y, 0.0)).xyz * hoch * front * 0.55;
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
