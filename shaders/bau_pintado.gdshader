// ARCA DE CARTAS (arena3d/bau_3d.gd): a mesma pintura dos props do mapa (prop_bioma.gdshader), com a pincelada
// presa na peça, para não escorrer quando a arca treme, abre e a carta sobe.
// A cor vem no vértice; o alfa escolhe a pincelada: 0 pedra, 2 madeira, 3 liso, 4 brilho (acende em cor_brilho).
shader_type spatial;
render_mode specular_disabled;

#include "res://shaders/zona_veu.gdshaderinc"

uniform sampler2DArray pinceladas : filter_linear_mipmap, repeat_enable;
uniform float escala_pincel = 0.9;
uniform vec3 cor_sombra : source_color = vec3(0.47, 0.48, 0.74);
uniform float dobra_luz = 0.45;
uniform vec4 cor_brilho : source_color = vec4(1.0, 0.8, 0.5, 1.0);
uniform float forca_brilho = 1.0;
uniform float luz_de_dentro = 0.0;   // quanto a madeira perto da boca pega da luz (0 = fechada)
uniform float boca_y = 0.8;          // altura da boca nesta peça
uniform float leito = 0.0;           // 1 = fundo de luz: forte no meio, some para as paredes
uniform float opaco = 1.0;           // some em pontilhado, sem virar vidro

varying vec3 mundo;
varying vec3 peca;
varying vec3 dir;
varying flat float camada;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	peca = VERTEX;
	dir = abs(NORMAL);
	camada = floor(COLOR.a * 8.0);
}

void fragment() {
	if (opaco < 0.99 && fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) > opaco) {
		discard;
	}
	vec2 u = dir.y >= dir.x && dir.y >= dir.z ? peca.xz : (dir.x > dir.z ? peca.zy : peca.xy);
	if (camada > 1.5 && camada < 2.5) {
		u = u.yx;        // o veio da madeira corre na largura da arca
	}
	float tinta = texture(pinceladas, vec3(u * escala_pincel, min(camada, 3.0))).r;
	vec3 cor = COLOR.rgb * mix(0.74, 1.26, tinta) * 1.18 + 0.012;
	vec3 luz = vec3(0.0);
	if (camada > 3.5) {
		cor = cor_brilho.rgb * COLOR.rgb * 0.55;
		luz = mix(cor_brilho.rgb, vec3(1.0), 0.22 * clamp(forca_brilho - 1.0, 0.0, 1.0)) * COLOR.rgb * forca_brilho * 0.62;
		if (leito > 0.5) {
			vec2 q = peca.xz / vec2(0.60, 0.40);
			float meio = clamp(1.0 - dot(q, q) * 0.55, 0.0, 1.0);
			float onda = 0.5 + 0.5 * sin(peca.x * 9.0 + sin(peca.z * 11.0 + TIME * 1.1) * 1.4 + TIME * 0.8);
			float k = mix(0.16, 1.0, meio * meio) * (0.82 + 0.18 * onda);
			cor *= k;
			luz *= k;
		}
	} else {
		float perto = exp(-6.0 * abs(peca.y - boca_y)) * luz_de_dentro;
		luz = cor_brilho.rgb * (0.25 + cor) * perto * 0.5;
	}
	cor = cor / (1.0 + 0.45 * cor);
	zona_veu(mundo.xz, cor, luz);
	ALBEDO = cor;
	EMISSION = luz;
	ROUGHNESS = 0.9;
}

void light() {
	float sol = clamp((dot(NORMAL, LIGHT) + dobra_luz) / (1.0 + dobra_luz), 0.0, 1.0);
	vec3 luz = vec3(sol * ATTENUATION);
	if (LIGHT_IS_DIRECTIONAL) {
		luz = mix(cor_sombra * 0.42, vec3(1.0), smoothstep(0.0, 0.85, sol) * ATTENUATION);
	}
	DIFFUSE_LIGHT += luz * LIGHT_COLOR / PI;
}
