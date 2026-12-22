// Véu e borda da zona para materiais do mapa que já têm shader próprio (chão e props dos biomas).
// Mesma conta de zona_superficie.gdshader, sem desenhar a malha uma segunda vez.
global uniform vec2 zona_centro_m;
global uniform float zona_raio_m;
global uniform float zona_cor_forca;
global uniform vec3 zona_cor;

void zona_veu(vec2 xz, inout vec3 cor, inout vec3 luz) {
	if (zona_cor_forca <= 0.0) {
		return;
	}
	float dist = length(xz - zona_centro_m) - zona_raio_m;
	float fora = smoothstep(-0.04, 0.12, dist);
	float borda = (exp(-abs(dist) / 0.10) * 0.95 + exp(-abs(dist) / 0.55) * 0.45) * (0.9 + 0.1 * sin(TIME * 5.65));
	float a = clamp(fora * min(zona_cor_forca, 0.42) + borda * 0.85, 0.0, 1.0);
	vec3 rgb = mix(zona_cor, vec3(1.0, 0.96, 0.88), clamp(borda, 0.0, 1.0));
	cor *= 1.0 - a;
	luz = luz * (1.0 - a) + rgb * (a + borda * 2.4 * a);
}
