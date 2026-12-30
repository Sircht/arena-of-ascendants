shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never;
uniform float forca;
uniform vec3 cor = vec3(1.0, 0.56, 0.04);   // dourado do imparável; a aura do Sirius passa a dela
void fragment() {
	float borda = 1.0 - max(dot(NORMAL,VIEW),0.0);
	ALBEDO = cor;
	ALPHA = forca * smoothstep(0.20,0.84,borda);
}
