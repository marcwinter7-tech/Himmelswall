shader_type spatial;
// Staub beim Hochbau: gemalte, bauschige Ballen und fallende Rieselfäden, die sich immer zur Kamera drehen und am Rand zerfransen.
// Alles hängt nur an "zeit", darum läuft es bei allen Mitspielern gleich und lässt sich überspringen.
// Zusatzwerte: Startzeit, Dauer, Größe (Halbmesser in Metern), Saat. Farbe: Weg xyz in Metern, Sinken in Metern.
// Drehteil der Lage: [0] = Deckkraft, Wachstum, Art (0 Ballen, 1 Faden), [1].x = Trägheit (1 schießt los und bremst .. 0 gleichmäßig)
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, skip_vertex_transform;
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform sampler2D tiefe : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 sonnig : source_color = vec3(1.0, 0.93, 0.81);
uniform vec3 schattig : source_color = vec3(0.80, 0.755, 0.745);
uniform vec3 glutfarbe : source_color = vec3(1.0, 0.72, 0.36);
uniform vec3 zur_sonne = vec3(0.62, 0.70, 0.36);
uniform float zeit = 0.0;
uniform float glut = 0.0; // Licht aus der Fuge
uniform float fuge_y = 0.0; // Welthöhe der Fuge
uniform float klar = 0.0; // 0..1: der Staub verzieht sich und treibt davon
varying flat vec4 v_wert; // Deckkraft, Alter, Saat, Art
varying flat vec2 v_licht; // Sonne, Glut
varying flat vec3 v_sonne;

void vertex() {
	vec4 z = INSTANCE_CUSTOM;
	vec3 deck = MODEL_MATRIX[0].xyz;
	float t = (zeit - z.x) / z.y;
	if (t <= 0.0 || t >= 1.0 || klar >= 1.0) {
		VERTEX = vec3(0.0);
	} else {
		float raus = mix(t, 1.0 - pow(1.0 - t, 4.0), MODEL_MATRIX[1].x);
		vec3 ort = MODEL_MATRIX[3].xyz + COLOR.xyz * raus - vec3(0.0, COLOR.a * pow(t, 1.6), 0.0);
		ort += vec3(5.0, 4.0, -3.0) * klar * klar * (0.6 + 0.8 * fract(z.w * 5.3));
		float g = z.z * mix(1.0, deck.y, sqrt(t)) * (1.0 + 0.5 * klar);
		vec3 blick = (VIEW_MATRIX * vec4(ort, 1.0)).xyz;
		vec2 e = VERTEX.xy;
		if (deck.z > 0.5) { // Faden: schmal, steht aufrecht, wird im Fallen länger
			vec3 hoch = mat3(VIEW_MATRIX) * vec3(COLOR.x * 0.06, 1.0, COLOR.z * 0.06);
			vec3 quer = normalize(cross(hoch, normalize(blick)));
			VERTEX = blick + quer * e.x * 0.17 * z.z + hoch * e.y * z.z * (0.4 + 1.1 * t);
		} else {
			float w = z.w * TAU + (z.w - 0.5) * 1.4 * t;
			VERTEX = blick + vec3(mat2(vec2(cos(w), sin(w)), vec2(-sin(w), cos(w))) * e, 0.0) * g;
		}
		float nah = smoothstep(1.5, 4.0 + g, -blick.z); // nie dem Spieler ins Gesicht
		v_wert = vec4(deck.x * smoothstep(0.0, 0.07, t) * (1.0 - klar) * nah, t, z.w, deck.z);
		// Vor der Mauer (Feldseite) liegt alles in ihrem Schatten, bis hinauf zur Krone (y = 0)
		float kante = ort.y - ort.z * zur_sonne.y / zur_sonne.z;
		v_licht.x = ort.z > 0.0 ? 1.0 : smoothstep(-4.0, 6.0, kante);
		v_licht.y = glut * exp(-abs(ort.y - fuge_y) * 0.32) * exp(-max(max(-ort.z, ort.z - 12.0), 0.0) * 0.16);
		v_sonne = mat3(VIEW_MATRIX) * normalize(mix(vec3(0.15, 1.0, sign(ort.z - 6.0) * 0.45), zur_sonne, v_licht.x));
		// UV dreht nicht mit: der Lichteinfall bleibt stehen, das Muster dreht sich
		UV2 = deck.z > 0.5 ? e : (VERTEX.xy - blick.xy) / max(g, 0.001);
	}
	UV = VERTEX == vec3(0.0) ? vec2(0.0) : UV * 2.0 - 1.0;
}

void fragment() {
	float a;
	vec3 n = vec3(0.0, 0.0, 1.0);
	vec2 s = v_wert.z * vec2(7.31, 3.77);
	if (v_wert.w > 0.5) {
		float strom = texture(rauschen, vec2(UV.x * 0.05 + s.x, UV.y * 0.09 + s.y)).g;
		a = pow(max(1.0 - abs(UV.x), 0.0), 1.2) * smoothstep(1.0, 0.3, abs(UV.y)) * (0.35 + 0.65 * strom) * smoothstep(1.0, 0.6, v_wert.y);
	} else {
		// Bauschig wie gemalt: ein großer Ballen, um den kleinere sitzen. Vorn liegt, was am weitesten herausragt.
		float auf = smoothstep(0.25, 1.0, v_wert.y); // die Kuppen schrumpfen auseinander, so löst er sich auf
		float hoch = -1.0, form = -1.0;
		vec2 fein = (texture(rauschen, UV * 0.10 + s).rg - 0.5) * vec2(0.16, 0.10);
		vec2 q = UV + fein.xy;
		for (int k = 0; k < 7; k++) {
			float z1 = fract(s.x * 3.7 + float(k) * 0.618), z2 = fract(s.y * 5.1 + float(k) * 0.377);
			float w = float(k) * 1.047 + s.x + z1 * 0.6;
			vec2 m = k == 0 ? vec2(0.0) : vec2(cos(w), sin(w)) * mix(0.42, 0.56, z2) * (1.0 + 0.25 * auf);
			float r = (k == 0 ? 0.60 : mix(0.27, 0.42, z1)) * (1.0 - auf * mix(0.35, 0.85, z2));
			vec2 d = (q - m) / r;
			float dd = dot(d, d);
			form = max(form, (1.0 - dd) * r);
			float hh = r * sqrt(max(1.0 - dd, 0.0)) + (k == 0 ? 0.10 : 0.16 * z2);
			if (dd < 1.0 && hh > hoch) {
				hoch = hh;
				n = vec3(d, sqrt(1.0 - dd));
			}
		}
		// der Lichteinfall steht, auch wenn sich der Ballen dreht
		vec2 e = UV2 / max(length(UV2), 0.001), g = UV / max(length(UV), 0.001);
		float c1 = dot(e, vec2(g.x, -g.y)), s1 = e.y * g.x + e.x * g.y;
		n = vec3(c1 * n.x + s1 * n.y, s1 * n.x - c1 * n.y, n.z);
		n = normalize(n + vec3(UV2 * 0.7, 0.0));
		a = smoothstep(0.0, mix(0.10, 0.22, auf), form) * (1.0 - 0.7 * smoothstep(0.35, 1.0, v_wert.y));
	}
	float hell = dot(n, normalize(v_sonne));
	float stufe = 0.50 + 0.25 * smoothstep(-0.12, 0.10, hell) + 0.25 * smoothstep(0.46, 0.62, hell);
	if (v_wert.w > 0.5) stufe = 1.0;
	vec3 f = mix(schattig, sonnig, v_licht.x) * stufe;
	f = mix(f, glutfarbe * (0.55 + 0.75 * stufe), clamp(v_licht.y, 0.0, 0.6));
	// Weich, wo der Ballen in Mauer oder Wiese steckt
	vec4 h = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(tiefe, SCREEN_UV).r, 1.0);
	float frei = VERTEX.z - h.z / h.w;
	a *= v_wert.w > 0.5 ? 1.0 : smoothstep(0.0, 0.7, frei);
	ALBEDO = f;
	ALPHA = clamp(a * v_wert.x, 0.0, 1.0);
}
