// LUZ DE VELA (arena3d/brilho_heroi.gd e arena3d/mori_lanterna_3d.gd): halo pintado em volta de uma chama presa ao
// corpo. Um plano virado para a câmera, sem textura e sem luz de verdade na cena: faz o papel do bloom só na chama.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, skip_vertex_transform;

uniform vec4 cor : source_color = vec4(1.0, 0.7, 0.32, 0.8);
uniform float forca = 1.0;      // 1 = acesa, 0 = apagada
uniform float pulso = 0.12;     // quanto a chama treme
uniform float fase = 0.0;
uniform float adianta_m = 0.22; // vem um pouco para a câmera: a própria vela não corta o halo

varying flat float treme;

void vertex() {
	treme = 1.0 + pulso * (sin(TIME * 9.0 + fase) * 0.6 + sin(TIME * 23.0 + fase * 2.7) * 0.4);
	float raio = length(MODEL_MATRIX[0].xyz) * (0.9 + 0.1 * treme) * (0.55 + 0.45 * min(forca, 1.4));
	vec3 meio = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	meio *= 1.0 - adianta_m / length(meio);
	VERTEX = meio + vec3(VERTEX.xy * raio, 0.0);
}

void fragment() {
	float d = clamp(1.0 - 2.0 * length(UV - 0.5), 0.0, 1.0);
	float halo = d * d * (0.35 + 0.65 * d);
	float miolo = smoothstep(0.72, 1.0, d);            // o ponto quente, quase branco
	ALBEDO = mix(cor.rgb, vec3(1.0, 0.95, 0.82), miolo * 0.6) * treme;
	ALPHA = clamp(cor.a * forca * (halo + miolo * 0.35), 0.0, 1.0);
}
