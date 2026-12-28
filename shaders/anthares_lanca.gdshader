shader_type spatial;
// Lanças gigantes do Duelo Real. A cor vem no vértice; o alfa diz quanto o pano balança (0 = metal).
render_mode cull_disabled, fog_disabled;

varying float pano;
varying vec3 lugar;

void vertex() {
	pano = COLOR.a;
	float s = INSTANCE_CUSTOM.r * 6.28;
	float t = TIME * 2.1 + s;
	VERTEX.z += pano * (sin(t + VERTEX.y * 2.3 + VERTEX.x * 3.0) * 0.20 + sin(t * 1.7 + VERTEX.y * 4.0) * 0.07);
	VERTEX.x += pano * sin(t * 0.8 + VERTEX.y * 1.7) * 0.10;
	lugar = VERTEX;
}

void fragment() {
	bool tecido = pano > 0.002;
	ALBEDO = COLOR.rgb;
	METALLIC = tecido ? 0.0 : 0.35;
	ROUGHNESS = tecido ? 0.95 : 0.38;
	SPECULAR = tecido ? 0.1 : 0.7;
	// contraluz do eclipse no contorno e o calor das correntes subindo da altura delas
	float borda = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.5);
	vec3 luz = COLOR.rgb * vec3(1.0, 0.22, 0.10) * borda * 1.5;
	luz += COLOR.rgb * vec3(0.9, 0.38, 0.14) * exp(-abs(lugar.y - 3.2) * 1.4) * (tecido ? 0.25 : 0.8);
	if (tecido) {
		luz += COLOR.rgb * vec3(0.75, 0.6, 0.6) * (0.6 + 0.4 * sin(lugar.x * 16.0));
	}
	if (COLOR.r > 0.35 && COLOR.g < COLOR.r * 0.16 && !tecido) {
		luz = vec3(1.0, 0.08, 0.04) * (1.3 + 0.4 * sin(TIME * 3.0));      // gema
	}
	EMISSION = luz;
}
