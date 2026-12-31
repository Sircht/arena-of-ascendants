shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D tela : hint_screen_texture, repeat_disable, filter_linear;
uniform float fase = 0.0;
uniform bool queda = false;
varying vec2 radial;
void vertex(){
	radial = (MODELVIEW_MATRIX * vec4(VERTEX,0.0)).xy;
}
void fragment(){
	vec2 p = UV*2.0 - 1.0;
	float d = length(p);
	if (d >= 1.0 || d < 0.001) { discard; }
	float k = 1.0 - pow(1.0-fase, 3.0);
	float r = mix(queda ? 0.58 : 0.05, 0.98, k);
	float x = d-r;
	float fade = (1.0-smoothstep(0.28,1.0,fase))*(1.0-smoothstep(0.93,1.0,d));
	float peso = (1.0-smoothstep(0.0,0.33,abs(x)))*fade;
	float a = atan(p.y,p.x);
	float gume = abs(fract(a * (queda ? 0.95492966 : 1.9098593) + 0.5)-0.5);
	float corte = 1.0 - smoothstep(0.0,0.085,gume+abs(x+0.08)*0.28);
	float quebra = 0.014*sin(7.0*a+fase*4.0)+0.009*cos(13.0*a);
	float anel = (1.0 - smoothstep(0.0,0.04,abs(x+quebra))) * (0.64+0.36*cos(a*6.0));
	float pico = (1.0-smoothstep(0.0,0.27,fase))*(1.0-smoothstep(0.02,0.39,d));
	float lasca = (1.0-smoothstep(0.0,0.05,gume+abs(d-0.88*k)*0.29)) * (1.0-smoothstep(0.32,0.72,fase));
	float luz = (anel*0.9+corte+lasca+pico)*fade;
	if (peso+luz < 0.001) { discard; }
	vec2 passo = normalize(radial)/VIEWPORT_SIZE * clamp(VIEWPORT_SIZE.y/720.0,0.75,2.0);
	vec2 uv = SCREEN_UV - passo*(queda ? 16.0 : 12.0)*peso;
	vec2 delta = passo*0.65*peso;
	vec3 fundo = vec3(textureLod(tela,uv+delta,0.0).r,textureLod(tela,uv,0.0).g,textureLod(tela,uv-delta,0.0).b);
	ALBEDO = fundo + vec3(0.16,0.49,1.0)*luz + vec3(1.0,0.7,0.25)*(corte+lasca+pico)*fade;
	ALPHA = smoothstep(0.0,0.42,peso+luz);
}
