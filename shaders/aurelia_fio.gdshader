shader_type spatial;
// Ligação da Ascensão Seráfica: penas de luz soltas voando em arco, uma atrás da outra, de `de` para `ate`.
// De propósito não parece o cordão trançado e reto da lanterna do Mori (runa_fio): aqui é arco, e feito de penas.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, world_vertex_coords;

uniform vec3 de;
uniform vec3 ate;
uniform vec3 cor : source_color = vec3(1.0, 0.76, 0.24);
uniform float largura = 0.42;                          // meia largura da pena, em metros
uniform float arco = 0.22;                             // altura do arco, em fração da distância
uniform float passo = 1.2;                             // distância entre uma pena e outra, em metros
uniform float ativo : hint_range(0.0, 1.0) = 0.0;

varying float metros;

vec3 caminho(float x, float alto) {
	return mix(de, ate, x) + vec3(0.0, alto * 4.0 * x * (1.0 - x), 0.0);
}

void vertex() {
	metros = distance(de, ate);
	float alto = metros * arco + 0.25;
	vec3 p = caminho(UV.x, alto);
	vec3 rumo = caminho(UV.x + 0.02, alto) - caminho(UV.x - 0.02, alto);
	vec3 lado = normalize(cross(rumo, CAMERA_POSITION_WORLD - p));
	VERTEX = p + lado * (UV.y - 0.5) * 2.0 * largura;
}

void fragment() {
	float y = (UV.y - 0.5) * 2.0;
	float n = max(1.0, metros / passo);
	float anda = UV.x * n - TIME * 2.6;
	float u = fract(anda);                             // 0 = cabo da pena, 1 = ponta, virada para onde ela voa
	float balanco = 0.14 * sin(floor(anda) * 2.4 + TIME * 3.0);
	float v = y - balanco;
	float curva = 0.16 * u * u - 0.05;                 // a pena é levemente curva, com o cabo pelado atrás
	v -= curva;
	float c = clamp((u - 0.24) / 0.72, 0.0, 1.0);
	float meia = 0.62 * pow(sin(3.14159 * pow(c, 1.25)), 0.55) * (v > 0.0 ? 1.0 : 0.62);   // um lado mais largo que o outro
	float fenda = abs(fract((c - abs(v) * 0.55) * 3.0 + 0.2) - 0.5);                          // rasgos na borda
	meia *= 1.0 - 0.45 * smoothstep(0.1, 0.0, fenda) * step(0.15, c);
	float dentro = step(0.001, meia) * smoothstep(meia, meia - 0.1, abs(v));
	float beira = smoothstep(meia - 0.3, meia, abs(v));
	float cabo = smoothstep(0.08, 0.02, abs(v)) * step(0.02, u) * step(u, 0.9);
	float pena = max(dentro, cabo);
	float rastro = smoothstep(0.07, 0.0, abs(y)) * 0.3;      // fiapo de luz que segura o caminho
	float pontas = smoothstep(0.0, 0.08, UV.x) * smoothstep(1.0, 0.92, UV.x);
	ALBEDO = mix(vec3(1.0, 0.99, 0.94), cor, clamp(max(beira * 0.9, cabo * dentro * 0.7) + 0.12 + rastro * (1.0 - pena) * 3.0, 0.0, 1.0));
	ALPHA = ativo * pontas * max(pena, rastro);
}
