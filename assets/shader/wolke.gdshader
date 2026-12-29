shader_type spatial;
// Bauschige Wolken: drei gemalte Stufen, zieht langsam. Unabhängig vom Schatten der Welt.
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;
uniform vec3 zur_sonne = vec3(0.6, 0.7, 0.4);
instance uniform float violett = 0.0; // Schein des Risses
uniform float stoss = 0.0; // Druckwelle des Hochbaus: die Wolken weichen in Metern von der Mauer zurück
uniform vec3 mitte = vec3(0.0, 0.53, -0.85); // um diese Richtung öffnet sich der Himmel
varying vec3 v_n;
varying float v_ecke;
varying float v_fern;

void vertex() {
	vec3 ort = MODEL_MATRIX[3].xyz;
	vec3 seit = ort - mitte * dot(ort, mitte);
	float nah = smoothstep(1.0, 0.15, length(seit) / length(ort)); // nur wer im Weg ist, muss weg
	vec3 weg = (normalize(seit) * (0.35 + nah) + normalize(ort) * 0.5) * stoss;
	VERTEX += inverse(mat3(MODEL_MATRIX)) * weg;
	v_n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	v_ecke = COLOR.g;
	v_fern = length((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	float a = dot(normalize(v_n), normalize(zur_sonne)) + (v_ecke - 0.9) * 0.8;
	vec3 f = mix(vec3(0.40, 0.47, 0.76), vec3(0.72, 0.76, 0.92), smoothstep(-0.42, -0.28, a));
	f = mix(f, vec3(0.93, 0.86, 0.80), smoothstep(0.04, 0.16, a));
	f = mix(f, vec3(0.985, 0.955, 0.905), smoothstep(0.56, 0.66, a));
	f = mix(f, f * vec3(0.78, 0.62, 1.05), violett);
	ALBEDO = mix(f, vec3(0.70, 0.78, 0.90), smoothstep(300.0, 1100.0, v_fern) * 0.45);
}
