shader_type spatial;
// Splitter, die um den Riss schweben: dunkle Himmelsscherben mit leuchtenden Kanten
render_mode unshaded, cull_back, fog_disabled, shadows_disabled;
varying vec3 v_farbe;
varying vec3 v_n;

void vertex() {
	vec4 z = INSTANCE_CUSTOM; // Phase, Tempo, Farbe, Ausschlag
	float t = TIME * (0.12 + z.y * 0.25) + z.x * 6.283;
	float s = sin(t), c = cos(t);
	VERTEX.xz = mat2(vec2(c, s), vec2(-s, c)) * VERTEX.xz;
	NORMAL.xz = mat2(vec2(c, s), vec2(-s, c)) * NORMAL.xz;
	VERTEX.y += sin(t * 2.1) * z.w;
	v_n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	v_farbe = mix(vec3(0.42, 0.12, 0.95), vec3(0.10, 0.85, 0.85), z.z);
}

void fragment() {
	float a = dot(v_n, normalize(vec3(0.5, 0.6, 0.62)));
	vec3 f = mix(vec3(0.11, 0.05, 0.30), v_farbe * 0.75, smoothstep(-0.25, -0.15, a));
	f = mix(f, v_farbe * 1.1 + 0.18, smoothstep(0.45, 0.55, a));
	ALBEDO = mix(f, vec3(0.8, 0.95, 1.0), pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * 0.6);
}
