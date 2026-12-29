shader_type spatial;
// Gewaltiges Mauerwerk: versetzte Quader mit Fugen, gebrochenen Kanten, Moos am Fuß und Wasserspuren.
// Das Netz liegt in Metern über dem Boden (y = 0 ist der Boden), der Verband steht auch in src/oberflaeche/welt/mauerwerk.gd.
render_mode cull_back;
#include "comic.gdshaderinc"
#include "malerei.gdshaderinc"
const float BREITE = 2.4;
varying vec3 v_ort;
varying vec3 v_achse;
varying vec3 v_welt;

float zufall(vec2 p) { return fract(sin(p.x * 1.71 + p.y * 7.93) * 43.7585); }
float fuge_x(float spalte, float reihe) { return spalte + 0.5 * mod(reihe, 2.0) + 0.17 * sin(spalte * 2.3 + reihe * 4.1); }

void vertex() {
	v_ort = VERTEX;
	v_achse = NORMAL;
	v_welt = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (weggeschnitten(v_welt)) discard;
	vec2 uv = flaeche_uv(v_ort, v_achse);
	vec3 g = texture(rauschen, uv * 0.13).rgb;
	vec3 fein = texture(rauschen, uv * 0.42).rgb;
	vec2 q = uv + vec2(fein.r - 0.5, g.r - 0.5) * vec2(0.10, 0.16); // krumme Fugen
	float reihe = floor(q.y);
	float x = q.x / BREITE;
	float s = floor(x - 0.5 * mod(reihe, 2.0));
	if (x < fuge_x(s, reihe)) s -= 1.0;
	else if (x >= fuge_x(s + 1.0, reihe)) s += 1.0;
	float links = (x - fuge_x(s, reihe)) * BREITE, rechts = (fuge_x(s + 1.0, reihe) - x) * BREITE;
	float unten = fract(q.y), oben = 1.0 - unten;
	vec2 rand = vec2(min(links, rechts), min(unten, oben));
	float r = 0.22;
	vec2 e = max(vec2(r) - rand, 0.0);
	float d = r - length(e); // Abstand zur Kante, mit runden Ecken
	float weich = clamp(length(fwidth(uv)) * 0.9, 0.012, 0.5);
	float fern = smoothstep(0.10, 0.55, weich); // weit weg verschwimmen die Fugen statt zu flimmern
	float stein = smoothstep(0.045 - weich, 0.045 + weich, d);
	float h1 = zufall(vec2(s, reihe)), h2 = zufall(vec2(reihe + 3.0, s));

	vec3 f = mix(vec3(0.335, 0.300, 0.270), vec3(0.440, 0.385, 0.310), smoothstep(0.3, 0.9, h1));
	f = mix(f, vec3(0.255, 0.240, 0.265), step(0.76, h2) * 0.75);
	f *= 0.90 + 0.22 * h2;
	f = bemalt(f, uv + vec2(h1, h2) * 9.0, 1.1);
	// Gemalte Kanten: oben und links hell, unten und rechts dunkel
	float fase = 1.0 - smoothstep(0.10, 0.17 + weich, d);
	vec2 zu = vec2(links < rechts ? -1.0 : 1.0, unten < oben ? -1.0 : 1.0) * (rand.x < rand.y ? vec2(1.0, 0.0) : vec2(0.0, 1.0));
	f *= 1.0 + fase * stein * (1.0 - fern) * (zu.y * 0.24 - zu.x * 0.10);
	// Ein paar Risse und Abplatzer
	float riss = (1.0 - smoothstep(0.02, 0.06 + weich, texture(rauschen, uv * 0.085 + h1).g)) * step(0.62, h1);
	f *= 1.0 - riss * 0.32 * (1.0 - fern);
	vec3 moertel = vec3(0.115, 0.100, 0.125) + g.r * 0.05;
	f = mix(mix(moertel, f, stein), f * 0.80, fern);
	// Wasserspuren unter jedem Gesims, Schatten darunter
	float g6 = mod(v_ort.y - 5.0, 6.0); // 0 = auf dem Gesims, 6 = direkt darunter
	f *= 1.0 - 0.30 * smoothstep(4.4, 5.3, g6);
	f *= 1.0 - 0.16 * smoothstep(0.55, 0.75, texture(rauschen, vec2(uv.x * 0.21, uv.y * 0.012)).r) * smoothstep(1.0, 5.0, g6);
	// Moos: dicht am Fuß, in Fugen und auf den Gesimsen
	float moos = smoothstep(9.0, 0.0, v_ort.y) * 0.62 + smoothstep(0.9, 0.0, g6) * 0.35 + (1.0 - stein) * 0.16 * (1.0 - fern);
	float m = smoothstep(0.56, 0.64, moos + (g.r - 0.5) * 0.95 + (fein.b - 0.5) * 0.25);
	vec3 gruen = mix(vec3(0.075, 0.155, 0.050), vec3(0.165, 0.300, 0.060), smoothstep(0.4, 0.62, fein.r));
	f = mix(f, gruen, m * 0.92);
	f *= mix(0.62, 1.0, smoothstep(-0.5, 2.5, v_ort.y)); // Fuß im Schatten der Wiese

	vec3 kipp = (abs(v_achse.x) > 0.5 ? vec3(0.0, zu.y, zu.x) : vec3(zu.x, zu.y, 0.0)) * fase * stein * 0.45 * (1.0 - fern) * (1.0 - m);
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * kipp);
	ALBEDO = f;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = himmel_rand * f * 0.10 * smoothstep(0.0, 30.0, v_ort.y);
}

void light() {
	DIFFUSE_LIGHT += stufen(dot(NORMAL, LIGHT), ATTENUATION) * LIGHT_COLOR / PI;
}
