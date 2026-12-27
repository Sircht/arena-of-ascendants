shader_type spatial;
// MÃO DO PRIMEIRO ASCENDENTE, o ponto de captura (arena3d/runas_3d.gd). A pedra e a sombra dos cantos vêm na cor
// do vértice; o alfa diz o que é: 1 rachadura acesa, perto de 0,5 bronze, menos que isso o clarão na pedra em volta.
// Na captura a cor de quem canaliza sobe do chão até os dedos. Modelo: ferramentas/blender/mao_runica.py.
render_mode specular_disabled;

global uniform vec3 heroi_pos_m;    // herói que a câmera segue (m)
global uniform float heroi_abre;    // 1 = abre janela no que tapa o herói

uniform sampler2D grao : filter_linear_mipmap, repeat_enable;
uniform vec3 cor : source_color = vec3(0.86, 0.88, 0.95);
uniform vec3 cor_nova : source_color = vec3(0.4, 0.7, 1.0);
uniform float forca = 1.0;
uniform float k : hint_range(0.0, 1.0) = 0.0;
uniform float pe_m = 0.1;
uniform float topo_m = 3.25;
varying vec3 lugar;
varying vec3 lado;

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lado = abs(NORMAL);
}

void fragment() {
	if (heroi_abre > 0.5) {   // herói atrás da mão: ela abre um buraco pontilhado, como as pedras do mapa
		vec3 linha = heroi_pos_m + vec3(0.0, 0.9, 0.0) - CAMERA_POSITION_WORLD;
		float comp = length(linha);
		vec3 d = linha / comp;
		float t = dot(lugar - CAMERA_POSITION_WORLD, d);
		if (t > 0.0 && t < comp - 0.7) {
			float janela = smoothstep(0.7, 1.5, length(lugar - CAMERA_POSITION_WORLD - d * t));
			float grade = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
			if (grade > max(max(janela, 1.0 - smoothstep(0.5, 1.0, lugar.y)), 0.18)) {
				discard;
			}
		}
	}
	vec2 uv = lado.y > max(lado.x, lado.z) ? lugar.xz : (lado.x > lado.z ? lugar.zy : lugar.xy);
	float traco = smoothstep(0.80, 0.97, COLOR.a);
	float bronze = smoothstep(0.44, 0.48, COLOR.a) * (1.0 - smoothstep(0.52, 0.56, COLOR.a));
	float clarao = COLOR.a * 2.5 * (1.0 - traco) * (1.0 - bronze);
	float nivel = mix(pe_m, topo_m, k);
	float subiu = step(0.001, k) * (1.0 - smoothstep(nivel - 0.10, nivel + 0.10, lugar.y));
	float frente = step(0.001, k) * smoothstep(0.30, 0.0, abs(lugar.y - nivel));
	vec3 c = mix(cor, cor_nova, subiu);
	float f = mix(forca, 2.2, subiu) * (0.85 + 0.15 * sin(TIME * 1.6 - lugar.y * 1.4));
	ALBEDO = COLOR.rgb * mix(mix(0.72, 1.28, texture(grao, uv * 0.42).g), 1.0, bronze * 0.7) * (1.0 - traco * 0.7);
	EMISSION = (mix(c, vec3(1.0), 0.15 + 0.6 * frente) * traco * 0.9 + c * clarao * clarao * 0.30) * f;
	ROUGHNESS = 1.0;
}

// mesma luz de pintura das pedras do mapa: o sol dobra na forma e a sombra tem cor
void light() {
	float sol = clamp((dot(NORMAL, LIGHT) + 0.35) / 1.35, 0.0, 1.0);
	vec3 luz = vec3(sol * ATTENUATION);
	if (LIGHT_IS_DIRECTIONAL) {
		luz = mix(vec3(0.19, 0.20, 0.30), vec3(1.0), smoothstep(0.0, 0.85, sol) * ATTENUATION);
	}
	DIFFUSE_LIGHT += luz * LIGHT_COLOR / PI;
}
