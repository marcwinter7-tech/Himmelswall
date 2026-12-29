shader_type spatial;
// Funken: leuchtende Striche entlang ihrer Flugrichtung, je schneller, desto länger
render_mode skip_vertex_transform, unshaded, shadows_disabled;
#include "teilchenflug.gdshaderinc"
varying vec3 v_farbe;

void vertex() {
	vec3 p0 = MODEL_MATRIX[3].xyz, g = MODEL_MATRIX[1].xyz;
	float t = uhr - INSTANCE_CUSTOM.x, a = clamp(t / max(INSTANCE_CUSTOM.y, 0.001), 0.0, 1.0);
	vec3 tempo; float liegt;
	vec3 p = flug(p0, MODEL_MATRIX[0].xyz, max(t, 0.0), 0.0, INSTANCE_CUSTOM.w, tempo, liegt);
	float schnell = length(tempo);
	vec3 y = schnell > 0.01 ? tempo / schnell : vec3(0.0, 1.0, 0.0);
	vec3 x = normalize(cross(y, abs(y.y) < 0.95 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
	vec3 z = cross(x, y);
	float da = (1.0 - a * a) * step(0.0, t) * step(a, 0.999);
	vec3 e = VERTEX * g.x * da;
	e.y *= clamp(schnell * 0.32, 1.0, 5.0);
	VERTEX = (VIEW_MATRIX * vec4(p + x * e.x + y * e.y + z * e.z, 1.0)).xyz;
	NORMAL = normalize(mat3(VIEW_MATRIX) * (x * NORMAL.x + y * NORMAL.y + z * NORMAL.z));
	vec3 f = eckfarbe(COLOR.rgb);
	v_farbe = mix(mix(f, vec3(1.0, 0.95, 0.8), 0.6), f, smoothstep(0.0, 0.45, a) * (1.0 - COLOR.a) + COLOR.a) * mix(mix(1.9, 0.9, COLOR.a), 0.9, a);
}

void fragment() { ALBEDO = v_farbe; }
