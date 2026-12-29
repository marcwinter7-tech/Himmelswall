shader_type spatial;
// Lichtstrahlen: weiche, lange Bahnen um ihre eigene Achse zur Kamera gedreht. Für das Licht aus der Fuge und die Sonnenbalken danach.
// Zusatzwerte: an, aus (Sekunden), Länge, Saat. Farbe: Richtung xyz, Breite am Ursprung.
// Drehteil der Lage: [0].x = Helligkeit, [0].y = Breite am Ende (mal Ursprung), [1].x = Anteil der Fugenhöhe, [1].y = Sekunden bis er an oder aus ist
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, skip_vertex_transform, fog_disabled;
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform vec3 farbe_nah : source_color = vec3(1.0, 0.80, 0.42);
uniform vec3 farbe_fern : source_color = vec3(1.0, 0.42, 0.10);
uniform float zeit = 0.0;
uniform float staerke = 0.0;
uniform float laenge = 1.0; // alle Strahlen strecken sich gemeinsam
uniform float fuge = 0.0; // so weit steht die Fuge offen (Meter)
uniform float streifen = 0.0; // 1 = feine Bahnen im Balken (Sonne)
varying flat vec2 v_wert;

void vertex() {
	vec4 z = INSTANCE_CUSTOM;
	vec3 wert = MODEL_MATRIX[0].xyz;
	vec2 art = MODEL_MATRIX[1].xy;
	float an = smoothstep(z.x, z.x + art.y, zeit) * (1.0 - smoothstep(z.y, z.y + art.y, zeit)) * staerke;
	if (an <= 0.001) {
		VERTEX = vec3(0.0);
	} else {
		vec3 von = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + vec3(0.0, art.x * fuge, 0.0), 1.0)).xyz;
		vec3 weg = mat3(VIEW_MATRIX) * COLOR.xyz;
		vec3 ort = von + weg * z.z * laenge * UV.y;
		vec3 quer = normalize(cross(weg, normalize(ort)) + vec3(1e-5));
		VERTEX = ort + quer * (UV.x - 0.5) * COLOR.a * mix(1.0, wert.y, UV.y);
		float atem = 0.72 + 0.28 * sin(zeit * (1.1 + z.w * 1.7) + z.w * 40.0);
		float laengs = abs(dot(normalize(ort), weg)); // genau von vorn wäre er nur ein Strich
		v_wert = vec2(wert.x * an * atem * smoothstep(1.0, 0.9, laengs) * smoothstep(1.0, 7.0, -ort.z), z.w);
	}
}

void fragment() {
	float q = 1.0 - abs(UV.x * 2.0 - 1.0);
	float a = q * q * (3.0 - 2.0 * q) * pow(1.0 - UV.y, mix(1.5, 0.8, streifen)) * smoothstep(0.0, mix(0.03, 0.25, streifen), UV.y);
	float bahn = texture(rauschen, vec2(UV.x * 0.11 + v_wert.y * 5.0, UV.y * 0.02 + zeit * 0.012)).r;
	a *= mix(0.75 + 0.5 * bahn, 0.35 + 1.1 * smoothstep(0.3, 0.7, bahn), streifen);
	ALBEDO = mix(farbe_nah, farbe_fern, smoothstep(0.0, 0.7, UV.y)) * a * v_wert.x;
}
