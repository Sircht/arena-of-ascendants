shader_type spatial;
// LONA DE CIRCO da Vigília na skin Grand Circus do Mori (assets/mori/efeitos/jardim.gd): parede baixa e teto que sobe em
// ponta, com gomos na cor do time, cordões de lâmpadas e bandeirinhas. Quase vazada no meio, para ver quem está dentro.
// A malha é meia esfera de raio 1; a forma da lona sai daqui.
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_back, fog_disabled;

uniform vec3 cor : source_color = vec3(0.16, 0.30, 0.95);      // azul do seu time, vermelho do inimigo
uniform float tempo = 0.0;
uniform float forca = 1.0;

const float PAREDE = 0.28;
const vec3 CREME = vec3(1.0, 0.93, 0.80);
const vec3 DOURADO = vec3(1.0, 0.74, 0.26);

varying float alto;

void vertex() {
	alto = clamp(VERTEX.y, 0.0, 1.0);
	float sobe = clamp((alto - PAREDE) / (1.0 - PAREDE), 0.0, 1.0);
	float r = pow(1.0 - sobe, 1.35);                            // teto cavado, com ponta
	vec2 d = length(VERTEX.xz) > 0.001 ? normalize(VERTEX.xz) : vec2(0.0);
	VERTEX = vec3(d.x * r, (alto + 0.22 * sobe * sobe) * smoothstep(0.0, 0.5, forca), d.y * r);
}

void fragment() {
	float g = UV.x * 18.0;                                      // 18 gomos
	float borda = abs(fract(g) - 0.5) * 2.0;                    // 1 na costura
	float listra = step(0.5, fract(g * 0.5));
	float costura = smoothstep(0.93, 0.98, borda);
	float arco = PAREDE - 0.035 * (1.0 - borda * borda);       // o cordão cai entre uma costura e outra: nada de aro reto
	float cordao = 1.0 - smoothstep(0.005, 0.011, abs(alto - arco));
	// bandeirinhas logo abaixo do cordão
	float v = abs(fract(g * 2.0) - 0.5) * 2.0;
	float cai = arco - alto;
	float band = step(0.0, cai) * (1.0 - smoothstep(0.0, 0.012, cai - 0.13 * (1.0 - v)));
	// lâmpadas ao longo de uma costura sim, outra não
	float k = floor(alto * 11.0);
	vec2 q = vec2((1.0 - borda) * 0.5 * 0.35 * (1.05 - alto), (fract(alto * 11.0) - 0.5) / 11.0);
	float par = step(0.5, fract(floor(g + 0.5) * 0.5)) * step(PAREDE, alto);
	float pisca = 0.6 + 0.4 * sin(tempo * 5.0 + k * 2.1 + floor(g + 0.5) * 1.3);
	float luz = (1.0 - smoothstep(0.008, 0.013, length(q))) * par;
	float halo = exp(-dot(q, q) / 0.0009) * pisca * par;
	vec3 c = mix(cor, CREME, listra);
	c = mix(c, mix(DOURADO, cor, step(0.5, fract(g))), band);
	c = mix(c, DOURADO, max(costura * 0.8, max(cordao, halo * 0.8)));
	c = mix(c, vec3(1.0, 0.97, 0.86), luz);
	float beira = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
	float pano = mix(0.09, 0.22, smoothstep(0.75, 1.0, alto)) + 0.14 * beira;
	ALBEDO = c;
	ALPHA = clamp(pano + band * 0.55 + cordao * 0.45 + costura * 0.22 + luz * 0.9 + halo * 0.35, 0.0, 0.95) * forca;
}
