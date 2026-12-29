shader_type spatial;
// Weicher Lichtschein am Himmel: Hof mit langsam drehenden Strahlen und einem Ring, der nach außen läuft.
// Für das Aufleuchten des Risses und den helleren Himmel nach dem Hochbau.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform vec3 farbe : source_color = vec3(1.0, 0.8, 0.5);
uniform vec3 farbe_rand : source_color = vec3(1.0, 0.6, 0.3);
uniform float staerke = 0.0;
uniform float strahlen = 0.0;
uniform float ring = -1.0; // 0..1 Halbmesser, unter 0 kein Ring
uniform float dreh = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float w = atan(p.y, p.x) / TAU;
	float hof = pow(max(1.0 - r, 0.0), 2.2);
	float zacken = smoothstep(0.42, 0.68, texture(rauschen, vec2(w * 2.0 + dreh, 0.13)).r * 0.6 + texture(rauschen, vec2(w * 3.0 - dreh * 1.7, 0.57)).r * 0.4);
	hof += zacken * strahlen * pow(max(1.0 - r, 0.0), 1.4) * smoothstep(0.05, 0.3, r);
	float a = hof * staerke;
	if (ring > 0.0) a += smoothstep(0.07, 0.0, abs(r - ring)) * smoothstep(1.0, 0.35, ring) * 0.55;
	ALBEDO = mix(farbe, farbe_rand, smoothstep(0.05, 0.75, r)) * a * smoothstep(1.0, 0.85, r);
}
