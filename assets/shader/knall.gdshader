shader_type spatial;
// Comic-Knall: eine Kugel, die aufblitzt, sich in Fetzen auflöst und verschwindet
render_mode unshaded, cull_back, shadows_disabled, depth_draw_opaque;
instance uniform float t : instance_index(0) = 0.0; // 0 bis 1
instance uniform vec3 farbe : instance_index(1) = vec3(1.0, 0.55, 0.12);
instance uniform float hell : instance_index(2) = 1.0; // kleiner = gedämpft, wenn "Helle Blitze" aus ist
varying vec3 v_ort;

float rauschen(vec3 p) {
	return sin(p.x * 3.1 + sin(p.y * 2.3)) * sin(p.y * 3.7 + sin(p.z * 2.9)) * sin(p.z * 3.3 + sin(p.x * 2.1));
}

void vertex() {
	v_ort = VERTEX * 2.0;
	VERTEX += NORMAL * rauschen(v_ort * 1.4 + t * 2.0) * 0.16;
}

void fragment() {
	float n = rauschen(v_ort * 1.9 - vec3(0.0, t * 2.5, 0.0)) * 0.5 + 0.5;
	if (n < t * 1.25 - 0.18) discard;
	float rand = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float kern = step(rand + t * 0.9, 0.62) * hell;
	ALBEDO = mix(farbe, mix(farbe, vec3(1.0, 0.95, 0.75), 0.8), kern) * mix(mix(1.0, 1.9, hell), 0.8, t);
}
