// Fog nos elementos 3D (casas, pedras, árvores, personagens): o plano de fog
// rente ao chão não cobre a parte alta dos modelos, que projeta fora dele.
// Este overlay escurece o objeto inteiro conforme a célula de fog da base dele,
// coerente com o chão. Força vem de arena3d/jogo_base.gd, números em data/visao.json.
shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;

uniform float forca = 0.0;   // 0 visível, 1 fora de visão nunca visto
uniform vec3 tinta = vec3(0.03, 0.04, 0.10);

void fragment() {
	ALBEDO = tinta;
	ALPHA = forca;
}
