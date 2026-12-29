// Moosläufer: flink, hibbelig, hüpfender Gang, wackelt mit dem ganzen Körper.
// Körperteile (UV2.x): 0 Rumpf mit Moos, 1/2 Bein links/rechts, 3/4 Arm links/rechts, 5 Augenhöhlen, 6 Brauen, 7 Splitter, 8 Augen, 10 Maul, 11 Zähne.
// UV2.y sagt, wie locker ein Punkt sitzt (Moosrand, Gras, Pilz, Blüte). Maße gelten am Modell, im Spiel ist er 1,25-mal so groß.
#include "kern.gdshaderinc"

const vec3 HUEFTE = vec3(0.36, 0.70, 0.0); // x je Seite gespiegelt
const vec3 SCHULTER = vec3(0.75, 1.20, 0.0);
const vec3 DREHPUNKT = vec3(0.0, 1.15, 0.0); // um ihn kippt und dreht sich der Rumpf. Liegt hoch, damit der Splitter ruhig bleibt und unten die Füße schwingen.
const vec3 MITTE = vec3(0.0, 1.0, 0.0);
const float STAUCHPUNKT = 0.6; // darüber wird gestaucht und gestreckt
const float AUFSETZEN = 0.38; // Anteil eines Schritts, in dem der Fuß am Boden ist
const float SCHRITT = 0.62; // so weit schwingt ein Bein (Bogenmaß). Passt zu 1,85 Takt je Meter, der Fuß rutscht nicht.
// Die Schwachstelle: Die Regeln treffen eine Kugel um TREFFPUNKT (werte.gd, dort schon mal 1,25), der Schwerpunkt der drei
// Kristalle liegt bei SPLITTER. Der Splitter macht nur einen Teil der Körperbewegung mit, das Moos gibt nach, und sein
// Schwerpunkt entfernt sich nie weiter als SPLITTER_FREI vom Treffpunkt. Nachmessen: werkzeuge/splitterprobe.gd
const vec3 TREFFPUNKT = vec3(0.0, 1.95, -0.10);
const vec3 SPLITTER = vec3(0.04, 1.96, -0.23);
const float SPLITTER_MIT = 0.55;
const float SPLITTER_FREI = 0.18;
const vec2 KRAGEN = vec2(0.22, 0.62); // Abstand vom Splitter, bis zu dem das Moos ganz bei ihm bleibt, und ab dem es ganz dem Körper folgt

struct Haltung {
	float stauch; // 1 normal, darunter gestaucht, darüber gestreckt
	float vor; // kippt nach vorn (Bogenmaß)
	float seite; // kippt nach rechts
	float dreh; // dreht um die Hochachse
	float dick; // schwillt an
	vec3 schub; // verschiebt den ganzen Rumpf
};

// Was ein Schritt mit dem Rumpf macht: x Höhe, y Stauchen, z seitlich kippen, w drehen. Erst federt er auf dem Fuß ein, dann fliegt er.
vec4 gangbild(float t) {
	float v = fract(t / PI);
	float hoch, stauch;
	if (v < AUFSETZEN) {
		float a = buckel(v / AUFSETZEN);
		hoch = -0.05 * a;
		stauch = 1.0 - 0.13 * a;
	} else {
		float w = (v - AUFSETZEN) / (1.0 - AUFSETZEN);
		hoch = 0.96 * w * (1.0 - w);
		stauch = 1.0 + 0.11 * buckel(sqrt(w)) * (1.0 - 0.6 * w);
	}
	return vec4(hoch, stauch, -0.13 * cos(t - 0.5), 0.16 * sin(t - 0.3));
}

// Winkel eines Beins über einen Doppelschritt (c von 0 bis 1): aufsetzen, nach hinten schieben, abdrücken, nach vorn holen
float beinwinkel(float c) {
	if (c < 0.19) return mix(SCHRITT, -0.5 * SCHRITT, c / 0.19);
	return mix(mix(-0.5, -1.1, weich(0.19, 0.42, c)), mix(1.2, 1.0, weich(0.85, 1.0, c)), weich(0.45, 0.85, c)) * SCHRITT;
}

vec3 rumpf(vec3 p, Haltung h, mat3 m) {
	p.y = STAUCHPUNKT + (p.y - STAUCHPUNKT) * h.stauch;
	p.xz *= inversesqrt(h.stauch);
	p = m * (p - DREHPUNKT) + DREHPUNKT;
	p = (p - MITTE) * h.dick + MITTE;
	return p + h.schub;
}

// Wo der Schwerpunkt des Splitters gerade ist
vec3 splitterplatz(Haltung h, mat3 m) {
	vec3 platz = SPLITTER + (rumpf(SPLITTER, h, m) - SPLITTER) * SPLITTER_MIT;
	return TREFFPUNKT + begrenzt(platz - TREFFPUNKT, SPLITTER_FREI);
}

void bewegen(vec2 uv2, inout vec3 p, inout vec3 n) {
	int teil = int(uv2.x + 0.5);
	float locker = uv2.y;
	float takt = lauf.x, gang = lauf.y, eigen = lauf.w, uhr = wesen.w;
	float da = wesen.x, tod = wesen.y, taumel = stoss.w;
	float links_rechts = p.x < 0.0 ? -1.0 : 1.0;
	vec3 p0 = p;

	// --- Gang ---
	vec4 g = gangbild(takt);
	float landen = fract(takt / PI) < AUFSETZEN ? buckel(fract(takt / PI) / AUFSETZEN) : 0.0;
	Haltung h;
	h.stauch = mix(1.0, g.y, gang);
	h.vor = gang * (0.13 + 0.05 * landen);
	h.seite = gang * (g.z + lauf.z);
	h.dreh = gang * g.w;
	h.dick = 1.0;
	h.schub = vec3(0.0, g.x * gang, 0.0);
	float arm_vor = -cos(takt - 0.5) * 0.75 * gang; // linker Arm, der rechte läuft gegengleich
	float arm_hoch = gang * (0.3 + 1.9 * gangbild(takt - 0.55).x); // die Arme fliegen dem Hüpfer hinterher
	float fuss_hoch = 0.0; // Tippeln und Taumeln, je Bein

	// --- Ruhe: atmen, Gewicht verlagern, umschauen, ab und zu auf der Stelle tippeln ---
	float hieb = tat.x;
	float atem = sin(uhr * 2.3 + eigen * 6.0);
	h.stauch *= 1.0 + 0.012 * atem;
	if (gang < 0.999) {
		float ruhe = (1.0 - gang) * (1.0 - 0.6 * weich(0.0, 0.1, hieb));
		float gewicht = sin(uhr * 0.83 + eigen * 11.0);
		float schauen = (weich(-0.35, 0.35, sin(uhr * 0.61 + eigen * 23.0)) - 0.5) * 2.0 * weich(-0.2, 0.6, sin(uhr * 0.37 + eigen * 5.0));
		float zappeln = weich(0.5, 0.9, sin(uhr * 0.71 + eigen * 17.0)) * ruhe;
		float tippel = sin(uhr * 12.0);
		h.stauch *= 1.0 + 0.02 * atem * ruhe - 0.05 * zappeln * abs(tippel);
		h.seite += ruhe * 0.07 * gewicht;
		h.schub.x += ruhe * 0.07 * gewicht;
		h.dreh += ruhe * 0.32 * schauen;
		h.schub.y += zappeln * 0.06 * abs(tippel);
		arm_hoch += ruhe * (0.12 + 0.06 * atem) + zappeln * 0.35;
		fuss_hoch += zappeln * 0.15 * max(0.0, tippel * links_rechts);
	}

	// --- Hieb: ausholen, zuschlagen, nachschwingen ---
	float aus = 0.0, schlag = 0.0, hall = 0.0;
	if (hieb > 0.0) {
		aus = weich(0.0, 0.34, hieb) * (1.0 - weich(0.42, 0.5, hieb));
		schlag = weich(0.44, 0.52, hieb) * (1.0 - weich(0.6, 0.95, hieb));
		hall = nachhall(hieb - 0.52, 30.0, 7.0);
		h.vor += -0.26 * aus + 0.34 * schlag + 0.07 * hall;
		h.stauch *= 1.0 - 0.13 * aus + 0.09 * schlag;
		h.dreh += tat.y * (0.42 * aus - 0.5 * schlag + 0.08 * hall);
		h.schub.z += -0.10 * aus + 0.20 * schlag;
	}

	// --- Treffer: die Feder kommt fertig gerechnet an ---
	h.seite += stoss.x;
	h.vor += stoss.z;
	h.stauch *= 1.0 + clamp(stoss.y, -0.35, 0.35);
	arm_hoch += taumel * (0.8 + 0.3 * sin(uhr * 19.0 + links_rechts));
	fuss_hoch += taumel * 0.17 * max(0.0, sin(uhr * 17.0) * links_rechts);

	// --- Auftauchen: wühlt sich schräg aus dem Boden, springt heraus, landet und schüttelt die Erde ab ---
	float begraben = 0.0;
	if (da < 1.0) {
		float steigt = ueber((da - 0.06) / 0.5);
		float wuehlt = 1.0 - weich(0.3, 0.56, da);
		begraben = 1.0 - weich(0.5, 0.64, da);
		h.schub.y -= 2.75 * (1.0 - steigt);
		h.seite += 0.2 * sin(da * 46.0) * wuehlt;
		h.dreh += 0.3 * sin(da * 31.0) * wuehlt;
		h.vor -= 0.25 * wuehlt;
		h.stauch *= 1.0 + 0.12 * wuehlt - 0.2 * buckel((da - 0.52) / 0.16);
		arm_hoch += 1.3 * (1.0 - weich(0.42, 0.62, da));
		float s = clamp((da - 0.66) / 0.34, 0.0, 1.0);
		float ab = (1.0 - s) * sqrt(1.0 - s) * weich(0.0, 0.08, s);
		h.dreh += 0.5 * sin(s * 34.0) * ab;
		h.seite += 0.09 * sin(s * 34.0 + 1.5) * ab;
	}

	// --- Tod: sackt zusammen (0), bäumt sich auf (1) oder wird hochgeschleudert (2), schwillt an und platzt ---
	if (tod > 0.0) {
		float art = wesen.z;
		float sacken = art < 0.5 ? 1.0 : 0.0;
		float baeumen = art > 0.5 && art < 1.5 ? 1.0 : 0.0;
		float fliegen = art > 1.5 ? 1.0 : 0.0;
		float e = 1.0 - (1.0 - tod) * (1.0 - tod);
		h.stauch *= 1.0 - sacken * 0.36 * weich(0.0, 0.7, tod) + baeumen * 0.3 * ueber(tod / 0.6) + fliegen * 0.15 * buckel(tod);
		h.vor += sacken * 0.3 * e - baeumen * 0.5 * weich(0.0, 0.5, tod) - fliegen * 1.3 * tod;
		h.dreh += fliegen * 5.0 * tod;
		h.schub += vec3(baeumen * 0.03 * sin(tod * 80.0), fliegen * 1.1 * e + baeumen * 0.08 * e - sacken * 0.05 * e, 0.0);
		arm_hoch += baeumen * 1.5 * weich(0.0, 0.3, tod) - sacken * 0.5 * e + fliegen * 1.0;
		h.dick = 1.0 + 0.18 * weich(0.72, 1.0, tod);
		begraben = max(begraben, fliegen * weich(0.0, 0.2, tod));
	}
	mat3 m = dreh_y(h.dreh) * dreh_z(-h.seite) * dreh_x(h.vor);

	// --- Körperteile ---
	if (teil == 1 || teil == 2) {
		float c = fract(takt / TAU + (teil == 2 ? 0.5 : 0.0));
		vec3 o = HUEFTE * vec3(links_rechts, 1.0, 1.0);
		p = dreh_x(-beinwinkel(c) * gang) * (p - o) + o;
		p.y += gang * 0.42 * buckel((c - 0.19) / 0.81) + fuss_hoch;
		// Oben hängt das Bein am Rumpf, unten bleibt der Fuß am Boden
		float am_rumpf = mix(weich(0.2, 0.72, p0.y), 1.0, begraben);
		p = mix(p, rumpf(p, h, m), am_rumpf);
		n = m * n;
		return;
	}
	if (teil == 7) {
		// Splitter: bleibt bei der Schwachstelle. Nur unter der Erde und beim Sterben geht er ganz mit dem Körper.
		vec3 platz = splitterplatz(h, m);
		mat3 halb = dreh_y(h.dreh * 0.5) * dreh_z(-h.seite * 0.5) * dreh_x(h.vor * 0.5); // er neigt sich nur halb so weit wie der Körper
		p = mix(platz + halb * (p0 - SPLITTER), rumpf(p0, h, m), max(begraben, weich(0.0, 0.12, tod)));
		n = m * n;
		return;
	}
	if (teil == 3 || teil == 4) {
		float haut = tat.y * links_rechts > 0.0 ? 1.0 : 0.0; // dieser Arm schlägt zu
		float vor = arm_vor * -links_rechts + haut * (-1.2 * aus + 1.75 * schlag + 0.25 * hall) + (1.0 - haut) * (0.3 * aus - 0.5 * schlag);
		float hoch = arm_hoch + haut * 0.5 * aus;
		vec3 o = SCHULTER * vec3(links_rechts, 1.0, 1.0);
		mat3 a = dreh_z(links_rechts * hoch) * dreh_x(-vor);
		p = a * (p - o) + o;
		n = a * n;
	} else if (teil == 8) {
		// Augen: blinzeln, groß werden, zur Seite schauen
		vec3 o = vec3(0.27 * links_rechts, 1.09, p.z);
		p = o + (p - o) * vec3(1.0, 1.0 - 0.93 * miene.x, 1.0) * (1.0 + 0.2 * max(miene.w, 0.0));
		p.x += 0.04 * miene.y;
	} else if (teil == 6) {
		// Brauen: hoch und flach beim Erschrecken, tief und steil beim Zuschlagen
		vec3 o = vec3(0.27 * links_rechts, 1.27, 0.8);
		mat3 a = dreh_z(-links_rechts * 0.3 * miene.w);
		p = a * (p - o) + o + vec3(0.0, (miene.w > 0.0 ? 0.08 : 0.03) * miene.w, 0.0);
		n = a * n;
	} else if (teil == 10) {
		p.y = 0.72 + (p.y - 0.72) * (1.0 + 3.0 * miene.z) - 0.07 * miene.z;
		p.x *= 1.0 - 0.2 * miene.z;
	}

	// --- Lockeres schwingt nach: es ist dort, wo der Körper eben noch war, und folgt der weichen Feder ---
	if (locker > 0.0) {
		vec4 eben = gangbild(takt - 1.0 * locker) - g;
		p.y += eben.x * 0.8 * gang;
		p.x += eben.z * (p.y - DREHPUNKT.y) * 1.3 * gang;
		p += nach.xyz * locker;
		p.x += sin(TIME * 2.3 + p.z * 9.0 + eigen * 40.0) * 0.012 * locker;
	}
	p = rumpf(p, h, m);
	n = m * n;
	// Rund um den Splitter gibt das Moos nach und bleibt bei ihm, sonst würde er bei jedem Hüpfer darin versinken
	float kragen = teil == 0 ? (1.0 - weich(KRAGEN.x, KRAGEN.y, length(p0.xz - SPLITTER.xz))) * weich(1.2, 1.6, p0.y) * (1.0 - max(begraben, weich(0.0, 0.12, tod))) : 0.0;
	if (kragen > 0.0) {
		p += (splitterplatz(h, m) - rumpf(SPLITTER, h, m)) * kragen;
	}
}
