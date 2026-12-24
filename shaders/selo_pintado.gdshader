// SELO DO CENTRO (arena3d/mapa_modular.gd): praça redonda de pedra com um sol ocre embutido.
// Toda a arte está na pintura (ferramentas/mapa/pintar_selo.py); aqui só entram a tinta e o véu da zona.
shader_type spatial;
render_mode specular_disabled;

#include "res://shaders/zona_veu.gdshaderinc"

uniform sampler2D pintura : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tinta = vec3(0.60, 0.585, 0.56);   // 1 = como foi pintado

varying vec2 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec4 c = texture(pintura, UV);
	vec3 cor = c.rgb * tinta;
	vec3 luz = vec3(0.0);
	zona_veu(mundo, cor, luz);
	ALBEDO = cor;
	EMISSION = luz;
	ROUGHNESS = 0.95;
	// recorte seco: fica no passe opaco e nunca cobre marca de skill no chão
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
