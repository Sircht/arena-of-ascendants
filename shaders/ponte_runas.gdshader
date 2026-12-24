shader_type spatial;
// PONTES DA DISPUTA DAS RUNAS (arena3d/ponte_runas.gd). O entalhe já vem pintado na folha; a cor do vértice traz a
// sombra dos pés e a quina clara. Alfa do vértice 0 = lanterna, que acende sem gastar luz da cena.
// Uma leitura de textura por ponto.
render_mode specular_disabled;

uniform sampler2D folha : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float brilho = 1.7;

void fragment() {
	float acesa = 1.0 - COLOR.a;
	ALBEDO = texture(folha, UV).rgb * COLOR.rgb * COLOR.a;
	EMISSION = COLOR.rgb * acesa * brilho * (0.92 + 0.08 * sin(TIME * 2.3));
	ROUGHNESS = 1.0;
}

// mesma luz de pintura das pedras do mapa: o sol dobra na forma e a sombra tem cor
void light() {
	float sol = clamp((dot(NORMAL, LIGHT) + 0.45) / 1.45, 0.0, 1.0);
	vec3 luz = vec3(sol * ATTENUATION);
	if (LIGHT_IS_DIRECTIONAL) {
		luz = mix(vec3(0.19, 0.22, 0.28), vec3(1.0), smoothstep(0.0, 0.85, sol) * ATTENUATION);
	}
	DIFFUSE_LIGHT += luz * LIGHT_COLOR / PI;
}
