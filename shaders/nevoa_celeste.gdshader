shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;
uniform sampler2D campo : filter_linear_mipmap, repeat_enable;
uniform float camada;
uniform float densidade;
uniform float deriva;
varying vec2 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	VERTEX.y += 0.85 * sin(dot(mundo, vec2(0.38,0.26)) + TIME*0.69 + camada);
}

void fragment() {
	// A camada perto da ilha cruza a câmera mais rápido que as nuvens baixas.
	float t = TIME * deriva;
	vec2 vento = vec2(1.0,0.35);
	vec2 uv = mundo / (39.0 + 8.0 * camada) + camada * 0.23 - vento * t * (17.0 - 3.6 * camada);
	vec3 a = texture(campo, uv).rgb;
	vec3 b = texture(campo, uv * 2.6 + a.rg*0.16 + vec2(0.0,t*2.0)).rgb;
	float massa = 0.69*a.b + 0.22*b.g + 0.09*b.b;
	float vapor = smoothstep(0.515,0.745,massa);
	float sol = smoothstep(0.02,0.23,massa - texture(campo,uv - vec2(0.017,0.029)).b);
	float eixo = mundo.x + 0.49*mundo.y - 2.0*sin(TIME*0.18);
	float raio = smoothstep(0.53,0.82,texture(campo,vec2(eixo * 0.037,0.28)).r);
	vec3 cor = mix(vec3(0.43,0.59,0.78),vec3(0.94,0.97,1.0),smoothstep(0.54,0.85,massa));
	ALBEDO = cor + vec3(0.26,0.21,0.14)*sol + vec3(0.25,0.22,0.16)*raio;
	float borda = max(abs(UV.x-0.5),abs(UV.y-0.5));
	ALPHA = min(0.96,densidade * (vapor + 0.18 * raio)) * (1.0-smoothstep(0.38,0.5,borda));
}
