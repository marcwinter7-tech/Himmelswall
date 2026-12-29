shader_type spatial;
// Schmaler Balken über angeschlagenen Brocken, dreht sich immer zum Betrachter
render_mode unshaded, shadows_disabled, depth_draw_never, fog_disabled;
instance uniform float anteil : instance_index(0) = 1.0;
instance uniform float zeigen : instance_index(1) = 0.0;

void vertex() {
	vec4 m = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	float g = max(1.0, -m.z / 42.0); // bleibt auch weit weg lesbar
	POSITION = PROJECTION_MATRIX * (m + vec4(VERTEX.xy * g, 0.0, 0.0));
}

void fragment() {
	vec2 rand = smoothstep(vec2(0.0), vec2(0.015, 0.12), UV) * smoothstep(vec2(0.0), vec2(0.015, 0.12), 1.0 - UV);
	float innen = step(0.025, UV.x) * step(UV.x, 0.975) * step(0.2, UV.y) * step(UV.y, 0.8);
	float voll = step(UV.x, 0.025 + 0.95 * anteil);
	vec3 f = mix(vec3(0.16, 0.10, 0.15), mix(vec3(0.95, 0.24, 0.12), vec3(0.62, 0.85, 0.22), smoothstep(0.25, 0.7, anteil)), voll);
	ALBEDO = mix(vec3(0.05, 0.03, 0.06), f * mix(0.85, 1.15, step(UV.y, 0.45)), innen);
	ALPHA = zeigen * rand.x * rand.y;
}
