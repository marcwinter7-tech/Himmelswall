shader_type spatial;
// Comic-Staub: ein Ballen, der aufquillt, langsamer wird und sich von den Rändern her in Fetzen auflöst.
// Größe y der Instanz = wie stark er am Anfang glüht (Rauch einer Explosion)
render_mode skip_vertex_transform, shadows_disabled;
#include "teilchenflug.gdshaderinc"
varying vec3 v_farbe;
varying vec3 v_ort;
varying flat vec2 v_alter; // Alter 0..1, Glut

void vertex() {
	vec3 p0 = MODEL_MATRIX[3].xyz, g = MODEL_MATRIX[1].xyz;
	float t = uhr - INSTANCE_CUSTOM.x, a = clamp(t / max(INSTANCE_CUSTOM.y, 0.001), 0.0, 1.0);
	vec3 tempo; float liegt;
	vec3 p = flug(p0, MODEL_MATRIX[0].xyz, max(t, 0.0), 0.0, INSTANCE_CUSTOM.w, tempo, liegt);
	float eigen = fract(p0.x * 7.31 + p0.z * 3.17 + p0.y * 1.7) * 6.283;
	float r = g.x * (0.35 + 0.65 * (1.0 - pow(1.0 - a, 3.0))) * step(0.0, t) * step(a, 0.999);
	mat3 d = drehung(vec3(0.0, 1.0, 0.0), eigen + t * 0.5) * drehung(vec3(1.0, 0.0, 0.0), eigen * 2.0 + t * 0.35);
	v_ort = VERTEX + eigen;
	p.y = max(p.y, grund(p0, p.xz) + r * 0.45);
	if (p0.z < 0.0 && p0.y < -1.0) p.z = min(p.z, -r * 0.7);
	VERTEX = (VIEW_MATRIX * vec4(p + d * VERTEX * r, 1.0)).xyz;
	NORMAL = normalize(mat3(VIEW_MATRIX) * d * NORMAL);
	v_farbe = eckfarbe(COLOR.rgb);
	v_alter = vec2(a, g.y * max(0.0, 1.0 - a * 3.2));
}

void fragment() {
	float n = sin(v_ort.x * 4.1 + sin(v_ort.y * 3.3)) * sin(v_ort.y * 4.7 + sin(v_ort.z * 3.9)) * sin(v_ort.z * 4.3 + sin(v_ort.x * 3.1)) * 0.5 + 0.5;
	float rand = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	if (n * 0.65 + (1.0 - rand) * 0.35 < smoothstep(0.35, 1.0, v_alter.x) * 1.02) discard;
	ALBEDO = v_farbe * (1.0 - v_alter.y * 0.8);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = v_farbe * vec3(0.05, 0.05, 0.08) + mix(vec3(1.0, 0.16, 0.01), vec3(1.0, 0.75, 0.25), 1.0 - rand) * v_alter.y * 1.7;
}

void light() {
	DIFFUSE_LIGHT += (0.30 + 0.46 * stufen(dot(NORMAL, LIGHT) + 0.08, ATTENUATION)) * LIGHT_COLOR / PI;
}
