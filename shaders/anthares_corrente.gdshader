shader_type spatial;
// Correntes em chamas entre as lanças: cada pedaço da faixa é um vão. O shader pendura a faixa entre as duas lanças
// e a vira para a câmera; os elos ficam no meio e o fogo sobe deles.
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

uniform float relogio;
uniform float sentenca;
uniform float raio = 11.5;
uniform float alto = 3.2;       // altura das argolas
uniform float barriga = 1.5;    // quanto a corrente cede no meio
uniform float vaos = 8.0;
uniform float giro = 0.39;
uniform float frente = 0.62;    // tamanho das lanças da frente
uniform float some = 1.0;
varying float semente;
varying float comprido;

float sorte(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(sorte(i), sorte(i + vec2(1.0, 0.0)), f.x), mix(sorte(i + vec2(0.0, 1.0)), sorte(i + vec2(1.0, 1.0)), f.x), f.y);
}

float tamanho(float a) {
	return mix(1.0, frente, smoothstep(0.35, 0.95, sin(a)));
}

vec3 ponto(float u, float k) {
	float a0 = giro + 6.28318 / vaos * k;
	float a1 = a0 + 6.28318 / vaos;
	vec3 a = vec3(cos(a0) * raio, alto * tamanho(a0), sin(a0) * raio);
	vec3 b = vec3(cos(a1) * raio, alto * tamanho(a1), sin(a1) * raio);
	vec3 p = mix(a, b, 0.04 + u * 0.92);
	p.y -= barriga * mix(tamanho(a0), tamanho(a1), 0.5) * (4.0 * u * (1.0 - u)) * (1.0 + 0.05 * sin(relogio * 1.6 + k * 2.0));
	return p;
}

void vertex() {
	float k = INSTANCE_CUSTOM.r * vaos;
	semente = k;
	vec3 p = ponto(UV.x, k);
	vec3 q = ponto(UV.x + 0.02, k);
	comprido = length(ponto(1.0, k) - ponto(0.0, k)) * 1.06;
	vec3 olho = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vec3 lado = normalize(cross(q - p, olho - p));
	lado *= lado.y < 0.0 ? -1.0 : 1.0;
	VERTEX = p + lado * (UV.y - 0.34) * 1.15;
}

void fragment() {
	float x = UV.x * comprido;
	float y = (UV.y - 0.34) * 1.15;     // metros a partir do meio da corrente
	// elos: um de frente (argola aberta), um de lado (barra)
	float passo = 0.27;
	float e = x / passo;
	float par = mod(floor(e), 2.0);
	float ex = (fract(e) - 0.5) * passo;
	vec2 q = vec2(ex / 0.175, y / 0.095);
	float argola = 1.0 - smoothstep(0.24, 0.34, abs(length(q) - 0.78));
	vec2 b = vec2(max(0.0, abs(ex) - 0.115), y);
	float barra = 1.0 - smoothstep(0.030, 0.042, length(b));
	float elo = max(par > 0.5 ? argola : barra, 0.0);
	// fogo que sobe da corrente
	vec2 f = vec2(x * 2.6 + semente * 9.0, y * 2.2 - relogio * 2.3);
	float n = ruido(f) * 0.6 + ruido(f * 2.3 + 5.0) * 0.4;
	float cima = y > 0.0 ? y / 0.74 : -y / 0.24;
	float onda=pow(max(0.,cos(6.28318*(UV.x*.72+semente*.125-relogio*.65))),6.);
	float forma = n * 1.25 + 0.30 - cima * 1.28 + .21*onda + .16*sentenca;
	float fogo = smoothstep(0.42, 0.52, forma);
	float quente = smoothstep(0.62, 0.86, forma);
	float branco = smoothstep(0.90, 1.12, forma);
	vec3 cor = mix(vec3(0.72, 0.045, 0.015), vec3(1.0, 0.27, 0.05), quente);
	cor = mix(cor, vec3(1.0, 0.74, 0.34), branco);
	vec3 ferro = mix(vec3(0.16, 0.035, 0.02), vec3(1.0, 0.52, 0.16), 0.35 + 0.65 * smoothstep(0.35, 0.75, ruido(vec2(x * 3.0 - relogio * 0.7, semente))));
	float halo = exp(-abs(y) * 7.0) * 0.38;
	vec3 c = mix(cor, ferro, elo);
	float a = max(max(elo, fogo * 0.94), halo);
	if (elo < 0.05 && fogo < 0.05) {
		c = vec3(0.9, 0.10, 0.03);
	}
	ALBEDO = c * 1.16 + vec3(1.,.63,.15)*(onda*.73+sentenca*.82)*max(elo,quente);
	ALPHA = a * some;
}
