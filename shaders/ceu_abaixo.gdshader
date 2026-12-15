shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform sampler2D arte : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D campo : filter_linear_mipmap, repeat_enable;
uniform float deriva = 0.0022;
uniform float brilho = 1.05;
uniform float desvanecer_borda = 0.9;
uniform vec3 cor_horizonte : source_color = vec3(0.45,0.62,0.71);
varying vec2 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	// Vale espelhado e desvanecendo em círculo: sem borda quadrada da arte.
	vec2 uv = (mundo + vec2(0.0, 28.0)) / 190.0 + 0.5;
	vec2 uv_espelho = 1.0 - abs(1.0 - fract(uv * 0.5) * 2.0);
	vec3 cidade = texture(arte, uv_espelho).rgb;
	float sombra = smoothstep(0.34,0.72,texture(campo, mundo / 64.0 - TIME * deriva * vec2(6.0,2.1)).r);
	vec3 cor = mix(cidade * vec3(0.86,0.91,1.0),vec3(0.32,0.51,0.65),0.42);
	cor *= brilho * (1.0 - sombra * 0.24);
	float dist = length(uv - 0.5);
	ALBEDO = mix(cor, cor_horizonte, smoothstep(0.30,0.72,dist) * desvanecer_borda);
}
