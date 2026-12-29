shader_type spatial;
// Fahnen, Banner und Wimpel in Rot und Creme. UV 0..1, u quer, v entlang (0 = fest). art: 0 Banner, 1 Fahne am Mast, 2 Wimpel
// INSTANCE_CUSTOM nur beim Hochbau (krone.gd), sonst alles 0: x aufgerollt 0..1, y Peitschen in Metern, z Lauf des Peitschens, w Schwung des Endes in Metern
render_mode cull_disabled;
#include "comic.gdshaderinc"
uniform int art = 0;
uniform vec2 masse = vec2(2.2, 7.0);
varying float v_falte;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float t = TIME * (art == 1 ? 3.4 : 1.5) + o.x * 0.37;
	float frei = UV.y;
	float w = sin(UV.y * (art == 1 ? 7.0 : 5.0) - t) + 0.4 * sin(UV.y * 11.0 - t * 1.7 + UV.x * 2.0);
	v_falte = cos(UV.y * (art == 1 ? 7.0 : 5.0) - t) * frei;
	VERTEX.z += w * frei * (art == 1 ? 0.28 : 0.16) + (art == 0 ? frei * 0.12 : 0.0);
	if (art == 2) VERTEX.z += sin(TIME * 2.3 + UV2.x * 9.0) * UV.y * 0.12;
	vec4 bau = INSTANCE_CUSTOM;
	if (art != 2 && dot(abs(bau.xyw), vec3(1.0)) > 0.0001) {
		float hang = masse.y * (1.0 - bau.x) + 0.05; // so viel Stoff hängt frei, der Rest steckt in der Rolle
		float s = UV.y * masse.y;
		float ende = min(s, hang) / masse.y; // frei hängender Teil, gemessen an der ganzen Länge
		float welle = sin(ende * 9.0 - bau.z) + 0.5 * sin(ende * 17.0 - bau.z * 1.3 + UV.x * 1.5);
		float z = w * ende * (art == 1 ? 0.28 : 0.16) * (1.0 - bau.x) + (art == 0 ? ende * 0.12 : 0.0);
		z += (welle + (art == 0 ? 1.1 : 0.0)) * bau.y * mix(ende, sqrt(ende), 0.5);
		if (art == 0) z = max(z + bau.w * (bau.w < 0.0 ? 0.35 : 1.0) * ende * ende, -0.30); // hinter dem Banner steht die Mauer
		VERTEX.z = z;
		if (art == 1) VERTEX.y += bau.w * ende * ende;
		v_falte = clamp(v_falte + cos(ende * 9.0 - bau.z) * min(bau.y * 5.0, 1.2) * ende, -1.3, 1.3);
		if (art == 0) {
			VERTEX.y = -min(s, hang);
			float rest = masse.y - hang; // Stoff in der Rolle
			if (s > hang && rest > 0.0) {
				float dick = 0.05 + 0.10 * sqrt(rest); // Halbmesser der Rolle
				float innen = (s - hang) / rest;
				float bogen = (s - hang) / dick;
				float r = dick * (1.0 - 0.6 * innen);
				VERTEX.y = -hang - r * sin(bogen);
				VERTEX.z = z + dick - r * cos(bogen);
				NORMAL = vec3(0.0, sin(bogen), cos(bogen));
				v_falte = 0.0;
			}
		}
	}
}

void fragment() {
	vec2 p = (UV - vec2(0.5, 0.0)) * masse; // Meter
	vec3 rot = vec3(0.578, 0.054, 0.044), creme = vec3(0.896, 0.791, 0.624);
	vec3 f = rot;
	if (art == 0) {
		float unten = masse.y - 0.55 * (1.0 - abs(fract(UV.x * 2.0) * 2.0 - 1.0)) ; // zwei Zipfel
		if (p.y > unten) discard;
		float rand = min(masse.x * 0.5 - abs(p.x), unten - p.y);
		if (rand > 0.14 && rand < 0.26) f = creme;
		float zeile = mod(p.y - 0.35, 1.5) - 0.75; // Reihe aus Rauten
		float raute = abs(p.x) / 0.42 + abs(zeile) / 0.55;
		if (raute < 1.0 && p.y < unten - 0.9) f = raute < 0.45 ? rot : creme;
	} else if (art == 1) {
		if (abs(p.x) < masse.x * 0.17) f = creme;
		if (UV.y > 1.0 - 0.22 * (1.0 - abs(UV.x * 2.0 - 1.0))) discard; // Schwalbenschwanz
	} else {
		f = COLOR.rgb * COLOR.rgb;
	}
	ALBEDO = f * (0.94 + 0.10 * v_falte);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(0.0, 0.0, 0.0));
	if (!FRONT_FACING) NORMAL = -NORMAL;
	EMISSION = f * 0.10;
}

void light() {
	DIFFUSE_LIGHT += mix(0.45, 1.0, smoothstep(-0.25, 0.15, dot(NORMAL, LIGHT) + v_falte * 0.12)) * smoothstep(0.08, 0.72, ATTENUATION) * LIGHT_COLOR / PI;
}
