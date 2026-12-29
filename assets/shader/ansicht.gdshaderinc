// Waffen und Hände: biegsame Wurfarme und auf Wunsch das eigene Sichtfeld der Ich-Ansicht.
// Dieselbe Biegung rechnet src/oberflaeche/figuren/bogen_form.gd für die Sehne.
uniform bool ich = false; // Ich-Ansicht: festes Sichtfeld und immer vor der Mauer
uniform float sicht = 1.0; // Halbes Sichtfeld der Ich-Ansicht als Tangens
const float ARM_AB = 0.17;
instance uniform float kruemmung : instance_index(0) = 0.0; // Bogenmaß je Meter Wurfarm

void biegen(inout vec3 p, inout vec3 n) {
	float s = abs(p.y) - ARM_AB;
	if (abs(kruemmung) < 0.0005 || s <= 0.0) return;
	float seite = sign(p.y), a = kruemmung * s, sa = sin(a), ca = cos(a);
	p = vec3(p.x, seite * (ARM_AB + sa / kruemmung - p.z * sa), (1.0 - ca) / kruemmung + p.z * ca);
	float ny = n.y * seite;
	n = vec3(n.x, seite * (ny * ca - n.z * sa), ny * sa + n.z * ca);
}

vec4 abbilden(vec4 blick, mat4 projektion) {
	vec4 p = projektion * blick;
	if (ich) {
		float k = 1.0 / sicht;
		p.x *= k / abs(projektion[1][1]);
		p.y *= k / abs(projektion[1][1]);
		p.z = mix(p.w, p.z, 0.5); // vordere Hälfte des Tiefenpuffers gehört der Waffe
	}
	return p;
}
