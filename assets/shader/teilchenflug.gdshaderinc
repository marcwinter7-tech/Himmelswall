// Flugbahn aller kleinen Teilchen. Das Spiel legt nur Start, Tempo und Größe fest, den Rest rechnet die Grafikkarte.
// Je Stück: Achse x der Instanz = Tempo, y = Größe je Richtung, z = Drehachse mal Drehtempo, Ursprung = Start.
// INSTANCE_CUSTOM: Startzeit, Dauer, Zeit bis zur Landung (0 = landet nie), Fall. Gleiche Bodenformel wie src/logik/gelaende.gd.
#include "comic.gdshaderinc"
uniform float uhr = 0.0;
uniform float hoehe = 17.0; // Mauerhöhe: so tief liegt die Wiese unter dem Laufweg
uniform float bremse = 0.0; // Luftwiderstand

float wiese_boden(vec2 q) {
	float h = sin(q.x * 0.055 + q.y * 0.021) * 0.9 + sin(q.y * 0.06 - q.x * 0.017 + 1.3) * 0.8 + sin(q.x * 0.13 + 2.0) * sin(q.y * 0.11) * 0.45;
	return (h + smoothstep(60.0, 150.0, -q.y) * 5.0) * smoothstep(4.0, 26.0, -q.y) - hoehe;
}

float grund(vec3 start, vec2 q) { return start.z > 0.0 && start.y > -3.0 && q.y > 0.0 ? 0.03 : wiese_boden(vec2(q.x, min(q.y, 0.0))); }

mat3 drehung(vec3 achse, float w) {
	float c = cos(w), s = sin(w), k = 1.0 - c;
	return mat3(vec3(c + achse.x * achse.x * k, achse.y * achse.x * k + achse.z * s, achse.z * achse.x * k - achse.y * s),
		vec3(achse.x * achse.y * k - achse.z * s, c + achse.y * achse.y * k, achse.z * achse.y * k + achse.x * s),
		vec3(achse.x * achse.z * k + achse.y * s, achse.y * achse.z * k - achse.x * s, c + achse.z * achse.z * k));
}

// Ort nach t Sekunden. tempo wird das Tempo in diesem Moment, liegt = seit wann es ruht
vec3 flug(vec3 p0, vec3 v0, float t, float landung, float fall, out vec3 tempo, out float liegt) {
	liegt = 0.0;
	if (bremse > 0.0) {
		float e = exp(-bremse * t);
		float sink = fall / bremse;
		tempo = vec3(v0.x, v0.y + sink, v0.z) * e - vec3(0.0, sink, 0.0);
		return p0 + vec3(v0.x, v0.y + sink, v0.z) * (1.0 - e) / bremse - vec3(0.0, sink * t, 0.0);
	}
	if (landung <= 0.0 || t < landung) {
		tempo = v0 - vec3(0.0, fall * t, 0.0);
		return p0 + v0 * t - vec3(0.0, 0.5 * fall * t * t, 0.0);
	}
	// Aufgeschlagen: zweimal hüpfen, ein Stück rollen, liegen bleiben
	vec3 p = p0 + v0 * landung;
	float rest = t - landung;
	float hoch = max(fall * landung - v0.y, 0.0) * 0.34;
	vec2 quer = v0.xz * 0.5;
	float luft = 0.0;
	tempo = vec3(0.0);
	for (int i = 0; i < 2; i++) {
		float d = 2.0 * hoch / fall;
		float s = min(rest, d);
		p.xz += quer * s;
		if (rest <= d) {
			luft = hoch * s - 0.5 * fall * s * s;
			rest = 0.0;
			break;
		}
		rest -= d;
		hoch *= 0.36;
		quer *= 0.55;
	}
	p.xz += quer * (1.0 - exp(-5.0 * rest)) / 5.0;
	liegt = rest;
	p.y = grund(p0, p.xz) + luft;
	return p;
}

// Bruchstück: fliegt, schlägt auf, bleibt liegen und versinkt am Ende im Boden. ecke und normale danach in Weltmaßen
void bruchstueck(mat4 m, vec4 eigen, inout vec3 ecke, inout vec3 normale) {
	vec3 p0 = m[3].xyz, v0 = m[0].xyz, g = m[1].xyz;
	float t = uhr - eigen.x, a = t / max(eigen.y, 0.001);
	if (t < 0.0 || a >= 1.0) { ecke = vec3(0.0, -900.0, 0.0); return; }
	vec3 tempo; float liegt;
	vec3 p = flug(p0, v0, t, eigen.z, eigen.w, tempo, liegt);
	float dick = min(g.x, min(g.y, g.z));
	if (p0.z < 0.0 && p0.y < -1.0) p.z = min(p.z, -0.3 - dick * 0.4); // prallt am Mauerfuß ab
	float dreht = length(m[2].xyz);
	vec3 achse = dreht > 0.001 ? m[2].xyz / dreht : vec3(0.0, 1.0, 0.0);
	mat3 r = drehung(achse, fract(p0.x * 7.31 + p0.z * 3.17) * 6.283 + dreht * (t - liegt));
	float da = smoothstep(0.0, 0.03, t + 0.012);
	if (eigen.z > 0.0) p.y += dick * 0.22 * smoothstep(0.0, 0.05, t - eigen.z) - length(g) * 0.75 * smoothstep(0.74, 1.0, a) * step(eigen.z, t);
	else da *= min(1.0, (1.0 - a) * 4.0);
	ecke = p + r * (ecke * g * da);
	normale = normalize(r * (normale / max(g, vec3(0.001))));
}
