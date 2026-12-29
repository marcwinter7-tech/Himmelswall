shader_type spatial;
// Der Riss: UV.x ist der Abstand zur Mitte (1 = Kante), UV.y läuft von unten (0) nach oben (1). Dahinter liegt eine andere Welt.
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform float schub = 0.0; // leuchtet auf, wenn Splitter fallen
uniform float bau = 0.0; // leuchtet auf, wenn ein Stockwerk fertig ist
varying vec3 v_blick;

void vertex() {
	v_blick = VERTEX;
}

void fragment() {
	float u = abs(UV.x);
	float puls = 0.5 + 0.5 * sin(TIME * 0.7);
	float zeit = TIME * 0.02;
	vec3 violett = vec3(0.50, 0.13, 1.00), tuerkis = vec3(0.12, 0.95, 0.88), tief = vec3(0.040, 0.012, 0.140);
	vec2 p = v_blick.xy * 0.0022;
	if (u < 1.0) {
		// Schwebende Nebel in drei Tiefen, die sich gegeneinander verschieben
		float a = texture(rauschen, p * 1.1 + vec2(zeit, -zeit * 0.6)).r;
		float b = texture(rauschen, p * 2.3 + vec2(-zeit * 1.4, zeit) + a * 0.25).r;
		float farbe = clamp(UV.y * 0.9 + (a - 0.5) * 1.3 + 0.05, 0.0, 1.0);
		vec3 f = mix(tief, mix(violett, tuerkis, farbe) * 0.55, smoothstep(0.35, 0.75, b));
		f = mix(f, mix(violett, tuerkis, farbe), smoothstep(0.62, 0.70, b) * 0.8);
		float stern = smoothstep(0.80, 0.90, texture(rauschen, p * 9.0).b) * smoothstep(0.55, 0.75, texture(rauschen, p * 4.0 + 0.3).r);
		f += vec3(0.8, 0.9, 1.0) * stern;
		// Stufig heller zur Kante
		vec3 glanz = mix(violett, tuerkis, clamp(UV.y + 0.25 * sin(UV.y * 9.0 + TIME * 0.4), 0.0, 1.0));
		f += glanz * (smoothstep(0.55, 0.60, u + (b - 0.5) * 0.35) * 0.35 + smoothstep(0.80, 0.84, u + (b - 0.5) * 0.12) * 0.7) * (0.75 + 0.35 * puls + schub + 0.9 * bau);
		f *= 1.0 + 0.35 * bau;
		f = mix(f, vec3(0.90, 0.98, 1.0) * 1.7, smoothstep(0.93, 0.955, u));
		ALBEDO = f;
		ALPHA = 1.0;
	} else {
		// Schein nach außen, mit Strahlen
		float v = (u - 1.0) / 2.6;
		float strahl = texture(rauschen, vec2(UV.y * 2.3 + sign(UV.x) * 0.2, zeit * 0.8)).b;
		float a = pow(clamp(1.0 - v, 0.0, 1.0), 3.0) * (0.50 + 0.18 * puls + 0.35 * schub + 0.45 * bau) + smoothstep(0.55, 0.85, strahl) * pow(clamp(1.0 - v, 0.0, 1.0), 1.6) * (0.28 + 0.5 * bau);
		a += smoothstep(0.045, 0.02, v) * 0.9;
		a *= smoothstep(0.0, 0.06, UV.y) * smoothstep(1.0, 0.94, UV.y);
		ALBEDO = mix(violett, tuerkis, clamp(UV.y * 1.1 - 0.1, 0.0, 1.0)) * mix(1.25, 0.8, smoothstep(0.0, 0.3, v));
		ALPHA = clamp(a, 0.0, 1.0);
	}
}
