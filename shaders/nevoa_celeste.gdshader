shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;

uniform sampler2D campo : filter_linear_mipmap, repeat_enable;
uniform float camada;
uniform float densidade;
varying vec2 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	// Ondulações verticais abaixo do piso, em fases diferentes para cada véu.
	VERTEX.y += (0.51 + 0.28 * camada) * sin(dot(mundo, vec2(0.38,0.26)) + TIME*0.69 + camada);
}

void fragment() {
	vec2 p = mundo;
	vec2 uv = p / (24.0 + 6.0 * camada) + camada * 0.23;
	float t = TIME * (0.012 + 0.003 * camada);
	vec3 a = texture(campo, uv + vec2(t*0.2,t)).rgb;
	vec3 b = texture(campo, uv * 1.82 + a.rg*0.26 + vec2(-t*0.45,t)).rgb;
	float vapor = smoothstep(0.30,0.77,a.b*0.65 + b.g*0.35);
	// Faixas oblíquas alinhadas nas três alturas, recortadas pelas nuvens.
	float eixo = p.x + 0.49 * p.y + 0.35*sin(TIME*0.26);
	float feixe = texture(campo,vec2(eixo * 0.037,0.28)).r;
	float luz = smoothstep(0.53,0.82,feixe) * (0.25 + vapor);
	vec3 nevoa = mix(vec3(0.21,0.22,0.52),vec3(0.39,0.63,0.82),b.r);
	ALBEDO = nevoa + vec3(0.49,0.49,0.61) * luz;
	float borda = max(abs(UV.x-0.5),abs(UV.y-0.5));
	ALPHA = densidade * (vapor + 0.45*luz) * (1.0-smoothstep(0.38,0.5,borda));
}
