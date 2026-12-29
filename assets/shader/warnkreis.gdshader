shader_type spatial;
// Roter Kreis: Hier schlägt gleich etwas ein. Der innere Ring zieht sich zusammen.
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
instance uniform float t : instance_index(0) = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float aussen = smoothstep(0.86, 0.90, r) * smoothstep(1.0, 0.96, r);
	float innen = 1.0 - smoothstep(max(1.0 - t, 0.0) * 0.88 - 0.02, max(1.0 - t, 0.0) * 0.88 + 0.02, r);
	float ring = smoothstep(0.07, 0.03, abs(r - (1.0 - t) * 0.88));
	ALBEDO = vec3(0.95, 0.16, 0.10);
	ALPHA = clamp(aussen + ring + (1.0 - innen) * step(r, 0.9) * 0.28, 0.0, 1.0) * smoothstep(0.0, 0.08, t);
}
