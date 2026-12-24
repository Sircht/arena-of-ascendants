shader_type spatial;
// ESTÁTUA RÚNICA das bases (arena3d/runas_3d.gd). A pedra e a sombra dos cantos vêm na cor do vértice; o alfa é
// o brilho: 1 no traço da runa, menos na pedra em volta. A cor do time entra aqui, então o clarão da
// estátua não gasta luz da cena. Modelo: ferramentas/blender/estatua_runica.py.
render_mode specular_disabled;

uniform sampler2D grao : filter_linear_mipmap, repeat_enable;
uniform vec3 cor_time = vec3(0.3, 0.6, 1.0);
uniform float forca = 1.0;
varying vec3 lugar;
varying vec3 lado;

void vertex() {
	lugar = VERTEX;
	lado = abs(NORMAL);
}

void fragment() {
	vec2 uv = lado.y > max(lado.x, lado.z) ? lugar.xz : (lado.x > lado.z ? lugar.zy : lugar.xy);
	float traco = smoothstep(0.80, 0.97, COLOR.a);
	float clarao = COLOR.a * (1.0 - traco);
	float t = 0.85 + 0.15 * sin(TIME * 1.6 - lugar.y * 0.8);   // a luz sobe pela estátua
	ALBEDO = COLOR.rgb * vec3(0.86, 0.84, 0.78) * mix(0.66, 1.34, texture(grao, uv * 0.42).g) * (1.0 - traco);
	EMISSION = (mix(cor_time, vec3(1.0), 0.20) * traco * 2.8 + cor_time * pow(clarao, 1.8) * 1.7) * forca * t;
	ROUGHNESS = 1.0;
}

// mesma luz de pintura das pedras do mapa: o sol dobra na forma e a sombra tem cor
void light() {
	float sol = clamp((dot(NORMAL, LIGHT) + 0.35) / 1.35, 0.0, 1.0);
	vec3 luz = vec3(sol * ATTENUATION);
	if (LIGHT_IS_DIRECTIONAL) {
		luz = mix(vec3(0.19, 0.22, 0.28), vec3(1.0), smoothstep(0.0, 0.85, sol) * ATTENUATION);
	}
	DIFFUSE_LIGHT += luz * LIGHT_COLOR / PI;
}
