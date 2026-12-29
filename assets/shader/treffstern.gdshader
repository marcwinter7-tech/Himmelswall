shader_type spatial;
// Comic-Zeichen im Moment des Aufpralls, immer zur Kamera gedreht: Stern (Art 0) oder Ring (Art 1).
// INSTANCE_CUSTOM: Startzeit, Dauer, Art, Größe. COLOR.a: 1 = heller Kern, kleiner = gedämpft ("Helle Blitze" aus)
render_mode skip_vertex_transform, unshaded, cull_disabled, shadows_disabled, blend_mix, depth_draw_never;
uniform float uhr = 0.0;
varying flat vec4 v_farbe;
varying flat vec3 v_art; // Alter 0..1, Art, Eigenart

void vertex() {
	float a = clamp((uhr - INSTANCE_CUSTOM.x) / max(INSTANCE_CUSTOM.y, 0.001), 0.0, 1.0);
	vec4 v = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	float g = INSTANCE_CUSTOM.w * step(a, 0.999) * step(INSTANCE_CUSTOM.x, uhr);
	g *= INSTANCE_CUSTOM.z < 0.5 ? 0.75 + 0.25 * (1.0 - pow(1.0 - a, 4.0)) : 0.25 + 0.75 * (1.0 - pow(1.0 - a, 3.0));
	float eigen = fract(MODEL_MATRIX[3].x * 5.13 + MODEL_MATRIX[3].z * 2.71);
	float c = cos(eigen * 6.283), s = sin(eigen * 6.283);
	v.xyz *= max(0.5, 1.0 - INSTANCE_CUSTOM.w * 0.35 / max(-v.z, 0.1)); // etwas vor den Körper
	v.xy += mat2(vec2(c, s), vec2(-s, c)) * VERTEX.xy * g;
	VERTEX = v.xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
	v_farbe = vec4(pow(COLOR.rgb, vec3(2.2)), COLOR.a);
	v_art = vec3(a, INSTANCE_CUSTOM.z, eigen);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p), a = v_art.x;
	if (v_art.y < 0.5) {
		// Stern mit ungleich langen Zacken, der von innen her aufreißt
		float w = atan(p.y, p.x) / 6.2832 + 0.5;
		float n = 9.0;
		float k = floor(w * n);
		float lang = 0.55 + 0.45 * fract(sin(k * 12.99 + v_art.z * 78.2) * 437.5);
		float q = abs(fract(w * n) - 0.5) * 2.0; // 0 = Mitte der Zacke
		float kante = mix(lang, 0.30, pow(q, 0.55));
		float loch = smoothstep(0.35, 1.0, a) * 0.95;
		if (r > kante || r < kante * loch) discard;
		float kern = step(r, kante * 0.62) * v_farbe.a;
		ALBEDO = mix(v_farbe.rgb, vec3(1.0, 0.96, 0.82), kern * 0.9) * (1.0 + 0.7 * v_farbe.a * (1.0 - a));
		ALPHA = 1.0;
	} else {
		float breit = mix(0.24, 0.02, a);
		float rand = 0.97 - 0.022 * sin(atan(p.y, p.x) * 7.0 + v_art.z * 6.0);
		if (r > rand || r < rand - breit) discard;
		ALBEDO = v_farbe.rgb * (0.9 + 0.7 * v_farbe.a);
		ALPHA = (1.0 - a * a) * mix(0.5, 0.9, v_farbe.a);
	}
}
