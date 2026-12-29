shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never;
uniform float forca;
void fragment() {
	float borda = 1.0 - max(dot(NORMAL,VIEW),0.0);
	ALBEDO = vec3(1.0,0.56,0.04);
	ALPHA = forca * smoothstep(0.20,0.84,borda);
}
