shader_type spatial;
// Moosfetzen: werden schnell langsam, taumeln und trudeln zu Boden
render_mode skip_vertex_transform, cull_disabled, shadows_disabled;
#include "teilchenflug.gdshaderinc"
varying vec3 v_farbe;

void vertex() {
	vec3 p0 = MODEL_MATRIX[3].xyz, g = MODEL_MATRIX[1].xyz;
	float t = uhr - INSTANCE_CUSTOM.x, a = t / max(INSTANCE_CUSTOM.y, 0.001);
	vec3 tempo; float liegt;
	vec3 p = flug(p0, MODEL_MATRIX[0].xyz, max(t, 0.0), 0.0, INSTANCE_CUSTOM.w, tempo, liegt);
	float eigen = fract(p0.x * 7.31 + p0.z * 3.17 + p0.y * 1.7) * 6.283;
	float ruhe = smoothstep(0.15, 0.7, t);
	p.xz += vec2(sin(t * 4.1 + eigen), cos(t * 3.3 + eigen * 2.0)) * 0.35 * ruhe;
	float dreht = length(MODEL_MATRIX[2].xyz);
	mat3 r = drehung(MODEL_MATRIX[2].xyz / max(dreht, 0.001), eigen + dreht * (1.0 - exp(-2.0 * t)) * 0.5 + sin(t * 5.0 + eigen) * 0.8 * ruhe);
	float da = smoothstep(0.0, 0.03, t + 0.012) * smoothstep(1.0, 0.8, a) * step(0.0, t);
	p.y = max(p.y, grund(p0, p.xz) + 0.05);
	if (p0.z < 0.0 && p0.y < -1.0) p.z = min(p.z, -0.2);
	VERTEX = (VIEW_MATRIX * vec4(p + r * (VERTEX * g * da), 1.0)).xyz;
	NORMAL = normalize(mat3(VIEW_MATRIX) * r * NORMAL);
	v_farbe = eckfarbe(COLOR.rgb);
}

void fragment() {
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ALBEDO = v_farbe;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = v_farbe * 0.12;
}

void light() {
	// Dünn wie ein Blatt: Licht scheint halb hindurch
	DIFFUSE_LIGHT += max(stufen(dot(NORMAL, LIGHT), ATTENUATION), 0.55 * stufen(-dot(NORMAL, LIGHT), ATTENUATION)) * LIGHT_COLOR / PI;
}
