// Panzerling: schwer, stur, schiebt sich hinter seinem Schild vorwärts. Jede Platte hängt an einem Scharnier und klappert nach.
// Körperteile (UV2.x): 0 Rumpf mit Moos, 1/2 Beine (1 links vorn und rechts hinten, 2 rechts vorn und links hinten), 5 Kopf, 7 Splitter,
// 8 Augen, 9 Brauen, 10 Maul, ab 20 Panzerplatten (20 + 5 * Reihe + Platz, die Hörner gehören zur untersten Reihe).
// UV2.y sagt, wie locker ein Punkt sitzt (Moosrand, Gras, Pilz). Maße gelten am Modell, im Spiel ist er genauso groß.
#include "kern.gdshaderinc"
instance uniform vec4 panzer : instance_index(7) = vec4(0.0, 9.0, 0.0, 0.0); // x Stärke des letzten Stoßes auf die Platten, y Sekunden seitdem, z Seite, von der er kam (-1..1), w duckt sich hinter den Schild 0..1
instance uniform vec4 huf : instance_index(8) = vec4(0.0); // x Scharren 0..1 über den ganzen Ablauf (0 = keins), y aufgebäumt 0..1, zw frei

const vec3 DREHPUNKT = vec3(0.0, 1.0, -1.1); // über den Hinterbeinen: Vorn hebt und senkt sich viel, der Splitter hinten bleibt ruhig
const vec3 MITTE = vec3(0.0, 1.35, -0.3);
const float STAUCHPUNKT = 0.45;
const float NASE = 1.7; // beim Rammen staucht sich der Körper gegen diese Stelle
const float AM_BODEN = 0.62; // Anteil eines Doppelschritts, in dem ein Fuß am Boden ist
const float SCHRITT = 0.68; // so weit geht ein Fuß vor und zurück (Meter). Passt zum Takt in panzerling.gd, der Fuß rutscht nicht.
const float VORAUS = 0.2; // der Hinterfuß setzt so viel früher auf als der Vorderfuß derselben Seite (Anteil eines Doppelschritts)
// Schwachstelle wie beim Moosläufer: TREFFPUNKT steht in werte.gd, SPLITTER ist der Schwerpunkt der Kristalle im Modell
const vec3 TREFFPUNKT = vec3(0.0, 2.75, -1.75);
const vec3 SPLITTER = vec3(0.03, 2.43, -1.83);
const float SPLITTER_MIT = 0.6;
const float SPLITTER_FREI = 0.30; // schon in Ruhe liegt der Schwerpunkt 0,33 unter dem Treffpunkt, weil die Kristalle im Moos stecken
const vec2 KRAGEN = vec2(0.5, 1.1); // Abstand vom Splitter, bis zu dem das Moos ganz bei ihm bleibt, und ab dem es ganz dem Körper folgt
// Die drei Plattenreihen, von unten nach oben, wie REIHEN in werkzeuge/modelle/brocken_panzerling.py
const vec3 REIHE[3] = { vec3(0.0, 1.72, 0.48), vec3(0.0, 2.2, 0.12), vec3(0.0, 2.55, -0.48) };
const vec4 PLATTE[3] = { vec4(2.0, 0.4189, -0.2443, 0.525), vec4(2.0, 0.4608, -0.6981, 0.55), vec4(1.5, 0.5236, -1.1519, 0.55) }; // Platz in der Mitte, Winkel je Platz, Neigung, halbe Länge

struct Haltung {
	float stauch; // Höhe: 1 normal, darunter gestaucht
	float druck; // Länge: unter 1 zusammengeschoben
	float vor; // vorn tief (über 0) oder aufgebäumt (unter 0), Bogenmaß
	vec2 seite; // kippt nach rechts: x Hinterteil, y Schild
	vec2 dreh; // dreht um die Hochachse: x Hinterteil, y Schild
	float dick;
	vec3 schub;
};

// Kurzer schwerer Stoß bei jedem Aufsetzen eines Vorderfußes (v = 0), danach langsam wieder hoch
float stampfen(float v) { return weich(0.0, 0.13, v) * (1.0 - weich(0.13, 0.75, v)); }

// Fuß über einen Doppelschritt: x vor/zurück, y Höhe. c = 0 setzt vorn auf, bis AM_BODEN steht er fest, dann schwingt er wuchtig nach vorn.
vec2 fussweg(float c) {
	if (c < AM_BODEN) return vec2(1.0 - 2.0 * c / AM_BODEN, 0.0);
	float w = (c - AM_BODEN) / (1.0 - AM_BODEN);
	return vec2(-1.0 + 2.0 * weich(0.0, 0.92, w), sin(3.14159 * pow(w, 0.8)) * 0.34);
}

// laengs: 0 bewegt sich mit dem Hinterteil, 1 mit dem Schild
void rumpf(inout vec3 p, inout vec3 n, Haltung h, float laengs) {
	p.y = STAUCHPUNKT + (p.y - STAUCHPUNKT) * h.stauch;
	p.xz = DREHPUNKT.xz + (p.xz - DREHPUNKT.xz) * inversesqrt(h.stauch);
	p.z = NASE + (p.z - NASE) * h.druck;
	mat3 m = dreh_y(mix(h.dreh.x, h.dreh.y, laengs)) * dreh_z(-mix(h.seite.x, h.seite.y, laengs)) * dreh_x(h.vor);
	p = m * (p - DREHPUNKT) + DREHPUNKT;
	p = (p - MITTE) * h.dick + MITTE + h.schub;
	n = m * n;
}

// Wo der Schwerpunkt des Splitters gerade ist, und wohin ihn der Körper ohne Bremse trüge
vec3 splitterplatz(Haltung h, out vec3 koerper) {
	vec3 egal = vec3(0.0, 1.0, 0.0);
	koerper = SPLITTER;
	rumpf(koerper, egal, h, 0.0);
	vec3 platz = SPLITTER + (koerper - SPLITTER) * SPLITTER_MIT;
	platz.y += 0.45 * huf.y; // beim Aufbäumen reckt er sich über den Schild, näher an den Treffpunkt
	return TREFFPUNKT + begrenzt(platz - TREFFPUNKT, SPLITTER_FREI);
}

// So weit steht eine Platte nach einem Stoß ab: Sie prallt auf, springt weg, prallt wieder auf
float klappern(float seit, float tempo, float ruhe) { return seit <= 0.0 ? 0.0 : abs(sin(seit * tempo)) * exp(-seit * ruhe); }

void bewegen(vec2 uv2, inout vec3 p, inout vec3 n) {
	int teil = int(uv2.x + 0.5);
	float locker = uv2.y;
	float takt = lauf.x, gang = lauf.y, eigen = lauf.w, uhr = wesen.w;
	float da = wesen.x, tod = wesen.y, taumel = stoss.w, hieb = tat.x, ducken = panzer.w;
	float links_rechts = p.x < 0.0 ? -1.0 : 1.0;
	vec3 p0 = p;

	// --- Gang: Er watschelt von Seite zu Seite. Bei jedem Tritt sackt der Schild nach, dann schiebt der Körper von hinten. ---
	float v = fract(takt / PI);
	float tritt = stampfen(v);
	float wiegen = sin(takt - 0.3); // über 0: das Gewicht liegt links
	Haltung h;
	h.stauch = 1.0 + gang * (0.02 - 0.075 * tritt);
	h.druck = 1.0 + gang * 0.045 * sin(TAU * v - 0.6);
	h.vor = gang * (0.03 + 0.075 * tritt);
	h.seite = vec2(-0.08 * sin(takt + 0.7), -0.12 * wiegen) * gang + lauf.z * 0.5;
	h.dreh = vec2(-0.05, 0.085) * cos(takt - 0.3) * gang + vec2(-0.5, 1.1) * lauf.z;
	h.dick = 1.0;
	h.schub = vec3(-0.09 * wiegen, 0.05 - 0.05 * tritt, 0.09 * sin(TAU * v - 1.3)) * gang;
	vec3 kopf = vec3(0.0, -0.04 * tritt, 0.10 * sin(TAU * v - 2.0)) * gang; // schiebt sich unter dem Schild vor und zurück
	float kopf_dreh = -0.10 * cos(takt - 0.3) * gang;
	float offen = 0.0; // alle Platten stehen ab (Bogenmaß)
	float graetsche = 0.0; // Füße rutschen nach außen
	float zappeln = 0.0;

	// --- Ruhe: schwer atmen, Gewicht verlagern, unter dem Schild hervorschauen, mit dem Fuß scharren ---
	float atem = sin(uhr * 1.5 + eigen * 6.0);
	h.stauch *= 1.0 + 0.012 * atem;
	offen += 0.02 + 0.02 * atem;
	float scharrt = 0.0;
	if (gang < 0.999) {
		float ruhe = (1.0 - gang) * (1.0 - weich(0.0, 0.1, hieb));
		float gewicht = weich(-0.4, 0.4, sin(uhr * 0.7 + eigen * 11.0)) * 2.0 - 1.0;
		float schauen = (weich(-0.35, 0.35, sin(uhr * 0.53 + eigen * 23.0)) - 0.5) * 2.0;
		h.stauch *= 1.0 + 0.018 * atem * ruhe;
		h.seite += vec2(0.035, 0.055) * gewicht * ruhe;
		h.schub.x += 0.07 * gewicht * ruhe;
		h.dreh.y += 0.12 * schauen * ruhe;
		kopf_dreh += 0.3 * schauen * ruhe;
		kopf.z += 0.10 * abs(schauen) * ruhe;
		if (huf.x > 0.0) {
			scharrt = buckel(huf.x);
			h.vor += 0.09 * scharrt;
			h.seite -= vec2(0.03, 0.09) * tat.y * scharrt; // Gewicht auf das andere Bein
			h.schub.x -= 0.08 * tat.y * scharrt;
			kopf.z += 0.12 * scharrt;
		}
	}

	// --- Rammen: Gewicht nach hinten, Schild runter, zittern vor Kraft, losstoßen, zusammenprallen, nachbeben ---
	float aus = 0.0, prall = 0.0;
	if (hieb > 0.0) {
		aus = weich(0.0, 0.36, hieb) * (1.0 - weich(0.42, 0.5, hieb));
		float vorn = weich(0.42, 0.5, hieb) * (1.0 - weich(0.58, 0.95, hieb));
		prall = weich(0.485, 0.515, hieb) * (1.0 - weich(0.515, 0.7, hieb));
		float hall = nachhall(hieb - 0.5, 34.0, 8.0);
		float zittern = sin(uhr * 55.0) * weich(0.2, 0.38, hieb) * aus;
		h.schub.z += -0.46 * aus + 0.38 * vorn + 0.05 * hall;
		h.schub.x += 0.012 * zittern;
		h.schub.y += -0.09 * aus + 0.07 * prall;
		h.vor += 0.10 * aus + 0.10 * prall - 0.05 * hall;
		h.stauch *= 1.0 - 0.09 * aus + 0.05 * prall;
		h.druck *= 1.0 - 0.05 * aus + 0.09 * weich(0.42, 0.48, hieb) * (1.0 - weich(0.48, 0.52, hieb)) - 0.15 * prall;
		h.dreh.y += tat.y * (0.12 * aus - 0.05 * vorn);
		kopf.z -= 0.14 * prall;
	}

	// --- Treffer: Von vorn schluckt der Schild alles, er duckt sich dahinter. An der Schwachstelle bäumt er sich auf und torkelt. ---
	h.seite += stoss.x * vec2(1.0, 0.75);
	h.vor += stoss.z;
	h.stauch *= 1.0 + clamp(stoss.y, -0.25, 0.25);
	h.vor += 0.05 * ducken;
	h.schub.y -= 0.06 * ducken;
	kopf += vec3(0.0, 0.07, -0.24) * ducken;
	float hoch = huf.y;
	h.vor -= 0.29 * hoch;
	h.schub.y -= 0.20 * hoch; // das Hinterteil knickt ein. Höher darf der Schild nicht kommen, sonst verdeckt er von der Mauer aus den Splitter.
	h.stauch *= 1.0 + 0.05 * hoch;
	kopf += vec3(0.0, 0.05, 0.10) * hoch;
	if (taumel > 0.0) {
		h.seite += vec2(0.15, -0.11) * sin(uhr * 9.0) * taumel;
		h.dreh.x += 0.16 * sin(uhr * 7.0 + 1.0) * taumel;
		kopf_dreh += 0.25 * sin(uhr * 11.0) * taumel;
		zappeln += taumel;
		offen += 0.10 * taumel;
	}

	// --- Auftauchen: Der Schild pflügt sich schräg durch die Erde, die Vorderbeine ziehen nach, er plumpst hin und schüttelt sich ---
	float begraben = 0.0, schuetteln = 0.0;
	if (da < 1.0) {
		float steigt = weich(0.02, 0.3, da) * 0.62 + weich(0.26, 0.5, da) * 0.44;
		float wuehlt = 1.0 - weich(0.32, 0.52, da);
		float plumps = buckel((da - 0.5) / 0.16);
		begraben = 1.0 - weich(0.42, 0.55, da);
		h.schub.y -= 3.5 * (1.0 - steigt);
		h.vor -= 0.62 * wuehlt * weich(0.0, 0.16, da) - 0.10 * plumps;
		h.seite += vec2(0.06, 0.16) * sin(da * 38.0) * wuehlt;
		h.dreh += vec2(0.10, 0.24) * sin(da * 27.0) * wuehlt;
		h.stauch *= 1.0 - 0.17 * plumps;
		graetsche += 0.16 * plumps;
		float s = clamp((da - 0.66) / 0.34, 0.0, 1.0);
		schuetteln = (1.0 - s) * sqrt(1.0 - s) * weich(0.0, 0.1, s);
		// wie ein nasser Hund: vorn fängt es an, das Hinterteil hinkt hinterher
		h.seite += vec2(0.17 * sin(s * 40.0 - 1.4), 0.23 * sin(s * 40.0)) * schuetteln;
		h.dreh += vec2(-0.08, 0.12) * sin(s * 40.0 + 0.8) * schuetteln;
		offen += 0.12 * schuetteln;
	}

	// --- Tod: Die Beine rutschen weg (0), er bäumt sich auf (1) oder wird umgeworfen (2). Die Platten springen auf, dann platzt er. ---
	if (tod > 0.0) {
		float art = wesen.z;
		float sacken = art < 0.5 ? 1.0 : 0.0;
		float baeumen = art > 0.5 && art < 1.5 ? 1.0 : 0.0;
		float fliegen = art > 1.5 ? 1.0 : 0.0;
		float e = 1.0 - (1.0 - tod) * (1.0 - tod);
		float fall = weich(0.0, 0.55, tod);
		h.schub.y += sacken * (-0.42 * fall + 0.05 * buckel((tod - 0.55) / 0.3)) + fliegen * 0.95 * e + baeumen * 0.10 * e;
		h.vor += sacken * 0.10 * fall - baeumen * 0.52 * ueber(tod / 0.75) - fliegen * 0.55 * e;
		h.stauch *= 1.0 - sacken * 0.16 * fall + baeumen * 0.08 * e;
		h.seite += fliegen * tat.y * 1.1 * tod + baeumen * 0.03 * sin(tod * 70.0);
		h.dreh += sacken * vec2(0.10, -0.12) * tat.y * fall;
		graetsche += sacken * 0.55 * fall;
		zappeln += baeumen + fliegen;
		begraben = max(begraben, fliegen * weich(0.0, 0.2, tod));
		offen += 0.55 * weich(0.45, 1.0, tod);
		h.dick = 1.0 + 0.14 * weich(0.7, 1.0, tod);
	}

	// --- Beine: Der Fuß steht fest auf der Wiese, oben hängt das Bein am Rumpf ---
	if (teil == 1 || teil == 2) {
		bool vorn = p0.z > -0.35;
		float seitlich = vorn == (teil == 1) ? 0.0 : 0.5; // links 0, rechts 0.5
		float c = fract(takt / TAU + seitlich + (vorn ? 0.0 : VORAUS));
		vec2 weg = fussweg(c);
		vec3 fuss = vec3(0.0, weg.y, weg.x * SCHRITT / (0.94 + 0.12 * eigen)) * gang; // wer schneller trippelt, macht kürzere Schritte
		float kipp = (weg.y * 1.1 * (c > 0.85 ? -1.0 : 1.0)) * gang; // Zehen hängen beim Anheben, die Ferse kommt zuerst auf
		fuss.x += links_rechts * graetsche;
		if (vorn) fuss.z += 0.6 * graetsche; else fuss.z -= 0.4 * graetsche;
		if (scharrt > 0.0 && vorn && tat.y * links_rechts > 0.0) {
			float s = fract(huf.x * 2.0); // zweimal: langsam vor, schnell zurück
			fuss.z += scharrt * mix(-0.42, 0.30, s < 0.6 ? weich(0.0, 0.6, s) : 1.0 - weich(0.6, 0.95, s));
			fuss.y += scharrt * 0.26 * buckel(s / 0.6);
		}
		fuss.y += zappeln * 0.16 * max(0.0, sin(uhr * 15.0 + (vorn ? 0.0 : 1.6)) * links_rechts);
		vec3 o = vec3(p0.x, 0.17, vorn ? 0.6 : -1.1);
		mat3 k = dreh_x(kipp);
		vec3 unten = k * (p0 - o) + o + fuss;
		vec3 nu = k * n;
		vec3 oben = p0 + fuss * 0.35;
		rumpf(oben, n, h, vorn ? 1.0 : 0.0);
		// Bäumt er sich auf, verlieren die Vorderbeine den Boden, bei gesenktem Schild bleiben sie stehen
		float frei = vorn ? weich(0.06, 0.24, -h.vor) : 0.0;
		float am_rumpf = mix(weich(0.28, 0.95, p0.y), 1.0, max(begraben, frei));
		p = mix(unten, oben, am_rumpf);
		n = mix(nu, n, am_rumpf);
		return;
	}
	if (teil == 7) {
		// Splitter: bleibt bei der Schwachstelle. Nur unter der Erde und beim Sterben geht er ganz mit dem Körper.
		vec3 egal;
		vec3 platz = splitterplatz(h, egal);
		mat3 halb = dreh_y(h.dreh.x * 0.5) * dreh_z(-h.seite.x * 0.5) * dreh_x(h.vor * 0.5);
		vec3 ruhig = platz + halb * (p0 - SPLITTER);
		rumpf(p, n, h, 0.0);
		p = mix(ruhig, p, max(begraben, weich(0.0, 0.12, tod)));
		return;
	}
	if (teil >= 20) {
		// Platten: jede schwingt um ihre Oberkante. Nach jedem Tritt, Treffer und Aufprall klappern sie versetzt nach.
		int nr = teil - 20;
		int r = nr / 5;
		float platz = float(nr - 5 * r) - PLATTE[r].x;
		float winkel = platz * PLATTE[r].y;
		float zufall = fract(float(nr) * 0.618 + eigen);
		float seit = fract(v - 0.07 - 0.05 * float(r) - 0.10 * zufall);
		float auf = offen * (0.7 + 0.6 * zufall) + gang * (0.13 + 0.10 * zufall) * klappern(seit, 17.0 + 5.0 * zufall, 4.2);
		if (panzer.x > 0.0) {
			// Die Welle läuft von der getroffenen Stelle über den Schild
			float dann = panzer.y - 0.035 * abs(platz - 2.0 * panzer.z) - 0.045 * float(r);
			auf += panzer.x * (0.26 + 0.14 * zufall) * klappern(dann, 27.0 + 9.0 * zufall, 6.0);
		}
		auf += schuetteln * 0.30 * abs(sin(da * 95.0 + 6.0 * zufall));
		auf += 0.07 * prall * float(r);
		auf *= 1.0 - 0.7 * ducken * (panzer.x > 0.0 ? weich(0.25, 0.5, panzer.y) : 1.0); // geduckt liegen sie dicht an
		mat3 quer = dreh_y(winkel);
		vec3 o = quer * (vec3(0.0, 0.0, 1.15) + dreh_x(PLATTE[r].z) * vec3(0.0, PLATTE[r].w, 0.0)) + REIHE[r];
		mat3 a = quer * dreh_x(-auf) * dreh_y(-winkel);
		p = a * (p - o) + o;
		n = a * n;
		p += quer * vec3(0.0, 0.0, 0.45) * weich(0.6, 1.0, tod); // beim Platzen lösen sie sich
		if (zustand.z < 0.5) p = MITTE;
		rumpf(p, n, h, 1.0);
		return;
	}
	if (teil == 5 || teil == 8 || teil == 9 || teil == 10) {
		if (teil == 8) {
			// Augen: blinzeln, groß werden, zur Seite schauen
			vec3 o = vec3(0.36 * links_rechts, 0.91, p.z);
			p = o + (p - o) * vec3(1.0, 1.0 - 0.93 * miene.x, 1.0) * (1.0 + 0.22 * max(miene.w, 0.0));
			p.x += 0.045 * miene.y;
		} else if (teil == 9) {
			vec3 o = vec3(0.36 * links_rechts, 1.12, 1.57);
			mat3 a = dreh_z(-links_rechts * 0.32 * miene.w);
			p = a * (p - o) + o + vec3(0.0, (miene.w > 0.0 ? 0.09 : 0.06) * miene.w, 0.0);
			n = a * n;
		} else if (teil == 10) {
			p.y = 0.62 + (p.y - 0.62) * (1.0 + 2.6 * miene.z) - 0.06 * miene.z;
			p.x *= 1.0 - 0.25 * miene.z;
		}
		vec3 o = vec3(0.0, 1.0, 0.4);
		mat3 a = dreh_y(kopf_dreh);
		p = a * (p - o) + o + kopf;
		n = a * n;
		rumpf(p, n, h, 1.0);
		return;
	}

	// --- Lockeres schwingt nach: Moosrand, Gras und Pilz hinken dem Gang hinterher und folgen der weichen Feder ---
	if (locker > 0.0) {
		p.x += (sin(takt - 0.3 - 1.1 * locker) - wiegen) * -0.12 * gang * locker;
		p.y += (stampfen(fract(v - 0.16)) - tritt) * -0.13 * gang * locker;
		p += nach.xyz * locker;
		p.x += 0.10 * locker * schuetteln * sin(da * 118.0);
		p.x += sin(TIME * 1.9 + p.z * 5.0 + eigen * 40.0) * 0.015 * locker;
	}
	rumpf(p, n, h, weich(-1.7, 0.9, p0.z));
	// Rund um den Splitter gibt das Moos nach und bleibt bei ihm, sonst würde er beim Aufbäumen und Ausholen darin versinken
	float kragen = (1.0 - weich(KRAGEN.x, KRAGEN.y, length(p0.xz - SPLITTER.xz))) * weich(1.5, 2.0, p0.y) * (1.0 - max(begraben, weich(0.0, 0.12, tod)));
	if (kragen > 0.0) {
		vec3 koerper;
		vec3 platz = splitterplatz(h, koerper);
		p += (platz - koerper) * kragen;
	}
}
