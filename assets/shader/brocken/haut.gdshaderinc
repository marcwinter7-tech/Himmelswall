// Aussehen der Figur. Davor muss die Datei der Art eingebunden sein, sie liefert bewegen().
uniform vec3 toenung : source_color = vec3(1.0);
varying float v_glut;
varying vec3 v_farbe;

void vertex() {
	v_glut = UV.x;
	v_farbe = mix(eckfarbe(COLOR.rgb), eckfarbe(COLOR.rgb) * toenung * 1.6, clamp(UV.y, 0.0, 1.0));
	if (UV.x > 0.95) v_farbe *= 1.0 + 0.25 * sin(TIME * 3.0 + lauf.w * 40.0); // Splitter pulsieren
	bewegen(UV2, VERTEX, NORMAL);
}

void fragment() {
	float blitz = zustand.x, feuer = zustand.y;
	vec3 f = mix(v_farbe, vec3(1.0, 0.36, 0.08) * (0.4 + v_farbe), feuer * 0.6);
	ALBEDO = mix(f * (1.0 - v_glut * 0.8), vec3(1.0), blitz * 0.8);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = v_farbe * v_glut * 1.1 + vec3(1.0, 0.9, 0.75) * blitz * 0.5 + vec3(1.0, 0.3, 0.05) * feuer * 0.35
		+ himmel_rand * f * saum(NORMAL, VIEW, 0.45) * 0.8 * (1.0 - v_glut);
}

void light() {
	DIFFUSE_LIGHT += stufen(dot(NORMAL, LIGHT), ATTENUATION) * LIGHT_COLOR / PI;
}
