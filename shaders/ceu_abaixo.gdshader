shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

// O campo contém três escalas independentes de ruído contínuo para a nebulosa.
uniform sampler2D arte : filter_linear_mipmap, repeat_enable;
uniform float deriva = 0.0022;
uniform float brilho = 1.05;
uniform float desvanecer_borda = 0.9;
uniform vec3 cor_horizonte : source_color = vec3(0.07, 0.06, 0.18);
varying vec2 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float estrelas(vec2 p, float tamanho) {
	vec2 id = floor(p);
	vec3 s = fract(vec3(id.xyx) * vec3(0.1031,0.1030,0.0973));
	s += dot(s,s.yzx + 33.33);
	vec3 sorte = fract((s.xxy + s.yzz) * s.zyx);
	vec2 delta = abs(fract(p) - 0.15 - 0.7 * sorte.xy);
	float raio = tamanho * (0.4 + sorte.z * 0.6);
	float d = length(delta);
	float nucleo = 1.0 - smoothstep(0.0, max(fwidth(p.x), raio), d);
	float halo = exp(-d * 0.55 / raio);
	float cruz = exp(-min(delta.x,delta.y)*2.2/raio - d*0.28/raio);
	return pow(sorte.z, 5.0) * (nucleo + 0.35*halo + 0.6*cruz) * (0.8+0.2*sin(TIME*1.4 + id.x));
}

void fragment() {
	vec2 p = mundo;
	vec2 uv = vec2(p.x + p.y*0.48, p.y - p.x*0.48) / vec2(99.0, 48.0);
	vec3 n = texture(arte, uv + vec2(deriva*TIME,0.0)).rgb;
	vec3 nuvem = texture(arte, uv * 1.7 + 0.29 * n.gb).rgb;
	float faixa = smoothstep(0.24,0.77,0.68*n.r + 0.32*nuvem.b);
	vec3 cor = mix(vec3(0.024,0.034,0.115), vec3(0.18,0.115,0.38), faixa);
	cor += vec3(0.05,0.32,0.49) * smoothstep(0.39,0.88,n.g) * nuvem.g;
	cor += vec3(0.57,0.22,0.47) * pow(faixa,3.0) * nuvem.r;
	cor += vec3(0.75,0.92,1.0) * (estrelas(p*1.16,0.036)*0.63 + estrelas(p*0.33,0.029));
	float borda = smoothstep(0.65,1.0,2.0*length(UV-0.5)) * desvanecer_borda;
	ALBEDO = mix(cor * brilho, cor_horizonte, borda);
}
