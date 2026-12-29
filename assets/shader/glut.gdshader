shader_type spatial;
// Warmes Licht aus dem Inneren der Mauer beim Hochbau.
// art 0: glühende Fläche (Bett auf der alten Kante, Unterseite der Krone, Nische des Schlusssteins),
// art 1: Lichtwand in der offenen Fuge, je Kernblock ein Feld, das mit ihm erlischt (Zusatzwerte: Landezeit)
// art 2: Lichtsaum, der dicht unter der Krone über die Wand leckt (UV.y 0 = oben)
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, world_vertex_coords;
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform float staerke = 0.0;
uniform float zeit = 0.0;
uniform int art = 0;
uniform bool steht = false; // art 0: Wandfläche statt Boden
uniform float bett_y = 0.0; // Welthöhe der alten Mauerkante
uniform float fuge = 0.0; // so weit steht die Fuge offen (Meter)
varying vec3 v_ort;
varying float v_auf;

void vertex() {
	v_auf = 1.0;
	if (art == 1) {
		v_auf = 1.0 - smoothstep(INSTANCE_CUSTOM.x - 0.05, INSTANCE_CUSTOM.x + 0.12, zeit);
		VERTEX.y = min(VERTEX.y, bett_y + fuge); // was noch unter der Krone steckt, klappt zusammen
	}
	v_ort = VERTEX - vec3(0.0, bett_y, 0.0);
}

void fragment() {
	if (art == 0) {
		vec2 p = steht ? v_ort.xy : v_ort.xz;
		float fluss = texture(rauschen, p * 0.045 + vec2(zeit * 0.03, -zeit * 0.05)).r;
		// Licht, keine Lava: weiche goldene Wolken, die Fugen der Steine schimmern nur
		float schimmer = smoothstep(0.35, 0.75, texture(rauschen, vec2(p.x * 0.11 + zeit * 0.02, p.y * 0.006)).r);
		vec3 f = mix(vec3(1.0, 0.47, 0.11), vec3(1.0, 0.74, 0.32), smoothstep(0.25, 0.7, fluss));
		f = mix(f, vec3(1.0, 0.90, 0.62), schimmer * 0.55);
		ALBEDO = f * (0.7 + 0.5 * staerke);
		ALPHA = clamp(staerke, 0.0, 1.0) * 0.92;
	} else if (art == 1) {
		float y = v_ort.y / max(fuge, 0.05); // 0 unten, 1 oben
		float flamme = texture(rauschen, vec2(v_ort.x * 0.035, v_ort.y * 0.02 - zeit * 0.06)).r;
		float bahn = texture(rauschen, vec2(v_ort.x * 0.11 + zeit * 0.010, 0.37)).r * 0.6 + texture(rauschen, vec2(v_ort.x * 0.035 - zeit * 0.012, 0.71)).r * 0.4;
		float kern = pow(abs(y * 2.0 - 1.0), 1.6);
		vec3 f = mix(vec3(1.0, 0.42, 0.08), vec3(1.0, 0.80, 0.40), clamp(kern * 0.8 + smoothstep(0.45, 0.65, bahn) * 0.5, 0.0, 1.0));
		ALBEDO = f * (0.75 + 0.45 * staerke);
		ALPHA = clamp((0.34 + 0.30 * smoothstep(0.35, 0.65, bahn) + 0.30 * kern + (flamme - 0.5) * 0.3) * staerke, 0.0, 0.95) * v_auf;
	} else {
		float bahn = texture(rauschen, vec2(v_ort.x * 0.09 + zeit * 0.015, 0.21)).r;
		float a = pow(1.0 - UV.y, mix(4.5, 1.6, smoothstep(0.3, 0.75, bahn)));
		ALBEDO = mix(vec3(1.0, 0.40, 0.08), vec3(1.0, 0.86, 0.52), smoothstep(0.72, 1.0, a)) * (0.9 + 0.4 * staerke);
		ALPHA = clamp(a * staerke, 0.0, 1.0);
	}
}
