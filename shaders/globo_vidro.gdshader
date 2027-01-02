shader_type spatial;
// Vidro do globo de cristal (Tekton Grand Circus, arena3d/heroi_visual_3d.gd): só soma luz por cima da pintura.
// Beira dourada que aparece de qualquer lado, reflexo da lona e um véu de estrelas que se mexe por dentro.
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;

uniform vec3 beira : source_color = vec3(1.0, 0.72, 0.34);
uniform vec3 veu : source_color = vec3(0.50, 0.26, 1.0);
uniform float forca = 1.0;

varying vec3 lugar;

void vertex() {
	lugar = NORMAL;
}

void fragment() {
	float de_frente = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float aro = pow(1.0 - de_frente, 3.0);
	// reflexo em janela no alto à esquerda, e um menor do outro lado, como vidro polido
	float janela = smoothstep(0.90, 0.95, dot(NORMAL, normalize(vec3(-0.50, 0.62, 0.62)))) * 0.55;
	janela += smoothstep(0.975, 0.985, dot(NORMAL, normalize(vec3(0.58, -0.42, 0.70)))) * 0.30;
	float a = lugar.y * 5.0 + sin(lugar.x * 4.0 + TIME * 0.5) + sin(lugar.z * 5.0 - TIME * 0.35);
	float nuvem = smoothstep(0.55, 1.0, sin(a + TIME * 0.4)) * de_frente * 0.22;
	ALBEDO = beira * aro * 1.1 + vec3(1.0, 0.97, 0.90) * janela + veu * nuvem;
	ALPHA = clamp(forca, 0.0, 1.0);
}
