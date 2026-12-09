// Sombras em pixel art: desenhadas numa tela de meia resolução e cortadas em 3 tons
// (nada, meia sombra, sombra cheia). Sem borda suave e sem escurecer onde duas se cruzam.
shader_type canvas_item;
render_mode blend_mix;

void fragment() {
	float a = texture(TEXTURE, UV).a * COLOR.a;
	a = a < 0.3 ? 0.0 : (a < 0.7 ? 0.5 : 1.0);
	COLOR = vec4(1.0, 1.0, 1.0, a);
}
