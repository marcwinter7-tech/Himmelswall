shader_type spatial;
// Ein warmer Lichtstreif, der einmal schräg über ein Ding wandert. Liegt als zweite Schicht (material_overlay) darüber
render_mode unshaded, blend_add, cull_back, shadows_disabled, depth_draw_never;
uniform float lauf = 0.0; // 0 bis 1: Weg des Streifs von unten nach oben
uniform float kraft = 0.0;
varying float v_hoch;

void vertex() {
	v_hoch = VERTEX.y + VERTEX.x * 0.45;
	VERTEX += NORMAL * 0.004;
}

void fragment() {
	float mitte = mix(-1.15, 0.45, lauf);
	float streif = 1.0 - smoothstep(0.05, 0.17, abs(v_hoch - mitte));
	ALBEDO = vec3(1.0, 0.80, 0.38);
	ALPHA = clamp(streif * 0.38 + 0.03, 0.0, 1.0) * kraft;
}
