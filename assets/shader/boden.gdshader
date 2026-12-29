shader_type spatial;
// Wiese, Trampelpfade, Pflaster, Waldboden und Felshänge. Eckfarbe: R Weg, G Waldboden, B Fels, A Pflaster (ab 0,5)
render_mode cull_back;
#include "comic.gdshaderinc"
#include "wiese.gdshaderinc"
#include "druckwelle.gdshaderinc"
uniform float wellenglanz = 1.0; // 0 = matter Staubring (Einstellung ohne Blitze)
varying vec2 v_ort;
varying float v_hoch;

void vertex() {
	v_ort = VERTEX.xz;
	v_hoch = VERTEX.y;
}

void fragment() {
	vec2 p = v_ort;
	vec3 g = texture(rauschen, p * 0.045).rgb;
	vec3 k = texture(rauschen, p * 0.19).rgb;
	float zitter = (g.r - 0.5) * 0.34 + (k.b - 0.5) * 0.16;
	vec3 f = wiesenfarbe(p);
	// Pinselstriche im Gras
	f *= 0.93 + 0.15 * smoothstep(0.55, 0.62, texture(rauschen, p * vec2(0.16, 0.42)).b);
	// Waldboden: satter und dunkler
	float wald = smoothstep(0.46, 0.54, COLOR.g + zitter);
	f = mix(f, f * vec3(0.50, 0.62, 0.62), wald);
	// Weg: heller Sand mit dunklerem Saum, Steinchen und Spuren
	float w = COLOR.r + zitter;
	float weg = smoothstep(0.485, 0.515, w);
	vec3 sand = mix(vec3(0.480, 0.330, 0.180), vec3(0.590, 0.430, 0.250), smoothstep(0.50, 0.72, w));
	sand *= 0.92 + 0.14 * smoothstep(0.45, 0.55, k.r);
	sand *= 1.0 - 0.18 * smoothstep(0.62, 0.66, k.b) * step(0.55, g.r);
	f = mix(f * (1.0 - 0.30 * smoothstep(0.40, 0.485, w) * (1.0 - weg)), sand, weg);
	// Pflaster auf dem Markt
	float pfl = smoothstep(0.485, 0.515, COLOR.a + zitter * 0.6);
	if (pfl > 0.0) {
		vec3 z = texture(rauschen, p * 0.085).rgb;
		vec3 st = mix(vec3(0.360, 0.320, 0.285), vec3(0.500, 0.440, 0.360), smoothstep(0.35, 0.7, k.r)) * (0.86 + 0.2 * g.b);
		st = mix(vec3(0.190, 0.165, 0.160), st, smoothstep(0.05, 0.17, z.g));
		f = mix(f, st, pfl);
	}
	// Steile Hänge werden zu geschichtetem Fels
	vec3 hoch = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float fels = smoothstep(0.485, 0.515, COLOR.b + (g.r - 0.5) * 0.45);
	if (fels > 0.0) {
		vec2 q = vec2(p.y + p.x * 0.4, v_hoch); // Hänge schauen zur Seite, deshalb von dort aus bemalt
		float weich = texture(rauschen, q * vec2(0.012, 0.03)).r;
		float lage = v_hoch * 0.17 + weich * 1.1 + (k.r - 0.5) * 0.10;
		float band = fract(lage); // jede Schicht: oben heller Absatz, darunter Schatten
		vec3 st = mix(vec3(0.270, 0.240, 0.265), vec3(0.350, 0.308, 0.300), smoothstep(0.30, 0.70, weich));
		st *= mix(0.80, 1.14, smoothstep(0.0, 0.85, band)) * (1.0 - 0.18 * smoothstep(0.93, 0.97, band));
		st *= 0.92 + 0.13 * smoothstep(0.45, 0.55, texture(rauschen, q * vec2(0.05, 0.02)).r);
		f = mix(f, st, fels);
	}
	f *= 1.0 - 0.20 * wolkenschatten(p, TIME);
	if (druckwelle.w > 0.0) { // die Druckwelle: ein ausgefranster Staubring mit Nachläufer, dahinter wogt die Wiese
		vec2 von = wellenweg(p);
		float alter = wellenalter(von);
		float strahl = texture(rauschen, vec2(atan(von.y, von.x) * 0.95493, alter * 0.5)).r; // Fasern nach außen (6 Umläufe)
		float a = (alter * WELLE_TEMPO + (strahl - 0.5) * 7.0 + (g.r - 0.5) * 5.0) / (max(druckwelle.w, 1.0) * (1.0 + length(von) * 0.012)); // Meter hinter der Front, in der Ferne breiter
		float faser = smoothstep(0.42, 0.60, strahl + (k.r - 0.5) * 0.25);
		float ring = smoothstep(-0.3, 0.5, a) * (1.0 - smoothstep(2.0, 4.5, a)); // dichte Front
		ring = max(ring, smoothstep(0.0, 1.0, a) * (1.0 - smoothstep(4.0, 26.0, a)) * faser * 0.6); // Schleppe aus Fasern
		ring = max(ring, 0.65 * smoothstep(9.0, 9.8, a) * (1.0 - smoothstep(10.5, 13.5, a))); // zweite, schwächere Front
		float woge = smoothstep(0.0, 0.07, alter) * exp(-2.3 * max(alter, 0.0)) * cos(5.2 * alter);
		f *= 1.0 + 0.40 * woge * druckwelle.w * (1.0 - fels);
		vec3 staub = mix(vec3(0.54, 0.46, 0.30), vec3(0.86, 0.76, 0.53), wellenglanz);
		f = mix(f, staub, min(ring * druckwelle.w, 1.0) * mix(0.55, 0.88, wellenglanz) * (1.0 - 0.7 * fels));
	}
	ALBEDO = f;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	// Der Boden bleibt auch auf sanften Hügeln in der hellen Stufe, nur Hänge und Schatten werden dunkler
	float n = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += smoothstep(0.0, 0.35, n) * (0.86 + 0.14 * smoothstep(0.62, 0.86, n)) * smoothstep(0.08, 0.72, ATTENUATION) * LIGHT_COLOR / PI;
}
