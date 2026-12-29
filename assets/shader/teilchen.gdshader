shader_type spatial;
// Bruchstücke und Kristalle. Farbe je Stück, alpha = 1 ohne Glühen
render_mode skip_vertex_transform;
#include "teilchenflug.gdshaderinc"
varying flat float v_glut;
varying vec3 v_farbe;

void vertex() {
	bruchstueck(MODEL_MATRIX, INSTANCE_CUSTOM, VERTEX, NORMAL);
	v_farbe = eckfarbe(COLOR.rgb);
	float a = clamp((uhr - INSTANCE_CUSTOM.x) / max(INSTANCE_CUSTOM.y, 0.001), 0.0, 1.0);
	v_glut = (1.0 - COLOR.a) * (1.0 - 0.75 * a); // Kristalle verglimmen
	VERTEX = (VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	NORMAL = normalize(mat3(VIEW_MATRIX) * NORMAL);
}

void fragment() {
	ALBEDO = v_farbe * (1.0 - v_glut * 0.7);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = v_farbe * v_glut * 1.6 + himmel_rand * v_farbe * saum(NORMAL, VIEW, 0.42) * 0.5;
}

void light() {
	DIFFUSE_LIGHT += stufen(dot(NORMAL, LIGHT), ATTENUATION) * LIGHT_COLOR / PI;
}
