// Gemeinsames Comic-Licht: zwei klare Stufen mit weicher Kante, kühle Schatten, heller Rand.
// Eckfarben sind hoch 1/2,2 gespeichert, UV.x = Glühen, 1-UV.y = einfärbbar, UV2.x = Körperteil.
global uniform vec3 himmel_rand; // Farbe des Lichtsaums, kommt vom Himmel

vec3 eckfarbe(vec3 c) { return pow(clamp(c, 0.0, 1.0), vec3(2.2)); }

float stufen(float n, float schatten) {
	float a = smoothstep(-0.04, 0.10, n);
	float b = smoothstep(0.42, 0.58, n);
	return (a * 0.74 + b * 0.26) * smoothstep(0.08, 0.72, schatten);
}

float saum(vec3 normale, vec3 blick, float breite) {
	return smoothstep(1.0 - breite, 1.0 - breite * 0.45, 1.0 - clamp(dot(normale, blick), 0.0, 1.0));
}
