shader_type spatial;
// Kleiner vierzackiger Glanz, der sich zur Kamera dreht. Für die Glocke, wenn sie auf jemanden wartet
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform float kraft = 0.0; // 0 bis 1
uniform float dreh = 0.0;

void vertex() {
	float c = cos(dreh);
	float s = sin(dreh);
	vec2 p = mat2(vec2(c, s), vec2(-s, c)) * VERTEX.xy * (0.35 + 0.65 * kraft);
	vec4 mitte = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	POSITION = PROJECTION_MATRIX * (mitte + vec4(p, 0.0, 0.0));
}

void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0);
	float zacken = max(0.0, 1.0 - (p.x + p.y + 14.0 * p.x * p.y));
	float hof = max(0.0, 1.0 - length(p));
	ALBEDO = vec3(1.0, 0.86, 0.48);
	ALPHA = clamp((step(0.12, zacken) * 0.85 + hof * hof * 0.35) * kraft, 0.0, 1.0);
}
