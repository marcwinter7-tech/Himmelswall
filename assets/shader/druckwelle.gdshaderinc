// Was der Hochbau mit der Landschaft macht: die Druckwelle nach dem Schlussstein und das Zittern des Bodens.
// Die Werte setzt src/oberflaeche/welt/druckwelle.gd. In Ruhe sind beide Stärken 0, dann kostet das nur einen Vergleich.
uniform vec4 druckwelle = vec4(0.0, 6.0, -100.0, 0.0); // Mitte x, z, Radius in Metern ab dem Mauerfuß, Stärke
uniform vec4 beben = vec4(0.0, 0.0, 1.0, 0.0); // Ort x, z, Reichweite in Metern, Stärke
uniform float bauzeit = 0.0; // Uhr des Hochbaus, damit alles bei allen gleich aussieht
const float WELLE_TEMPO = 64.0; // Meter je Sekunde, wie TEMPO in druckwelle.gd

// Vom Fuß der Mauer (12 m tief) zu dieser Stelle. Entlang der Mauer läuft die Welle etwas schneller.
vec2 wellenweg(vec2 p) {
	vec2 v = p - druckwelle.xy;
	return vec2(v.x * 0.75, sign(v.y) * max(abs(v.y) - 6.0, 0.0));
}

// Sekunden, seit die Front hier vorbeikam (unter 0: noch nicht da)
float wellenalter(vec2 weg) { return (druckwelle.z - length(weg)) / WELLE_TEMPO; }

vec2 wellenrichtung(vec2 weg) { return weg / max(length(weg), 0.01); }

// Etwas, das h Meter über dem Boden ist, neigt sich um winkel in diese Richtung (Verschiebung in Weltkoordinaten)
vec3 geneigt(vec2 richtung, float h, float winkel) {
	return vec3(richtung.x * sin(winkel), cos(winkel) - 1.0, richtung.y * sin(winkel)) * h;
}

float zittern(vec2 p) { return beben.w * (1.0 - smoothstep(beben.z * 0.4, beben.z, distance(p, beben.xy))); }
