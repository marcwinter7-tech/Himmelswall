shader_type spatial;
// Leuchtschweif hinter fallenden Splittern: UV.y 0 = vorn, 1 = Ende
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, blend_add, depth_draw_never;
uniform float staerke = 1.0;
void fragment() {
	float q = 1.0 - abs(UV.x * 2.0 - 1.0);
	float a = pow(1.0 - UV.y, 1.6) * smoothstep(0.0, 0.5, q);
	ALBEDO = mix(vec3(0.35, 1.0, 0.95), vec3(0.55, 0.16, 1.0), smoothstep(0.0, 0.6, UV.y)) * (1.0 + step(0.65, q) * step(UV.y, 0.5) * 0.7);
	ALPHA = a * staerke;
}
