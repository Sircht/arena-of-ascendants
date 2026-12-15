// Véu fora da zona e borda luminosa SEGUINDO O RELEVO (15/12/2026): roda como
// next_pass só dos materiais do mapa, então a faixa de glow sobe parede, ponte,
// telhado e desnível junto com a peça, sem cortar reto pelo ar nem afundar.
// Herói, skill, VFX, placa e HUD nunca são pintados. Não é pós-processo.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded, fog_disabled;

global uniform vec2 zona_centro_m;
global uniform float zona_raio_m;
global uniform float zona_cor_forca;
global uniform vec3 zona_cor;

uniform float alfa_fade = 1.0;
uniform float borda_m = 0.55;      // largura da faixa luminosa no relevo
uniform float borda_forca = 1.0;   // força do glow da faixa (data/balance.json)

varying vec3 mundo;

void vertex() {
	// Desloca um fio para fora da superfície para não brigar no teste de profundidade.
	VERTEX += NORMAL * 0.02;
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float d = length(mundo.xz - zona_centro_m);
	float dist = d - zona_raio_m;
	float fora = smoothstep(-0.04, 0.12, dist);
	// Faixa da borda: núcleo branco quente sobre a linha, halo caindo dos dois lados.
	float nucleo = exp(-abs(dist) / 0.10);
	float halo = exp(-abs(dist) / max(borda_m, 0.05));
	float pulso = 0.9 + 0.1 * sin(TIME * 6.2831853 * 0.9);
	float borda = (nucleo * 0.95 + halo * 0.45) * borda_forca * pulso;
	if (fora <= 0.003 && borda <= 0.01 || alfa_fade <= 0.003) {
		discard;
	}
	// Fora: véu vermelho rosado, mapa continua reconhecível embaixo.
	vec3 veu = zona_cor;
	vec3 rgb = mix(veu, vec3(1.0, 0.96, 0.88), clamp(borda, 0.0, 1.0));
	ALBEDO = rgb;
	ALPHA = clamp(fora * clamp(zona_cor_forca, 0.0, 0.42) + borda * 0.85, 0.0, 1.0) * alfa_fade;
	// Emissão HDR na faixa: o bloom do Environment espalha o brilho pela tela.
	EMISSION = rgb * borda * 2.4;
}
