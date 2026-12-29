shader_type spatial;
// Umrisslinie der großen Bruchstücke: dieselbe Flugbahn, etwas aufgeblasen und von innen gesehen
render_mode skip_vertex_transform, unshaded, cull_front, shadows_disabled;
#include "teilchenflug.gdshaderinc"
uniform float dicke = 2.6;

void vertex() {
	bruchstueck(MODEL_MATRIX, INSTANCE_CUSTOM, VERTEX, NORMAL);
	vec4 v = VIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 nv = normalize(mat3(VIEW_MATRIX) * NORMAL);
	float weit = max(-v.z, 0.05);
	float punkt = 2.0 * weit / (abs(PROJECTION_MATRIX[1][1]) * 1080.0);
	v.xyz += nv * dicke * clamp(14.0 / weit, 0.35, 1.0) * punkt;
	v.z -= punkt * 1.5;
	VERTEX = v.xyz;
	NORMAL = nv;
	POSITION = PROJECTION_MATRIX * v;
	if (IN_SHADOW_PASS) POSITION = vec4(2.0, 2.0, 2.0, 1.0); // Linien werfen keinen Schatten
}

void fragment() { ALBEDO = vec3(0.010, 0.006, 0.015); }
