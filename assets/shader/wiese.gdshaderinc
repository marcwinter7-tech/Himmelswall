// Farbe der Wiese an einer Stelle. Boden und Grashalme benutzen dieselbe, damit die Halme mit dem Boden verschmelzen.
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform vec4 druckwelle = vec4(0.0, 0.0, -100.0, 0.0); // Mitte x, z, Radius, Stärke: läuft nach dem Schlussstein über die Wiese

// 0..1: wie stark die Front der Druckwelle an dieser Stelle gerade ist
float wellenfront(vec2 p) {
	float d = length(p - druckwelle.xy) - druckwelle.z;
	return druckwelle.w * smoothstep(-24.0, -1.0, d) * (1.0 - smoothstep(0.0, 2.5, d)); // scharfe Front, lange Schleppe
}

vec3 wiesenfarbe(vec2 p) {
	float gross = texture(rauschen, p * 0.0065).r;
	float klein = texture(rauschen, p * 0.034 + 0.37).r;
	vec3 f = mix(vec3(0.150, 0.330, 0.062), vec3(0.235, 0.440, 0.082), smoothstep(0.38, 0.52, gross));
	f = mix(f, vec3(0.360, 0.500, 0.120), smoothstep(0.60, 0.68, gross) * 0.75);
	return f * (0.90 + 0.20 * smoothstep(0.44, 0.56, klein));
}

float wolkenschatten(vec2 p, float zeit) {
	return smoothstep(0.60, 0.70, texture(rauschen, p * 0.0031 + vec2(zeit * 0.0012, zeit * 0.0005)).r);
}
