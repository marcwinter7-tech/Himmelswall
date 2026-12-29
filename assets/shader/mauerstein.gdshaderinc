// Mauerwerk malen. Mit FLUG davor bewegt der Vertex-Teil einzelne Quader (siehe flugstein.gdshader), sonst steht die Mauer still.
#include "comic.gdshaderinc"
#include "malerei.gdshaderinc"
const float BREITE = 2.4;
varying vec3 v_ort;
varying vec3 v_achse;
varying vec3 v_welt;

float zufall(vec2 p) { return fract(sin(p.x * 1.71 + p.y * 7.93) * 43.7585); }
float fuge_x(float spalte, float reihe) { return spalte + 0.5 * mod(reihe, 2.0) + 0.17 * sin(spalte * 2.3 + reihe * 4.1); }

#ifdef FLUG
// Fliegende Quader beim Hochbau: je Stein Landezeit, Flugdauer, Saat, Art in INSTANCE_CUSTOM,
// Startversatz (xyz) und Bogenhöhe in COLOR. Art: 0 und 1 Verblendstein (Feld, Dorf), 2 Kernblock, 4 Wandvorlage (wächst hoch),
// 5 Splitter (platzt beim Einschlag ab und fällt: COLOR = Geschwindigkeit xyz und Fallbeschleunigung). Bemalt wird immer nach dem Ruheplatz, darum passt das Muster beim Einrasten nahtlos.
uniform float zeit = 0.0; // Sekunden seit Beginn des Hochbaus
uniform float boden_y = 0.0; // Welthöhe des Mauerfußes
uniform float wucht = 1.0; // 0 = kein Nachfedern
uniform float glimmen = 1.0; // 0 bei ausgeschalteten Blitzen
uniform float ruhe = 1000000.0; // ab dieser Zeit steht alles still und ohne Glimmen: dann übernimmt die stehende Mauer
uniform float dreh = 1.0; // wie stark sich die Steine im Flug drehen
uniform vec4 stoss = vec4(0.0, 0.0, -100.0, 0.0); // Druckwelle des Schlusssteins durch die Verblendsteine: Mitte x, Mitte y über dem Mauerfuß, Radius, Stärke
varying float v_kern;
varying float v_saat;
varying float v_glut;
varying vec3 v_kante; // Abstand zu den Kanten des Quaders in Metern (x, y, z), nur für Kernblöcke

mat3 drehung(vec3 a, float w) {
	float s = sin(w), c = cos(w), k = 1.0 - c;
	return mat3(vec3(c + a.x * a.x * k, a.y * a.x * k + a.z * s, a.z * a.x * k - a.y * s),
		vec3(a.x * a.y * k - a.z * s, c + a.y * a.y * k, a.z * a.y * k + a.x * s),
		vec3(a.x * a.z * k + a.y * s, a.y * a.z * k - a.x * s, c + a.z * a.z * k));
}

void vertex() {
	vec4 z = INSTANCE_CUSTOM;
	vec3 mitte = MODEL_MATRIX[3].xyz;
	v_ort = VERTEX - vec3(0.0, boden_y, 0.0);
	v_achse = NORMAL;
	v_kern = step(1.5, z.w);
	vec3 mass = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 lokal = (inverse(MODEL_MATRIX) * vec4(VERTEX, 1.0)).xyz; // -0,5..0,5
	v_kante = (0.5 - abs(lokal)) * mass + step(0.4999, abs(NORMAL)) * 100.0; // die Fläche selbst zählt nicht als Kante
	v_saat = z.z;
	v_glut = 0.0;
	float u = (zeit - z.x) / z.y + 1.0;
	float wach = 1.0 - smoothstep(ruhe - 0.45, ruhe - 0.05, zeit); // läuft vor der Übergabe sauber auf 0
	if (z.w > 4.5) { // Splitter: platzt ab, dreht sich, fällt und wird dabei kleiner
		float tau = zeit - z.x;
		float w = tau / z.y;
		if (tau < 0.0 || w >= 1.0) {
			VERTEX = mitte + vec3(0.0, -4.0, 0.0);
		} else {
			vec3 achse = normalize(vec3(sin(z.z * 37.0), cos(z.z * 53.0), cos(z.z * 37.0)));
			mat3 d = drehung(achse, tau * (5.0 + 9.0 * fract(z.z * 7.7)));
			VERTEX = mitte + d * (VERTEX - mitte) * (1.0 - w * w * w) + COLOR.xyz * tau + vec3(0.0, -0.5 * COLOR.w * tau * tau, 0.0);
			NORMAL = d * NORMAL;
		}
		v_ort = vec3(lokal.x * mass.x + z.z * 40.0, lokal.y * mass.y + 20.0, lokal.z * mass.z);
	} else if (z.w > 3.5) { // Wandvorlage: wächst von unten hoch, das Muster bleibt dabei stehen
		float w = clamp(u, 0.0, 1.0);
		float fuss = mitte.y - 0.5 * mass.y;
		VERTEX.y = fuss + (VERTEX.y - fuss) * (1.0 - pow(1.0 - w, 3.0)) * step(0.0001, w);
		if (w <= 0.0) VERTEX = mitte - vec3(0.0, 0.5 * mass.y, 0.0);
		v_ort = VERTEX - vec3(0.0, boden_y, 0.0);
		v_kern = 0.0;
		v_glut = step(0.0, u) * exp(-max(zeit - z.x, 0.0) * 4.0) * wach;
	} else if (u <= 0.0) {
		VERTEX = mitte; // noch nicht unterwegs: zu einem Punkt geschrumpft
	} else {
		vec3 n = vec3(0.0, 0.0, COLOR.z < 0.0 ? -1.0 : 1.0); // aus dieser Richtung wird eingeschoben
		float vor = mix(2.4, 11.6, v_kern);
		vec3 warte = n * vor + vec3(0.0, 0.5 * v_kern, 0.0);
		vec3 weg = vec3(0.0);
		if (u < 0.8) { // Flug im Bogen, dreht sich aus und bleibt kurz vor der Lücke stehen
			float e = 1.0 - pow(1.0 - u / 0.8, 1.6);
			weg = mix(COLOR.xyz, warte, e) + vec3(0.0, COLOR.w * 4.0 * e * (1.0 - e), 0.0);
			float rest = (1.0 - e) * (1.0 - e);
			vec3 achse = normalize(vec3(sin(z.z * 37.0), 0.35 * cos(z.z * 53.0), cos(z.z * 37.0)));
			mat3 d = drehung(achse, rest * (4.0 + 5.0 * fract(z.z * 7.7)) * mix(1.0, 0.45, v_kern) * dreh);
			VERTEX = mitte + d * (VERTEX - mitte) * smoothstep(0.0, 0.06, u);
			NORMAL = d * NORMAL;
		} else if (u < 1.0) { // Einschub mit Wucht
			float w = (u - 0.8) / 0.2;
			weg = warte * (1.0 - w * w * w);
		} else { // Nachfedern
			float tau = zeit - z.x;
			float schwer = mix(1.0, 2.6, v_kern);
			weg = -n * 0.11 * schwer * wucht * exp(-tau * 9.0 / schwer) * sin(tau * 26.0 / schwer) * wach;
			v_glut = exp(-tau * 4.0) * wach;
			if (v_kern < 0.5 && stoss.w > 0.0) { // die Druckwelle läuft als Ring durch die Mauer: jeder Stein wird kurz herausgedrückt
				float d = length(vec2(mitte.x - stoss.x, mitte.y - boden_y - stoss.y));
				float ring = exp(-pow((d - stoss.z) / 5.0, 2.0)) * stoss.w * wach / (1.0 + d * 0.025);
				weg += n * 0.17 * ring;
				v_glut += 0.45 * ring;
			}
		}
		VERTEX += weg;
	}
	v_welt = VERTEX;
}
#else
void vertex() {
	v_ort = VERTEX;
	v_achse = NORMAL;
	v_welt = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
#endif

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

#ifdef FLUG
	if (v_kern > 0.5) { // Kernblock: ein einziger roher Stein mit behauenen Kanten
		float hk = fract(v_saat * 13.7);
		f = bemalt(mix(vec3(0.250, 0.228, 0.215), vec3(0.345, 0.305, 0.262), hk), uv * 0.5 + hk * 30.0, 1.5);
		f *= 1.0 - 0.28 * (1.0 - smoothstep(0.02, 0.07, texture(rauschen, uv * 0.045 + hk).g)); // Adern
		float kk = min(v_kante.x, min(v_kante.y, v_kante.z));
		float schlag = texture(rauschen, uv * 0.3).b * 0.18;
		f *= 1.0 + 0.30 * (1.0 - smoothstep(0.10, 0.34 + schlag, kk)) * (v_kante.y < 0.5 && v_ort.y > 0.0 ? 1.0 : 0.6); // helle, abgeschlagene Kanten
		f *= 1.0 - 0.35 * (1.0 - smoothstep(0.0, 0.07, kk));
		stein = 1.0;
		fern = 1.0;
		m = 0.0;
	} else {
		f = mix(f, f * 1.25 + vec3(0.16, 0.12, 0.07), v_glut * 0.8 * glimmen); // frisch gesetzt: kurz heller, so sieht man die Welle laufen
	}
#endif
	vec3 kipp = (abs(v_achse.x) > 0.5 ? vec3(0.0, zu.y, zu.x) : vec3(zu.x, zu.y, 0.0)) * fase * stein * 0.45 * (1.0 - fern) * (1.0 - m);
#ifdef FLUG
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * kipp * (1.0 - v_kern)); // am Ruheplatz genau wie die stehende Mauer
#else
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * kipp);
#endif
	ALBEDO = f;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = himmel_rand * f * 0.10 * smoothstep(0.0, 30.0, v_ort.y);
#ifdef FLUG
	EMISSION += vec3(1.0, 0.62, 0.25) * v_glut * 0.25 * glimmen; // kurzes warmes Aufglimmen beim Einrasten
#endif
}

void light() {
	DIFFUSE_LIGHT += stufen(dot(NORMAL, LIGHT), ATTENUATION) * LIGHT_COLOR / PI;
}
