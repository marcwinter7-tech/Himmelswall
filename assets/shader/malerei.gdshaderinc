// Gemalte Flächen und zwei Ausschnitte für alles, was an der Mauer hängt:
// "kante" kappt alles über der Mauerkrone (beim Hochbauen wächst die Mauer darunter hervor),
// "loch" (Mitte x, Boden y, offen 0..1) lässt beim Durchbruch die Öffnung frei.
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable; // R weich, G Zellen (0 = Fuge), B fein
uniform float kante = 1000.0;
uniform vec3 loch = vec3(0.0);

vec2 flaeche_uv(vec3 p, vec3 n) {
	vec3 a = abs(n);
	return a.y > a.x && a.y > a.z ? p.xz : (a.x > a.z ? p.zy : p.xy);
}

bool weggeschnitten(vec3 w) {
	if (w.y > kante) return true;
	if (loch.z <= 0.0 || w.z < -4.0 || w.z > 16.0) return false;
	vec2 d = vec2((w.x - loch.x) / 5.1, (w.y - loch.y - 3.6) / 4.9);
	float a = atan(d.y, d.x);
	return length(d) < (1.0 + 0.09 * sin(a * 5.0 + 1.0) + 0.06 * sin(a * 9.0)) * loch.z;
}

// Weiche Farbflecken und feine Pinselspuren, koernung 0..1
vec3 bemalt(vec3 farbe, vec2 uv, float koernung) {
	vec3 g = texture(rauschen, uv * 0.11).rgb;
	float f = texture(rauschen, uv * vec2(0.13, 0.62) + g.r * 0.12).b;
	float fleck = smoothstep(0.35, 0.65, g.r) - 0.5;
	float strich = smoothstep(0.46, 0.60, f) - 0.5;
	return farbe * (1.0 + (fleck * 0.20 + strich * 0.085) * koernung) * mix(vec3(1.0), vec3(1.03, 1.0, 0.95), (fleck + 0.5) * koernung);
}
