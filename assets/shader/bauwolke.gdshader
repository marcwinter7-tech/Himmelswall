shader_type spatial;
// Staubstöße beim Hochbau: Jeder Ballen kennt seinen Moment (Zusatzwerte: Startzeit, Dauer, Größe, Saat), die Farbe trägt die Flugrichtung.
// Alles hängt nur an "zeit", darum läuft es bei allen Mitspielern gleich und lässt sich überspringen.
render_mode cull_back, shadows_disabled, world_vertex_coords;
#include "comic.gdshaderinc"
uniform vec3 farbe : source_color = vec3(0.80, 0.75, 0.66);
uniform float zeit = 0.0;

void vertex() {
	vec4 z = INSTANCE_CUSTOM;
	vec3 mitte = MODEL_MATRIX[3].xyz;
	float t = (zeit - z.x) / z.y;
	if (t <= 0.0 || t >= 1.0) {
		VERTEX = mitte;
	} else {
		float g = z.z * smoothstep(0.0, 0.10, t) * (0.55 + 0.75 * t) * (1.0 - smoothstep(0.55, 1.0, t));
		float raus = 1.0 - pow(1.0 - t, 2.6); // schießt los und bremst
		VERTEX = mitte + (VERTEX - mitte) * g + COLOR.xyz * raus + vec3(0.0, -1.2 * t * t * COLOR.a, 0.0);
	}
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
