shader_type spatial;
// Comic-Stern vor der Mündung: heller Kern, gelbe und orange Zacken, dunkler Rand. Dreht sich immer zur Kamera.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "ansicht.gdshaderinc"
instance uniform float t : instance_index(1) = 1.0; // 0 bis 1
instance uniform float saat : instance_index(2) = 0.0; // jeder Stern sieht anders aus
instance uniform float groesse : instance_index(3) = 0.3; // Meter

void vertex() {
	vec4 v = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	v.xy += VERTEX.xy * groesse * mix(0.75, 1.15, sqrt(t));
	POSITION = abbilden(v, PROJECTION_MATRIX);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float w = atan(p.y, p.x) + saat;
	// ungleich lange, spitze Zacken
	float zacke = abs(fract(w * 7.0 / TAU) * 2.0 - 1.0);
	float nr = floor(w * 7.0 / TAU);
	float lang = 0.55 + 0.42 * fract(sin((mod(nr, 7.0) + floor(saat)) * 12.9898) * 43758.5);
	float rand = mix(lang, 0.30, pow(zacke, 0.65)) * (1.0 - t * t * 0.75);
	float r = length(p);
	if (r > rand) discard;
	float q = r / rand;
	// von innen her löst er sich auf
	if (r < (t - 0.45) * 0.8) discard;
	vec3 f = q < 0.42 ? vec3(1.0, 0.97, 0.82) : q < 0.68 ? vec3(1.0, 0.82, 0.30) : vec3(1.0, 0.45, 0.10);
	ALBEDO = q > 0.90 ? vec3(0.10, 0.07, 0.13) : f * (q < 0.68 ? 1.5 : 1.15);
}
