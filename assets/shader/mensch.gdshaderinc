// Haltung der Menschen: Arme frei drehbar mit Ellbogen, Knie, Sitzen, Oberkörper, wehender Umhang.
// Körperteile wie in figur.gdshader. Dieselbe Rechnung für die Hände steht in src/oberflaeche/figuren/mensch.gd.
instance uniform vec4 arm_links : instance_index(0) = vec4(0.0, 0.0, 0.0, 1.0); // Drehung im Schultergelenk
instance uniform vec4 arm_rechts : instance_index(1) = vec4(0.0, 0.0, 0.0, 1.0);
instance uniform vec4 beugen : instance_index(2) = vec4(0.0); // Ellbogen links, rechts, Rumpf vor, Rumpf drehen
instance uniform vec4 kopf : instance_index(3) = vec4(0.0); // nicken, drehen, neigen, blinzeln
instance uniform vec4 beine : instance_index(4) = vec4(0.0); // Schrittphase, Stärke, Laufrichtung x und z
instance uniform vec4 lage : instance_index(5) = vec4(0.0); // sitzen, Umhang nach hinten, Flattern, Höhe des Hüpfers

const vec3 HUEFTE = vec3(0.10, 0.76, 0.0);
const vec3 SCHULTER = vec3(0.285, 1.232, 0.0);
const vec3 ELLE = vec3(0.318, 1.02, -0.012);
const vec3 KNIE = vec3(0.110, 0.43, 0.012);
const vec3 HALS = vec3(0.0, 1.33, -0.01);

vec3 qdreh(vec4 q, vec3 v) { return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v); }
mat3 um_x(float a) { float s = sin(a), c = cos(a); return mat3(vec3(1, 0, 0), vec3(0, c, s), vec3(0, -s, c)); }
mat3 um_y(float a) { float s = sin(a), c = cos(a); return mat3(vec3(c, 0, -s), vec3(0, 1, 0), vec3(s, 0, c)); }
mat3 um_z(float a) { float s = sin(a), c = cos(a); return mat3(vec3(c, s, 0), vec3(-s, c, 0), vec3(0, 0, 1)); }
mat3 um_achse(vec3 a, float w) { float s = sin(w), c = cos(w), t = 1.0 - c; return mat3(vec3(t*a.x*a.x+c, t*a.x*a.y+s*a.z, t*a.x*a.z-s*a.y), vec3(t*a.x*a.y-s*a.z, t*a.y*a.y+c, t*a.y*a.z+s*a.x), vec3(t*a.x*a.z+s*a.y, t*a.y*a.z-s*a.x, t*a.z*a.z+c)); }

void haltung(vec2 teil_biege, inout vec3 p, inout vec3 n) {
	int teil = int(teil_biege.x + 0.5);
	float b = teil_biege.y;
	float sitz = lage.x;
	float oben = 1.0; // wie stark der Oberkörper mitdreht
	if (teil == 1 || teil == 2) {
		float s = teil == 1 ? -1.0 : 1.0;
		vec3 w = vec3(s, 1.0, 1.0);
		float ph = beine.x + (teil == 1 ? 0.0 : PI);
		// Knie: beugt sich, während das Bein nach vorn schwingt
		float knie = beine.y * (0.25 + 0.95 * max(0.0, cos(ph))) * 0.9 + sitz * 0.45;
		mat3 m = um_x(knie * b);
		p = m * (p - KNIE * w) + KNIE * w; n = m * n;
		vec3 achse = vec3(beine.w, 0.0, -beine.z);
		m = um_y(s * 0.30 * sitz) * um_x(-1.45 * sitz);
		if (dot(achse, achse) > 0.01) m = m * um_achse(normalize(achse), -sin(ph) * 0.62 * beine.y);
		p = m * (p - HUEFTE * w) + HUEFTE * w; n = m * n;
		oben = 0.0;
	} else if (teil == 3 || teil == 4) {
		vec3 w = vec3(teil == 3 ? -1.0 : 1.0, 1.0, 1.0);
		mat3 m = um_x(-(teil == 3 ? beugen.x : beugen.y) * b);
		p = m * (p - ELLE * w) + ELLE * w; n = m * n;
		vec4 q = teil == 3 ? arm_links : arm_rechts;
		p = qdreh(q, p - SCHULTER * w) + SCHULTER * w; n = qdreh(q, n);
	} else if (teil == 5 || teil == 8) {
		if (teil == 8) p.y = mix(1.57, p.y, 1.0 - 0.96 * kopf.w);
		mat3 m = um_y(kopf.y) * um_x(kopf.x) * um_z(kopf.z);
		p = m * (p - HALS) + HALS; n = m * n;
	} else {
		oben = smoothstep(0.70, 1.0, p.y);
		if (b > 0.001) { // Umhang
			oben = 1.0;
			float w = b * (lage.y + sin(TIME * 5.2 + b * 4.0 + p.x * 5.0 + beine.x) * 0.10 * lage.z);
			mat3 m = um_x(w);
			vec3 o = vec3(0.0, 1.28, -0.10);
			p = m * (p - o) + o; n = m * n;
		}
	}
	vec3 h = vec3(0.0, 0.80, 0.0);
	mat3 r = um_x(beugen.z * oben) * um_y(beugen.w * oben);
	p = r * (p - h) + h; n = r * n;
	p.y += lage.w - 0.565 * sitz;
	if (teil == 0) p.y = max(p.y, 0.015 + 0.02 * b);
}
