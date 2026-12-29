shader_type spatial;
// Vogelschwarm: Flugbahn, Lage in der Kurve und Flügelschlag kommen allein aus zeit. Eine Bahn je Schwarm (voegel.gd), jeder Vogel hat
// seinen Sitzplatz (Ort der Instanz), INSTANCE_CUSTOM = Platz im Schwarm (xyz) und Verspätung, COLOR = Zufall, Blickrichtung, Tempo, Mut.
// Netz: Flügel ausgebreitet, Schnabel nach +z. UV.x = Meter ab der Schulter, UV.y = Seite (-1, 0 Körper, 1), UV2.x = heller Akzent
render_mode unshaded, world_vertex_coords, cull_disabled, shadows_disabled;
uniform float zeit = 0.0;
uniform vec3 bahn[6]; // Punkte, durch die der Schwarm zieht (die Sitzplätze rechnet voegel.gd im selben Raum)
uniform float von = 0.0;
uniform float dauer = 3.0; // von bahn[0] bis bahn[5], danach geradeaus weiter
uniform float abheben = 0.0; // so lange dauert der Weg vom Sitzplatz in den Schwarm, 0 = schon in der Luft
uniform float sichtbar_sitzen = 1.0; // 0: im Laub versteckt, bis er auffliegt
uniform float spiegel = 1.0;
uniform float versatz_x = 0.0;
uniform float boden_y = 0.0; // 0 an der Krone, sonst Höhe des Mauerfußes
uniform float wuseln = 1.0; // wie wild der Schwarm durcheinanderfliegt
uniform float schlag_tempo = 4.0; // Flügelschläge je Sekunde
uniform float gleiten = 0.0; // 1: segelt zwischendurch
uniform float keil = 0.0; // 1: Platz im Schwarm gilt quer und längs zur Flugrichtung
uniform vec3 dunkel : source_color = vec3(0.13, 0.11, 0.20);
uniform vec3 hell : source_color = vec3(0.93, 0.87, 0.74);
varying float v_hell;

const float ARM = 0.27; // Schulter bis Handgelenk

vec3 bahnpunkt(int i) {
	if (i < 0) return 2.0 * bahn[0] - bahn[1];
	if (i > 5) return 2.0 * bahn[5] - bahn[4];
	return bahn[i];
}

vec3 auf_der_bahn(float u) {
	float s = clamp(u, 0.0, 1.0) * 5.0;
	int i = min(int(s), 4);
	float f = s - float(i);
	vec3 a = bahnpunkt(i - 1), b = bahnpunkt(i), c = bahnpunkt(i + 1), d = bahnpunkt(i + 2);
	vec3 p = 0.5 * (2.0 * b + (c - a) * f + (2.0 * a - 5.0 * b + 4.0 * c - d) * f * f + (3.0 * b - a - 3.0 * c + d) * f * f * f);
	return p + (bahn[5] - bahn[4]) * 5.0 * max(u - 1.0, 0.0);
}

// Ort eines Vogels zur Zeit t
vec3 ort(float t, vec3 sitz, vec4 platz, vec4 zufall) {
	float tau = t - von - platz.w;
	float a = zufall.x * 40.0;
	vec3 weg = bahn[5] - bahn[0];
	vec2 l = normalize(weg.xz + vec2(0.0001, 0.0));
	vec3 p = auf_der_bahn(tau / dauer) + mix(platz.xyz, vec3(-l.y * platz.x - l.x * platz.z, platz.y, l.x * platz.x - l.y * platz.z), keil);
	p += vec3(sin(t * 1.9 + a), 0.7 * sin(t * 2.6 + a * 1.7), cos(t * 1.6 + a * 0.9)) * wuseln;
	if (abheben > 0.0) {
		float e = smoothstep(0.0, abheben * (0.8 + 0.4 * zufall.w), tau);
		vec3 auf = sitz + vec3(sin(a) * 1.6, 3.2, cos(a) * 1.6) * smoothstep(0.0, 0.5, tau) * 1.2; // springt erst steil auf
		p = mix(auf, p, e);
	}
	p.x = p.x * spiegel + versatz_x;
	p.y += boden_y;
	return p;
}

void vertex() {
	vec3 sitz = MODEL_MATRIX[3].xyz;
	vec3 o = VERTEX - sitz; // Instanzen sind nicht gedreht, nur verschieden groß
	vec4 platz = INSTANCE_CUSTOM;
	vec4 z = COLOR;
	float tau = zeit - von - platz.w;
	float fliegt = abheben > 0.0 ? smoothstep(0.0, 0.10, tau) : 1.0;
	float g = length(MODEL_MATRIX[0].xyz);

	// Flügelschlag, außen etwas später als innen
	float ph = (zeit * schlag_tempo * (0.85 + 0.3 * z.z) + z.x * 7.0) * TAU;
	float kraft = mix(1.0, smoothstep(-0.35, 0.25, sin(zeit * 1.7 + z.x * 25.0)), gleiten);
	float innen = 0.16 + 0.80 * kraft * sin(ph);
	float aussen = 0.02 + 1.05 * kraft * sin(ph - 0.9);
	float s = UV.y;
	float d = UV.x * g;
	vec3 schulter = vec3(s * 0.05 * g, 0.03 * g, o.z);
	vec3 offen = schulter + vec3(s * cos(innen), sin(innen), 0.0) * min(d, ARM * g) + vec3(s * cos(aussen), sin(aussen), 0.0) * max(d - ARM * g, 0.0);
	vec3 zu = vec3(s * (0.075 * g - d * 0.05), 0.045 * g - d * 0.10, o.z * 0.6 - d * 0.42); // angelegt
	if (abs(s) > 0.5) o = mix(zu, offen, fliegt);

	// Flugrichtung und Schräglage aus der Bahn
	vec3 p = ort(zeit, sitz, platz, z);
	vec3 vor = ort(zeit + 0.06, sitz, platz, z), nach = ort(zeit - 0.06, sitz, platz, z);
	float gier = z.y * TAU;
	vec3 sitzend = normalize(vec3(sin(gier), 1.0, cos(gier)));
	vec3 v = vor - nach;
	v = length(v) > 0.001 ? normalize(v) : sitzend;
	v = normalize(mix(sitzend, v, fliegt));
	vec3 r = normalize(cross(vec3(0.0, 1.0, 0.0), v) + vec3(0.0001, 0.0, 0.0));
	float kurve = dot((vor + nach - 2.0 * p) / 0.0036, r);
	vec3 h = normalize(cross(v, r) + r * clamp(kurve * 0.035, -1.1, 1.1) * fliegt);
	r = normalize(cross(h, v));
	float da = abheben > 0.0 ? mix(smoothstep(0.0, 0.12, tau), 1.0, sichtbar_sitzen) : 1.0;
	VERTEX = p + (r * o.x + h * (o.y - 0.05 * g * kraft * sin(ph) * fliegt) + v * o.z) * da;
	v_hell = UV2.x;
}

void fragment() {
	ALBEDO = mix(dunkel, hell, smoothstep(0.45, 0.55, v_hell));
}
