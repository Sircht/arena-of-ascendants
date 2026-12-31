// Miolo das camadas de efeito (arena3d/vfx_camadas_3d.gd). Dois shaders usam este arquivo:
// vfx_camada_soma (energia: pinta a cor E brilha, então lê igual em chão claro e escuro) e vfx_camada_mistura (fumaça, sombra, pedra: não clareia a tela).
uniform sampler2D mascara : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D ruido : hint_default_white, filter_linear, repeat_enable;
uniform vec4 cor : source_color = vec4(1.0);
uniform vec4 nucleo : source_color = vec4(1.0);
uniform vec4 cor_fim : source_color = vec4(1.0);
uniform float idade = 0.0;        // 0 nasce, 1 some
uniform float opacidade = 1.0;
uniform float intensidade = 1.0;
uniform float forma = 0.0;        // 0 textura, 1 anel desenhado, 2 disco macio
uniform float espessura = 0.12;   // anel: largura da faixa (fração do raio)
uniform vec2 grade = vec2(1.0);
uniform float quadros = 1.0;
uniform float quadro_fixo = -1.0;
uniform float varredura = 0.0;    // 1 = revela da esquerda para a direita
uniform float colorido = 0.0;     // 1 = usa as cores da própria textura
uniform float desenho = 0.0;      // 1 = arte 2D em três tons: escuro contorno, médio cor, claro núcleo
uniform float contorno = 0.35;    // escurece a borda da forma: lê em chão claro
uniform float erosao = 0.0;       // o ruído come a forma com a idade
uniform float entra = 0.1;        // fração da vida para acender
uniform float sai = 0.5;          // a partir desta fração começa a apagar

vec4 camada(vec2 uv0, vec4 vertice) {
	vec2 uv = uv0;
	float m;
	vec3 tinta = vec3(0.0);
	float brasa = 0.0;
	if (forma > 0.5) {
		float d = length(uv0 - 0.5) * 2.0;
		if (forma < 1.5) {
			float n = texture(ruido, vec2(atan(uv0.y - 0.5, uv0.x - 0.5) * 0.477, idade * 0.35)).r;
			float larg = espessura * mix(1.0, 0.35, idade) * mix(1.0, 0.45 + n, step(0.001, erosao));
			m = smoothstep(1.0 - larg * 2.2, 1.0 - larg, d) * (1.0 - smoothstep(0.93, 1.0, d));
			brasa = smoothstep(0.7, 1.0, m) * 0.45;
		} else {
			m = pow(clamp(1.0 - d, 0.0, 1.0), 1.6);
			brasa = smoothstep(0.6, 1.0, m);
		}
	} else {
		float q = quadro_fixo > -0.5 ? quadro_fixo : floor(min(idade, 0.999) * quadros);
		// Amostrar dentro da célula, sem puxar a vizinha na filtragem linear.
		vec2 margem = 0.5 * grade / vec2(textureSize(mascara, 0));
		vec2 local_uv = clamp(uv0, margem, vec2(1.0) - margem);
		uv = (vec2(mod(q, grade.x), floor(q / grade.x)) + local_uv) / grade;
		vec4 tex = texture(mascara, uv);
		float lum = max(max(tex.r, tex.g), tex.b);
		m = max(colorido, desenho) > 0.5 ? tex.a : smoothstep(0.06, 0.62, tex.a * lum);
		// Só flipbooks. A borda da placa apaga antes de cortar o clarão.
		if (grade.x * grade.y > 1.0) {
			vec2 borda = min(uv0, vec2(1.0) - uv0);
			m *= smoothstep(0.0, 0.065, min(borda.x, borda.y));
		}
		brasa = smoothstep(0.8, 1.0, m) * 0.6;
		tinta = tex.rgb;
	}
	float a = m * smoothstep(0.0, max(entra, 0.001), idade) * (1.0 - smoothstep(sai, 1.0, idade));
	if (varredura > 0.5) {
		float frente = mix(0.1, 1.25, idade);
		a *= 1.0 - smoothstep(frente - 0.22, frente, uv0.x);
	}
	if (erosao > 0.0) {
		float corte = idade * erosao;
		a *= smoothstep(corte, corte + 0.18, texture(ruido, uv0 * 1.5 + vec2(idade * 0.2, 0.0)).r);
	}
	vec4 base = mix(cor, cor_fim, idade) * vertice;
	vec3 corpo = base.rgb * mix(1.0 - contorno, 1.0, smoothstep(0.1, 0.55, m));
	vec3 rgb = mix(mix(corpo, nucleo.rgb, brasa * nucleo.a), tinta * base.rgb, step(0.5, colorido));
	if (desenho > 0.5) {
		float t = tinta.r;
		rgb = mix(base.rgb * 0.42, base.rgb, smoothstep(0.1, 0.24, t));
		rgb = mix(rgb, nucleo.rgb, smoothstep(0.4, 0.8, t));
	}
	return vec4(rgb * intensidade, clamp(a * base.a * opacidade, 0.0, 1.0));
}
