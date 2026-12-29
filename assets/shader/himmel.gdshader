shader_type sky;
// Warmer Spätnachmittag: kräftiges Blau oben, goldener Dunst am Horizont, Schleierwolken, violetter Fleck um den Riss.
// Bewusst ohne TIME, damit das Umgebungslicht nur einmal berechnet wird.
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform vec3 riss_richtung = vec3(0.0, 0.53, -0.85);

void sky() {
	vec3 d = EYEDIR;
	float h = d.y;
	vec3 zur_sonne = LIGHT0_ENABLED ? LIGHT0_DIRECTION : vec3(0.6, 0.7, 0.4);
	float s = max(dot(d, zur_sonne), 0.0);
	float seite = 0.5 + 0.5 * dot(normalize(d.xz + 1e-5), normalize(zur_sonne.xz));
	vec3 rand = mix(vec3(0.62, 0.74, 0.86), vec3(0.98, 0.74, 0.46), seite * 0.8);
	vec3 f = mix(rand, vec3(0.30, 0.58, 0.88), smoothstep(-0.02, 0.26, h));
	f = mix(f, vec3(0.075, 0.24, 0.62), smoothstep(0.18, 0.85, h));
	if (h > 0.0) {
		// Schleierwolken wie mit breitem Pinsel gezogen
		vec2 p = d.xz / (h + 0.22);
		float a = texture(rauschen, p * vec2(0.055, 0.17) + 0.21).r + (texture(rauschen, p * vec2(0.21, 0.5)).b - 0.5) * 0.22;
		float w = smoothstep(0.60, 0.68, a) * 0.55 + smoothstep(0.70, 0.76, a) * 0.35;
		f = mix(f, mix(vec3(0.86, 0.90, 0.98), vec3(1.0, 0.90, 0.76), seite), w * smoothstep(0.04, 0.20, h) * (1.0 - smoothstep(0.7, 1.0, h)) * 0.6);
	}
	// Der Himmel ist um den Riss herum wund
	float r = dot(d, normalize(riss_richtung));
	float zack = (texture(rauschen, d.xy * 0.55).r - 0.5) * 0.06;
	f = mix(f, vec3(0.17, 0.13, 0.50), smoothstep(0.80, 0.985, r + zack) * 0.80);
	f = mix(f, vec3(0.13, 0.05, 0.36), smoothstep(0.940, 0.972, r + zack) * 0.45);
	// Sonne mit zwei klaren Höfen
	f += vec3(1.0, 0.70, 0.36) * (pow(s, 24.0) * 0.22 + smoothstep(0.985, 0.992, s) * 0.16);
	f = mix(f, vec3(1.0, 0.95, 0.80) * 1.25, smoothstep(0.9965, 0.9972, s));
	f = mix(f, vec3(0.33, 0.42, 0.30), smoothstep(0.0, -0.25, h)); // Wiesenlicht von unten
	COLOR = f;
}
