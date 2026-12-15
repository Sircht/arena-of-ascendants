shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

void fragment() {
	float x = UV.x;
	float y = UV.y;
	float t = TIME;
	float queda = y * 18.0 - t * 4.5;
	float fio = x * 45.0 + 0.5 * sin(queda + x * 13.0);
	float fita = sin(fio + sin(x * 17.0)) + 0.35 * sin(2.7 * fio);
	float brilho = smoothstep(0.55,1.24,fita) * (0.7 + 0.3 * sin(queda + fio));
	float borda = min(x, 1.0-x) + 0.018 * sin(queda);
	float espuma = 1.0 - smoothstep(0.0,0.18,y + fita * 0.038);
	ALBEDO = mix(vec3(0.07,0.38,0.54),vec3(0.29,0.79,0.81),0.62 + 0.28 * fita);
	ALBEDO += vec3(0.54,0.6,0.6) * (brilho + espuma);
	ALPHA = smoothstep(0.0,0.06,borda) * (1.0 - smoothstep(0.52,1.0,y - fita * 0.07));
}
