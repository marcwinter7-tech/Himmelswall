shader_type spatial;
// Bauschige Rauch- und Staubballen ohne Durchsicht: steigen auf, wachsen und schrumpfen wieder weg.
// Zusatzwerte je Ballen: Startzeit 0..1, Tempo, Größe, Drift
render_mode cull_back, shadows_disabled;
#include "comic.gdshaderinc"
uniform vec3 farbe : source_color = vec3(0.9);
uniform float steigen = 7.0; // Meter in einem Leben
uniform float dauer = 6.0;
uniform float lauf = -1.0; // unter 0: endlos (Schornstein), sonst 0..1 einmal (Staub)
uniform float dichte = 1.0; // Anteil der sichtbaren Ballen

void vertex() {
	vec4 z = INSTANCE_CUSTOM;
	float t = lauf < 0.0 ? fract(TIME / dauer * (0.8 + z.y * 0.4) + z.x) : clamp(lauf * (1.0 + z.x * 0.5) - z.x * 0.35, 0.0, 1.0);
	float g = z.z * (lauf < 0.0 ? smoothstep(0.0, 0.25, t) * (0.30 + t * 1.15) * smoothstep(1.0, 0.55, t) : smoothstep(0.0, 0.12, t) * (0.6 + t * 0.9) * smoothstep(1.0, 0.55, t));
	g *= step(fract(z.x * 7.31), dichte);
	VERTEX = VERTEX * g;
	VERTEX.y += steigen * (lauf < 0.0 ? t : sqrt(t)) * (0.7 + z.y * 0.6);
	if (lauf < 0.0) VERTEX.xz += vec2(t * t * 4.5 + sin(z.x * 40.0) * 0.45 * t, cos(z.x * 57.0) * 0.5 * t);
	else VERTEX.z += sqrt(t) * (z.w - 0.5) * 8.0;
}

void fragment() {
	ALBEDO = farbe;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = farbe * 0.10;
}

void light() {
	float n = dot(NORMAL, LIGHT);
	float hell = 0.45 + 0.30 * smoothstep(-0.25, 0.25, n) + 0.25 * smoothstep(0.45, 0.70, n);
	DIFFUSE_LIGHT += hell * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION) * LIGHT_COLOR / PI;
}
