shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Chão da ult do Boreas Coveiro Espectral: cova funda com almas girando, boca de pedra, chão gelado e o fio que marca a área.
// Quem manda nos valores é assets/mag/efeitos/cova_das_almas.gd. No centro (0,0), raio 1 = borda da zona.
uniform sampler2D rachadura : repeat_enable, filter_linear_mipmap;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform float abre = 1.0;      // 0 = nada, 1 = cova aberta e gelo até a borda
uniform float fecha = 0.0;     // no fim a cova se fecha
uniform float brilho = 0.0;
uniform float opacidade = 1.0;
uniform float tempo = 0.0;
uniform float cova = 0.42;
uniform vec3 fundo : source_color = vec3(0.01, 0.05, 0.06);
uniform vec3 alma : source_color = vec3(0.13, 0.62, 0.55);
uniform vec3 luz : source_color = vec3(0.74, 1.0, 0.92);
uniform vec3 pedra : source_color = vec3(0.34, 0.37, 0.37);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.02) { discard; }
	float ang = atan(p.y, p.x) / TAU;
	float irregular = texture(ruido, p * 0.8).r - 0.5;
	float boca = cova * abre * (1.0 - fecha * 0.7);
	// a parede de trás da cova aparece mais que a da frente: o fundo desce em direção à câmera
	vec2 q = p - vec2(0.0, 0.10 * boca / cova);
	float d = length(q);
	vec2 esp = vec2(ang * 3.0 + log(d + 0.10) * 1.1 - tempo * 0.35, d * 2.2 - tempo * 0.18);
	float n = textureGrad(ruido, esp, dFdx(p) * 0.8, dFdy(p) * 0.8).r;
	float fio = smoothstep(0.54, 0.70, n);
	float parede = smoothstep(boca * 0.55, boca, d);
	vec3 dentro = mix(fundo, alma * 0.55, parede * 0.75);
	dentro = mix(dentro, alma, fio * (0.22 + 0.4 * parede));
	dentro = mix(dentro, luz, smoothstep(0.70, 0.80, n) * 0.22);
	// boca de pedra: um anel de blocos
	float larg = 0.065 * abre;
	float anel = step(boca, r) * step(r, boca + larg);
	float bloco = fract(ang * 26.0 + 0.02 * irregular);
	float junta = smoothstep(0.0, 0.10, bloco) * smoothstep(1.0, 0.90, bloco);
	float tom = 0.80 + 0.35 * fract(sin(floor(ang * 26.0) * 12.9) * 43758.5);
	vec3 pedras = pedra * tom * mix(0.35, 1.0, junta) * mix(1.25, 0.6, clamp((r - boca) / max(larg, 0.001), 0.0, 1.0));
	pedras = mix(pedras, alma, (1.0 - smoothstep(boca, boca + larg * 0.45, r)) * 0.55);
	// chão gelado até a borda: rachaduras acesas e névoa que escorre para a cova
	float frente = abre * (1.0 + 0.08 * irregular);
	float chao = 1.0 - smoothstep(frente - 0.03, frente, r);
	float veio = smoothstep(0.70, 0.92, texture(rachadura, p * 1.1).r);
	float nevoa = smoothstep(0.46, 0.75, texture(ruido, p * 0.9 + normalize(p + 0.001) * tempo * 0.05).r);
	vec3 gelado = mix(alma * 0.42, alma, nevoa * 0.6 + veio * 0.5);
	gelado = mix(gelado, luz, veio * 0.35);
	float a_chao = (0.30 + nevoa * 0.22 + veio * 0.35) * chao;
	// o fio da borda aparece inteiro desde o começo: é ele que diz até onde a ult pega
	float borda = smoothstep(0.965, 0.978, r) * (1.0 - smoothstep(0.995, 1.008, r));
	float halo = smoothstep(0.86, 0.98, r) * (1.0 - smoothstep(0.99, 1.02, r));
	vec3 cor = gelado;
	float a = a_chao + halo * 0.25;
	if (r < boca) { cor = dentro; a = 0.95; }
	if (anel > 0.5) { cor = pedras; a = 0.96; }
	cor = mix(cor, luz, clamp(borda * 0.85 + brilho * 0.45, 0.0, 1.0));
	a = max(a, borda * (0.45 + 0.5 * abre));
	ALBEDO = cor;
	ALPHA = clamp(a + brilho * 0.15 * chao, 0.0, 0.96) * opacidade * (1.0 - fecha * 0.6);
}
