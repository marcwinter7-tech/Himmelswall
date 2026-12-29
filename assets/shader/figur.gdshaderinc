// Bewegt Körperteile im Vertex-Shader: ein einziger Zeichenaufruf je Figur.
uniform vec3 gelenk[10]; // Drehpunkte je Körperteil, 0 = Rumpf
uniform float schritt_weite = 0.6; // Bogenmaß, wie weit die Beine schwingen
instance uniform float takt : instance_index(0) = 0.0; // Schrittphase
instance uniform float gang : instance_index(1) = 0.0; // 0 steht, 1 läuft
instance uniform float hieb : instance_index(2) = 0.0; // 0..1 Angriff
instance uniform float wurf_arm : instance_index(3) = 0.0; // 0..1 Ausholen und Werfen
instance uniform float stein : instance_index(4) = 1.0; // Stein in der Hand sichtbar
instance uniform float platte : instance_index(5) = 1.0; // Panzer noch dran
instance uniform float neigung : instance_index(6) = 0.0;
instance uniform float winken : instance_index(7) = 0.0;

mat3 dreh_x(float a) { float s = sin(a), c = cos(a); return mat3(vec3(1, 0, 0), vec3(0, c, s), vec3(0, -s, c)); }
mat3 dreh_z(float a) { float s = sin(a), c = cos(a); return mat3(vec3(c, s, 0), vec3(-s, c, 0), vec3(0, 0, 1)); }

void bewegen(float teil_roh, inout vec3 p, inout vec3 n) {
	int teil = int(teil_roh + 0.5);
	float s = sin(takt), c = cos(takt);
	mat3 m = mat3(1.0);
	int g = teil == 9 ? 4 : teil;
	vec3 o = gelenk[clamp(g, 0, 9)];
	if (teil == 1) m = dreh_x(s * schritt_weite * gang);
	else if (teil == 2) m = dreh_x(-s * schritt_weite * gang);
	else if (teil == 3) m = dreh_x(-s * schritt_weite * 0.7 * gang - hieb * 2.0) ;
	else if (teil == 4 || teil == 9) m = dreh_z(winken * (2.5 + sin(TIME * 9.0) * 0.35)) * dreh_x(s * schritt_weite * 0.7 * gang - hieb * 2.0 - wurf_arm * 2.7);
	else if (teil == 5 || teil == 8) m = dreh_x(sin(takt * 2.0) * 0.05 * gang + hieb * 0.25);
	p = m * (p - o) + o;
	n = m * n;
	if (teil == 9) p = mix(o, p, stein);
	if (teil == 6) p = mix(vec3(0.0, gelenk[6].y, 0.0), p, step(0.5, platte));
	if (teil == 8) p.y = mix(gelenk[8].y, p.y, step(0.03, fract(TIME * 0.23 + takt * 0.01)));
	// Rumpf wippt und wiegt sich, Füße bleiben am Boden
	float hoch = smoothstep(0.0, 1.0, p.y / max(gelenk[0].y, 0.01));
	mat3 w = dreh_z(c * 0.07 * gang * hoch) * dreh_x(neigung * hoch);
	p = w * p; n = w * n;
	p.y += abs(c) * 0.07 * gang * gelenk[0].y * hoch;
}
