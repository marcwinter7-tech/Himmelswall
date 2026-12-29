shader_type spatial;
// Funken und Goldstaub: kleine Striche, die sich in Flugrichtung strecken. Rein aus "zeit" gerechnet.
// Zusatzwerte: Startzeit, Dauer, Dicke in Metern, Saat. Farbe: Tempo xyz in m/s, Fallbeschleunigung.
// Drehteil der Lage: [0].x = Helligkeit, [0].y = Streckung (Sekunden Weg), [0].z = Funkeln (Goldstaub)
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, skip_vertex_transform, fog_disabled;
uniform float zeit = 0.0;
varying flat vec2 v_wert; // Helligkeit, Alter

void vertex() {
	vec4 z = INSTANCE_CUSTOM;
	float tau = zeit - z.x;
	float t = tau / z.y;
	if (t <= 0.0 || t >= 1.0) {
		VERTEX = vec3(0.0);
	} else {
		vec3 wert = MODEL_MATRIX[0].xyz;
		float brems = 1.6; // Luft bremst
		vec3 ort = MODEL_MATRIX[3].xyz + COLOR.xyz * (1.0 - exp(-brems * tau)) / brems - vec3(0.0, 0.5 * COLOR.a * tau * tau, 0.0);
		vec3 tempo = COLOR.xyz * exp(-brems * tau) - vec3(0.0, COLOR.a * tau, 0.0);
		if (wert.z > 0.5) ort += vec3(sin(zeit * 1.3 + z.w * 40.0), sin(zeit * 0.9 + z.w * 70.0), cos(zeit * 1.1 + z.w * 55.0)) * 0.35;
		vec3 mitte = (VIEW_MATRIX * vec4(ort, 1.0)).xyz;
		vec3 zug = mat3(VIEW_MATRIX) * tempo * wert.y;
		float dick = max(z.z, -mitte.z * 0.0011) * (1.0 - 0.7 * t * t); // auch von weitem noch zu sehen
		float lang = length(zug.xy);
		vec2 vor = lang > 0.001 ? zug.xy / lang : vec2(0.0, 1.0);
		VERTEX = mitte + vec3(vor * VERTEX.y * (dick + 0.5 * lang) + vec2(-vor.y, vor.x) * VERTEX.x * dick, 0.0);
		float funkeln = wert.z > 0.5 ? smoothstep(0.0, 0.2, t) * (0.35 + 0.65 * pow(0.5 + 0.5 * sin(zeit * 6.0 + z.w * 90.0), 3.0)) : 1.0;
		v_wert = vec2(wert.x * funkeln * smoothstep(0.6, 2.0, -mitte.z), t);
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = max(1.0 - length(p), 0.0);
	vec3 f = mix(mix(vec3(1.0, 0.20, 0.02), vec3(1.0, 0.50, 0.07), smoothstep(0.9, 0.3, v_wert.y)), vec3(1.0, 0.93, 0.68), smoothstep(0.4, 0.8, r) * smoothstep(0.95, 0.4, v_wert.y));
	ALBEDO = f * (1.0 + 1.2 * v_wert.x);
	ALPHA = smoothstep(0.0, 0.35, r) * smoothstep(1.0, 0.75, v_wert.y) * min(v_wert.x, 1.0);
}
