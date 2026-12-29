// Werfer: schlaksig, der schwere Wurfarm zieht ihn zur Seite.
// Die Haltung rechnet src/oberflaeche/kampf/bewegung/werfer.gd aus (Wurf, Gang, Treffer, Auftauchen, Tod), hier wird sie auf den Körper übertragen.
// Nur die Beine laufen nach dem Takt im Shader.
// Körperteile (UV2.x): 0 Rumpf, 1/2 Bein links/rechts, 3 linker Arm, 4 Wurfarm, 5 Kopf mit Geweih, 6 Brauen, 7 Splitter, 8 Augen, 9 Stein in der Hand, 10 Maul.
// UV2.y sagt, wie locker ein Punkt sitzt (Moosrand, Pilze, Geweih).
#include "kern.gdshaderinc"
instance uniform vec4 rumpflage : instance_index(7) = vec4(0.0, 0.0, 0.0, 1.0); // x kippt vor, y kippt zum Wurfarm, z dreht die Wurfschulter zurück, w stauchen
instance uniform vec4 wurfarm : instance_index(8) = vec4(0.0); // x Arm vor (3,14 = oben), y zur Seite, z Ellbogen, w Bein heben: über 0 links, unter 0 rechts
instance uniform vec4 beiwerk : instance_index(9) = vec4(0.0); // x linker Arm vor, y zur Seite, z Kopf drehen, w Kopf nicken
instance uniform vec4 ganzes : instance_index(10) = vec4(0.0, 1.0, 0.0, 0.0); // x Rumpf heben, y anschwellen, z im Boden oder in der Luft: Beine hängen am Rumpf, w Kopf kippt zur Seite

const vec3 HUEFTE = vec3(0.58, 1.25, 0.0); // x je Seite gespiegelt
const float KNIE = 0.62;
const vec3 SCHULTER_L = vec3(-1.3, 3.0, 0.0);
const vec3 SCHULTER_R = vec3(1.4, 3.3, 0.0); // diese drei stehen auch in werfer.gd bei abwurf()
const vec3 ELLBOGEN = vec3(1.9, 1.95, 0.2);
const vec3 DREHPUNKT = vec3(0.0, 2.6, 0.5); // Liegt dicht hinter dem Splitter: Der Oberkörper kann weit ausholen, ohne dass die Schwachstelle wandert.
const vec3 HALS = vec3(0.0, 3.65, 0.1);
const vec3 HAND = vec3(2.08, 1.0, 0.5);
const vec3 MITTE = vec3(0.0, 2.4, 0.0);
const float STAUCHPUNKT = 1.2;
const float AUFSETZEN = 0.40; // Anteil eines Doppelschritts, in dem ein Fuß am Boden ist
const float SCHRITT = 0.70; // so weit schwingt ein Bein (Bogenmaß). Passt zu 1,5 Takt je Meter, der Fuß rutscht nicht.
// Die Schwachstelle: Die Regeln treffen eine Kugel um TREFFPUNKT (werte.gd), der Schwerpunkt der drei Kristalle liegt bei SPLITTER.
// Nachmessen: werkzeuge/splitterprobe.gd
const vec3 TREFFPUNKT = vec3(0.0, 2.7, 1.25);
const vec3 SPLITTER = vec3(0.07, 2.56, 1.14);
const float SPLITTER_MIT = 0.6;
const float SPLITTER_FREI = 0.24;

// oben: 1 für alles, was am Brustkorb hängt, darunter macht die Hüfte die Bewegung nur zum Teil mit
mat3 lage(float oben) {
	return dreh_y(rumpflage.z * mix(0.25, 1.0, oben)) * dreh_z(-rumpflage.y * mix(0.45, 1.0, oben)) * dreh_x(rumpflage.x * mix(0.35, 1.0, oben));
}

vec3 rumpf(vec3 p, mat3 m) {
	p.y = STAUCHPUNKT + (p.y - STAUCHPUNKT) * rumpflage.w;
	p.xz *= inversesqrt(rumpflage.w);
	p = m * (p - DREHPUNKT) + DREHPUNKT;
	p = (p - MITTE) * ganzes.y + MITTE;
	p.y += ganzes.x;
	return p;
}

// Winkel eines Beins über einen Doppelschritt (c von 0 bis 1): aufsetzen, nach hinten schieben, abdrücken, weit nach vorn holen
float beinwinkel(float c) {
	if (c < AUFSETZEN) return SCHRITT * (1.0 - 2.0 * c / AUFSETZEN);
	return mix(mix(-1.0, -1.25, weich(AUFSETZEN, 0.52, c)), mix(1.2, 1.0, weich(0.88, 1.0, c)), weich(0.5, 0.88, c)) * SCHRITT;
}

void bewegen(vec2 uv2, inout vec3 p, inout vec3 n) {
	int teil = int(uv2.x + 0.5);
	float locker = uv2.y;
	float links_rechts = p.x < 0.0 ? -1.0 : 1.0;
	vec3 p0 = p;

	if (teil == 1 || teil == 2) {
		float seite = teil == 1 ? -1.0 : 1.0;
		float c = fract(lauf.x / TAU + (teil == 2 ? 0.5 : 0.0));
		float gang = lauf.y;
		float hebt = max(0.0, -seite * wurfarm.w);
		float schwung = buckel((c - AUFSETZEN) / (1.0 - AUFSETZEN)) * step(AUFSETZEN, c);
		// Das Knie knickt ein, wenn das Bein nach vorn kommt: schlaksig
		float unten = 1.0 - weich(KNIE - 0.22, KNIE + 0.22, p.y);
		float knie = (gang * schwung * 1.05 + hebt * 0.9) * unten;
		vec3 k = vec3(HUEFTE.x * seite, KNIE, 0.05);
		mat3 a = dreh_x(knie);
		p = a * (p - k) + k;
		n = a * n;
		vec3 o = HUEFTE * vec3(seite, 1.0, 1.0);
		mat3 b = dreh_x(-beinwinkel(c) * gang - hebt * (seite < 0.0 ? 0.75 : -0.45));
		p = b * (p - o) + o;
		n = b * n;
		p.y += gang * 0.22 * schwung + hebt * 0.22;
		float am_rumpf = mix(weich(0.55, 1.2, p0.y), 1.0, ganzes.z);
		p = mix(p, rumpf(p, lage(0.0)), am_rumpf);
		return;
	}
	if (teil == 7) {
		// Splitter: bleibt bei der Schwachstelle. Nur unter der Erde und beim Sterben geht er ganz mit dem Körper.
		mat3 m = lage(1.0);
		vec3 platz = SPLITTER + (rumpf(SPLITTER, m) - SPLITTER) * SPLITTER_MIT;
		platz = TREFFPUNKT + begrenzt(platz - TREFFPUNKT, SPLITTER_FREI);
		mat3 halb = dreh_y(rumpflage.z * 0.6) * dreh_z(-rumpflage.y * 0.6) * dreh_x(rumpflage.x * 0.6);
		p = mix(platz + halb * (p0 - SPLITTER), rumpf(p0, m), max(ganzes.z, weich(0.0, 0.12, wesen.y)));
		n = m * n;
		return;
	}
	float oben = 1.0;
	if (teil == 4 || teil == 9) {
		if (teil == 9) p = mix(HAND, p, tat.w);
		// Der Ellbogen knickt weich, sonst rissen Oberarm und Faust auseinander
		mat3 e = dreh_x(-wurfarm.z * (1.0 - weich(ELLBOGEN.y - 0.35, ELLBOGEN.y + 0.35, p.y)));
		p = e * (p - ELLBOGEN) + ELLBOGEN;
		mat3 a = dreh_z(wurfarm.y) * dreh_x(-wurfarm.x);
		p = a * (p - SCHULTER_R) + SCHULTER_R;
		n = a * (e * n);
	} else if (teil == 3) {
		mat3 a = dreh_z(-beiwerk.y) * dreh_x(-beiwerk.x);
		p = a * (p - SCHULTER_L) + SCHULTER_L;
		n = a * n;
	} else if (teil == 0) {
		oben = weich(1.1, 2.3, p.y);
	} else {
		// Gesicht, dann der ganze Kopf
		if (teil == 8) {
			vec3 o = vec3(0.24 * links_rechts, 4.045, p.z);
			p = o + (p - o) * vec3(1.0, 1.0 - 0.93 * miene.x, 1.0) * (1.0 + 0.22 * max(miene.w, 0.0));
			p.x += 0.03 * miene.y;
		} else if (teil == 6) {
			vec3 o = vec3(0.24 * links_rechts, 4.176, 0.82);
			mat3 a = dreh_z(-links_rechts * 0.32 * miene.w);
			p = a * (p - o) + o + vec3(0.0, (miene.w > 0.0 ? 0.09 : 0.03) * miene.w, 0.0);
			n = a * n;
		} else if (teil == 10) {
			p.y = 3.7 + (p.y - 3.7) * (1.0 + 2.8 * miene.z) - 0.07 * miene.z;
			p.x *= 1.0 - 0.25 * miene.z;
		}
		mat3 a = dreh_y(beiwerk.z) * dreh_z(-ganzes.w) * dreh_x(beiwerk.w);
		p = a * (p - HALS) + HALS;
		n = a * n;
	}
	if (locker > 0.0) {
		p += nach.xyz * locker;
		p.x += sin(TIME * 1.9 + p.z * 7.0 + lauf.w * 40.0) * 0.014 * locker;
	}
	mat3 m = lage(oben);
	p = rumpf(p, m);
	n = m * n;
}
