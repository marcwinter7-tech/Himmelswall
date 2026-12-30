// Die drei Anführer: riesig und träge, jeder Schritt mit Gewicht. Jeder hat seinen eigenen Charakter:
//   0 Moosbuckel  verschlafener Berg auf vier Pfoten: stützt sich beim Gehen auf die Fäuste, der Buckel schwabbelt nach
//   1 Brummfels   Raufbold: rollt die Schultern, trommelt sich beim Brüllen neben den Splitter, schlägt Haken
//   2 Hügelkönig  stolz und aufrecht: hält den Kopf mit der Krone ruhig, stampft gemessen, richtet mit einer Faust von oben
// Körperteile (UV2.x) stehen in werkzeuge/modelle/brocken_anfuehrer.py, UV2.y sagt, wie locker ein Punkt sitzt.
#include "kern.gdshaderinc"
instance uniform vec4 anf : instance_index(7) = vec4(0.0); // x welcher Anführer (0 bis 2), y Brüllen 0..1 (0 = keins), z Wut 0..1, w Wurf 0..1 (losgelassen wird bei WURF_LOS)
instance uniform vec4 kopf : instance_index(8) = vec4(0.0); // x drehen, y nicken (nach unten über 0), z neigen (Bogenmaß), w Schritt je Doppeltakt in Metern
instance uniform vec4 schlenker : instance_index(9) = vec4(0.0); // Arme und Bauch hinken nach: x seitlich, y auf und ab, z vor und zurück, w Knie weich (0..1)

const vec3 HUEFTE[3] = { vec3(1.25, 2.1, -0.2), vec3(1.35, 2.4, 0.0), vec3(1.9, 3.2, -0.1) }; // x je Seite gespiegelt
const vec3 KNOECHEL[3] = { vec3(1.3, 0.5, -0.25), vec3(1.4, 0.6, -0.2), vec3(2.0, 0.8, -0.3) };
const vec3 SCHULTER[3] = { vec3(2.4, 4.1, 0.3), vec3(3.1, 5.7, 0.1), vec3(4.1, 7.3, 0.0) };
const vec3 ELLBOGEN[3] = { vec3(2.85, 3.35, 0.5), vec3(3.6, 4.95, 0.2), vec3(4.8, 6.2, 0.25) };
const float ARMLANG[3] = { 2.8, 3.4, 4.6 }; // Schulter bis Faust
const vec3 NACKEN[3] = { vec3(0.0, 4.0, 0.7), vec3(0.0, 6.35, 0.6), vec3(0.0, 10.0, 0.2) }; // beim König hoch oben, damit die Krone am Splitter bleibt
const vec3 KIEFER[3] = { vec3(0.0, 3.55, 0.9), vec3(0.0, 6.4, 0.9), vec3(0.0, 8.4, 0.6) };
const vec3 MUND[3] = { vec3(0.0, 3.68, 2.55), vec3(0.0, 6.5, 2.1), vec3(0.0, 8.68, 2.45) }; // Oberkante der Mundhöhle
const vec3 AUGEN[3] = { vec3(0.55, 4.39, 2.70), vec3(0.42, 7.04, 2.21), vec3(0.75, 9.48, 2.66) };
const vec3 DREHPUNKT[3] = { vec3(0.0, 4.6, 0.0), vec3(0.0, 5.0, 0.3), vec3(0.0, 9.0, 0.0) }; // nahe am Splitter, damit er ruhig bleibt
const float STAUCHPUNKT[3] = { 2.0, 2.2, 3.0 };
const float RING[3] = { 4.0, 5.0, 6.5 }; // Körpermitte, um sie schwillt er beim Platzen an
// Die Schwachstelle: siehe werte.gd. Der Splitter macht die Körperbewegung nur zum Teil mit und entfernt sich nie weiter als FREI.
const vec3 TREFFPUNKT[3] = { vec3(0.0, 6.7, -0.5), vec3(0.0, 5.0, 3.3), vec3(0.0, 11.9, -0.4) };
const vec3 SPLITTER[3] = { vec3(0.04, 6.40, -0.66), vec3(0.07, 5.02, 2.29), vec3(0.03, 11.59, -0.10) }; // Schwerpunkt der Kristalle im Modell
const float SPLITTER_MIT[3] = { 0.55, 0.5, 0.8 };
const float SPLITTER_HIN = 0.65; // so weit rückt er schon in Ruhe vom Platz im Modell zum Treffpunkt
const float SPLITTER_HOCH[3] = { 0.40, 0.0, 0.0 }; // beim Moosbuckel höher: Bei flachen Schüssen aus der Ferne schirmt sonst der Körper den sichtbaren Splitter ab
const float SPLITTER_FREI[3] = { 0.15, 0.42, 0.55 };

const float STAND = 0.62; // so lange ist ein Fuß je Doppelschritt am Boden
const float WURF_LOS = 0.6;
// Wie weit der Rumpf bei jedem Schritt geht: x Wiegen auf und ab, y Einsacken beim Aufsetzen, z seitlich kippen, w Schultern drehen
const vec4 GANG_RUMPF[3] = { vec4(0.10, 0.30, 0.13, 0.09), vec4(0.12, 0.26, 0.085, 0.17), vec4(0.14, 0.34, 0.05, 0.06) };
const vec2 GANG_SCHUB[3] = { vec2(0.32, 0.20), vec2(0.26, 0.22), vec2(0.30, 0.22) }; // Gewicht aufs Standbein, nach vorn fallen
const float FUSS_HOCH[3] = { 0.75, 0.95, 1.35 };

struct Haltung {
	float stauch, vor, seite, dreh, dick;
	vec3 schub;
	float becken; // Becken dreht gegen die Schultern
	float nick, schau, neig, maul; // Kopf: nicken (über 0 nach unten), drehen, neigen, Maul 0..1
};
struct Arm {
	float vor, hoch, beug, quer; // vor und hoch an der Schulter, Ellbogen, quer vor den Körper
	float tief; // so viel reicht die Faust weiter nach unten (stützt sich ab)
};

// Einsacken nach dem Aufsetzen: schnell hinein, langsam hinaus (v Anteil des Schritts)
float sack(float v) { return v <= 0.0 ? 0.0 : (v / 0.10) * exp(1.0 - v / 0.10); }

// Rumpf über den Schritt: x Höhe, y vor/zurück, z seitlich kippen, w drehen. Bei jedem Vielfachen von PI setzt ein Fuß auf, bei 0 der linke.
vec4 gangbild(float t, int a) {
	float v = fract(t / PI);
	vec4 g = GANG_RUMPF[a];
	return vec4(-g.x * cos(TAU * (v - 0.10)) - g.y * sack(v), GANG_SCHUB[a].y * cos(TAU * (v + 0.04)), -g.z * sin(t - 0.35), g.w * cos(t - 0.3));
}

// Weg eines Fußes über den Doppelschritt: x vor/zurück -1..1, y gehoben 0..1, z Fußspitze (über 0 zeigt sie nach unten).
// Er hebt sich schwer, schwebt nach vorn und fällt dann.
vec3 fussweg(float c) {
	if (c < STAND) {
		float s = c / STAND;
		return vec3(1.0 - 2.0 * s, 0.0, 0.35 * weich(0.86, 1.0, s) - 0.22 * (1.0 - weich(0.0, 0.10, s)));
	}
	float w = (c - STAND) / (1.0 - STAND);
	float faellt = weich(0.66, 1.0, w);
	return vec3(-1.0 + 2.0 * weich(0.0, 0.86, w), weich(0.0, 0.55, w) * (1.0 - faellt * faellt), 0.35 * (1.0 - weich(0.0, 0.5, w)) - 0.22 * weich(0.4, 0.9, w));
}

vec3 rumpf(vec3 p, Haltung h, mat3 m, int a) {
	p.y = STAUCHPUNKT[a] + (p.y - STAUCHPUNKT[a]) * h.stauch;
	p.xz *= inversesqrt(h.stauch);
	p = m * (p - DREHPUNKT[a]) + DREHPUNKT[a];
	vec3 mitte = vec3(0.0, RING[a], 0.0);
	p = (p - mitte) * h.dick + mitte;
	return p + h.schub;
}

// Rund um den Splitter des Moosbuckels gibt das Moos nach und wächst mit ihm hoch, sonst schwebte er darüber. Innen (bis KRAGEN.x) gehen auch Pilze, Blumen und Bäumchen ganz mit.
const vec2 KRAGEN = vec2(1.65, 3.1);

// Hier steht der Splitter: nahe bei der Schwachstelle, die Körperbewegung macht er nur zum Teil mit. q: sein Platz im Modell, beim König mit dem Kopf gedreht
vec3 splitterplatz(vec3 q, Haltung h, mat3 m, int a) {
	vec3 platz = mix(SPLITTER[a], TREFFPUNKT[a], SPLITTER_HIN) + (rumpf(q, h, m, a) - SPLITTER[a]) * SPLITTER_MIT[a];
	return TREFFPUNKT[a] + begrenzt(platz - TREFFPUNKT[a], SPLITTER_FREI[a]) + vec3(0.0, SPLITTER_HOCH[a], 0.0);
}

void bewegen(vec2 uv2, inout vec3 p, inout vec3 n) {
	int teil = int(uv2.x + 0.5);
	int a = int(anf.x + 0.5);
	float locker = uv2.y;
	float takt = lauf.x, gang = lauf.y, eigen = lauf.w, uhr = wesen.w;
	float da = wesen.x, tod = wesen.y, taumel = stoss.w;
	float ruf = anf.y, wut = anf.z, wurf = anf.w;
	float lr = p.x < 0.0 ? -1.0 : 1.0;
	vec3 p0 = p;
	float gr = RING[a] / 4.0; // Größe gegenüber dem Moosbuckel

	// --- Gang ---
	vec4 g = gangbild(takt, a);
	float v = fract(takt / PI);
	Haltung h;
	h.stauch = 1.0 - gang * 0.045 * sack(v);
	h.vor = gang * ((a == 0 ? 0.13 : (a == 1 ? 0.10 : 0.02)) + 0.05 * sack(v)) + 0.07 * wut;
	h.seite = gang * (g.z + lauf.z * 0.6);
	h.dreh = gang * g.w;
	h.dick = 1.0;
	h.schub = vec3(-GANG_SCHUB[a].x * sin(takt - 0.2) * gang, g.x * gang, g.y * gang);
	h.becken = -gang * g.w * 2.2;
	// Der Kopf kommt einen Moment später an als der Körper, der König hält ihn fast still
	h.nick = kopf.y + gang * (a == 2 ? 0.05 : 0.13) * sack(fract(takt / PI - 0.09)) - h.vor * (a == 2 ? 0.7 : 0.4);
	h.schau = kopf.x - h.dreh * 0.8;
	h.neig = kopf.z - h.seite * (a == 2 ? 0.8 : 0.4);
	h.maul = miene.z;

	Arm r;
	r.tief = 0.0; r.quer = 0.0;
	float seitenfuss = lr < 0.0 ? 0.0 : 0.5;
	if (a == 0) {
		// Vierbeinig: Die Faust geht mit dem Fuß der anderen Seite und trägt Gewicht
		vec3 f = fussweg(fract(takt / TAU + seitenfuss + 0.46));
		float winkel = asin(clamp(f.x * kopf.w * 0.5 * STAND / ARMLANG[0], -0.8, 0.8));
		r.vor = mix(0.1, 0.16 + winkel, gang);
		r.beug = 0.12 + gang * 0.45 * f.y;
		r.hoch = 0.04 + gang * 0.16 * f.y;
		r.tief = mix(0.42, (0.45 + ARMLANG[0] * (1.0 - cos(winkel + 0.16))) * (1.0 - f.y) + 0.1 * f.y, gang);
	} else {
		float schwung = cos(takt - (a == 1 ? 0.45 : 0.7)) * lr; // gegengleich zu den Beinen, etwas später
		r.vor = gang * (a == 1 ? 0.42 : 0.24) * schwung + (a == 1 ? 0.12 : 0.03);
		r.beug = (a == 1 ? 0.30 : 0.18) + gang * (a == 1 ? 0.18 : 0.12) * max(schwung, 0.0);
		r.hoch = a == 1 ? 0.20 : 0.07;
	}
	// Schwere Arme hinken nach
	r.vor += schlenker.z;
	r.hoch += schlenker.x * lr + 0.05 * gang * sack(fract(takt / PI - 0.12));

	// --- Ruhe: tief atmen, Gewicht verlagern ---
	float hieb = tat.x;
	float tempo_atem = mix(a == 0 ? 1.15 : (a == 1 ? 1.5 : 1.0), 2.6, wut);
	float atem = sin(uhr * tempo_atem);
	float ruhe = (1.0 - gang) * (1.0 - weich(0.0, 0.08, hieb));
	h.stauch *= 1.0 + (0.010 + 0.014 * ruhe + 0.010 * wut) * atem;
	h.schub.x += ruhe * 0.22 * gr * sin(uhr * 0.55 + eigen * 9.0);
	h.seite += ruhe * 0.035 * sin(uhr * 0.55 + eigen * 9.0);
	h.vor -= ruhe * 0.03 * atem;
	h.nick += (0.03 + 0.04 * ruhe) * atem;
	r.hoch += (0.03 + 0.05 * ruhe) * atem;
	if (a == 1) { r.beug += ruhe * 0.5; r.quer += ruhe * 0.25; } // Brummfels hält die Fäuste bereit

	// --- Hieb: ausholen, einschlagen, stehen bleiben, nachschwingen ---
	if (hieb > 0.0) {
		float haut = tat.y * lr > 0.0 ? 1.0 : 0.0; // dieser Arm schlägt zu
		if (a == 0) { // bäumt sich auf und lässt beide Fäuste fallen
			float aus = weich(0.02, 0.44, hieb) * (1.0 - weich(0.49, 0.56, hieb));
			float drin = weich(0.50, 0.565, hieb) * (1.0 - weich(0.70, 0.98, hieb));
			float hall = nachhall(hieb - 0.56, 34.0, 9.0);
			h.vor += -0.42 * aus + 0.30 * drin + 0.05 * hall;
			h.schub += vec3(0.0, 0.55 * aus - 0.35 * drin + 0.10 * hall, -0.35 * aus + 0.55 * drin);
			h.stauch *= 1.0 + 0.09 * aus - 0.10 * drin;
			h.nick += -0.35 * aus + 0.30 * drin;
			r.vor = mix(mix(r.vor, 2.75, aus), 1.05, drin);
			r.beug = mix(mix(r.beug, 0.7, aus), 0.1, drin);
			r.hoch += 0.15 * aus - 0.1 * drin;
			r.tief *= 1.0 - aus;
		} else if (a == 1) { // Haken aus der Schulter
			float aus = weich(0.02, 0.36, hieb) * (1.0 - weich(0.43, 0.50, hieb));
			float drin = weich(0.44, 0.505, hieb) * (1.0 - weich(0.64, 0.97, hieb));
			float hall = nachhall(hieb - 0.5, 34.0, 8.0);
			h.dreh += tat.y * (0.30 * aus - 0.34 * drin + 0.05 * hall);
			h.becken += tat.y * 0.2 * drin;
			h.vor += -0.10 * aus + 0.20 * drin;
			h.schub += vec3(tat.y * 0.25 * aus - tat.y * 0.2 * drin, -0.18 * aus - 0.1 * drin, -0.35 * aus + 0.65 * drin);
			h.schau += -tat.y * (0.25 * aus - 0.3 * drin);
			h.nick += 0.12 * aus - 0.05 * drin;
			r.vor = mix(mix(r.vor, haut > 0.5 ? -0.55 : 0.75, aus), haut > 0.5 ? 1.45 : 0.1, drin);
			r.beug = mix(mix(r.beug, haut > 0.5 ? 1.7 : 1.5, aus), haut > 0.5 ? 0.25 : 1.3, drin);
			r.hoch = mix(mix(r.hoch, haut > 0.5 ? 0.75 : 0.25, aus), haut > 0.5 ? 0.2 : 0.35, drin);
			r.quer = mix(mix(r.quer, 0.0, aus), haut > 0.5 ? 0.45 : 0.3, drin);
		} else { // hebt langsam eine Faust und lässt sie wie ein Urteil fallen
			float aus = weich(0.02, 0.46, hieb) * (1.0 - weich(0.55, 0.62, hieb));
			float drin = weich(0.56, 0.625, hieb) * (1.0 - weich(0.76, 0.99, hieb));
			float hall = nachhall(hieb - 0.62, 30.0, 8.0);
			h.vor += -0.06 * aus + 0.09 * drin + 0.02 * hall;
			h.seite += tat.y * (-0.06 * aus + 0.05 * drin);
			h.dreh += tat.y * (0.12 * aus - 0.14 * drin);
			h.becken += tat.y * 0.12 * drin;
			h.schub += vec3(0.0, 0.25 * aus - 0.45 * drin + 0.12 * hall, -0.3 * aus + 0.45 * drin);
			h.nick += -0.10 * aus + 0.12 * drin;
			r.vor = mix(mix(r.vor, haut > 0.5 ? 2.85 : -0.15, aus), haut > 0.5 ? 1.25 : -0.4, drin);
			r.beug = mix(mix(r.beug, haut > 0.5 ? 0.75 : 0.3, aus), haut > 0.5 ? 0.1 : 0.6, drin);
			r.hoch += haut > 0.5 ? 0.25 * aus - 0.05 * drin : 0.25 * aus + 0.3 * drin;
		}
	}

	// --- Wurf des Königs: greift in den Boden, reißt einen Brocken heraus, schleudert ihn über die Schulter. Stirbt er dabei, erschlafft der Arm. ---
	float in_hand = 0.0;
	float kraft = 1.0 - weich(0.0, 0.24, tod);
	if (wurf > 0.0 && kraft > 0.0) {
		float greift = kraft * weich(0.0, 0.17, wurf) * (1.0 - weich(0.24, 0.40, wurf));
		float holt = kraft * weich(0.24, 0.46, wurf) * (1.0 - weich(0.545, 0.605, wurf));
		float wirft = kraft * weich(0.55, 0.62, wurf) * (1.0 - weich(0.72, 0.99, wurf));
		h.vor += 0.12 * greift - 0.10 * holt + 0.14 * wirft;
		h.seite += 0.09 * greift - 0.03 * holt;
		h.dreh += 0.14 * holt - 0.22 * wirft;
		h.schub += vec3(0.0, -0.75 * greift - 0.2 * wirft, -0.25 * holt + 0.35 * wirft);
		if (lr > 0.0) {
			r.vor = mix(mix(mix(r.vor, 0.45, greift), 2.95, holt), 0.95, wirft);
			r.beug = mix(mix(mix(r.beug, 0.05, greift), 0.45, holt), 0.15, wirft);
			r.hoch = mix(r.hoch, 0.22, holt);
			r.tief += 1.3 * greift;
			r.quer += 0.45 * wirft;
		} else {
			r.vor = mix(mix(r.vor, 0.9, holt), -0.45, wirft);
			r.hoch += 0.25 * holt + 0.15 * wirft;
		}
		in_hand = kraft * weich(0.17, 0.22, wurf) * (1.0 - step(WURF_LOS, wurf));
	}

	// --- Brüllen: Luft holen, losbrüllen, nachbeben ---
	if (ruf > 0.0) {
		float luft = weich(0.0, 0.20, ruf) * (1.0 - weich(0.23, 0.31, ruf));
		float laut = weich(0.24, 0.32, ruf) * (1.0 - weich(0.80, 1.0, ruf));
		float beben = laut * sin(ruf * 230.0) * (0.5 + 0.5 * sin(ruf * 31.0));
		h.stauch *= 1.0 + 0.07 * luft + 0.02 * laut;
		h.vor += -0.10 * luft + (a == 2 ? 0.02 : 0.08) * laut;
		h.schub += vec3(0.02 * gr * beben, 0.15 * luft, -0.25 * luft + 0.25 * laut);
		h.nick += (a == 2 ? 0.10 : 0.25) * luft - (a == 2 ? 0.22 : 0.42) * laut + 0.02 * beben;
		h.neig += 0.025 * beben + (a == 0 ? 0.12 : 0.05) * laut * sin(ruf * 26.0);
		h.maul = max(h.maul * (1.0 - luft), laut * (0.93 + 0.07 * sin(ruf * 170.0)));
		if (a == 0) { // schüttelt sich, die Arme stemmen sich breit in den Boden
			h.dreh += 0.13 * laut * sin(ruf * 26.0);
			r.hoch += 0.22 * laut + 0.05 * luft;
		} else if (a == 1) { // trommelt links und rechts neben den Splitter und reißt dann die Arme auf
			float trommel = weich(0.24, 0.30, ruf) * (1.0 - weich(0.60, 0.68, ruf));
			float offen = weich(0.62, 0.72, ruf) * (1.0 - weich(0.84, 1.0, ruf));
			float schlag = pow(0.5 + 0.5 * sin(ruf * 78.0 + lr * 1.5708), 1.6);
			r.vor = mix(mix(mix(r.vor, -0.3, luft), 0.05 + 0.15 * schlag, trommel), 0.35, offen);
			r.beug = mix(mix(mix(r.beug, 0.9, luft), 1.55 + 0.2 * schlag, trommel), 1.0, offen);
			r.hoch = mix(mix(mix(r.hoch, 0.7, luft), 0.55, trommel), 1.25, offen);
			r.quer = mix(mix(r.quer, 0.10 + 0.55 * schlag, trommel), 0.0, offen);
			h.dreh += 0.05 * trommel * sin(ruf * 78.0);
		} else { // breitet langsam die Arme aus, als gehörte ihm alles
			float weit = weich(0.10, 0.42, ruf) * (1.0 - weich(0.80, 1.0, ruf));
			r.vor = mix(r.vor, 0.45, weit);
			r.hoch = mix(r.hoch, 1.15 + 0.05 * beben, weit);
			r.beug = mix(r.beug, 0.55, weit);
		}
	}

	// --- Treffer: Die Feder kommt fertig gerechnet an. Beim Taumeln rudern die Arme und die Knie geben nach. ---
	h.seite += stoss.x;
	h.vor += stoss.z;
	h.stauch *= 1.0 + clamp(stoss.y, -0.2, 0.2);
	h.neig += stoss.x * 0.8;
	if (taumel > 0.0) {
		float t = taumel * taumel;
		h.schub += vec3(0.30 * sin(uhr * 5.2), -0.40 * buckel(taumel), -0.35 * taumel) * gr * 0.8;
		h.dreh += 0.12 * t * sin(uhr * 4.4);
		h.neig += 0.16 * t * sin(uhr * 6.5);
		r.hoch += taumel * (0.55 + 0.35 * sin(uhr * 7.5 + lr * 1.4));
		r.vor += taumel * 0.5 * sin(uhr * 6.0 + lr);
		r.tief *= 1.0 - weich(0.0, 0.4, taumel);
	}

	// --- Auftauchen: Der Hügel hebt sich in drei Stößen aus der Wiese, die Fäuste stemmen ihn hoch, dann schüttelt er die Erde ab ---
	float begraben = 0.0;
	if (da < 1.0) {
		float x = clamp(da / 0.52, 0.0, 1.0);
		float stufen = (weich(0.0, 0.26, x) * 0.24 + weich(0.34, 0.60, x) * 0.33 + weich(0.68, 0.97, x) * 0.43);
		float drin = 1.0 - weich(0.40, 0.54, da);
		begraben = 1.0 - weich(0.46, 0.60, da);
		h.schub.y -= (a == 0 ? 6.6 : (a == 1 ? 8.8 : 12.0)) * (1.0 - stufen);
		h.schub.y += 0.35 * gr * buckel((da - 0.46) / 0.14);
		h.seite += 0.10 * sin(da * 30.0) * drin;
		h.dreh += 0.12 * sin(da * 21.0) * drin;
		h.vor += 0.16 * drin;
		h.nick += 0.25 * drin;
		h.stauch *= 1.0 - 0.13 * buckel((da - 0.54) / 0.18);
		r.vor = mix(r.vor, 1.35 + 0.5 * sin(da * 30.0 + lr * 1.5), drin);
		r.hoch = mix(r.hoch, 0.55, drin);
		r.tief *= 1.0 - drin;
		float s = clamp((da - 0.66) / 0.34, 0.0, 1.0);
		float ab = (1.0 - s) * weich(0.0, 0.12, s);
		h.dreh += 0.26 * sin(s * 25.0) * ab;
		h.seite += 0.06 * sin(s * 25.0 + 1.5) * ab;
		h.schau += 0.45 * sin(s * 25.0 - 0.6) * ab * (a == 2 ? 0.4 : 1.0);
		r.hoch += 0.35 * ab * (0.6 + 0.4 * sin(s * 25.0 + lr));
	}

	// --- Tod: jeder auf seine Art, am Ende bebt und schwillt er, dann platzt er ---
	float hin = 0.0;
	if (tod > 0.0) {
		hin = weich(0.0, 0.10, tod);
		float voll = weich(0.45, 1.0, tod);
		float zittern = sin(tod * 190.0) * voll;
		float auf = weich(0.0, 0.20, tod) * (1.0 - weich(0.32, 0.55, tod)); // kurzes Aufbäumen
		float ab = weich(0.34, 0.62, tod); // dann bricht er ein
		h.maul = max(h.maul, 0.6 + 0.4 * auf);
		h.schub.x += 0.07 * gr * zittern;
		h.dick = 1.0 + 0.05 * voll + 0.13 * weich(0.86, 1.0, tod);
		if (a == 0) { // der Berg sackt in sich zusammen, alle viere rutschen weg
			h.vor += -0.28 * auf + 0.10 * ab;
			h.stauch *= 1.0 + 0.08 * auf - 0.30 * ab;
			h.schub.y += 0.3 * auf - 0.9 * ab;
			h.nick += -0.45 * auf + 0.35 * ab;
			r.hoch += 0.4 * auf + 0.75 * ab;
			r.tief *= 1.0 - ab;
		} else if (a == 1) { // greift sich an die Brust, wankt nach hinten
			h.vor += -0.10 * auf - 0.26 * ab;
			h.schub += vec3(0.0, -0.9 * ab, -0.7 * ab);
			h.nick += 0.25 * auf - 0.50 * ab;
			r.vor = mix(r.vor, 0.15, hin); r.beug = mix(r.beug, 1.6, hin); r.quer = mix(r.quer, 0.6 - 0.6 * weich(0.80, 0.95, tod), hin); r.hoch = mix(r.hoch, 0.45 + 0.8 * weich(0.80, 0.95, tod), hin);
		} else { // sinkt auf die Knie, die Arme fallen, der Kopf mit der Krone sinkt zuletzt
			h.vor += -0.08 * auf + 0.12 * ab;
			h.schub.y += 0.25 * auf - 2.3 * weich(0.30, 0.52, tod) + 0.25 * buckel((tod - 0.52) / 0.12);
			h.nick += -0.25 * auf + 0.30 * weich(0.5, 0.8, tod);
			r.hoch = mix(r.hoch, 0.9 * auf + 0.35 * ab, hin); r.vor = mix(r.vor, 0.6 * auf, hin);
		}
	}
	mat3 m = dreh_y(h.dreh) * dreh_z(-h.seite) * dreh_x(h.vor);

	// --- Beine: Füße stehen fest auf dem Boden, der Oberschenkel verbindet sie mit dem Rumpf ---
	if (teil == 1 || teil == 2 || teil == 11 || teil == 12) {
		vec3 f = fussweg(fract(takt / TAU + seitenfuss));
		vec3 knoechel = KNOECHEL[a] * vec3(lr, 1.0, 1.0);
		float spanne = kopf.w * 0.5 * STAND; // halber Weg, den der Boden unter dem Standfuß durchläuft
		vec3 fuss = vec3(0.10 * lr * f.y, FUSS_HOCH[a] * f.y, spanne * f.x) * gang;
		// Beim Hieb und beim Taumeln stemmt er sich breiter hin
		fuss.x += lr * 0.25 * (1.0 - gang) + lr * 0.2 * taumel * gr;
		fuss.y += 0.35 * gr * taumel * max(0.0, sin(uhr * 6.0) * lr);
		mat3 spitze = dreh_x(f.z * gang);
		if (teil > 10) {
			p = spitze * (p - knoechel) + knoechel + fuss;
			n = spitze * n;
		} else {
			float oben = weich(knoechel.y, HUEFTE[a].y, p0.y);
			vec3 unten = p + fuss;
			vec3 mit = rumpf(p, h, m, a);
			p = mix(unten, mit, oben);
			p.z += 0.45 * gr * (fuss.y / max(FUSS_HOCH[a], 0.01)) * buckel((p0.y - 0.3) / (HUEFTE[a].y * 1.3)); // Knie nach vorn
			p.z += 0.25 * gr * max(0.0, -h.schub.y * 0.6) * buckel((p0.y - 0.3) / (HUEFTE[a].y * 1.3));
		}
		if (begraben > 0.0) { p = mix(p, rumpf(p0, h, m, a), begraben); n = mix(n, m * n, begraben); }
		return;
	}

	// --- Kopf ---
	mat3 k = dreh_y(h.schau) * dreh_z(-h.neig) * dreh_x(h.nick);
	bool am_kopf = teil == 5 || teil == 8 || teil == 10 || teil == 15 || teil == 16 || teil == 18 || teil == 19;
	float weit_auf = h.maul * (a == 0 ? 0.95 : (a == 1 ? 0.62 : 1.05)); // so tief geht das Maul vorn auf (Meter)

	if (teil == 7 || teil == 20) {
		// Splitter und seine Fassung: bleiben bei der Schwachstelle. Nur unter der Erde und beim Sterben gehen sie ganz mit.
		vec3 q = SPLITTER[a];
		vec3 ganz = p0;
		mat3 mk = m;
		if (a == 2) {
			q = k * (q - NACKEN[a]) + NACKEN[a];
			ganz = k * (ganz - NACKEN[a]) + NACKEN[a];
			mk = m * k;
		}
		vec3 platz = splitterplatz(q, h, m, a);
		float halb = a == 2 ? 0.9 : 0.6;
		mat3 mh = dreh_y((h.dreh + (a == 2 ? h.schau : 0.0)) * halb) * dreh_z(-(h.seite + (a == 2 ? h.neig : 0.0)) * halb) * dreh_x((h.vor + (a == 2 ? h.nick : 0.0)) * halb);
		p = mix(platz + mh * (p0 - SPLITTER[a]), rumpf(ganz, h, m, a), max(begraben, hin));
		n = mk * n;
		return;
	}

	if (teil == 3 || teil == 4 || teil == 13 || teil == 14 || teil == 9) {
		vec3 seite3 = vec3(lr, 1.0, 1.0);
		vec3 o = SCHULTER[a] * seite3, e = ELLBOGEN[a] * seite3;
		if (teil == 9) { // Stein in der Faust, wächst aus dem Boden in die Hand
			vec3 mitte = vec3(5.0, 1.0, 1.6);
			p = mitte + (p - mitte) * in_hand;
			if (in_hand <= 0.0) { p = vec3(0.0, 3.0, 0.0); return; } // verschwindet als Punkt im Bauch
		}
		if (teil > 8) {
			mat3 b = dreh_x(-r.beug);
			p = b * (p - e) + e;
			n = b * n;
		}
		mat3 s = dreh_y(-lr * r.quer) * dreh_z(lr * r.hoch) * dreh_x(-r.vor);
		// Moos und Hütte auf der Schulter kippen nur halb mit, sonst rutschen sie beim Ausholen in den Körper
		float oben = teil < 5 ? weich(o.y, o.y + 0.8 * gr, p0.y) : 0.0;
		vec3 q = s * (p - o) + o;
		mat3 s2 = dreh_z(lr * r.hoch * 0.35) * dreh_x(-r.vor * 0.12);
		p = mix(q, s2 * (p - o) + o + vec3(0.0, 0.25 * max(r.hoch, 0.0) * gr, 0.0), oben);
		n = mix(s * n, s2 * n, oben);
		// Die Schulter macht jede Bewegung des Rumpfes mit, der Arm selbst bleibt aus Stein: Er wird nie gestaucht
		p = rumpf(o, h, m, a) + m * (p - o) * h.dick;
		p.y -= r.tief * clamp((o.y - p0.y) / 1.2, 0.0, 1.0);
		if (locker > 0.0) p += (nach.xyz + schlenker.xyz * 0.5) * locker * gr;
		n = m * n;
		return;
	} else if (am_kopf) {
		if (teil == 8) {
			// Augen: blinzeln, groß werden, zur Seite schauen
			vec3 o = AUGEN[a] * vec3(lr, 1.0, 1.0);
			o.z = p.z;
			p = o + (p - o) * vec3(1.0, 1.0 - 0.93 * miene.x, 1.0) * (1.0 + 0.16 * max(miene.w, 0.0));
			p.x += 0.07 * gr * miene.y;
		} else if (teil == 16) {
			// Brauen: hoch beim Erschrecken, tief und steil vor Wut
			vec3 o = AUGEN[a] * vec3(lr, 1.0, 1.0) + vec3(0.0, 0.3 * gr, 0.0);
			mat3 b = dreh_z(-lr * 0.32 * miene.w);
			p = b * (p - o) + o + vec3(0.0, (miene.w > 0.0 ? 0.20 : 0.07) * miene.w * gr, 0.0);
			n = b * n;
		} else if (teil == 10) {
			// Mundhöhle: wird nach unten gezogen und weicht dabei dem Kinn nach hinten aus
			float unten = clamp((MUND[a].y - p.y) / (a == 0 ? 0.22 : (a == 1 ? 0.2 : 0.28)), 0.0, 1.0);
			p.y -= weit_auf * unten;
			p.z -= (a == 1 ? 0.35 : 0.30) * weit_auf * unten;
			p.x *= 1.0 - 0.18 * h.maul * unten;
		} else if (teil == 19) {
			// Obere Zähne: kommen erst zum Vorschein, wenn das Maul aufgeht
			vec3 o = MUND[a] + vec3(p.x, 0.0, 0.0);
			o.z = p.z;
			p = o + (p - o) * vec3(1.0, h.maul, 1.0) - vec3(0.0, 0.0, 0.25 * (1.0 - weich(0.0, 0.15, h.maul)));
		} else if (teil == 15 || teil == 18) {
			if (a == 1) { // Brummfels hat keinen eigenen Kiefer, nur die Zähne wandern mit
				p.y -= weit_auf;
				p.z -= 0.30 * weit_auf;
				p.x *= 1.0 - 0.15 * h.maul;
			} else {
				vec3 o = KIEFER[a];
				mat3 b = dreh_x(weit_auf / (MUND[a].z - o.z));
				p = b * (p - o) + o;
				n = b * n;
			}
		}
		p = k * (p - NACKEN[a]) + NACKEN[a];
		n = k * n;
	} else if (teil == 6) {
		// Platte des Königs: klappert bei jedem Schritt, nach dem Bruch ist sie weg
		if (zustand.z < 0.5) { p = vec3(0.0, 5.3, 0.0); return; }
		vec3 o = vec3(0.0, 7.4, 2.4);
		float klappern = gang * 0.05 * nachhall(v, 42.0, 7.0) + 0.5 * stoss.z + 0.12 * nach.z;
		mat3 b = dreh_x(-klappern) * dreh_z(0.03 * gang * sin(takt * 2.0 - 0.6));
		p = b * (p - o) + o;
		n = b * n;
	} else if (teil == 17) {
		mat3 b = dreh_y(h.becken);
		p = b * p;
		n = b * n;
	}

	// --- Lockeres hinkt nach: Es ist noch dort, wo der Körper eben war, und folgt der weichen Feder ---
	if (locker > 0.0) {
		vec4 eben = gangbild(takt - 0.75 * locker, a) - g;
		float hoch = p.y - DREHPUNKT[a].y;
		p.y += eben.x * 1.1 * gang * locker;
		p.z += eben.y * 1.3 * gang * locker;
		p.x += (eben.z * (1.2 + abs(hoch)) * 1.2 - lr * eben.x * 0.25) * gang * locker;
		p += (nach.xyz + schlenker.xyz * 0.5) * locker * gr;
		p.x += sin(TIME * 1.4 + p0.z * 1.7 + eigen * 40.0) * 0.045 * locker * gr;
		p.z += cos(TIME * 1.1 + p0.x * 1.3) * 0.03 * locker * gr;
	}
	p = rumpf(p, h, m, a);
	n = m * n;
	if (a == 0 && teil == 0) {
		vec2 fuss = mix(p0.xz, vec2(lr * 1.6, -1.3), max(weich(6.4, 6.9, p0.y), weich(5.7, 6.0, p0.y) * weich(1.3, 1.6, abs(p0.x)))); // die beiden Bäumchen gehen als Ganzes mit ihrem Fuß mit
		vec2 weg = fuss - SPLITTER[0].xz;
		weg.y *= weg.y > 0.0 ? 1.6 : 1.0; // zum Kopf hin endet der Kragen früher, sonst kommt der Schatten hinter dem Kopf als dunkler Fleck hervor
		float kragen = (1.0 - weich(KRAGEN.x, KRAGEN.y, length(weg))) * weich(3.6, 5.4, p0.y) * (1.0 - max(begraben, hin));
		p += (splitterplatz(SPLITTER[0], h, m, 0) - rumpf(SPLITTER[0], h, m, 0)) * kragen;
	}
}
