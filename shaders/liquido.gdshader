// Líquido estilo Quake para imagens inteiras (lobby-cidade: fonte da praça).
// Adaptado do shader "Quake-Style Fluid" de Kureca8 (CC0, godotshaders.com).
// fluids = retângulos em pixels da imagem; dentro deles a imagem ondula; a borda vai a zero (sem emenda).
shader_type canvas_item;

uniform vec4 fluids[8];
uniform vec4 fluid_cfg[8];   // x = intensidade (px), y = velocidade, z = proximidade (px), w = queda (px/s)
uniform int n_fluids = 0;

void fragment() {
	vec2 px = UV / TEXTURE_PIXEL_SIZE;
	vec2 uv = UV;
	for (int i = 0; i < 8; i++) {
		if (i >= n_fluids) {
			break;
		}
		vec2 lp = (px - fluids[i].xy) / fluids[i].zw;
		if (lp.x > 0.0 && lp.x < 1.0 && lp.y > 0.0 && lp.y < 1.0) {
			float edge = smoothstep(0.0, 0.2, lp.x) * smoothstep(1.0, 0.8, lp.x) * smoothstep(0.0, 0.2, lp.y) * smoothstep(1.0, 0.8, lp.y);
			float t = TIME * fluid_cfg[i].y;
			vec2 q = px / fluid_cfg[i].z;
			vec2 off = vec2(sin(t + q.y * 2.0), sin(t + q.x * 2.0) + 0.6 * sin(t * 1.7 - q.y * 3.0 + TIME * fluid_cfg[i].w / fluid_cfg[i].z)) * fluid_cfg[i].x;
			uv = UV + off * edge * TEXTURE_PIXEL_SIZE;
		}
	}
	COLOR = texture(TEXTURE, uv);
}
