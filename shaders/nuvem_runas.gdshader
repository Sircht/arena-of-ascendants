shader_type spatial;
// Nuvem de desenho das Ilhas Partidas: três tons chapados (sombra, meio, luz) e base que some na névoa.
render_mode unshaded, fog_disabled, shadows_disabled;

uniform vec3 ceu : source_color = vec3(0.42, 0.58, 0.70);
uniform vec3 sombra : source_color = vec3(0.55, 0.69, 0.80);
uniform vec3 meio : source_color = vec3(0.76, 0.86, 0.92);
uniform vec3 luz : source_color = vec3(0.95, 0.96, 0.97);
varying vec3 n;
varying float longe;

void vertex() {
	vec3 centro = MODEL_MATRIX[3].xyz;
	n = normalize((MODEL_MATRIX * vec4(NORMAL / vec3(dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz), dot(MODEL_MATRIX[2].xyz, MODEL_MATRIX[2].xyz)), 0.0)).xyz);
	longe = COLOR.r;
	// cada nuvem anda devagar, todas para o mesmo lado e voltando
	VERTEX.x += sin(TIME * 0.06 + COLOR.g * 6.28) * 0.22;
}

void fragment() {
	float l = dot(normalize(n), normalize(vec3(-0.45, 0.80, -0.40)));
	vec3 c = mix(sombra, meio, smoothstep(0.30, 0.36, l));
	c = mix(c, luz, smoothstep(0.74, 0.79, l));
	c = mix(ceu, c, smoothstep(-0.05, 0.45, normalize(n).y));
	ALBEDO = mix(c, ceu, longe);
}
