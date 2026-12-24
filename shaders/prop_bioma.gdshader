// PROPS DOS BIOMAS (arena3d/props_biomas.gd): UM material para pedra, árvore, ruína, cristal e mato
// dos cinco biomas. A cor vem pintada no vértice do modelo; o alfa do vértice escolhe a pincelada
// (camada do atlas): 0 pedra, 1 folha, 2 madeira, 3 liso, 4 brilho (acende).
// O prop que fica entre a câmera e o herói abre um buraco pontilhado, sem virar vidro: a silhueta
// e a base continuam. INSTANCE_CUSTOM.a é a opacidade da peça (mato com o herói dentro).
shader_type spatial;
render_mode specular_disabled;

#include "res://shaders/zona_veu.gdshaderinc"
#include "res://shaders/profundidade_runas.gdshaderinc"

global uniform vec3 heroi_pos_m;    // herói que a câmera segue (m)
global uniform float heroi_abre;    // 1 = abre janela nos props que tapam o herói

uniform sampler2DArray pinceladas : filter_linear_mipmap, repeat_enable;
uniform float escala_pincel = 0.38;
uniform float cor_forca = 0.92;        // saturação dos props (1 = como foi pintado)
uniform float claridade = 1.18;
uniform vec3 cor_sombra : source_color = vec3(0.47, 0.48, 0.74);   // lado sem sol: azulado e legível, nunca preto
uniform float dobra_luz = 0.45;        // quanto o sol dá a volta na peça (0 = corte seco)
uniform float brilho = 1.7;            // cristal e brasa passam do limiar do bloom; o resto do mapa não
uniform float raio_janela_m = 1.5;     // metros em volta do herói totalmente abertos
uniform float borda_janela_m = 1.3;    // até onde a janela vai fechando
uniform float base_solida_m = 0.55;    // altura da base que nunca some
uniform float pulso = 0.6;
uniform bool some_na_nevoa = false;    // só nas Ilhas Partidas: o que está preso no penhasco some com ele

varying vec3 mundo;
varying vec3 dir;
varying float base_y;
varying float opaco;
varying flat float camada;
varying vec4 capa;          // cor do musgo, neve, areia ou cinza que pousa na pedra (rgb) e quanto (a)

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	dir = abs(normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz));
	base_y = MODEL_MATRIX[3].y;
	opaco = INSTANCE_CUSTOM.a;
	camada = floor(COLOR.a * 8.0);
	capa = vec4(UV, UV2);
}

float pontilhado(vec2 p) {
	return fract(52.9829189 * fract(dot(floor(p), vec2(0.06711056, 0.00583715))));
}

void fragment() {
	float alfa = opaco;
	if (heroi_abre > 0.5) {
		// distância do ponto até a linha câmera -> peito do herói
		vec3 olho = CAMERA_POSITION_WORLD;
		vec3 linha = heroi_pos_m + vec3(0.0, 0.9, 0.0) - olho;
		float comp = length(linha);
		vec3 d = linha / comp;
		float t = dot(mundo - olho, d);
		if (t > 0.0 && t < comp - 0.7) {
			float longe = length(mundo - olho - d * t);
			float janela = smoothstep(raio_janela_m, raio_janela_m + borda_janela_m, longe);
			float base = 1.0 - smoothstep(base_solida_m, base_solida_m + 0.5, mundo.y - base_y);
			alfa *= max(max(janela, base), 0.12);
		}
	}
	if (alfa < 0.99 && pontilhado(FRAGCOORD.xy) > alfa) {
		discard;
	}
	// a pincelada vem do plano que a face mais encara: uma leitura no lugar de três
	vec3 p = mundo * escala_pincel;
	vec3 px = dFdx(p);
	vec3 py = dFdy(p);
	vec2 u = p.xy;
	vec2 ux = px.xy;
	vec2 uy = py.xy;
	if (dir.y >= dir.x && dir.y >= dir.z) {
		u = p.xz;
		ux = px.xz;
		uy = py.xz;
	} else if (dir.x > dir.z) {
		u = p.zy;
		ux = px.zy;
		uy = py.zy;
	}
	float tinta = textureGrad(pinceladas, vec3(u, min(camada, 3.0)), ux, uy).r;
	vec3 cor = COLOR.rgb * mix(0.74, 1.26, tinta);
	if (camada < 0.5) {
		// pé da pedra mais escuro e frio: assenta no chão
		cor *= mix(vec3(0.62, 0.64, 0.72), vec3(1.0), smoothstep(-0.05, 0.7, mundo.y - base_y));
		if (capa.a > 0.12) {   // só o alto da pedra paga esta leitura
			// o que pousa em cima: mancha cheia e calma, só a borda é recortada
			float folha = textureLod(pinceladas, vec3(mundo.xz * 0.30 + mundo.y * 0.08, 1.0), 3.5).r - 0.47;
			float beira = capa.a + 0.9 * folha;
			float sobe = smoothstep(0.46, 0.54, beira);
			float labio = smoothstep(0.34, 0.46, beira) * (1.0 - sobe);
			cor *= 1.0 - 0.22 * labio;
			cor = mix(cor, capa.rgb * (0.95 + 0.45 * folha), sobe);
		}
	}
	cor = mix(vec3(dot(cor, vec3(0.3, 0.59, 0.11))), cor, cor_forca) * claridade + 0.012;
	if (camada > 0.5 && camada < 1.5) {
		cor *= vec3(0.77, 0.81, 0.74);   // folha: puxa o amarelo para o verde do chão
	}
	// topo mais claro e pé mais escuro: leitura de volume na câmera alta
	cor *= 0.84 + 0.20 * dir.y + 0.10 * smoothstep(0.0, 2.5, mundo.y - base_y);
	vec3 luz = vec3(0.0);
	if (camada > 3.5) {
		luz = COLOR.rgb * brilho * (0.75 + 0.25 * sin(TIME * 1.5 + mundo.x + mundo.z) * pulso);
	}
	cor = cor / (1.0 + 0.45 * cor);   // segura o branco da neve
	if (some_na_nevoa && mundo.y < -0.6) {
		desce_na_nevoa(mundo.y, tinta, cor, luz);
	}
	zona_veu(mundo.xz, cor, luz);
	ALBEDO = cor;
	EMISSION = luz;
	ROUGHNESS = 0.9;
}

// Luz de pintura: o sol dobra em volta da forma e a sombra tem cor, em vez de cair no preto.
void light() {
	float sol = clamp((dot(NORMAL, LIGHT) + dobra_luz) / (1.0 + dobra_luz), 0.0, 1.0);
	vec3 luz = vec3(sol * ATTENUATION);
	if (LIGHT_IS_DIRECTIONAL) {
		luz = mix(cor_sombra * 0.42, vec3(1.0), smoothstep(0.0, 0.85, sol) * ATTENUATION);
	}
	DIFFUSE_LIGHT += luz * LIGHT_COLOR / PI;
}
