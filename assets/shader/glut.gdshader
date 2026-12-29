shader_type spatial;
// Warmes Licht aus dem Inneren der Mauer beim Hochbau: glühendes Bett, Unterseite der Krone und Lichtvorhänge in der Fuge.
// art 0: Fläche (deckend), art 1: Vorhang (addiert, UV.y 0 unten bis 1 oben)
render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never;
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform float staerke = 0.0;
uniform int art = 0;
varying vec3 v_ort;

void vertex() {
	v_ort = VERTEX;
}

void fragment() {
	vec2 p = art == 0 ? v_ort.xz : v_ort.xy;
	float fluss = texture(rauschen, p * 0.045 + vec2(TIME * 0.03, -TIME * 0.05)).r;
	float adern = 1.0 - smoothstep(0.0, 0.10, abs(texture(rauschen, p * 0.11 + fluss * 0.3).g - 0.08));
	vec3 warm = mix(vec3(1.0, 0.36, 0.06), vec3(1.0, 0.74, 0.36), fluss * (art == 0 ? adern : 1.0));
	float hell = art == 0 ? 0.30 + 1.3 * adern + 0.25 * fluss : (0.10 + 0.22 * fluss) * (0.25 + 0.75 * pow(abs(UV.y * 2.0 - 1.0), 1.5));
	ALBEDO = warm * hell * staerke;
}
