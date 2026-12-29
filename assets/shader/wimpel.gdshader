shader_type spatial;
// Wimpelketten im Dorf. UV wie in stoffbahn.gdshader (v entlang, 0 = an der Schnur), UV2.x = Lage auf der Schnur, UV2.y = Nummer der Kette.
// zittern und fest kommen beim Hochbau aus dorf.gd und hängen nur an zeit, sonst sind beide 0.
render_mode cull_disabled;
#include "comic.gdshaderinc"
uniform float zeit = 0.0;
uniform float zittern = 0.0; // Beben des Bodens
uniform float fest = 0.0; // kräftiger Wind beim Jubel
varying float v_falte;

void vertex() {
	float t = TIME * 1.5 + MODEL_MATRIX[3].x * 0.37;
	float frei = UV.y;
	float w = sin(UV.y * 5.0 - t) + 0.4 * sin(UV.y * 11.0 - t * 1.7 + UV.x * 2.0);
	v_falte = cos(UV.y * 5.0 - t) * frei;
	VERTEX.z += w * frei * 0.16 + sin(TIME * 2.3) * UV.y * 0.12;
	float bauch = 4.0 * UV2.x * (1.0 - UV2.x); // die Schnur ist an beiden Enden fest
	float ph = UV2.x * 34.0 + UV2.y * 2.1;
	VERTEX.y += bauch * zittern * 0.055 * sin(zeit * 52.0 + ph);
	VERTEX += NORMAL * (frei * zittern * 0.13 * sin(zeit * 44.0 + ph * 2.3));
	// Fest: die Schnur schwingt, die Wimpel stehen im Wind
	float boe = sin(zeit * 7.5 - ph * 0.55);
	VERTEX.y += fest * (bauch * 0.10 * sin(zeit * 5.0 + UV2.y) + frei * (0.16 + 0.14 * boe));
	VERTEX += NORMAL * (fest * (frei * (0.30 + 0.20 * boe) + bauch * 0.12 * sin(zeit * 3.7 + UV2.y * 1.3)));
	v_falte += fest * boe * frei * 0.8;
}

void fragment() {
	vec3 f = COLOR.rgb * COLOR.rgb;
	ALBEDO = f * (0.94 + 0.10 * v_falte);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	EMISSION = f * 0.10;
}

void light() {
	DIFFUSE_LIGHT += mix(0.45, 1.0, smoothstep(-0.25, 0.15, dot(NORMAL, LIGHT) + v_falte * 0.12)) * smoothstep(0.08, 0.72, ATTENUATION) * LIGHT_COLOR / PI;
}
